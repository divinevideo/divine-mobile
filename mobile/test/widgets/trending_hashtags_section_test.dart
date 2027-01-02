// ABOUTME: Tests for TrendingHashtagsSection widget extracted from ExploreScreen
// ABOUTME: Verifies hashtag display, loading state, and tap navigation

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/hashtag_screen_router.dart';
import 'package:openvine/widgets/trending_hashtags_section.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/go_router.dart';

void main() {
  group('TrendingHashtagsSection', () {
    String? tappedHashtag;

    setUp(() {
      tappedHashtag = null;
    });

    Widget buildTestWidget({
      List<String> hashtags = const [],
      bool isLoading = false,
      Widget? leading,
      void Function(String)? onHashtagTap,
    }) {
      return MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TrendingHashtagsSection(
            hashtags: hashtags,
            isLoading: isLoading,
            leading: leading,
            onHashtagTap:
                onHashtagTap ??
                (hashtag) {
                  tappedHashtag = hashtag;
                },
          ),
        ),
      );
    }

    testWidgets('displays title "Trending"', (tester) async {
      await tester.pumpWidget(buildTestWidget(hashtags: ['funny', 'cats']));

      expect(find.text('Trending'), findsOneWidget);
    });

    testWidgets('displays loading placeholder when isLoading is true', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget(hashtags: [], isLoading: true));

      expect(find.text('Loading hashtags...'), findsOneWidget);
    });

    testWidgets(
      'leaves room for the leading control without claiming empty trends are loading',
      (tester) async {
        await tester.pumpWidget(buildTestWidget(hashtags: []));

        expect(find.text('Loading hashtags...'), findsNothing);
        expect(find.text('Trending'), findsNothing);
      },
    );

    testWidgets('displays hashtags with # prefix', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(hashtags: ['funny', 'cats', 'dogs']),
      );

      expect(find.text('#funny'), findsOneWidget);
      expect(find.text('#cats'), findsOneWidget);
      expect(find.text('#dogs'), findsOneWidget);
    });

    testWidgets('hashtags are displayed in horizontal scrollable list', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(hashtags: ['tag1', 'tag2', 'tag3', 'tag4', 'tag5']),
      );

      // Find the ListView
      final listViewFinder = find.byType(ListView);
      expect(listViewFinder, findsOneWidget);

      // Verify it's horizontal
      final listView = tester.widget<ListView>(listViewFinder);
      expect(listView.scrollDirection, Axis.horizontal);
    });

    testWidgets('renders leading control before trending hashtags', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          leading: const SizedBox(
            key: Key('popular-source-toggle'),
            width: 120,
            child: Text('New'),
          ),
          hashtags: ['art'],
        ),
      );

      final toggleTopLeft = tester.getTopLeft(
        find.byKey(const Key('popular-source-toggle')),
      );
      final titleTopLeft = tester.getTopLeft(find.text('Trending'));

      expect(toggleTopLeft.dx, lessThan(titleTopLeft.dx));
      expect(find.text('#art'), findsOneWidget);
    });

    testWidgets('tapping hashtag calls onHashtagTap callback', (tester) async {
      await tester.pumpWidget(buildTestWidget(hashtags: ['funny', 'cats']));

      // Tap on the first hashtag
      await tester.tap(find.text('#funny'));
      await tester.pumpAndSettle();

      expect(tappedHashtag, equals('funny'));
    });

    testWidgets('tapping hashtag opens its route without a callback', (
      tester,
    ) async {
      final path = HashtagScreenRouter.pathForTag('funny');
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(
              body: TrendingHashtagsSection(hashtags: ['funny']),
            ),
          ),
          GoRoute(
            path: path,
            builder: (context, state) => const Scaffold(
              body: Text('opened hashtag feed'),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('#funny'));
      await tester.pumpAndSettle();

      expect(find.text('opened hashtag feed'), findsOneWidget);
    });

    testWidgets('logs a rejected hashtag route push instead of leaking it', (
      tester,
    ) async {
      final logCapture = LogCaptureService();
      await logCapture.clearAllLogs();
      addTearDown(logCapture.clearAllLogs);
      final router = MockGoRouter();
      when(
        () => router.push<void>(any()),
      ).thenAnswer((_) => Future<void>.error(Exception('route failed')));

      await tester.pumpWidget(
        MockGoRouterProvider(
          goRouter: router,
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: TrendingHashtagsSection(hashtags: ['funny']),
            ),
          ),
        ),
      );
      await tester.tap(find.text('#funny'));
      await tester.pump();

      verify(
        () => router.push<void>(HashtagScreenRouter.pathForTag('funny')),
      ).called(1);
      expect(tester.takeException(), isNull);
      final failures = logCapture
          .getRecentLogs()
          .where((entry) => entry.name == 'TrendingHashtagsSection')
          .toList();
      expect(failures, hasLength(1));
      expect(failures.single.level, LogLevel.error);
      expect(failures.single.category, LogCategory.ui);
      expect(
        failures.single.message,
        'Failed to open hashtag feed: Exception: route failed',
      );
    });

    testWidgets('hashtag chips have correct styling', (tester) async {
      await tester.pumpWidget(buildTestWidget(hashtags: ['test']));

      // Find the container with hashtag
      final containerFinder = find.ancestor(
        of: find.text('#test'),
        matching: find.byType(Container),
      );
      expect(containerFinder, findsWidgets);
    });

    group('chip tap area', () {
      Finder pillOf(String hashtag) => find.ancestor(
        of: find.text('#$hashtag'),
        matching: find.byType(Container),
      );

      testWidgets('takes taps above and below the 28dp pill', (tester) async {
        final tapped = <String>[];
        await tester.pumpWidget(
          buildTestWidget(hashtags: ['funny'], onHashtagTap: tapped.add),
        );
        final row = tester.getRect(find.byType(TrendingHashtagsSection));
        final pill = tester.getRect(pillOf('funny'));
        expect(row.height, equals(52));
        expect(pill.height, equals(28));
        expect(pill.center.dy, equals(row.center.dy));

        await tester.tapAt(Offset(pill.center.dx, row.top + 4));
        await tester.tapAt(Offset(pill.center.dx, row.bottom - 4));

        expect(tapped, equals(['funny', 'funny']));
      });

      testWidgets('gives a tap between two pills to the nearer one', (
        tester,
      ) async {
        final tapped = <String>[];
        await tester.pumpWidget(
          buildTestWidget(hashtags: ['cats', 'dogs'], onHashtagTap: tapped.add),
        );
        final cats = tester.getRect(pillOf('cats'));
        final dogs = tester.getRect(pillOf('dogs'));
        expect(dogs.left - cats.right, moreOrLessEquals(8));

        await tester.tapAt(Offset(cats.right + 2, cats.center.dy));
        await tester.tapAt(Offset(dogs.left - 2, dogs.center.dy));

        expect(tapped, equals(['cats', 'dogs']));
      });

      testWidgets('is at least 48x48dp for a one-letter hashtag', (
        tester,
      ) async {
        await tester.pumpWidget(buildTestWidget(hashtags: ['x']));

        final target = tester.getSemantics(find.text('#x')).rect;

        expect(target.width, greaterThanOrEqualTo(48));
        expect(target.height, greaterThanOrEqualTo(48));
      });
    });

    group('taps before the next frame', () {
      Future<GoRouter> pumpRow(WidgetTester tester, List<String> tags) async {
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) =>
                  Scaffold(body: TrendingHashtagsSection(hashtags: tags)),
            ),
            GoRoute(
              path: HashtagScreenRouter.path,
              builder: (context, state) => Scaffold(
                body: Text('opened ${state.pathParameters['tag']}'),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
            builder: guardPagePushes(router),
          ),
        );
        await tester.pumpAndSettle();
        return router;
      }

      testWidgets(
        'a second tap opens no second feed, so one Back returns to the row',
        (tester) async {
          final router = await pumpRow(tester, const ['funny']);

          await tester.tap(find.text('#funny'));
          await tester.tap(find.text('#funny'));
          await tester.pumpAndSettle();
          expect(
            find.text('opened funny', skipOffstage: false),
            findsOneWidget,
          );

          router.pop();
          await tester.pumpAndSettle();

          expect(find.text('opened funny', skipOffstage: false), findsNothing);
          expect(find.text('#funny'), findsOneWidget);
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.iOS,
        }),
      );

      // A tap belongs to the widget its finger went down on, so a finger that
      // landed before the feed was drawn still lifts onto the chip.
      testWidgets(
        'a second finger lifted after the feed is drawn opens no second feed',
        (tester) async {
          await pumpRow(tester, const ['funny']);
          final chip = tester.getCenter(find.text('#funny'));

          await tester.tap(find.text('#funny'));
          final second = await tester.startGesture(chip);
          await tester.pump();
          await second.up();
          await tester.pumpAndSettle();

          expect(
            find.text('opened funny', skipOffstage: false),
            findsOneWidget,
          );
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.iOS,
        }),
      );

      testWidgets(
        'a tap on another chip in the same frame is dropped',
        (tester) async {
          await pumpRow(tester, const ['aaa', 'bbb']);

          await tester.tap(find.text('#aaa'));
          await tester.tap(find.text('#bbb'));
          await tester.pumpAndSettle();

          expect(find.text('opened aaa', skipOffstage: false), findsOneWidget);
          expect(find.text('opened bbb', skipOffstage: false), findsNothing);
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.iOS,
        }),
      );
    });
  });
}
