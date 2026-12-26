import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/support_tile.dart';

Widget _app(Widget child, {DivineListLayout? layout}) {
  return MaterialApp(
    theme: VineTheme.theme,
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: layout == null
          ? child
          : DivineListStyle(layout: layout, child: child),
    ),
  );
}

void main() {
  group(SupportTile, () {
    group('renders', () {
      testWidgets('a $ListTile outside the settings panel', (tester) async {
        await tester.pumpWidget(
          _app(
            SupportTile(
              icon: DivineIconName.question,
              title: 'FAQ',
              subtitle: 'Common questions',
              onTap: () {},
            ),
          ),
        );

        expect(find.byType(ListTile), findsOneWidget);
        expect(find.byType(DivineListItem), findsNothing);
      });

      testWidgets('a $DivineListItem on the settings panel', (tester) async {
        await tester.pumpWidget(
          _app(
            SupportTile(
              icon: DivineIconName.question,
              title: 'FAQ',
              subtitle: 'Common questions',
              onTap: () {},
            ),
            layout: DivineListLayout.spacious,
          ),
        );

        expect(find.byType(DivineListItem), findsOneWidget);
        expect(find.byType(ListTile), findsNothing);
      });

      testWidgets('a destructive row in the error colour on the panel', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            SupportTile(
              icon: DivineIconName.trash,
              title: 'Delete account',
              subtitle: 'Removes everything',
              destructive: true,
              onTap: () {},
            ),
            layout: DivineListLayout.spacious,
          ),
        );

        final title = tester.widget<Text>(find.text('Delete account'));
        expect(
          title.style?.color,
          equals(VineTheme.darkColors.onErrorContainer),
        );
      });

      testWidgets('a custom trailing widget in place of the caret', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            SupportTile(
              icon: DivineIconName.question,
              title: 'Export logs',
              subtitle: 'Save a copy',
              trailing: const SizedBox(key: Key('progress'), width: 24),
              onTap: () {},
            ),
            layout: DivineListLayout.spacious,
          ),
        );

        expect(find.byKey(const Key('progress')), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon &&
                widget.icon == DivineIconName.caretRight,
          ),
          findsNothing,
        );
      });
    });

    group('interactions', () {
      testWidgets('calls onTap from the panel row', (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          _app(
            SupportTile(
              icon: DivineIconName.question,
              title: 'FAQ',
              subtitle: 'Common questions',
              onTap: () => taps++,
            ),
            layout: DivineListLayout.spacious,
          ),
        );

        await tester.tap(find.text('FAQ'));

        expect(taps, equals(1));
      });
    });
  });
}
