// ABOUTME: Tests the desktop layout's tooltip: when it shows, what it says and
// ABOUTME: where it stands against its control

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/ui/desktop/desktop_key_cap.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/ui/desktop/desktop_tooltip.dart';

import '../../helpers/test_provider_overrides.dart';

void main() {
  group(DesktopTooltip, () {
    Future<void> pumpTooltip(
      WidgetTester tester, {
      bool isDesktop = true,
      DesktopTooltipSide side = DesktopTooltipSide.end,
    }) => tester.pumpWidget(
      testMaterialApp(
        home: DesktopLayoutScope(
          isActive: isDesktop,
          child: Center(
            child: DesktopTooltip(
              label: 'Like',
              shortcut: const SingleActivator(LogicalKeyboardKey.keyL),
              side: side,
              child: const ColoredBox(
                key: ValueKey('control'),
                color: VineTheme.vineGreen,
                child: SizedBox.square(dimension: 48),
              ),
            ),
          ),
        ),
      ),
    );

    Future<void> hover(WidgetTester tester) async {
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await tester.pump();
      await mouse.moveTo(
        tester.getCenter(find.byKey(const ValueKey('control'))),
      );
      await tester.pump(DesktopTooltip.waitDuration);
      await tester.pumpAndSettle();
    }

    testWidgets('shows the name and its key once the pointer rests on it', (
      tester,
    ) async {
      await pumpTooltip(tester);
      expect(find.text('Like'), findsNothing);

      await hover(tester);

      expect(find.text('Like'), findsOneWidget);
      expect(find.widgetWithText(DesktopKeyCap, 'L'), findsOneWidget);
      final control = tester.getRect(find.byKey(const ValueKey('control')));
      expect(
        tester.getRect(find.text('Like')).left,
        greaterThanOrEqualTo(control.right + DesktopTooltip.gap),
      );
    });

    testWidgets('never shows outside the desktop layout', (tester) async {
      await pumpTooltip(tester, isDesktop: false);

      await hover(tester);

      expect(find.byType(Tooltip), findsNothing);
      expect(find.text('Like'), findsNothing);
    });

    testWidgets('leaves a long press to its control', (tester) async {
      await pumpTooltip(tester);

      await tester.longPress(find.byKey(const ValueKey('control')));
      await tester.pumpAndSettle();

      expect(find.text('Like'), findsNothing);
    });

    group('tooltipOffset', () {
      Offset offsetFor(
        DesktopTooltipSide side, {
        Offset target = const Offset(400, 300),
        bool isRtl = false,
      }) => DesktopTooltip.tooltipOffset(
        TooltipPositionContext(
          target: target,
          targetSize: const Size.square(48),
          tooltipSize: const Size(80, 28),
          verticalOffset: 0,
          preferBelow: false,
          overlaySize: const Size(800, 600),
        ),
        side: side,
        isRtl: isRtl,
      );

      test('stands past each side, centered on the control', () {
        expect(offsetFor(DesktopTooltipSide.end), const Offset(436, 286));
        expect(offsetFor(DesktopTooltipSide.start), const Offset(284, 286));
        expect(offsetFor(DesktopTooltipSide.below), const Offset(360, 336));
      });

      test('mirrors in a right-to-left language', () {
        expect(
          offsetFor(DesktopTooltipSide.end, isRtl: true),
          equals(offsetFor(DesktopTooltipSide.start)),
        );
      });

      test('never leaves the window', () {
        expect(
          offsetFor(DesktopTooltipSide.end, target: const Offset(780, 590)),
          const Offset(720, 572),
        );
        expect(
          offsetFor(DesktopTooltipSide.below, target: const Offset(10, 300)).dx,
          equals(0),
        );
      });
    });
  });
}
