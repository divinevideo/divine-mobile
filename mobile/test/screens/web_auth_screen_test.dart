// ABOUTME: Tests for signing in on the web with a browser extension.

import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/screens/web_auth_screen.dart';
import 'package:openvine/services/web_auth_service.dart';

class _MockWebAuthService extends Mock implements WebAuthService {}

void main() {
  group(WebAuthScreen, () {
    testWidgets('announces the extension card as a button, disabled while it '
        'signs in', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final webAuth = _MockWebAuthService();
      when(() => webAuth.isNip07Available).thenReturn(true);
      when(() => webAuth.isAuthenticated).thenReturn(false);
      when(webAuth.checkExistingSession).thenAnswer((_) async {});
      when(
        () => webAuth.getMethodDisplayName(WebAuthMethod.nip07),
      ).thenReturn('Extension');
      when(
        webAuth.authenticateWithNip07,
      ).thenAnswer((_) => Completer<WebAuthResult>().future);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [webAuthServiceProvider.overrideWithValue(webAuth)],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: VineTheme.theme,
            home: const WebAuthScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      final card = find.text(l10n.webAuthBrowserExtension);
      await tester.ensureVisible(card);
      await tester.pump();
      expect(
        tester.getSemantics(card),
        isSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );

      await tester.tap(card);
      await tester.pump();

      expect(
        tester.getSemantics(card),
        isSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      expect(
        find.semantics.byPredicate(
          (node) => node.role == SemanticsRole.loadingSpinner,
        ),
        findsNothing,
      );
    });
  });
}
