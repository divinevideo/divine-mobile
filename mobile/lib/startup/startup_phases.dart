// ABOUTME: The individual startup phases the coordinator and bootstrap run
// ABOUTME: Public so both callers can reach them across libraries (#3337)

import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:openvine/config/screenshot_mode.dart';
import 'package:openvine/config/zendesk_config.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/live_account_container.dart';
import 'package:openvine/providers/native_proofmode_hooks.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/services/c2pa_debris_janitor.dart';
import 'package:openvine/services/classic_viner_seed_preload_service.dart';
import 'package:openvine/services/crash_reporting_service.dart';
import 'package:openvine/services/hive_storage_service.dart';
import 'package:openvine/services/openvine_media_cache.dart';
import 'package:openvine/services/screenshot_mode_service.dart';
import 'package:openvine/services/seed_data_preload_service.dart';
import 'package:openvine/services/seed_media_cleanup_service.dart';
import 'package:openvine/services/startup_performance_service.dart';
import 'package:openvine/services/zendesk_support_service.dart';
import 'package:openvine/startup/timed_startup_task.dart';
import 'package:openvine/utils/animated_sticker.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/library_audio_migration.dart';
import 'package:openvine/utils/open_vine_image_cache.dart';
import 'package:openvine/utils/pending_verification_restore_policy.dart';
import 'package:openvine/utils/startup_timing.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:unified_logger/unified_logger.dart';

/// Initialize core identity services after the first frame.
Future<void> initializeCoreServices(ProviderContainer container) async {
  Log.info(
    '[INIT] Starting service initialization...',
    name: 'Main',
    category: LogCategory.system,
  );

  // Migrate any pre-secure-storage identity key into SecureKeyStorage before
  // the auth layer reads it. Runs on the shared storage instance so
  // AuthService's subsequent read is a warm cache hit.
  await migrateLegacyNostrKeys(container.read(secureKeyStorageProvider));
  Log.info(
    '[INIT] ✅ Legacy key migration checked',
    name: 'Main',
    category: LogCategory.system,
  );

  // Persisted audio paths already resolve to the library root. Move legacy
  // imports before auth makes the editor and My Sounds available.
  await migrateDraftOwnedAudioImports();

  // Initialize auth service
  // NOTE: NostrService (relay connections) is initialized lazily in AuthService
  // when user actually authenticates, to avoid blocking startup for unauthenticated users
  await traceStartupStage(
    StartupStage.accountRestore,
    () => container.read(authServiceProvider).initialize(),
  );
  Log.info(
    '[INIT] ✅ AuthService initialized',
    name: 'Main',
    category: LogCategory.system,
  );

  // Static signing utility: its creator-binding, recording-hash and late-proof
  // seams need a container, so they are assigned here rather than with the
  // reporter seams in bootstrap. They resolve the live account container per
  // call, because an account switch disposes this one.
  bindNativeProofModeHooks(liveAccountContainer(container));

  await restorePendingEmailVerificationOnStartup(container);

  if (ScreenshotMode.enabled) {
    await buildScreenshotModeService(container).prepare();
    // The native side wrote the capture route + seed flag into
    // SharedPreferences at launch (AppDelegate). Load them, seed editor
    // clips if requested, then drive the router imperatively —
    // initialLocation resolves before this runs, so it can't be used.
    ScreenshotMode.loadLaunchConfig(container.read(sharedPreferencesProvider));
    if (ScreenshotMode.seedClips) {
      await seedScreenshotEditorClips(container);
    }
    final screenshotRoute = ScreenshotMode.initialRoute;
    if (screenshotRoute != null) {
      container.read(goRouterProvider).go(screenshotRoute);
    }
    Log.info(
      '[INIT] ✅ Screenshot mode prepared',
      name: 'Main',
      category: LogCategory.system,
    );
  }

  Log.info(
    '[INIT] ✅ Core services initialized',
    name: 'Main',
    category: LogCategory.system,
  );
}

/// Restore the email-verification screen on a plain cold reopen (no deep link).
///
/// When the user has an unexpired pending record belonging to the current
/// startup identity, route them back to the PIN screen so they can finish.
/// Verification deep links (token mode) are handled by
/// [EmailVerificationListener]. This only fires while the router is still on
/// Welcome or the landing Welcome redirects to, as
/// [pendingEmailVerificationStartupLocation] checks, and leaves any other
/// location alone. A signed-in account still on the minor-account review
/// loading screen is not restored.
Future<void> restorePendingEmailVerificationOnStartup(
  ProviderContainer container,
) async {
  final authService = container.read(authServiceProvider);
  // An account that can own no pending record never goes back to
  // verification. Skip the load: on Android it is a delete and five secure
  // storage reads, and the rest of startup waits for this phase (#11991).
  if (!mayRestorePendingEmailVerification(
    authState: authService.authState,
    isAnonymous: authService.isAnonymous,
    currentPublicKeyHex: authService.currentPublicKeyHex,
  )) {
    return;
  }
  final pending = await container
      .read(pendingVerificationServiceProvider)
      .load();
  final router = container.read(goRouterProvider);
  final currentPath = router.routeInformationProvider.value.uri.path;
  final target = pendingEmailVerificationStartupLocation(
    pending: pending,
    authState: authService.authState,
    isAnonymous: authService.isAnonymous,
    currentPublicKeyHex: authService.currentPublicKeyHex,
    currentPath: currentPath,
  );
  if (target == null) {
    if (pending != null) {
      // Only report known startup destinations, not dynamic deep-link paths.
      final startupPath =
          currentPath == RoutePaths.welcome ||
              isAuthEntryRedirectLanding(currentPath)
          ? currentPath
          : 'other';
      Log.info(
        'Pending email verification not restored from '
        '$startupPath: '
        'authState=${authService.authState.name}, '
        'anonymous=${authService.isAnonymous}, '
        'ownerBound=${pending.ownerPublicKeyHex != null}, '
        'ownerMatches='
        '${pending.ownerPublicKeyHex == authService.currentPublicKeyHex}',
        name: 'Main',
        category: LogCategory.auth,
      );
    }
    return;
  }

  Log.info(
    'Restoring pending email verification on cold start',
    name: 'Main',
    category: LogCategory.auth,
  );
  router.go(target);
}

Future<void> configurePlaybackAudioSession() async {
  final session = await AudioSession.instance;
  await session.configure(
    const AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.playback,
      avAudioSessionMode: AVAudioSessionMode.moviePlayback,
      androidAudioAttributes: AndroidAudioAttributes(
        contentType: AndroidAudioContentType.movie,
        usage: AndroidAudioUsage.media,
      ),
    ),
  );
}

Future<void> initializeHiveStorage() => HiveStorageService.initialize();

/// Sweeps the media caches, then sizes them to the disk.
///
/// The sweeps come first because they measure what each cache holds, which
/// [refreshBudget] counts as space the caches may keep. Sizing before then
/// would count the caches as empty and trim them further than the disk needs.
@visibleForTesting
Future<void> sweepThenBudgetMediaCaches({
  required List<Future<void> Function()> sweeps,
  required Future<void> Function() refreshBudget,
}) async {
  await Future.wait([for (final sweep in sweeps) sweep()]);
  await refreshBudget();
}

Future<void> initializeVideoCacheManifest({
  required StartupPerformanceService startupPerformance,
  required CrashReportingService crashReporting,
  required Future<void> Function() refreshMediaCacheBudget,
}) async {
  if (kIsWeb) return;

  await runTimedStartupTask(
    startupPerformance: startupPerformance,
    crashReporting: crashReporting,
    phaseName: 'video_cache',
    initializationStep: 'Initializing video cache manifest',
    task: () async {
      try {
        await initializeMediaCache();
        // Reclaim leaked files, trim the caches under their budgets, then
        // size the video and image ones to the disk — detached so it never
        // blocks startup.
        runDetached(
          sweepThenBudgetMediaCaches(
            sweeps: [
              openVineMediaCache.enforceCacheLimits,
              openVineImageCache.enforceCacheLimits,
              if (offersAnimatedStickers)
                openVineStickerCache.enforceCacheLimits,
            ],
            refreshBudget: refreshMediaCacheBudget,
          ),
          'sweep and size the media caches',
          logName: 'Main',
          category: LogCategory.storage,
        );
      } catch (e) {
        Log.error(
          '[STARTUP] Video cache initialization failed: $e',
          name: 'Main',
          category: LogCategory.system,
        );
      }
    },
  );
}

Future<void> sweepC2paDebris() async {
  final directories = await Future.wait([
    getApplicationDocumentsDirectory(),
    getTemporaryDirectory(),
  ]);
  await Future.wait([
    for (final directory in directories)
      C2paDebrisJanitor.deleteStaleDebrisInBackground(directory),
  ]);
}

/// Tries again to delete the files that the deletion of an account left behind.
Future<void> retryUndeletedAccountFiles(ProviderContainer container) =>
    container.read(accountMediaCleanupServiceProvider).retryUndeletedFiles();

// TODO(#12209): Remove once builds that wrote divine-parent-consent have aged out.
/// Removes private recordings and upload snapshots abandoned by older builds.
Future<void> sweepRetiredGreenlightFiles() async {
  try {
    final temporary = await getTemporaryDirectory();
    final legacy = Directory(p.join(temporary.path, 'divine-parent-consent'));
    if (legacy.existsSync()) {
      await legacy.delete(recursive: true);
    }
  } catch (e, stackTrace) {
    Log.warning(
      'Could not remove retired Greenlight temporary files',
      name: 'AppBootstrap',
      category: LogCategory.storage,
      // Filesystem exceptions can include private recording paths.
      error: e is FileSystemException
          ? 'FileSystemException (OS error ${e.osError?.errorCode ?? 'unknown'})'
          : e.runtimeType,
      stackTrace: stackTrace,
    );
  }
}

Future<void> initializeSeedDataPreload(
  ProviderContainer container, {
  required StartupPerformanceService startupPerformance,
  required CrashReportingService crashReporting,
  ClassicVinerSeedPreloadService? classicVinerService,
}) async {
  await runTimedStartupTask(
    startupPerformance: startupPerformance,
    crashReporting: crashReporting,
    phaseName: 'seed_data_preload',
    initializationStep:
        'Cleaning up old archive data and loading curated profiles',
    task: () async {
      try {
        final db = container.read(databaseProvider);
        await SeedDataPreloadService.loadSeedDataIfNeeded(
          db,
          preferences: container.read(sharedPreferencesProvider),
          classicVinerService: classicVinerService,
        );
      } catch (e, stack) {
        Log.error(
          '[SEED] Data preload failed (non-critical): $e',
          name: 'Main',
          category: LogCategory.system,
        );
        Log.verbose(
          '[SEED] Stack: $stack',
          name: 'Main',
          category: LogCategory.system,
        );
      }
    },
  );
}

Future<void> initializeSeedMediaMaintenance({
  required StartupPerformanceService startupPerformance,
  required CrashReportingService crashReporting,
  ClassicVinerSeedPreloadService? classicVinerService,
}) async {
  await runTimedStartupTask(
    startupPerformance: startupPerformance,
    crashReporting: crashReporting,
    phaseName: 'seed_media_maintenance',
    initializationStep: 'Cleaning up seed media',
    task: () async {
      try {
        await SeedMediaCleanupService().cleanUpStrandedSeedMediaIfNeeded();
        final vinerService =
            classicVinerService ?? ClassicVinerSeedPreloadService();
        await vinerService.preloadAvatarImagesIfNeeded(
          cacheWriter:
              ({
                required String cacheKey,
                required Uint8List bytes,
                required String fileExtension,
              }) async {
                await openVineImageCache.putFile(
                  cacheKey,
                  bytes,
                  fileExtension: fileExtension,
                );
              },
        );
      } catch (e, stack) {
        Log.error(
          '[SEED] Media maintenance failed (non-critical): $e',
          name: 'Main',
          category: LogCategory.system,
        );
        Log.verbose(
          '[SEED] Stack: $stack',
          name: 'Main',
          category: LogCategory.system,
        );
      }
    },
  );
}

Future<void> initializeZendeskSupport({
  required StartupPerformanceService startupPerformance,
  required CrashReportingService crashReporting,
}) async {
  await runTimedStartupTask(
    startupPerformance: startupPerformance,
    crashReporting: crashReporting,
    phaseName: 'zendesk',
    initializationStep: 'Configuring Zendesk Support SDK',
    task: () async {
      try {
        // Configure credentials only; defer native SDK initialization until
        // the user opens support or files a report so the native main thread
        // is not blocked during startup.
        final zendeskConfigured = ZendeskSupportService.configure(
          appId: ZendeskConfig.appId,
          clientId: ZendeskConfig.clientId,
          zendeskUrl: ZendeskConfig.zendeskUrl,
        );
        if (zendeskConfigured) {
          Log.info(
            '[STARTUP] Zendesk Support SDK configured for lazy initialization',
            name: 'Main',
            category: LogCategory.system,
          );
          crashReporting.logInitializationStep(
            '✓ Zendesk configured (lazy init)',
          );
        } else {
          Log.info(
            '[STARTUP] Zendesk Support SDK not configured (credentials missing)',
            name: 'Main',
            category: LogCategory.system,
          );
          crashReporting.logInitializationStep(
            '○ Zendesk skipped (no credentials)',
          );
        }
      } catch (e) {
        Log.warning(
          '[STARTUP] Zendesk configuration failed: $e',
          name: 'Main',
          category: LogCategory.system,
        );
        crashReporting.logInitializationStep(
          '✗ Zendesk failed: $e',
        );
      }
    },
  );
}
