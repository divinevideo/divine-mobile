// ABOUTME: Tests the desktop stage's keyboard shortcuts and right-click menu:
// ABOUTME: what each does with the current video, and when they stay out

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/blocs/video_save/video_save_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/services/video_sharing_service.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_actions.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockInteractions
    extends MockBloc<VideoInteractionsEvent, VideoInteractionsState>
    implements VideoInteractionsBloc {}

class _MockBookmarksRepository extends Mock implements BookmarksRepository {}

class _MockSharing extends Mock implements VideoSharingService {}

const _link = 'https://divine.video/video/synthetic';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final viewer = testPubkeyFromSeed(1);
  final creator = testPubkeyFromSeed(2);

  VideoEvent videoBy(String pubkey, {String id = '1', String? title}) =>
      VideoEvent(
        id: id * 64,
        pubkey: pubkey,
        createdAt: 1757385263,
        content: '',
        title: title,
        timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
      );

  group(DesktopStageActions, () {
    late DesktopStageCubit stage;
    late _MockInteractions interactions;
    late _MockBookmarksRepository bookmarks;
    late _MockSharing sharing;
    late VideoSaveCubit saves;
    late List<String> calls;
    late List<String> copied;

    setUpAll(() {
      registerFallbackValue(videoBy(creator));
      registerFallbackValue(const VideoInteractionsLikeToggled());
    });

    setUp(() {
      calls = [];
      copied = [];
      stage = DesktopStageCubit();
      interactions = _MockInteractions();
      when(
        () => interactions.state,
      ).thenReturn(const VideoInteractionsState());
      bookmarks = _MockBookmarksRepository();
      when(() => bookmarks.hasUnreadablePrivateItems).thenReturn(false);
      when(
        () => bookmarks.isVideoBookmarkedGlobally(
          any(),
          addressableId: any(named: 'addressableId'),
        ),
      ).thenReturn(false);
      when(
        bookmarks.watchGlobalBookmarks,
      ).thenAnswer((_) => const Stream.empty());
      sharing = _MockSharing();
      when(() => sharing.generateShareUrl(any())).thenReturn(_link);
      when(
        () => sharing.shortenExternalUrl(any()),
      ).thenAnswer((_) async => _link);
      saves = VideoSaveCubit(
        video: videoBy(creator),
        bookmarksRepository: bookmarks,
      );
    });

    tearDown(() async {
      await stage.close();
      await saves.close();
    });

    Future<void> pumpStage(
      WidgetTester tester, {
      String? author,
      bool onStage = true,
      BrowserContextMenuSwitch? browserContextMenu,
    }) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      if (onStage) {
        stage.itemActivated(
          DesktopStageItem(
            video: videoBy(author ?? creator),
            interactions: interactions,
            saves: saves,
          ),
        );
      }
      await tester.pumpWidget(
        testMaterialApp(
          mockAuthService: createMockAuthService(
            authState: AuthState.authenticated,
            currentPublicKeyHex: viewer,
          ),
          additionalOverrides: [
            videoSharingServiceProvider.overrideWith((ref) => sharing),
          ],
          home: BlocProvider.value(
            value: stage,
            child: Scaffold(
              body: DesktopStageActions(
                onPreviousVideo: () => calls.add('previous'),
                onNextVideo: () => calls.add('next'),
                onInteraction: () => calls.add('interaction'),
                child: Column(
                  children: [
                    const TextField(),
                    Expanded(
                      child: DesktopStageContextMenu(
                        browserContextMenu: browserContextMenu,
                        child: const Focus(
                          autofocus: true,
                          child: SizedBox.expand(child: Text('feed')),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Future<void> rightClick(WidgetTester tester) async {
      await tester.tapAt(
        tester.getCenter(find.byType(DesktopStageContextMenu)),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      await tester.pump();
    }

    group('shortcuts', () {
      testWidgets('L likes the video and reports the interaction', (
        tester,
      ) async {
        await pumpStage(tester);

        await tester.sendKeyEvent(LogicalKeyboardKey.keyL);

        verify(
          () => interactions.add(const VideoInteractionsLikeToggled()),
        ).called(1);
        expect(calls, equals(['interaction']));
      });

      testWidgets('Shift+R revines, and R alone does not', (tester) async {
        await pumpStage(tester);

        await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
        verifyNever(() => interactions.add(any()));

        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);

        verify(
          () => interactions.add(const VideoInteractionsRepostToggled()),
        ).called(1);
      });

      testWidgets('J and K move between videos', (tester) async {
        await pumpStage(tester);

        await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);

        expect(calls, equals(['next', 'previous']));
      });

      testWidgets('command C copies the link and says so', (tester) async {
        await pumpStage(tester);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pump();

        expect(copied, equals([_link]));
        expect(find.text(l10n.shareCopiedPostLink), findsOneWidget);
      }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

      testWidgets('leaves the keys to a comment being typed', (tester) async {
        await pumpStage(tester);
        await tester.showKeyboard(find.byType(TextField));
        await tester.pump();

        await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);

        verifyNever(() => interactions.add(any()));
        expect(calls, isEmpty);
      });

      testWidgets('do nothing while no video is on the stage', (tester) async {
        await pumpStage(tester, onStage: false);

        await tester.sendKeyEvent(LogicalKeyboardKey.keyL);

        expect(tester.takeException(), isNull);
        verifyNever(() => interactions.add(any()));
        expect(calls, isEmpty);
      });
    });

    group(DesktopStageContextMenu, () {
      testWidgets('offers what can be done with a video, and its keys', (
        tester,
      ) async {
        await pumpStage(tester);
        expect(find.text(l10n.desktopCopyLink), findsNothing);

        await rightClick(tester);

        for (final label in [
          l10n.videoActionLikeLabel,
          l10n.desktopMenuComment,
          l10n.videoActionRepostLabel,
          l10n.videoActionShareLabel,
          l10n.desktopCopyLink,
          l10n.shareSheetAddToList,
          l10n.shareSheetSave,
          l10n.videoActionReportLabel,
        ]) {
          expect(find.text(label), findsOneWidget, reason: label);
        }
        expect(find.text('L'), findsOneWidget);
        expect(find.text('B'), findsOneWidget);
        expect(find.text(l10n.shareMenuDeleteVideo), findsNothing);
      });

      testWidgets("offers Edit and Delete on the viewer's own video, and no "
          'Report', (tester) async {
        await pumpStage(tester, author: viewer);

        await rightClick(tester);

        expect(find.text(l10n.shareMenuEditVideo), findsOneWidget);
        expect(find.text(l10n.shareMenuDeleteVideo), findsOneWidget);
        expect(find.text(l10n.videoActionReportLabel), findsNothing);
      });

      testWidgets('names what it would undo', (tester) async {
        when(() => interactions.state).thenReturn(
          const VideoInteractionsState(isLiked: true, isReposted: true),
        );
        await pumpStage(tester);

        await rightClick(tester);

        expect(find.text(l10n.videoActionUnlike), findsOneWidget);
        expect(find.text(l10n.videoActionRemoveRepost), findsOneWidget);
      });

      testWidgets('does what is chosen and closes', (tester) async {
        await pumpStage(tester);
        await rightClick(tester);

        await tester.tap(find.text(l10n.videoActionLikeLabel));
        await tester.pump();

        verify(
          () => interactions.add(const VideoInteractionsLikeToggled()),
        ).called(1);
        expect(find.text(l10n.desktopCopyLink), findsNothing);
      });

      testWidgets('stays closed while no video is on the stage', (
        tester,
      ) async {
        await pumpStage(tester, onStage: false);

        await rightClick(tester);

        expect(find.text(l10n.desktopCopyLink), findsNothing);
      });

      testWidgets('closes when another video takes the stage', (tester) async {
        await pumpStage(tester);
        await rightClick(tester);
        expect(find.text(l10n.desktopCopyLink), findsOneWidget);

        stage.itemActivated(
          DesktopStageItem(
            video: videoBy(creator, id: '2'),
            interactions: interactions,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text(l10n.desktopCopyLink), findsNothing);
      });

      testWidgets('stays open, and still acts, when its video gets newer '
          'data', (tester) async {
        await pumpStage(tester);
        await rightClick(tester);

        stage.itemActivated(
          stage.state.item!.withVideo(videoBy(creator, title: 'Enriched')),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text(l10n.videoActionLikeLabel), findsOneWidget);

        await tester.tap(find.text(l10n.videoActionLikeLabel));
        await tester.pump();

        verify(
          () => interactions.add(const VideoInteractionsLikeToggled()),
        ).called(1);
      });

      testWidgets('does nothing with a video that took the stage after the '
          'action was offered', (tester) async {
        await pumpStage(tester);
        final offeredFor = stage.state.item!;
        final context = tester.element(find.text('feed'));

        stage.itemActivated(
          DesktopStageItem(
            video: videoBy(creator, id: '2'),
            interactions: interactions,
          ),
        );
        await tester.pump();
        Actions.invoke(
          context,
          DesktopStageActionIntent(DesktopStageAction.like, item: offeredFor),
        );
        await tester.pump();

        verifyNever(() => interactions.add(any()));

        // The same action offered for the video now on the stage is done.
        Actions.invoke(
          context,
          DesktopStageActionIntent(
            DesktopStageAction.like,
            item: stage.state.item,
          ),
        );
        await tester.pump();

        verify(
          () => interactions.add(const VideoInteractionsLikeToggled()),
        ).called(1);
      });

      group('in a browser', () {
        late List<bool> browserMenu;

        Future<void> record({required bool enabled}) async =>
            browserMenu.add(enabled);

        setUp(() => browserMenu = []);

        Future<TestGesture> mouse(WidgetTester tester) async {
          final gesture = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await gesture.addPointer(
            location: tester.getCenter(find.byType(TextField)),
          );
          addTearDown(gesture.removePointer);
          await tester.pump();
          return gesture;
        }

        testWidgets("leaves the browser's own menu on until the pointer is "
            'over the video', (tester) async {
          await pumpStage(tester, browserContextMenu: record);
          final gesture = await mouse(tester);

          expect(browserMenu, isEmpty);

          await gesture.moveTo(
            tester.getCenter(find.byType(DesktopStageContextMenu)),
          );
          await tester.pump();

          expect(browserMenu, equals([false]));
        });

        testWidgets("turns the browser's own menu back on when the pointer "
            'leaves the video', (tester) async {
          await pumpStage(tester, browserContextMenu: record);
          final gesture = await mouse(tester);
          await gesture.moveTo(
            tester.getCenter(find.byType(DesktopStageContextMenu)),
          );
          await tester.pump();

          await gesture.moveTo(tester.getCenter(find.byType(TextField)));
          await tester.pump();

          expect(browserMenu, equals([false, true]));
        });

        testWidgets("turns the browser's own menu back on when the stage "
            'goes away under the pointer', (tester) async {
          await pumpStage(tester, browserContextMenu: record);
          final gesture = await mouse(tester);
          await gesture.moveTo(
            tester.getCenter(find.byType(DesktopStageContextMenu)),
          );
          await tester.pump();

          await tester.pumpWidget(const SizedBox());

          expect(browserMenu, equals([false, true]));
        });
      });
    });
  });
}
