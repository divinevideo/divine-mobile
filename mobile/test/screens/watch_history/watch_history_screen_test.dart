import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/watch_history/watch_history_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/screens/watch_history/watch_history_screen.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockWatchHistoryCubit extends MockCubit<WatchHistoryState>
    implements WatchHistoryCubit {}

void main() {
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

VideoEvent _video(String id) => VideoEvent(
  id: id,
  pubkey: testPubkeyFromSeed(1),
  createdAt: 1700000000,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
  videoUrl: 'https://example.com/$id.mp4',
  vineId: id,
);
