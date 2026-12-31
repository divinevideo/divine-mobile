// ABOUTME: Tests for the card of an encrypted file message Divine has no way
// ABOUTME: to open: which icon, title and line it shows, and that it fits.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/file_message_card.dart';

import '../../../../helpers/test_provider_overrides.dart';

void main() {
  group(FileMessageCard, () {
    const locale = Locale('de');
    final l10n = lookupAppLocalizations(locale);

    Widget card({required bool isPhoto, double width = 400}) => testMaterialApp(
      locale: locale,
      home: Scaffold(
        body: SizedBox(
          width: width,
          child: FileMessageCard(isPhoto: isPhoto, isOnSentFill: false),
        ),
      ),
    );

    for (final (name, isPhoto, icon, title) in [
      ('photo', true, DivineIconName.image, l10n.inboxFileMessagePhoto),
      ('file', false, DivineIconName.file, l10n.inboxFileMessageFile),
    ]) {
      testWidgets('renders a $name in the language of the app', (tester) async {
        await tester.pumpWidget(card(isPhoto: isPhoto));
        await tester.pump();

        expect(
          tester.widget<DivineIcon>(find.byType(DivineIcon)).icon,
          equals(icon),
        );
        expect(find.text(title), findsOne);
        expect(find.text(l10n.inboxFileMessageUnopenable), findsOne);
      });
    }

    testWidgets('wraps its text on a narrow screen with large text', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(card(isPhoto: true, width: 240));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });
}
