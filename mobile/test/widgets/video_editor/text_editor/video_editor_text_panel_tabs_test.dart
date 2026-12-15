// ABOUTME: Tests for VideoEditorTextPanelTabs: the tabs at the top of a text
// ABOUTME: editor panel, their dot, what they report and what they announce.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_editor_text_panel_tabs.dart';

import '../../../helpers/accessibility_guidelines.dart';

const List<VideoEditorTextPanelTab<int>> _tabs = [
  VideoEditorTextPanelTab(value: 1, label: 'Format', marked: true),
  VideoEditorTextPanelTab(
    value: 2,
    label: 'Shadow',
    marked: true,
    semanticValue: 'In use',
  ),
  VideoEditorTextPanelTab(value: 3, label: 'Outline'),
];

void main() {
  group(VideoEditorTextPanelTabs, () {
    late List<int> picked;

    setUp(() => picked = []);

    Widget buildWidget({
      ThemeData? theme,
      int selected = 1,
      List<VideoEditorTextPanelTab<int>> tabs = _tabs,
    }) {
      return MaterialApp(
        theme: theme ?? VineTheme.theme,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // In a column, as in the panels, the tabs take only the height they
        // need.
        home: Scaffold(
          body: Column(
            mainAxisAlignment: .center,
            children: [
              SizedBox(
                width: 320,
                child: VideoEditorTextPanelTabs<int>(
                  semanticLabel: 'Text style',
                  tabs: tabs,
                  selected: selected,
                  onSelected: picked.add,
                ),
              ),
            ],
          ),
        ),
      );
    }

    Finder dots() => find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    );

    group('renders', () {
      testWidgets('every tab, sharing the full width', (tester) async {
        await tester.pumpWidget(buildWidget());

        for (final tab in _tabs) {
          expect(find.text(tab.label), findsOneWidget);
        }
        expect(
          tester.getSize(find.byType(VideoEditorTextPanelTabs<int>)).width,
          320,
        );
      });

      testWidgets('a dot after the label of each marked tab', (tester) async {
        await tester.pumpWidget(buildWidget());

        expect(dots(), findsNWidgets(2));
        final shadowDot = dots().last;
        expect(
          tester.getCenter(shadowDot).dx,
          greaterThan(tester.getTopRight(find.text('Shadow')).dx),
        );
      });

      testWidgets('wraps a label at the largest text size instead of '
          'overflowing', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 3.12;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await tester.pumpWidget(buildWidget());

        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(VideoEditorTextPanelTabs<int>)).height,
          greaterThan(48),
        );
      });

      testWidgets('keeps the picked tab as tall as a tab whose label wraps', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await tester.pumpWidget(
          buildWidget(
            tabs: const [
              VideoEditorTextPanelTab(value: 1, label: 'Format'),
              VideoEditorTextPanelTab(
                value: 2,
                label: 'A label too long for one line',
              ),
            ],
          ),
        );

        Size tabSize(String label) => tester.getSize(
          find
              .ancestor(of: find.text(label), matching: find.byType(Container))
              .first,
        );
        final wrapped = tabSize('A label too long for one line');
        expect(wrapped.height, greaterThan(48));
        expect(tabSize('Format').height, wrapped.height);
      });
    });

    group('interactions', () {
      testWidgets('tapping another tab reports its value', (tester) async {
        await tester.pumpWidget(buildWidget());

        await tester.tap(find.text('Outline'));

        expect(picked, [3]);
      });

      testWidgets('tapping the picked tab reports nothing', (tester) async {
        await tester.pumpWidget(buildWidget());

        await tester.tap(find.text('Format'));

        expect(picked, isEmpty);
      });
    });

    group('accessibility', () {
      testWidgets('announces each tab with its choice and state', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(buildWidget());

        expect(
          tester.getSemantics(find.bySemanticsLabel('Format')),
          matchesSemantics(
            label: 'Format',
            isButton: true,
            hasSelectedState: true,
            isSelected: true,
          ),
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel('Shadow')),
          matchesSemantics(
            label: 'Shadow',
            value: 'In use',
            isButton: true,
            hasSelectedState: true,
            hasTapAction: true,
          ),
        );
        expect(find.bySemanticsLabel('Text style'), findsOneWidget);
        handle.dispose();
      });

      testWidgets('a screen reader tap picks the tab', (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(buildWidget());

        tester.semantics.tap(find.semantics.byLabel('Shadow'));

        expect(picked, [2]);
        handle.dispose();
      });

      testWidgets('meets the tap target and contrast guidelines', (
        tester,
      ) async {
        await expectMeetsAccessibilityGuidelinesInBothAppearances(
          tester,
          (theme) => buildWidget(theme: theme),
        );
      });
    });

    group('constructor assertions', () {
      test('asserts at least two tabs', () {
        expect(
          () => VideoEditorTextPanelTabs<int>(
            tabs: const [VideoEditorTextPanelTab(value: 1, label: 'Only')],
            selected: 1,
            onSelected: (_) {},
          ),
          throwsAssertionError,
        );
      });
    });
  });
}
