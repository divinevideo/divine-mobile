// ABOUTME: Tests authenticated identity fan-out to Analytics and Crashlytics.

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/observability/auth_analytics_tracker.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/crash_reporting_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/crash_reporting_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/recording_consumption_analytics.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockCrashReportingService extends Mock
    implements CrashReportingService {}

class _RecordingFirebaseSink extends FirebaseAnalyticsEventSink {
  final properties = <String, String?>{};

  @override
  Future<void> setUserProperty({
    required String name,
    required String? value,
  }) async => properties[name] = value;
}

class _RecordingSink implements AnalyticsEventSink {
  final userIds = <String?>[];
  final eventNames = <String>[];
  final callOrder = <String>[];
  Completer<void>? setUserIdGate;

  @override
  Future<void> setUserId(String? userId) async {
    callOrder.add('setUserId:$userId');
    final gate = setUserIdGate;
    if (gate != null) await gate.future;
    userIds.add(userId);
  }

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {
    callOrder.add('logEvent:$name');
    eventNames.add(name);
  }

  @override
  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
    Map<String, Object>? parameters,
  }) async {}
}

void main() {
  const pubkey =
      '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
  group('AnalyticsIdentityCoordinator setUserId', () {
    test('fans out the exact 64-character hex identity', () async {
      final sink = _RecordingSink();
      final crashIds = <String?>[];
      final coordinator = AnalyticsIdentityCoordinator(
        analytics: sink,
        setCrashUserId: (userId) async => crashIds.add(userId),
      );

      await coordinator.setUserId(pubkey);

      expect(sink.userIds, [pubkey]);
      expect(crashIds, [pubkey]);
    });

    test('clears user identity on logout', () async {
      final sink = _RecordingSink();
      final crashIds = <String?>[];
      final coordinator = AnalyticsIdentityCoordinator(
        analytics: sink,
        setCrashUserId: (userId) async => crashIds.add(userId),
      );

      await coordinator.setUserId(null);

      expect(sink.userIds, [null]);
      expect(crashIds, [null]);
    });

    test('lowercases identities so the campaign join stays exact', () async {
      final sink = _RecordingSink();
      final crashIds = <String?>[];
      final coordinator = AnalyticsIdentityCoordinator(
        analytics: sink,
        setCrashUserId: (userId) async => crashIds.add(userId),
      );

      await coordinator.setUserId(pubkey.toUpperCase());

      expect(sink.userIds, [pubkey]);
      expect(crashIds, [pubkey]);
    });

    test('refuses bech32 and malformed identities', () async {
      final sink = _RecordingSink();
      final crashIds = <String?>[];
      final coordinator = AnalyticsIdentityCoordinator(
        analytics: sink,
        setCrashUserId: (userId) async => crashIds.add(userId),
      );

      await coordinator.setUserId('npub1not-a-hex-key');

      expect(sink.userIds, isEmpty);
      expect(crashIds, isEmpty);
    });
  });

  group('authAnalyticsTrackerProvider', () {
    test('checks the stored preference before sending to the sink', () async {
      SharedPreferences.setMockInitialValues({'analytics_enabled': false});
      addTearDown(() => SharedPreferences.setMockInitialValues({}));
      final preferences = await SharedPreferences.getInstance();
      final sink = _RecordingSink();
      final container = ProviderContainer(
        overrides: [
          analyticsEventSinkProvider.overrideWithValue(sink),
          sharedPreferencesProvider.overrideWithValue(preferences),
        ],
      );
      addTearDown(container.dispose);
      final tracker = container.read(authAnalyticsTrackerProvider);

      tracker.recordStarted(
        method: AuthAnalyticsMethod.email,
        flow: AuthAnalyticsFlow.signIn,
      );
      await pumpEventQueue();
      expect(sink.eventNames, isEmpty);

      await preferences.setBool('analytics_enabled', true);
      tracker.recordStarted(
        method: AuthAnalyticsMethod.email,
        flow: AuthAnalyticsFlow.signIn,
      );
      await pumpEventQueue();
      expect(sink.eventNames, ['auth_method_started']);
    });

    test(
      'awaits setUserId on AnalyticsIdentityCoordinator before logging '
      'auth_method_completed success',
      () async {
        SharedPreferences.setMockInitialValues({'analytics_enabled': true});
        addTearDown(() => SharedPreferences.setMockInitialValues({}));
        final preferences = await SharedPreferences.getInstance();
        final setUserIdGate = Completer<void>();
        final sink = _RecordingSink()..setUserIdGate = setUserIdGate;
        final authService = _MockAuthService();
        when(() => authService.currentPublicKeyHex).thenReturn(pubkey);
        final crashReporting = _MockCrashReportingService();
        when(() => crashReporting.setUserId(any())).thenAnswer((_) async {});

        final container = ProviderContainer(
          overrides: [
            analyticsEventSinkProvider.overrideWithValue(sink),
            sharedPreferencesProvider.overrideWithValue(preferences),
            authServiceProvider.overrideWithValue(authService),
            crashReportingServiceProvider.overrideWithValue(crashReporting),
          ],
        );
        addTearDown(container.dispose);
        final tracker = container.read(authAnalyticsTrackerProvider);

        tracker.recordCompleted(
          method: AuthAnalyticsMethod.apple,
          flow: AuthAnalyticsFlow.social,
          outcome: AuthAnalyticsOutcome.success,
          newlyRegistered: true,
        );
        await pumpEventQueue();

        expect(sink.callOrder, ['setUserId:$pubkey']);
        expect(sink.eventNames, isEmpty);

        setUserIdGate.complete();
        await pumpEventQueue();

        expect(sink.userIds, [pubkey]);
        expect(sink.callOrder, [
          'setUserId:$pubkey',
          'logEvent:auth_method_completed',
        ]);
      },
    );
  });

  group('analyticsUserPropertySetterProvider', () {
    test('sets properties through the Firebase sink', () async {
      final firebase = _RecordingFirebaseSink();
      final container = ProviderContainer(
        overrides: [analyticsEventSinkProvider.overrideWithValue(firebase)],
      );
      addTearDown(container.dispose);

      await container.read(analyticsUserPropertySetterProvider)(
        name: 'cache_mode',
        value: 'automatic',
      );

      expect(firebase.properties, equals({'cache_mode': 'automatic'}));
    });

    test('does nothing for a sink with no user properties', () async {
      final container = ProviderContainer(
        overrides: [
          analyticsEventSinkProvider.overrideWithValue(_RecordingSink()),
        ],
      );
      addTearDown(container.dispose);

      await expectLater(
        container.read(analyticsUserPropertySetterProvider)(
          name: 'cache_mode',
          value: 'automatic',
        ),
        completes,
      );
    });
  });

  group('consumptionAnalyticsTrackerProvider', () {
    test(
      'follows the governed service when it is replaced',
      () async {
        final first = RecordingConsumptionAnalytics();
        final second = RecordingConsumptionAnalytics();
        addTearDown(first.dispose);
        addTearDown(second.dispose);
        final container = ProviderContainer(
          overrides: [
            analyticsServiceProvider.overrideWithValue(first),
          ],
        );
        addTearDown(container.dispose);
        final tracker = container.read(consumptionAnalyticsTrackerProvider);
        await tracker.followAdded();
        container.updateOverrides([
          analyticsServiceProvider.overrideWithValue(second),
        ]);
        await container.pump();
        await tracker.followAdded();
        expect(first.parameters, [
          {'action': 'follow_added'},
        ]);
        expect(second.parameters, [
          {'action': 'follow_added'},
        ]);
      },
    );
  });

  group('pageLoadHistoryProvider', () {
    // The default Firebase sink resolves lazily and fails closed under
    // `flutter test`, so the real providers are safe to read here unoverridden.
    test('collects records from both performance trackers', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(screenAnalyticsServiceProvider)
        ..startScreenLoad('explore')
        ..markDataLoaded('explore');

      final surface = container.read(surfacePerformanceTrackerProvider)
        ..startSurfaceLoad('comments_sheet');
      await surface.completeSurfaceLoad(
        'comments_sheet',
        result: SurfaceLoadResult.success,
      );

      // Developer Options reads this buffer back, so both writers have to land
      // in the same one.
      expect(
        container.read(pageLoadHistoryProvider).records.map((r) => r.source),
        containsAll(<String>[PageLoadSource.route, PageLoadSource.surface]),
      );
    });
  });

  group('feedPerformanceTrackerProvider', () {
    test('hands every reader the same session-tracking instance', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // One consumer starts a feed load that another completes, and the app
      // lifecycle handler resets them all on resume.
      container.read(feedPerformanceTrackerProvider).startFeedLoad('popular');

      expect(
        container.read(feedPerformanceTrackerProvider).activeSessionCount,
        1,
      );
    });
  });

  group('screenAnalyticsServiceProvider', () {
    test('hands every reader the same session-tracking instance', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // The navigator observer starts a load that a screen completes later, so
      // a second read must see the first read's in-flight session.
      container.read(screenAnalyticsServiceProvider).startScreenLoad('explore');

      expect(
        container.read(screenAnalyticsServiceProvider).activeSessionCount,
        1,
      );
    });

    test('is replaceable by an override without touching static state', () {
      final replacement = ScreenAnalyticsService(
        history: PageLoadHistory(),
        sink: const NoOpAnalyticsEventSink(),
      );
      final container = ProviderContainer(
        overrides: [
          screenAnalyticsServiceProvider.overrideWithValue(replacement),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(screenAnalyticsServiceProvider), same(replacement));
    });
  });
}
