import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/watch_history/watch_history_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/screens/watch_history/watch_history_screen.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/go_router.dart';
import '../../helpers/stub_video_visibility.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockWatchHistoryCubit extends MockCubit<WatchHistoryState>
    implements WatchHistoryCubit {}

class _MockSeenVideosService extends Mock implements SeenVideosService {}

class _MockVideosRepository extends Mock implements VideosRepository {}

void main() {
  group(WatchHistoryScreen, () {
    testWidgets('keeps the cubit the player pages through when a creator is '
        'blocked from it', (tester) async {
      final seenVideosService = _MockSeenVideosService();
      final videosRepository = _MockVideosRepository();
      final watched = [_video('a'), _video('b', author: 2)];
      final blocked = <String>{};
      when(seenVideosService.initialize).thenAnswer((_) async {});
      when(
        seenVideosService.getSeenVideoIdsByRecency,
      ).thenAnswer((_) => ['a', 'b']);
      stubVideoVisibility(
        videosRepository,
        visibilityPolicy: VideoVisibilityPolicy(
          isAuthorBlocked: blocked.contains,
        ),
      );
      when(
        () => videosRepository.getVideosForList(
          any(),
          includeFeedShape: false,
          requireApi: true,
        ),
      ).thenAnswer(
        (_) async => [
          for (final video in watched)
            if (!blocked.contains(video.pubkey)) video,
        ],
      );
      await tester.pumpWidget(
        testProviderScope(
          additionalOverrides: [
            seenVideosServiceProvider.overrideWithValue(seenVideosService),
            videosRepositoryProvider.overrideWithValue(videosRepository),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: WatchHistoryScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      final view = tester.element(find.byType(WatchHistoryView));
      final cubit = view.read<WatchHistoryCubit>();
      expect(cubit.state.videos, hasLength(2));
      final navigator = Navigator.of(view)
        ..push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
      await tester.pumpAndSettle();

      blocked.add(watched.first.pubkey);
      ProviderScope.containerOf(
        view,
      ).read(blocklistVersionProvider.notifier).increment();
      await tester.pumpAndSettle();

      expect(cubit.isClosed, isFalse);
      expect(cubit.state.videos.map((video) => video.id), ['b']);
      navigator.pop();
      await tester.pumpAndSettle();
      expect(view.read<WatchHistoryCubit>(), same(cubit));
    });
  });

  group(WatchHistoryView, () {
    late _MockWatchHistoryCubit cubit;
    final l10n = lookupAppLocalizations(const Locale('en'));
    final videos = [_video('a'), _video('b')];
    final loaded = WatchHistoryState(
      status: WatchHistoryStatus.loaded,
      videos: videos,
      videoIds: const ['a', 'b'],
      nextOffset: 2,
    );

    setUp(() {
      cubit = _MockWatchHistoryCubit();
      when(cubit.load).thenAnswer((_) async {});
      when(cubit.clear).thenAnswer((_) async {});
    });

    Widget buildSubject() => testMaterialApp(
      home: BlocProvider<WatchHistoryCubit>.value(
        value: cubit,
        child: const WatchHistoryView(),
      ),
    );

    Finder clearButton() => find.bySemanticsLabel(l10n.watchHistoryClearLabel);

    group('renders', () {
      testWidgets('an empty state without a clear button when nothing was '
          'watched', (tester) async {
        when(() => cubit.state).thenReturn(
          const WatchHistoryState(status: WatchHistoryStatus.loaded),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.text(l10n.watchHistoryEmptyTitle), findsOneWidget);
        expect(clearButton(), findsNothing);
      });

      testWidgets('a snackbar when clearing fails', (tester) async {
        whenListen(
          cubit,
          Stream.value(loaded.copyWith(clearFailures: 1)),
          initialState: loaded,
        );

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.text(l10n.watchHistoryClearFailed), findsOneWidget);
      });
    });

    group('interactions', () {
      testWidgets('retries a failed load', (tester) async {
        when(() => cubit.state).thenReturn(
          const WatchHistoryState(status: WatchHistoryStatus.failure),
        );

        await tester.pumpWidget(buildSubject());
        await tester.tap(find.text(l10n.commonRetry));

        verify(cubit.load).called(1);
      });

      testWidgets('clears the history once confirmed', (tester) async {
        when(() => cubit.state).thenReturn(loaded);
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        await tester.tap(clearButton());
        await tester.pumpAndSettle();
        expect(find.text(l10n.watchHistoryClearConfirmMessage), findsOneWidget);
        await tester.tap(
          find.widgetWithText(
            DivineButton,
            l10n.watchHistoryClearConfirmButton,
          ),
        );
        await tester.pumpAndSettle();

        verify(cubit.clear).called(1);
      });

      testWidgets('keeps the history when the viewer cancels', (tester) async {
        when(() => cubit.state).thenReturn(loaded);
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        await tester.tap(clearButton());
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(DivineButton, l10n.commonCancel));
        await tester.pumpAndSettle();

        verifyNever(cubit.clear);
        expect(find.text(l10n.watchHistoryClearConfirmMessage), findsNothing);
      });

      testWidgets('opens the tapped video', (tester) async {
        when(() => cubit.state).thenReturn(loaded);
        final router = MockGoRouter();
        when(
          () => router.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) async {});
        await tester.pumpWidget(
          testMaterialApp(
            home: MockGoRouterProvider(
              goRouter: router,
              child: BlocProvider<WatchHistoryCubit>.value(
                value: cubit,
                child: const WatchHistoryView(),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.byKey(ValueKey(videos[1].id)));
        await tester.pump();

        final args =
            verify(
                  () => router.push<void>(
                    any(),
                    extra: captureAny(named: 'extra'),
                  ),
                ).captured.single
                as PooledFullscreenVideoFeedArgs;
        addTearDown(() => args.tileOrigin?.takeImage()?.dispose());
        expect(args.initialVideoId, videos[1].id);
        expect(args.initialIndex, 1);
      });
    });
  });
}

VideoEvent _video(String id, {int author = 1}) => VideoEvent(
  id: id,
  pubkey: testPubkeyFromSeed(author),
  createdAt: 1700000000,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
  videoUrl: 'https://example.com/$id.mp4',
  vineId: id,
);
