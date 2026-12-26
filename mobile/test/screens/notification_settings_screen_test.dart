// ABOUTME: Widget tests for NotificationSettingsScreen — verifies the
// ABOUTME: mark-all-as-read action card's success snackbar, failure
// ABOUTME: snackbar, disabled-when-repo-null behaviour, that toggling a
// ABOUTME: notification-type switch persists the flipped preference, and that
// ABOUTME: a campaign opt-in reaches the notification analytics tracker.

import 'dart:async';
import 'dart:ui' show CheckedState, Tristate;

import 'package:account_state_repository/account_state_repository.dart';
import 'package:analytics/analytics.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:notification_repository/notification_repository.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/authentication_source.dart';
import 'package:openvine/models/notification_preferences.dart';
import 'package:openvine/notifications/providers/notification_repository_provider.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/post_live_activity_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/screens/notification_settings_screen.dart';
import 'package:openvine/services/notification_preferences_service.dart';
import 'package:post_live_activity_repository/post_live_activity_repository.dart';

import '../helpers/scroll.dart';
import '../helpers/test_provider_overrides.dart';

class _MockAccountStateRepository extends Mock
    implements AccountStateRepository {}

class _MockNotificationRepository extends Mock
    implements NotificationRepository {}

class _MockNotificationPreferencesService extends Mock
    implements NotificationPreferencesService {}

class _MockPostLiveActivityRepository extends Mock
    implements PostLiveActivityRepository {}

class _ConsentSink extends NoOpAnalyticsEventSink {
  final changes = <Map<String, Object>>[];

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {
    if (name == 'campaign_consent_changed') changes.add(parameters);
  }
}

void main() {
  setUpAll(() {
    registerFallbackValue(const NotificationPreferences());
    registerFallbackValue(NotificationPreference.likesEnabled);
  });

  group(NotificationSettingsScreen, () {
    late _MockNotificationRepository mockRepo;
    late _MockNotificationPreferencesService mockPrefsService;

    setUp(() {
      mockRepo = _MockNotificationRepository();
      mockPrefsService = _MockNotificationPreferencesService();
      when(mockPrefsService.loadPreferences)
          .thenAnswer((_) async => const NotificationPreferences());
      when(() => mockPrefsService.updatePreference(any(), any()))
          .thenAnswer((_) async {});
    });

    Widget buildSubject({
      NotificationRepository? repo,
      bool newPostNotifications = true,
      AccountStateRepository? account,
      NotificationAnalyticsTracker? notificationAnalytics,
      bool isProtectedMinor = false,
    }) {
      return testMaterialApp(
        additionalOverrides: [
          notificationRepositoryProvider.overrideWithValue(repo),
          accountPreferenceSyncProvider.overrideWithValue(account),
          isProtectedMinorProvider.overrideWithValue(isProtectedMinor),
          notificationPreferencesServiceProvider.overrideWithValue(
            mockPrefsService,
          ),
          // Ships default-off, so the new-posts row has to be asked for.
          isFeatureEnabledProvider(FeatureFlag.newPostNotifications)
              .overrideWithValue(newPostNotifications),
          if (notificationAnalytics != null)
            notificationAnalyticsTrackerProvider.overrideWithValue(
              notificationAnalytics,
            ),
        ],
        home: const NotificationSettingsScreen(),
      );
    }

    testWidgets('shows success snackbar when markAllAsRead succeeds', (
      tester,
    ) async {
      when(mockRepo.markAllAsRead).thenAnswer((_) async {});

      await tester.pumpWidget(buildSubject(repo: mockRepo));
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(NotificationSettingsScreen)),
      );

      await scrollUntilTappable(
        tester,
        find.text(l10n.notificationSettingsMarkAllAsRead),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      await tester.tap(find.text(l10n.notificationSettingsMarkAllAsRead));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      verify(mockRepo.markAllAsRead).called(1);
      expect(
        find.text(l10n.notificationSettingsAllMarkedAsRead),
        findsOneWidget,
      );
      final banner = tester.widget<DivineSnackbarContainer>(
        find.byType(DivineSnackbarContainer),
      );
      expect(banner.error, isFalse);
    });

    testWidgets('shows failure snackbar when markAllAsRead throws', (
      tester,
    ) async {
      when(mockRepo.markAllAsRead).thenThrow(Exception('server fail'));

      await tester.pumpWidget(buildSubject(repo: mockRepo));
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(NotificationSettingsScreen)),
      );

      await scrollUntilTappable(
        tester,
        find.text(l10n.notificationSettingsMarkAllAsRead),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      await tester.tap(find.text(l10n.notificationSettingsMarkAllAsRead));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      verify(mockRepo.markAllAsRead).called(1);
      expect(
        find.text(l10n.notificationSettingsMarkAllAsReadFailed),
        findsOneWidget,
      );
      final banner = tester.widget<DivineSnackbarContainer>(
        find.byType(DivineSnackbarContainer),
      );
      expect(banner.error, isTrue);
    });

    testWidgets('ignores repeat taps while markAllAsRead is still in flight', (
      tester,
    ) async {
      final inFlight = Completer<void>();
      var callCount = 0;
      when(mockRepo.markAllAsRead).thenAnswer((_) {
        callCount++;
        return inFlight.future;
      });

      await tester.pumpWidget(buildSubject(repo: mockRepo));
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(NotificationSettingsScreen)),
      );

      await scrollUntilTappable(
        tester,
        find.text(l10n.notificationSettingsMarkAllAsRead),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      await tester.tap(find.text(l10n.notificationSettingsMarkAllAsRead));
      await tester.pump();
      await tester.tap(find.text(l10n.notificationSettingsMarkAllAsRead));
      await tester.pump();

      expect(callCount, equals(1));

      inFlight.complete();
      await tester.pumpAndSettle();
    });

    testWidgets(
      'shows progress and disables the action while marking as read',
      (tester) async {
        final inFlight = Completer<void>();
        when(mockRepo.markAllAsRead).thenAnswer((_) => inFlight.future);

        await tester.pumpWidget(buildSubject(repo: mockRepo));
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(NotificationSettingsScreen)),
        );

        await scrollUntilTappable(
          tester,
          find.text(l10n.notificationSettingsMarkAllAsRead),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        final actionTile = find
            .ancestor(
              of: find.text(l10n.notificationSettingsMarkAllAsRead),
              matching: find.byType(DivineListItem),
            )
            .first;
        final spinner = find.descendant(
          of: actionTile,
          matching: find.byType(CircularProgressIndicator),
        );

        expect(spinner, findsNothing);

        await tester.tap(find.text(l10n.notificationSettingsMarkAllAsRead));
        await tester.pump();

        expect(spinner, findsOneWidget);
        expect(
          tester.getSemantics(actionTile).flagsCollection.isEnabled,
          Tristate.isFalse,
        );
        expect(
          tester.getSemantics(spinner).getSemanticsData().label,
          equals(l10n.commonLoading),
        );

        inFlight.complete();
        await tester.pumpAndSettle();

        expect(spinner, findsNothing);
      },
    );

    testWidgets(
      'disables the action card when notificationRepository is null',
      (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(NotificationSettingsScreen)),
        );

        await tester.scrollUntilVisible(
          find.text(l10n.notificationSettingsMarkAllAsRead),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        final cardListTile = tester.widget<DivineListItem>(
          find
              .ancestor(
                of: find.text(l10n.notificationSettingsMarkAllAsRead),
                matching: find.byType(DivineListItem),
              )
              .first,
        );
        expect(cardListTile.onTap, isNull);
      },
    );

    testWidgets(
      'toggling a notification-type switch persists the flipped preference',
      (tester) async {
        await tester.pumpWidget(buildSubject(repo: mockRepo));
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(NotificationSettingsScreen)),
        );

        final likesSwitch = find.descendant(
          of: find.ancestor(
            of: find.text(l10n.notificationSettingsLikes),
            matching: find.byType(DivineListItem),
          ),
          matching: find.byType(Switch),
        );

        await tester.tap(likesSwitch);
        await tester.pump();

        verify(
          () => mockPrefsService.updatePreference(
            NotificationPreference.likesEnabled,
            false,
          ),
        ).called(1);
      },
    );

    testWidgets('toggling new vines off persists newPostsEnabled false', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(repo: mockRepo));
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(NotificationSettingsScreen)),
      );

      final newPostsSwitch = find.descendant(
        of: find.ancestor(
          of: find.text(l10n.notificationSettingsNewPosts),
          matching: find.byType(DivineListItem),
        ),
        matching: find.byType(Switch),
      );
      await scrollUntilTappable(tester, newPostsSwitch, 100);

      await tester.tap(newPostsSwitch);
      await tester.pump();

      verify(
        () => mockPrefsService.updatePreference(
          NotificationPreference.newPostsEnabled,
          false,
        ),
      ).called(1);
    });

    testWidgets('hides the new vines row behind the flag', (tester) async {
      await tester.pumpWidget(
        buildSubject(repo: mockRepo, newPostNotifications: false),
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(NotificationSettingsScreen)),
      );

      expect(find.text(l10n.notificationSettingsNewPosts), findsNothing);
      // The neighbouring rows still render, so this is the flag and not a
      // failed build.
      expect(find.text(l10n.notificationSettingsLikes), findsOneWidget);
    });

    testWidgets('direct message alerts are off until explicitly enabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(repo: mockRepo, account: _MockAccountStateRepository()),
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(NotificationSettingsScreen)),
      );
      final dmSwitch = find.descendant(
        of: find.ancestor(
          of: find.text(l10n.notificationSettingsDirectMessages),
          matching: find.byType(DivineListItem),
        ),
        matching: find.byType(Switch),
      );
      await scrollUntilTappable(tester, dmSwitch, 100);

      final widget = tester.widget<Switch>(dmSwitch);
      expect(widget.value, isFalse);
      await tester.tap(dmSwitch);
      await tester.pump();

      verify(
        () => mockPrefsService.updatePreference(
          NotificationPreference.directMessagesEnabled,
          true,
        ),
      ).called(1);
    });

    group('delivery', () {
      Finder deliveryRow(String title) => find.ancestor(
        of: find.text(title),
        matching: find.byType(DivineSelectableRow),
      );

      CheckedState checkedState(WidgetTester tester, Finder row) =>
          tester.getSemantics(row).flagsCollection.isChecked;

      testWidgets('offers instant delivery as the chosen default', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(repo: mockRepo));
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(NotificationSettingsScreen)),
        );
        final instant = deliveryRow(l10n.notificationSettingsDeliveryInstant);
        final summarized = deliveryRow(
          l10n.notificationSettingsDeliverySummarized,
        );

        expect(checkedState(tester, instant), CheckedState.isTrue);
        expect(checkedState(tester, summarized), CheckedState.isFalse);
      });

      testWidgets('announces both rows as one single-choice group', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(repo: mockRepo));
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(NotificationSettingsScreen)),
        );
        for (final title in [
          l10n.notificationSettingsDeliveryInstant,
          l10n.notificationSettingsDeliverySummarized,
        ]) {
          expect(
            tester
                .getSemantics(deliveryRow(title))
                .flagsCollection
                .isInMutuallyExclusiveGroup,
            isTrue,
            reason: title,
          );
        }
      });

      testWidgets('picking summarized saves the summarized choice', (
        tester,
      ) async {
        var stored = const NotificationPreferences();
        when(mockPrefsService.loadPreferences).thenAnswer((_) async => stored);
        when(
          () => mockPrefsService.updatePreference(
            NotificationPreference.summarizedDeliveryEnabled,
            any(),
          ),
        ).thenAnswer((call) async {
          stored = stored.copyWith(
            summarizedDeliveryEnabled: call.positionalArguments[1] as bool,
          );
        });
        await tester.pumpWidget(buildSubject(repo: mockRepo));
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(NotificationSettingsScreen)),
        );
        final summarized = deliveryRow(
          l10n.notificationSettingsDeliverySummarized,
        );
        await tester.tap(summarized);
        await tester.pumpAndSettle();

        verify(
          () => mockPrefsService.updatePreference(
            NotificationPreference.summarizedDeliveryEnabled,
            true,
          ),
        ).called(1);
        expect(checkedState(tester, summarized), CheckedState.isTrue);
        expect(
          checkedState(
            tester,
            deliveryRow(l10n.notificationSettingsDeliveryInstant),
          ),
          CheckedState.isFalse,
        );
      });

      testWidgets('picking instant after summarized saves the instant choice', (
        tester,
      ) async {
        var stored = const NotificationPreferences(
          summarizedDeliveryEnabled: true,
        );
        when(mockPrefsService.loadPreferences).thenAnswer((_) async => stored);
        when(
          () => mockPrefsService.updatePreference(
            NotificationPreference.summarizedDeliveryEnabled,
            any(),
          ),
        ).thenAnswer((call) async {
          stored = stored.copyWith(
            summarizedDeliveryEnabled: call.positionalArguments[1] as bool,
          );
        });
        await tester.pumpWidget(buildSubject(repo: mockRepo));
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(NotificationSettingsScreen)),
        );
        final instant = deliveryRow(l10n.notificationSettingsDeliveryInstant);
        final summarized = deliveryRow(
          l10n.notificationSettingsDeliverySummarized,
        );
        expect(checkedState(tester, summarized), CheckedState.isTrue);

        await tester.tap(instant);
        await tester.pumpAndSettle();

        verify(
          () => mockPrefsService.updatePreference(
            NotificationPreference.summarizedDeliveryEnabled,
            false,
          ),
        ).called(1);
        expect(checkedState(tester, instant), CheckedState.isTrue);
        expect(checkedState(tester, summarized), CheckedState.isFalse);
      });

      testWidgets('a protected minor sees no delivery section', (tester) async {
        await tester.pumpWidget(
          buildSubject(repo: mockRepo, isProtectedMinor: true),
        );
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(NotificationSettingsScreen)),
        );
        expect(
          find.text(l10n.notificationSettingsDelivery),
          findsNothing,
        );
        expect(
          find.text(l10n.notificationSettingsDeliveryInstant),
          findsNothing,
        );
        expect(
          find.text(l10n.notificationSettingsDeliverySummarized),
          findsNothing,
        );
        expect(
          find.text(l10n.notificationSettingsTypes),
          findsOneWidget,
        );
      });

      testWidgets('the first heading sits at the same height without the '
          'delivery section', (tester) async {
        Future<double> firstHeadingTop({required bool isProtectedMinor}) async {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            buildSubject(repo: mockRepo, isProtectedMinor: isProtectedMinor),
          );
          await tester.pumpAndSettle();
          final heading = find.byType(DivineSectionHeader).first;
          return tester
              .getTopLeft(
                find.descendant(of: heading, matching: find.byType(Text)),
              )
              .dy;
        }

        expect(
          await firstHeadingTop(isProtectedMinor: true),
          await firstHeadingTop(isProtectedMinor: false),
        );
      });

      testWidgets('tapping the chosen row saves nothing', (tester) async {
        await tester.pumpWidget(buildSubject(repo: mockRepo));
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(NotificationSettingsScreen)),
        );
        await tester.tap(
          deliveryRow(l10n.notificationSettingsDeliveryInstant),
        );
        await tester.pumpAndSettle();

        verifyNever(
          () => mockPrefsService.updatePreference(
            NotificationPreference.summarizedDeliveryEnabled,
            any(),
          ),
        );
      });
    });

    testWidgets('campaign updates require an explicit opt-in', (tester) async {
      await tester.pumpWidget(buildSubject(repo: mockRepo));
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(NotificationSettingsScreen)),
      );
      final campaignSwitch = find.descendant(
        of: find.ancestor(
          of: find.text(l10n.notificationSettingsCampaigns),
          matching: find.byType(DivineListItem),
        ),
        matching: find.byType(Switch),
      );
      await scrollUntilTappable(tester, campaignSwitch, 100);

      final widget = tester.widget<Switch>(campaignSwitch);
      expect(widget.value, isFalse);
      await tester.tap(campaignSwitch);
      await tester.pump();

      verify(
        () => mockPrefsService.updatePreference(
          NotificationPreference.campaignsEnabled,
          true,
        ),
      ).called(1);
    });

    testWidgets('records a campaign opt-in through the analytics tracker', (
      tester,
    ) async {
      var stored = const NotificationPreferences();
      when(mockPrefsService.loadPreferences).thenAnswer((_) async => stored);
      when(
        () => mockPrefsService.updatePreference(
          NotificationPreference.campaignsEnabled,
          any(),
        ),
      ).thenAnswer((call) async {
        stored = stored.copyWith(
          campaignsEnabled: call.positionalArguments[1] as bool,
        );
      });
      final sink = _ConsentSink();
      await tester.pumpWidget(
        buildSubject(
          repo: mockRepo,
          notificationAnalytics: NotificationAnalyticsTracker(
            sink: sink,
            collectionAllowed: () async => true,
            privacyBoundary: () => 'test',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(NotificationSettingsScreen)),
      );
      final campaignSwitch = find.descendant(
        of: find.ancestor(
          of: find.text(l10n.notificationSettingsCampaigns),
          matching: find.byType(DivineListItem),
        ),
        matching: find.byType(Switch),
      );
      await scrollUntilTappable(tester, campaignSwitch, 100);
      await tester.tap(campaignSwitch);
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(campaignSwitch).value, isTrue);
      expect(sink.changes, [
        {'enabled': 1},
      ]);
    });
  });
  group('post Live Activity row', () {
    late _MockNotificationPreferencesService mockPrefsService;
    late _MockPostLiveActivityRepository liveActivity;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUp(() {
      mockPrefsService = _MockNotificationPreferencesService();
      when(mockPrefsService.loadPreferences)
          .thenAnswer((_) async => const NotificationPreferences());
      liveActivity = _MockPostLiveActivityRepository();
      when(() => liveActivity.isToggleOn).thenReturn(true);
      when(liveActivity.isSystemEnabled).thenAnswer((_) async => true);
      when(() => liveActivity.systemEnabledChanges)
          .thenAnswer((_) => const Stream<bool>.empty());
      when(() => liveActivity.setToggleOn(any())).thenAnswer((_) async {});
    });

    Widget buildSubject({
      PostLiveActivityRepository? repository,
      bool flagOn = true,
      AuthenticationSource source = AuthenticationSource.importedKeys,
    }) {
      final auth = createMockAuthService();
      when(() => auth.authenticationSource).thenReturn(source);
      return testMaterialApp(
        mockAuthService: auth,
        additionalOverrides: [
          notificationRepositoryProvider.overrideWithValue(null),
          notificationPreferencesServiceProvider.overrideWithValue(
            mockPrefsService,
          ),
          isFeatureEnabledProvider(FeatureFlag.newPostNotifications)
              .overrideWithValue(false),
          isFeatureEnabledProvider(FeatureFlag.postLiveActivity)
              .overrideWithValue(flagOn),
          postLiveActivityRepositoryProvider.overrideWithValue(repository),
        ],
        home: const NotificationSettingsScreen(),
      );
    }

    Finder liveActivitySwitch() => find.descendant(
      of: find.ancestor(
        of: find.text(l10n.notificationSettingsLiveActivityTitle),
        matching: find.byType(DivineSwitchTile),
      ),
      matching: find.byType(Switch),
    );

    testWidgets('is hidden without a repository', (tester) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.notificationSettingsLiveActivityTitle),
        findsNothing,
      );
    });

    testWidgets('is hidden while the flag is off', (tester) async {
      await tester.pumpWidget(
        buildSubject(repository: liveActivity, flagOn: false),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.notificationSettingsLiveActivityTitle),
        findsNothing,
      );
    });

    testWidgets('is hidden for a signer that can prompt', (tester) async {
      await tester.pumpWidget(
        buildSubject(
          repository: liveActivity,
          source: AuthenticationSource.amber,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.notificationSettingsLiveActivityTitle),
        findsNothing,
      );
    });

    testWidgets('shows the subtitle and writes the toggle through', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(repository: liveActivity));
      await tester.pumpAndSettle();
      await scrollUntilTappable(tester, liveActivitySwitch(), 100);

      expect(
        find.text(l10n.notificationSettingsLiveActivitySubtitle),
        findsOneWidget,
      );
      expect(tester.widget<Switch>(liveActivitySwitch()).value, isTrue);

      await tester.tap(liveActivitySwitch());
      await tester.pumpAndSettle();

      verify(() => liveActivity.setToggleOn(false)).called(1);
      expect(tester.widget<Switch>(liveActivitySwitch()).value, isFalse);
    });

    testWidgets('is off and disabled when iPhone Settings forbid it', (
      tester,
    ) async {
      when(liveActivity.isSystemEnabled).thenAnswer((_) async => false);

      await tester.pumpWidget(buildSubject(repository: liveActivity));
      await tester.pumpAndSettle();
      await scrollUntilTappable(tester, liveActivitySwitch(), 100);

      expect(
        find.text(l10n.notificationSettingsLiveActivityUnavailable),
        findsOneWidget,
      );
      final toggle = tester.widget<Switch>(liveActivitySwitch());
      expect(toggle.value, isFalse);
      expect(toggle.onChanged, isNull);
    });
  });
}
