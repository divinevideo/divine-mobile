// ABOUTME: Verifies cache cleanup waits for startup and yields to users.
import 'dart:async';

import 'package:clock/clock.dart';
import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/container_swap_host.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/foreground_idle_warmup_provider.dart';

class _Metrics extends Mock implements VideoMetricsDao {}

class _Profiles extends Mock implements UserProfilesDao {}

class _Database extends AppDatabase {
  _Database() : super.test(NativeDatabase.memory());

  final metrics = _Metrics();
  final profiles = _Profiles();

  @override
  VideoMetricsDao get videoMetricsDao => metrics;

  @override
  UserProfilesDao get userProfilesDao => profiles;
}

class _RetiredCache extends Fake implements RetiredEventCache {
  _RetiredCache(this.runBatch);
  final Future<bool> Function() runBatch;
  @override
  Future<bool> pruneBatch() => runBatch();
}

// Each task cancels its own broadcast subscription. Cancellation can cross
// into the outer zone, so drain both queues until no task schedules a new
// microtask. This never advances the idle timer.
Future<void> _elapse(FakeAsync time, Duration duration) async {
  time.elapse(duration);
  while (true) {
    await pumpEventQueue();
    if (time.microtaskCount == 0) return;
    time.flushMicrotasks();
  }
}

void main() {
  group('start', () {
    late _Database db;

    setUp(() {
      db = _Database();
      addTearDown(db.close);
      when(db.metrics.deleteOrphaned).thenAnswer((_) async => 0);
      when(() => db.profiles.enforceRowCap()).thenAnswer((_) async => 0);
    });

    for (final duringSweep in [false, true]) {
      testWidgets(
        'retaining the outgoing account stops cleanup '
        '${duringSweep ? "during" : "before"} the metrics sweep',
        (tester) async {
          await withClock(tester.binding.clock, () async {
            final sweep = Completer<int>();
            var retiredBatches = 0;
            if (duringSweep) {
              when(db.metrics.deleteOrphaned).thenAnswer((_) => sweep.future);
            }
            ProviderContainer account() => ProviderContainer(
              overrides: [
                databaseProvider.overrideWithValue(db),
                retiredEventCacheProvider.overrideWithValue(
                  _RetiredCache(() async {
                    retiredBatches++;
                    return false;
                  }),
                ),
              ],
            );

            final outgoing = account();
            final incoming = account();
            final controller = AccountSwitchController();
            final deregistration = Completer<void>();
            late WidgetRef shell;
            await tester.pumpWidget(
              ContainerSwapHost(
                initialContainer: outgoing,
                controller: controller,
                child: Consumer(
                  builder: (_, ref, _) {
                    shell = ref;
                    return const SizedBox.shrink();
                  },
                ),
              ),
            );
            outgoing.read(appForegroundProvider.notifier).setForeground(true);
            startCacheCleanupForApp(shell);
            await tester.pump(Duration(seconds: duringSweep ? 10 : 8));
            if (duringSweep) verify(db.metrics.deleteOrphaned).called(1);

            await controller.swapTo(
              incoming,
              beforePreviousContainerDispose: () => deregistration.future,
            );
            await tester.pump();
            incoming.read(appForegroundProvider.notifier).setForeground(true);
            incoming.read(foregroundFeedActivityGateProvider).markActive();
            startCacheCleanupForApp(shell);
            if (duringSweep) sweep.complete(1);
            await tester.pump(const Duration(seconds: 3));
            // Subscription cancellation completes outside the widget clock.
            await tester.runAsync(pumpEventQueue);
            await tester.pump();
            expect(outgoing.read(appForegroundProvider), isTrue);
            expect(db.metricsSweepPending, !duringSweep);
            expect(retiredBatches, 0);
            verifyNever(db.metrics.deleteOrphaned);

            deregistration.complete();
            await tester.pump(const Duration(seconds: 8));
            await tester.pump(const Duration(seconds: 1));
            if (duringSweep) {
              verifyNever(db.metrics.deleteOrphaned);
            } else {
              verify(db.metrics.deleteOrphaned).called(1);
            }
            await tester.runAsync(pumpEventQueue);
            await tester.pump();
            expect(retiredBatches, 1);
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump(const Duration(minutes: 1));
          });
        },
      );
    }

    testWidgets('checks the binding before the lifecycle handler mounts', (
      tester,
    ) async {
      await withClock(tester.binding.clock, () async {
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            retiredEventCacheProvider.overrideWithValue(
              _RetiredCache(() async => false),
            ),
          ],
        );
        addTearDown(container.dispose);
        void resume() => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        resume();
        addTearDown(resume);
        container.read(retiredEventCacheCleanupSchedulerProvider).start();
        await tester.pump(const Duration(seconds: 1));
        expect(container.read(appForegroundProvider), isTrue);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        await tester.pump(const Duration(seconds: 10));
        expect(container.read(appForegroundProvider), isTrue);
        verifyNever(db.metrics.deleteOrphaned);
        resume();
        await tester.pump(const Duration(seconds: 1));
        verify(db.metrics.deleteOrphaned).called(1);
        container.read(retiredEventCacheCleanupSchedulerProvider).stop();
        await tester.pump(const Duration(minutes: 1));
      });
    });

    test('defers the metrics sweep until idle and runs it once '
        'across account switches', () async {
      final time = FakeAsync();
      late ProviderContainer container;
      var batches = 0;
      void start() {
        container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            retiredEventCacheProvider.overrideWithValue(
              _RetiredCache(() async {
                batches++;
                return false;
              }),
            ),
          ],
        );
        container.read(retiredEventCacheCleanupSchedulerProvider).start();
      }

      time.run((_) {
        start();
        when(db.metrics.deleteOrphaned).thenAnswer((_) async {
          container.read(foregroundFeedActivityGateProvider).markActive();
          return 1;
        });
      });
      await _elapse(time, const Duration(seconds: 9));
      verifyNever(db.metrics.deleteOrphaned);
      verifyNever(() => db.profiles.enforceRowCap());
      await _elapse(time, const Duration(seconds: 1));
      verify(db.metrics.deleteOrphaned).called(1);
      verifyNever(() => db.profiles.enforceRowCap());
      expect(batches, 0);
      await _elapse(time, const Duration(seconds: 11));
      expect(batches, 1);
      verifyNever(() => db.profiles.enforceRowCap());
      container.dispose();
      await _elapse(time, Duration.zero);

      time.run((_) => start());
      await _elapse(time, const Duration(seconds: 15));
      verifyNever(db.metrics.deleteOrphaned);
      verifyNever(() => db.profiles.enforceRowCap());
      container.dispose();
      await _elapse(time, Duration.zero);
    });

    test(
      'a failed metrics sweep leaves the other cleanup tasks runnable',
      () async {
        final time = FakeAsync();
        late ProviderContainer container;
        var batches = 0;
        when(db.metrics.deleteOrphaned).thenThrow(StateError('unavailable'));
        time.run((_) {
          container = ProviderContainer(
            overrides: [
              databaseProvider.overrideWithValue(db),
              retiredEventCacheProvider.overrideWithValue(
                _RetiredCache(() async => ++batches < 2),
              ),
            ],
          );
          container.read(retiredEventCacheCleanupSchedulerProvider).start();
        });
        await _elapse(time, const Duration(seconds: 10));
        await _elapse(time, const Duration(seconds: 10));
        verify(db.metrics.deleteOrphaned).called(1);
        verifyNever(() => db.profiles.enforceRowCap());
        expect(batches, 2);
        container.dispose();
        await _elapse(time, Duration.zero);
      },
    );

    test('stops for this session when a cleanup batch fails', () async {
      final time = FakeAsync();
      late ProviderContainer container;
      var attemptedBatches = 0;
      time.run((_) {
        container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            retiredEventCacheProvider.overrideWithValue(
              _RetiredCache(() async {
                attemptedBatches++;
                throw StateError('retired cache unavailable');
              }),
            ),
          ],
        );
        container.read(retiredEventCacheCleanupSchedulerProvider).start();
      });
      await _elapse(time, const Duration(seconds: 10));
      expect(attemptedBatches, 1);
      await _elapse(time, const Duration(minutes: 1));
      expect(attemptedBatches, 1);
      container.dispose();
      await _elapse(time, Duration.zero);
    });

    test(
      'waits for startup and pauses between batches when backgrounded',
      () async {
        final time = FakeAsync();
        late ProviderContainer container;
        var deletedBatches = 0;
        time.run((_) {
          container = ProviderContainer(
            overrides: [
              databaseProvider.overrideWithValue(db),
              retiredEventCacheProvider.overrideWithValue(
                _RetiredCache(() async {
                  deletedBatches++;
                  container
                      .read(appForegroundProvider.notifier)
                      .setForeground(false);
                  return true;
                }),
              ),
            ],
          );
          container.read(retiredEventCacheCleanupSchedulerProvider).start();
        });
        await _elapse(time, const Duration(seconds: 9));
        expect(deletedBatches, 0);
        await _elapse(time, const Duration(seconds: 1));
        expect(deletedBatches, 1);
        await _elapse(time, const Duration(seconds: 10));
        expect(deletedBatches, 1);
        container.read(appForegroundProvider.notifier).setForeground(true);
        await _elapse(time, const Duration(seconds: 1));
        expect(deletedBatches, 2);
        container.dispose();
        await _elapse(time, Duration.zero);
      },
    );

    test(
      'yields to feed activity then stops scheduling when cleanup is done',
      () async {
        final time = FakeAsync();
        late ProviderContainer container;
        var deletedBatches = 0;
        time.run((_) {
          container = ProviderContainer(
            overrides: [
              databaseProvider.overrideWithValue(db),
              retiredEventCacheProvider.overrideWithValue(
                _RetiredCache(() async {
                  deletedBatches++;
                  if (deletedBatches == 1) {
                    container
                        .read(foregroundFeedActivityGateProvider)
                        .markActive();
                    return true;
                  }
                  return false;
                }),
              ),
            ],
          );
          container.read(retiredEventCacheCleanupSchedulerProvider).start();
        });
        await _elapse(time, const Duration(seconds: 10));
        expect(deletedBatches, 1);
        await _elapse(time, const Duration(seconds: 9));
        expect(deletedBatches, 1);
        await _elapse(time, const Duration(seconds: 2));
        expect(deletedBatches, 2);
        await _elapse(time, const Duration(minutes: 1));
        expect(deletedBatches, 2);
        container.dispose();
        await _elapse(time, Duration.zero);
      },
    );

    test(
      'does not overlap batches or read disposed providers after an await',
      () async {
        final time = FakeAsync();
        late Completer<bool> batch;
        late ProviderContainer container;
        var deletedBatches = 0;
        time.run((_) {
          batch = Completer<bool>();
          container = ProviderContainer(
            overrides: [
              databaseProvider.overrideWithValue(db),
              retiredEventCacheProvider.overrideWithValue(
                _RetiredCache(() {
                  deletedBatches++;
                  return batch.future;
                }),
              ),
            ],
          );
          container.read(retiredEventCacheCleanupSchedulerProvider).start();
        });
        await _elapse(time, const Duration(seconds: 15));
        expect(deletedBatches, 1);
        container.dispose();
        batch.complete(true);
        await _elapse(time, const Duration(minutes: 1));
        expect(deletedBatches, 1);
      },
    );
  });
}
