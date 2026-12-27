// ABOUTME: Analytics service for tracking video views with user opt-out support
// ABOUTME: Publishes Kind 22236 ephemeral Nostr view events for decentralized analytics

import 'dart:async';
import 'dart:convert';

import 'package:analytics/analytics.dart';
import 'package:crypto/crypto.dart';
import 'package:db_client/db_client.dart';
import 'package:flutter/foundation.dart';
import 'package:models/models.dart';
import 'package:openvine/generated/product_analytics.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/performance_monitoring_service.dart';
import 'package:openvine/services/product_event_queue.dart';
import 'package:openvine/services/view_event_publisher.dart';
import 'package:openvine/services/view_event_retry_service.dart';
import 'package:openvine/utils/playback_loops.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:uuid/uuid.dart';

/// Service for tracking video analytics with privacy controls.
///
/// Publishes Kind 22236 ephemeral Nostr view events via [ViewEventPublisher].
/// The relay processes these events in real-time for creator analytics,
/// recommendation systems, and aggregated view stats.
///
/// Stats are available via the relay REST API:
/// - GET /api/videos/{id}/views - Retrieve view stats
/// - GET /api/videos/{id}/stats - Retrieve engagement stats
class AnalyticsService implements BackgroundAwareService {
  AnalyticsService({
    required BackgroundActivityManager backgroundActivityManager,
    ViewEventPublisher? viewEventPublisher,
    PendingViewEventsDao? pendingViewEventsDao,
    ViewEventRetryService? viewEventRetryService,
    ProductEventQueue? productEventQueue,
    AnalyticsCollectionControl? analyticsCollectionControl,
    PerformanceConsentControl? performanceConsentControl,
    String? Function()? currentUserPubkey,
    String Function()? anonymousId,
    String Function()? sessionId,
    String Function()? platform,
    String Function()? appVersion,
    DateTime Function()? now,
    bool? productAnalyticsEnabled,
    bool requireProductOptIn = false,
    bool? consumptionAnalyticsEnabled,
    @visibleForTesting bool? disableNostrPublishing,
  }) : _backgroundActivityManager = backgroundActivityManager,
       _viewEventPublisher = viewEventPublisher,
       _pendingViewEventsDao = pendingViewEventsDao,
       _viewEventRetryService = viewEventRetryService,
       _productEventQueue = productEventQueue,
       _analyticsCollectionControl = analyticsCollectionControl,
       _performanceConsentControl = performanceConsentControl,
       _currentUserPubkey = currentUserPubkey,
       _anonymousIdOverride = anonymousId,
       _sessionIdOverride = sessionId,
       _platform = platform ?? _defaultPlatform,
       _appVersion = appVersion ?? _emptyString,
       _now = now ?? DateTime.now,
       _requireProductOptIn = requireProductOptIn,
       _productBuildEnabled =
           productAnalyticsEnabled ??
           (const bool.fromEnvironment('PRODUCT_ANALYTICS_ENABLED') ||
               const String.fromEnvironment(
                     'DEFAULT_ENV',
                   ).toUpperCase() ==
                   'STAGING'),
       _consumptionAnalyticsEnabled =
           consumptionAnalyticsEnabled ??
           const bool.fromEnvironment('CONSUMPTION_ANALYTICS_ENABLED'),
       _disableNostrPublishing = disableNostrPublishing ?? false;

  static const Uuid _uuid = Uuid();

  static String _emptyString() => '';

  static String _defaultPlatform() => defaultTargetPlatform.name;

  /// The view event publisher for Kind 22236 Nostr events.
  ViewEventPublisher? _viewEventPublisher;

  final PendingViewEventsDao? _pendingViewEventsDao;

  /// Drains the durable view-event queue and receives the consent decision.
  ///
  /// Consent is pushed down, as it is for [_productEventQueue], never read
  /// back by the sweep: that service's provider is a dependency of this one,
  /// so a read in that direction is a Riverpod dependency cycle.
  final ViewEventRetryService? _viewEventRetryService;
  final ProductEventQueue? _productEventQueue;

  /// SDK-level gate for the older Firebase Analytics path.
  ///
  /// The consent switch governs all non-essential usage analytics, not just
  /// the first-party queue, so withdrawal has to reach Firebase too. Gating at
  /// the SDK is what makes that hold: the Firebase trackers hold their own
  /// sinks and know nothing about consent, so switching collection off is the
  /// only place that covers every one of them, including any added later.
  final AnalyticsCollectionControl? _analyticsCollectionControl;

  /// Firebase Performance, which the same switch governs (#11398).
  ///
  /// Gated separately from [_analyticsCollectionControl]: Performance has its
  /// own SDK flag, and turning Analytics collection off does not touch it.
  final PerformanceConsentControl? _performanceConsentControl;

  final String? Function()? _currentUserPubkey;
  final String Function()? _anonymousIdOverride;
  final String Function()? _sessionIdOverride;
  final String Function() _platform;
  final String Function() _appVersion;
  final DateTime Function() _now;
  final bool _productBuildEnabled;
  final bool _requireProductOptIn;
  bool _explicitOptIn = false;
  bool _productAccountAllowed = false;

  bool get _productAnalyticsEnabled =>
      _productBuildEnabled &&
      (!_requireProductOptIn || (_explicitOptIn && _productAccountAllowed));

  /// Production waits for an affirmative stored decision and a current
  /// account clearance. Silence both recording and queued retries on loss.
  void setProductAccountAllowed({required bool allowed}) {
    if (_isDisposed || !_requireProductOptIn) return;
    _productAccountAllowed = allowed;
    final send = _productAnalyticsEnabled && initializedAnalyticsConsent;
    _productEventQueue?.setSendingEnabled(send);
    if (send) _recoverQueuedProductEvents();
  }

  /// Separate release gate for engagement, depth and suggestion follows, off in every
  /// environment. Enable only after contract/server acceptance and the recorded
  /// consent and identity decisions. Existing playback uses its own release gate.
  final bool _consumptionAnalyticsEnabled;

  /// Testing flag to disable Nostr publishing in unit tests.
  final bool _disableNostrPublishing;

  static const String _analyticsEnabledKey = 'analytics_enabled';

  // SharedPreferences is shared across provider rebuilds. The cached value
  // becomes visible before the platform accepts or rejects a write.
  static Future<bool>? _pendingPreferenceWrite;

  /// The consent decision stored on this device.
  ///
  /// For collectors that start before this service has initialized. An absent
  /// value counts as consent, as it does in [initialize]; a value that is not
  /// a bool fails closed, as a failed read does there.
  static bool storedAnalyticsConsent(SharedPreferences preferences) {
    if (_pendingPreferenceWrite != null) return false;
    final stored = preferences.get(_analyticsEnabledKey);
    return stored == null || stored == true;
  }

  bool _analyticsEnabled = true; // Default to enabled
  bool _isInitialized = false;
  final _privacyChanges = StreamController<void>.broadcast(sync: true);
  int _privacyGeneration = 0;

  /// Loops watched below which a view reads as a [ClassicFeedSignal.skip].
  static const _classicSkipBelowLoops = 0.75;

  /// Loops watched above which a view reads as a [ClassicFeedSignal.replay].
  static const _classicReplayAboveLoops = 1.25;

  final _recommendationFeedback =
      StreamController<ClassicFeedFeedback>.broadcast(sync: true);

  /// Request-only recommendation feedback, governed by the same consent gate
  /// as playback. This stream never publishes or persists another event.
  Stream<ClassicFeedFeedback> get recommendationFeedback =>
      _recommendationFeedback.stream;

  /// Records a confirmed action for an active local recommendation session.
  void recordRecommendationInteraction(ClassicFeedFeedback feedback) {
    if (!initializedAnalyticsConsent) return;
    _recommendationFeedback.add(feedback);
  }

  /// Signals initialized consent and account/privacy boundaries without identity.
  Stream<void> get privacyChanges => _privacyChanges.stream;

  /// Changes synchronously at every consent, identity, or disposal boundary.
  /// Unlike a session ID, this cannot return to an earlier value after a toggle.
  int get privacyGeneration => _privacyGeneration;

  void _notifyPrivacyChange() {
    _privacyGeneration++;
    if (!_privacyChanges.isClosed) _privacyChanges.add(null);
  }

  /// Fails closed until the stored analytics preference has been loaded.
  bool get initializedAnalyticsConsent =>
      _isInitialized && _analyticsEnabled && !_isDisposed;
  Future<void>? _initialization;
  // Not final: rotated at every identity or consent boundary so activity from
  // separate privacy contexts cannot be joined.
  late String _anonymousId = _uuid.v4();
  late String _sessionId = _uuid.v4();
  final Map<String, String> _productAnalyticsUtm = {};

  // Track recent views to prevent duplicate tracking
  final Set<String> _recentlyTrackedViews = {};
  Timer? _cleanupTimer;

  // Background activity management
  bool _isInBackground = false;

  // Track disposal state
  bool _isDisposed = false;

  /// Whether this instance is in [BackgroundActivityManager]'s registry.
  /// Registration is best-effort (see [initialize]), so the flag records
  /// whether it actually succeeded rather than whether it was attempted.
  final BackgroundActivityManager _backgroundActivityManager;

  bool _isBackgroundRegistered = false;

  /// Update the view event publisher (e.g. when Nostr client reconnects).
  void updateViewEventPublisher(ViewEventPublisher? publisher) {
    _viewEventPublisher = publisher;
  }

  /// Initialize the analytics service.
  ///
  /// Idempotent under concurrency, not only after completion. The
  /// `_isInitialized` flag is only set past the first `await`, so two callers
  /// that start in the same turn both run the body — a second cleanup timer,
  /// a second registration, a second queue recovery. `analyticsServiceProvider`
  /// kicks this off on a microtask, so anything that needs the stored consent
  /// preference before reading it (the Settings privacy toggle) is exactly
  /// that second caller. Everyone awaits the same run instead.
  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    // A disposed instance must not come back. `analyticsServiceProvider`
    // defers this call onto a microtask, so a container torn down before that
    // microtask lands calls dispose() first (#8398).
    if (_isDisposed) return;

    try {
      // Load analytics preference from storage
      final prefs = await SharedPreferences.getInstance();
      while (_pendingPreferenceWrite != null) {
        await _pendingPreferenceWrite;
      }
      if (_isDisposed) return;
      final storedConsent = storedAnalyticsConsent(prefs);
      _explicitOptIn = prefs.get(_analyticsEnabledKey) == true;
      _isInitialized = true;
      // Stored opt-out takes the same withdrawal path a live toggle does, so
      // rows persisted before the preference loaded (or by a build that
      // predates the switch) are cleared rather than left to be swept later.
      await _applyAnalyticsConsent(storedConsent);

      // The guard above is not enough on its own: dispose() may have run while
      // the awaits above were in flight. Re-check before the two side effects
      // it can no longer undo — the periodic timer, and joining the manager's
      // registry with no owner left to leave it (#8398).
      if (_isDisposed) return;

      // Set up periodic cleanup of tracked views
      _cleanupTimer = Timer.periodic(const Duration(minutes: 5), (_) {
        _recentlyTrackedViews.clear();
      });

      // Register with background activity manager
      try {
        _backgroundActivityManager.registerService(this);
        _isBackgroundRegistered = true;
      } catch (e) {
        Log.warning(
          'Could not register with background activity manager: $e',
          name: 'AnalyticsService',
          category: LogCategory.system,
        );
      }

      Log.info(
        'Analytics service initialized (enabled: $_analyticsEnabled)',
        name: 'AnalyticsService',
        category: LogCategory.system,
      );
    } catch (e) {
      Log.error(
        'Failed to initialize analytics service: $e',
        name: 'AnalyticsService',
        category: LogCategory.system,
      );
      // Initialization is over either way — leaving `_isInitialized` false
      // would make every tracking call a permanent no-op with no way back.
      // But the stored answer never arrived, so treat "unknown" as withdrawn
      // rather than letting the pre-load default of `true` stand in for
      // consent nobody gave. The switch then reads off, and turning it on
      // writes and applies a real decision.
      _isInitialized = true;
      await _applyAnalyticsConsent(false);
    }
  }

  /// Get current analytics enabled state (user preference).
  bool get analyticsEnabled => _analyticsEnabled;

  /// Whether analytics tracking is currently operational.
  bool get isOperational => _analyticsEnabled;

  /// Release label written into first-party product analytics events.
  String get productAnalyticsRelease {
    final release = _appVersion();
    return release.isEmpty ? '0.0.0' : release;
  }

  /// Records the user's consent decision.
  ///
  /// Returns whether the decision reached storage, so the UI can tell the
  /// difference between a saved answer and one that was lost. It is not a
  /// detail the caller may ignore: the switch is a promise about what happens
  /// on the next launch, and a write that silently failed breaks that promise
  /// while still rendering as success.
  ///
  /// Consent is only in force once it is stored. Persistence therefore runs
  /// first and a failed write settles as **disabled**, whichever way the
  /// switch was moved: a failed opt-in must not start collecting under consent
  /// that will be gone at the next launch, and a failed opt-out must not
  /// resume collecting either. Both directions fail closed.
  ///
  /// There is deliberately no "already in that state" early return. The stored
  /// value and the in-memory one diverge exactly when a previous write failed,
  /// which is the case a retry has to be able to fix.
  Future<bool> setAnalyticsEnabled(bool enabled) async {
    if (!enabled && !_isDisposed) {
      _explicitOptIn = false;
      _productEventQueue?.setSendingEnabled(false);
    }
    final previous = _pendingPreferenceWrite;
    final write = previous == null
        ? _persistAnalyticsPreference(enabled)
        : previous.then((_) => _persistAnalyticsPreference(enabled));
    _pendingPreferenceWrite = write;
    final persisted = await write;
    // A newer choice owns both the cached answer and the queue.
    if (_pendingPreferenceWrite != write) return persisted;
    _pendingPreferenceWrite = null;
    if (_isDisposed) return persisted;
    _explicitOptIn = persisted && enabled;
    await _applyAnalyticsConsent(persisted && enabled);
    return persisted;
  }

  /// Writes the preference, reporting whether it actually landed.
  Future<bool> _persistAnalyticsPreference(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // `setBool` returns false when the platform rejected the write; that is
      // a failure the caller has to see, not a value to discard.
      var written = false;
      try {
        written = await prefs.setBool(_analyticsEnabledKey, enabled);
      } finally {
        // SharedPreferences caches before writing. A rejected opt-in must
        // not appear as consent to the next service in this process.
        if (enabled && !written) {
          await prefs.setBool(_analyticsEnabledKey, false);
        }
      }
      if (!written) {
        Log.error(
          'Storage rejected the analytics preference write',
          name: 'AnalyticsService',
          category: LogCategory.system,
        );
        return false;
      }
      Log.info(
        'Analytics ${enabled ? 'enabled' : 'disabled'} by user',
        name: 'AnalyticsService',
        category: LogCategory.system,
      );
      return true;
    } catch (e) {
      Log.error(
        'Failed to save analytics preference: $e',
        name: 'AnalyticsService',
        category: LogCategory.system,
      );
      return false;
    }
  }

  /// Brings every collector into line with [enabled].
  ///
  /// One path for a stored decision read at startup and a decision made at the
  /// switch, so the two cannot drift — the startup path is where an opt-out is
  /// most likely to be quietly incomplete, since nobody is watching it happen.
  Future<void> _applyAnalyticsConsent(bool enabled) async {
    if (_isDisposed) return;
    _analyticsEnabled = enabled;
    _notifyPrivacyChange();
    _productEventQueue?.setSendingEnabled(_productAnalyticsEnabled && enabled);
    _viewEventRetryService?.setPublishingEnabled(enabled);
    await _applyFirebaseAnalyticsConsent(enabled: enabled);
    await _applyPerformanceConsent(enabled: enabled);

    if (!enabled) {
      _productAnalyticsUtm.clear();
      _rotateProductAnalyticsIdentity();
      await _clearQueuedAnalytics();
      return;
    }

    if (_productAnalyticsEnabled) {
      _recoverQueuedProductEvents();
    }
    _recoverQueuedViewEvents();
  }

  Future<void> _applyFirebaseAnalyticsConsent({required bool enabled}) async {
    final control = _analyticsCollectionControl;
    if (control == null) return;
    try {
      await control.setCollectionEnabled(enabled: enabled);
      if (!enabled) {
        // Order matters: collection is off before the reset, so nothing is
        // recorded against the old identity between the two calls.
        await control.resetAnalyticsData();
      }
    } catch (error) {
      Log.warning(
        'Failed to apply analytics consent to Firebase: $error',
        name: 'AnalyticsService',
        category: LogCategory.system,
      );
    }
  }

  Future<void> _applyPerformanceConsent({required bool enabled}) async {
    final control = _performanceConsentControl;
    if (control == null) return;
    try {
      await control.setAnalyticsConsent(enabled: enabled);
    } catch (error) {
      Log.warning(
        'Failed to apply analytics consent to Firebase Performance: $error',
        name: 'AnalyticsService',
        category: LogCategory.system,
      );
    }
  }

  /// Deletes everything this switch has promised to delete on withdrawal.
  ///
  /// Both queues, not just the first-party one: `pending_view_events` is a
  /// durable outbox of identity-bearing Kind 22236 events that would otherwise
  /// outlive the opt-out and publish on the next foreground sweep.
  Future<void> _clearQueuedAnalytics() async {
    try {
      await _productEventQueue?.clear();
    } catch (error) {
      Log.warning(
        'Failed to clear queued product analytics after opt-out: $error',
        name: 'AnalyticsService',
        category: LogCategory.system,
      );
    }

    final dao = _pendingViewEventsDao;
    final pubkey = _currentUserPubkey?.call();
    // Rows are scoped per account, so a signed-out opt-out cannot name any to
    // delete. Nothing escapes: the sweep that would publish them is gated on
    // the same preference, and signing back in re-runs this on the next
    // identity boundary.
    if (dao == null || pubkey == null || pubkey.isEmpty) return;
    try {
      await dao.deleteAllForUser(pubkey);
    } catch (error) {
      Log.warning(
        'Failed to delete queued view events after opt-out: $error',
        name: 'AnalyticsService',
        category: LogCategory.system,
      );
    }
  }

  Map<String, String> get productAnalyticsUtm =>
      Map.unmodifiable(_productAnalyticsUtm);

  void _recoverQueuedProductEvents() {
    try {
      final recovery = _productEventQueue?.recoverPublishingAndFlush();
      if (recovery != null) {
        unawaited(recovery.catchError((Object _) {}));
      }
    } catch (_) {
      // Queue recovery is best-effort and must not prevent app startup.
    }
  }

  void _recoverQueuedViewEvents() {
    try {
      final recovery = _viewEventRetryService?.sweep();
      if (recovery != null) {
        unawaited(recovery.catchError((Object _) {}));
      }
    } catch (_) {
      // Queue recovery is best-effort and must not prevent app startup.
    }
  }

  /// Retains only the four short campaign values allowed by the contract.
  void captureProductAnalyticsUtm(Map<String, String> queryParameters) {
    const keys = {'utm_source', 'utm_medium', 'utm_campaign', 'utm_content'};
    final boundedValue = RegExp(r'^[a-z0-9][a-z0-9._-]{0,63}$');
    final captured = <String, String>{};
    for (final key in keys) {
      final value = queryParameters[key]?.toLowerCase();
      if (value != null && boundedValue.hasMatch(value)) {
        captured[key] = value;
      }
    }
    if (captured.isNotEmpty) {
      _productAnalyticsUtm
        ..clear()
        ..addAll(captured);
    }
  }

  /// Clears queued events before any login, logout, or account switch.
  ///
  /// The first login is an identity boundary too. Rotating both identifiers
  /// prevents pre-login activity from being joined to the authenticated
  /// account, while clearing the whole queue prevents older anonymous or
  /// account-owned rows from crossing the boundary later.
  Future<void> handleIdentityChange() async {
    _notifyPrivacyChange();
    _productAnalyticsUtm.clear();
    _rotateProductAnalyticsIdentity();
    await _productEventQueue?.clear();
  }

  /// Identifies the current governed session without exposing account identity.
  ///
  /// Consumers reset their measurement state when this changes so navigation
  /// depth cannot bridge login, account switches, or consent withdrawal.
  String get productAnalyticsSessionId =>
      _sessionIdOverride?.call() ?? _sessionId;

  void _rotateProductAnalyticsIdentity() {
    if (_anonymousIdOverride == null) _anonymousId = _uuid.v4();
    if (_sessionIdOverride == null) _sessionId = _uuid.v4();
  }

  Future<String?> recordContentImpression({
    required String contentId,
    required ProductAnalyticsV2Surface surface,
    required int position,
    required int visibleMs,
    String? recommendationId,
  }) => _trackProductEvent(
    (envelope) => ProductAnalyticsV2ContentImpressionRecordedEvent(
      envelope: envelope,
      properties: ProductAnalyticsV2ContentImpressionRecordedProperties(
        contentId: contentId,
        surface: surface,
        position: position,
        visibleMs: visibleMs,
        recommendationId: recommendationId,
      ),
    ),
  );

  /// Records recommendation outcomes without a suggested account identifier.
  Future<String?> peopleSuggestionRecorded({
    required ProductAnalyticsV2PeopleDiscoverySource discoverySource,
    required ProductAnalyticsV2PeopleSuggestionAction action,
    required int position,
  }) {
    if (action == ProductAnalyticsV2PeopleSuggestionAction.followed &&
        !_consumptionAnalyticsEnabled) {
      return Future.value();
    }
    if (position < productAnalyticsV2PeopleSuggestionRecordedPositionMinimum ||
        position > productAnalyticsV2PeopleSuggestionRecordedPositionMaximum) {
      return Future.value();
    }
    return _trackProductEvent(
      (envelope) => ProductAnalyticsV2PeopleSuggestionRecordedEvent(
        envelope: envelope,
        properties: ProductAnalyticsV2PeopleSuggestionRecordedProperties(
          discoverySource: discoverySource,
          action: action,
          position: position,
        ),
      ),
    );
  }

  Future<String?> recordPlaybackSession({
    required String playbackSessionId,
    required String contentId,
    required ProductAnalyticsV2Surface surface,
    required int durationMs,
    required int watchedMs,
    required int loopCount,
    required bool completed,
    required ProductAnalyticsV2PlaybackEndReason endReason,
  }) => _trackProductEvent(
    (envelope) => ProductAnalyticsV2PlaybackSessionRecordedEvent(
      envelope: envelope,
      properties: ProductAnalyticsV2PlaybackSessionRecordedProperties(
        playbackSessionId: playbackSessionId,
        contentId: contentId,
        surface: surface,
        durationMs: durationMs,
        watchedMs: watchedMs,
        loopCount: loopCount,
        completed: completed,
        endReason: endReason,
      ),
    ),
  );

  /// Records confirmed engagements without raw target pubkeys.
  Future<String?> recordEngagement({
    required ProductAnalyticsV2EngagementAction action,
    String? contentId,
  }) async {
    // This queue signs engagement events as the current account. A share
    // intent cannot travel in that envelope, even with its clip ID omitted.
    if (action == ProductAnalyticsV2EngagementAction.shareTapped) return null;
    if (!_consumptionAnalyticsEnabled) return null;
    if (contentId != null &&
        (contentId.length != 64 ||
            !RegExp(r'^[0-9a-f]{64}$').hasMatch(contentId))) {
      return null;
    }
    return _trackProductEvent(
      (envelope) => ProductAnalyticsV2EngagementRecordedEvent(
        envelope: envelope,
        properties: ProductAnalyticsV2EngagementRecordedProperties(
          action: action,
          contentId: contentId,
        ),
      ),
    );
  }

  /// Records deliberate navigation depth within one visible feed session.
  Future<String?> recordFeedDepth({
    required String feedSessionId,
    required ProductAnalyticsV2FeedType feedType,
    required ProductAnalyticsV2Surface surface,
    required int depth,
  }) async {
    if (!_consumptionAnalyticsEnabled) return null;
    if (depth < productAnalyticsV2FeedDepthRecordedDepthMinimum ||
        depth > productAnalyticsV2FeedDepthRecordedDepthMaximum) {
      return null;
    }
    return _trackProductEvent(
      (envelope) => ProductAnalyticsV2FeedDepthRecordedEvent(
        envelope: envelope,
        properties: ProductAnalyticsV2FeedDepthRecordedProperties(
          feedSessionId: feedSessionId,
          feedType: feedType,
          surface: surface,
          depth: depth,
        ),
      ),
    );
  }

  /// Records a move between two surfaces.
  ///
  /// Pass [occurredAt] when the navigation happened before this call, so the
  /// event keeps its place among events the destination records meanwhile.
  Future<String?> recordNavigationContext({
    required ProductAnalyticsV2Surface fromSurface,
    required ProductAnalyticsV2Surface toSurface,
    required ProductAnalyticsV2NavigationAction action,
    String? contentId,
    String? recommendationId,
    DateTime? occurredAt,
  }) => _trackProductEvent(
    (envelope) => ProductAnalyticsV2NavigationContextRecordedEvent(
      envelope: envelope,
      properties: ProductAnalyticsV2NavigationContextRecordedProperties(
        fromSurface: fromSurface,
        toSurface: toSurface,
        action: action,
        contentId: contentId,
        recommendationId: recommendationId,
      ),
    ),
    occurredAt: occurredAt,
  );

  Future<String?> recordOnboardingStep({
    required ProductAnalyticsV2OnboardingFlow flow,
    required ProductAnalyticsV2OnboardingStep step,
    required ProductAnalyticsV2OnboardingResult result,
    ProductAnalyticsV2OnboardingReason? reason,
  }) => _trackProductEvent(
    (envelope) => ProductAnalyticsV2OnboardingStepRecordedEvent(
      envelope: envelope,
      properties: ProductAnalyticsV2OnboardingStepRecordedProperties(
        flow: flow,
        step: step,
        result: result,
        reason: reason,
      ),
    ),
  );

  Future<String?> recordExperimentExposure({
    required String experimentKey,
    required String variantKey,
    required ProductAnalyticsV2AssignmentSource assignmentSource,
  }) => _trackProductEvent(
    (envelope) => ProductAnalyticsV2ExperimentExposureEvent(
      envelope: envelope,
      properties: ProductAnalyticsV2ExperimentExposureProperties(
        experimentKey: experimentKey,
        variantKey: variantKey,
        assignmentSource: assignmentSource,
      ),
    ),
  );

  Future<String?> recordLandingViewed({
    required ProductAnalyticsV2LandingPage landingPage,
    required ProductAnalyticsV2ReferrerClass referrerClass,
  }) => _trackProductEvent(
    (envelope) => ProductAnalyticsV2LandingViewedEvent(
      envelope: envelope,
      properties: ProductAnalyticsV2LandingViewedProperties(
        landingPage: landingPage,
        referrerClass: referrerClass,
        utmSource: _productAnalyticsUtm['utm_source'],
        utmMedium: _productAnalyticsUtm['utm_medium'],
        utmCampaign: _productAnalyticsUtm['utm_campaign'],
        utmContent: _productAnalyticsUtm['utm_content'],
      ),
    ),
    anonymous: true,
  );

  Future<String?> recordRegistrationStarted({
    required ProductAnalyticsV2RegistrationEntryPoint entryPoint,
  }) => _trackProductEvent(
    (envelope) => ProductAnalyticsV2RegistrationStartedEvent(
      envelope: envelope,
      properties: ProductAnalyticsV2RegistrationStartedProperties(
        entryPoint: entryPoint,
        utmSource: _productAnalyticsUtm['utm_source'],
        utmMedium: _productAnalyticsUtm['utm_medium'],
        utmCampaign: _productAnalyticsUtm['utm_campaign'],
        utmContent: _productAnalyticsUtm['utm_content'],
      ),
    ),
    anonymous: true,
  );

  Future<String?> _trackProductEvent(
    ProductAnalyticsV2Event Function(ProductAnalyticsV2Envelope) build, {
    bool anonymous = false,
    DateTime? occurredAt,
  }) async {
    // Fail closed until the stored consent preference has been loaded:
    // `_analyticsEnabled` defaults to true, so without the `_isInitialized`
    // gate an opted-out user's events could be persisted in the startup
    // window before `initialize()` resolves.
    if (_isDisposed ||
        !_isInitialized ||
        !_analyticsEnabled ||
        !_productAnalyticsEnabled) {
      return null;
    }
    final queue = _productEventQueue;
    if (queue == null) return null;

    final ownerPubkey = anonymous ? null : _currentUserPubkey?.call();
    if (!anonymous && (ownerPubkey == null || ownerPubkey.isEmpty)) return null;

    final emptyEnvelope = _productAnalyticsEnvelope(
      '',
      occurredAt: occurredAt,
    );
    final eventId = computeProductAnalyticsEventId(
      build(emptyEnvelope).toJson(),
    );
    final event = build(
      ProductAnalyticsV2Envelope(
        eventId: eventId,
        schemaVersion: emptyEnvelope.schemaVersion,
        occurredAt: emptyEnvelope.occurredAt,
        anonymousId: emptyEnvelope.anonymousId,
        sessionId: emptyEnvelope.sessionId,
        source: emptyEnvelope.source,
        platform: emptyEnvelope.platform,
        release: emptyEnvelope.release,
        consentCategory: emptyEnvelope.consentCategory,
      ),
    );
    try {
      await queue.enqueue(event, ownerPubkey: ownerPubkey);
    } catch (error) {
      Log.warning(
        'Failed to enqueue product analytics event ${event.eventName}: $error',
        name: 'AnalyticsService',
        category: LogCategory.system,
      );
      return null;
    }
    try {
      unawaited(queue.flush().catchError((Object _) {}));
    } catch (_) {
      // The durable row remains available for the next foreground flush.
    }
    return eventId;
  }

  ProductAnalyticsV2Envelope _productAnalyticsEnvelope(
    String eventId, {
    DateTime? occurredAt,
  }) {
    final platform = switch (_platform().toLowerCase()) {
      'ios' => ProductAnalyticsV2Platform.ios,
      'android' => ProductAnalyticsV2Platform.android,
      _ =>
        defaultTargetPlatform == TargetPlatform.iOS
            ? ProductAnalyticsV2Platform.ios
            : ProductAnalyticsV2Platform.android,
    };
    return ProductAnalyticsV2Envelope(
      eventId: eventId,
      schemaVersion: productAnalyticsV2SchemaVersion,
      occurredAt: (occurredAt ?? _now()).toUtc(),
      anonymousId: _anonymousIdOverride?.call() ?? _anonymousId,
      sessionId: _sessionIdOverride?.call() ?? _sessionId,
      source: ProductAnalyticsV2Source.mobile,
      platform: platform,
      release: productAnalyticsRelease,
      consentCategory: ProductAnalyticsV2ConsentCategory.productAnalytics,
    );
  }

  @visibleForTesting
  static String computeProductAnalyticsEventId(Map<String, Object?> event) {
    final unsigned = Map<String, Object?>.from(event)..remove('event_id');
    return sha256.convert(utf8.encode(_canonicalJson(unsigned))).toString();
  }

  static String _canonicalJson(Object? value) {
    if (value == null || value is bool || value is String) {
      return jsonEncode(value);
    }
    if (value is int) return value.toString();
    if (value is double) {
      if (!value.isFinite) {
        throw ArgumentError.value(value, 'value', 'must be finite');
      }
      if (value == 0) return '0';
      if (value == value.truncateToDouble()) return value.toInt().toString();
      return value.toString();
    }
    if (value is List) {
      return '[${value.map(_canonicalJson).join(',')}]';
    }
    if (value is Map) {
      final entries =
          value.entries
              .map((entry) => MapEntry(entry.key.toString(), entry.value))
              .toList()
            ..sort((a, b) => a.key.compareTo(b.key));
      return '{${entries.map((entry) => '${jsonEncode(entry.key)}:${_canonicalJson(entry.value)}').join(',')}}';
    }
    throw ArgumentError.value(value, 'value', 'unsupported JSON value');
  }

  /// Track a basic video view (when video starts playing).
  Future<void> trackVideoView(
    VideoEvent video, {
    String source = 'mobile',
  }) async {
    await trackDetailedVideoView(
      video,
      source: source,
      eventType: 'view_start',
    );
  }

  /// Track a video view with user identification for proper analytics.
  Future<void> trackVideoViewWithUser(
    VideoEvent video, {
    required String? userId,
    String source = 'mobile',
  }) async {
    await trackDetailedVideoViewWithUser(
      video,
      userId: userId,
      source: source,
      eventType: 'view_start',
    );
  }

  /// Track detailed video interaction events.
  Future<void> trackDetailedVideoView(
    VideoEvent video, {
    required String source,
    required String eventType,
    Duration? watchDuration,
    Duration? totalDuration,
    double? loopCount,
    bool? completedVideo,
    ViewTrafficSource trafficSource = ViewTrafficSource.unknown,
    String? sourceDetail,
  }) async {
    await trackDetailedVideoViewWithUser(
      video,
      userId: null,
      source: source,
      eventType: eventType,
      watchDuration: watchDuration,
      totalDuration: totalDuration,
      loopCount: loopCount,
      completedVideo: completedVideo,
      trafficSource: trafficSource,
      sourceDetail: sourceDetail,
    );
  }

  /// Track detailed video interaction events with user identification.
  ///
  /// For both phases of a viewing session, publishes a Kind 22236 ephemeral
  /// Nostr event via [ViewEventPublisher]: a `view_start` (phase `start`,
  /// what counts the view) and each `view_end` segment (phase `end`, what
  /// carries watch time and fractional loops).
  ///
  /// [sessionToken] scopes the view_start dedupe to one tracker mount, so a
  /// remount re-watch reports its own start instead of being suppressed.
  ///
  /// This guard is **process-local and in-memory only**. The token is never
  /// queued, published, or sent to the relay, and `view_handler.rs` does no
  /// per-video dedup — `ViewPhase::Start` returns `view_count: 1`
  /// unconditionally. So it collapses rapid-fire duplicates within one mount
  /// and nothing more. A start row that publishes successfully but then fails
  /// its `deleteById` is re-swept and counted a second time; closing that
  /// window needs an idempotency key the relay can actually see, which no
  /// merged relay work provides.
  Future<void> trackDetailedVideoViewWithUser(
    VideoEvent video, {
    required String? userId,
    required String source,
    required String eventType,
    String? sessionToken,
    Duration? watchDuration,
    Duration? totalDuration,
    double? loopCount,
    bool? completedVideo,
    ViewTrafficSource trafficSource = ViewTrafficSource.unknown,
    String? sourceDetail,
  }) async {
    if (_isDisposed) return;

    // Fail closed until the stored preference has been read. `_analyticsEnabled`
    // holds its pre-load default of `true`, so without the `_isInitialized`
    // gate an opted-out person's views are queued and published during the
    // startup window — the durable rows survive, so this is not a race that
    // resolves itself once `initialize()` lands. Same gate as
    // `_trackProductEvent`; this is the path that carries the Kind 22236
    // events.
    if (!_isInitialized || !_analyticsEnabled) return;

    if (eventType == 'view_end' && watchDuration != null) {
      // Public loop credit can be capped below actual watch time (including
      // zero after the session budget is spent), so classify local watch
      // intent from the larger of uncapped watch ratio and credited loops.
      final watchRatio = totalDuration != null && totalDuration > Duration.zero
          ? loopsInPlayback(
              watched: watchDuration,
              clipLength: totalDuration,
            )
          : null;
      final creditedRatio = loopCount != null && loopCount.isFinite
          ? loopCount
          : null;
      final ratio = switch ((watchRatio, creditedRatio)) {
        (final w?, final c?) => w > c ? w : c,
        (final w?, null) => w,
        (null, final c?) => c,
        (null, null) => null,
      };
      if (ratio != null && ratio.isFinite && ratio > 0) {
        recordRecommendationInteraction(
          ClassicFeedInteraction(
            videoId: video.id,
            signal: ratio < _classicSkipBelowLoops
                ? ClassicFeedSignal.skip
                : ratio <= _classicReplayAboveLoops
                ? ClassicFeedSignal.completed
                : ClassicFeedSignal.replay,
          ),
        );
      }
    }

    // Deduplicate rapid-fire tracking of the same video
    final dedupeKey = '${video.id}_${eventType}_${sessionToken ?? ''}';
    if (eventType == 'view_start' &&
        _recentlyTrackedViews.contains(dedupeKey)) {
      return;
    }
    if (eventType == 'view_start') {
      _recentlyTrackedViews.add(dedupeKey);
    }

    Log.debug(
      'Tracking $eventType for video ${video.id}',
      name: 'AnalyticsService',
      category: LogCategory.video,
    );

    if (eventType == 'view_start' && !_disableNostrPublishing) {
      // The view is counted at playback start, so an app kill mid-session
      // cannot erase it. A start event carries no watch time or loops.
      final enqueued = await _enqueuePendingViewEvent(
        video: video,
        userPubkey: userId,
        watchDuration: Duration.zero,
        totalDuration: null,
        trafficSource: trafficSource,
        sourceDetail: sourceDetail,
        phase: ViewEventPhase.start,
      );
      if (!enqueued) {
        _publishNostrViewEvent(
          video: video,
          watchDuration: Duration.zero,
          trafficSource: trafficSource,
          sourceDetail: sourceDetail,
          phase: ViewEventPhase.start,
        );
      }
      return;
    }

    if (eventType == 'view_end' &&
        watchDuration != null &&
        !_disableNostrPublishing) {
      final enqueued = await _enqueuePendingViewEvent(
        video: video,
        userPubkey: userId,
        watchDuration: watchDuration,
        totalDuration: totalDuration,
        trafficSource: trafficSource,
        sourceDetail: sourceDetail,
        loopCount: loopCount,
        phase: ViewEventPhase.end,
      );
      if (!enqueued) {
        _publishNostrViewEvent(
          video: video,
          watchDuration: watchDuration,
          trafficSource: trafficSource,
          sourceDetail: sourceDetail,
          loopCount: loopCount,
          phase: ViewEventPhase.end,
        );
      }
    }
  }

  Future<bool> _enqueuePendingViewEvent({
    required VideoEvent video,
    required String? userPubkey,
    required Duration watchDuration,
    required Duration? totalDuration,
    required ViewTrafficSource trafficSource,
    required ViewEventPhase phase,
    String? sourceDetail,
    double? loopCount,
  }) async {
    // A view event names its video by `a` coordinate, so a video whose kind
    // has no address cannot be counted. The kind is the model's best guess: a
    // plain video comment opened from the comments sheet has no kind at all.
    if (video.addressableId == null && !video.isAddressableShareKind) {
      Log.debug(
        'Skipping pending view event for non-addressable video kind '
        '${video.eventKind ?? 'unknown'} (read as ${video.shareKind})',
        name: 'AnalyticsService',
        category: LogCategory.video,
      );
      return true;
    }

    final dao = _pendingViewEventsDao;
    if (dao == null || userPubkey == null) return false;

    final createdAt = DateTime.now();
    try {
      await dao.enqueue(
        PendingViewEvent(
          id: '${video.id}_${userPubkey}_${createdAt.microsecondsSinceEpoch}',
          videoId: video.id,
          videoPubkey: video.pubkey,
          videoVineId: video.vineId,
          videoAddressableDTag: video.addressableDTag,
          videoEventKind: video.eventKind,
          userPubkey: userPubkey,
          watchDurationMs: watchDuration.inMilliseconds,
          totalDurationMs: totalDuration?.inMilliseconds,
          loopCount: loopCount?.round(),
          creditedLoops: loopCount,
          trafficSource: trafficSource.tagValue,
          sourceDetail: sourceDetail,
          status: PendingViewEventStatus.pending,
          createdAt: createdAt,
          phase: phase.name,
          appVersion: _recordingAppVersion,
        ),
      );
    } catch (e) {
      Log.warning(
        'Failed to enqueue pending view event: $e',
        name: 'AnalyticsService',
        category: LogCategory.video,
      );
      return false;
    }

    try {
      await _viewEventRetryService?.sweep();
    } catch (e) {
      Log.debug(
        'Failed to flush pending view events immediately: $e',
        name: 'AnalyticsService',
        category: LogCategory.video,
      );
    }
    return true;
  }

  /// The version a queued view row records as the build that captured it.
  ///
  /// Read from the publisher, not from `_appVersion`: that is the
  /// product-analytics release, which a staging smoke build replaces with its
  /// `staging-smoke-<hex>` marker, whereas view events carry the shipped
  /// runtime version (#9068). Taking the publisher's value means the row says
  /// exactly what a live publish would have said. A blank version collapses
  /// to null so an unknown build has one representation in the table.
  String? get _recordingAppVersion {
    final version = _viewEventPublisher?.appVersion;
    return version == null || version.isEmpty ? null : version;
  }

  /// Publish Kind 22236 ephemeral view event to Nostr relays.
  void _publishNostrViewEvent({
    required VideoEvent video,
    required Duration watchDuration,
    required ViewTrafficSource trafficSource,
    required ViewEventPhase phase,
    String? sourceDetail,
    double? loopCount,
  }) {
    final publisher = _viewEventPublisher;
    if (publisher == null) {
      Log.debug(
        'ViewEventPublisher not available, skipping Nostr view event',
        name: 'AnalyticsService',
        category: LogCategory.video,
      );
      return;
    }

    // Fire-and-forget: don't await, don't block
    unawaited(
      publisher
          .publishViewEvent(
            video: video,
            startSeconds: 0,
            endSeconds: watchDuration.inSeconds,
            source: trafficSource,
            sourceDetail: sourceDetail,
            loopCount: loopCount,
            phase: phase,
          )
          .then<void>(
            (success) {
              if (success) {
                Log.debug(
                  'Published Nostr view event for ${video.id}',
                  name: 'AnalyticsService',
                  category: LogCategory.video,
                );
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              // View events are best-effort, but their failures are still observed.
              Log.debug(
                'Failed to publish Nostr view event: $error',
                name: 'AnalyticsService',
                category: LogCategory.video,
              );
            },
          ),
    );
  }

  /// Track multiple video views in batch (for feed loading).
  Future<void> trackVideoViews(
    List<VideoEvent> videos, {
    String source = 'mobile',
  }) async {
    if (!_isInitialized || !_analyticsEnabled || videos.isEmpty) return;

    for (final video in videos) {
      await trackVideoView(video, source: source);
    }
  }

  /// Clear tracked views cache.
  void clearTrackedViews() {
    _recentlyTrackedViews.clear();
  }

  // BackgroundAwareService implementation
  @override
  String get serviceName => 'AnalyticsService';

  @override
  void onAppBackgrounded() {
    _isInBackground = true;
  }

  @override
  void onExtendedBackground() {
    // No-op: Nostr events are fire-and-forget
  }

  @override
  void onAppResumed() {
    if (_isInBackground && _sessionIdOverride == null) {
      _sessionId = _uuid.v4();
    }
    _isInBackground = false;
  }

  void dispose() {
    if (_isDisposed) return;
    // Unregister before tearing down. The manager outlives this service, so
    // an instance left in its registry keeps receiving lifecycle callbacks —
    // across provider rebuilds in the app, and across every later suite in
    // the merged test isolate (#6880).
    if (_isBackgroundRegistered) {
      _backgroundActivityManager.unregisterService(this);
      _isBackgroundRegistered = false;
    }
    _isDisposed = true;
    if (_requireProductOptIn) _productEventQueue?.setSendingEnabled(false);
    _notifyPrivacyChange();
    unawaited(_privacyChanges.close());
    unawaited(_recommendationFeedback.close());
    _cleanupTimer?.cancel();
  }
}
