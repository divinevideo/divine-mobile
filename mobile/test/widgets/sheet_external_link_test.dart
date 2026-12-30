// ABOUTME: Tests that a link in a sheet reports a failed launch in place.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/sheet_external_link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../helpers/url_launcher_test_double.dart';

void main() {
  group(SheetExternalLink, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late UrlLauncherPlatform originalPlatform;

    setUp(() => originalPlatform = UrlLauncherPlatform.instance);
    tearDown(() => UrlLauncherPlatform.instance = originalPlatform);

    Future<void> pumpLink(WidgetTester tester) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SheetExternalLink(
            url: 'https://example.com',
            builder: (_, open) =>
                TextButton(onPressed: open, child: const Text('link')),
          ),
        ),
      ),
    );

    testWidgets('opens the link without a notice', (tester) async {
      final launcher = UrlLauncherTestDouble();
      UrlLauncherPlatform.instance = launcher;
      await pumpLink(tester);

      await tester.tap(find.text('link'));
      await tester.pump();

      expect(launcher.launched.single.url, equals('https://example.com'));
      expect(find.text(l10n.profileCouldNotOpenWebsite), findsNothing);
    });

    testWidgets('shows the notice until a later tap opens the link', (
      tester,
    ) async {
      UrlLauncherPlatform.instance = UrlLauncherTestDouble(
        launchError: PlatformException(code: 'ACTIVITY_NOT_FOUND'),
      );
      await pumpLink(tester);

      await tester.tap(find.text('link'));
      await tester.pump();
      expect(find.text(l10n.profileCouldNotOpenWebsite), findsOneWidget);

      UrlLauncherPlatform.instance = UrlLauncherTestDouble();
      await tester.tap(find.text('link'));
      await tester.pump();
      expect(find.text(l10n.profileCouldNotOpenWebsite), findsNothing);
    });
  });
}
