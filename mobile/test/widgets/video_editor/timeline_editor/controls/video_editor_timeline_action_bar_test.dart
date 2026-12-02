// ABOUTME: Widget tests for TimelineActionButton: the fade to a new fill and
// ABOUTME: the animated icon change.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_timeline_action_bar.dart';

void main() {
  group(TimelineActionButton, () {
    Widget buildSubject({
      TimelineActionButtonType type = .secondary,
      DivineIconName icon = .infinity,
      DivineIconSwapTransitionBuilder? iconSwapTransition,
      bool reduceMotion = false,
    }) {
      return MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
        home: Scaffold(
          body: Center(
            child: TimelineActionButton(
              icon: icon,
              label: 'Boomerang',
              semanticLabel: 'Boomerang',
              onPressed: () {},
              type: type,
              iconSwapTransition: iconSwapTransition,
            ),
          ),
        ),
      );
    }

    Color? fillOf(WidgetTester tester) => tester
        .widget<Material>(
          find.descendant(
            of: find.byType(TimelineActionButton),
            matching: find.byType(Material),
          ),
        )
        .color;

    group('fill', () {
      testWidgets('fades to the primary fill when its effect turns on', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());
        final off = fillOf(tester);
        await tester.pumpWidget(buildSubject(type: .primary));
        await tester.pump(TimelineActionButton.fillFadeDuration * 0.5);

        expect(fillOf(tester), isNot(off));
        expect(fillOf(tester), isNot(VineTheme.primary));

        await tester.pumpAndSettle();

        expect(fillOf(tester), VineTheme.primary);
      });

      testWidgets('switches the fill at once under reduced motion', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(reduceMotion: true));
        await tester.pumpWidget(
          buildSubject(type: .primary, reduceMotion: true),
        );

        expect(fillOf(tester), VineTheme.primary);
        expect(tester.hasRunningAnimations, isFalse);
      });
    });

    group('icon', () {
      testWidgets('animates an icon change through iconSwapTransition', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            icon: .diamond,
            iconSwapTransition: DivineIconSwap.popTransition,
          ),
        );
        await tester.pumpWidget(
          buildSubject(
            icon: .diamondFill,
            iconSwapTransition: DivineIconSwap.popTransition,
          ),
        );
        await tester.pump(DivineIconSwap.duration * 0.25);

        expect(
          tester
              .widgetList<DivineIcon>(find.byType(DivineIcon))
              .map((icon) => icon.icon),
          [DivineIconName.diamond, DivineIconName.diamondFill],
        );
      });

      testWidgets('swaps the icon at once without iconSwapTransition', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(icon: .diamond));
        await tester.pumpWidget(buildSubject(icon: .diamondFill));

        expect(find.byType(DivineIconSwap), findsNothing);
        expect(
          tester.widget<DivineIcon>(find.byType(DivineIcon)).icon,
          DivineIconName.diamondFill,
        );
      });
    });
  });
}
