import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/features/appearance/bloc/appearance_cubit.dart';
import 'package:openvine/features/appearance/bloc/text_size_cubit.dart';
import 'package:openvine/features/appearance/models/appearance_mode.dart';
import 'package:openvine/features/appearance/models/text_size.dart';
import 'package:openvine/features/appearance/repositories/appearance_repository.dart';
import 'package:openvine/features/appearance/repositories/text_size_repository.dart';
import 'package:openvine/features/appearance/widgets/app_text_scale.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/settings/appearance_settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/accessibility_guidelines.dart';
import '../../helpers/scroll.dart';

void main() {
  group(AppearanceSettingsScreen, () {
    late SharedPreferences preferences;
    late AppearanceCubit cubit;
    late TextSizeCubit textSizeCubit;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      cubit = AppearanceCubit(AppearanceRepository(preferences));
      textSizeCubit = TextSizeCubit(TextSizeRepository(preferences));
    });

    tearDown(() async {
      await cubit.close();
      await textSizeCubit.close();
    });

    Widget subject({ThemeData? theme}) => MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: theme,
      home: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: cubit),
          BlocProvider.value(value: textSizeCubit),
        ],
        child: const AppTextScale(child: AppearanceSettingsScreen()),
      ),
    );

    testWidgets('renders appearance modes and persists a selected mode', (
      tester,
    ) async {
      await tester.pumpWidget(subject(theme: VineTheme.theme));

      expect(find.text('Appearance'), findsOneWidget);
      // One for the theme, one for the text size.
      expect(find.text('System default'), findsNWidgets(2));
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);

      await tester.tap(find.text('Light'));
      await tester.pump();

      expect(cubit.state, AppearanceMode.light);
      expect(
        await AppearanceRepository(preferences).load(),
        AppearanceMode.light,
      );
    });

    testWidgets('applies and persists a selected text size', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(subject(theme: VineTheme.theme));
      expect(textSizeCubit.state, TextSize.system);

      final large = find.text(l10n.appearanceSettingsTextSizeLarge);
      await scrollUntilTappable(tester, large, 100);
      await tester.tap(large);
      await tester.pump();

      expect(textSizeCubit.state, TextSize.large);
      expect(TextSizeRepository(preferences).load(), TextSize.large);
      final row = tester.widget<DivineSelectableRow>(
        find.widgetWithText(
          DivineSelectableRow,
          l10n.appearanceSettingsTextSizeLarge,
        ),
      );
      expect(row.isSelected, isTrue);
    });

    testWidgets('previews each text size at its own scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(1200, 6000);
      addTearDown(tester.view.resetPhysicalSize);
      final l10n = lookupAppLocalizations(const Locale('en'));
      await textSizeCubit.setSize(TextSize.medium);
      await tester.pumpWidget(subject(theme: VineTheme.theme));

      double scaleOf(Finder label) =>
          MediaQuery.textScalerOf(tester.element(label)).scale(10) / 10;

      // The chosen size applies around the previews, so none of them passes
      // just by inheriting it.
      expect(
        scaleOf(find.text(l10n.appearanceSettingsLight)),
        moreOrLessEquals(1),
      );
      // The device's own size, whatever is chosen in the app.
      expect(
        scaleOf(find.text(l10n.appearanceSettingsSystem).last),
        moreOrLessEquals(1.4),
      );
      expect(
        scaleOf(find.text(l10n.appearanceSettingsTextSizeSmall)),
        moreOrLessEquals(0.85),
      );
      expect(
        scaleOf(find.text(l10n.appearanceSettingsTextSizeExtraLarge)),
        moreOrLessEquals(1.5),
      );
    });

    testWidgets('renders with a MaterialApp theme that has no Vine extension', (
      tester,
    ) async {
      await tester.pumpWidget(subject());

      expect(find.text('Appearance'), findsOneWidget);
    });

    testWidgets('meets the accessibility guidelines in both appearances', (
      tester,
    ) async {
      // Labelling and contrast only, in practice: the option rows are
      // full-width children of a ListView, so they touch both a viewport and a
      // scrollable edge and the tap-target guidelines skip them here. Their
      // 48dp floor is covered non-vacuously by divine_selectable_row_test.dart,
      // which pumps the row centred at a fixed width.
      await expectMeetsAccessibilityGuidelinesInBothAppearances(
        tester,
        (theme) => subject(theme: theme),
      );
    });
  });
}
