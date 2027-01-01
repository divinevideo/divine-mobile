import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:openvine/services/ios_background_task_service.dart';
import 'package:openvine/services/notification_activity_session_coordinator.dart';

class _FakeBackgroundTaskHandle implements BackgroundTaskHandle {
  _FakeBackgroundTaskHandle(this.id, this._onEnd);

  final int id;
  final void Function(int id) _onEnd;
  int endCount = 0;

  @override
  Future<void> end() async {
    endCount++;
    _onEnd(id);
  }
}

class _FakeBackgroundTaskGuard implements BackgroundTaskGuard {
  final List<String> begunNames = [];
  final List<int> endedIds = [];
  final Set<int> activeIds = {};
  int _nextId = 1;
  Future<void> Function(int id)? beforeBeginReturns;

  @override
  Future<BackgroundTaskHandle?> begin(String name) async {
    begunNames.add(name);
    final id = _nextId++;
    await beforeBeginReturns?.call(id);
    activeIds.add(id);
    return _FakeBackgroundTaskHandle(id, (endedId) {
      activeIds.remove(endedId);
      endedIds.add(endedId);
    });
  }
}

void main() {
  group(NotificationActivitySessionCoordinator, () {
    const owner =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const otherOwner =
        'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

    test(
      'waits for foreground and signer readiness, preserving one session',
      () {
        fakeAsync((async) {
          final sent = <NotificationActivityUpdate>[];
          final coordinator = NotificationActivitySessionCoordinator(
            send: (_, update, _) async => sent.add(update),
          );
          addTearDown(coordinator.dispose);
          coordinator.setAccount(owner: owner, ready: false);
          coordinator.setForeground(true);
          async.flushMicrotasks();
          expect(sent, isEmpty);

          coordinator.setAccount(owner: owner, ready: true);
          async.flushMicrotasks();
          expect(sent.single.state, NotificationActivityState.foreground);
          expect(sent.single.sequence, 1);
          final session = sent.single.sessionId;

          coordinator.setForeground(false);
          async.flushMicrotasks();
          coordinator.setForeground(true);
          async.flushMicrotasks();
          expect(sent.map((update) => update.sequence), [1, 2, 3]);
          expect(sent.map((update) => update.visit), [1, 1, 2]);
          expect(sent.map((update) => update.sessionId).toSet(), {session});
        });
      },
    );

    test('sends one update at a time while an earlier send is in flight', () {
      fakeAsync((async) {
        final sent = <NotificationActivityUpdate>[];
        final firstSend = Completer<void>();
        var inFlight = 0;
        var mostInFlight = 0;
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, update, _) async {
            inFlight++;
            if (inFlight > mostInFlight) mostInFlight = inFlight;
            sent.add(update);
            if (sent.length == 1) await firstSend.future;
            inFlight--;
          },
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: true);
        coordinator.setForeground(true);
        async.flushMicrotasks();
        coordinator.setForeground(false);
        coordinator.setForeground(true);
        async.flushMicrotasks();
        expect(sent, hasLength(1));

        firstSend.complete();
        async.flushMicrotasks();
        expect(mostInFlight, 1);
        expect(sent.map((update) => update.sequence), [1, 3]);
      });
    });

    test('first offline visit catches up after it backgrounds', () {
      fakeAsync((async) {
        final sent = <NotificationActivityUpdate>[];
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, update, _) async => sent.add(update),
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: false);
        coordinator.setForeground(true);
        coordinator.setForeground(false);
        coordinator.setAccount(owner: owner, ready: true);
        async.flushMicrotasks();

        expect(sent, hasLength(1));
        expect(sent.single.state, NotificationActivityState.background);
        expect(sent.single.visit, 1);
        expect(sent.single.sequence, 1);
      });
    });

    test('a background launch sends no visit or heartbeat', () {
      fakeAsync((async) {
        final sent = <NotificationActivityUpdate>[];
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, update, _) async => sent.add(update),
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: true);
        async.elapse(const Duration(minutes: 5));
        expect(sent, isEmpty);
      });
    });

    test('renews foreground every 60 seconds and stops in background', () {
      fakeAsync((async) {
        final sent = <NotificationActivityUpdate>[];
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, update, _) async => sent.add(update),
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: true);
        coordinator.setForeground(true);
        async.flushMicrotasks();
        coordinator.setForeground(true);
        async.elapse(
          NotificationActivitySessionCoordinator.heartbeatInterval -
              const Duration(seconds: 1),
        );
        expect(sent, hasLength(1));
        async.elapse(const Duration(seconds: 1));
        expect(sent.map((update) => update.sequence), [1, 2]);
        expect(sent.map((update) => update.visit), [1, 1]);
        coordinator.setForeground(false);
        async.flushMicrotasks();
        expect(sent.last.state, NotificationActivityState.background);
        async.elapse(const Duration(minutes: 5));
        expect(sent, hasLength(3));
      });
    });

    test('brief focus loss keeps the next heartbeat due on time', () {
      fakeAsync((async) {
        final sent = <NotificationActivityUpdate>[];
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, update, _) async => sent.add(update),
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: true);
        coordinator.setForeground(true);
        async.flushMicrotasks();

        const interval =
            NotificationActivitySessionCoordinator.heartbeatInterval;
        async.elapse(interval - const Duration(seconds: 2));
        coordinator.setHeartbeatPaused(paused: true);
        async.elapse(const Duration(seconds: 1));
        coordinator.setHeartbeatPaused(paused: false);
        expect(sent, hasLength(1));

        async.elapse(const Duration(seconds: 1));
        expect(sent, hasLength(2));
        expect(sent.last.visit, sent.first.visit);
      });
    });

    test('a brief inactive interval preserves the retry deadline', () {
      fakeAsync((async) {
        final attempts = <Duration>[];
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, _, _) async {
            attempts.add(async.elapsed);
            if (attempts.length == 1) throw StateError('transport unavailable');
          },
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: true);
        coordinator.setForeground(true);
        async.flushMicrotasks();
        expect(attempts, [Duration.zero]);

        coordinator.setHeartbeatPaused(paused: true);
        async.elapse(const Duration(milliseconds: 100));
        expect(async.nonPeriodicTimerCount, isZero);
        coordinator.setHeartbeatPaused(paused: false);
        async.elapse(const Duration(milliseconds: 4899));
        expect(attempts, [Duration.zero]);
        async.elapse(const Duration(milliseconds: 1));
        expect(attempts, [Duration.zero, const Duration(seconds: 5)]);
      });
    });

    test('holds a pending foreground retry while inactive', () {
      fakeAsync((async) {
        final sent = <NotificationActivityUpdate>[];
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, update, _) async {
            sent.add(update);
            if (sent.length == 1) throw StateError('transport unavailable');
          },
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: true);
        coordinator.setForeground(true);
        async.flushMicrotasks();
        expect(sent.single.visit, 1);

        coordinator.setHeartbeatPaused(paused: true);
        async.elapse(const Duration(seconds: 10));
        expect(sent, hasLength(1));

        coordinator.setHeartbeatPaused(paused: false);
        async.flushMicrotasks();
        expect(sent, hasLength(2));
        expect(sent.last.body, sent.first.body);
      });
    });

    test('retries uncertainty with identical session, sequence, and body', () {
      fakeAsync((async) {
        final sent = <NotificationActivityUpdate>[];
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, update, _) async {
            sent.add(update);
            if (sent.length == 1) throw StateError('transport unavailable');
          },
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: true);
        coordinator.setForeground(true);
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 5));
        expect(sent, hasLength(2));
        expect(sent.last.body, sent.first.body);
      });
    });

    test('heartbeats preserve backoff while every report fails', () {
      fakeAsync((async) {
        final attempts = <Duration>[];
        final sent = <NotificationActivityUpdate>[];
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, update, _) async {
            attempts.add(async.elapsed);
            sent.add(update);
            throw const FunnelcakeApiException(
              message: 'Service unavailable',
              statusCode: 503,
            );
          },
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: true);
        coordinator.setForeground(true);
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 239));

        expect(attempts.map((time) => time.inSeconds), [
          0,
          5,
          20,
          50,
          110,
          170,
          230,
        ]);
        expect(sent[4].sequence, 2);
        expect(sent[4].visit, 1);
      });
    });

    test('a successful send resets backoff for a later failure', () {
      fakeAsync((async) {
        final attempts = <Duration>[];
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, _, _) async {
            attempts.add(async.elapsed);
            if (attempts.length.isOdd) {
              throw const FunnelcakeTimeoutException();
            }
          },
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: true);
        coordinator.setForeground(true);
        async.flushMicrotasks();
        const heartbeat =
            NotificationActivitySessionCoordinator.heartbeatInterval;
        async.elapse(heartbeat + const Duration(seconds: 5));

        expect(attempts.map((time) => time.inSeconds), [
          0,
          5,
          heartbeat.inSeconds,
          heartbeat.inSeconds + 5,
        ]);
      });
    });

    group('when only a return to the app can help', () {
      late List<(int, NotificationActivityUpdate)> attempts;
      late bool succeeds;

      NotificationActivitySessionCoordinator waiting(FakeAsync async) {
        attempts = [];
        succeeds = false;
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, update, _) async {
            attempts.add((async.elapsed.inSeconds, update));
            if (!succeeds) throw StateError('no permission');
          },
          stopsUntilReturn: (error) => error is StateError,
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: true);
        coordinator.setForeground(true);
        async.elapse(const Duration(minutes: 16));
        return coordinator;
      }

      test('retries and heartbeats stop after the fourth retry', () {
        fakeAsync((async) {
          waiting(async);
          expect(attempts.map((attempt) => attempt.$1), [0, 5, 20, 50, 110]);
        });
      });

      for (final (name, isOffline, sentAt, expected) in [
        (
          'an outage before them',
          (int attempt) => attempt < 4,
          <int>[],
          [0, 5, 20, 50, 110, 170, 230, 290, 350],
        ),
        (
          'an outage between them',
          (int attempt) => attempt == 2,
          <int>[],
          [0, 5, 20, 50, 110, 170, 230, 290],
        ),
        (
          'a delivered report before them',
          (int attempt) => false,
          [3],
          [0, 5, 20, 50, 90, 95, 110, 140, 200],
        ),
      ]) {
        test('$name does not use up the four retries', () {
          fakeAsync((async) {
            final times = <int>[];
            final coordinator = NotificationActivitySessionCoordinator(
              send: (_, _, _) async {
                final attempt = times.length;
                times.add(async.elapsed.inSeconds);
                if (sentAt.contains(attempt)) return;
                if (isOffline(attempt)) {
                  throw const FunnelcakeTimeoutException();
                }
                throw StateError('no permission');
              },
              stopsUntilReturn: (error) => error is StateError,
            );
            addTearDown(coordinator.dispose);
            coordinator.setAccount(owner: owner, ready: true);
            coordinator.setForeground(true);
            async.elapse(const Duration(minutes: 16));
            expect(times, expected);
          });
        });
      }

      test('each return gets its own four retries', () {
        fakeAsync((async) {
          var attempts = 0;
          final coordinator = NotificationActivitySessionCoordinator(
            send: (_, _, _) async {
              attempts++;
              throw StateError('no permission');
            },
            stopsUntilReturn: (error) => error is StateError,
          );
          addTearDown(coordinator.dispose);
          coordinator.setAccount(owner: owner, ready: true);
          for (final total in [5, 10]) {
            coordinator.setForeground(true);
            async.elapse(const Duration(minutes: 16));
            expect(attempts, total);
            coordinator.setForeground(false);
            async.elapse(const Duration(minutes: 5));
            expect(attempts, total);
          }
        });
      });

      test('leaving sends nothing and returning starts a new visit', () {
        fakeAsync((async) {
          final coordinator = waiting(async);
          attempts.clear();
          coordinator.setForeground(false);
          async.elapse(const Duration(minutes: 5));
          expect(attempts, isEmpty);

          succeeds = true;
          coordinator.setForeground(true);
          async.flushMicrotasks();
          expect(attempts.single.$2.visit, 2);
          expect(
            attempts.single.$2.state,
            NotificationActivityState.foreground,
          );

          async.elapse(
            NotificationActivitySessionCoordinator.heartbeatInterval,
          );
          expect(attempts, hasLength(2));
          coordinator.setForeground(false);
          async.flushMicrotasks();
          expect(attempts.last.$2.state, NotificationActivityState.background);
        });
      });

      test('regaining focus tries once, and a success resumes heartbeats', () {
        fakeAsync((async) {
          final coordinator = waiting(async);
          void regainFocus() {
            coordinator.setHeartbeatPaused(paused: true);
            coordinator.setHeartbeatPaused(paused: false);
          }

          attempts.clear();
          regainFocus();
          async.elapse(const Duration(minutes: 5));
          expect(attempts, hasLength(1));
          expect(attempts.single.$2.visit, 1);

          succeeds = true;
          regainFocus();
          async.flushMicrotasks();
          expect(attempts, hasLength(2));
          async.elapse(
            NotificationActivitySessionCoordinator.heartbeatInterval,
          );
          expect(attempts, hasLength(3));
          coordinator.setForeground(false);
          async.flushMicrotasks();
          expect(attempts.last.$2.state, NotificationActivityState.background);
        });
      });
    });

    test(
      'HTTP 410 disables reporting through lifecycle and account changes',
      () {
        fakeAsync((async) {
          var attempts = 0;
          final currentChecks = <bool Function()>[];
          final coordinator = NotificationActivitySessionCoordinator(
            send: (_, _, isCurrent) async {
              attempts++;
              currentChecks.add(isCurrent);
              throw const FunnelcakeApiException(
                message: 'Reporting disabled',
                statusCode: 410,
              );
            },
          );
          addTearDown(coordinator.dispose);
          coordinator.setAccount(owner: owner, ready: true);
          coordinator.setForeground(true);
          async.flushMicrotasks();
          coordinator.setForeground(false);
          coordinator.setForeground(true);
          coordinator.setAccount(owner: otherOwner, ready: true);
          async.elapse(const Duration(minutes: 5));

          expect(attempts, 1);
          expect(currentChecks.single(), isFalse);
        });
      },
    );

    test('a real background transition supersedes a delayed retry', () {
      fakeAsync((async) {
        final sent = <NotificationActivityUpdate>[];
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, update, _) async {
            sent.add(update);
            if (sent.length == 1) {
              throw const FunnelcakeTimeoutException();
            }
          },
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: true);
        coordinator.setForeground(true);
        async.flushMicrotasks();
        coordinator.setForeground(false);
        async.flushMicrotasks();
        async.elapse(const Duration(minutes: 3));

        expect(sent.map((update) => update.state), [
          NotificationActivityState.foreground,
          NotificationActivityState.background,
        ]);
      });
    });

    test('a background transition gets its own retries after long failure', () {
      fakeAsync((async) {
        final backgroundAttempts = <int>[];
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, update, _) async {
            if (update.state == NotificationActivityState.background) {
              backgroundAttempts.add(async.elapsed.inSeconds);
            }
            throw const FunnelcakeApiException(
              message: 'Service unavailable',
              statusCode: 503,
            );
          },
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: true);
        coordinator.setForeground(true);
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 120));
        coordinator.setForeground(false);
        async.flushMicrotasks();
        async.elapse(const Duration(minutes: 10));

        expect(backgroundAttempts, [120, 125, 140, 170, 230]);
      });
    });

    test(
      'newer background supersedes an in-flight foreground and its retry',
      () {
        fakeAsync((async) {
          final sent = <NotificationActivityUpdate>[];
          final currentChecks = <bool Function()>[];
          final signing = Completer<void>();
          final coordinator = NotificationActivitySessionCoordinator(
            send: (_, update, isCurrent) async {
              sent.add(update);
              currentChecks.add(isCurrent);
              if (sent.length == 1) await signing.future;
            },
          );
          addTearDown(coordinator.dispose);
          coordinator.setAccount(owner: owner, ready: true);
          coordinator.setForeground(true);
          coordinator.setForeground(false);
          expect(currentChecks.first(), isFalse);
          signing.completeError(StateError('uncertain foreground'));
          async.flushMicrotasks();
          expect(sent.map((update) => update.state), [
            NotificationActivityState.foreground,
            NotificationActivityState.background,
          ]);
          expect(sent.last.sequence, 2);
          async.elapse(const Duration(seconds: 30));
          expect(sent, hasLength(2));
        });
      },
    );

    test('account switch retires old signing and starts a fresh session', () {
      fakeAsync((async) {
        final sent = <(String, NotificationActivityUpdate)>[];
        final currentChecks = <bool Function()>[];
        final signing = Completer<void>();
        final coordinator = NotificationActivitySessionCoordinator(
          send: (account, update, isCurrent) async {
            sent.add((account, update));
            currentChecks.add(isCurrent);
            if (sent.length == 1) await signing.future;
          },
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: true);
        coordinator.setForeground(true);
        coordinator.setAccount(owner: otherOwner, ready: true);
        expect(currentChecks.first(), isFalse);
        signing.complete();
        async.flushMicrotasks();
        expect(sent.map((entry) => entry.$1), [owner, otherOwner]);
        expect(sent.last.$2.sequence, 1);
        expect(sent.last.$2.sessionId, isNot(sent.first.$2.sessionId));
      });
    });

    test('temporary signer unavailability keeps sequence and session', () {
      fakeAsync((async) {
        final sent = <NotificationActivityUpdate>[];
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, update, _) async => sent.add(update),
        );
        addTearDown(coordinator.dispose);
        coordinator.setAccount(owner: owner, ready: true);
        coordinator.setForeground(true);
        async.flushMicrotasks();
        coordinator.setAccount(owner: owner, ready: false);
        async.elapse(const Duration(minutes: 5));
        expect(sent, hasLength(1));
        coordinator.setAccount(owner: owner, ready: true);
        async.flushMicrotasks();
        expect(sent.last.sessionId, sent.first.sessionId);
        expect(sent.last.sequence, 2);
      });
    });

    test(
      'counts visits even when every intervening background was offline',
      () {
        fakeAsync((async) {
          final sent = <NotificationActivityUpdate>[];
          final coordinator = NotificationActivitySessionCoordinator(
            send: (_, update, _) async => sent.add(update),
          );
          addTearDown(coordinator.dispose);
          coordinator.setAccount(owner: owner, ready: true);
          coordinator.setForeground(true);
          async.flushMicrotasks();
          coordinator.setAccount(owner: owner, ready: false);
          coordinator.setForeground(false);
          coordinator.setForeground(true);
          coordinator.setForeground(false);
          coordinator.setForeground(true);
          coordinator.setAccount(owner: owner, ready: true);
          async.flushMicrotasks();

          expect(sent, hasLength(2));
          expect(sent.map((update) => update.visit), [1, 3]);
          expect(sent.last.sequence, greaterThanOrEqualTo(sent.last.visit));
          expect(sent.last.sessionId, sent.first.sessionId);
        });
      },
    );

    test('dispose cancels retries and heartbeats', () {
      fakeAsync((async) {
        var attempts = 0;
        final coordinator = NotificationActivitySessionCoordinator(
          send: (_, _, _) async {
            attempts++;
            throw StateError('transport unavailable');
          },
        );
        coordinator.setAccount(owner: owner, ready: true);
        coordinator.setForeground(true);
        async.flushMicrotasks();
        expect(attempts, 1);
        coordinator.dispose();
        async.elapse(const Duration(minutes: 5));
        expect(attempts, 1);
      });
    });

    test(
      'reports a background transition once signing becomes ready again',
      () {
        fakeAsync((async) {
          final sent = <NotificationActivityUpdate>[];
          final coordinator = NotificationActivitySessionCoordinator(
            send: (_, update, _) async => sent.add(update),
          );
          addTearDown(coordinator.dispose);
          coordinator.setAccount(owner: owner, ready: true);
          coordinator.setForeground(true);
          async.flushMicrotasks();
          coordinator.setAccount(owner: owner, ready: false);
          coordinator.setForeground(false);
          coordinator.setAccount(owner: owner, ready: true);
          async.flushMicrotasks();

          expect(sent.map((update) => update.state), [
            NotificationActivityState.foreground,
            NotificationActivityState.background,
          ]);
          expect(sent.last.sequence, 2);
        });
      },
    );

    group('background task lifecycle', () {
      test(
        'acquires background task only for background sends and releases on success',
        () {
          fakeAsync((async) {
            final guard = _FakeBackgroundTaskGuard();
            final backgroundSend = Completer<void>();
            final sent = <NotificationActivityUpdate>[];
            final coordinator = NotificationActivitySessionCoordinator(
              send: (_, update, _) async {
                sent.add(update);
                if (update.state == NotificationActivityState.background) {
                  expect(guard.activeIds, hasLength(1));
                  await backgroundSend.future;
                }
              },
              backgroundTaskGuard: guard,
            );
            addTearDown(coordinator.dispose);

            coordinator.setAccount(owner: owner, ready: true);
            coordinator.setForeground(true);
            async.flushMicrotasks();
            expect(guard.begunNames, isEmpty);

            coordinator.setForeground(false);
            async.flushMicrotasks();
            expect(guard.begunNames, ['notification_activity_background']);
            expect(guard.activeIds, {1});

            backgroundSend.complete();
            async.flushMicrotasks();
            expect(guard.activeIds, isEmpty);
            expect(guard.endedIds, [1]);
            expect(sent.map((u) => u.state), [
              NotificationActivityState.foreground,
              NotificationActivityState.background,
            ]);
          });
        },
      );

      test(
        'releases background task on send error before retry backoff and reacquires on retry',
        () {
          fakeAsync((async) {
            final guard = _FakeBackgroundTaskGuard();
            var backgroundAttempts = 0;
            final coordinator = NotificationActivitySessionCoordinator(
              send: (_, update, _) async {
                if (update.state == NotificationActivityState.background) {
                  backgroundAttempts++;
                  expect(guard.activeIds, hasLength(1));
                  if (backgroundAttempts == 1) {
                    throw const FunnelcakeApiException(
                      message: 'Service unavailable',
                      statusCode: 503,
                    );
                  }
                }
              },
              backgroundTaskGuard: guard,
            );
            addTearDown(coordinator.dispose);

            coordinator.setAccount(owner: owner, ready: true);
            coordinator.setForeground(true);
            async.flushMicrotasks();
            coordinator.setForeground(false);
            async.flushMicrotasks();

            expect(backgroundAttempts, 1);
            expect(guard.activeIds, isEmpty);
            expect(guard.endedIds, [1]);

            async.elapse(const Duration(seconds: 5));
            expect(backgroundAttempts, 2);
            expect(guard.activeIds, isEmpty);
            expect(guard.endedIds, [1, 2]);
          });
        },
      );

      test(
        'releases background task and retires attempt on background send timeout',
        () {
          fakeAsync((async) {
            final guard = _FakeBackgroundTaskGuard();
            final stalled = Completer<void>();
            late bool Function() timedOutCurrent;
            final coordinator = NotificationActivitySessionCoordinator(
              send: (_, update, isCurrent) async {
                if (update.state == NotificationActivityState.background) {
                  timedOutCurrent = isCurrent;
                  await stalled.future;
                }
              },
              backgroundTaskGuard: guard,
              backgroundSendTimeout: const Duration(seconds: 4),
            );
            addTearDown(coordinator.dispose);

            coordinator.setAccount(owner: owner, ready: true);
            coordinator.setForeground(true);
            async.flushMicrotasks();
            coordinator.setForeground(false);
            async.flushMicrotasks();

            expect(guard.activeIds, {1});
            expect(timedOutCurrent(), isTrue);

            async.elapse(const Duration(seconds: 4));
            expect(timedOutCurrent(), isFalse);
            expect(guard.activeIds, isEmpty);
            expect(guard.endedIds, [1]);
          });
        },
      );

      test(
        'rapid background->foreground transition releases task and prevents late background failure from overwriting newer foreground visit',
        () {
          fakeAsync((async) {
            final guard = _FakeBackgroundTaskGuard();
            final sent = <NotificationActivityUpdate>[];
            final backgroundSend = Completer<void>();
            late bool Function() backgroundIsCurrent;
            final coordinator = NotificationActivitySessionCoordinator(
              send: (_, update, isCurrent) async {
                sent.add(update);
                if (update.state == NotificationActivityState.background) {
                  backgroundIsCurrent = isCurrent;
                  await backgroundSend.future;
                }
              },
              backgroundTaskGuard: guard,
            );
            addTearDown(coordinator.dispose);

            coordinator.setAccount(owner: owner, ready: true);
            coordinator.setForeground(true);
            async.flushMicrotasks();

            coordinator.setForeground(false);
            async.flushMicrotasks();
            expect(guard.activeIds, {1});
            expect(sent.last.state, NotificationActivityState.background);

            // User immediately returns to the app while background POST is in flight.
            coordinator.setForeground(true);
            async.flushMicrotasks();
            expect(backgroundIsCurrent(), isFalse);
            expect(guard.activeIds, isEmpty);
            expect(guard.endedIds, [1]);

            // Late background failure arrives after foreground transition.
            backgroundSend.completeError(const FunnelcakeTimeoutException());
            async.flushMicrotasks();

            expect(guard.activeIds, isEmpty);
            expect(guard.endedIds, [1]);
            expect(sent.map((u) => (u.state, u.visit, u.sequence)), [
              (NotificationActivityState.foreground, 1, 1),
              (NotificationActivityState.background, 1, 2),
              (NotificationActivityState.foreground, 2, 3),
            ]);

            // No stray background retry overwrites visit 2.
            async.elapse(const Duration(seconds: 30));
            expect(sent, hasLength(3));
          });
        },
      );

      test(
        'acquires background task immediately if a foreground send is already in flight',
        () {
          fakeAsync((async) {
            final guard = _FakeBackgroundTaskGuard();
            final firstForeground = Completer<void>();
            final sent = <NotificationActivityUpdate>[];
            final coordinator = NotificationActivitySessionCoordinator(
              send: (_, update, _) async {
                sent.add(update);
                if (sent.length == 1) await firstForeground.future;
              },
              backgroundTaskGuard: guard,
            );
            addTearDown(coordinator.dispose);

            coordinator.setAccount(owner: owner, ready: true);
            coordinator.setForeground(true);
            async.flushMicrotasks();
            expect(guard.begunNames, isEmpty);

            // App enters background while initial foreground request is still in flight.
            coordinator.setForeground(false);
            async.flushMicrotasks();
            expect(guard.begunNames, ['notification_activity_background']);
            expect(guard.activeIds, {1});

            firstForeground.complete();
            async.flushMicrotasks();
            expect(guard.begunNames, hasLength(1));
            expect(guard.activeIds, isEmpty);
            expect(guard.endedIds, [1]);
            expect(sent.map((u) => u.state), [
              NotificationActivityState.foreground,
              NotificationActivityState.background,
            ]);
          });
        },
      );

      test(
        'dispose during in-flight background task acquisition ends handle once resolved',
        () {
          fakeAsync((async) {
            final guard = _FakeBackgroundTaskGuard();
            final beginCompleter = Completer<void>();
            guard.beforeBeginReturns = (_) => beginCompleter.future;
            final sent = <NotificationActivityUpdate>[];
            final coordinator = NotificationActivitySessionCoordinator(
              send: (_, update, _) async => sent.add(update),
              backgroundTaskGuard: guard,
            );

            coordinator.setAccount(owner: owner, ready: true);
            coordinator.setForeground(true);
            async.flushMicrotasks();
            coordinator.setForeground(false);
            async.flushMicrotasks();

            coordinator.dispose();
            beginCompleter.complete();
            async.flushMicrotasks();

            expect(guard.activeIds, isEmpty);
            expect(guard.endedIds, [1]);
            expect(sent, hasLength(1));
          });
        },
      );

      test(
        'leaving foreground clears paused heartbeat state so direct resume works',
        () {
          fakeAsync((async) {
            final sent = <NotificationActivityUpdate>[];
            final coordinator = NotificationActivitySessionCoordinator(
              send: (_, update, _) async => sent.add(update),
            );
            addTearDown(coordinator.dispose);

            coordinator.setAccount(owner: owner, ready: true);
            coordinator.setForeground(true);
            async.flushMicrotasks();
            coordinator.setHeartbeatPaused(paused: true);
            coordinator.setForeground(false);
            async.flushMicrotasks();
            coordinator.setForeground(true);
            async.flushMicrotasks();

            expect(sent.map((u) => (u.state, u.visit)), [
              (NotificationActivityState.foreground, 1),
              (NotificationActivityState.background, 1),
              (NotificationActivityState.foreground, 2),
            ]);
          });
        },
      );
    });
  });
}
