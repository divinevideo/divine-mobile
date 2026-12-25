// ABOUTME: Tests for the bar under the split-screen layouts: the clip counts
// ABOUTME: and the gap and color controls that take their place

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/blocs/video_editor/split_screen_layout/split_screen_layout_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/color_swatch_button.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_layout_bar.dart';

void main() {
  group(SplitScreenLayoutBar, () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    Future<SplitScreenLayoutCubit> pump(
      WidgetTester tester, {
      Size size = const Size(390, 844),
      TextScaler textScaler = TextScaler.noScaling,
      Locale locale = const Locale('en'),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = SplitScreenLayoutCubit(
        aspectRatio: model.AspectRatio.vertical,
        borderColor: VineTheme.backgroundColor,
      );
      addTearDown(cubit.close);
      SplitScreenBorderTool? openTool;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          theme: VineTheme.theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: child!,
          ),
          home: Scaffold(
            body: BlocProvider.value(
              value: cubit,
              child: StatefulBuilder(
                builder: (context, setState) => SplitScreenLayoutBar(
                  openTool: openTool,
                  onToolChanged: (tool) => setState(() => openTool = tool),
                ),
              ),
            ),
          ),
        ),
      );
      return cubit;
    }

    Finder gapButton() =>
        find.widgetWithText(GestureDetector, l10n.videoEditorLayoutGapLabel);
    Finder colorButton() => find.widgetWithText(
      GestureDetector,
      l10n.videoEditorChromaKeyBackgroundColor,
    );

    testWidgets('changes how many clips the layouts hold', (tester) async {
      final cubit = await pump(tester);

      await tester.tap(find.text('3'));
      await tester.pumpAndSettle();

      expect(cubit.state.preset.cellCount, 3);
      expect(
        tester.getSemantics(find.text('3')),
        isSemantics(isButton: true, isSelected: true),
      );
      expect(
        tester.getSemantics(find.text('2')),
        isSemantics(isButton: true, isSelected: false),
      );
    });

    testWidgets('leaves each count 48 dp for a finger on a narrow phone', (
      tester,
    ) async {
      await pump(tester, size: const Size(320, 568));

      for (final count in ['2', '3', '4']) {
        final target = find
            .ancestor(
              of: find.text(count),
              matching: find.byType(GestureDetector),
            )
            .first;
        expect(tester.getRect(target).width, greaterThanOrEqualTo(48));
      }
    });

    testWidgets('puts the gap slider in place of the clip counts and back', (
      tester,
    ) async {
      final cubit = await pump(tester);

      await tester.tap(gapButton());
      await tester.pumpAndSettle();
      expect(find.text('3'), findsNothing);
      await tester.tap(find.byType(DivineSlider));
      expect(cubit.state.gap, greaterThan(0));

      await tester.tap(gapButton());
      await tester.pumpAndSettle();
      expect(find.byType(DivineSlider), findsNothing);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('goes from the gap straight to the border color', (
      tester,
    ) async {
      final cubit = await pump(tester);
      final color = VideoEditorConstants.colors.first;
      expect(cubit.state.borderColor, isNot(color));

      await tester.tap(gapButton());
      await tester.pumpAndSettle();
      await tester.tap(colorButton());
      await tester.pumpAndSettle();
      expect(find.byType(DivineSlider), findsNothing);
      await tester.tap(
        find.byWidgetPredicate(
          (widget) => widget is ColorSwatchButton && widget.color == color,
        ),
      );
      await tester.pump();

      expect(cubit.state.borderColor, color);
    });

    testWidgets('picks a border color with the keyboard', (tester) async {
      final cubit = await pump(tester);
      await tester.tap(colorButton());
      await tester.pumpAndSettle();
      final color = VideoEditorConstants.colors.first;
      final swatch = find.byWidgetPredicate(
        (widget) => widget is ColorSwatchButton && widget.color == color,
      );

      for (
        var presses = 0;
        presses < 10 && Focus.of(tester.element(swatch)) != primaryFocus;
        presses++
      ) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(cubit.state.borderColor, color);
    });

    testWidgets('takes a tap just outside a swatch and a count', (
      tester,
    ) async {
      final cubit = await pump(tester);
      final count = tester.getCenter(find.text('3'));
      await tester.tapAt(count - const Offset(0, 23.5));
      await tester.pumpAndSettle();
      expect(cubit.state.preset.cellCount, 3);

      await tester.tap(colorButton());
      await tester.pumpAndSettle();
      final color = VideoEditorConstants.colors.first;
      final swatch = find.byWidgetPredicate(
        (widget) => widget is ColorSwatchButton && widget.color == color,
      );
      await tester.tapAt(tester.getCenter(swatch) - const Offset(0, 23.5));
      await tester.pump();
      expect(cubit.state.borderColor, color);
      expect(tester.getSize(swatch).shortestSide, greaterThanOrEqualTo(48));
    });

    testWidgets('fits a narrow screen at the largest text size', (
      tester,
    ) async {
      await pump(
        tester,
        size: const Size(320, 568),
        textScaler: const TextScaler.linear(3.12),
        locale: const Locale('fr'),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(SplitScreenLayoutBar)).height,
        lessThan(100),
      );
    });
  });
}
