import 'dart:async';

import 'package:app_update_repository/app_update_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/app_update/app_update.dart';
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/blocs/codec_heavy_surface/codec_heavy_surface_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/services/back_button_handler.dart';
import 'package:openvine/services/video_editor/native_render_task_registry.dart';
import 'package:openvine/startup/required_update_gate.dart';

class _MockRequiredUpdateRepository extends Mock
    implements RequiredUpdateRepository {}

class _MockAppUpdateBloc extends MockBloc<AppUpdateEvent, AppUpdateState>
    implements AppUpdateBloc {}

class _MockBackgroundPublishBloc
    extends MockBloc<BackgroundPublishEvent, BackgroundPublishState>
    implements BackgroundPublishBloc {}

class _FakeDraft extends Fake implements DivineVideoDraft {
  @override
  String get id => 'draft';
}

void main() {
  group(RequiredUpdateGate, () {
    late _MockRequiredUpdateRepository repository;
    late _MockBackgroundPublishBloc publishBloc;
    late CodecHeavySurfaceCubit codecCubit;
    late GoRouter router;

    void updateRequired({required bool required}) {
      when(() => repository.isUpdateRequired).thenReturn(required);
      when(() => repository.hasUpdate).thenReturn(true);
      when(() => repository.check()).thenAnswer(
        (_) async => required
            ? RequiredUpdateCheck.required
            : RequiredUpdateCheck.notRequired,
      );
    }

    void uploads(List<BackgroundUpload> uploads) => when(
      () => publishBloc.state,
    ).thenReturn(BackgroundPublishState(uploads: uploads));

    setUp(() {
      repository = _MockRequiredUpdateRepository();
      publishBloc = _MockBackgroundPublishBloc();
      uploads([]);
      router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const Text('home')),
          GoRoute(path: '/profile', builder: (_, _) => const Text('profile')),
          GoRoute(
            path: RoutePaths.videoEditor,
            builder: (_, _) => const Text('editor'),
          ),
          GoRoute(
            path: '/unsaved',
            builder: (_, _) =>
                const PopScope(canPop: false, child: Text('unsaved')),
          ),
          GoRoute(
            path: '/typing',
            builder: (_, _) => const Scaffold(body: TextField(autofocus: true)),
          ),
        ],
      );
      addTearDown(router.dispose);
    });

    Future<void> pumpApp(WidgetTester tester) async {
      codecCubit = CodecHeavySurfaceCubit();
      addTearDown(codecCubit.close);
      final appUpdateBloc = _MockAppUpdateBloc();
      when(() => appUpdateBloc.state).thenReturn(const AppUpdateState());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [goRouterProvider.overrideWithValue(router)],
          child: MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => RequiredUpdateBloc(repository: repository),
              ),
              BlocProvider<AppUpdateBloc>.value(value: appUpdateBloc),
              BlocProvider<BackgroundPublishBloc>.value(value: publishBloc),
              BlocProvider.value(value: codecCubit),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (_, child) => RequiredUpdateGate(child: child!),
            ),
          ),
        ),
      );
    }

    group('renders', () {
      testWidgets('the app while no update is required', (tester) async {
        updateRequired(required: false);

        await pumpApp(tester);
        await tester.pumpAndSettle();

        expect(find.text('home'), findsOneWidget);
        expect(find.byType(RequiredUpdateScreen), findsNothing);
      });

      testWidgets('only the update screen from the first frame when one is '
          'known', (tester) async {
        updateRequired(required: true);

        await pumpApp(tester);

        expect(find.byType(RequiredUpdateScreen), findsOneWidget);
        expect(find.byType(Navigator), findsNothing);
      });

      testWidgets('the update screen over whatever page is open, and that '
          'page again once the requirement is lifted', (tester) async {
        updateRequired(required: false);
        await pumpApp(tester);
        router.go('/profile');
        await tester.pumpAndSettle();
        expect(find.text('profile'), findsOneWidget);

        updateRequired(required: true);
        await tester.pump(const Duration(minutes: 1));
        await tester.pumpAndSettle();
        expect(find.byType(RequiredUpdateScreen), findsOneWidget);
        expect(find.text('profile'), findsNothing);

        updateRequired(required: false);
        await tester.pump(const Duration(minutes: 1));
        await tester.pumpAndSettle();
        expect(find.byType(RequiredUpdateScreen), findsNothing);
        expect(find.text('profile'), findsOneWidget);
      });

      testWidgets('the update screen when a link opens while it blocks', (
        tester,
      ) async {
        updateRequired(required: true);
        await pumpApp(tester);

        router.go('/profile');
        await tester.pumpAndSettle();

        expect(find.byType(RequiredUpdateScreen), findsOneWidget);
        expect(find.text('profile'), findsNothing);
      });
    });

    group('checks', () {
      int checks() => verify(() => repository.check()).callCount;

      testWidgets('after the first frame, not before it', (tester) async {
        updateRequired(required: false);
        var checksDuringBuild = 0;
        when(() => repository.check()).thenAnswer((_) async {
          if (tester.binding.schedulerPhase.name == 'persistentCallbacks') {
            checksDuringBuild++;
          }
          return RequiredUpdateCheck.notRequired;
        });

        await pumpApp(tester);
        await tester.pump();

        expect(checks(), equals(1));
        expect(checksDuringBuild, equals(0));
      });

      testWidgets('while the app is on screen and when it comes back', (
        tester,
      ) async {
        updateRequired(required: false);
        await pumpApp(tester);
        await tester.pump();
        expect(checks(), equals(1));

        await tester.pump(const Duration(minutes: 1));
        expect(checks(), equals(1));

        const [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ].forEach(tester.binding.handleAppLifecycleStateChanged);
        await tester.pump(const Duration(minutes: 10));
        verifyNever(() => repository.check());

        const [
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ].forEach(tester.binding.handleAppLifecycleStateChanged);
        await tester.pump();
        expect(checks(), equals(1));
      });
    });

    group('waits', () {
      /// Expects an update that becomes required after [start] to leave the app
      /// alone, and the update screen to appear once [finish] ends the work.
      Future<void> expectWaitsFor(
        WidgetTester tester, {
        required void Function() start,
        required void Function() finish,
      }) async {
        updateRequired(required: false);
        await pumpApp(tester);
        start();
        await tester.pumpAndSettle();

        updateRequired(required: true);
        await tester.pump(const Duration(minutes: 1));
        await tester.pump(const Duration(seconds: 10));
        expect(find.byType(RequiredUpdateScreen), findsNothing);

        finish();
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(find.byType(RequiredUpdateScreen), findsOneWidget);
      }

      testWidgets('while the video editor is open', (tester) async {
        await expectWaitsFor(
          tester,
          start: () => router.go(RoutePaths.videoEditor),
          finish: () => router.go('/home'),
        );
      });

      testWidgets('while the camera is open', (tester) async {
        await expectWaitsFor(
          tester,
          start: () => codecCubit.enter(),
          finish: () => codecCubit.exit(),
        );
      });

      testWidgets('while a video uploads', (tester) async {
        await expectWaitsFor(
          tester,
          start: () => uploads([
            BackgroundUpload(draft: _FakeDraft(), result: null, progress: 0.5),
          ]),
          finish: () => uploads([]),
        );
      });

      testWidgets('while a video is exported', (tester) async {
        final export = Completer<void>();
        await expectWaitsFor(
          tester,
          start: () => unawaited(
            NativeRenderTaskRegistry.track('export', () => export.future),
          ),
          finish: export.complete,
        );
      });

      testWidgets('while a page has unsaved changes', (tester) async {
        await expectWaitsFor(
          tester,
          start: () => router.go('/unsaved'),
          finish: () => router.go('/home'),
        );
      });

      testWidgets('while a dialog is open', (tester) async {
        final navigator = router.routerDelegate.navigatorKey;
        await expectWaitsFor(
          tester,
          start: () => unawaited(
            showDialog<void>(
              context: navigator.currentContext!,
              builder: (_) => const Text('dialog'),
            ),
          ),
          finish: () => navigator.currentState!.pop(),
        );
      });

      testWidgets('while someone types', (tester) async {
        await expectWaitsFor(
          tester,
          start: () => router.go('/typing'),
          finish: () => FocusManager.instance.primaryFocus?.unfocus(),
        );
      });
    });

    group('back button', () {
      testWidgets('leaves the app only while the update screen shows', (
        tester,
      ) async {
        updateRequired(required: true);
        await pumpApp(tester);
        await tester.pump();
        expect(BackButtonHandler.leavesApp, isTrue);

        updateRequired(required: false);
        await tester.pump(const Duration(minutes: 1));
        await tester.pumpAndSettle();
        expect(BackButtonHandler.leavesApp, isFalse);
      });
    });
  });
}
