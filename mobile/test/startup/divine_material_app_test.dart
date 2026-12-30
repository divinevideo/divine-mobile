import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/app_update/app_update.dart';
import 'package:openvine/blocs/locale/locale_cubit.dart';
import 'package:openvine/features/appearance/bloc/appearance_cubit.dart';
import 'package:openvine/features/appearance/bloc/text_size_cubit.dart';
import 'package:openvine/features/appearance/models/appearance_mode.dart';
import 'package:openvine/features/appearance/models/text_size.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/crash_reporting_provider.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/router/share_delivery_host.dart';
import 'package:openvine/services/crash_reporting_service.dart';
import 'package:openvine/startup/divine_material_app.dart';
import 'package:openvine/ui/desktop/desktop_frame.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';

class _MockLocaleCubit extends MockCubit<LocaleState> implements LocaleCubit {}

class _MockAppearanceCubit extends MockCubit<AppearanceMode>
    implements AppearanceCubit {}

class _MockTextSizeCubit extends MockCubit<TextSize> implements TextSizeCubit {}

TextSizeCubit _textSize([TextSize size = TextSize.system]) {
  final cubit = _MockTextSizeCubit();
  when(() => cubit.state).thenReturn(size);
  return cubit;
}

class _MockRequiredUpdateBloc
    extends MockBloc<RequiredUpdateEvent, RequiredUpdateState>
    implements RequiredUpdateBloc {}

/// The app of an installed version that may run.
RequiredUpdateBloc _noRequiredUpdate() {
  final bloc = _MockRequiredUpdateBloc();
  when(() => bloc.state).thenReturn(const RequiredUpdateState());
  return bloc;
}

class _RecordingCrashReportingService extends Fake
    implements CrashReportingService {
  final List<String?> reasons = [];

  @override
  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    String? reason,
  }) async {
    reasons.add(reason);
  }
}

GoRouter _shellRouter({required bool withRetiredRoute}) => GoRouter(
  initialLocation: '/home',
  errorBuilder: (_, _) => const Text('not found'),
  routes: <RouteBase>[
    if (withRetiredRoute)
      GoRoute(path: '/retired', builder: (_, _) => const Text('retired')),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => shell,
      branches: <StatefulShellBranch>[
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(path: '/home', builder: (_, _) => const Text('home')),
          ],
        ),
      ],
    ),
  ],
);

/// The app root frames every page in the desktop layout when its flag is on
/// (see `DesktopFrame`); these tests are about the root with it off.
Override get _desktopLayoutOff => isFeatureEnabledProvider(
  FeatureFlag.desktopLayout,
).overrideWithValue(false);

/// A route state the running router cannot decode: its root location is gone
/// and the page pushed on top resolves through the shell (#7869).
Future<RouteInformation> _undecodableState(WidgetTester tester) async {
  final previous = _shellRouter(withRetiredRoute: true);
  addTearDown(previous.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: previous,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
  await tester.pumpAndSettle();
  previous.go('/retired');
  await tester.pumpAndSettle();
  // The pushed route never pops, so its future never completes.
  unawaited(previous.push('/home'));
  await tester.pumpAndSettle();
  final state = previous.routeInformationParser.restoreRouteInformation(
    previous.routerDelegate.currentConfiguration,
  );
  await tester.pumpWidget(const SizedBox());
  // Reproduce the source URI stored by legacy builds, independently of the
  // current policy that reports the visible pushed route.
  return RouteInformation(uri: Uri.parse('/retired'), state: state!.state);
}

void main() {
  group(DivineMaterialApp, () {
    testWidgets('survives a remount whose router state no longer decodes', (
      tester,
    ) async {
      final previousPolicy = GoRouter.optionURLReflectsImperativeAPIs;
      GoRouter.optionURLReflectsImperativeAPIs = true;
      addTearDown(
        () => GoRouter.optionURLReflectsImperativeAPIs = previousPolicy,
      );
      final stale = await _undecodableState(tester);
      final router = _shellRouter(withRetiredRoute: false);
      addTearDown(router.dispose);
      final crashReporting = _RecordingCrashReportingService();
      final localeCubit = _MockLocaleCubit();
      when(() => localeCubit.state).thenReturn(const LocaleState());
      final appearanceCubit = _MockAppearanceCubit();
      when(() => appearanceCubit.state).thenReturn(AppearanceMode.dark);

      Widget app(Key key) => ProviderScope(
        overrides: [
          goRouterProvider.overrideWithValue(router),
          _desktopLayoutOff,
          crashReportingServiceProvider.overrideWithValue(crashReporting),
          currentAuthStateProvider.overrideWithValue(AuthState.unauthenticated),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<LocaleCubit>.value(value: localeCubit),
            BlocProvider<AppearanceCubit>.value(value: appearanceCubit),
            BlocProvider<TextSizeCubit>.value(value: _textSize()),
            BlocProvider<RequiredUpdateBloc>(
              create: (_) => _noRequiredUpdate(),
            ),
          ],
          child: DivineMaterialApp(key: key),
        ),
      );

      await tester.pumpWidget(app(const ValueKey(1)));
      await tester.pumpAndSettle();
      // A re-keyed ancestor mounts the Router again over the same GoRouter,
      // which then decodes the state it last reported.
      router.routeInformationProvider.routerReportsNewRouteInformation(stale);
      await tester.pumpWidget(app(const ValueKey(2)));
      await tester.pumpAndSettle();

      expect(find.byType(Navigator), findsWidgets);
      expect(find.text('not found'), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        '/retired',
      );
      expect(tester.takeException(), isNull);
      expect(crashReporting.reasons, [
        'RestorationSafeRouter.parseRouteInformation',
      ]);
    });
    testWidgets('ends every page before a status bar column', (tester) async {
      const pageKey = Key('page');
      const window = Size(951, 669);
      const padding = FakeViewPadding(right: 84, bottom: 34);
      tester.view.physicalSize = window;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = padding;
      tester.view.viewPadding = padding;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      final router = GoRouter(
        initialLocation: '/page',
        routes: [
          GoRoute(
            path: '/page',
            builder: (_, _) => const SizedBox.expand(key: pageKey),
          ),
        ],
      );
      addTearDown(router.dispose);
      final localeCubit = _MockLocaleCubit();
      when(() => localeCubit.state).thenReturn(const LocaleState());
      final appearanceCubit = _MockAppearanceCubit();
      when(() => appearanceCubit.state).thenReturn(AppearanceMode.dark);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            goRouterProvider.overrideWithValue(router),
            _desktopLayoutOff,
            crashReportingServiceProvider.overrideWithValue(
              _RecordingCrashReportingService(),
            ),
            currentAuthStateProvider.overrideWithValue(
              AuthState.unauthenticated,
            ),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider<LocaleCubit>.value(value: localeCubit),
              BlocProvider<AppearanceCubit>.value(value: appearanceCubit),
              BlocProvider<TextSizeCubit>.value(value: _textSize()),
              BlocProvider<RequiredUpdateBloc>(
                create: (_) => _noRequiredUpdate(),
              ),
            ],
            child: const DivineMaterialApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.byKey(pageKey)),
        equals(const Rect.fromLTRB(0, 0, 867, 669)),
      );
    });

    testWidgets('draws every route at the text size chosen in Settings', (
      tester,
    ) async {
      final router = _shellRouter(withRetiredRoute: false);
      addTearDown(router.dispose);
      final localeCubit = _MockLocaleCubit();
      when(() => localeCubit.state).thenReturn(const LocaleState());
      final appearanceCubit = _MockAppearanceCubit();
      when(() => appearanceCubit.state).thenReturn(AppearanceMode.dark);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            goRouterProvider.overrideWithValue(router),
            _desktopLayoutOff,
            crashReportingServiceProvider.overrideWithValue(
              _RecordingCrashReportingService(),
            ),
            currentAuthStateProvider.overrideWithValue(
              AuthState.unauthenticated,
            ),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider<LocaleCubit>.value(value: localeCubit),
              BlocProvider<AppearanceCubit>.value(value: appearanceCubit),
              BlocProvider<TextSizeCubit>.value(
                value: _textSize(TextSize.extraLarge),
              ),
              BlocProvider<RequiredUpdateBloc>(
                create: (_) => _noRequiredUpdate(),
              ),
            ],
            child: const DivineMaterialApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scaler = MediaQuery.textScalerOf(tester.element(find.text('home')));
      expect(scaler.scale(10), TextSize.extraLarge.scaleFactor! * 10);
    });

    testWidgets('frames every route for the desktop layout', (tester) async {
      const pageKey = ValueKey('framed-page');
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const SizedBox.expand(key: pageKey),
          ),
        ],
      );
      addTearDown(router.dispose);
      final localeCubit = _MockLocaleCubit();
      when(() => localeCubit.state).thenReturn(const LocaleState());
      final appearanceCubit = _MockAppearanceCubit();
      when(() => appearanceCubit.state).thenReturn(AppearanceMode.dark);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            goRouterProvider.overrideWithValue(router),
            _desktopLayoutOff,
            crashReportingServiceProvider.overrideWithValue(
              _RecordingCrashReportingService(),
            ),
            currentAuthStateProvider.overrideWithValue(
              AuthState.unauthenticated,
            ),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider<LocaleCubit>.value(value: localeCubit),
              BlocProvider<AppearanceCubit>.value(value: appearanceCubit),
              BlocProvider<TextSizeCubit>.value(value: _textSize()),
              BlocProvider<RequiredUpdateBloc>(
                create: (_) => _noRequiredUpdate(),
              ),
            ],
            child: const DivineMaterialApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.ancestor(
          of: find.byKey(pageKey),
          matching: find.byType(DesktopFrame),
        ),
        findsOneWidget,
      );
      // Off: the page is told nothing changed.
      expect(
        DesktopLayoutScope.isActiveOf(tester.element(find.byKey(pageKey))),
        isFalse,
      );
    });

    testWidgets('hosts share delivery feedback above every route', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: '/page',
        routes: [GoRoute(path: '/page', builder: (_, _) => const SizedBox())],
      );
      addTearDown(router.dispose);
      final localeCubit = _MockLocaleCubit();
      when(() => localeCubit.state).thenReturn(const LocaleState());
      final appearanceCubit = _MockAppearanceCubit();
      when(() => appearanceCubit.state).thenReturn(AppearanceMode.dark);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            goRouterProvider.overrideWithValue(router),
            _desktopLayoutOff,
            crashReportingServiceProvider.overrideWithValue(
              _RecordingCrashReportingService(),
            ),
            currentAuthStateProvider.overrideWithValue(
              AuthState.unauthenticated,
            ),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider<LocaleCubit>.value(value: localeCubit),
              BlocProvider<AppearanceCubit>.value(value: appearanceCubit),
              BlocProvider<TextSizeCubit>.value(value: _textSize()),
              BlocProvider<RequiredUpdateBloc>(
                create: (_) => _noRequiredUpdate(),
              ),
            ],
            child: const DivineMaterialApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.ancestor(
          of: find.byType(Navigator),
          matching: find.byType(ShareDeliveryHost),
        ),
        findsOneWidget,
      );
    });

    testWidgets("lets every route read iOS's Reduce Motion", (tester) async {
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(reduceMotion: true);
      bool? routeDisablesAnimations;
      final router = GoRouter(
        initialLocation: '/page',
        routes: [
          GoRoute(
            path: '/page',
            builder: (context, _) {
              routeDisablesAnimations = MediaQuery.disableAnimationsOf(
                context,
              );
              return const SizedBox();
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      final localeCubit = _MockLocaleCubit();
      when(() => localeCubit.state).thenReturn(const LocaleState());
      final appearanceCubit = _MockAppearanceCubit();
      when(() => appearanceCubit.state).thenReturn(AppearanceMode.dark);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            goRouterProvider.overrideWithValue(router),
            _desktopLayoutOff,
            crashReportingServiceProvider.overrideWithValue(
              _RecordingCrashReportingService(),
            ),
            currentAuthStateProvider.overrideWithValue(
              AuthState.unauthenticated,
            ),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider<LocaleCubit>.value(value: localeCubit),
              BlocProvider<AppearanceCubit>.value(value: appearanceCubit),
              BlocProvider<TextSizeCubit>.value(value: _textSize()),
              BlocProvider<RequiredUpdateBloc>(
                create: (_) => _noRequiredUpdate(),
              ),
            ],
            child: const DivineMaterialApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(routeDisablesAnimations, isTrue);
    });

    testWidgets('opens a page once when its row is tapped twice in one frame', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: '/list',
        routes: [
          GoRoute(
            path: '/list',
            builder: (context, _) => TextButton(
              onPressed: () => unawaited(context.push('/page')),
              child: const Text('row'),
            ),
          ),
          GoRoute(path: '/page', builder: (_, _) => const Text('page')),
        ],
      );
      addTearDown(router.dispose);
      final localeCubit = _MockLocaleCubit();
      when(() => localeCubit.state).thenReturn(const LocaleState());
      final appearanceCubit = _MockAppearanceCubit();
      when(() => appearanceCubit.state).thenReturn(AppearanceMode.dark);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            goRouterProvider.overrideWithValue(router),
            _desktopLayoutOff,
            crashReportingServiceProvider.overrideWithValue(
              _RecordingCrashReportingService(),
            ),
            currentAuthStateProvider.overrideWithValue(
              AuthState.unauthenticated,
            ),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider<LocaleCubit>.value(value: localeCubit),
              BlocProvider<AppearanceCubit>.value(value: appearanceCubit),
              BlocProvider<TextSizeCubit>.value(value: _textSize()),
              BlocProvider<RequiredUpdateBloc>(
                create: (_) => _noRequiredUpdate(),
              ),
            ],
            child: const DivineMaterialApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('row'));
      await tester.tap(find.text('row'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.text('page', skipOffstage: false), findsOneWidget);
    });
  });

  group('PlatformBrightnessStatusBar', () {
    testWidgets('updates the overlay style when platform brightness changes', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;

      await tester.pumpWidget(
        const PlatformBrightnessStatusBar(child: SizedBox()),
      );

      SystemUiOverlayStyle overlayStyle() => tester
          .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .value;

      expect(overlayStyle(), VineTheme.statusBarStyle);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pump();

      expect(overlayStyle(), VineTheme.lightStatusBarStyle);
    });
  });
}
