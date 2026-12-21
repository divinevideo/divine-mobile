// ABOUTME: Tests how the desktop layout writes keyboard shortcuts: with the
// ABOUTME: symbols of a Mac, and with names on Windows and Linux

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/ui/desktop/desktop_key_cap.dart';

import '../../helpers/test_provider_overrides.dart';

void main() {
  Future<void> pumpCap(WidgetTester tester, SingleActivator shortcut) =>
      tester.pumpWidget(
        testMaterialApp(
          home: Center(child: DesktopKeyCap(shortcut: shortcut)),
        ),
      );

  group(DesktopKeyCap, () {
    testWidgets('uses the symbols of a Mac', (tester) async {
      await pumpCap(
        tester,
        const SingleActivator(LogicalKeyboardKey.keyR, shift: true),
      );
      expect(find.text('⇧R'), findsOneWidget);

      await pumpCap(tester, commandShortcut(LogicalKeyboardKey.keyC));
      expect(find.text('⌘C'), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('names the modifiers on Windows', (tester) async {
      await pumpCap(
        tester,
        const SingleActivator(LogicalKeyboardKey.keyR, shift: true),
      );
      expect(find.text('Shift+R'), findsOneWidget);

      await pumpCap(tester, commandShortcut(LogicalKeyboardKey.keyC));
      expect(find.text('Ctrl+C'), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

    testWidgets('names Escape and draws the arrows', (tester) async {
      await pumpCap(tester, const SingleActivator(LogicalKeyboardKey.escape));
      expect(find.text('Esc'), findsOneWidget);

      await pumpCap(tester, const SingleActivator(LogicalKeyboardKey.arrowUp));
      expect(find.text('↑'), findsOneWidget);
    });

    testWidgets('is hidden from screen readers', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpCap(tester, const SingleActivator(LogicalKeyboardKey.keyL));

      expect(find.text('L'), findsOneWidget);
      expect(find.bySemanticsLabel('L'), findsNothing);
      semantics.dispose();
    });
  });
}
