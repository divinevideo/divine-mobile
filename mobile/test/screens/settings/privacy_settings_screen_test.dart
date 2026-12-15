// ABOUTME: Widget tests for PrivacySettingsScreen's analytics consent and
// ABOUTME: typing indicators switches: rendering, the write and visibility.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/models/authentication_source.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/saved_sounds_provider.dart';
import 'package:openvine/screens/settings/privacy_settings_screen.dart';
import 'package:openvine/services/analytics_service.dart';
import 'package:openvine/services/dm_typing_preference_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockAnalyticsService extends Mock implements AnalyticsService {}

class _MockPreferences extends Mock implements SharedPreferences {}

/// Stands in for the signed-in account, so a test can switch accounts.
final _typingServiceHolder = StateProvider<DmTypingPreferenceService?>(
  (ref) => null,
);

void main() {
  group(PrivacySettingsScreen, () {
    late _MockAnalyticsService service;
    late bool storedPreference;
    late bool initialized;
    late SharedPreferences prefs;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      service = _MockAnalyticsService();
      storedPreference = false;
      initialized = false;
      when(
        () => service.analyticsEnabled,
      ).thenAnswer((_) => !initialized || storedPreference);
      when(service.initialize).thenAnswer((_) async {
        initialized = true;
      });
      when(() => service.setAnalyticsEnabled(any())).thenAnswer((
        invocation,
      ) async {
        storedPreference = invocation.positionalArguments.first as bool;
        return true;
      });
    });

    final account = testPubkeyFromSeed(1);
    final typingKey = DmTypingPreferenceService.storageKey(account);

    DmTypingPreferenceService typingServiceFor(
      SharedPreferences preferences, {
      String? forAccount,
    }) {
      final typingService = DmTypingPreferenceService(
        preferences,
        account: forAccount ?? account,
      );
      addTearDown(typingService.dispose);
      return typingService;
    }

    Future<void> pumpScreen(
      WidgetTester tester, {
      ThemeData? theme,
      DmTypingPreferenceService? typingService,
      bool signedIn = true,
      bool restricted = false,
      AuthenticationSource source = AuthenticationSource.importedKeys,
    }) {
      final auth = createMockAuthService(
        authState: signedIn
            ? AuthState.authenticated
            : AuthState.unauthenticated,
        currentPublicKeyHex: signedIn ? account : null,
      );
      when(() => auth.authenticationSource).thenReturn(source);
      return tester.pumpWidget(
        testMaterialApp(
          home: const PrivacySettingsScreen(),
          analyticsService: service,
          mockAuthService: auth,
          theme: theme ?? VineTheme.theme,
          additionalOverrides: [
            currentAccountIdProvider.overrideWithValue(
              signedIn ? account : null,
            ),
            _typingServiceHolder.overrideWith(
              (ref) =>
                  signedIn ? (typingService ?? typingServiceFor(prefs)) : null,
            ),
            dmTypingPreferenceServiceProvider.overrideWith(
              (ref) => ref.watch(_typingServiceHolder),
            ),
            isDmRestrictedProvider.overrideWithValue(restricted),
          ],
        ),
      );
    }

    Finder switchFinder(String title) => find.descendant(
      of: find.widgetWithText(DivineSwitchTile, title),
      matching: find.byType(DivineSwitch),
    );

    DivineSwitch switchOf(WidgetTester tester, String title) =>
        tester.widget<DivineSwitch>(switchFinder(title));

    DivineSwitch consentSwitch(WidgetTester tester) =>
        switchOf(tester, l10n.privacySettingsShareUsage);

    DivineSwitch typingSwitch(WidgetTester tester) =>
        switchOf(tester, l10n.privacySettingsTypingIndicators);

    group('renders', () {
      testWidgets('shows the analytics section and consent copy', (
        tester,
      ) async {
        await pumpScreen(tester);
        await tester.pumpAndSettle();

        expect(find.text(l10n.settingsPrivacySafetyTitle), findsOneWidget);
        expect(find.text(l10n.settingsContentSafetyTitle), findsOneWidget);
        expect(
          _sectionHeader(l10n.privacySettingsAnalyticsSection),
          findsOneWidget,
        );
        expect(find.text(l10n.privacySettingsShareUsage), findsOneWidget);
        expect(
          find.text(l10n.privacySettingsShareUsageSubtitle),
          findsOneWidget,
        );
      });

      testWidgets('reflects a stored opt-out', (tester) async {
        await pumpScreen(tester);
        await tester.pumpAndSettle();

        // The row is live, so `false` is the answer that was read back and
        // not the value the tile carries while it is still loading.
        expect(consentSwitch(tester).onChanged, isNotNull);
        expect(consentSwitch(tester).value, isFalse);
      });

      testWidgets('reflects a stored opt-in', (tester) async {
        storedPreference = true;

        await pumpScreen(tester);
        await tester.pumpAndSettle();

        expect(consentSwitch(tester).value, isTrue);
      });

      testWidgets('cannot be flipped before the stored answer arrives', (
        tester,
      ) async {
        // Built inside the test body: a Completer created in setUp belongs to
        // another zone and never resolves inside the widget tester's.
        final storedPreferenceRead = Completer<void>();
        when(service.initialize).thenAnswer((_) async {
          await storedPreferenceRead.future;
          initialized = true;
        });

        await pumpScreen(tester);
        await tester.pump();

        expect(consentSwitch(tester).onChanged, isNull);

        storedPreferenceRead.complete();
        await tester.pumpAndSettle();

        expect(consentSwitch(tester).onChanged, isNotNull);
      });

      testWidgets('paints the light palette without a dark fallback', (
        tester,
      ) async {
        VineThemeColors.debugFallbackCount = 0;
        addTearDown(() => VineThemeColors.debugFallbackCount = 0);

        await pumpScreen(tester, theme: VineTheme.lightTheme);
        await tester.pumpAndSettle();

        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, VineTheme.lightColors.nav);
        expect(VineThemeColors.debugFallbackCount, 0);
      });
    });

    group('interactions', () {
      testWidgets('tapping the row opts in and persists the choice', (
        tester,
      ) async {
        await pumpScreen(tester);
        await tester.pumpAndSettle();
        expect(consentSwitch(tester).value, isFalse);

        await tester.tap(find.text(l10n.privacySettingsShareUsage));
        await tester.pumpAndSettle();

        verify(() => service.setAnalyticsEnabled(true)).called(1);
        expect(consentSwitch(tester).value, isTrue);
      });

      testWidgets('flipping the switch opts out and persists the choice', (
        tester,
      ) async {
        storedPreference = true;

        await pumpScreen(tester);
        await tester.pumpAndSettle();
        expect(consentSwitch(tester).value, isTrue);

        await tester.tap(switchFinder(l10n.privacySettingsShareUsage));
        await tester.pumpAndSettle();

        verify(() => service.setAnalyticsEnabled(false)).called(1);
        expect(consentSwitch(tester).value, isFalse);
      });

      testWidgets('tells the person when the choice could not be saved', (
        tester,
      ) async {
        // Silence here would be the worst outcome: the switch would show a
        // decision that is gone at the next launch.
        storedPreference = true;
        when(
          () => service.setAnalyticsEnabled(any()),
        ).thenAnswer((_) async => false);

        await pumpScreen(tester);
        await tester.pumpAndSettle();

        await tester.tap(switchFinder(l10n.privacySettingsShareUsage));
        await tester.pumpAndSettle();

        expect(find.text(l10n.privacySettingsSaveFailed), findsOneWidget);
      });

      testWidgets('says nothing when the choice was saved', (tester) async {
        await pumpScreen(tester);
        await tester.pumpAndSettle();

        await tester.tap(switchFinder(l10n.privacySettingsShareUsage));
        await tester.pumpAndSettle();

        expect(find.text(l10n.privacySettingsSaveFailed), findsNothing);
      });
    });

    group('typing indicators', () {
      group('renders', () {
        testWidgets('shows the Messages section with the typing switch off', (
          tester,
        ) async {
          await pumpScreen(tester);
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.privacySettingsMessagesSection),
            findsOneWidget,
          );
          expect(
            find.text(l10n.privacySettingsTypingIndicators),
            findsOneWidget,
          );
          expect(
            find.text(l10n.privacySettingsTypingIndicatorsSubtitle),
            findsOneWidget,
          );
          expect(typingSwitch(tester).onChanged, isNotNull);
          expect(typingSwitch(tester).value, isFalse);
        });

        testWidgets('reflects a stored opt-in', (tester) async {
          SharedPreferences.setMockInitialValues({typingKey: true});
          prefs = await SharedPreferences.getInstance();

          await pumpScreen(tester);
          await tester.pumpAndSettle();

          expect(typingSwitch(tester).value, isTrue);
        });

        testWidgets('is hidden for a protected minor', (tester) async {
          await pumpScreen(tester, restricted: true);
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.privacySettingsTypingIndicators),
            findsNothing,
          );
          expect(
            find.text(l10n.privacySettingsMessagesSection),
            findsNothing,
          );
          // The rest of the screen is still there.
          expect(find.text(l10n.privacySettingsShareUsage), findsOneWidget);
        });

        for (final (source, shown) in [
          (AuthenticationSource.importedKeys, true),
          (AuthenticationSource.automatic, true),
          (AuthenticationSource.divineOAuth, true),
          (AuthenticationSource.amber, false),
          (AuthenticationSource.bunker, false),
          (AuthenticationSource.nip07, false),
        ]) {
          testWidgets('is ${shown ? 'shown' : 'hidden'} for an account signed '
              'in with ${source.name}', (tester) async {
            await pumpScreen(tester, source: source);
            await tester.pumpAndSettle();

            expect(
              find.text(l10n.privacySettingsTypingIndicators),
              shown ? findsOneWidget : findsNothing,
            );
            expect(
              find.text(l10n.privacySettingsMessagesSection),
              shown ? findsOneWidget : findsNothing,
            );
            expect(find.text(l10n.privacySettingsShareUsage), findsOneWidget);
          });
        }

        testWidgets('is hidden when nobody is signed in', (tester) async {
          await pumpScreen(tester, signedIn: false);
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.privacySettingsTypingIndicators),
            findsNothing,
          );
          expect(
            find.text(l10n.privacySettingsMessagesSection),
            findsNothing,
          );
          expect(find.text(l10n.privacySettingsShareUsage), findsOneWidget);
        });

        testWidgets('shows the other account choice after a switch', (
          tester,
        ) async {
          final other = testPubkeyFromSeed(2);
          SharedPreferences.setMockInitialValues({
            typingKey: true,
            DmTypingPreferenceService.storageKey(other): false,
          });
          prefs = await SharedPreferences.getInstance();

          await pumpScreen(tester);
          await tester.pumpAndSettle();
          expect(typingSwitch(tester).value, isTrue);

          ProviderScope.containerOf(
            tester.element(find.byType(PrivacySettingsScreen)),
          ).read(_typingServiceHolder.notifier).state = typingServiceFor(
            prefs,
            forAccount: other,
          );
          await tester.pumpAndSettle();

          expect(typingSwitch(tester).value, isFalse);
        });
      });

      group('interactions', () {
        testWidgets('tapping the row turns it on and stores the choice', (
          tester,
        ) async {
          await pumpScreen(tester);
          await tester.pumpAndSettle();
          expect(prefs.getBool(typingKey), isNull);

          await tester.tap(find.text(l10n.privacySettingsTypingIndicators));
          await tester.pumpAndSettle();

          expect(prefs.getBool(typingKey), isTrue);
          expect(typingSwitch(tester).value, isTrue);
          expect(find.text(l10n.privacySettingsTypingSaveFailed), findsNothing);
        });

        testWidgets('flipping the switch off stores the choice', (
          tester,
        ) async {
          SharedPreferences.setMockInitialValues({typingKey: true});
          prefs = await SharedPreferences.getInstance();
          await pumpScreen(tester);
          await tester.pumpAndSettle();
          expect(typingSwitch(tester).value, isTrue);

          await tester.tap(switchFinder(l10n.privacySettingsTypingIndicators));
          await tester.pumpAndSettle();

          expect(prefs.getBool(typingKey), isFalse);
          expect(typingSwitch(tester).value, isFalse);
        });

        testWidgets('leaves the analytics choice alone', (tester) async {
          await pumpScreen(tester);
          await tester.pumpAndSettle();

          await tester.tap(switchFinder(l10n.privacySettingsTypingIndicators));
          await tester.pumpAndSettle();

          verifyNever(() => service.setAnalyticsEnabled(any()));
          expect(consentSwitch(tester).value, isFalse);
        });

        testWidgets('says so and keeps it off when the save is refused', (
          tester,
        ) async {
          final refusing = _MockPreferences();
          when(() => refusing.getBool(any())).thenReturn(null);
          when(() => refusing.setBool(any(), any())).thenAnswer(
            (_) async => false,
          );

          await pumpScreen(
            tester,
            typingService: typingServiceFor(refusing),
          );
          await tester.pumpAndSettle();
          expect(find.text(l10n.privacySettingsTypingSaveFailed), findsNothing);

          await tester.tap(switchFinder(l10n.privacySettingsTypingIndicators));
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.privacySettingsTypingSaveFailed),
            findsOneWidget,
          );
          expect(typingSwitch(tester).value, isFalse);
          expect(typingSwitch(tester).onChanged, isNotNull);
        });
      });
    });
  });
}

/// Finds the section header labelled [title]. The header may restyle its copy
/// (sentence case on the settings panel), so match on the copy it was given.
Finder _sectionHeader(String title) => find.byWidgetPredicate(
  (widget) => widget is DivineSectionHeader && widget.title == title,
);
