import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';

void main() {
  group(SettingsSearchTarget, () {
    testWidgets(
      'reveals a below-viewport control without invoking its callback',
      (tester) async {
        var activated = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SettingsSearchDestination(
                setting: 'target',
                child: SettingsSearchList(
                  children: [
                    const SizedBox(height: 1600),
                    SettingsSearchTarget(
                      id: 'target',
                      child: DivineSwitchTile(
                        title: lookupAppLocalizations(const Locale('en'))
                            .generalSettingsHoldToRecord,
                        value: false,
                        onChanged: (_) => activated = true,
                      ),
                    ),
                    const SizedBox(height: 800),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final target = find.byType(DivineSwitchTile);
        expect(tester.getRect(target).top, greaterThanOrEqualTo(0));
        expect(
          tester.getRect(target).bottom,
          lessThanOrEqualTo(tester.view.physicalSize.height),
        );
        expect(activated, isFalse);
      },
    );
  });
}
