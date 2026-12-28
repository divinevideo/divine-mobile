// ABOUTME: Tests for VideoEditorSliderRow: a slider with its name in front and
// ABOUTME: its value behind, what it announces, and how stacked rows line up.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/video_editor_slider_row.dart';

void main() {
  group(VideoEditorSliderRow, () {
    late List<double> changes;

    setUp(() => changes = []);

    Widget buildWidget(List<Widget> rows) {
      return MaterialApp(
        theme: VineTheme.theme,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: Column(mainAxisSize: MainAxisSize.min, children: rows),
            ),
          ),
        ),
      );
    }

    VideoEditorSliderRow row({
      String label = 'Strength',
      String? semanticLabel,
      String Function(double value)? semanticValue,
      double value = 0.4,
    }) => VideoEditorSliderRow(
      label: label,
      semanticLabel: semanticLabel,
      semanticValue: semanticValue,
      value: value,
      valueLabel: (value) => '${(value * 100).round()}',
      onChanged: changes.add,
    );

    Finder slider(String label) => find.byWidgetPredicate(
      (widget) => widget is DivineSlider && widget.semanticLabel == label,
    );

    group('renders', () {
      testWidgets('its slider next to a short name when it is alone', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget([
            row(),
            VideoEditorSliderRow(
              label: 'Alone',
              value: 0.4,
              valueLabel: (_) => '',
              isAlone: true,
              onChanged: changes.add,
            ),
          ]),
        );

        expect(
          tester.getTopLeft(slider('Alone')).dx,
          lessThan(tester.getTopLeft(slider('Strength')).dx),
        );
      });

      testWidgets('the name, the slider and the value on one line', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget([row()]));

        final name = tester.getCenter(find.text('Strength'));
        final track = tester.getCenter(slider('Strength'));
        final value = tester.getCenter(find.text('40'));
        expect(name.dx, lessThan(track.dx));
        expect(track.dx, lessThan(value.dx));
        expect(name.dy, moreOrLessEquals(value.dy, epsilon: 1));
        expect(
          tester.getSize(find.byType(VideoEditorSliderRow)).height,
          greaterThanOrEqualTo(48),
        );
        final divineSlider = tester.widget<DivineSlider>(slider('Strength'));
        expect(divineSlider.showDivisionMarks, isFalse);
      });

      testWidgets('lines up the sliders of rows with names of any length', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget([
            row(label: 'Curve'),
            row(label: 'Letter spacing'),
          ]),
        );

        expect(
          tester.getTopLeft(slider('Curve')).dx,
          tester.getTopLeft(slider('Letter spacing')).dx,
        );
      });

      testWidgets('wraps a long name instead of cutting it off', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget([row(label: 'A name far longer than its column')]),
        );

        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.text('A name far longer than its column')).height,
          greaterThan(
            tester.getSize(find.text('40')).height,
          ),
        );
      });
    });

    group('interactions', () {
      testWidgets('reports where the slider is moved to', (tester) async {
        await tester.pumpWidget(buildWidget([row()]));

        final track = tester.getRect(slider('Strength'));
        await tester.tapAt(Offset(track.right - 8, track.center.dy));

        expect(changes, isNotEmpty);
        expect(changes.last, greaterThan(0.9));
      });
    });

    group('accessibility', () {
      testWidgets('reads the full name and the value once', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          buildWidget([
            row(
              semanticLabel: 'Shadow strength',
              semanticValue: (value) => '${(value * 100).round()} percent',
            ),
          ]),
        );

        expect(find.bySemanticsLabel('Shadow strength'), findsOneWidget);
        expect(
          tester.getSemantics(find.bySemanticsLabel('Shadow strength')).value,
          '40 percent',
        );
        // The visible name and value are not read on their own.
        expect(find.bySemanticsLabel('Strength'), findsNothing);
        expect(find.bySemanticsLabel('40'), findsNothing);
        handle.dispose();
      });
    });
  });
}
