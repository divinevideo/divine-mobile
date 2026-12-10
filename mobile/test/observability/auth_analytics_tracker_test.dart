import 'package:analytics/analytics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/observability/auth_analytics_tracker.dart';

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
      final tracker = AuthAnalyticsTracker(analytics: sink);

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
      final tracker = AuthAnalyticsTracker(analytics: sink);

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

    test(
      'sanitizes failure_reason and omits it on non-failure outcomes',
      () async {
        final sink = _RecordingAnalyticsSink();
        final tracker = AuthAnalyticsTracker(analytics: sink);

        tracker.recordCompleted(
          method: AuthAnalyticsMethod.email,
          flow: AuthAnalyticsFlow.signIn,
          outcome: AuthAnalyticsOutcome.failure,
          failureReason: 'invalid credentials: user@example.com should be truncated safely',
        );
        tracker.recordCompleted(
          method: AuthAnalyticsMethod.google,
          flow: AuthAnalyticsFlow.social,
          outcome: AuthAnalyticsOutcome.cancelled,
          newlyRegistered: true,
          failureReason: 'ignored_on_cancel',
        );
        await pumpEventQueue();

        expect(sink.events, hasLength(2));
        final failureParams =
            sink.events[0]['parameters']! as Map<String, Object>;
        expect(failureParams['outcome'], 'failure');
        expect(failureParams['failure_reason'], isA<String>());
        expect(
          (failureParams['failure_reason']! as String).length,
          lessThanOrEqualTo(40),
        );
        expect(
          RegExp(
            r'^[a-zA-Z0-9_]+$',
          ).hasMatch(failureParams['failure_reason']! as String),
          isTrue,
        );

        final cancelParams =
            sink.events[1]['parameters']! as Map<String, Object>;
        expect(cancelParams, {
          'method': 'google',
          'flow': 'social',
          'outcome': 'cancelled',
        });
      },
    );

    test('swallows sink errors without throwing', () async {
      final sink = _RecordingAnalyticsSink()..shouldThrow = true;
      final tracker = AuthAnalyticsTracker(analytics: sink);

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
