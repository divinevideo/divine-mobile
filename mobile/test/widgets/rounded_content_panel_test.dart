import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';

void main() {
  group(RoundedContentPanel, () {
    Future<void> pumpPanel(WidgetTester tester, {required ThemeData theme}) {
      return tester.pumpWidget(
        MaterialApp(
          theme: theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: RoundedContentPanel(child: Text('content')),
          ),
        ),
      );
    }

    Material panelSurface(WidgetTester tester) => tester.widget<Material>(
      find
          .ancestor(of: find.text('content'), matching: find.byType(Material))
          .first,
    );

    testWidgets('rounds the top corners of its content', (tester) async {
      await pumpPanel(tester, theme: VineTheme.theme);

      final clip = tester.widget<ClipRRect>(
        find.ancestor(
          of: find.text('content'),
          matching: find.byType(ClipRRect),
        ),
      );
      expect(
        clip.borderRadius,
        const BorderRadius.vertical(
          top: Radius.circular(VineTheme.shellInnerCornerRadius),
        ),
      );
    });

    testWidgets('paints the darker surface in dark mode', (tester) async {
      await pumpPanel(tester, theme: VineTheme.theme);

      expect(
        panelSurface(tester).color,
        VineTheme.darkColors.surfaceContainerHigh,
      );
    });

    testWidgets('paints the light surface in light mode', (tester) async {
      await pumpPanel(tester, theme: VineTheme.lightTheme);

      expect(
        panelSurface(tester).color,
        VineTheme.lightColors.surfaceContainerHigh,
      );
    });

    testWidgets('gives a list tile a material inside the clipped panel', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: VineTheme.theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RoundedContentPanel(
              child: ListTile(title: const Text('content'), onTap: () {}),
            ),
          ),
        ),
      );

      final clip = tester.element(find.byType(ClipRRect));
      final inkWell = tester.element(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.byType(InkWell),
        ),
      );
      expect(Material.of(inkWell), isNot(same(Material.of(clip))));
    });

    testWidgets('lays the Divine rows inside it out roomily', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: VineTheme.theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                DivineListTile(title: 'Outside', onTap: () {}),
                Expanded(
                  child: RoundedContentPanel(
                    child: DivineListTile(title: 'Inside', onTap: () {}),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(
        find.ancestor(
          of: find.text('Inside'),
          matching: find.byType(DivineListItem),
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: find.text('Outside'),
          matching: find.byType(DivineListItem),
        ),
        findsNothing,
      );
    });

    testWidgets('fills the space the page gives it', (tester) async {
      await pumpPanel(tester, theme: VineTheme.theme);

      final panelSize = tester.getSize(find.byType(RoundedContentPanel));
      final bodySize = tester.getSize(find.byType(Scaffold));
      expect(panelSize.width, bodySize.width);
      expect(panelSize.height, greaterThan(bodySize.height / 2));
    });
  });
}
