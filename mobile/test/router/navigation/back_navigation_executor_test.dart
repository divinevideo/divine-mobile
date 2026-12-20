// ABOUTME: Tests executeBackAction against live GoRouter and Navigator trees
// ABOUTME: Verifies PopScope, nested shells, dialogs, and empty-match safety

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/navigation/back_action.dart';
import 'package:openvine/router/navigation/back_navigation_executor.dart';
import 'package:openvine/router/providers/tab_history_provider.dart';

class _RecordingTabHistory extends TabHistory {
  int navigateBackCalls = 0;

  @override
  List<int> build() => [0, 1];

  @override
  bool navigateBack() {
    navigateBackCalls++;
    return super.navigateBack();
  }
}

void main() {
  Future<({GoRouter router, _RecordingTabHistory tabHistory})> pumpRouterApp(
    WidgetTester tester,
    GoRouter router,
  ) async {
    late _RecordingTabHistory tabHistory;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [tabHistoryProvider.overrideWith(_RecordingTabHistory.new)],
        child: Consumer(
          builder: (context, ref, _) {
            tabHistory =
                ref.read(tabHistoryProvider.notifier) as _RecordingTabHistory;
            return MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (router: router, tabHistory: tabHistory);
  }

  group('executeBackAction', () {
    group('BackPop with PopScope', () {
      testWidgets(
        'keeps a pushed route open and invokes onPopInvokedWithResult(false) '
        'when PopScope.canPop is false',
        (tester) async {
          final invocations = <bool>[];
          final router = GoRouter(
            initialLocation: '/home',
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const Scaffold(body: Text('home')),
              ),
              GoRoute(
                path: '/busy',
                builder: (_, _) => PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, _) =>
                      invocations.add(didPop),
                  child: const Scaffold(body: Text('busy')),
                ),
              ),
            ],
          );
          addTearDown(router.dispose);

          final app = await pumpRouterApp(tester, router);
          var popped = false;
          unawaited(
            router.push<void>('/busy').whenComplete(() => popped = true),
          );
          await tester.pumpAndSettle();
          expect(find.text('busy'), findsOneWidget);

          final handled = await executeBackAction(
            const BackPop(),
            router: app.router,
            tabHistory: app.tabHistory,
          );
          await tester.pumpAndSettle();

          expect(handled, isTrue);
          expect(popped, isFalse);
          expect(invocations, equals([false]));
          expect(find.text('busy'), findsOneWidget);
          expect(
            router.routerDelegate.currentConfiguration.last.matchedLocation,
            equals('/busy'),
          );
        },
      );

      testWidgets(
        'pops a pushed route and invokes onPopInvokedWithResult(true) '
        'when PopScope.canPop is true',
        (tester) async {
          final prevReflects = GoRouter.optionURLReflectsImperativeAPIs;
          GoRouter.optionURLReflectsImperativeAPIs = true;
          addTearDown(
            () => GoRouter.optionURLReflectsImperativeAPIs = prevReflects,
          );

          final invocations = <bool>[];
          final router = GoRouter(
            initialLocation: '/home',
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const Scaffold(body: Text('home')),
              ),
              GoRoute(
                path: '/ready',
                builder: (_, _) => PopScope(
                  onPopInvokedWithResult: (didPop, _) =>
                      invocations.add(didPop),
                  child: const Scaffold(body: Text('ready')),
                ),
              ),
            ],
          );
          addTearDown(router.dispose);

          final app = await pumpRouterApp(tester, router);
          var popped = false;
          unawaited(
            router.push<void>('/ready').whenComplete(() => popped = true),
          );
          await tester.pumpAndSettle();
          expect(
            router.routeInformationProvider.value.uri.toString(),
            equals('/ready'),
          );

          final handled = await executeBackAction(
            const BackPop(),
            router: app.router,
            tabHistory: app.tabHistory,
          );
          // Eager sync must update routeInformationProvider immediately, even
          // before the next frame renders.
          expect(
            router.routeInformationProvider.value.uri.toString(),
            equals('/home'),
          );
          await tester.pumpAndSettle();

          expect(handled, isTrue);
          expect(popped, isTrue);
          expect(invocations, equals([true]));
          expect(find.text('home'), findsOneWidget);
          expect(find.text('ready'), findsNothing);
        },
      );

      testWidgets('pops a pushed route without PopScope normally', (
        tester,
      ) async {
        final router = GoRouter(
          initialLocation: '/home',
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('home')),
            ),
            GoRoute(
              path: '/detail',
              builder: (_, _) => const Scaffold(body: Text('detail')),
            ),
          ],
        );
        addTearDown(router.dispose);

        final app = await pumpRouterApp(tester, router);
        var popped = false;
        unawaited(
          router.push<void>('/detail').whenComplete(() => popped = true),
        );
        await tester.pumpAndSettle();

        final handled = await executeBackAction(
          const BackPop(),
          router: app.router,
          tabHistory: app.tabHistory,
        );
        await tester.pumpAndSettle();

        expect(handled, isTrue);
        expect(popped, isTrue);
        expect(find.text('home'), findsOneWidget);
        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/home'),
        );
      });

      testWidgets(
        'preserves navigation triggered inside onPopInvokedWithResult',
        (tester) async {
          late GoRouter router;
          router = GoRouter(
            initialLocation: '/home',
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const Scaffold(body: Text('home')),
              ),
              GoRoute(
                path: '/redirect-on-pop',
                builder: (_, _) => PopScope(
                  onPopInvokedWithResult: (didPop, _) {
                    if (didPop) router.go('/elsewhere');
                  },
                  child: const Scaffold(body: Text('redirect-on-pop')),
                ),
              ),
              GoRoute(
                path: '/elsewhere',
                builder: (_, _) => const Scaffold(body: Text('elsewhere')),
              ),
            ],
          );
          addTearDown(router.dispose);

          final app = await pumpRouterApp(tester, router);
          unawaited(router.push<void>('/redirect-on-pop'));
          await tester.pumpAndSettle();

          final handled = await executeBackAction(
            const BackPop(),
            router: app.router,
            tabHistory: app.tabHistory,
          );
          await tester.pumpAndSettle();

          expect(handled, isTrue);
          expect(find.text('elsewhere'), findsOneWidget);
          expect(
            router.routeInformationProvider.value.uri.toString(),
            equals('/elsewhere'),
          );
        },
      );

      testWidgets('returns false when nothing can pop and no PopScope blocks', (
        tester,
      ) async {
        final router = GoRouter(
          initialLocation: '/home',
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('home')),
            ),
          ],
        );
        addTearDown(router.dispose);

        final app = await pumpRouterApp(tester, router);

        final handled = await executeBackAction(
          const BackPop(),
          router: app.router,
          tabHistory: app.tabHistory,
        );

        expect(handled, isFalse);
      });
    });

    group('nested StatefulShellRoute and dialogs', () {
      testWidgets('respects PopScope on a route pushed inside a shell branch', (
        tester,
      ) async {
        final rootKey = GlobalKey<NavigatorState>(debugLabel: 'test-root');
        final branchKey = GlobalKey<NavigatorState>(debugLabel: 'test-branch');
        final canPopNotifier = ValueNotifier<bool>(false);
        addTearDown(canPopNotifier.dispose);
        final invocations = <bool>[];

        final router = GoRouter(
          navigatorKey: rootKey,
          initialLocation: '/tab',
          routes: [
            StatefulShellRoute.indexedStack(
              builder: (_, _, shell) => shell,
              branches: [
                StatefulShellBranch(
                  navigatorKey: branchKey,
                  routes: [
                    GoRoute(
                      path: '/tab',
                      builder: (_, _) => const Scaffold(body: Text('tab-root')),
                      routes: [
                        GoRoute(
                          path: 'child',
                          builder: (_, _) => ValueListenableBuilder<bool>(
                            valueListenable: canPopNotifier,
                            builder: (_, canPop, _) => PopScope(
                              canPop: canPop,
                              onPopInvokedWithResult: (didPop, _) =>
                                  invocations.add(didPop),
                              child: const Scaffold(body: Text('tab-child')),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);

        final app = await pumpRouterApp(tester, router);
        router.go('/tab/child');
        await tester.pumpAndSettle();
        expect(find.text('tab-child'), findsOneWidget);

        // Blocked while canPop is false.
        final blocked = await executeBackAction(
          const BackPop(),
          router: app.router,
          tabHistory: app.tabHistory,
        );
        await tester.pumpAndSettle();

        expect(blocked, isTrue);
        expect(invocations, equals([false]));
        expect(find.text('tab-child'), findsOneWidget);

        // Allowed once canPop flips to true.
        canPopNotifier.value = true;
        await tester.pump();

        final popped = await executeBackAction(
          const BackPop(),
          router: app.router,
          tabHistory: app.tabHistory,
        );
        await tester.pumpAndSettle();

        expect(popped, isTrue);
        expect(invocations, equals([false, true]));
        expect(find.text('tab-root'), findsOneWidget);
        expect(find.text('tab-child'), findsNothing);
      });

      testWidgets('respects PopScope on a root dialog shown above a shell', (
        tester,
      ) async {
        final rootKey = GlobalKey<NavigatorState>(debugLabel: 'dialog-root');
        final branchKey = GlobalKey<NavigatorState>(
          debugLabel: 'dialog-branch',
        );
        final canPopNotifier = ValueNotifier<bool>(false);
        addTearDown(canPopNotifier.dispose);
        final invocations = <bool>[];

        final router = GoRouter(
          navigatorKey: rootKey,
          initialLocation: '/tab',
          routes: [
            StatefulShellRoute.indexedStack(
              builder: (_, _, shell) => shell,
              branches: [
                StatefulShellBranch(
                  navigatorKey: branchKey,
                  routes: [
                    GoRoute(
                      path: '/tab',
                      builder: (_, _) => const Scaffold(body: Text('tab-root')),
                    ),
                  ],
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);

        final app = await pumpRouterApp(tester, router);
        unawaited(
          showDialog<void>(
            context: rootKey.currentContext!,
            builder: (_) => ValueListenableBuilder<bool>(
              valueListenable: canPopNotifier,
              builder: (_, canPop, _) => PopScope(
                canPop: canPop,
                onPopInvokedWithResult: (didPop, _) => invocations.add(didPop),
                child: const AlertDialog(content: Text('busy-dialog')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('busy-dialog'), findsOneWidget);

        final blocked = await executeBackAction(
          const BackPop(),
          router: app.router,
          tabHistory: app.tabHistory,
        );
        await tester.pumpAndSettle();

        expect(blocked, isTrue);
        expect(invocations, equals([false]));
        expect(find.text('busy-dialog'), findsOneWidget);

        canPopNotifier.value = true;
        await tester.pump();

        final popped = await executeBackAction(
          const BackPop(),
          router: app.router,
          tabHistory: app.tabHistory,
        );
        await tester.pumpAndSettle();

        expect(popped, isTrue);
        expect(invocations, equals([false, true]));
        expect(find.text('busy-dialog'), findsNothing);
        expect(find.text('tab-root'), findsOneWidget);
      });

      testWidgets('respects PopScope on a branch-navigator modal sheet', (
        tester,
      ) async {
        final rootKey = GlobalKey<NavigatorState>(debugLabel: 'sheet-root');
        final branchKey = GlobalKey<NavigatorState>(debugLabel: 'sheet-branch');
        final canPopNotifier = ValueNotifier<bool>(false);
        addTearDown(canPopNotifier.dispose);
        final invocations = <bool>[];

        final router = GoRouter(
          navigatorKey: rootKey,
          initialLocation: '/tab',
          routes: [
            StatefulShellRoute.indexedStack(
              builder: (_, _, shell) => shell,
              branches: [
                StatefulShellBranch(
                  navigatorKey: branchKey,
                  routes: [
                    GoRoute(
                      path: '/tab',
                      builder: (_, _) => const Scaffold(body: Text('tab-root')),
                    ),
                  ],
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);

        final app = await pumpRouterApp(tester, router);
        unawaited(
          showModalBottomSheet<void>(
            context: branchKey.currentContext!,
            builder: (_) => ValueListenableBuilder<bool>(
              valueListenable: canPopNotifier,
              builder: (_, canPop, _) => PopScope(
                canPop: canPop,
                onPopInvokedWithResult: (didPop, _) => invocations.add(didPop),
                child: const SizedBox(height: 120, child: Text('branch-sheet')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('branch-sheet'), findsOneWidget);

        final blocked = await executeBackAction(
          const BackPop(),
          router: app.router,
          tabHistory: app.tabHistory,
        );
        await tester.pumpAndSettle();

        expect(blocked, isTrue);
        expect(invocations, equals([false]));
        expect(find.text('branch-sheet'), findsOneWidget);

        canPopNotifier.value = true;
        await tester.pump();

        final popped = await executeBackAction(
          const BackPop(),
          router: app.router,
          tabHistory: app.tabHistory,
        );
        await tester.pumpAndSettle();

        expect(popped, isTrue);
        expect(invocations, equals([false, true]));
        expect(find.text('branch-sheet'), findsNothing);
        expect(find.text('tab-root'), findsOneWidget);
      });
    });

    group('root route with PopScope(canPop: false)', () {
      testWidgets(
        'holds BackUnhandled and invokes PopScope instead of exiting',
        (tester) async {
          final invocations = <bool>[];
          final router = GoRouter(
            initialLocation: '/root-busy',
            routes: [
              GoRoute(
                path: '/root-busy',
                builder: (_, _) => PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, _) =>
                      invocations.add(didPop),
                  child: const Scaffold(body: Text('root-busy')),
                ),
              ),
            ],
          );
          addTearDown(router.dispose);

          final app = await pumpRouterApp(tester, router);

          final handled = await executeBackAction(
            const BackUnhandled(),
            router: app.router,
            tabHistory: app.tabHistory,
          );
          await tester.pumpAndSettle();

          expect(handled, isTrue);
          expect(invocations, equals([false]));
          expect(find.text('root-busy'), findsOneWidget);
        },
      );

      testWidgets(
        'holds BackGoTo without navigating or consuming tab history',
        (tester) async {
          final invocations = <bool>[];
          final router = GoRouter(
            initialLocation: '/busy-tab',
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const Scaffold(body: Text('home')),
              ),
              GoRoute(
                path: '/busy-tab',
                builder: (_, _) => PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, _) =>
                      invocations.add(didPop),
                  child: const Scaffold(body: Text('busy-tab')),
                ),
              ),
            ],
          );
          addTearDown(router.dispose);

          final app = await pumpRouterApp(tester, router);
          expect(app.tabHistory.getPreviousTab(), equals(0));

          final handled = await executeBackAction(
            const BackGoTo('/home', consumesTabHistory: true),
            router: app.router,
            tabHistory: app.tabHistory,
          );
          await tester.pumpAndSettle();

          expect(handled, isTrue);
          expect(invocations, equals([false]));
          expect(find.text('busy-tab'), findsOneWidget);
          expect(find.text('home'), findsNothing);
          expect(app.tabHistory.navigateBackCalls, isZero);
          expect(
            app.tabHistory.getPreviousTab(),
            equals(0),
            reason: 'tab history must stay intact when PopScope holds back',
          );
        },
      );

      testWidgets(
        'executes BackGoTo and consumes tab history when no PopScope blocks',
        (tester) async {
          final router = GoRouter(
            initialLocation: '/tab',
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const Scaffold(body: Text('home')),
              ),
              GoRoute(
                path: '/tab',
                builder: (_, _) => const Scaffold(body: Text('tab')),
              ),
            ],
          );
          addTearDown(router.dispose);

          final app = await pumpRouterApp(tester, router);

          final handled = await executeBackAction(
            const BackGoTo('/home', consumesTabHistory: true),
            router: app.router,
            tabHistory: app.tabHistory,
          );
          await tester.pumpAndSettle();

          expect(handled, isTrue);
          expect(app.tabHistory.navigateBackCalls, equals(1));
          expect(find.text('home'), findsOneWidget);
        },
      );
    });

    group('empty match list safety', () {
      testWidgets(
        'respects PopScope and pops a dialog above an unmatched error page '
        'without throwing',
        (tester) async {
          final rootKey = GlobalKey<NavigatorState>(debugLabel: 'error-root');
          final canPopNotifier = ValueNotifier<bool>(false);
          addTearDown(canPopNotifier.dispose);
          final invocations = <bool>[];

          final router = GoRouter(
            navigatorKey: rootKey,
            initialLocation: '/does-not-exist',
            errorBuilder: (_, _) => const Scaffold(body: Text('not-found')),
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const Scaffold(body: Text('home')),
              ),
            ],
          );
          addTearDown(router.dispose);

          final app = await pumpRouterApp(tester, router);
          expect(router.routerDelegate.currentConfiguration.matches, isEmpty);

          unawaited(
            showDialog<void>(
              context: rootKey.currentContext!,
              builder: (_) => ValueListenableBuilder<bool>(
                valueListenable: canPopNotifier,
                builder: (_, canPop, _) => PopScope(
                  canPop: canPop,
                  onPopInvokedWithResult: (didPop, _) =>
                      invocations.add(didPop),
                  child: const AlertDialog(content: Text('error-dialog')),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final blocked = await executeBackAction(
            const BackPop(),
            router: app.router,
            tabHistory: app.tabHistory,
          );
          await tester.pumpAndSettle();

          expect(blocked, isTrue);
          expect(invocations, equals([false]));
          expect(find.text('error-dialog'), findsOneWidget);

          canPopNotifier.value = true;
          await tester.pump();

          final popped = await executeBackAction(
            const BackPop(),
            router: app.router,
            tabHistory: app.tabHistory,
          );
          await tester.pumpAndSettle();

          expect(popped, isTrue);
          expect(invocations, equals([false, true]));
          expect(find.text('error-dialog'), findsNothing);
          expect(find.text('not-found'), findsOneWidget);
        },
      );
    });
  });
}
