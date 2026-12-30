// ABOUTME: Tests for the view that confirms unblocking someone.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile/more_sheet/unblock_confirmation_view.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../../helpers/url_launcher_test_double.dart';

void main() {
  group(UnblockConfirmationView, () {
    testWidgets('announces the safety address as a link of its own', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Semantics(
                container: true,
                child: UnblockConfirmationView(
                  displayName: 'Alice',
                  onCancel: () {},
                  onConfirm: () {},
                ),
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getSemantics(find.textContaining('divine.video/safety')),
        isSemantics(
          label: '${l10n.profileLearnMoreAt}divine.video/safety',
          isLink: true,
          hasTapAction: true,
        ),
      );
    });

    testWidgets('says so when no app can open the safety address', (
      tester,
    ) async {
      final originalPlatform = UrlLauncherPlatform.instance;
      addTearDown(() => UrlLauncherPlatform.instance = originalPlatform);
      UrlLauncherPlatform.instance = UrlLauncherTestDouble(
        launchError: PlatformException(code: 'ACTIVITY_NOT_FOUND'),
      );
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: UnblockConfirmationView(
                displayName: 'Alice',
                onCancel: () {},
                onConfirm: () {},
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.textContaining('divine.video/safety'));
      await tester.pump();

      expect(find.text(l10n.profileCouldNotOpenWebsite), findsOneWidget);
    });
  });
}
