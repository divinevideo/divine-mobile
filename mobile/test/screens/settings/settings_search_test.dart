import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/features/appearance/bloc/appearance_cubit.dart';
import 'package:openvine/features/appearance/models/appearance_mode.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/routes/settings_routes.dart';
import 'package:openvine/screens/settings/appearance_settings_screen.dart';
import 'package:openvine/screens/settings/search/settings_search_body.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';

class _MockAppearanceCubit extends MockCubit<AppearanceMode>
    implements AppearanceCubit {}

void main() {
  setUpAll(() => registerFallbackValue(AppearanceMode.system));
  group('Settings search', () {
    for (final mode in [AppearanceMode.dark, AppearanceMode.light]) {
      testWidgets(
        'finds a control, navigates without changing it, and preserves query on back ($mode)',
        (tester) async {
          final cubit = _MockAppearanceCubit();
          when(() => cubit.state).thenReturn(mode);
          final l10n = lookupAppLocalizations(const Locale('en'));
          const item = SettingsSearchItem.appearanceSettingsDark;
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => Scaffold(
                  body: SettingsSearchView(
                    entries: [item.entry(l10n)],
                    child: Text(l10n.settingsConnectionsTitle),
                  ),
                ),
              ),
              ...settingsRoutes(),
            ],
          );
          addTearDown(router.dispose);
          await tester.pumpWidget(
            ProviderScope(
              child: BlocProvider<AppearanceCubit>.value(
                value: cubit,
                child: MaterialApp.router(
                  routerConfig: router,
                  theme: mode == AppearanceMode.dark
                      ? VineTheme.theme
                      : VineTheme.lightTheme,
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), item.title(l10n));
          await tester.pumpAndSettle();
          expect(find.text(l10n.settingsConnectionsTitle), findsNothing);
          await tester.tap(find.byKey(ValueKey(item.name)));
          await tester.pumpAndSettle();
          expect(find.byType(AppearanceSettingsScreen), findsOneWidget);
          expect(
            GoRouterState.of(
              tester.element(find.byType(AppearanceSettingsScreen)),
            ).uri.queryParameters['setting'],
            item.name,
          );
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is SettingsSearchTarget && widget.id == item.name,
            ),
            findsOneWidget,
          );
          verifyNever(() => cubit.setMode(any()));
          router.pop();
          await tester.pumpAndSettle();
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            item.title(l10n),
          );
          await tester.tap(
            find.byWidgetPredicate(
              (widget) =>
                  widget is DivineIconButton &&
                  widget.semanticLabel == l10n.userPickerClearSearchSemantics,
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(l10n.settingsConnectionsTitle), findsOneWidget);
        },
      );
    }

    testWidgets('empty results and a locale change use current translations', (
      tester,
    ) async {
      var locale = const Locale('en');
      late StateSetter update;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            final l10n = lookupAppLocalizations(locale);
            return MaterialApp(
              locale: locale,
              theme: VineTheme.theme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SettingsSearchView(
                  entries: [
                    SettingsSearchItem.appearanceSettingsTitle.entry(l10n),
                  ],
                  child: Text(l10n.settingsTitle),
                ),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'appa');
      await tester.pumpAndSettle();
      update(() => locale = const Locale('fr'));
      await tester.pumpAndSettle();
      final french = lookupAppLocalizations(locale);
      expect(find.text(french.appearanceSettingsTitle), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'zzzzzz');
      await tester.pumpAndSettle();
      expect(find.text(french.settingsSearchNoResults), findsOneWidget);
    });

    testWidgets(
      'reveals a below-viewport control without invoking its callback',
      (tester) async {
        var activated = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SettingsSearchDestination(
                setting: 'target',
                child: SettingsSearchList(
                  children: [
                    const SizedBox(height: 1600),
                    SettingsSearchTarget(
                      id: 'target',
                      child: DivineSwitchTile(
                        title: lookupAppLocalizations(const Locale('en'))
                            .generalSettingsHoldToRecord,
                        value: false,
                        onChanged: (_) => activated = true,
                      ),
                    ),
                    const SizedBox(height: 800),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final target = find.byType(DivineSwitchTile);
        expect(tester.getRect(target).top, greaterThanOrEqualTo(0));
        expect(
          tester.getRect(target).bottom,
          lessThanOrEqualTo(tester.view.physicalSize.height),
        );
        expect(activated, isFalse);
      },
    );
  });
}
