import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/accessibility_guidelines.dart';

const List<DivineSegment<int>> _segments = [
  DivineSegment(value: 1, label: '1×', semanticLabel: 'Normal speed'),
  DivineSegment(value: 2, label: '0.5×', semanticLabel: 'Half speed'),
  DivineSegment(value: 4, label: '0.25×'),
];

void main() {
  setUpAll(() async {
    // From mobile/ the app fonts are bundled and load asynchronously. Load
    // them first so their fonts-changed signal cannot land in a teardown.
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    if (manifest.listAssets().any((asset) => asset.contains('Inter'))) {
      VineTheme.titleMediumFont();
      VineTheme.labelLargeFont();
      VineTheme.labelMediumFont();
      await GoogleFonts.pendingFonts();
    }
  });

  group(DivineSegmentedControl, () {
    Widget buildWidget({
      int selected = 1,
      ValueChanged<int>? onChanged,
      DivineSegmentedControlSize size = DivineSegmentedControlSize.base,
      bool disableAnimations = false,
      double width = 300,
      List<DivineSegment<int>> segments = _segments,
    }) {
      return MaterialApp(
        theme: VineTheme.theme,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: DivineSegmentedControl<int>(
                    semanticLabel: 'Speed',
                    segments: segments,
                    selected: selected,
                    onChanged: onChanged,
                    size: size,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    group('renders', () {
      testWidgets('shows every segment label', (tester) async {
        await tester.pumpWidget(buildWidget(onChanged: (_) {}));

        for (final segment in _segments) {
          expect(find.text(segment.label), findsOneWidget);
        }
      });

      testWidgets('the base size shares the full width between segments', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(onChanged: (_) {}));

        expect(
          tester.getSize(find.byType(DivineSegmentedControl<int>)).width,
          300,
        );
      });

      testWidgets('the base size shrinks a label that does not fit instead '
          'of cutting it', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            width: 150,
            onChanged: (_) {},
            segments: const [
              DivineSegment(value: 1, label: 'Off'),
              DivineSegment(value: 2, label: 'Automatically'),
            ],
          ),
        );

        expect(
          tester
              .renderObject<RenderParagraph>(find.text('Automatically'))
              .didExceedMaxLines,
          isFalse,
        );
      });

      testWidgets('the small size is only as wide as its labels', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            onChanged: (_) {},
            size: DivineSegmentedControlSize.small,
          ),
        );

        expect(
          tester.getSize(find.byType(DivineSegmentedControl<int>)).width,
          lessThan(300),
        );
      });

      testWidgets('keeps its own height inside a taller box', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: VineTheme.theme,
            home: Scaffold(
              body: SizedBox(
                height: 400,
                child: DivineSegmentedControl<int>(
                  segments: _segments,
                  selected: 1,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        );

        expect(
          tester.getSize(find.text('1×')).height,
          lessThan(DivineSegmentedControl.minTapHeight),
        );
        expect(
          tester.getSize(find.bySemanticsLabel('Normal speed')).height,
          DivineSegmentedControl.minTapHeight,
        );
      });

      testWidgets('dims the whole control while disabled', (tester) async {
        await tester.pumpWidget(buildWidget());

        final opacity = tester.widget<Opacity>(
          find
              .ancestor(
                of: find.text('1×'),
                matching: find.byType(Opacity),
              )
              .first,
        );
        expect(opacity.opacity, DivineSegmentedControl.disabledOpacity);
      });
    });

    group('interactions', () {
      testWidgets('tapping another segment reports its value', (tester) async {
        int? received;
        await tester.pumpWidget(buildWidget(onChanged: (v) => received = v));

        await tester.tap(find.text('0.25×'));

        expect(received, 4);
      });

      testWidgets('reports values of segments built at run time', (
        tester,
      ) async {
        int? received;
        const rates = [60, 120];
        await tester.pumpWidget(
          MaterialApp(
            theme: VineTheme.theme,
            home: Scaffold(
              body: DivineSegmentedControl<int?>(
                segments: [
                  DivineSegment(value: null, label: '${rates.length}'),
                  for (final rate in rates)
                    DivineSegment(value: rate, label: '$rate fps'),
                ],
                selected: null,
                onChanged: (v) => received = v,
              ),
            ),
          ),
        );

        await tester.tap(find.text('120 fps'));

        expect(received, 120);
      });

      testWidgets('tapping the chosen segment reports nothing', (
        tester,
      ) async {
        int? received;
        await tester.pumpWidget(buildWidget(onChanged: (v) => received = v));

        await tester.tap(find.text('1×'));

        expect(received, isNull);
      });

      testWidgets('a disabled control reports nothing', (tester) async {
        await tester.pumpWidget(buildWidget());

        await tester.tap(find.text('0.5×'), warnIfMissed: false);

        expect(tester.takeException(), isNull);
        expect(
          tester
              .widget<DivineSegmentedControl<int>>(
                find.byType(DivineSegmentedControl<int>),
              )
              .onChanged,
          isNull,
        );
      });

      testWidgets('a tap above the small track still picks the segment', (
        tester,
      ) async {
        int? received;
        await tester.pumpWidget(
          buildWidget(
            onChanged: (v) => received = v,
            size: DivineSegmentedControlSize.small,
          ),
        );
        final control = tester.getRect(
          find.byType(DivineSegmentedControl<int>),
        );
        final label = tester.getCenter(find.text('0.25×'));

        // 2px inside the control's top edge, above its 32px track.
        await tester.tapAt(Offset(label.dx, control.top + 2));

        expect(received, 4);
      });

      testWidgets('a press paints inside the track', (tester) async {
        for (final size in DivineSegmentedControlSize.values) {
          await tester.pumpWidget(buildWidget(onChanged: (_) {}, size: size));

          final track = tester.getRect(
            find
                .descendant(
                  of: find.byType(DivineSegmentedControl<int>),
                  matching: find.byType(DecoratedBox),
                )
                .first,
          );
          final inks = find.byType(InkWell);
          expect(inks, findsNWidgets(_segments.length));
          for (var i = 0; i < _segments.length; i++) {
            final ink = tester.getRect(inks.at(i));
            expect(ink.top, greaterThanOrEqualTo(track.top));
            expect(ink.bottom, lessThanOrEqualTo(track.bottom));
          }
        }
      });

      testWidgets('switches without animating under reduced motion', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(onChanged: (_) {}, disableAnimations: true),
        );

        final containers = tester.widgetList<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        expect(containers, isNotEmpty);
        expect(
          containers.map((c) => c.duration),
          everyElement(Duration.zero),
        );
      });
    });

    group('accessibility', () {
      testWidgets('announces each segment by its spoken name and choice', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(buildWidget(onChanged: (_) {}));

        expect(
          tester.getSemantics(find.bySemanticsLabel('Normal speed')),
          matchesSemantics(
            label: 'Normal speed',
            isButton: true,
            hasSelectedState: true,
            isSelected: true,
            isInMutuallyExclusiveGroup: true,
            hasEnabledState: true,
            isEnabled: true,
          ),
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel('Half speed')),
          matchesSemantics(
            label: 'Half speed',
            isButton: true,
            hasSelectedState: true,
            isInMutuallyExclusiveGroup: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        // A segment without a spoken name reads its label.
        expect(find.bySemanticsLabel('0.25×'), findsOneWidget);
        handle.dispose();
      });

      testWidgets('a screen reader tap picks the segment', (tester) async {
        final handle = tester.ensureSemantics();
        int? received;
        await tester.pumpWidget(buildWidget(onChanged: (v) => received = v));

        tester.semantics.tap(find.semantics.byLabel('Half speed'));

        expect(received, 2);
        handle.dispose();
      });

      testWidgets('keeps 48px tap targets at the small size', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            onChanged: (_) {},
            size: DivineSegmentedControlSize.small,
          ),
        );

        await expectMeetsAccessibilityGuidelines(tester);
      });
    });

    group('constructor assertions', () {
      test('asserts at least two segments', () {
        expect(
          () => DivineSegmentedControl<int>(
            segments: const [DivineSegment(value: 1, label: 'Only')],
            selected: 1,
            onChanged: null,
          ),
          throwsAssertionError,
        );
      });
    });

    group('filled style', () {
      Widget buildFilled({
        List<DivineSegment<int>> segments = _segments,
        DivineSegmentedControlSize size = DivineSegmentedControlSize.base,
        ValueChanged<int>? onChanged,
        bool isLoading = false,
        double width = 300,
      }) => MaterialApp(
        theme: VineTheme.theme,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: Align(
                child: DivineSegmentedControl<int>(
                  segments: segments,
                  selected: 1,
                  onChanged: onChanged,
                  size: size,
                  style: DivineSegmentedControlStyle.filled,
                  isLoading: isLoading,
                ),
              ),
            ),
          ),
        ),
      );

      Color? fillBehind(WidgetTester tester, Finder content) =>
          (tester
                      .widget<AnimatedContainer>(
                        find.ancestor(
                          of: content,
                          matching: find.byType(AnimatedContainer),
                        ),
                      )
                      .decoration!
                  as BoxDecoration)
              .color;

      testWidgets('fills only the chosen segment with brand green', (
        tester,
      ) async {
        await tester.pumpWidget(buildFilled(onChanged: (_) {}));

        expect(fillBehind(tester, find.text('1×')), VineTheme.vineGreen);
        expect(fillBehind(tester, find.text('0.5×')), VineTheme.transparent);
      });

      testWidgets('changes the selected segment using a hardware keyboard', (
        tester,
      ) async {
        int? picked;
        await tester.pumpWidget(
          buildFilled(onChanged: (value) => picked = value),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(picked, 2);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        expect(picked, 4);
      });

      testWidgets('icon segments keep their label for screen readers', (
        tester,
      ) async {
        int? picked;
        await tester.pumpWidget(
          buildFilled(
            size: DivineSegmentedControlSize.small,
            onChanged: (value) => picked = value,
            segments: const [
              DivineSegment(value: 1, label: 'Show', icon: DivineIconName.eye),
              DivineSegment(
                value: 2,
                label: 'Hide',
                icon: DivineIconName.eyeSlash,
              ),
            ],
          ),
        );

        expect(find.text('Hide'), findsNothing);
        final hide = find.bySemanticsLabel('Hide');
        expect(tester.getSize(hide).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(hide).height, greaterThanOrEqualTo(48));

        await tester.tap(hide);
        expect(picked, 2);
      });

      testWidgets('shrinks a label that does not fit instead of cutting it', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildFilled(
            width: 150,
            onChanged: (_) {},
            segments: const [
              DivineSegment(value: 1, label: 'Off'),
              DivineSegment(value: 2, label: 'Automatically'),
            ],
          ),
        );

        final paragraph = tester.renderObject<RenderParagraph>(
          find.text('Automatically'),
        );
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(
          tester.getRect(find.text('Automatically')).right,
          lessThanOrEqualTo(
            tester.getRect(find.byType(DivineSegmentedControl<int>)).right,
          ),
        );
      });

      test('refuses to load while the segments still take taps', () {
        expect(
          () => DivineSegmentedControl<int>(
            segments: _segments,
            selected: 1,
            onChanged: (_) {},
            isLoading: true,
          ),
          throwsAssertionError,
        );
      });

      testWidgets('shows a spinner on the chosen segment while saving', (
        tester,
      ) async {
        await tester.pumpWidget(buildFilled(isLoading: true));

        expect(
          find.descendant(
            of: find.ancestor(
              of: find.text('1×', skipOffstage: false),
              matching: find.byType(AnimatedContainer),
            ),
            matching: find.byType(DivineCircularProgressIndicator),
          ),
          findsOneWidget,
        );
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
      });
    });
  });
}
