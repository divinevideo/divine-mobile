// ABOUTME: App-shell providers for foreground-idle data warmups.
// ABOUTME: Warms adjacent surfaces and retires disposable caches while idle.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:db_client/db_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:openvine/notifications/services/notification_refresh_coordinator.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/for_you_provider.dart';
import 'package:openvine/providers/new_videos_feed_provider.dart';
import 'package:openvine/providers/popular_videos_feed_provider.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/services/foreground_idle_warmup_coordinator.dart';

/// Tracks whether foreground feeds have recently been under user control.
class ForegroundFeedActivityGate {
  /// Creates a feed activity gate.
  ForegroundFeedActivityGate({Duration idleDelay = const Duration(seconds: 10)})
    : _idleDelay = idleDelay;

  final Duration _idleDelay;
  final _changes = StreamController<void>.broadcast();

  Timer? _idleTimer;
  bool _isIdle = true;

  /// Emits whenever foreground feed activity changes warmup eligibility.
  Stream<void> get changes => _changes.stream;

  /// Whether foreground warmup work may run.
  bool get isIdle => _isIdle;

  /// Marks the foreground feed active until [idleDelay] elapses with no update.
  void markActive() {
    _idleTimer?.cancel();
    if (_isIdle) {
      _isIdle = false;
      _changes.add(null);
    }
    _idleTimer = Timer(_idleDelay, () {
      _isIdle = true;
      _changes.add(null);
    });
  }

  /// Releases resources owned by the gate.
  void dispose() {
    _idleTimer?.cancel();
    runProviderDetached(
      _changes.close(),
      'close the foreground activity stream',
      logName: 'ForegroundFeedActivityGate',
    );
  }
}

/// Foreground feed activity gate used to keep warmups behind active swipes.
final foregroundFeedActivityGateProvider = Provider<ForegroundFeedActivityGate>(
  (ref) {
    final gate = ForegroundFeedActivityGate();
    ref.onDispose(gate.dispose);
    return gate;
  },
);

/// Coordinates low-priority data warmups for adjacent app surfaces.
final foregroundIdleWarmupCoordinatorProvider =
    Provider<ForegroundIdleWarmupCoordinator>((ref) {
      final activityGate = ref.watch(foregroundFeedActivityGateProvider);
      final coordinator = ForegroundIdleWarmupCoordinator(
        isForeground: () => ref.read(appForegroundProvider),
        isIdle: () => activityGate.isIdle,
        gateChanges: activityGate.changes,
        tasks: [
          ForegroundIdleWarmupTask(
            id: ForegroundIdleWarmupTaskId.forYou,
            cooldown: const Duration(minutes: 10),
            shouldRun: () =>
                ref.read(funnelcakeAvailableProvider).asData?.value == true,
            run: () async {
              await ref.read(forYouFeedProvider.future);
            },
          ),
          ForegroundIdleWarmupTask(
            id: ForegroundIdleWarmupTaskId.newVideos,
            cooldown: const Duration(minutes: 10),
            run: () async {
              await ref.read(
                newVideosFeedProvider(PublicationFeed.latest).future,
              );
            },
          ),
          ForegroundIdleWarmupTask(
            id: ForegroundIdleWarmupTaskId.popular,
            cooldown: const Duration(minutes: 10),
            run: () async {
              await ref.read(popularVideosFeedProvider.future);
              final popular = ref.read(popularVideosFeedProvider.notifier);
              await popular.preloadVariant(PopularVideosVariant.native);
              // An account switch can land during the first preload; the
              // second would then fetch for an account that has left (#10291).
              if (!ref.mounted) return;
              await popular.preloadVariant(PopularVideosVariant.classic);
            },
          ),
          ForegroundIdleWarmupTask(
            id: ForegroundIdleWarmupTaskId.notifications,
            cooldown: const Duration(minutes: 1),
            run: () async {
              await ref
                  .read(notificationRefreshCoordinatorProvider)
                  ?.refresh(
                    reason: NotificationRefreshReason.foregroundIdleWarmup,
                  );
            },
          ),
        ],
      );
      ref.onDispose(coordinator.dispose);
      return coordinator;
    });

/// Starts the foreground-idle warmup schedule for the app shell.
final foregroundIdleWarmupSchedulerProvider =
    Provider<ForegroundIdleWarmupScheduler>((ref) {
      final coordinator = ref.watch(foregroundIdleWarmupCoordinatorProvider);
      final scheduler = ForegroundIdleWarmupScheduler(
        requestWarmup: (trigger) => coordinator.requestWarmup(trigger: trigger),
      );
      ref.onDispose(scheduler.stop);
      return scheduler;
    });

const _retiredCacheStartupDelay = Duration(seconds: 10);
const _retiredCacheCleanupInterval = Duration(seconds: 1);
const _retiredCacheWorkBudget = Duration(milliseconds: 50);

/// The package-owned, resumable retired-cache cleanup operation.
final retiredEventCacheProvider = Provider<RetiredEventCache>(
  (ref) => RetiredEventCache(ref.watch(databaseProvider)),
);

/// Binds cache cleanup to the mounted app shell. An account switch can
/// retain the outgoing container for push deregistration after its shell
/// stops receiving lifecycle and feed activity updates.
void startCacheCleanupForApp(WidgetRef ref) {
  ref.listenManual(
    retiredEventCacheCleanupSchedulerProvider,
    (_, scheduler) => scheduler.start(),
    fireImmediately: true,
  );
}

/// Sweeps orphaned metrics once and reclaims retired caches in small batches.
/// The coordinator rechecks foreground and feed activity between tasks, and
/// isolates failures so the remaining work can still run.
final retiredEventCacheCleanupSchedulerProvider =
    Provider<ForegroundIdleWarmupScheduler>((ref) {
      final activityGate = ref.watch(foregroundFeedActivityGateProvider);
      final database = ref.watch(databaseProvider);
      final cache = ref.watch(retiredEventCacheProvider);
      final notBefore = clock.now().add(_retiredCacheStartupDelay);
      bool startupSettled() => !clock.now().isBefore(notBefore);

      late final ForegroundIdleWarmupScheduler scheduler;

      // The shell can unmount during SQL, leaving its container alive.
      // Before the lifecycle handler mounts the cached flag can also lag
      // behind the engine. Recheck both before starting more database work.
      bool canContinue() =>
          scheduler.isRunning &&
          ref.mounted &&
          ref.read(appForegroundProvider) &&
          appLifecycleStateIsForeground(
            SchedulerBinding.instance.lifecycleState,
            defaultTargetPlatform,
          );

      final coordinator = ForegroundIdleWarmupCoordinator(
        isForeground: canContinue,
        isIdle: () => activityGate.isIdle,
        gateChanges: activityGate.changes,
        tasks: [
          ForegroundIdleWarmupTask(
            id: ForegroundIdleWarmupTaskId.orphanedVideoMetrics,
            cooldown: Duration.zero,
            shouldRun: () => startupSettled() && database.metricsSweepPending,
            run: database.sweepOrphanedMetricsOnce,
          ),
          ForegroundIdleWarmupTask(
            id: ForegroundIdleWarmupTaskId.retiredEventCache,
            cooldown: Duration.zero,
            shouldRun: startupSettled,
            run: () async {
              final budget = Stopwatch()..start();
              var hasMore = true;
              try {
                do {
                  hasMore = await cache.pruneBatch();
                } while (hasMore &&
                    canContinue() &&
                    activityGate.isIdle &&
                    budget.elapsed < _retiredCacheWorkBudget);
              } catch (_) {
                // Full storage or damaged retired pages may persist. Retry on
                // the next launch, not every second for this entire session.
                scheduler.stop();
                rethrow; // The coordinator reports the failure once.
              }
              if (!hasMore) scheduler.stop();
            },
          ),
        ],
      );
      scheduler = ForegroundIdleWarmupScheduler(
        requestWarmup: (trigger) => coordinator.requestWarmup(trigger: trigger),
        interval: _retiredCacheCleanupInterval,
      );
      ref.onDispose(coordinator.dispose);
      // The shell's manual subscription closes synchronously at unmount.
      ref.onCancel(scheduler.stop);
      ref.onDispose(scheduler.stop);
      return scheduler;
    });
