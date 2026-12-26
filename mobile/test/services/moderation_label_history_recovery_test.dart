// ABOUTME: Verifies lifecycle-owned recovery of incomplete moderation history.
// ABOUTME: Exercises coalescing, bounded retry timing and cancellation.
import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/subscription.dart';
import 'package:openvine/services/moderation_label_history_recovery.dart';

void main() {
  final first = '11' * 32;
  final second = '22' * 32;

  group('ModerationLabelTailRecovery', () {
    test('retry delays are bounded and healthy traffic resets the backoff', () {
      fakeAsync((async) {
        var calls = 0;
        final recovery = ModerationLabelTailRecovery(
          initialDelay: const Duration(seconds: 2),
          maxDelay: const Duration(seconds: 8),
          isCurrent: (generation) => generation == 1,
          intendedRelays: () => const [],
          reconnect: () => calls++,
        );
        for (final delay in [2, 4, 8, 8]) {
          expect(recovery.schedule(1), isTrue);
          expect(recovery.schedule(1), isFalse);
          final previous = calls;
          async.elapse(Duration(seconds: delay - 1));
          expect(calls, previous);
          async.elapse(const Duration(seconds: 1));
          expect(calls, previous + 1);
        }
        recovery.resetBackoff();
        expect(recovery.schedule(1), isTrue);
        async.elapse(const Duration(seconds: 2));
        expect(calls, 5);
        recovery.dispose();
      });
    });
    test('only current accepted refusal coverage resets its retry backoff', () {
      fakeAsync((async) {
        var generation = 1;
        var calls = 0;
        const healthy = 'wss://healthy.example';
        const refused = 'wss://refused.example';
        SubscriptionCoverage coverage(SubscriptionRelayCoverageState? state) =>
            SubscriptionCoverage(
              deliveredEventCount: 0,
              relays: {
                healthy: const SubscriptionRelayCoverage(
                  connectionGeneration: 1,
                  requestRevision: 0,
                  state: SubscriptionRelayCoverageState.complete,
                ),
                if (state != null)
                  refused: SubscriptionRelayCoverage(
                    connectionGeneration: 1,
                    requestRevision: 0,
                    state: state,
                  ),
              },
            );
        final recovery = ModerationLabelTailRecovery(
          initialDelay: const Duration(seconds: 2),
          maxDelay: const Duration(seconds: 8),
          isCurrent: (value) => value == generation,
          intendedRelays: () => const [healthy, refused],
          reconnect: () => calls++,
        );
        recovery.beginRequest([healthy, refused]);
        recovery.observeCoverage(
          1,
          coverage(SubscriptionRelayCoverageState.closed),
        );
        recovery.resetBackoff();
        async.elapse(const Duration(seconds: 2));
        expect(calls, 1);
        generation++;
        recovery.beginRequest([healthy, refused]);
        // Even accepted evidence from the retired request cannot clear it.
        recovery.observeCoverage(
          1,
          coverage(SubscriptionRelayCoverageState.complete),
        );
        for (final state in [
          null,
          SubscriptionRelayCoverageState.pending,
          SubscriptionRelayCoverageState.disconnected,
        ]) {
          recovery.observeCoverage(2, coverage(state));
          recovery.resetBackoff();
        }
        async.elapse(const Duration(seconds: 3));
        expect(calls, 1);
        async.elapse(const Duration(seconds: 1));
        expect(calls, 2);
        recovery.observeCoverage(
          2,
          coverage(SubscriptionRelayCoverageState.authBlocked),
        );
        recovery.observeCoverage(
          2,
          coverage(SubscriptionRelayCoverageState.possiblyCapped),
        );
        async.elapse(const Duration(minutes: 1));
        expect(
          calls,
          2,
          reason: 'accepted current coverage cancels refusal retry',
        );
        recovery.schedule(2);
        async.elapse(const Duration(seconds: 2));
        expect(calls, 3);
        recovery.dispose();
      });
    });
    test('retiring the intended cohort cancels remembered refusal retries', () {
      fakeAsync((async) {
        var calls = 0;
        const relay = 'wss://refused.example';
        final recovery = ModerationLabelTailRecovery(
          initialDelay: const Duration(seconds: 2),
          maxDelay: const Duration(seconds: 8),
          isCurrent: (_) => true,
          intendedRelays: () => const [relay],
          reconnect: () => calls++,
        );
        recovery.beginRequest([relay]);
        recovery.observeCoverage(
          1,
          SubscriptionCoverage(
            deliveredEventCount: 0,
            relays: const {
              relay: SubscriptionRelayCoverage(
                connectionGeneration: 1,
                requestRevision: 0,
                state: SubscriptionRelayCoverageState.closed,
              ),
            },
          ),
        );
        recovery.beginRequest([]);
        async.elapse(const Duration(minutes: 1));
        expect(calls, 0);
        recovery.beginRequest([relay]);
        recovery.schedule(2);
        async.elapse(const Duration(seconds: 2));
        expect(calls, 1);
        recovery.dispose();
      });
    });
    test('configured and coverage URL aliases share one refusal ledger', () {
      fakeAsync((async) {
        var calls = 0;
        const relay = 'wss://refused.example';
        final recovery = ModerationLabelTailRecovery(
          initialDelay: const Duration(seconds: 2),
          maxDelay: const Duration(seconds: 8),
          isCurrent: (_) => true,
          intendedRelays: () => const [' wss://refused.example/ '],
          reconnect: () => calls++,
        );
        recovery.beginRequest([' wss://refused.example/ ']);
        recovery.observeCoverage(
          1,
          SubscriptionCoverage(
            deliveredEventCount: 0,
            relays: const {
              relay: SubscriptionRelayCoverage(
                connectionGeneration: 1,
                requestRevision: 0,
                state: SubscriptionRelayCoverageState.closed,
              ),
            },
          ),
        );
        async.elapse(const Duration(seconds: 2));
        expect(calls, 1);
        recovery.beginRequest(['refused.example']);
        recovery.observeCoverage(
          1,
          SubscriptionCoverage(
            deliveredEventCount: 0,
            relays: const {
              'wss://refused.example/': SubscriptionRelayCoverage(
                connectionGeneration: 1,
                requestRevision: 0,
                state: SubscriptionRelayCoverageState.pending,
              ),
            },
          ),
        );
        recovery.resetBackoff();
        async.elapse(const Duration(seconds: 3));
        expect(calls, 1);
        async.elapse(const Duration(seconds: 1));
        expect(calls, 2);
        recovery.dispose();
      });
    });
    test('retired generations, cancellation and disposal cannot reconnect', () {
      fakeAsync((async) {
        var generation = 1;
        var calls = 0;
        final recovery = ModerationLabelTailRecovery(
          initialDelay: const Duration(seconds: 2),
          maxDelay: const Duration(seconds: 8),
          isCurrent: (value) => value == generation,
          intendedRelays: () => const [],
          reconnect: () => calls++,
        );
        expect(recovery.schedule(generation), isTrue);
        generation++;
        async.elapse(const Duration(seconds: 8));
        expect(calls, 0);
        expect(recovery.schedule(1), isFalse);
        expect(recovery.schedule(generation), isTrue);
        recovery.cancel();
        async.elapse(const Duration(seconds: 8));
        expect(calls, 0);
        expect(recovery.schedule(generation), isTrue);
        recovery.dispose();
        async.elapse(const Duration(seconds: 8));
        expect(calls, 0);
        expect(recovery.schedule(generation), isFalse);
      });
    });
  });

  group('boundedLabelRecoveryDelay', () {
    test('zero or negative base delays remain immediate', () {
      for (final base in [Duration.zero, const Duration(seconds: -1)]) {
        expect(
          boundedLabelRecoveryDelay(
            baseDelay: base,
            maxDelay: const Duration(minutes: 1),
            attempt: 1000000000,
          ),
          Duration.zero,
        );
      }
    });

    test('doubling clamps even with a very large retry attempt', () {
      const maximum = Duration(seconds: 5);
      for (final entry in {0: 2, 1: 4, 2: 5, 1000000000: 5}.entries) {
        expect(
          boundedLabelRecoveryDelay(
            baseDelay: const Duration(seconds: 2),
            maxDelay: maximum,
            attempt: entry.key,
          ),
          Duration(seconds: entry.value),
        );
      }
      expect(
        boundedLabelRecoveryDelay(
          baseDelay: const Duration(seconds: 10),
          maxDelay: maximum,
          attempt: 0,
        ),
        maximum,
      );
      expect(
        boundedLabelRecoveryDelay(
          baseDelay: const Duration(microseconds: 4000000000000000000),
          maxDelay: const Duration(microseconds: 8000000000000000000),
          attempt: 1000000000,
        ),
        const Duration(microseconds: 8000000000000000000),
      );
    });
  });

  group('ModerationLabelHistoryRecovery', () {
    test('a fresh settled epoch starts immediately but failures back off', () {
      fakeAsync((async) {
        var calls = 0;
        final recovery = ModerationLabelHistoryRecovery(
          reload: (_) async => ++calls < 2 ? {first} : {},
        );
        recovery.request([first], immediately: true);
        async.flushMicrotasks();
        expect(calls, 1);
        async.elapse(const Duration(seconds: 3));
        expect(calls, 1);
        async.elapse(const Duration(seconds: 1));
        expect(calls, 2);
        async.elapse(const Duration(days: 1));
        expect(calls, 2);
        recovery.dispose();
      });
    });

    test('duplicate requests coalesce before the initial delay', () {
      fakeAsync((async) {
        final calls = <Set<String>>[];
        final recovery = ModerationLabelHistoryRecovery(
          reload: (pubkeys) async {
            calls.add(pubkeys);
            return {};
          },
        );
        recovery.request([first]);
        recovery.request([first, second]);
        async.elapse(const Duration(seconds: 1));
        expect(calls, isEmpty);
        async.elapse(const Duration(seconds: 1));
        expect(calls, [
          <String>{first, second},
        ]);
        async.elapse(const Duration(minutes: 5));
        expect(calls, hasLength(1));
        recovery.dispose();
      });
    });

    test('requests during a reload survive without overlapping calls', () {
      fakeAsync((async) {
        final calls = <Set<String>>[];
        final inFlight = Completer<Set<String>>();
        final recovery = ModerationLabelHistoryRecovery(
          reload: (pubkeys) {
            calls.add(pubkeys);
            return calls.length == 1
                ? inFlight.future
                : Future.value(<String>{});
          },
        );
        recovery.request([first]);
        async.elapse(const Duration(seconds: 2));
        expect(calls, [
          <String>{first},
        ]);
        recovery.request([first, second]);
        async.elapse(const Duration(minutes: 5));
        expect(calls, hasLength(1));
        inFlight.complete({});
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 1));
        expect(calls, hasLength(1));
        async.elapse(const Duration(seconds: 1));
        expect(calls, [
          <String>{first},
          <String>{first, second},
        ]);
        recovery.dispose();
      });
    });

    test('incomplete batches back off to the cap and eventually recover', () {
      fakeAsync((async) {
        final calls = <Set<String>>[];
        final recovery = ModerationLabelHistoryRecovery(
          initialDelay: const Duration(seconds: 1),
          maxDelay: const Duration(seconds: 4),
          reload: (pubkeys) async {
            calls.add(pubkeys);
            return calls.length < 4 ? {first} : {};
          },
        );
        recovery.request([first, second]);
        async.elapse(const Duration(seconds: 1));
        expect(calls, [
          <String>{first, second},
        ]);
        async.elapse(const Duration(seconds: 1));
        expect(calls, hasLength(1));
        async.elapse(const Duration(seconds: 1));
        expect(calls, [
          <String>{first, second},
          <String>{first},
        ]);
        async.elapse(const Duration(seconds: 3));
        expect(calls, hasLength(2));
        async.elapse(const Duration(seconds: 1));
        expect(calls, hasLength(3));
        async.elapse(const Duration(seconds: 3));
        expect(calls, hasLength(3));
        async.elapse(const Duration(seconds: 1));
        expect(calls, hasLength(4));
        expect(calls.skip(1), everyElement(<String>{first}));
        async.elapse(const Duration(minutes: 5));
        expect(calls, hasLength(4));

        recovery.request([second]);
        async.elapse(const Duration(seconds: 1));
        expect(calls, hasLength(5));
        expect(calls.last, {second});
        recovery.dispose();
      });
    });

    test('an unexpected exception retains the batch for retry', () {
      fakeAsync((async) {
        final calls = <Set<String>>[];
        final recovery = ModerationLabelHistoryRecovery(
          reload: (pubkeys) async {
            calls.add(pubkeys);
            if (calls.length == 1) throw StateError('network unavailable');
            return {};
          },
        );
        recovery.request([first, second]);
        async.elapse(const Duration(seconds: 2));
        expect(calls, [
          <String>{first, second},
        ]);
        async.elapse(const Duration(seconds: 3));
        expect(calls, hasLength(1));
        async.elapse(const Duration(seconds: 1));
        expect(calls, [
          <String>{first, second},
          <String>{first, second},
        ]);
        recovery.dispose();
      });
    });

    test('disposing a scheduled recovery cancels its owned timer', () {
      fakeAsync((async) {
        var calls = 0;
        final recovery = ModerationLabelHistoryRecovery(
          reload: (_) async {
            calls++;
            return {};
          },
        );
        recovery.request([first]);
        expect(async.nonPeriodicTimerCount, 1);
        recovery.dispose();
        async.flushMicrotasks();
        expect(async.nonPeriodicTimerCount, 0);
        recovery.request([second]);
        async.elapse(const Duration(minutes: 5));
        expect(calls, 0);
      });
    });

    test('disposing during a reload discards late retry results', () {
      fakeAsync((async) {
        var calls = 0;
        final inFlight = Completer<Set<String>>();
        final recovery = ModerationLabelHistoryRecovery(
          reload: (_) {
            calls++;
            return inFlight.future;
          },
        );
        recovery.request([first]);
        async.elapse(const Duration(seconds: 2));
        expect(calls, 1);
        recovery.request([second]);
        recovery.dispose();
        inFlight.complete({first});
        async.flushMicrotasks();
        expect(async.nonPeriodicTimerCount, 0);
        async.elapse(const Duration(minutes: 5));
        expect(calls, 1);
      });
    });

    test('removing a pending identity suppresses its recovery', () {
      fakeAsync((async) {
        final calls = <Set<String>>[];
        final recovery = ModerationLabelHistoryRecovery(
          reload: (pubkeys) async {
            calls.add(pubkeys);
            return {};
          },
        );
        recovery.request([first, second]);
        recovery.remove(first);
        async.elapse(const Duration(seconds: 2));
        expect(calls, [
          <String>{second},
        ]);
        recovery.request([first]);
        recovery.remove(first);
        async.elapse(const Duration(minutes: 5));
        expect(calls, hasLength(1));
        recovery.request([second]);
        async.elapse(const Duration(seconds: 2));
        expect(calls, [
          <String>{second},
          <String>{second},
        ]);
        recovery.dispose();
      });
    });

    test('rejects delays that would spin or invert the retry bound', () {
      Future<Set<String>> reload(Set<String> _) async => {};
      for (final delay in [Duration.zero, const Duration(seconds: -1)]) {
        expect(
          () => ModerationLabelHistoryRecovery(
            reload: reload,
            initialDelay: delay,
          ),
          throwsArgumentError,
        );
      }
      expect(
        () => ModerationLabelHistoryRecovery(
          reload: reload,
          initialDelay: const Duration(seconds: 3),
          maxDelay: const Duration(seconds: 2),
        ),
        throwsArgumentError,
      );
    });
  });
}
