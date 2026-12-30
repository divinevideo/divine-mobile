// ABOUTME: Tests for the view that confirms blocking someone.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile/more_sheet/block_confirmation_view.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../../helpers/scroll.dart';
import '../../../helpers/url_launcher_test_double.dart';

void main() {
  group(BlockConfirmationView, () {
    testWidgets('says so when no app can open the safety page', (tester) async {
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
              child: BlockConfirmationView(
                displayName: 'Alice',
                onCancel: () {},
                onConfirm: () {},
              ),
            ),
          ),
        ),
      );

      final learnMore = find.text(l10n.profileLearnMore);
      await scrollUntilTappable(tester, learnMore, 200);
      await tester.tap(learnMore);
      await tester.pump();

      expect(find.text(l10n.profileCouldNotOpenWebsite), findsOneWidget);
    });
  });
}
