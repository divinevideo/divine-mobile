// ABOUTME: Tests for SeriesTapTarget: taps, keyboard focus and activation, and
// ABOUTME: the focus ring that shows only while the keyboard holds the focus.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/series/series_tap_target.dart';

void main() {
  group(SeriesTapTarget, () {
    Widget buildSubject({VoidCallback? onTap}) => MaterialApp(
      theme: VineTheme.theme,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Center(
          child: SeriesTapTarget(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: const SizedBox(width: 120, height: 48, child: Text('Card')),
          ),
        ),
      ),
    );

    /// The ring the target draws while focused, if any.
    Finder focusRing() => find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.position == DecorationPosition.foreground &&
          (widget.decoration as BoxDecoration).border != null,
    );

    /// Shows focus the way a hardware keyboard does, for this test only.
    void useKeyboardHighlight(WidgetTester tester) {
      final focusManager = tester.binding.focusManager;
      final previous = focusManager.highlightStrategy;
      focusManager.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
      addTearDown(() => focusManager.highlightStrategy = previous);
    }

    group('interactions', () {
      testWidgets('calls onTap when tapped, without a focus ring', (
        tester,
      ) async {
        var taps = 0;
        await tester.pumpWidget(buildSubject(onTap: () => taps++));

        await tester.tap(find.text('Card'));
        await tester.pump();

        expect(taps, equals(1));
        expect(focusRing(), findsNothing);
      });

      testWidgets('takes keyboard focus with a ring and activates on Enter', (
        tester,
      ) async {
        useKeyboardHighlight(tester);
        var taps = 0;
        await tester.pumpWidget(buildSubject(onTap: () => taps++));
        expect(focusRing(), findsNothing);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();

        expect(focusRing(), findsOneWidget);
        final ring =
            tester.widget<DecoratedBox>(focusRing()).decoration
                as BoxDecoration;
        expect(
          ring.border,
          equals(
            Border.all(
              color: VineTheme.darkColors.accentBrand,
              width: SeriesTapTarget.focusRingWidth,
            ),
          ),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();

        expect(taps, equals(1));
      });

      testWidgets('takes no keyboard focus without onTap', (tester) async {
        useKeyboardHighlight(tester);
        await tester.pumpWidget(buildSubject());

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();

        expect(focusRing(), findsNothing);
      });
    });
  });
}
