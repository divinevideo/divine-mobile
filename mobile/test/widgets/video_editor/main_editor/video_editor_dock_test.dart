// ABOUTME: Tests how close VideoEditorDock comes to the foot of the screen and
// ABOUTME: how its buttons dim.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_dock.dart';

void main() {
  group(VideoEditorDockButton, () {
    Widget button({required bool isEnabled, bool reduceMotion = false}) =>
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: IconTheme(
              data: const IconThemeData(color: VineTheme.whiteText),
              child: Material(
                child: VideoEditorDockButton(
                  label: 'Split',
                  icon: .scissors,
                  onTap: isEnabled ? () {} : null,
                ),
              ),
            ),
          ),
        );

    double opacity(WidgetTester tester) => tester
        .widget<FadeTransition>(
          find.descendant(
            of: find.byType(VideoEditorDockButton),
            matching: find.byType(FadeTransition),
          ),
        )
        .opacity
        .value;

    testWidgets('dims softly as it is switched off', (tester) async {
      await tester.pumpWidget(button(isEnabled: true));
      expect(opacity(tester), 1);

      await tester.pumpWidget(button(isEnabled: false));
      await tester.pump(const Duration(milliseconds: 60));
      final halfway = opacity(tester);
      await tester.pump(const Duration(milliseconds: 60));
      final dimmed = opacity(tester);

      expect(halfway, inExclusiveRange(dimmed, 1));
      expect(dimmed, lessThan(0.5));
      await tester.pump(const Duration(seconds: 1));
      expect(opacity(tester), dimmed);
    });

    testWidgets('dims at once with reduced motion', (tester) async {
      await tester.pumpWidget(button(isEnabled: true, reduceMotion: true));
      await tester.pumpWidget(button(isEnabled: false, reduceMotion: true));
      await tester.pump();

      expect(opacity(tester), lessThan(0.5));
    });
  });

  group('$VideoEditorDock.bottomInsetOf', () {
    for (final (name, system, kept) in [
      ('nothing without a space of the system', 0.0, 0.0),
      ('nothing over the swipe area of Android', 24.0, 0.0),
      ('the indicator clear on an iPhone', 34.0, 10.0),
      ('the navigation buttons of Android clear', 48.0, 40.0),
    ]) {
      testWidgets('keeps $name', (tester) async {
        late double inset;
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(viewPadding: .only(bottom: system)),
            child: Builder(
              builder: (context) {
                inset = VideoEditorDock.bottomInsetOf(context);
                return const SizedBox();
              },
            ),
          ),
        );

        expect(inset, kept);
      });
    }
  });
}
