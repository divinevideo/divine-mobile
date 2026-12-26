import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/router/crash_navigation_recorder.dart';

import '../helpers/test_pubkeys.dart';

class _RecordingReporter extends SilentCrashReporter {
  final logs = <String>[];
  final keys = <String, Object>{};

  @override
  void log(String message) => logs.add(message);

  @override
  Future<void> setCustomKey(String key, Object value) async =>
      keys[key] = value;
}

void main() {
  group(CrashNavigationRecorder, () {
    late _RecordingReporter reporter;
    late GoRouter router;

    Future<void> pumpApp(WidgetTester tester) async {
      reporter = _RecordingReporter();
      final recorder = CrashNavigationRecorder(reporter);
      Widget screen(BuildContext _, GoRouterState _) => const Scaffold();
      router = GoRouter(
        initialLocation: '/home',
        observers: [recorder],
        routes: [
          StatefulShellRoute.indexedStack(
            notifyRootObserver: false,
            builder: (_, _, shell) => shell,
            branches: [
              for (final path in ['/home', '/inbox'])
                StatefulShellBranch(
                  routes: [GoRoute(path: path, builder: screen)],
                ),
            ],
          ),
          GoRoute(path: '/profile/:npub', builder: screen),
        ],
      );
      addTearDown(router.dispose);
      router.routerDelegate.addListener(
        () => recorder.recordMatches(
          router.routerDelegate.currentConfiguration,
        ),
      );
      await tester.pumpWidget(
        MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
    }

    NavigatorState rootNavigator() =>
        router.routerDelegate.navigatorKey.currentState!;

    testWidgets('names screens by route pattern, never by location', (
      tester,
    ) async {
      await pumpApp(tester);
      final pubkey = testPubkeyFromSeed(1);

      router.go('/profile/$pubkey');
      await tester.pumpAndSettle();

      expect(
        reporter.logs,
        equals(['Screen: /home', 'Screen: /profile/:npub']),
      );
      expect(
        reporter.keys[CrashNavigationRecorder.screenKey],
        equals('/profile/:npub'),
      );
      expect('${reporter.logs}${reporter.keys}', isNot(contains(pubkey)));
    });

    testWidgets('follows a tab change, a push and the way back', (
      tester,
    ) async {
      await pumpApp(tester);

      router.go('/inbox');
      await tester.pumpAndSettle();
      router.push('/profile/x').ignore();
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();

      expect(
        reporter.logs,
        equals([
          'Screen: /home',
          'Screen: /inbox',
          'Screen: /profile/:npub',
          'Screen: /inbox',
        ]),
      );
    });

    testWidgets('records one profile opened from another, but not a '
        'refresh', (tester) async {
      await pumpApp(tester);

      router.push('/profile/a').ignore();
      await tester.pumpAndSettle();
      router.push('/profile/b').ignore();
      await tester.pumpAndSettle();
      router.refresh();
      await tester.pumpAndSettle();

      expect(
        reporter.logs,
        equals([
          'Screen: /home',
          'Screen: /profile/:npub',
          'Screen: /profile/:npub',
        ]),
      );
    });

    test('starts with nothing open above the screen', () {
      final reporter = _RecordingReporter();

      CrashNavigationRecorder(reporter);

      expect(
        reporter.keys,
        equals({CrashNavigationRecorder.overlaysKey: 'none'}),
      );
    });

    testWidgets('does not quote an address no route matches', (tester) async {
      await pumpApp(tester);

      router.go('/nowhere/private');
      await tester.pumpAndSettle();

      expect(reporter.logs.last, equals('Screen: error'));
    });

    testWidgets('lists what is open above the screen', (tester) async {
      await pumpApp(tester);

      rootNavigator()
          .push<void>(
            MaterialPageRoute(
              settings: const RouteSettings(name: 'video_text_editor'),
              builder: (_) => const Scaffold(),
            ),
          )
          .ignore();
      await tester.pumpAndSettle();
      rootNavigator()
          .push<void>(
            DialogRoute(
              context: rootNavigator().context,
              builder: (_) => const SizedBox(),
            ),
          )
          .ignore();
      await tester.pumpAndSettle();

      expect(
        reporter.keys[CrashNavigationRecorder.overlaysKey],
        equals('video_text_editor > DialogRoute<void>'),
      );

      rootNavigator().pop();
      rootNavigator().pop();
      await tester.pumpAndSettle();

      expect(
        reporter.keys[CrashNavigationRecorder.overlaysKey],
        equals('none'),
      );
      expect(
        reporter.logs.skip(1),
        equals([
          'Opened video_text_editor',
          'Opened DialogRoute<void>',
          'Closed DialogRoute<void>',
          'Closed video_text_editor',
        ]),
      );
    });

    testWidgets('gives the kind of a route whose name is not a fixed '
        'word', (tester) async {
      await pumpApp(tester);

      rootNavigator()
          .push<void>(
            MaterialPageRoute(
              settings: const RouteSettings(name: 'chat with user42'),
              builder: (_) => const Scaffold(),
            ),
          )
          .ignore();
      await tester.pumpAndSettle();

      expect(reporter.logs.last, equals('Opened MaterialPageRoute<void>'));
    });
  });
}
