// ABOUTME: Tests the desktop layout's menu: where it opens, choosing with the
// ABOUTME: mouse and the keyboard, and closing without choosing

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/ui/desktop/desktop_key_cap.dart';
import 'package:openvine/ui/desktop/desktop_menu.dart';

import '../../helpers/test_provider_overrides.dart';

void main() {
  group(DesktopMenuAnchor, () {
    late MenuController controller;
    late List<String> chosen;
    late FocusNode focusBehind;

    setUp(() {
      controller = MenuController();
      chosen = [];
      focusBehind = FocusNode();
    });

    tearDown(() => focusBehind.dispose());

    Future<void> pumpMenu(WidgetTester tester) => tester.pumpWidget(
      testMaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: Focus(
            focusNode: focusBehind,
            child: DesktopMenuAnchor(
              controller: controller,
              entriesBuilder: (_) => [
                DesktopMenuItem(
                  label: 'Like',
                  shortcut: const SingleActivator(LogicalKeyboardKey.keyL),
                  onSelected: () => chosen.add('like'),
                ),
                const DesktopMenuDivider(),
                DesktopMenuItem(
                  label: 'Report',
                  isDestructive: true,
                  isSelected: true,
                  semanticIdentifier: 'menu_report',
                  onSelected: () => chosen.add('report'),
                ),
              ],
              child: const SizedBox(
                key: ValueKey('anchor'),
                width: 200,
                height: 40,
              ),
            ),
          ),
        ),
      ),
    );

    testWidgets('opens under its anchor', (tester) async {
      await pumpMenu(tester);
      expect(find.text('Like'), findsNothing);

      controller.open();
      await tester.pump();

      expect(find.text('Like'), findsOneWidget);
      expect(find.widgetWithText(DesktopKeyCap, 'L'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Like')).dy,
        greaterThan(
          tester.getBottomLeft(find.byKey(const ValueKey('anchor'))).dy,
        ),
      );
    });

    testWidgets('opened near a corner, stays inside the window', (
      tester,
    ) async {
      await pumpMenu(tester);

      controller.open(position: const Offset(795, 595));
      await tester.pump();

      final report = tester.getRect(
        find.bySemanticsIdentifier('menu_report'),
      );
      expect(report.right, lessThanOrEqualTo(800));
      expect(report.bottom, lessThanOrEqualTo(600));
    });

    testWidgets('a click chooses and closes', (tester) async {
      await pumpMenu(tester);
      controller.open();
      await tester.pump();

      await tester.tap(find.text('Report'));
      await tester.pump();

      expect(chosen, equals(['report']));
      expect(controller.isOpen, isFalse);
    });

    testWidgets('the arrows and Return choose, and focus goes back', (
      tester,
    ) async {
      await pumpMenu(tester);
      focusBehind.requestFocus();
      await tester.pump();
      controller.open();
      await tester.pump();
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(chosen, equals(['report']));
      expect(controller.isOpen, isFalse);
      expect(focusBehind.hasPrimaryFocus, isTrue);
    });

    testWidgets('Esc and a click outside close it without choosing', (
      tester,
    ) async {
      await pumpMenu(tester);
      controller.open();
      await tester.pump();
      await tester.pump();
      expect(controller.isOpen, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(controller.isOpen, isFalse);

      controller.open();
      await tester.pump();
      await tester.tapAt(const Offset(700, 500));
      await tester.pump();

      expect(controller.isOpen, isFalse);
      expect(chosen, isEmpty);
    });

    testWidgets('names its items for screen readers', (tester) async {
      await pumpMenu(tester);
      controller.open();
      await tester.pump();

      final report = tester.getSemantics(
        find.bySemanticsIdentifier('menu_report'),
      );
      expect(report.label, equals('Report'));
      expect(report.flagsCollection.isSelected.toBoolOrNull(), isTrue);
    });
  });
}
