import 'package:analytics/analytics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/observability/auth_analytics_tracker.dart';
import 'package:unified_logger/unified_logger.dart';

class _RecordingAnalyticsSink implements AnalyticsEventSink {
  final List<Map<String, Object>> events = [];
  bool shouldThrow = false;

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {
    if (shouldThrow) throw StateError('analytics unavailable');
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
  group('AuthAnalyticsTracker', () {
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

    test('swallows sink errors without throwing', () async {
      final sink = _RecordingAnalyticsSink()..shouldThrow = true;
      final tracker = AuthAnalyticsTracker(
        analytics: sink,
        collectionAllowed: () => true,
      );

      expect(
        () => tracker.recordStarted(
          method: AuthAnalyticsMethod.email,
          flow: AuthAnalyticsFlow.signUp,
        ),
        returnsNormally,
      );
      await pumpEventQueue();
      expect(sink.events, isEmpty);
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

    test('noop tracker does nothing', () async {
      const tracker = AuthAnalyticsTracker.noop();
      tracker.recordStarted(
        method: AuthAnalyticsMethod.nostrAmber,
        flow: AuthAnalyticsFlow.signIn,
      );
      tracker.recordCompleted(
        method: AuthAnalyticsMethod.nostrAmber,
        flow: AuthAnalyticsFlow.signIn,
        outcome: AuthAnalyticsOutcome.success,
      );
      await pumpEventQueue();
    });
  });
}
