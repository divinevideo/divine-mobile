import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/auth_result.dart';
import 'package:openvine/observability/auth_analytics_tracker.dart';
import 'package:unified_logger/unified_logger.dart';

class _RecordingAnalyticsSink implements AnalyticsEventSink {
  final List<Map<String, Object>> events = [];
  int failuresLeft = 0;

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {
    if (failuresLeft > 0) {
      failuresLeft--;
      throw StateError('analytics unavailable');
    }
    events.add({
      'name': name,
      'parameters': Map<String, Object>.from(parameters),
    });
  }

  @override
  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
    Map<String, Object>? parameters,
  }) async {}

  @override
  Future<void> setUserId(String? userId) async {}
}

void main() {
  group(AuthAnalyticsTracker, () {
    test('records started event with bounded method and flow', () async {
      final sink = _RecordingAnalyticsSink();
      final tracker = AuthAnalyticsTracker(
        analytics: sink,
        collectionAllowed: () => true,
      );

      tracker.recordStarted(
        method: AuthAnalyticsMethod.google,
        flow: AuthAnalyticsFlow.social,
      );
      await pumpEventQueue();

      expect(sink.events, [
        {
          'name': 'auth_method_started',
          'parameters': {'method': 'google', 'flow': 'social'},
        },
      ]);
    });

    test('records success with newly_registered flag', () async {
      final sink = _RecordingAnalyticsSink();
      final tracker = AuthAnalyticsTracker(
        analytics: sink,
        collectionAllowed: () => true,
      );

      tracker.recordCompleted(
        method: AuthAnalyticsMethod.apple,
        flow: AuthAnalyticsFlow.social,
        outcome: AuthAnalyticsOutcome.success,
        newlyRegistered: true,
      );
      await pumpEventQueue();

      expect(sink.events, [
        {
          'name': 'auth_method_completed',
          'parameters': {
            'method': 'apple',
            'flow': 'social',
            'outcome': 'success',
            'newly_registered': 1,
          },
        },
      ]);
    });

    test('records only typed failure reasons on failed attempts', () async {
      final sink = _RecordingAnalyticsSink();
      final tracker = AuthAnalyticsTracker(
        analytics: sink,
        collectionAllowed: () => true,
      );

      tracker.recordCompleted(
        method: AuthAnalyticsMethod.email,
        flow: AuthAnalyticsFlow.signIn,
        outcome: AuthAnalyticsOutcome.failure,
        failureReason: AuthAnalyticsFailureReason.sessionActivationFailed,
      );
      tracker.recordCompleted(
        method: AuthAnalyticsMethod.google,
        flow: AuthAnalyticsFlow.social,
        outcome: AuthAnalyticsOutcome.cancelled,
        newlyRegistered: true,
        failureReason: AuthAnalyticsFailureReason.unexpected,
      );
      await pumpEventQueue();

      expect(sink.events, [
        {
          'name': 'auth_method_completed',
          'parameters': {
            'method': 'email',
            'flow': 'sign_in',
            'outcome': 'failure',
            'failure_reason': 'session_activation_failed',
          },
        },
        {
          'name': 'auth_method_completed',
          'parameters': {
            'method': 'google',
            'flow': 'social',
            'outcome': 'cancelled',
          },
        },
      ]);
    });

    test(
      'suppresses starts and completions when collection is denied',
      () async {
        final sink = _RecordingAnalyticsSink();
        var allowed = false;
        final tracker = AuthAnalyticsTracker(
          analytics: sink,
          collectionAllowed: () => allowed,
        );

        tracker.recordStarted(
          method: AuthAnalyticsMethod.apple,
          flow: AuthAnalyticsFlow.social,
        );
        tracker.recordCompleted(
          method: AuthAnalyticsMethod.apple,
          flow: AuthAnalyticsFlow.social,
          outcome: AuthAnalyticsOutcome.success,
        );
        await pumpEventQueue();
        expect(sink.events, isEmpty);

        allowed = true;
        tracker.recordStarted(
          method: AuthAnalyticsMethod.google,
          flow: AuthAnalyticsFlow.social,
        );
        await pumpEventQueue();
        expect(sink.events.single['parameters'], {
          'method': 'google',
          'flow': 'social',
        });
      },
    );

    group('recordNostrSignInResult', () {
      late _RecordingAnalyticsSink sink;
      late AuthAnalyticsTracker tracker;

      setUp(() {
        sink = _RecordingAnalyticsSink();
        tracker = AuthAnalyticsTracker(
          analytics: sink,
          collectionAllowed: () => true,
        );
      });

      test('records a sign-in that is never a new registration', () async {
        tracker.recordNostrSignInResult(
          method: AuthAnalyticsMethod.nostrKey,
          success: true,
        );
        await pumpEventQueue();

        expect(sink.events.single['parameters'], {
          'method': 'nostr_key',
          'flow': 'sign_in',
          'outcome': 'success',
          'newly_registered': 0,
        });
      });

      test(
        'falls back to a generic reason for an unexplained failure',
        () async {
          tracker.recordNostrSignInResult(
            method: AuthAnalyticsMethod.nostrAmber,
            success: false,
          );
          await pumpEventQueue();

          expect(sink.events.single['parameters'], {
            'method': 'nostr_amber',
            'flow': 'sign_in',
            'outcome': 'failure',
            'failure_reason': 'nostr_sign_in_failed',
          });
        },
      );

      test('keeps the reason the sign-in reported', () async {
        tracker.recordNostrSignInResult(
          method: AuthAnalyticsMethod.nostrBunker,
          success: false,
          failureReason: AuthFailureReason.accountCleanupFailed,
        );
        await pumpEventQueue();

        expect(sink.events.single['parameters'], {
          'method': 'nostr_bunker',
          'flow': 'sign_in',
          'outcome': 'failure',
          'failure_reason': 'accountCleanupFailed',
        });
      });
    });

    test('keeps sending after a delivery fails', () async {
      final sink = _RecordingAnalyticsSink()..failuresLeft = 1;
      final tracker = AuthAnalyticsTracker(
        analytics: sink,
        collectionAllowed: () => true,
      );

      tracker
        ..recordStarted(
          method: AuthAnalyticsMethod.email,
          flow: AuthAnalyticsFlow.signUp,
        )
        ..recordStarted(
          method: AuthAnalyticsMethod.google,
          flow: AuthAnalyticsFlow.social,
        );
      await pumpEventQueue();

      expect(sink.failuresLeft, isZero);
      expect(sink.events, [
        {
          'name': 'auth_method_started',
          'parameters': {'method': 'google', 'flow': 'social'},
        },
      ]);
    });

    test('names the error type when an event cannot be sent', () async {
      await LogCaptureService().clearAllLogs();
      final sink = _RecordingAnalyticsSink();
      final tracker = AuthAnalyticsTracker(
        analytics: sink,
        collectionAllowed: () => throw StateError('stored consent unreadable'),
      );

      tracker.recordStarted(
        method: AuthAnalyticsMethod.email,
        flow: AuthAnalyticsFlow.signIn,
      );
      await pumpEventQueue();

      final warnings = LogCaptureService()
          .getRecentLogs(minLevel: LogLevel.warning)
          .map((entry) => entry.message)
          .where((message) => message.contains('Auth analytics'));
      expect(warnings, [
        'Auth analytics delivery failed (event=auth_method_started, error=StateError)',
      ]);
      expect(sink.events, isEmpty);
    });

    test(
      'awaits syncAuthenticatedIdentity before logging a successful '
      'auth_method_completed event',
      () async {
        final sink = _RecordingAnalyticsSink();
        final order = <String>[];
        final identityReady = Completer<void>();
        final tracker = AuthAnalyticsTracker(
          analytics: sink,
          collectionAllowed: () => true,
          syncAuthenticatedIdentity: () async {
            order.add('sync_start');
            await identityReady.future;
            order.add('sync_done');
          },
        );

        tracker.recordCompleted(
          method: AuthAnalyticsMethod.apple,
          flow: AuthAnalyticsFlow.social,
          outcome: AuthAnalyticsOutcome.success,
          newlyRegistered: true,
        );
        await pumpEventQueue();

        expect(order, ['sync_start']);
        expect(sink.events, isEmpty);

        identityReady.complete();
        await pumpEventQueue();

        expect(order, ['sync_start', 'sync_done']);
        expect(sink.events, hasLength(1));
        expect(sink.events.single['name'], 'auth_method_completed');
      },
    );

    test(
      'skips syncAuthenticatedIdentity for started and non-success outcomes',
      () async {
        final sink = _RecordingAnalyticsSink();
        var syncCalls = 0;
        final tracker = AuthAnalyticsTracker(
          analytics: sink,
          collectionAllowed: () => true,
          syncAuthenticatedIdentity: () async => syncCalls++,
        );

        tracker
          ..recordStarted(
            method: AuthAnalyticsMethod.google,
            flow: AuthAnalyticsFlow.social,
          )
          ..recordCompleted(
            method: AuthAnalyticsMethod.google,
            flow: AuthAnalyticsFlow.social,
            outcome: AuthAnalyticsOutcome.cancelled,
          )
          ..recordCompleted(
            method: AuthAnalyticsMethod.google,
            flow: AuthAnalyticsFlow.social,
            outcome: AuthAnalyticsOutcome.failure,
            failureReason: AuthAnalyticsFailureReason.unexpected,
          );
        await pumpEventQueue();

        expect(syncCalls, 0);
        expect(sink.events, hasLength(3));
      },
    );

    test(
      'still logs auth_method_completed if syncAuthenticatedIdentity throws',
      () async {
        await LogCaptureService().clearAllLogs();
        final sink = _RecordingAnalyticsSink();
        final tracker = AuthAnalyticsTracker(
          analytics: sink,
          collectionAllowed: () => true,
          syncAuthenticatedIdentity: () async =>
              throw StateError('identity sync unavailable'),
        );

        tracker.recordCompleted(
          method: AuthAnalyticsMethod.email,
          flow: AuthAnalyticsFlow.signUp,
          outcome: AuthAnalyticsOutcome.success,
          newlyRegistered: true,
        );
        await pumpEventQueue();

        expect(sink.events, hasLength(1));
        expect(sink.events.single['name'], 'auth_method_completed');
        final warnings = LogCaptureService()
            .getRecentLogs(minLevel: LogLevel.warning)
            .map((entry) => entry.message)
            .where((message) => message.contains('identity sync failed'));
        expect(warnings, [
          'Auth analytics identity sync failed (event=auth_method_completed, error=StateError)',
        ]);
      },
    );
  });
}
