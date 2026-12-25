import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/hashtag_subscription_repository_provider.dart';
import 'package:openvine/screens/hashtag_feed_screen.dart';
import 'package:openvine/services/hashtag_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockHashtagService extends Mock implements HashtagService {}

class _MockVideosRepository extends Mock implements VideosRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(<String>[]);
  });

  group('HashtagFeedScreen startup contract', () {
    late _MockHashtagService mockHashtagService;
    late _MockVideosRepository mockVideosRepository;

    setUp(() {
      mockHashtagService = _MockHashtagService();
      mockVideosRepository = _MockVideosRepository();
      when(
        () => mockHashtagService.subscribeToHashtagVideos(
          any(),
          refresh: any(named: 'refresh'),
        ),
      ).thenAnswer((_) async {});

      when(() => mockHashtagService.getVideosByHashtags(any())).thenReturn([]);
    });

    Widget buildTestWidget(String hashtag) {
      return ProviderScope(
        overrides: [
          videoEventServiceProvider.overrideWithValue(_MockVideoEventService()),
          hashtagSubscriptionRepositoryProvider.overrideWithValue(null),
          hashtagServiceProvider.overrideWith((ref) => mockHashtagService),
          videosRepositoryProvider.overrideWithValue(mockVideosRepository),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HashtagFeedScreen(hashtag: hashtag),
        ),
      );
    }

    testWidgets(
      'keeps loading until the initial source answers, then shows empty state even if websocket subscribe hangs',
      (tester) async {
        final subscribeCompleter = Completer<void>();
        final feedCompleter = Completer<HashtagFeedVideosResult>();
        addTearDown(() {
          if (!subscribeCompleter.isCompleted) {
            subscribeCompleter.complete();
          }
          if (!feedCompleter.isCompleted) {
            feedCompleter.complete(
              const HashtagFeedVideosResult.success(<VideoEvent>[]),
            );
          }
        });

        when(
          () => mockVideosRepository.getHashtagFeedVideos(
            hashtag: any(named: 'hashtag'),
          ),
        ).thenAnswer((_) => feedCompleter.future);
        when(
          () => mockHashtagService.subscribeToHashtagVideos(any()),
        ).thenAnswer((_) => subscribeCompleter.future);

        await tester.pumpWidget(buildTestWidget('nostr'));

        expect(find.text('Loading videos about #nostr...'), findsOneWidget);

        await tester.pump();
        await tester.pump();

        expect(find.text('Loading videos about #nostr...'), findsOneWidget);
        expect(find.text('No videos found for #nostr'), findsNothing);
        // Relay startup must not sit behind the pending REST request.
        verify(() => mockHashtagService.subscribeToHashtagVideos(['nostr']))
            .called(1);

        feedCompleter.complete(
          const HashtagFeedVideosResult.success(<VideoEvent>[]),
        );

        await tester.pump();
        await tester.pump();

        expect(find.text('Loading videos about #nostr...'), findsNothing);
        expect(find.text('No videos found for #nostr'), findsOneWidget);
      },
    );

    testWidgets('failed request shows retry instead of claiming no videos', (
      tester,
    ) async {
      when(
        () => mockVideosRepository.getHashtagFeedVideos(
          hashtag: any(named: 'hashtag'),
        ),
      ).thenAnswer((_) async => const HashtagFeedVideosResult.failure());
      when(() => mockHashtagService.subscribeToHashtagVideos(any()))
          .thenAnswer((_) async {});
      await tester.pumpWidget(buildTestWidget('nostr'));
      await tester.pump();
      await tester.pump();
      expect(find.text('No videos found for #nostr'), findsNothing);
      expect(find.text('Failed to load videos'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      when(
        () => mockVideosRepository.getHashtagFeedVideos(
          hashtag: any(named: 'hashtag'),
        ),
      ).thenAnswer((_) async => const HashtagFeedVideosResult.success([]));
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Failed to load videos'), findsNothing);
      expect(find.text('No videos found for #nostr'), findsOneWidget);
    });

    testWidgets('Retry asks the relays again', (tester) async {
      when(
        () => mockVideosRepository.getHashtagFeedVideos(
          hashtag: any(named: 'hashtag'),
        ),
      ).thenAnswer((_) async => const HashtagFeedVideosResult.failure());
      Future<void> refresh() => mockHashtagService.subscribeToHashtagVideos([
        'nostr',
      ], refresh: true);
      await tester.pumpWidget(buildTestWidget('nostr'));
      await tester.pump();
      await tester.pump();
      verifyNever(refresh);

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.commonRetry));
      await tester.pump();

      verify(refresh).called(1);
    });

    testWidgets('logs a failed initial load instead of leaking it', (
      tester,
    ) async {
      final logCapture = LogCaptureService();
      await logCapture.clearAllLogs();
      addTearDown(logCapture.clearAllLogs);
      when(
        () => mockVideosRepository.getHashtagFeedVideos(
          hashtag: any(named: 'hashtag'),
        ),
      ).thenAnswer(
        (_) => Future<HashtagFeedVideosResult>.error(
          Exception('feed unavailable'),
        ),
      );

      await tester.pumpWidget(buildTestWidget('nostr'));
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      final failures = logCapture
          .getRecentLogs()
          .where(
            (entry) =>
                entry.name == 'HashtagFeedScreen' &&
                entry.level == LogLevel.error,
          )
          .toList();
      expect(failures, hasLength(1));
      expect(failures.single.category, LogCategory.video);
      expect(
        failures.single.message,
        'Failed to load hashtag videos: Exception: feed unavailable',
      );
    });
  });
}
