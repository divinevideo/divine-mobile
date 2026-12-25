// ABOUTME: Builds the StartupCoordinator with every registered phase
// ABOUTME: Lifted out of main.dart so the phase list is its own unit (#3337)

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:cache_sync/cache_sync.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/features/app/startup/startup_coordinator.dart';
import 'package:openvine/features/app/startup/startup_phase.dart';
import 'package:openvine/notifications/notification_tap_router.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/crash_reporting_provider.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/install_source_provider.dart';
import 'package:openvine/providers/live_account_container.dart';
import 'package:openvine/providers/log_message_batcher_provider.dart';
import 'package:openvine/providers/media_cache_budget_provider.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/shorebird_availability_provider.dart';
import 'package:openvine/providers/startup_performance_provider.dart';
import 'package:openvine/services/analytics_service.dart';
import 'package:openvine/services/bandwidth_tracker_service.dart';
import 'package:openvine/services/classic_viner_seed_preload_service.dart';
import 'package:openvine/services/crash_reporting_service.dart';
import 'package:openvine/services/notification_helpers.dart'
    show fcmPayloadWithMessageId, parseFcmPayload;
import 'package:openvine/services/performance_monitoring_service.dart';
import 'package:openvine/services/startup_performance_service.dart';
import 'package:openvine/services/video_format_preference.dart';
import 'package:openvine/startup/app_bootstrap.dart';
import 'package:openvine/startup/startup_phases.dart';
import 'package:openvine/startup/timed_startup_task.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/platform_support.dart';
import 'package:unified_logger/unified_logger.dart';

typedef VideoCacheManifestInitializer = Future<void> Function({
  required StartupPerformanceService startupPerformance,
  required CrashReportingService crashReporting,
  required Future<void> Function() refreshMediaCacheBudget,
});

StartupCoordinator createStartupCoordinator(
  ProviderContainer container, {
  @visibleForTesting
  VideoCacheManifestInitializer videoCacheManifestInitializer =
      initializeVideoCacheManifest,
}) {
  final startupPerformance = container.read(startupPerformanceServiceProvider);
  final crashReporting = container.read(crashReportingServiceProvider);
  final coordinator = StartupCoordinator(crashReporter: crashReporting);

  coordinator.registerService(
    name: 'EnvironmentService',
    phase: StartupPhase.critical,
    initialize: () async {
      await runTimedStartupTask(
        startupPerformance: startupPerformance,
        crashReporting: crashReporting,
        phaseName: 'environment_service',
        initializationStep: 'Initializing environment service',
        task: () async {
          await container
              .read(environmentServiceProvider)
              .initialize(
                sharedPreferences: container.read(sharedPreferencesProvider),
              );
          Log.info(
            '[INIT] EnvironmentService initialized: '
            '${container.read(currentEnvironmentProvider).displayName}',
            name: 'Main',
            category: LogCategory.system,
          );
        },
      );
    },
  );

  coordinator.registerService(
    name: 'CoreServices',
    phase: StartupPhase.essential,
    initialize: () async {
      await runTimedStartupTask(
        startupPerformance: startupPerformance,
        crashReporting: crashReporting,
        phaseName: 'core_services',
        initializationStep: 'Initializing core services',
        task: () => initializeCoreServices(container),
      );
    },
  );

  coordinator.registerService(
    name: 'PlaybackAudioSession',
    phase: StartupPhase.essential,
    initialize: () async {
      await runTimedStartupTask(
        startupPerformance: startupPerformance,
        crashReporting: crashReporting,
        phaseName: 'audio_session',
        initializationStep: 'Configuring playback audio session',
        task: configurePlaybackAudioSession,
      );
    },
    optional: true,
  );

  coordinator.registerService(
    name: 'HiveStorage',
    phase: StartupPhase.critical,
    initialize: () async {
      await runTimedStartupTask(
        startupPerformance: startupPerformance,
        crashReporting: crashReporting,
        phaseName: 'hive_storage',
        initializationStep: 'Initializing Hive storage',
        task: initializeHiveStorage,
      );
    },
  );
  // Critical phase (best-effort): first-frame BLoCs can subscribe to
  // disk-backed caches.
  coordinator.registerService(
    name: 'CacheSync',
    phase: StartupPhase.critical,
    initialize: CacheSync.init,
    optional: true,
  );

  coordinator.registerService(
    name: 'SeenVideosService',
    phase: StartupPhase.standard,
    initialize: () => container.read(seenVideosServiceProvider).initialize(),
    optional: true,
  );

  coordinator.registerService(
    name: 'BandwidthTracker',
    phase: StartupPhase.standard,
    initialize: bandwidthTracker.initialize,
    optional: true,
  );

  coordinator.registerService(
    name: 'VideoFormatPreference',
    phase: StartupPhase.standard,
    initialize: videoFormatPreference.initialize,
    optional: true,
  );

  coordinator.registerService(
    name: 'UploadManager',
    phase: StartupPhase.standard,
    dependencies: const ['HiveStorage'],
    initialize: () => container.read(uploadManagerProvider).initialize(),
    optional: true,
  );

  // Critical phase: traces started before this completes are dropped on the
  // floor — `startOperationTrace` hands back a no-op handle. In `deferred`
  // that silently cost every cold-start
  // measurement, including the `feed_load_homeFeed` and `feed_load_discovery`
  // traces, which mount while the later phases are still working through their
  // queue (#7118). Cost here is a single platform round-trip that runs in
  // parallel with the disk-backed services above, so it does not extend the
  // phase.
  coordinator.registerService(
    name: 'PerformanceMonitoring',
    phase: StartupPhase.critical,
    initialize: () async {
      // Read here rather than at registration: these providers are
      // override-only, and the coordinator is also built in tests that never
      // run this phase.
      final distributedBuild = PerformanceMonitoringService.isDistributedBuild(
        shorebirdAvailable: container.read(shorebirdAvailableProvider),
        installSource: container.read(installSourceProvider),
      );
      // The stored decision, because `AnalyticsService` has not loaded it yet
      // and traces start in this phase (#11398).
      final analyticsConsent = AnalyticsService.storedAnalyticsConsent(
        container.read(sharedPreferencesProvider),
      );
      await runTimedStartupTask(
        startupPerformance: startupPerformance,
        crashReporting: crashReporting,
        phaseName: 'performance_monitoring',
        initializationStep: 'Initializing performance monitoring',
        task: () => container
            .read(performanceMonitoringServiceProvider)
            .initialize(
              distributedBuild: distributedBuild,
              analyticsConsent: analyticsConsent,
            ),
      );
      final monitor = container.read(performanceMonitoringServiceProvider);
      if (monitor.isEnabled) {
        startupPerformance.attachPerformanceMonitor(monitor);
      }
    },
    optional: true,
  );

  coordinator.registerService(
    name: 'LoggingConfig',
    phase: StartupPhase.deferred,
    initialize: () async {
      await runTimedStartupTask(
        startupPerformance: startupPerformance,
        crashReporting: crashReporting,
        phaseName: 'logging_config',
        initializationStep: 'Initializing logging configuration',
        task: () async {
          await container.read(loggingConfigServiceProvider).initialize();
          container.read(logMessageBatcherProvider).initialize();
        },
      );
    },
    optional: true,
  );

  // Intentionally essential (not deferred): the manifest must be ready before
  // the first frame so getCachedFileSync() can serve already-cached videos
  // instantly on cold launch without falling through to the slower async path.
  // Filesystem verification (`aliases.json` read + `existsSync` per entry)
  // runs off the UI isolate via `compute` so manifest hydration stays
  // non-blocking on frame 1.
  coordinator.registerService(
    name: 'VideoCacheManifest',
    phase: StartupPhase.essential,
    initialize: () {
      final liveContainer = liveAccountContainer(container);
      return videoCacheManifestInitializer(
        startupPerformance: startupPerformance,
        crashReporting: crashReporting,
        refreshMediaCacheBudget: () =>
            liveContainer().read(mediaCacheBudgetServiceProvider).refresh(),
      );
    },
    optional: true,
  );

  if (!kIsWeb) {
    final classicVinerSeedPreload = ClassicVinerSeedPreloadService();
    // On web, loading the bundled seed JSON is an HTTP download and `compute`
    // decodes it on the main thread, both on the first-boot path.
    coordinator.registerService(
      name: 'SeedDataPreload',
      phase: StartupPhase.deferred,
      initialize: () => initializeSeedDataPreload(
        container,
        startupPerformance: startupPerformance,
        crashReporting: crashReporting,
        classicVinerService: classicVinerSeedPreload,
      ),
      optional: true,
    );

    coordinator.registerService(
      name: 'C2paDebrisSweep',
      phase: StartupPhase.deferred,
      initialize: sweepC2paDebris,
      optional: true,
    );

    coordinator.registerService(
      name: 'UndeletedAccountFiles',
      phase: StartupPhase.deferred,
      initialize: () => retryUndeletedAccountFiles(container),
      optional: true,
    );

    coordinator.registerService(
      name: 'SeedMediaMaintenance',
      phase: StartupPhase.deferred,
      initialize: () => initializeSeedMediaMaintenance(
        startupPerformance: startupPerformance,
        crashReporting: crashReporting,
        classicVinerService: classicVinerSeedPreload,
      ),
      optional: true,
    );
  }

  // Critical phase (in-memory only): stores credentials for lazy native SDK
  // initialization so early support/report calls never race deferred startup.
  coordinator.registerService(
    name: 'ZendeskSupport',
    phase: StartupPhase.critical,
    initialize: () => initializeZendeskSupport(
      startupPerformance: startupPerformance,
      crashReporting: crashReporting,
    ),
    optional: true,
  );

  // firebase_messaging only supports Android, iOS, and macOS.
  // firebase_options.dart throws UnsupportedError for Linux/Windows.
  if (isFirebaseSupported && !kIsWeb) {
    coordinator.registerService(
      name: 'PushNotifications',
      phase: StartupPhase.deferred,
      initialize: () async {
        // Taps can arrive long after an account switch has disposed
        // `container`, so every route resolves the live one (#9764).
        final liveContainer = liveAccountContainer(container);
        FirebaseMessaging.onBackgroundMessage(
          firebaseMessagingBackgroundHandler,
        );

        // Check if app was launched from a push notification tap (cold start)
        final initialMessage = await FirebaseMessaging.instance
            .getInitialMessage();
        if (initialMessage != null) {
          final parsed = parseFcmPayload(
            fcmPayloadWithMessageId(
              initialMessage.data,
              initialMessage.messageId,
            ),
          );
          if (parsed != null) {
            Log.info(
              'App launched from push notification (type: '
              '${parsed.notificationType})',
              name: 'main',
              category: LogCategory.system,
            );
            unawaited(
              routeNotificationTap(
                messageId: parsed.messageId,
                campaignRevisionId: parsed.campaignRevisionId,
                openSource: NotificationOpenSource.osColdStart,
                referencedAddress: parsed.referencedAddress,
                referencedEventId: parsed.referencedEventId,
                eventId: parsed.eventId,
                notificationType: parsed.notificationType,
                senderPubkey: parsed.senderPubkey,
                receiverPubkey: parsed.receiverPubkey,
                tapTargetType: parsed.tapTargetType,
                tapTargetValue: parsed.tapTargetValue,
                container: liveContainer(),
              ),
            );
          }
        }

        // Local-notification cold-start: Android pushes are data-only and
        // rendered by flutter_local_notifications, so a tap that launches the
        // app from a terminated state arrives here — not via getInitialMessage,
        // which only covers OS-rendered pushes (iOS).
        final launchTap = await liveContainer()
            .read(notificationServiceProvider)
            .takeLaunchNotificationTap();
        if (launchTap != null) {
          Log.info(
            'App launched from local notification (type: '
            '${launchTap.notificationType})',
            name: 'main',
            category: LogCategory.system,
          );
          unawaited(
            routeNotificationTap(
              messageId: launchTap.messageId,
              campaignRevisionId: launchTap.campaignRevisionId,
              openSource: NotificationOpenSource.localColdStart,
              referencedAddress: launchTap.referencedAddress,
              referencedEventId: launchTap.referencedEventId,
              eventId: launchTap.eventId,
              notificationType: launchTap.notificationType,
              senderPubkey: launchTap.senderPubkey,
              receiverPubkey: launchTap.receiverPubkey,
              tapTargetType: launchTap.tapTargetType,
              tapTargetValue: launchTap.tapTargetValue,
              container: liveContainer(),
            ),
          );
        }

        // Handle taps on notifications while app is in background
        FirebaseMessaging.onMessageOpenedApp.listen(
          (message) => runDetached(
            routeBackgroundPushTap(
              fcmPayloadWithMessageId(message.data, message.messageId),
              liveContainer: liveContainer,
            ),
            'route a background push tap',
            logName: 'main',
            category: LogCategory.system,
          ),
        );
      },
      optional: true,
    );
  }

  return coordinator;
}

@visibleForTesting
StartupCoordinator createStartupCoordinatorForTesting(
  ProviderContainer container, {
  VideoCacheManifestInitializer videoCacheManifestInitializer =
      initializeVideoCacheManifest,
}) {
  return createStartupCoordinator(
    container,
    videoCacheManifestInitializer: videoCacheManifestInitializer,
  );
}
