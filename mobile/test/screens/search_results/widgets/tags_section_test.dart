import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/hashtag_search/hashtag_search_bloc.dart';
import 'package:openvine/l10n/generated/app_localizations_en.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/hashtag_screen_router.dart';
import 'package:openvine/screens/search_results/widgets/search_section_empty_state.dart';
import 'package:openvine/screens/search_results/widgets/search_section_error_state.dart';
import 'package:openvine/screens/search_results/widgets/search_tag_chip.dart';
import 'package:openvine/screens/search_results/widgets/section_header.dart';
import 'package:openvine/screens/search_results/widgets/tags_section.dart';
import 'package:unified_logger/unified_logger.dart';

import '../../../helpers/go_router.dart';

class _MockHashtagSearchBloc
    extends MockBloc<HashtagSearchEvent, HashtagSearchState>
    implements HashtagSearchBloc {}

void main() {
  group(TagsSection, () {
    late _MockHashtagSearchBloc mockBloc;

    setUp(() {
      mockBloc = _MockHashtagSearchBloc();
    });

    tearDown(() async {
      await mockBloc.close();
    });

    Widget buildSubject({bool showAll = false}) {
      return MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<HashtagSearchBloc>.value(
            value: mockBloc,
            child: CustomScrollView(slivers: [TagsSection(showAll: showAll)]),
          ),
        ),
      );
    }

    group('showAll: false (All tab preview)', () {
      testWidgets('hides entirely when success with empty results', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const HashtagSearchState(
            status: HashtagSearchStatus.success,
            query: 'test',
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.byType(SectionHeader), findsNothing);
        expect(find.byType(SearchSectionEmptyState), findsNothing);
      });

      testWidgets('renders header and content when success with results', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const HashtagSearchState(
            status: HashtagSearchStatus.success,
            query: 'test',
            results: ['flutter', 'dart'],
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.byType(SectionHeader), findsOneWidget);
        expect(
          find.text(AppLocalizationsEn().searchTagsSectionHeader),
          findsOneWidget,
        );
      });

      testWidgets('renders $SearchSectionErrorState on failure', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const HashtagSearchState(
            status: HashtagSearchStatus.failure,
            query: 'test',
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.byType(SearchSectionErrorState), findsOneWidget);
      });
    });

    group('showAll: true (dedicated tab)', () {
      testWidgets(
        'renders $SearchSectionEmptyState when success with empty results',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            const HashtagSearchState(
              status: HashtagSearchStatus.success,
              query: 'test',
            ),
          );

          await tester.pumpWidget(buildSubject(showAll: true));

          expect(find.byType(SearchSectionEmptyState), findsOneWidget);
        },
      );

      testWidgets('renders $SearchSectionErrorState on failure', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const HashtagSearchState(
            status: HashtagSearchStatus.failure,
            query: 'test',
          ),
        );

        await tester.pumpWidget(buildSubject(showAll: true));

        expect(find.byType(SearchSectionErrorState), findsOneWidget);
      });
    });

    testWidgets(
      'retry dispatches $HashtagSearchQueryChanged with current query',
      (tester) async {
        when(() => mockBloc.state).thenReturn(
          const HashtagSearchState(
            status: HashtagSearchStatus.failure,
            query: 'retry-test',
          ),
        );

        await tester.pumpWidget(buildSubject());
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();

        verify(
          () => mockBloc.add(const HashtagSearchQueryChanged('retry-test')),
        ).called(1);
      },
    );

    group('loading more indicator', () {
      testWidgets('shows loading indicator when showAll and isLoadingMore', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const HashtagSearchState(
            status: HashtagSearchStatus.success,
            results: ['flutter'],
            hasMore: true,
            isLoadingMore: true,
          ),
        );

        await tester.pumpWidget(buildSubject(showAll: true));

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      });

      testWidgets(
        'hides loading indicator when showAll and not isLoadingMore',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            const HashtagSearchState(
              status: HashtagSearchStatus.success,
              results: ['flutter'],
            ),
          );

          await tester.pumpWidget(buildSubject(showAll: true));

          expect(find.byType(CircularProgressIndicator), findsNothing);
        },
      );

      testWidgets('does not show loading indicator when not showAll', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const HashtagSearchState(
            status: HashtagSearchStatus.success,
            results: ['flutter'],
            isLoadingMore: true,
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.byType(CircularProgressIndicator), findsNothing);
      });
    });

    group('navigation', () {
      void stubSuccessWithFlutterTag() {
        when(() => mockBloc.state).thenReturn(
          const HashtagSearchState(
            status: HashtagSearchStatus.success,
            query: 'test',
            results: ['flutter'],
          ),
        );
      }

      testWidgets('tapping a tag pushes its hashtag feed route', (
        tester,
      ) async {
        stubSuccessWithFlutterTag();
        final router = MockGoRouter();
        when(
          () => router.push<void>(any()),
        ).thenAnswer((_) => Future<void>.value());

        await tester.pumpWidget(
          MockGoRouterProvider(goRouter: router, child: buildSubject()),
        );
        await tester.tap(find.text('flutter'));
        await tester.pump();

        verify(
          () => router.push<void>(HashtagScreenRouter.pathForTag('flutter')),
        ).called(1);
      });

      testWidgets('logs a rejected hashtag route push instead of leaking it', (
        tester,
      ) async {
        final logCapture = LogCaptureService();
        await logCapture.clearAllLogs();
        addTearDown(logCapture.clearAllLogs);
        stubSuccessWithFlutterTag();
        final router = MockGoRouter();
        when(
          () => router.push<void>(any()),
        ).thenAnswer((_) => Future<void>.error(Exception('route failed')));

        await tester.pumpWidget(
          MockGoRouterProvider(goRouter: router, child: buildSubject()),
        );
        await tester.tap(find.text('flutter'));
        await tester.pump();

        final failures = logCapture
            .getRecentLogs()
            .where(
              (entry) =>
                  entry.name == 'TagsSection' && entry.level == LogLevel.error,
            )
            .toList();
        expect(failures, hasLength(1));
        expect(failures.single.category, equals(LogCategory.ui));
        expect(
          failures.single.message,
          equals('Failed to open hashtag feed: Exception: route failed'),
        );
      });
    });

    group('taps before the next frame', () {
      testWidgets(
        'a second tap on a tag opens no second feed',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            const HashtagSearchState(
              status: HashtagSearchStatus.success,
              query: 'fun',
              results: ['funny'],
            ),
          );
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => Scaffold(
                  body: BlocProvider<HashtagSearchBloc>.value(
                    value: mockBloc,
                    child: const CustomScrollView(
                      slivers: [TagsSection(showAll: true)],
                    ),
                  ),
                ),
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

          await tester.tap(find.byType(SearchTagChip));
          await tester.tap(find.byType(SearchTagChip));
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
    });
  });
}
