// ABOUTME: Tests for a profile's bio and the control that expands it.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile/profile_about_text.dart';

import '../../helpers/test_provider_overrides.dart';

void main() {
  group(ProfileAboutText, () {
    testWidgets('announces show more and show less as buttons, apart from the '
        'bio', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        testMaterialApp(
          theme: VineTheme.theme,
          home: Scaffold(
            body: Semantics(
              container: true,
              child: ProfileAboutText(
                about: List.generate(12, (line) => 'Line $line').join('\n'),
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getSemantics(find.text(l10n.profileShowMore)),
        isSemantics(
          label: l10n.profileShowMore,
          isButton: true,
          hasTapAction: true,
        ),
      );

      await tester.tap(find.text(l10n.profileShowMore));
      await tester.pump();

      expect(
        tester.getSemantics(find.text(l10n.profileShowLess)),
        isSemantics(
          label: l10n.profileShowLess,
          isButton: true,
          hasTapAction: true,
        ),
      );
    });
  });
}
