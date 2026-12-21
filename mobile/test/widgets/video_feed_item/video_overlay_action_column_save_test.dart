// ABOUTME: Pins the Save action in the feed overlay's action column: below
// ABOUTME: Share and above Report, and shown on the viewer's own videos too.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_feed_item/video_feed_item.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockVideoInteractionsBloc extends Mock
    implements VideoInteractionsBloc {}

void main() {
  late _MockVideoInteractionsBloc interactionsBloc;

  setUp(() {
    interactionsBloc = _MockVideoInteractionsBloc();
    when(
      () => interactionsBloc.stream,
    ).thenAnswer((_) => const Stream.empty());
    when(
      () => interactionsBloc.state,
    ).thenReturn(const VideoInteractionsState());
  });

  VideoEvent videoBy(String pubkey) => VideoEvent(
    id: 'b' * 64,
    pubkey: pubkey,
    createdAt: 1757385263,
    content: 'A description',
    timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
    videoUrl: 'https://example.com/video.mp4',
  );

  Future<void> pumpColumn(
    WidgetTester tester, {
    required VideoEvent video,
    String? viewerPubkey,
    bool fullscreen = false,
    bool onDesktopStage = false,
  }) async {
    final follow = createMockFollowRepository();
    when(() => follow.isFollowing(any())).thenReturn(false);
    when(follow.watchMyFollowingCached).thenAnswer(
      (_) => Stream.value(
        const CacheResult.live(FollowingSnapshot(pubkeys: [], count: 0)),
      ),
    );
    final auth = createMockAuthService();
    when(() => auth.currentPublicKeyHex).thenReturn(viewerPubkey);

    await tester.pumpWidget(
      testProviderScope(
        mockFollowRepository: follow,
        mockAuthService: auth,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BlocProvider<VideoInteractionsBloc>.value(
              value: interactionsBloc,
              child: fullscreen
                  ? VideoOverlayActions(
                      video: video,
                      isVisible: true,
                      isActive: true,
                      isFullscreen: true,
                    )
                  : SingleChildScrollView(
                      child: VideoOverlayActionColumn(
                        video: video,
                        isOnDesktopStage: onDesktopStage,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  double topOf(WidgetTester tester, String identifier) =>
      tester.getTopLeft(find.bySemanticsIdentifier(identifier)).dy;

  group(VideoOverlayActionColumn, () {
    group('renders', () {
      testWidgets('Save between Share and Report', (tester) async {
        await pumpColumn(
          tester,
          video: videoBy(testPubkeyFromSeed(1)),
          viewerPubkey: testPubkeyFromSeed(2),
        );

        final share = topOf(tester, SemanticIds.shareButton);
        final save = topOf(tester, SemanticIds.saveButton);
        final report = topOf(tester, 'report_button');

        expect(save, greaterThan(share));
        expect(report, greaterThan(save));
      });

      testWidgets('no Save on the desktop stage, whose right-click menu '
          'has it', (tester) async {
        await pumpColumn(
          tester,
          video: videoBy(testPubkeyFromSeed(1)),
          viewerPubkey: testPubkeyFromSeed(2),
          onDesktopStage: true,
        );

        expect(
          find.bySemanticsIdentifier(SemanticIds.shareButton),
          findsOneWidget,
        );
        expect(find.bySemanticsIdentifier('report_button'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier(SemanticIds.saveButton),
          findsNothing,
        );
      });

      testWidgets("Save on the viewer's own video, where Report is hidden", (
        tester,
      ) async {
        final owner = testPubkeyFromSeed(1);
        await pumpColumn(tester, video: videoBy(owner), viewerPubkey: owner);

        expect(
          find.bySemanticsIdentifier(SemanticIds.saveButton),
          findsOneWidget,
        );
        expect(find.bySemanticsIdentifier('report_button'), findsNothing);
      });

      testWidgets('keeps Like reachable in a short fullscreen player', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(800, 430);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await pumpColumn(
          tester,
          video: videoBy(testPubkeyFromSeed(1)),
          viewerPubkey: testPubkeyFromSeed(2),
          fullscreen: true,
        );

        final save = find.bySemanticsIdentifier(SemanticIds.saveButton);
        await tester.drag(save, const Offset(0, 90));
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('like_button').hitTestable(),
          findsOneWidget,
        );
      });
    });
  });
}
