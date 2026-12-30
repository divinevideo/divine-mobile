// ABOUTME: Riverpod providers for the analytics package's tracker services,
// ABOUTME: migrated off the factory-singleton pattern to constructor injection (#4743).

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/features/consumption_analytics/consumption_analytics_tracker.dart';
import 'package:openvine/features/creation_analytics/creation_analytics_tracker.dart';
import 'package:openvine/generated/product_analytics.dart';
import 'package:openvine/observability/auth_analytics_tracker.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/crash_reporting_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/analytics_service.dart';
import 'package:unified_logger/unified_logger.dart';

typedef CrashUserIdSetter = Future<void> Function(String? userId);

/// Keeps Firebase Analytics and Crashlytics on the same authenticated identity.
class AnalyticsIdentityCoordinator {
  AnalyticsIdentityCoordinator({
    required AnalyticsEventSink analytics,
    required CrashUserIdSetter setCrashUserId,
  }) : _analytics = analytics,
       _setCrashUserId = setCrashUserId;

  static final _hexPubkey = RegExp(r'^[0-9a-fA-F]{64}$');

  final AnalyticsEventSink _analytics;
  final CrashUserIdSetter _setCrashUserId;

  Future<void> setUserId(String? rawPubkeyHex) async {
    if (rawPubkeyHex != null && !_hexPubkey.hasMatch(rawPubkeyHex)) {
      Log.error(
        'Refusing to set a non-hex analytics user ID',
        name: 'AnalyticsIdentityCoordinator',
        category: LogCategory.auth,
      );
      return;
    }

    // An external signer can hand back uppercase hex. The campaign join is a
    // string compare against the lowercase pubkey stored downstream, so the
    // identity is lowercased rather than passed through as received.
    final pubkeyHex = rawPubkeyHex?.toLowerCase();

    try {
      await _analytics.setUserId(pubkeyHex);
    } catch (error) {
      Log.warning(
        'Failed to update the Firebase Analytics identity: $error',
        name: 'AnalyticsIdentityCoordinator',
        category: LogCategory.auth,
      );
    }

    try {
      await _setCrashUserId(pubkeyHex);
    } catch (error) {
      Log.warning(
        'Failed to update the Crashlytics identity: $error',
        name: 'AnalyticsIdentityCoordinator',
        category: LogCategory.auth,
      );
    }
  }
}

/// Provides the low-level analytics event sink for feature-specific events.
final analyticsEventSinkProvider = Provider<AnalyticsEventSink>(
  (ref) => FirebaseAnalyticsEventSink(),
);

/// Sets an analytics user property, or clears it when [value] is null.
typedef AnalyticsUserPropertySetter = Future<void> Function({
  required String name,
  required String? value,
});

/// Sets analytics user properties on the Firebase backend.
///
/// Derived from [analyticsEventSinkProvider] so properties reach the same
/// backend, behind the same consent gate, as events. Any other sink has no
/// user properties, so setting one does nothing.
final analyticsUserPropertySetterProvider =
    Provider<AnalyticsUserPropertySetter>((ref) {
      final sink = ref.watch(analyticsEventSinkProvider);
      if (sink case final FirebaseAnalyticsEventSink firebase) {
        return firebase.setUserProperty;
      }
      return ({required name, required value}) async {};
    });

/// Provides the SDK-level consent gate for the Firebase analytics backend.
///
/// Derived from [analyticsEventSinkProvider] so both reach the same backend.
/// A sink that cannot be gated (a test double, or a future non-Firebase sink)
/// degrades to a no-op rather than crashing — the first-party queue is gated
/// independently, so consent is still enforced where it is owned.
final analyticsCollectionControlProvider = Provider<AnalyticsCollectionControl>(
  (ref) {
    final sink = ref.watch(analyticsEventSinkProvider);
    if (sink case final AnalyticsCollectionControl control) return control;
    return const NoOpAnalyticsCollectionControl();
  },
);

/// Measures notification taps and campaign consent changes through the
/// existing Firebase collection/consent boundary.
final notificationAnalyticsTrackerProvider =
    Provider<NotificationAnalyticsTracker>(
      (ref) => NotificationAnalyticsTracker(
        sink: ref.watch(analyticsEventSinkProvider),
        collectionAllowed: () async {
          final analytics = ref.read(analyticsServiceProvider);
          await analytics.initialize();
          return analytics.analyticsEnabled;
        },
        privacyBoundary: () =>
            ref.read(analyticsServiceProvider).productAnalyticsSessionId,
      ),
    );

final creationAnalyticsTrackerProvider = Provider<CreationAnalyticsTracker>(
  (ref) => CreationAnalyticsTracker(
    analytics: ref.watch(analyticsEventSinkProvider),
  ),
);

/// Measures auth method starts and outcomes through the existing Firebase
/// analytics sink and consent gate.
///
/// Awaits `AnalyticsIdentityCoordinator.setUserId` before successful
/// `auth_method_completed` events so the event carries the authenticated
/// `user_id` instead of racing the async `authStateStream` listener.
final authAnalyticsTrackerProvider = Provider<AuthAnalyticsTracker>(
  (ref) => AuthAnalyticsTracker(
    analytics: ref.watch(analyticsEventSinkProvider),
    collectionAllowed: () => AnalyticsService.storedAnalyticsConsent(
      ref.read(sharedPreferencesProvider),
    ),
    syncAuthenticatedIdentity: () async {
      final pubkeyHex = ref.read(authServiceProvider).currentPublicKeyHex;
      if (pubkeyHex != null) {
        await ref
            .read(analyticsIdentityCoordinatorProvider)
            .setUserId(pubkeyHex);
      }
    },
  ),
);

/// Provides the shared best-effort consumption and engagement tracker.
final consumptionAnalyticsTrackerProvider =
    Provider<ConsumptionAnalyticsTracker>(
      (ref) => ConsumptionAnalyticsTracker(
        analytics: () => ref.read(analyticsServiceProvider),
      ),
    );

final analyticsIdentityCoordinatorProvider =
    Provider<AnalyticsIdentityCoordinator>(
      (ref) => AnalyticsIdentityCoordinator(
        analytics: ref.watch(analyticsEventSinkProvider),
        setCrashUserId: ref.read(crashReportingServiceProvider).setUserId,
      ),
    );

/// Provides the app's shared [PageLoadHistory] ring buffer.
///
/// Replaces the former `PageLoadHistory()` singleton. Both performance
/// trackers write into it and Developer Options reads it back, so they must
/// resolve the same buffer.
final pageLoadHistoryProvider = Provider<PageLoadHistory>(
  (ref) => PageLoadHistory(),
);

/// Provides the app's shared [SurfacePerformanceTracker].
///
/// Replaces the former `SurfacePerformanceTracker()` factory singleton. A
/// single shared instance is kept alive so surface-load sessions started by
/// one consumer are visible to the resume-time reset in the app lifecycle
/// handler, and the tracker is mockable through a provider override in tests
/// instead of reaching into static state.
final surfacePerformanceTrackerProvider = Provider<SurfacePerformanceTracker>(
  (ref) =>
      SurfacePerformanceTracker(history: ref.watch(pageLoadHistoryProvider)),
);

/// Provides the app's shared [ScreenAnalyticsService].
///
/// Replaces the former `ScreenAnalyticsService()` factory singleton. A single
/// shared instance is kept alive because a screen-load session is started by
/// the navigator observer and completed later by the screen itself; a
/// per-consumer instance would drop every session in between.
final screenAnalyticsServiceProvider = Provider<ScreenAnalyticsService>(
  (ref) => ScreenAnalyticsService(history: ref.watch(pageLoadHistoryProvider)),
);

/// Provides the app's shared [FeedPerformanceTracker].
///
/// Replaces the former `FeedPerformanceTracker()` factory singleton. A single
/// shared instance is kept alive because a feed-load session is started by one
/// consumer and completed by another, and the app lifecycle handler clears
/// them all on resume.
final feedPerformanceTrackerProvider = Provider<FeedPerformanceTracker>(
  (ref) => FeedPerformanceTracker(),
);

/// Provides the app's shared [ErrorAnalyticsTracker].
///
/// Replaces the former `ErrorAnalyticsTracker()` factory singleton. A single
/// shared instance is kept alive so per-error counts accumulate in one place
/// (read back by the bug-report diagnostics), and the tracker is mockable
/// through a provider override in tests instead of reaching into static state.
final errorAnalyticsTrackerProvider = Provider<ErrorAnalyticsTracker>(
  (ref) => ErrorAnalyticsTracker(),
);

/// Measures Following entry as navigation, without inferring playback or targets.
final peopleDiscoveryFollowingVisitRecorderProvider = Provider<void Function()>(
  (ref) {
    final analytics = ref.watch(analyticsServiceProvider);
    return () => unawaited(
      analytics.recordNavigationContext(
        fromSurface: ProductAnalyticsV2Surface.feed,
        toSurface: ProductAnalyticsV2Surface.following,
        action: ProductAnalyticsV2NavigationAction.tab,
      ),
    );
  },
);
