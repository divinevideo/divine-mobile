import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/auth/registered_key_conflict_store.dart';
import 'package:openvine/utils/secure_account_prompt_dismissal.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_recovery_notice.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_provider_overrides.dart';

void main() {
  group(VideoMetadataRecoveryNotice, () {
    final owner = 'a' * 64;
    final l10n = lookupAppLocalizations(const Locale('en'));

    Future<void> pumpNotice(
      WidgetTester tester, {
      bool anonymous = true,
      bool conflict = false,
      String? dismissedFor,
    }) async {
      final auth = createMockAuthService(
        authState: AuthState.authenticated,
        currentPublicKeyHex: owner,
      );
      when(() => auth.isAnonymous).thenReturn(anonymous);
      SharedPreferences.setMockInitialValues({
        if (dismissedFor != null)
          SecureAccountPromptDismissalStore.keyFor(dismissedFor): true,
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(auth),
            sharedPreferencesProvider.overrideWithValue(prefs),
            registeredKeyConflictProvider.overrideWithValue(
              conflict ? RegisteredKeyConflict(pubkeyHex: owner) : null,
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: VideoMetadataRecoveryNotice(padding: EdgeInsets.all(16)),
            ),
          ),
        ),
      );
    }

    testWidgets('explains how to add recovery to a device-only account', (
      tester,
    ) async {
      await pumpNotice(tester, dismissedFor: 'b' * 64);
      expect(find.text(l10n.settingsSecureAccount), findsOneWidget);
      expect(find.text(l10n.authRecoveryReminder), findsOneWidget);
    });

    testWidgets('stays hidden after this account dismisses the prompt', (
      tester,
    ) async {
      await pumpNotice(tester, dismissedFor: owner);
      expect(find.byType(DivineInfoCard), findsNothing);
    });

    testWidgets('does not ask a registered user to add recovery', (
      tester,
    ) async {
      await pumpNotice(tester, anonymous: false);
      expect(find.byType(DivineInfoCard), findsNothing);
    });

    testWidgets('does not suggest registering an already linked key', (
      tester,
    ) async {
      await pumpNotice(tester, conflict: true);
      expect(find.byType(DivineInfoCard), findsNothing);
    });
  });
}
