// ABOUTME: Tests that EOSE with zero events notifies listeners, fixing the
// ABOUTME: infinite spinner bug (#1906, #2115), and issues no further query.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart'
    show VideoVisibilityPolicy;

class _MockNostrClient extends Mock implements NostrClient {}

const _profileAuthor =
    '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
  });

  group('VideoEventService EOSE with empty results', () {
    late VideoEventService videoEventService;
    late _MockNostrClient mockNostrService;

    setUp(() async {
      mockNostrService = _MockNostrClient();

      when(() => mockNostrService.isInitialized).thenReturn(true);
      when(() => mockNostrService.connectedRelayCount).thenReturn(1);
      when(
        () => mockNostrService.configuredRelays,
      ).thenReturn(['wss://relay.example.com']);
      when(
        () => mockNostrService.connectedRelays,
      ).thenReturn(['wss://relay.example.com']);
      when(
        () => mockNostrService.queryEvents(any()),
      ).thenAnswer((_) async => <Event>[]);
      when(mockNostrService.getRelayStats).thenAnswer((_) async => null);

      videoEventService = VideoEventService(
        mockNostrService,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: const VideoVisibilityPolicy(),
      );

      await LogCaptureService().clearAllLogs();
    });

    tearDown(() {
      videoEventService.dispose();
    });

    test('should notify listeners when EOSE arrives with zero events', () {
      void Function()? capturedOnEose;
      final controller = StreamController<Event>();
      addTearDown(controller.close);

      when(
        () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
      ).thenAnswer((invocation) {
        capturedOnEose = invocation.namedArguments[#onEose] as void Function()?;
        return controller.stream;
      });

      fakeAsync((async) {
        unawaited(
          videoEventService.subscribeToVideoFeed(
            subscriptionType: SubscriptionType.hashtag,
            hashtags: ['empty'],
          ),
        );

        async.flushMicrotasks();

        var notified = false;
        videoEventService.addListener(() => notified = true);

        // Fire EOSE with zero events
        capturedOnEose!();
        async.flushMicrotasks();

        expect(
          notified,
          isTrue,
          reason:
              'Listeners should be notified so UI transitions from '
              'spinner to empty state',
        );
      });
    });

    test(
      'does not issue relay queries while diagnosing an empty profile feed',
      () async {
        void Function()? capturedOnEose;
        final controller = StreamController<Event>();
        addTearDown(controller.close);

        when(
          () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
        ).thenAnswer((invocation) {
          capturedOnEose =
              invocation.namedArguments[#onEose] as void Function()?;
          return controller.stream;
        });

        await videoEventService.subscribeToVideoFeed(
          subscriptionType: SubscriptionType.profile,
          authors: const [_profileAuthor],
          includeReposts: true,
          limit: 250,
        );

        capturedOnEose!();
        await pumpEventQueue();

        verifyNever(() => mockNostrService.queryEvents(any()));
      },
    );

    test(
      'logs that empty-feed diagnostics do not issue a follow-up query',
      () async {
        void Function()? capturedOnEose;
        final controller = StreamController<Event>();
        addTearDown(controller.close);

        when(
          () => mockNostrService.subscribe(any(), onEose: any(named: 'onEose')),
        ).thenAnswer((invocation) {
          capturedOnEose =
              invocation.namedArguments[#onEose] as void Function()?;
          return controller.stream;
        });

        await videoEventService.subscribeToVideoFeed(
          subscriptionType: SubscriptionType.profile,
          authors: const [_profileAuthor],
        );

        capturedOnEose!();
        await pumpEventQueue();

        final logs = LogCaptureService().getRecentLogs();
        expect(
          logs.where(
            (entry) =>
                entry.level == LogLevel.info &&
                entry.message.contains('no follow-up relay query issued'),
          ),
          isNotEmpty,
        );
      },
    );
  });
}
