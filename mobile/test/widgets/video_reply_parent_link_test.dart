// ABOUTME: Widget tests for the reply parent link shown on a reply video.
// ABOUTME: Covers its label, opening the parent route, and a rejected push.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/overlay_visibility_provider.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/providers/video_reply_parent_provider.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/video_reply_parent_link.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/go_router.dart';
import '../helpers/stored_relay_events.dart';
import '../helpers/test_pubkeys.dart';

void main() {
  const parentId =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  final fallbackLabel = lookupAppLocalizations(const Locale('en'))
      .commentsReplyParentFallbackLabel;
  final reply = VideoEvent(
    id: 'reply-video',
    pubkey: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
    createdAt: 1,
    content: 'Reply',
    timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
    videoUrl: 'https://example.com/reply.mp4',
    nostrEventTags: const [
      ['E', parentId],
      ['K', '34236'],
    ],
  );

  Future<void> pumpLink(
    WidgetTester tester,
    MockGoRouter router, {
    VoidCallback? onInteracted,
  }) async {
    await tester.pumpWidget(
      MockGoRouterProvider(
        goRouter: router,
        child: ProviderScope(
          overrides: [
            videoReplyParentProvider.overrideWith((ref, routeId) async => null),
            hiddenAuthorFilterProvider.overrideWithValue((_) => false),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: VideoReplyParentLink(
                video: reply,
                variant: VideoReplyParentLinkVariant.metadata,
                onInteracted: onInteracted,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool isPageOpen(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(VideoReplyParentLink)),
    listen: false,
  ).read(overlayVisibilityProvider).isPageOpen;

  group(VideoReplyParentLink, () {
    group('renders', () {
      final parentAuthor = testPubkeyFromSeed(1);
      const parentTitle = 'Parent title';
      final titledLabel = lookupAppLocalizations(
        const Locale('en'),
      ).commentsReplyParentLabel(parentTitle);

      setUpAll(() => registerFallbackValue(<Filter>[]));

      Future<void> pumpWithParentOnRelay(
        WidgetTester tester,
        ProviderContainer container,
      ) async {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: VideoReplyParentLink(
                  video: reply,
                  variant: VideoReplyParentLinkVariant.metadata,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      // The parent resolves through the real route lookup, which keeps a
      // blocked author's video so its detail screen can offer an unblock.
      ProviderContainer containerWithParentOnRelay() {
        final nostrClient = _MockNostrClient();
        answerQueriesFromStoredEvents(nostrClient, [
          Event.fromJson({
            'id': parentId,
            'pubkey': parentAuthor,
            'created_at': 1739350100,
            'kind': 34236,
            'tags': [
              ['d', 'parent-loop'],
              ['title', parentTitle],
              ['url', 'https://example.com/parent.mp4'],
            ],
            'content': 'Parent caption',
            'sig': '',
          }),
        ]);
        final container = ProviderContainer(
          overrides: [
            videosRepositoryProvider.overrideWith(
              (ref) => VideosRepository(
                nostrClient: nostrClient,
                visibilityPolicy: VideoVisibilityPolicy(
                  isAuthorBlocked: (pubkey) =>
                      ref.read(_hiddenAccountsProvider).contains(pubkey),
                ),
              ),
            ),
            hiddenAuthorFilterProvider.overrideWith(
              (ref) => ref.watch(_hiddenAccountsProvider).contains,
            ),
          ],
        );
        addTearDown(container.dispose);
        return container;
      }

      testWidgets('names the parent video by its title', (tester) async {
        final container = containerWithParentOnRelay();

        await pumpWithParentOnRelay(tester, container);

        expect(find.text(titledLabel), findsOneWidget);
      });

      testWidgets(
        "does not show a hidden account's parent video title",
        (tester) async {
          final container = containerWithParentOnRelay();
          container.read(_hiddenAccountsProvider.notifier).hide(parentAuthor);

          await pumpWithParentOnRelay(tester, container);

          expect(find.text(titledLabel), findsNothing);
          expect(find.text(fallbackLabel), findsOneWidget);
        },
      );

      testWidgets('drops the parent title once its author is hidden', (
        tester,
      ) async {
        final container = containerWithParentOnRelay();
        await pumpWithParentOnRelay(tester, container);
        expect(find.text(titledLabel), findsOneWidget);

        container.read(_hiddenAccountsProvider.notifier).hide(parentAuthor);
        await tester.pumpAndSettle();

        expect(find.text(titledLabel), findsNothing);
        expect(find.text(fallbackLabel), findsOneWidget);
      });
    });

    group('navigation', () {
      late CrashReporter originalReporter;
      late _RecordingCrashReporter reporter;

      setUp(() {
        originalReporter = detachedFailureReporter;
        reporter = _RecordingCrashReporter();
        detachedFailureReporter = reporter;
      });

      tearDown(() {
        detachedFailureReporter = originalReporter;
      });

      Future<(String?, VideoDetailRouteExtra?)> openParent(
        WidgetTester tester,
        VideoEvent video,
        VideoReplyParentLinkVariant variant,
      ) async {
        String? openedId;
        VideoDetailRouteExtra? extra;
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: VideoReplyParentLink(
                  video: video,
                  variant: variant,
                ),
              ),
            ),
            GoRoute(
              path: VideoDetailScreen.path,
              builder: (_, state) {
                openedId = state.pathParameters['id'];
                extra = state.extra as VideoDetailRouteExtra?;
                return const SizedBox();
              },
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videoReplyParentProvider.overrideWith(
                (ref, routeId) async => null,
              ),
              hiddenAuthorFilterProvider.overrideWithValue((_) => false),
            ],
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text(fallbackLabel));
        await tester.pumpAndSettle();

        return (openedId, extra);
      }

      testWidgets('a direct reply opens just the video', (tester) async {
        final (id, extra) = await openParent(
          tester,
          reply,
          VideoReplyParentLinkVariant.metadata,
        );
        expect(id, parentId);
        expect(extra?.autoOpenComments ?? false, isFalse);
        expect(extra?.focusCommentId, isNull);
      });

      for (final variant in VideoReplyParentLinkVariant.values) {
        testWidgets('a $variant link focuses the comment being answered', (
          tester,
        ) async {
          const commentId =
              'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
          const coordinate =
              '34236:dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd:original';
          final nested = reply.copyWith(
            nostrEventTags: const [
              ['E', parentId],
              ['A', coordinate],
              ['K', '34236'],
              ['e', commentId],
              ['k', '1111'],
            ],
          );

          final (id, extra) = await openParent(tester, nested, variant);

          expect(id, coordinate);
          expect(extra?.autoOpenComments, isTrue);
          expect(extra?.focusCommentId, commentId);
        });
      }

      testWidgets('reports the interaction before opening the parent route', (
        tester,
      ) async {
        final calls = <String>[];
        final router = MockGoRouter();
        when(() => router.push<void>(any())).thenAnswer((_) async {
          calls.add('push');
        });

        await pumpLink(
          tester,
          router,
          onInteracted: () => calls.add('interacted'),
        );
        await tester.tap(find.text(fallbackLabel));
        await tester.pump();

        expect(calls, equals(['interacted', 'push']));
      });

      testWidgets('keeps the feed paused until the parent route closes', (
        tester,
      ) async {
        final routeClosed = Completer<void>();
        final router = MockGoRouter();
        when(
          () => router.push<void>(any()),
        ).thenAnswer((_) => routeClosed.future);

        await pumpLink(tester, router);
        expect(isPageOpen(tester), isFalse);

        await tester.tap(find.text(fallbackLabel));
        await tester.pump();
        expect(isPageOpen(tester), isTrue);

        routeClosed.complete();
        await tester.pump();
        expect(isPageOpen(tester), isFalse);
      });

      testWidgets('logs a rejected parent route push instead of leaking it', (
        tester,
      ) async {
        final logCapture = LogCaptureService();
        await logCapture.clearAllLogs();
        addTearDown(logCapture.clearAllLogs);
        final router = MockGoRouter();
        when(
          () => router.push<void>(any()),
        ).thenAnswer((_) => Future<void>.error(StateError('route failed')));

        await pumpLink(tester, router);
        await tester.tap(find.text(fallbackLabel));
        await tester.pump();

        verify(() => router.push<void>(VideoDetailScreen.pathForId(parentId)))
            .called(1);
        expect(tester.takeException(), isNull);
        expect(isPageOpen(tester), isFalse);
        final failures = logCapture
            .getRecentLogs()
            .where((entry) => entry.name == 'VideoReplyParentLink')
            .toList();
        expect(failures, hasLength(1));
        expect(failures.single.level, equals(LogLevel.error));
        expect(failures.single.category, equals(LogCategory.video));
        expect(
          failures.single.message,
          equals('Failed to open reply parent video: Bad state: route failed'),
        );
        expect(
          reporter.recordedErrors.single,
          isA<Reportable<Object>>().having(
            (r) => r.unwrap(),
            'unwrap',
            isA<StateError>(),
          ),
        );
      });
    });
  });
}

class _MockNostrClient extends Mock implements NostrClient {}

/// The accounts the viewer blocked or muted, changeable mid-test.
final _hiddenAccountsProvider = NotifierProvider<_HiddenAccounts, Set<String>>(
  _HiddenAccounts.new,
);

class _HiddenAccounts extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void hide(String pubkey) => state = {...state, pubkey};
}

class _RecordingCrashReporter implements CrashReporter {
  final recordedErrors = <Object>[];

  @override
  void log(String message) {}

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  }) async {
    recordedErrors.add(error);
  }
}
