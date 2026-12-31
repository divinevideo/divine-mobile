// ABOUTME: Tests for the card of an encrypted file message Divine has no way
// ABOUTME: to open: which icon, title and line it shows.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/file_message_card.dart';

import '../../../../helpers/test_provider_overrides.dart';

void main() {
  group(FileMessageCard, () {
    for (final (name, isPhoto, icon) in [
      ('photo', true, DivineIconName.image),
      ('file', false, DivineIconName.file),
    ]) {
      group('renders a $name', () {
        for (final locale in const [Locale('en'), Locale('de')]) {
          testWidgets('in $locale', (tester) async {
            final l10n = lookupAppLocalizations(locale);
            await tester.pumpWidget(
              testMaterialApp(
                locale: locale,
                home: Scaffold(
                  body: FileMessageCard(isPhoto: isPhoto, isOnSentFill: false),
                ),
              ),
            );
            await tester.pump();

            expect(
              tester.widget<DivineIcon>(find.byType(DivineIcon)).icon,
              equals(icon),
            );
            expect(
              find.text(
                isPhoto
                    ? l10n.inboxFileMessagePhoto
                    : l10n.inboxFileMessageFile,
              ),
              findsOne,
            );
            expect(find.text(l10n.inboxFileMessageUnopenable), findsOne);
          });
        }
      });
    }
  });
}
