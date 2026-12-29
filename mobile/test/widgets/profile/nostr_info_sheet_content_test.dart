// ABOUTME: Tests for the sheet that explains Nostr in a profile.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile/nostr_info_sheet_content.dart';

void main() {
  group(NostrInfoSheetContent, () {
    testWidgets('announces the learn-more address as a link of its own', (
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
                child: NostrInfoSheetContent(onDismiss: () {}),
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getSemantics(
          find.textContaining('divine.video/about', findRichText: true),
        ),
        isSemantics(
          label: '${l10n.nostrInfoLearnMoreAt}divine.video/about',
          isLink: true,
          hasTapAction: true,
        ),
      );
    });
  });
}
