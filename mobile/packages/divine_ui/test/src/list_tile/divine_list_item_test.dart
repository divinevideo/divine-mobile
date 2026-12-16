import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {DivineListLayout? layout}) {
  final body = SizedBox(width: 360, child: child);
  return MaterialApp(
    theme: VineTheme.theme,
    home: Scaffold(
      body: Center(
        child: layout == null
            ? body
            : DivineListStyle(layout: layout, child: body),
      ),
    ),
  );
}

void main() {
  group(DivineListStyle, () {
    testWidgets('defaults to the compact layout without an ancestor', (
      tester,
    ) async {
      late DivineListLayout layout;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) {
              layout = DivineListStyle.layoutOf(context);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(layout, equals(DivineListLayout.compact));
    });

    testWidgets('notifies dependents only when the layout changes', (
      tester,
    ) async {
      const child = SizedBox();
      const spacious = DivineListStyle(
        layout: DivineListLayout.spacious,
        child: child,
      );

      expect(
        spacious.updateShouldNotify(
          const DivineListStyle(layout: DivineListLayout.compact, child: child),
        ),
        isTrue,
      );
      expect(
        spacious.updateShouldNotify(
          const DivineListStyle(
            layout: DivineListLayout.spacious,
            child: child,
          ),
        ),
        isFalse,
      );
    });
  });

  group(DivineListItem, () {
    testWidgets('aligns the leading icon with the title, not the row', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const DivineListItem(
            title: 'Comments',
            subtitle:
                'When someone comments on your videos, replies to one of '
                'your comments, or mentions you in a thread',
            leading: DivineIcon(icon: DivineIconName.chat),
            trailing: DivineIcon(icon: DivineIconName.caretRight),
          ),
        ),
      );

      final row = tester.getRect(find.byType(DivineListItem));
      final title = tester.getRect(find.text('Comments'));
      final leading = tester.getRect(find.byType(DivineIcon).first);
      final trailing = tester.getRect(find.byType(DivineIcon).last);

      expect(leading.center.dy, moreOrLessEquals(title.center.dy));
      expect(
        trailing.bottom,
        moreOrLessEquals(row.bottom - DivineListItem.padding.bottom),
      );
      expect(title.left - leading.right, equals(DivineListItem.gap));
    });

    testWidgets('calls onTap when tapped', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _app(DivineListItem(title: 'Mark all as read', onTap: () => taps++)),
      );

      await tester.tap(find.text('Mark all as read'));

      expect(taps, equals(1));
    });

    testWidgets('is announced as a button only when it can be tapped', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              DivineListItem(title: 'Notifications', onTap: () {}),
              const DivineListItem(title: 'Version'),
            ],
          ),
        ),
      );

      expect(
        tester.getSemantics(find.text('Notifications')),
        isSemantics(
          label: 'Notifications',
          isButton: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('Version')),
        isSemantics(label: 'Version', isButton: false, hasTapAction: false),
      );
    });

    testWidgets('dims, ignores taps and says so when disabled', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _app(
          DivineListItem(
            title: 'Subtitle language',
            enabled: false,
            onTap: () => taps++,
          ),
        ),
      );

      await tester.tap(find.text('Subtitle language'));

      expect(taps, isZero);
      expect(
        tester.getSemantics(find.text('Subtitle language')),
        isSemantics(
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      expect(
        tester
            .widget<Opacity>(
              find.ancestor(
                of: find.text('Subtitle language'),
                matching: find.byType(Opacity),
              ),
            )
            .opacity,
        equals(DivineListItem.disabledOpacity),
      );
    });

    testWidgets('draws no divider when showDivider is false', (tester) async {
      await tester.pumpWidget(
        _app(const DivineListItem(title: 'Cash App', showDivider: false)),
      );

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(DivineListItem),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((box.decoration as BoxDecoration).border, isNull);
    });

    testWidgets('paints the title in titleColor', (tester) async {
      await tester.pumpWidget(
        _app(const DivineListItem(title: 'Delete', titleColor: Colors.red)),
      );

      final text = tester.widget<Text>(find.text('Delete'));
      expect(text.style?.color, equals(Colors.red));
    });
  });

  group('spacious layout', () {
    testWidgets('$DivineListTile renders a $DivineListItem', (tester) async {
      await tester.pumpWidget(
        _app(
          DivineListTile(
            title: 'Notifications',
            subtitle: 'Choose what you get pinged about',
            icon: DivineIconName.bellSimple,
            onTap: () {},
          ),
          layout: DivineListLayout.spacious,
        ),
      );

      expect(find.byType(DivineListItem), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
      expect(find.byType(DivineIcon), findsNWidgets(2));
    });

    testWidgets('$DivineListTile keeps its semantic identifier', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          DivineListTile(
            title: 'Notifications',
            semanticIdentifier: 'notifications_tile',
            trailingIcon: null,
            onTap: () {},
          ),
          layout: DivineListLayout.spacious,
        ),
      );

      expect(find.bySemanticsIdentifier('notifications_tile'), findsOneWidget);
      expect(find.byType(DivineIcon), findsNothing);
    });

    testWidgets('$DivineSwitchTile toggles from the row', (tester) async {
      bool? toggled;
      await tester.pumpWidget(
        _app(
          DivineSwitchTile(
            title: 'Comments',
            leadingIcon: DivineIconName.chat,
            value: false,
            onChanged: (value) => toggled = value,
          ),
          layout: DivineListLayout.spacious,
        ),
      );

      expect(find.byType(DivineListItem), findsOneWidget);
      await tester.tap(find.text('Comments'));

      expect(toggled, isTrue);
    });

    testWidgets('$DivineSwitchTile dims when disabled', (tester) async {
      await tester.pumpWidget(
        _app(
          const DivineSwitchTile(
            title: 'Comments',
            value: false,
            onChanged: null,
          ),
          layout: DivineListLayout.spacious,
        ),
      );

      final opacity = tester.widget<Opacity>(find.byType(Opacity).first);
      expect(opacity.opacity, equals(DivineSwitchTile.disabledOpacity));
    });

    testWidgets('$DivineSwitchTile keeps a custom leading widget', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          DivineSwitchTile(
            title: 'Comments',
            leading: const SizedBox(key: Key('leading'), width: 24),
            value: true,
            onChanged: (_) {},
          ),
          layout: DivineListLayout.spacious,
        ),
      );

      expect(find.byKey(const Key('leading')), findsOneWidget);
    });

    testWidgets('$DivineCheckboxTile toggles from the row', (tester) async {
      bool? checked;
      await tester.pumpWidget(
        _app(
          DivineCheckboxTile(
            title: 'I confirm I am 18 years or older',
            subtitle: 'Required to view adult content',
            value: true,
            onChanged: (value) => checked = value,
          ),
          layout: DivineListLayout.spacious,
        ),
      );

      expect(find.byType(DivineListItem), findsOneWidget);
      await tester.tap(find.text('I confirm I am 18 years or older'));

      expect(checked, isFalse);
    });

    for (final value in [true, false]) {
      testWidgets('$DivineCheckboxTile reads as checked: $value', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(
            DivineCheckboxTile(
              title: 'I confirm I am 18 years or older',
              value: value,
              onChanged: (_) {},
            ),
            layout: DivineListLayout.spacious,
          ),
        );

        expect(
          tester.getSemantics(find.text('I confirm I am 18 years or older')),
          isSemantics(hasCheckedState: true, isChecked: value),
        );
      });
    }

    testWidgets('$DivineCheckboxTile dims when disabled', (tester) async {
      await tester.pumpWidget(
        _app(
          const DivineCheckboxTile(
            title: 'I confirm I am 18 years or older',
            value: false,
            onChanged: null,
          ),
          layout: DivineListLayout.spacious,
        ),
      );

      final opacity = tester.widget<Opacity>(find.byType(Opacity).first);
      expect(opacity.opacity, equals(DivineCheckboxTile.disabledOpacity));
    });

    testWidgets('$DivineSelectableRow ticks only the selected row', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              DivineSelectableRow(
                title: 'English',
                leadingIcon: DivineIconName.globe,
                isSelected: true,
                onTap: () {},
              ),
              DivineSelectableRow(
                title: 'Español',
                isSelected: false,
                onTap: () {},
              ),
            ],
          ),
          layout: DivineListLayout.spacious,
        ),
      );

      expect(find.byType(DivineListItem), findsNWidgets(2));
      final check = find.byWidgetPredicate(
        (widget) => widget is DivineIcon && widget.icon == DivineIconName.check,
      );
      expect(check, findsOneWidget);
      // The tick is silent, so the row itself has to say it is the choice.
      expect(
        tester.getSemantics(find.text('English')),
        isSemantics(hasSelectedState: true, isSelected: true, isButton: true),
      );
      expect(
        tester.getSemantics(find.text('Español')),
        isSemantics(hasSelectedState: true, isSelected: false),
      );
    });

    testWidgets('$DivineSectionHeader shows the label as written', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DivineSectionHeader('Blockierte Nutzer'),
              DivineSectionHeader('Creator tools'),
            ],
          ),
          layout: DivineListLayout.spacious,
        ),
      );

      // Changing case is up to the copy: German nouns keep their capitals.
      expect(find.text('Blockierte Nutzer'), findsOneWidget);
      expect(find.text('Creator tools'), findsOneWidget);
      // The divider under the label spans the row, not just the copy.
      expect(
        tester.getSize(find.byType(DivineSectionHeader).first).width,
        equals(360),
      );
    });

    testWidgets('$DivineSectionHeader keeps a caller horizontal inset', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const DivineSectionHeader(
            '123',
            padding: EdgeInsets.symmetric(horizontal: 4),
          ),
          layout: DivineListLayout.spacious,
        ),
      );

      final padding = tester.widget<Padding>(
        find.ancestor(of: find.text('123'), matching: find.byType(Padding)),
      );
      expect(
        padding.padding,
        equals(
          EdgeInsets.fromLTRB(
            4,
            DivineSectionHeader.spaciousPadding.top,
            4,
            DivineSectionHeader.spaciousPadding.bottom,
          ),
        ),
      );
    });
  });
}
