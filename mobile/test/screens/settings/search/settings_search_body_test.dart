import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/settings_search/settings_search_cubit.dart';
import 'package:openvine/features/appearance/bloc/appearance_cubit.dart';
import 'package:openvine/features/appearance/bloc/text_size_cubit.dart';
import 'package:openvine/features/appearance/models/appearance_mode.dart';
import 'package:openvine/features/appearance/models/text_size.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/routes/settings_routes.dart';
import 'package:openvine/screens/settings/appearance_settings_screen.dart';
import 'package:openvine/screens/settings/search/settings_search_availability.dart';
import 'package:openvine/screens/settings/search/settings_search_body.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';

class _MockAppearanceCubit extends MockCubit<AppearanceMode>
    implements AppearanceCubit {}

class _MockTextSizeCubit extends MockCubit<TextSize> implements TextSizeCubit {}

void main() {
  group('Settings search', () {
    setUpAll(() => registerFallbackValue(AppearanceMode.system));

    for (final mode in [AppearanceMode.dark, AppearanceMode.light]) {
      testWidgets(
        'finds a control, navigates without changing it, and preserves query on back ($mode)',
        (tester) async {
          final cubit = _MockAppearanceCubit();
          when(() => cubit.state).thenReturn(mode);
          final textSizeCubit = _MockTextSizeCubit();
          when(() => textSizeCubit.state).thenReturn(TextSize.system);
          final l10n = lookupAppLocalizations(const Locale('en'));
          const item = SettingsSearchItem.appearanceSettingsDark;
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => Scaffold(
                  body: SettingsSearchView(
                    entries: [item.entry(l10n)],
                    children: [Text(l10n.settingsConnectionsTitle)],
                  ),
                ),
              ),
              ...settingsRoutes(),
            ],
          );
          addTearDown(router.dispose);
          await tester.pumpWidget(
            ProviderScope(
              child: MultiBlocProvider(
                providers: [
                  BlocProvider<AppearanceCubit>.value(value: cubit),
                  BlocProvider<TextSizeCubit>.value(value: textSizeCubit),
                ],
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
                  children: [Text(l10n.settingsTitle)],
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

    testWidgets('reads availability only once a query exists', (tester) async {
      var builds = 0;
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsSearchAvailabilityProvider.overrideWith((ref) {
              builds++;
              return SettingsSearchRequirement.values.toSet();
            }),
          ],
          child: MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SettingsSearchBody(
                children: [Text(l10n.settingsConnectionsTitle)],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(builds, 0);

      await tester.enterText(find.byType(TextField), 'a');
      await tester.pumpAndSettle();
      expect(builds, 1);
    });

    // The catalog arrives a frame after the first keystroke, because the body
    // only watches availability once a query exists.
    testWidgets('never reports no results before the catalog arrives', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsSearchAvailabilityProvider.overrideWithValue(
              SettingsSearchRequirement.values.toSet(),
            ),
          ],
          child: MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SettingsSearchBody(
                children: [Text(l10n.settingsConnectionsTitle)],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      const item = SettingsSearchItem.appearanceSettingsDark;

      for (var keystroke = 0; keystroke < 2; keystroke++) {
        await tester.enterText(find.byType(TextField), item.title(l10n));
        for (var frame = 0; frame < 3; frame++) {
          await tester.pump();
          expect(
            find.text(l10n.settingsSearchNoResults),
            findsNothing,
            reason: 'keystroke $keystroke, frame $frame',
          );
        }
        expect(find.byKey(ValueKey(item.name)), findsOneWidget);
        await tester.enterText(find.byType(TextField), '');
        await tester.pumpAndSettle();
        expect(find.text(l10n.settingsConnectionsTitle), findsOneWidget);
      }
    });

    // The switch is hidden for accounts without typing indicators, so search
    // must not offer a result that opens onto nothing.
    for (final available in [true, false]) {
      testWidgets(
        '${available ? 'finds' : 'does not find'} the typing indicators '
        'switch when typing indicators are '
        '${available ? 'available' : 'unavailable'}',
        (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          const item = SettingsSearchItem.privacySettingsTypingIndicators;
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                settingsSearchAvailabilityProvider.overrideWithValue({
                  for (final requirement in SettingsSearchRequirement.values)
                    if (available ||
                        requirement !=
                            SettingsSearchRequirement.typingIndicators)
                      requirement,
                }),
              ],
              child: MaterialApp(
                theme: VineTheme.theme,
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: SettingsSearchBody(
                    children: [Text(l10n.settingsConnectionsTitle)],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.enterText(find.byType(TextField), item.title(l10n));
          await tester.pumpAndSettle();

          expect(
            find.byKey(ValueKey(item.name)),
            available ? findsOneWidget : findsNothing,
          );
        },
      );
    }

    group('floating search bar', () {
      final rows = [
        for (var i = 0; i < 40; i++)
          // Opaque to hit tests, unlike a bare SizedBox.
          ColoredBox(
            key: ValueKey('row$i'),
            color: Colors.transparent,
            child: const SizedBox(height: 80),
          ),
      ];

      Future<void> pumpView(
        WidgetTester tester, {
        List<SettingsSearchEntry> entries = const [],
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SettingsSearchView(entries: entries, children: rows),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> scroll(WidgetTester tester, double dy) async {
        await tester.drag(find.byType(CustomScrollView), Offset(0, dy));
        await tester.pumpAndSettle();
      }

      testWidgets(
        'scrolls away with the rows and floats back in on scroll up',
        (
          tester,
        ) async {
          await pumpView(tester);
          final bar = find.byType(DivineSearchBar).hitTestable();
          expect(bar, findsOneWidget);

          await scroll(tester, -400);
          expect(bar, findsNothing);

          await scroll(tester, 100);
          expect(bar, findsOneWidget);
          expect(
            find.byKey(const ValueKey('row0')).hitTestable(),
            findsNothing,
          );
        },
      );

      testWidgets('clearing a scrolled search returns to the first row', (
        tester,
      ) async {
        await pumpView(
          tester,
          entries: [
            for (var i = 0; i < 30; i++)
              SettingsSearchEntry(
                id: 'entry$i',
                title: 'Entry $i',
                breadcrumb: 'Settings',
              ),
          ],
        );
        await tester.enterText(find.byType(TextField), 'entry');
        await tester.pumpAndSettle();
        await scroll(tester, -600);
        await scroll(tester, 100);
        expect(
          find.byKey(const ValueKey('entry0')).hitTestable(),
          findsNothing,
        );

        await tester.tap(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIconButton &&
                widget.semanticLabel ==
                    lookupAppLocalizations(
                      const Locale('en'),
                    ).userPickerClearSearchSemantics,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('row0')).hitTestable(),
          findsOneWidget,
        );
      });

      testWidgets('an iOS status-bar tap scrolls the rows back to the top', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: VineTheme.theme.copyWith(platform: TargetPlatform.iOS),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            // The Scaffold only handles a tap on a status bar with a height.
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(padding: const EdgeInsets.only(top: 20)),
              child: child!,
            ),
            home: Scaffold(
              body: SettingsSearchView(entries: const [], children: rows),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await scroll(tester, -600);
        final firstRow = find.byKey(const ValueKey('row0')).hitTestable();
        expect(firstRow, findsNothing);

        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.statusBar.name,
          SystemChannels.statusBar.codec.encodeMethodCall(
            const MethodCall('handleScrollToTop'),
          ),
          (_) {},
        );
        await tester.pumpAndSettle();
        expect(firstRow, findsOneWidget);
      });
    });
  });
}
