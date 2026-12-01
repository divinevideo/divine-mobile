// ABOUTME: Widget tests for VideoEditorFadeSheet.
// ABOUTME: Covers labels, screen reader sliders, the two-handle slider, fitting
// ABOUTME: both fades into the item, and cancel/confirm results.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_fade_sheet.dart';

/// Opens the sheet from a base route and keeps what it pops.
class _Harness {
  FadeSelection? result;
  bool popped = false;

  Widget build({
    required Duration length,
    Duration initialFadeIn = Duration.zero,
    Duration initialFadeOut = Duration.zero,
  }) {
    return MaterialApp.router(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await context.push<FadeSelection>('/fade');
                  popped = true;
                },
                child: const Text('open'),
              ),
            ),
            routes: [
              GoRoute(
                path: 'fade',
                builder: (context, state) => Scaffold(
                  body: VideoEditorFadeSheet(
                    length: length,
                    initialFadeIn: initialFadeIn,
                    initialFadeOut: initialFadeOut,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<_Harness> _open(
  WidgetTester tester, {
  Duration length = const Duration(seconds: 6),
  Duration initialFadeIn = Duration.zero,
  Duration initialFadeOut = Duration.zero,
}) async {
  final harness = _Harness();
  await tester.pumpWidget(
    harness.build(
      length: length,
      initialFadeIn: initialFadeIn,
      initialFadeOut: initialFadeOut,
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return harness;
}

DivineRangeSlider _slider(WidgetTester tester) =>
    tester.widget<DivineRangeSlider>(find.byType(DivineRangeSlider));

Future<void> _slide(WidgetTester tester, double start, double end) async {
  _slider(tester).onChanged!(RangeValues(start, end));
  await tester.pump();
}

Future<void> _tapIcon(WidgetTester tester, DivineIconName icon) async {
  await tester.tap(
    find.byWidgetPredicate(
      (widget) => widget is DivineIconButton && widget.icon == icon,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(VideoEditorFadeSheet, () {
    group('renders', () {
      testWidgets('shows the title, both fades and one slider', (
        tester,
      ) async {
        await _open(tester);

        expect(find.text(l10n.videoEditorFadeSheetTitle), findsOneWidget);
        expect(find.text(l10n.videoEditorFadeInLabel), findsOneWidget);
        expect(find.text(l10n.videoEditorFadeOutLabel), findsOneWidget);
        expect(
          find.text(
            lookupAppLocalizations(const Locale('de')).videoEditorFadeInLabel,
          ),
          findsNothing,
        );
        expect(find.byType(DivineRangeSlider), findsOneWidget);
      });

      testWidgets('spans the whole length of the item, the left handle at '
          'the end of the fade in and the right one at the start of the fade '
          'out', (tester) async {
        await _open(
          tester,
          length: const Duration(seconds: 6, milliseconds: 300),
          initialFadeIn: const Duration(milliseconds: 500),
          initialFadeOut: const Duration(milliseconds: 1500),
        );

        expect(_slider(tester).max, 6.3);
        expect(_slider(tester).values.start, 0.5);
        expect(_slider(tester).values.end, closeTo(4.8, 1e-9));
        expect(find.text(l10n.videoEditorEffectSeconds('0.5')), findsOneWidget);
        expect(find.text(l10n.videoEditorEffectSeconds('1.5')), findsOneWidget);
      });

      testWidgets('cannot be moved on an item shorter than one step', (
        tester,
      ) async {
        await _open(tester, length: const Duration(milliseconds: 50));

        expect(_slider(tester).onChanged, isNull);
      });

      testWidgets('keeps the handles in order where they meet', (
        tester,
      ) async {
        // 0.6 - 0.5 in doubles lands just below 0.1, before the left handle.
        await _open(
          tester,
          length: const Duration(milliseconds: 600),
          initialFadeIn: const Duration(milliseconds: 100),
          initialFadeOut: const Duration(milliseconds: 500),
        );

        expect(tester.takeException(), isNull);
        expect(_slider(tester).values, const RangeValues(0.1, 0.1));
      });

      testWidgets('names both fades as sliders for screen readers, each '
          'stepping its own length', (tester) async {
        final semantics = tester.ensureSemantics();
        await _open(
          tester,
          length: const Duration(seconds: 4),
          initialFadeIn: const Duration(seconds: 1),
          initialFadeOut: const Duration(milliseconds: 500),
        );

        expect(
          tester.getSemantics(
            find.bySemanticsLabel(l10n.videoEditorFadeInLabel),
          ),
          isSemantics(
            isSlider: true,
            value: l10n.videoEditorEffectSeconds('1.0'),
            hasIncreaseAction: true,
            hasDecreaseAction: true,
          ),
        );
        tester.semantics.performAction(
          find.semantics.byLabel(l10n.videoEditorFadeOutLabel),
          SemanticsAction.increase,
        );
        await tester.pump();

        expect(
          tester.getSemantics(
            find.bySemanticsLabel(l10n.videoEditorFadeOutLabel),
          ),
          isSemantics(
            isSlider: true,
            value: l10n.videoEditorEffectSeconds('0.6'),
          ),
        );
        semantics.dispose();
      });
    });

    group('fitting', () {
      testWidgets('shortens a stored fade out that no longer fits beside the '
          'fade in', (tester) async {
        await _open(
          tester,
          length: const Duration(seconds: 2),
          initialFadeIn: const Duration(milliseconds: 1500),
          initialFadeOut: const Duration(milliseconds: 1500),
        );

        expect(find.text(l10n.videoEditorEffectSeconds('1.5')), findsOneWidget);
        expect(find.text(l10n.videoEditorEffectSeconds('0.5')), findsOneWidget);
      });

      testWidgets('stops a handle dragged past the other where they meet', (
        tester,
      ) async {
        final harness = await _open(
          tester,
          length: const Duration(seconds: 4),
          initialFadeOut: const Duration(seconds: 2),
        );

        final slider = find.byType(DivineRangeSlider);
        final width = tester.getSize(slider).width;
        await tester.dragFrom(
          tester.getCenter(slider) - Offset(width / 2 - 1, 0),
          Offset(width, 0),
        );
        await tester.pumpAndSettle();
        await _tapIcon(tester, DivineIconName.check);

        expect(harness.result?.fadeIn, const Duration(seconds: 2));
        expect(harness.result?.fadeOut, const Duration(seconds: 2));
      });
    });

    group('interactions', () {
      testWidgets('confirm returns the picked fades', (tester) async {
        final harness = await _open(tester);

        await _slide(tester, 0.5, 3.96);
        await _tapIcon(tester, DivineIconName.check);

        expect(harness.popped, isTrue);
        expect(harness.result?.fadeIn, const Duration(milliseconds: 500));
        // The right handle snapped to the 100 ms step at 4 s of 6 s.
        expect(harness.result?.fadeOut, const Duration(seconds: 2));
      });

      testWidgets('confirm returns nothing when the fades are as they were', (
        tester,
      ) async {
        final harness = await _open(
          tester,
          initialFadeIn: const Duration(seconds: 1),
        );

        await _slide(tester, 2, 6);
        await _slide(tester, 1, 6);
        await _tapIcon(tester, DivineIconName.check);

        expect(harness.popped, isTrue);
        expect(harness.result, isNull);
      });

      testWidgets('cancel returns nothing', (tester) async {
        final harness = await _open(
          tester,
          initialFadeIn: const Duration(seconds: 1),
        );

        await _slide(tester, 2, 6);
        await _tapIcon(tester, DivineIconName.x);

        expect(harness.popped, isTrue);
        expect(harness.result, isNull);
      });
    });
  });
}
