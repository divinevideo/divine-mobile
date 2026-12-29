// ABOUTME: Tests for one count with its label in a profile's stats row.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile/profile_stats_row_widget.dart';

void main() {
  group(ProfileStatColumn, () {
    Future<void> pumpColumn(WidgetTester tester, {VoidCallback? onTap}) {
      return tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          home: Scaffold(
            body: ProfileStatColumn(
              count: 12,
              label: 'Followers',
              isLoading: false,
              onTap: onTap,
            ),
          ),
        ),
      );
    }

    testWidgets('announces a count that opens a list as a button', (
      tester,
    ) async {
      await pumpColumn(tester, onTap: () {});

      expect(
        tester.getSemantics(find.text('Followers')),
        isSemantics(
          label: '12\nFollowers',
          isButton: true,
          hasTapAction: true,
        ),
      );
    });

    testWidgets('announces a count that opens nothing as plain text', (
      tester,
    ) async {
      await pumpColumn(tester);

      expect(
        tester.getSemantics(find.text('Followers')),
        isSemantics(isButton: false, hasTapAction: false),
      );
    });
  });
}
