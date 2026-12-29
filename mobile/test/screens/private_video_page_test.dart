// ABOUTME: Tests the page of one hidden video.
// ABOUTME: Covers its kept numbers, making it public, and links that miss.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/blocs/owner_video_actions/owner_video_actions_cubit.dart';
import 'package:openvine/blocs/private_video/private_video_cubit.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/private_videos_providers.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/private_video_page.dart';

import '../helpers/go_router.dart';
import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _MockPrivateVideoCubit extends MockCubit<PrivateVideoState>
    implements PrivateVideoCubit {}

class _MockPrivateVideosRepository extends Mock
    implements PrivateVideosRepository {}

class _Capability extends CurrentAuthRpcCapability {
  @override
  AuthRpcCapability build() => AuthRpcCapability.unavailable;

  void set(AuthRpcCapability value) => state = value;
}

class _MockOwnerVideoActionsCubit extends MockCubit<OwnerVideoActionsState>
    implements OwnerVideoActionsCubit {}

void main() {
  group(PrivateVideoView, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final entry = PrivateVideo(
      // Without a file the player only offers to try again.
      video: VideoEvent(
        id: 'ab' * 32,
        pubkey: testPubkeyFromSeed(1),
        createdAt: 1798000000,
        content: '',
        title: 'Rain on the window',
        timestamp: DateTime(2026, 12, 29),
      ),
      hiddenAt: DateTime(2026, 12, 29),
      likes: 12,
      comments: 3,
      reposts: 1,
      loops: 480,
    );
    final unposted = PrivateVideo(
      video: entry.video,
      hiddenAt: entry.hiddenAt,
      unpostedEvent: Event(testPubkeyFromSeed(1), 34236, const [], ''),
    );
    late _MockPrivateVideoCubit cubit;
    late _MockOwnerVideoActionsCubit actions;
    late MockGoRouter goRouter;

    setUpAll(() => registerFallbackValue(entry.video));

    Future<void> pumpWith(
      WidgetTester tester,
      PrivateVideoState initial, {
      List<PrivateVideoState> then = const [],
      bool canPop = true,
    }) async {
      cubit = _MockPrivateVideoCubit();
      goRouter = MockGoRouter();
      when(goRouter.canPop).thenReturn(canPop);
      when(() => goRouter.go(any())).thenReturn(null);
      when(cubit.makePublic).thenAnswer((_) async {});
      when(cubit.lockFiles).thenAnswer((_) async {});
      when(cubit.deleteUnposted).thenAnswer((_) async {});
      when(cubit.load).thenAnswer((_) async {});
      whenListen(cubit, Stream.fromIterable(then), initialState: initial);
      actions = _MockOwnerVideoActionsCubit();
      when(
        () => actions.deleteVideo(any()),
      ).thenAnswer((_) async => OwnerVideoDeleteStart.busy);
      whenListen(
        actions,
        const Stream<OwnerVideoActionsState>.empty(),
        initialState: const OwnerVideoActionsState(),
      );
      await tester.pumpWidget(
        testMaterialApp(
          home: MockGoRouterProvider(
            goRouter: goRouter,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<PrivateVideoCubit>.value(value: cubit),
                BlocProvider<OwnerVideoActionsCubit>.value(value: actions),
              ],
              child: PrivateVideoView(onDeleted: () {}),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('shows what the video kept', (tester) async {
      await pumpWith(
        tester,
        PrivateVideoState(status: PrivateVideoStatus.ready, entry: entry),
      );

      expect(find.text(l10n.privateVideoNotice), findsOneWidget);
      expect(find.text('Rain on the window'), findsOneWidget);
      expect(find.text(l10n.listLoopsCount(480, '480')), findsOneWidget);
      expect(
        find.text(l10n.metadataStatsLineWithoutVideoLoops('12', '3', '1')),
        findsOneWidget,
      );
    });

    testWidgets('makes the video public once that is confirmed', (
      tester,
    ) async {
      await pumpWith(
        tester,
        PrivateVideoState(status: PrivateVideoStatus.ready, entry: entry),
      );
      await tester.tap(
        find.bySemanticsIdentifier(SemanticIds.privateVideoMakePublicButton),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.privateVideoShowMessage), findsOneWidget);
      verifyNever(() => cubit.makePublic());

      await tester.tap(find.text(l10n.privateVideoShowConfirm).last);
      await tester.pumpAndSettle();

      verify(() => cubit.makePublic()).called(1);
    });

    testWidgets('keeps the video private when that is cancelled', (
      tester,
    ) async {
      await pumpWith(
        tester,
        PrivateVideoState(status: PrivateVideoStatus.ready, entry: entry),
      );
      await tester.tap(
        find.bySemanticsIdentifier(SemanticIds.privateVideoMakePublicButton),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.shareMenuCancel).last);
      await tester.pumpAndSettle();

      expect(find.text(l10n.privateVideoShowMessage), findsNothing);
      verifyNever(() => cubit.makePublic());
    });

    testWidgets('closes once the video is public', (tester) async {
      await pumpWith(
        tester,
        PrivateVideoState(status: PrivateVideoStatus.publishing, entry: entry),
        then: [
          PrivateVideoState(status: PrivateVideoStatus.public, entry: entry),
        ],
      );
      await tester.pump();

      expect(find.text(l10n.privateVideoPublicAgain), findsOneWidget);
      verify(() => goRouter.pop<Object?>()).called(1);
    });

    testWidgets(
      'navigates to root when made public from a deep link with nothing to pop',
      (tester) async {
        await pumpWith(
          tester,
          PrivateVideoState(
            status: PrivateVideoStatus.publishing,
            entry: entry,
          ),
          then: [
            PrivateVideoState(status: PrivateVideoStatus.public, entry: entry),
          ],
          canPop: false,
        );
        await tester.pump();

        expect(find.text(l10n.privateVideoPublicAgain), findsOneWidget);
        verifyNever(() => goRouter.pop<Object?>());
        verify(() => goRouter.go(RoutePaths.root)).called(1);
      },
    );

    testWidgets('stays open when the video could not be made public', (
      tester,
    ) async {
      await pumpWith(
        tester,
        PrivateVideoState(status: PrivateVideoStatus.publishing, entry: entry),
        then: [
          PrivateVideoState(
            status: PrivateVideoStatus.publishFailure,
            entry: entry,
          ),
        ],
      );
      await tester.pump();

      expect(find.text(l10n.privateVideoChangeFailed), findsOneWidget);
      verifyNever(() => goRouter.pop<Object?>());
    });

    testWidgets(
      'offers to lock files again when makePublic leaves them open',
      (tester) async {
        await pumpWith(
          tester,
          PrivateVideoState(
            status: PrivateVideoStatus.publishing,
            entry: entry,
          ),
          then: [
            PrivateVideoState(
              status: PrivateVideoStatus.notFullyHidden,
              entry: entry,
            ),
          ],
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.privateVideoNotFullyHiddenTitle), findsOneWidget);
        // The page must not claim that only the owner sees the video.
        expect(find.text(l10n.privateVideoNotice), findsNothing);
        await tester.tap(find.text(l10n.commonRetry).last);
        await tester.pumpAndSettle();

        verify(() => cubit.lockFiles()).called(1);
      },
    );

    testWidgets('blocks back navigation while publishing', (tester) async {
      await pumpWith(
        tester,
        PrivateVideoState(status: PrivateVideoStatus.publishing, entry: entry),
      );

      final popScope = tester.widget<PopScope<dynamic>>(
        find.byWidgetPredicate((w) => w is PopScope),
      );
      expect(popScope.canPop, isFalse);
    });

    group('a video that was never posted', () {
      testWidgets('has no numbers yet and says that it will be posted', (
        tester,
      ) async {
        await pumpWith(
          tester,
          PrivateVideoState(status: PrivateVideoStatus.ready, entry: unposted),
        );
        expect(find.text(l10n.privateVideoNotice), findsOneWidget);
        expect(find.text(l10n.listLoopsCount(0, '0')), findsNothing);

        await tester.tap(
          find.bySemanticsIdentifier(SemanticIds.privateVideoMakePublicButton),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.privateVideoPostMessage), findsOneWidget);
        expect(find.text(l10n.privateVideoShowMessage), findsNothing);
      });

      testWidgets('is confirmed as posted, not as visible again', (
        tester,
      ) async {
        await pumpWith(
          tester,
          PrivateVideoState(
            status: PrivateVideoStatus.publishing,
            entry: unposted,
          ),
          then: [
            PrivateVideoState(
              status: PrivateVideoStatus.public,
              entry: unposted,
            ),
          ],
        );
        await tester.pump();

        expect(find.text(l10n.uploadPublishedCountMessage(1)), findsOneWidget);
        expect(find.text(l10n.privateVideoPublicAgain), findsNothing);
      });

      testWidgets('is deleted once that is confirmed', (tester) async {
        await pumpWith(
          tester,
          PrivateVideoState(status: PrivateVideoStatus.ready, entry: unposted),
        );
        await tester.tap(find.text(l10n.shareMenuDeleteVideo));
        await tester.pumpAndSettle();
        verifyNever(() => cubit.deleteUnposted());
        // No relay ever had it, so no copy can stay behind on one.
        expect(find.text(l10n.shareMenuDeleteConfirmation), findsNothing);

        await tester.tap(find.text(l10n.shareMenuDelete).last);
        await tester.pumpAndSettle();

        verify(() => cubit.deleteUnposted()).called(1);
      });

      testWidgets('leaves the page when it is gone', (tester) async {
        await pumpWith(
          tester,
          PrivateVideoState(
            status: PrivateVideoStatus.deleting,
            entry: unposted,
          ),
          then: [
            PrivateVideoState(
              status: PrivateVideoStatus.deleted,
              entry: unposted,
            ),
          ],
        );
        await tester.pump();

        expect(
          find.text(l10n.shareMenuDeleteCleanupConfirmed),
          findsOneWidget,
        );
        verify(() => goRouter.pop<Object?>()).called(1);
      });

      testWidgets('is deleted like a post when it went out after all', (
        tester,
      ) async {
        await pumpWith(
          tester,
          PrivateVideoState(
            status: PrivateVideoStatus.deleting,
            entry: unposted,
          ),
          then: [
            PrivateVideoState(
              status: PrivateVideoStatus.deleteAsPosted,
              entry: entry,
            ),
          ],
        );
        await tester.pump();

        verify(() => actions.deleteVideo(entry.video)).called(1);
        expect(find.text(l10n.shareMenuDeleteCleanupConfirmed), findsNothing);
        expect(find.text(l10n.privateVideoNotice), findsNothing);
        expect(
          find.text(l10n.privateVideoNotFullyHiddenMessage),
          findsOneWidget,
        );
      });

      testWidgets('stays open when deleting it fails', (tester) async {
        await pumpWith(
          tester,
          PrivateVideoState(
            status: PrivateVideoStatus.deleting,
            entry: unposted,
          ),
          then: [
            PrivateVideoState(
              status: PrivateVideoStatus.deleteFailure,
              entry: unposted,
            ),
          ],
        );
        await tester.pump();

        expect(find.text(l10n.shareMenuDeleteFailedGeneric), findsOneWidget);
        verifyNever(() => goRouter.pop<Object?>());
      });
    });

    testWidgets('says when a link names no hidden video', (tester) async {
      await pumpWith(
        tester,
        const PrivateVideoState(status: PrivateVideoStatus.notFound),
      );

      expect(find.text(l10n.privateVideoNotFound), findsOneWidget);
    });

    testWidgets('loads again on request after a failure', (tester) async {
      await pumpWith(
        tester,
        const PrivateVideoState(status: PrivateVideoStatus.loadFailure),
      );
      await tester.tap(find.text(l10n.commonRetry));

      verify(() => cubit.load()).called(1);
    });
  });

  group(PrivateVideoPage, () {
    testWidgets('reads the video again once the signer is online', (
      tester,
    ) async {
      final repository = _MockPrivateVideosRepository();
      final signer = _Capability();
      when(() => repository.find('clip')).thenAnswer((_) async => null);
      await tester.pumpWidget(
        testMaterialApp(
          home: const PrivateVideoPage(dTag: 'clip'),
          additionalOverrides: [
            privateVideosRepositoryProvider.overrideWithValue(repository),
            currentAuthRpcCapabilityProvider.overrideWith(() => signer),
          ],
        ),
      );
      await tester.pump();
      verify(() => repository.find('clip')).called(1);

      signer.set(AuthRpcCapability.rpcReady);
      await tester.pump();

      verify(() => repository.find('clip')).called(1);
    });
  });
}
