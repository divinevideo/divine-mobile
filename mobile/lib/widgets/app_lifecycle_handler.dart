// ABOUTME: App lifecycle handler that pauses all videos when app goes to background
// ABOUTME: Ensures videos never play when app is not visible and manages background battery usage

import 'dart:async';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nostr_client/nostr_client.dart' show ForceReconnectOutcome;
import 'package:openvine/notifications/services/notification_refresh_coordinator.dart';
import 'package:openvine/providers/account_enforcement_providers.dart';
import 'package:openvine/providers/account_sync_lifecycle_provider.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/background_activity_provider.dart';
import 'package:openvine/providers/log_message_batcher_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/providers/recording_gallery_backup_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/services/account_state_resume_refresher.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/log_message_batcher.dart';
import 'package:unified_logger/unified_logger.dart';

/// Handles app lifecycle events for video playback
class AppLifecycleHandler extends ConsumerStatefulWidget {
  const AppLifecycleHandler({required this.child, super.key});
  final Widget child;

  @override
  ConsumerState<AppLifecycleHandler> createState() =>
      _AppLifecycleHandlerState();
}

class _AppLifecycleHandlerState extends ConsumerState<AppLifecycleHandler>
    with WidgetsBindingObserver {
  late final BackgroundActivityManager _backgroundManager;
  late final _RelayBackgroundActivity _relayBackgroundActivity;
  // Read here rather than in dispose(), where ref is no longer usable.
  late final LogMessageBatcher _logMessageBatcher;
  bool _tickersEnabled = true;
  late final StreamSubscription<bool> _hostForegroundSubscription;

  /// Whether the app reached hidden or paused, or mounted outside the
  /// foreground, since it was last resumed.
  ///
  /// A system alert, Control Center or the Android notification shade only
  /// make the app inactive. Its relay sockets stay healthy, so the return to
  /// resumed must not redial them (#9028).
  late bool _backgroundedSinceResume;

  @override
  void initState() {
    super.initState();
    _backgroundManager = ref.read(backgroundActivityManagerProvider);
    _relayBackgroundActivity = _RelayBackgroundActivity(() {
      // A background launch or termination should never create a client
      // merely to close spare connections.
      if (ref.exists(nostrServiceProvider)) {
        ref.read(nostrServiceProvider).suspendIdleRelayConnections();
      }
    });
    _backgroundManager.registerService(_relayBackgroundActivity);
    final initialLifecycle = WidgetsBinding.instance.lifecycleState;
    if (initialLifecycle == AppLifecycleState.hidden ||
        initialLifecycle == AppLifecycleState.paused) {
      _backgroundManager.onAppLifecycleStateChanged(initialLifecycle!);
    }
    _logMessageBatcher = ref.read(logMessageBatcherProvider);
    final initialLifecycleState = WidgetsBinding.instance.lifecycleState;
    _backgroundedSinceResume = _startsOutsideForeground(initialLifecycleState);
    _tickersEnabled = appLifecycleStateIsForeground(
      initialLifecycleState,
      defaultTargetPlatform,
    );
    WidgetsBinding.instance.addObserver(this);
    _hostForegroundSubscription = DivineVideoPlayerController
        .hostForegroundChanges
        .listen((focused) {
          if (!mounted) return;
          ref.read(playbackWindowFocusedProvider.notifier).setFocused(focused);
        });

    // Reconcile provider and background-manager state after this frame commits
    // in case a lifecycle transition (e.g. hidden -> resumed) arrived while no
    // AppLifecycleHandler was mounted.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reconcileCurrentLifecycleState();
    });

    // Resume any pending publish drafts after first frame,
    // but only once the user is authenticated.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      unawaited(_clearAppBadge());

      final authService = ref.read(authServiceProvider);
      if (!authService.isAuthenticated) {
        final authState = await authService.authStateStream.firstWhere(
          (state) => state == AuthState.authenticated,
          orElse: () => AuthState.unauthenticated,
        );
        if (!mounted || authState != AuthState.authenticated) return;
      }

      // Defer one more frame so the GoRouter auth-redirect can settle
      // before we surface pending publish failures.
      final settled = Completer<void>();
      WidgetsBinding.instance.addPostFrameCallback((_) => settled.complete());
      await settled.future;
      if (!mounted) return;

      await ref
          .read(videoPublishProvider.notifier)
          .resumePendingPublishes(context);
      if (!mounted) return;
      await ref.read(clipLibraryServiceProvider).migrateOldClips();
      await ref.read(draftStorageServiceProvider).migrateOldDrafts();
      // Hard-delete trashed clips past the 30-day retention window, and the
      // clip rows older builds stranded when they deleted a draft.
      // Best-effort, idempotent; failures are logged and must never block
      // app startup, nor stop the other sweep.
      final clipLibrary = ref.read(clipLibraryServiceProvider);
      await _runStartupSweep('Trash purge', clipLibrary.purgeExpiredTrash);
      await _runStartupSweep(
        'Orphaned draft clip',
        clipLibrary.purgeOrphanedDraftClips,
      );
      if (!mounted) return;
      _finishPendingGalleryBackups();
    });
  }

  /// Runs one startup sweep and logs when it starts and how long it took, so
  /// a sweep that never finishes still shows in a user's log.
  Future<void> _runStartupSweep(
    String label,
    Future<int> Function() sweep,
  ) async {
    Log.info(
      '🧹 $label sweep started',
      name: 'AppLifecycleHandler',
      category: LogCategory.video,
    );
    final stopwatch = Stopwatch()..start();
    try {
      final count = await sweep();
      Log.info(
        '🧹 $label sweep finished: $count item(s) in '
        '${stopwatch.elapsedMilliseconds} ms',
        name: 'AppLifecycleHandler',
        category: LogCategory.video,
      );
    } catch (e, st) {
      Log.error(
        '$label sweep failed after ${stopwatch.elapsedMilliseconds} ms: $e',
        name: 'AppLifecycleHandler',
        category: LogCategory.video,
        error: e,
        stackTrace: st,
      );
    }
  }

  /// Copies recordings to the gallery that were waiting for their signature,
  /// for example because they were taken offline (#10067).
  ///
  /// A backup is never worth breaking startup or resume for, so anything that
  /// fails, reading the service included, is only logged.
  void _finishPendingGalleryBackups() => runDetached(
    () async {
      if (!ref.read(authServiceProvider).isAuthenticated) return;
      await ref
          .read(recordingGalleryBackupServiceProvider)
          .finishPendingBackups();
    }(),
    'finish pending gallery backups',
    logName: 'AppLifecycleHandler',
    category: LogCategory.video,
  );

  void _reconcileCurrentLifecycleState() {
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null) return;

    final shouldBeForeground = appLifecycleStateIsForeground(
      state,
      defaultTargetPlatform,
    );
    final shouldBeFocused = playbackWindowFocusedForLifecycleState(state);
    final wasForeground = ref.read(appForegroundProvider);
    final wasFocused = ref.read(playbackWindowFocusedProvider);

    if (shouldBeForeground != wasForeground) {
      Log.info(
        '📱 Reconciling foreground gate ($wasForeground -> '
        '$shouldBeForeground) with lifecycle state ${state.name}',
        name: 'AppLifecycleHandler',
        category: LogCategory.system,
      );
      ref
          .read(appForegroundProvider.notifier)
          .setForeground(shouldBeForeground);
    }
    if (shouldBeFocused != wasFocused) {
      ref
          .read(playbackWindowFocusedProvider.notifier)
          .setFocused(
            shouldBeFocused,
          );
    }
    if (_tickersEnabled != shouldBeForeground) {
      setState(() => _tickersEnabled = shouldBeForeground);
    }
    if (_backgroundManager.isAppInForeground != shouldBeForeground) {
      _backgroundManager.onAppLifecycleStateChanged(state);
    }
    if (state == AppLifecycleState.resumed && !wasForeground) {
      // A resume landed while no handler was mounted; restore post-resume
      // relay connectivity that didChangeAppLifecycleState(resumed) missed.
      _backgroundedSinceResume = false;
      runDetached(
        _reconnectRelays(),
        'reconnect relays after reconciled app resume',
        logName: 'AppLifecycleHandler',
        category: LogCategory.system,
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _backgroundManager.unregisterService(_relayBackgroundActivity);
    unawaited(_hostForegroundSubscription.cancel());
    // This widget is account-scoped while the batcher is device-scoped. Flush
    // pending summaries without cancelling the timer on account swaps.
    _logMessageBatcher.flush();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // Notify background activity manager first
    _backgroundManager.onAppLifecycleStateChanged(state);

    if (state != AppLifecycleState.resumed) {
      // Inactive is routine on desktop, but this no-ops unless an editor
      // autosave debounce is pending. Detached may be the only signal before
      // process teardown, so flush before the state-specific work below.
      unawaited(ref.read(videoEditorProvider.notifier).flushPendingAutosave());
    }

    switch (state) {
      case AppLifecycleState.resumed:
        unawaited(ref.read(accountSyncLifecycleProvider)?.flush());
        ref.read(playbackWindowFocusedProvider.notifier).setFocused(true);
        Log.info(
          '📱 App resumed from background - restoring activities',
          name: 'AppLifecycleHandler',
          category: LogCategory.system,
        );

        // Reset performance tracker sessions to prevent stale start
        // times from producing absurd load-time measurements (e.g.
        // 27+ hours) when providers re-fire on resume.
        ref.read(feedPerformanceTrackerProvider).resetAllSessions();
        ref.read(screenAnalyticsServiceProvider).resetAllSessions();
        ref.read(surfacePerformanceTrackerProvider).resetAllSessions();

        // Notify foreground state provider - enables visibility detection
        ref.read(appForegroundProvider.notifier).setForeground(true);
        ref.invalidate(accountEnforcementStatusProvider);

        if (!_tickersEnabled) {
          setState(() => _tickersEnabled = true);
        }

        // iOS and Android can silently drop sockets while the app is in the
        // background, so a real background redials every relay. Redialling
        // after a transient inactive would only drop replies in flight.
        if (_backgroundedSinceResume) {
          runDetached(
            _reconnectRelays(),
            'reconnect relays after app resume',
            logName: 'AppLifecycleHandler',
            category: LogCategory.system,
          );
        }
        _backgroundedSinceResume = false;
        unawaited(_clearAppBadge());
        // Coming back is often coming back online, so recordings waiting for
        // their signature may be backed up now.
        _finishPendingGalleryBackups();
        unawaited(
          ref
              .read(notificationRefreshCoordinatorProvider)
              ?.refresh(reason: NotificationRefreshReason.appResume),
        );

        // Refetch protected-minor account state so a server-side flip that
        // landed while idle-authenticated is picked up on resume, rather than
        // waiting for the next relaunch or re-auth. TTL-guarded internally so a
        // frequent backgrounder doesn't hit Keycast on every foreground. An
        // account with no answer yet is asked again by
        // ProtectedMinorStatusRetry.
        ref
            .read(accountStateResumeRefresherProvider)
            .refreshOnResume(
              authenticated: ref.read(authServiceProvider).isAuthenticated,
            );

        // Don't force resume playback. Foreground, route, and overlay gates
        // decide which mounted feed may play.
        Log.info(
          '📱 App resumed - foreground playback gates restored',
          name: 'AppLifecycleHandler',
          category: LogCategory.system,
        );

      case AppLifecycleState.inactive:
        if (playbackFollowsWindowFocus()) {
          // Focus loss pauses media without rebuilding readiness-gated feeds.
          ref.read(playbackWindowFocusedProvider.notifier).setFocused(false);
        }
        if (_inactiveDisablesForegroundPlayback(defaultTargetPlatform)) {
          Log.info(
            '📱 App became inactive - disabling foreground playback gates',
            name: 'AppLifecycleHandler',
            category: LogCategory.system,
          );
          ref.read(appForegroundProvider.notifier).setForeground(false);
          if (_tickersEnabled) {
            setState(() => _tickersEnabled = false);
          }
        } else {
          // Desktop focus changes leave app readiness and animations active.
          Log.debug(
            '📱 App became inactive (desktop focus change) - keeping app readiness active',
            name: 'AppLifecycleHandler',
            category: LogCategory.system,
          );
        }

      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _backgroundedSinceResume = true;
        Log.info(
          '📱 App backgrounded - disabling foreground playback gates',
          name: 'AppLifecycleHandler',
          category: LogCategory.system,
        );

        // Playback pause is handled by appForegroundProvider=false:
        // - pooled FeedVideos forwards isActive=false to InfiniteVideoFeed
        // - activeVideoIdProvider returns null for legacy video items.
        ref.read(appForegroundProvider.notifier).setForeground(false);

        if (_tickersEnabled) {
          setState(() => _tickersEnabled = false);
        }

      case AppLifecycleState.detached:
        // App is being terminated
        unawaited(VideoEditorRenderService.cancelActiveNativeTasks());
    }
  }

  /// Reconnects relay WebSocket connections after the app returns from the
  /// background.
  ///
  /// iOS/Android often silently drop WebSocket connections when apps are
  /// backgrounded. The connection status may still show "connected" but
  /// the socket is actually dead. This causes subscriptions to timeout
  /// because messages are sent to a dead socket and never reach the relay.
  Future<void> _reconnectRelays() async {
    try {
      final nostrClient = ref.read(nostrServiceProvider);
      nostrClient.resumeIdleRelayConnections();
      final outcome = await nostrClient.forceReconnectAll();
      final connected =
          '${nostrClient.connectedRelayCount} of '
          '${nostrClient.configuredRelayCount}';
      Log.info(
        switch (outcome) {
          ForceReconnectOutcome.completed =>
            '📱 Relay reconnect after app resume finished: $connected relays '
                'connected',
          ForceReconnectOutcome.stillDialling =>
            '📱 Relay reconnect after app resume ended with relays still '
                'connecting ($connected connected)',
        },
        name: 'AppLifecycleHandler',
        category: LogCategory.system,
      );
    } catch (e) {
      Log.warning(
        '📱 Failed to reconnect relays on resume: $e',
        name: 'AppLifecycleHandler',
        category: LogCategory.system,
      );
    }
  }

  Future<void> _clearAppBadge() async {
    try {
      await ref.read(appBadgeServiceProvider).clear();
    } catch (e, st) {
      Log.warning(
        'App badge clear failed during lifecycle handling: $e\n$st',
        name: 'AppLifecycleHandler',
        category: LogCategory.system,
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      TickerMode(enabled: _tickersEnabled, child: widget.child);
}

final class _RelayBackgroundActivity implements BackgroundAwareService {
  const _RelayBackgroundActivity(this._suspend);

  final VoidCallback _suspend;

  @override
  String get serviceName => 'RelayBackgroundActivity';

  @override
  void onExtendedBackground() => _suspend();

  @override
  void onAppBackgrounded() {
    // Keep sockets through short background transitions.
  }

  @override
  void onAppResumed() {
    // The lifecycle handler releases suspension before its foreground redial.
  }
}

/// Whether a handler mounting in [state] counts as coming from the background.
///
/// A silent push launches the app straight into the background, and it gets no
/// hidden or paused transition before iOS suspends it; `null` is a foreground
/// launch the engine has not reported yet (see
/// `shouldSuspendDownloadsAtLaunch`).
bool _startsOutsideForeground(AppLifecycleState? state) =>
    state != null && state != AppLifecycleState.resumed;

bool _inactiveDisablesForegroundPlayback(TargetPlatform platform) =>
    !appLifecycleStateIsForeground(AppLifecycleState.inactive, platform);
