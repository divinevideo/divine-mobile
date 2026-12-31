// ABOUTME: Tests for the curated list detail screen: hero header, viewer
// ABOUTME: follow/share actions, owner actions sheet, and manage-posts mode.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/feed_reactions/feed_reactions_cubit.dart';
import 'package:openvine/blocs/fullscreen_feed/fullscreen_feed_bloc.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/series_start_nudge_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/curated_list_feed_screen.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/services/broken_video_tracker.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/follow_list_button.dart';
import 'package:openvine/widgets/list_action_buttons.dart';
import 'package:openvine/widgets/list_author_byline.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_form.dart';
import 'package:openvine/widgets/list_video_player_mode.dart';
import 'package:openvine/widgets/owner_video_actions_tile.dart';
import 'package:openvine/widgets/series/series_continuous_player.dart';
import 'package:openvine/widgets/share_list_button.dart';
import 'package:openvine/widgets/video_feed_item/series_chip.dart';
import 'package:people_lists_repository/people_lists_repository.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:videos_repository/videos_repository.dart';

import '../helpers/divine_video_player_channel.dart';
import '../helpers/finders.dart';
import '../helpers/go_router.dart';
import '../helpers/large_screen_layout.dart';
import '../helpers/stub_video_visibility.dart';
import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockBrokenVideoTracker extends Mock implements BrokenVideoTracker {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockNotifySubscriptionsRepository extends Mock
    implements NotifySubscriptionsRepository {
  _MockNotifySubscriptionsRepository() {
    when(
      () => readSubscriptions(ownerPubkey: any(named: 'ownerPubkey')),
    ).thenAnswer((_) async => const {});
  }
}

class _MockVideoVolumeCubit extends MockCubit<VideoVolumeState>
    implements VideoVolumeCubit {}

class _MockCuratedListService extends Mock implements CuratedListService {
  @override
  bool recoveryNeedsRepair = false;
}

class _TestCuratedListsState extends CuratedListsState {
  _TestCuratedListsState(this._resolveService, this._list);

  final CuratedListService? Function() _resolveService;
  final CuratedList _list;

  @override
  CuratedListService? get service => _resolveService();

  @override
  Future<List<CuratedList>> build() async => [_list];
}

class _DeferredCuratedListsState extends CuratedListsState {
  _DeferredCuratedListsState(this._service, this._read);

  final CuratedListService _service;
  final Future<List<CuratedList>> _read;

  @override
  CuratedListService get service => _service;

  @override
  Future<List<CuratedList>> build() => _read;
}

/// Gives the test a phone-sized window.
///
/// With no AdaptiveLayoutScope above it the grid draws two columns at any
/// width, so in the 800 px default window a tile ends below the window.
void _usePhoneWindow(WidgetTester tester) =>
    setTestWindowSize(tester, 402, height: 874);

VideoEvent _videoEvent({String id = 'video-one'}) => VideoEvent(
  id: id,
  pubkey: 'b' * 64,
  content: 'A cat video',
  title: 'A cat video',
  videoUrl: 'https://example.com/video.mp4',
  thumbnailUrl: 'https://example.com/thumb.jpg',
  duration: 5,
  createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
  timestamp: DateTime(2026),
);

void main() {
  group(CuratedListFeedScreen, () {
    late _MockCuratedListService mockService;
    var isSubscribed = true;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUp(() {
      mockService = _MockCuratedListService();
      isSubscribed = true;

      when(
        () => mockService.isSubscribedToList('external-list'),
      ).thenAnswer((_) => isSubscribed);
      when(() => mockService.isOwnedList('external-list')).thenReturn(false);
      when(
        () => mockService.unsubscribeFromList('external-list'),
      ).thenAnswer((_) async => true);
      when(
        () => mockService.deleteOwnedList(
          'owned-list',
          onRelayGap: any(named: 'onRelayGap'),
        ),
      ).thenAnswer((_) async => true);
    });

    Widget buildSubject({
      String listId = 'external-list',
      String listName = 'External List',
      String? authorPubkey,
      List<String>? videoIds = const [],
      bool isPublic = true,
      MockGoRouter? goRouter,
      List<Override> extraOverrides = const [],
      bool overrideVideoEvents = true,
      List<VideoEvent> videoEvents = const [],
      CuratedList? discoveredList,
      CuratedListsState Function()? curatedListsState,
      int? initialListIndex,
      List<List<String>>? readVideoIds,
      VideosRepository? videosRepository,
      VideoVisibilityPolicy visibilityPolicy = const VideoVisibilityPolicy(),
      DeletedVideoFilter? deletedFilter,
    }) {
      final repository = videosRepository ?? _MockVideosRepository();
      stubVideoVisibility(
        repository,
        visibilityPolicy: visibilityPolicy,
        deletedFilter: deletedFilter,
      );
      final volume = _MockVideoVolumeCubit();
      when(() => volume.state).thenReturn(const VideoVolumeState());
      final list = CuratedList(
        id: listId,
        name: listName,
        videoEventIds: videoIds ?? const ['one', 'two', 'three'],
        pubkey: authorPubkey,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        isPublic: isPublic,
      );

      final screen = CuratedListFeedScreen(
        listId: listId,
        listName: listName,
        videoIds: videoIds,
        authorPubkey: authorPubkey,
        discoveredList: discoveredList,
        initialListIndex: initialListIndex,
      );

      final app = ProviderScope(
        overrides: [
          ...getStandardTestOverrides(),
          curatedListsStateProvider.overrideWith(
            curatedListsState ??
                () => _TestCuratedListsState(() => mockService, list),
          ),
          // Keep the real subscribed-list cache out of the tile chain, as
          // the grid's own tests do: its sync would hit unstubbed service
          // members the moment a tile renders.
          subscribedListVideoCacheProvider.overrideWithValue(null),
          videosRepositoryProvider.overrideWithValue(repository),
          // Resolve the videos with an empty grid instead of leaving the
          // grid area on the loading spinner. Callers that override the same
          // providers themselves win via extraOverrides (last one applies).
          if (overrideVideoEvents) ...[
            // Any ids: for a series the screen reads its episodes only, a
            // list it builds itself. [readVideoIds] records what it read.
            videoEventsByIdsProvider.overrideWith((ref, ids) {
              readVideoIds?.add(ids);
              return Stream.value(videoEvents);
            }),
            curatedListVideoEventsProvider(
              listId,
            ).overrideWith((ref) => Stream.value(videoEvents)),
          ],
          ...extraOverrides,
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: goRouter == null
              ? screen
              : MockGoRouterProvider(goRouter: goRouter, child: screen),
        ),
      );

      return BlocProvider<VideoVolumeCubit>.value(value: volume, child: app);
    }

    void stubOwnedList({
      String listId = 'owned-list',
      String name = 'Owned List',
      String? pubkey = 'owned-pubkey',
      List<String> videoEventIds = const [],
      bool isPublic = true,
    }) {
      when(() => mockService.isOwnedList(listId)).thenReturn(true);
      when(() => mockService.isSubscribedToList(listId)).thenReturn(false);
      when(() => mockService.getListById(listId)).thenReturn(
        CuratedList(
          id: listId,
          name: name,
          pubkey: pubkey,
          videoEventIds: videoEventIds,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          isPublic: isPublic,
        ),
      );
    }

    Future<void> openOwnerSheet(WidgetTester tester) async {
      await tester.tap(findByTooltip(l10n.curatedListActionsTooltip));
      await tester.pumpAndSettle();
    }

    Finder manageVideosButton() =>
        find.widgetWithText(DivineButton, l10n.listManageButton);

    group('navigation', () {
      testWidgets('back button pops when the router can pop', (tester) async {
        final goRouter = MockGoRouter();
        when(goRouter.canPop).thenReturn(true);
        when(() => goRouter.pop<Object?>()).thenReturn(null);

        await tester.pumpWidget(buildSubject(goRouter: goRouter));
        await tester.pump();
        await tester.pump();

        await tester.tap(findByTooltip('Back'));

        verify(() => goRouter.pop<Object?>()).called(1);
      });

      testWidgets(
        'back button falls back to the home feed when there is nothing to pop '
        '(cold-start deep link)',
        (tester) async {
          final goRouter = MockGoRouter();
          when(goRouter.canPop).thenReturn(false);
          when(() => goRouter.go(any())).thenReturn(null);

          await tester.pumpWidget(buildSubject(goRouter: goRouter));
          await tester.pump();
          await tester.pump();

          await tester.tap(findByTooltip('Back'));

          verify(() => goRouter.go(defaultSafePopFallback)).called(1);
          verifyNever(() => goRouter.pop<Object?>());
        },
      );
    });

    group('hero header', () {
      testWidgets('shows title, count, and visibility for an owned list', (
        tester,
      ) async {
        stubOwnedList(
          name: 'Puppets',
          videoEventIds: const ['one', 'two', 'three'],
          isPublic: false,
        );

        await tester.pumpWidget(
          buildSubject(
            listId: 'owned-list',
            listName: 'Puppets',
            videoIds: null,
            isPublic: false,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Puppets'), findsOneWidget);
        expect(find.text(l10n.listVideoCount(3)), findsOneWidget);
        expect(find.text(l10n.listVisibilityPrivate), findsOneWidget);
        expect(find.byType(ListAuthorByline), findsNothing);
      });

      testWidgets("shows author attribution for someone else's list", (
        tester,
      ) async {
        when(() => mockService.isOwnedList('external-list')).thenReturn(false);
        when(() => mockService.getListById('external-list')).thenReturn(
          CuratedList(
            id: 'external-list',
            name: 'Subscribed List',
            pubkey:
                'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
                'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
            videoEventIds: const ['one', 'two', 'three'],
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        );

        await tester.pumpWidget(
          buildSubject(
            listName: 'Subscribed List',
            videoIds: null,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.byType(ListAuthorByline), findsOneWidget);
        expect(find.text(l10n.listVideoCount(3)), findsOneWidget);
        // The byline sits between the title and the video count.
        expect(
          tester.getTopLeft(find.byType(ListAuthorByline)).dy,
          lessThan(tester.getTopLeft(find.text(l10n.listVideoCount(3))).dy),
        );
        expect(find.text(l10n.listVisibilityPublic), findsNothing);
      });

      testWidgets('shows the list description when one exists', (tester) async {
        stubOwnedList(name: 'Puppets');
        when(() => mockService.getListById('owned-list')).thenReturn(
          CuratedList(
            id: 'owned-list',
            name: 'Puppets',
            pubkey: 'owned-pubkey',
            description: 'Hands in socks.',
            videoEventIds: const [],
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        );

        await tester.pumpWidget(
          buildSubject(listId: 'owned-list', listName: 'Puppets'),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Hands in socks.'), findsOneWidget);
      });
    });

    group('viewer actions', () {
      // Full-length hex, never truncated.
      final listEventId = 'e' * 64;
      final listAuthor = 'b' * 64;

      CuratedList reportableList() => CuratedList(
        id: 'external-list',
        name: 'External List',
        pubkey: listAuthor,
        videoEventIds: const [],
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        nostrEventId: listEventId,
      );

      testWidgets('offers no report on your own uncached discovered list', (
        tester,
      ) async {
        when(() => mockService.isOwnedList('$listAuthor:external-list'))
            .thenReturn(false);
        when(() => mockService.isSubscribedToList('$listAuthor:external-list'))
            .thenReturn(false);

        // A deep link can resolve before the background owner-list sync.
        // The local store is ready but does not contain this list yet.
        final auth = createMockAuthService(
          authState: AuthState.authenticated,
          currentPublicKeyHex: listAuthor,
        );
        await tester.pumpWidget(
          buildSubject(
            authorPubkey: listAuthor,
            discoveredList: reportableList(),
            extraOverrides: [authServiceProvider.overrideWithValue(auth)],
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('External List'), findsWidgets);
        expect(findByTooltip(l10n.curatedListActionsTooltip), findsNothing);
      });

      Future<void> pumpUncachedDiscoveredList(
        WidgetTester tester, {
        required String viewer,
      }) async {
        when(() => mockService.isOwnedList('$listAuthor:external-list'))
            .thenReturn(false);
        when(() => mockService.isSubscribedToList('$listAuthor:external-list'))
            .thenReturn(false);
        final auth = createMockAuthService(
          authState: AuthState.authenticated,
          currentPublicKeyHex: viewer,
        );
        await tester.pumpWidget(
          buildSubject(
            authorPubkey: listAuthor,
            discoveredList: reportableList(),
            extraOverrides: [authServiceProvider.overrideWithValue(auth)],
          ),
        );
        await tester.pump();
        await tester.pump();
      }

      testWidgets(
        'offers no follow pill on your own uncached discovered list',
        (tester) async {
          // Search opens an unclaimed draft under the viewer's own pubkey,
          // and following it would cache their own list a second time.
          await pumpUncachedDiscoveredList(tester, viewer: listAuthor);

          expect(find.byType(FollowListButton), findsNothing);
        },
      );

      testWidgets(
        "offers the follow pill on someone else's uncached discovered list",
        (tester) async {
          await pumpUncachedDiscoveredList(tester, viewer: 'a' * 64);

          expect(find.byType(FollowListButton), findsOneWidget);
        },
      );

      testWidgets('waits for owner state before offering a report', (
        tester,
      ) async {
        when(() => mockService.isOwnedList('$listAuthor:external-list'))
            .thenReturn(false);
        when(() => mockService.isSubscribedToList('$listAuthor:external-list'))
            .thenReturn(false);
        final read = Completer<List<CuratedList>>();
        final auth = createMockAuthService(
          authState: AuthState.authenticated,
          currentPublicKeyHex: 'a' * 64,
        );
        await tester.pumpWidget(
          buildSubject(
            authorPubkey: listAuthor,
            discoveredList: reportableList(),
            curatedListsState: () =>
                _DeferredCuratedListsState(mockService, read.future),
            extraOverrides: [
              authServiceProvider.overrideWithValue(auth),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(findByTooltip(l10n.curatedListActionsTooltip), findsNothing);

        read.complete([]);
        await tester.pump();
        await tester.pump();
        expect(findByTooltip(l10n.curatedListActionsTooltip), findsOneWidget);
      });

      testWidgets('does not offer a report without a known author', (
        tester,
      ) async {
        final list = CuratedList(
          id: 'external-list',
          name: 'External List',
          videoEventIds: const [],
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          nostrEventId: listEventId,
        );
        await tester.pumpWidget(buildSubject(discoveredList: list));
        await tester.pump();
        await tester.pump();
        expect(find.text('External List'), findsWidgets);
        expect(findByTooltip(l10n.curatedListActionsTooltip), findsNothing);
      });

      testWidgets('does not offer a report without a resolved event', (
        tester,
      ) async {
        when(() => mockService.isOwnedList('$listAuthor:external-list'))
            .thenReturn(false);
        when(() => mockService.isSubscribedToList('$listAuthor:external-list'))
            .thenReturn(false);
        final list = CuratedList(
          id: 'external-list',
          name: 'External List',
          videoEventIds: const [],
          pubkey: listAuthor,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        );
        await tester.pumpWidget(
          buildSubject(
            authorPubkey: listAuthor,
            discoveredList: list,
            extraOverrides: [
              publicCuratedListProvider(
                authorPubkey: listAuthor,
                listId: list.id,
              ).overrideWith((ref) async => null),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('External List'), findsWidgets);
        expect(findByTooltip(l10n.curatedListActionsTooltip), findsNothing);
      });

      testWidgets("reports someone else's list from its menu", (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        try {
          when(() => mockService.isOwnedList('$listAuthor:external-list'))
              .thenReturn(false);
          when(
            () => mockService.isSubscribedToList('$listAuthor:external-list'),
          ).thenReturn(false);

          final auth = createMockAuthService(
            authState: AuthState.authenticated,
            currentPublicKeyHex: 'a' * 64,
          );
          await tester.pumpWidget(
            buildSubject(
              authorPubkey: listAuthor,
              discoveredList: reportableList(),
              extraOverrides: [authServiceProvider.overrideWithValue(auth)],
            ),
          );
          await tester.pump();
          await tester.pump();

          await tester.tap(findByTooltip(l10n.curatedListActionsTooltip));
          await tester.pumpAndSettle();
          tester.semantics.tap(
            find.semantics.byPredicate(
              (node) => node.identifier == 'list_report_option',
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text(l10n.reportWhyReporting), findsOneWidget);
        } finally {
          semantics.dispose();
        }
      });

      testWidgets(
        'looks the list up to report it when opened without its event',
        (tester) async {
          when(() => mockService.isOwnedList('$listAuthor:external-list'))
              .thenReturn(false);
          when(
            () => mockService.isSubscribedToList('$listAuthor:external-list'),
          ).thenReturn(false);

          await tester.pumpWidget(
            buildSubject(
              authorPubkey: listAuthor,
              extraOverrides: [
                publicCuratedListProvider(
                  authorPubkey: listAuthor,
                  listId: 'external-list',
                ).overrideWith((ref) async => reportableList()),
              ],
            ),
          );
          await tester.pump();
          await tester.pump();

          await tester.tap(findByTooltip(l10n.curatedListActionsTooltip));
          await tester.pumpAndSettle();

          expect(find.text(l10n.listReportAction), findsOneWidget);
        },
      );

      testWidgets(
        'a discovered list cannot use a different author local list',
        (
          tester,
        ) async {
          final author = 'a' * 64;
          final viewer = 'b' * 64;
          const listId = 'my_vine_list';
          final local = CuratedList(
            id: listId,
            name: 'My own list',
            pubkey: viewer,
            videoEventIds: const [],
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          );
          final discovered = local.copyWith(
            name: 'Discovered list',
            pubkey: author,
            description: 'The selected author list.',
            videoEventIds: const ['selected-video'],
          );
          when(() => mockService.getListById(listId)).thenReturn(local);
          when(() => mockService.isOwnedList(listId)).thenReturn(true);
          when(() => mockService.isSubscribedToList(listId)).thenReturn(true);
          when(() => mockService.isOwnedList('$author:$listId'))
              .thenReturn(false);
          when(() => mockService.isSubscribedToList('$author:$listId'))
              .thenReturn(false);
          var selectedVideoReads = 0;
          var localVideoReads = 0;
          await tester.pumpWidget(
            buildSubject(
              listId: listId,
              listName: discovered.name,
              authorPubkey: author,
              videoIds: discovered.videoEventIds,
              discoveredList: discovered,
              overrideVideoEvents: false,
              extraOverrides: [
                videoEventsByIdsProvider.overrideWith((ref, ids) {
                  expect(ids, equals(discovered.videoEventIds));
                  selectedVideoReads++;
                  return Stream.value(const []);
                }),
                curatedListVideoEventsProvider(listId).overrideWith((ref) {
                  localVideoReads++;
                  return Stream.value(const []);
                }),
              ],
            ),
          );
          await tester.pumpAndSettle();
          expect(selectedVideoReads, 1);
          expect(localVideoReads, 0);
          expect(find.text('The selected author list.'), findsOneWidget);
          expect(find.text(l10n.listFollowButton), findsOneWidget);
          expect(findByTooltip(l10n.curatedListActionsTooltip), findsNothing);
        },
      );

      testWidgets('shows follow pill and share action for a public list', (
        tester,
      ) async {
        isSubscribed = false;
        when(() => mockService.getListById('external-list')).thenReturn(
          CuratedList(
            id: 'external-list',
            name: 'External List',
            pubkey: 'external-pubkey',
            videoEventIds: const [],
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pump();
        await tester.pump();

        expect(find.text(l10n.listFollowButton), findsOneWidget);
        expect(find.byType(ShareListButton), findsOneWidget);
        expect(findByTooltip(l10n.curatedListActionsTooltip), findsNothing);

        // Follow and Share split the header's last row, Follow first.
        final follow = tester.getRect(find.byType(FollowListButton));
        final share = tester.getRect(find.byType(ShareListButton));
        expect(share.left, greaterThan(follow.right));
        expect(share.width, follow.width);
        expect(share.top, follow.top);
      });

      testWidgets('follow pill reads Following when subscribed', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());
        await tester.pump();
        await tester.pump();

        expect(find.text(l10n.listFollowingButton), findsOneWidget);
        expect(find.text(l10n.listFollowButton), findsNothing);
      });

      testWidgets(
        'shows share and description for a deep-linked discovered list',
        (tester) async {
          // The local store has never seen the list; only the relay-resolved
          // record carries its shareability and description (#8453 review).
          final discovered = CuratedList(
            id: 'external-list',
            name: 'External List',
            pubkey: 'external-pubkey',
            description: 'From the relay.',
            videoEventIds: const [],
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          );

          await tester.pumpWidget(buildSubject(discoveredList: discovered));
          await tester.pump();
          await tester.pump();

          expect(find.byType(ShareListButton), findsOneWidget);
          expect(find.text('From the relay.'), findsOneWidget);
        },
      );

      testWidgets('keeps share hidden when the discovered list is private', (
        tester,
      ) async {
        isSubscribed = false;
        final discovered = CuratedList(
          id: 'external-list',
          name: 'External List',
          pubkey: 'external-pubkey',
          isPublic: false,
          videoEventIds: const [],
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        );

        await tester.pumpWidget(buildSubject(discoveredList: discovered));
        await tester.pump();
        await tester.pump();

        // Its videos are sealed to the author: nothing to follow or share.
        expect(find.byType(ShareListButton), findsNothing);
        expect(find.byType(FollowListButton), findsNothing);
      });

      testWidgets(
        'keeps Following on a followed list its author made private',
        (
          tester,
        ) async {
          final discovered = CuratedList(
            id: 'external-list',
            name: 'External List',
            pubkey: 'external-pubkey',
            isPublic: false,
            videoEventIds: const [],
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          );

          await tester.pumpWidget(buildSubject(discoveredList: discovered));
          await tester.pump();
          await tester.pump();

          // The follower still needs a way to unfollow it.
          expect(find.text(l10n.listFollowingButton), findsOneWidget);
          expect(find.byType(ShareListButton), findsNothing);
          await tester.tap(find.byType(FollowListButton));
          await tester.pumpAndSettle();
          verify(
            () => mockService.unsubscribeFromList('external-list'),
          ).called(1);
        },
      );

      testWidgets('subscribing caches the relay-resolved list', (
        tester,
      ) async {
        isSubscribed = false;
        final discovered = CuratedList(
          id: 'external-list',
          name: 'External List',
          pubkey: 'external-pubkey',
          description: 'From the relay.',
          videoEventIds: const [],
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        );
        when(
          () => mockService.subscribeToList('external-list', discovered),
        ).thenAnswer((_) async => true);

        await tester.pumpWidget(buildSubject(discoveredList: discovered));
        await tester.pump();
        await tester.pump();

        await tester.tap(find.text(l10n.listFollowButton));
        await tester.pumpAndSettle();

        // The full record, not the lossy synthetic fallback, is what the
        // cache serves from then on.
        verify(
          () => mockService.subscribeToList('external-list', discovered),
        ).called(1);
      });

      testWidgets('following a discovered author list uses its coordinate', (
        tester,
      ) async {
        final author = 'a' * 64;
        final coordinate = '$author:external-list';
        isSubscribed = false;
        final discovered = CuratedList(
          id: 'external-list',
          name: 'External List',
          pubkey: author,
          videoEventIds: const [],
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        );
        when(() => mockService.isOwnedList(coordinate)).thenReturn(false);
        when(
          () => mockService.isSubscribedToList(coordinate),
        ).thenAnswer((_) => isSubscribed);
        when(
          () => mockService.subscribeToList(coordinate, discovered),
        ).thenAnswer((_) async => true);

        await tester.pumpWidget(
          buildSubject(authorPubkey: author, discoveredList: discovered),
        );
        await tester.pump();
        await tester.pump();

        await tester.tap(find.text(l10n.listFollowButton));
        await tester.pumpAndSettle();

        verify(
          () => mockService.subscribeToList(coordinate, discovered),
        ).called(1);
      });

      testWidgets('unfollowing an author list already stored keeps its id', (
        tester,
      ) async {
        final author = 'a' * 64;
        final stored = CuratedList(
          id: 'external-list',
          name: 'External List',
          pubkey: author,
          videoEventIds: const [],
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        );
        when(() => mockService.getListById('external-list')).thenReturn(stored);
        when(() => mockService.unsubscribeFromList('external-list')).thenAnswer(
          (_) async {
            isSubscribed = false;
            return true;
          },
        );

        await tester.pumpWidget(buildSubject(authorPubkey: author));
        await tester.pump();
        await tester.pump();

        await tester.tap(find.text(l10n.listFollowingButton));
        await tester.pumpAndSettle();

        verify(
          () => mockService.unsubscribeFromList('external-list'),
        ).called(1);
      });

      testWidgets('hides the share action for a private or unknown list', (
        tester,
      ) async {
        when(
          () => mockService.getListById('external-list'),
        ).thenReturn(null);

        await tester.pumpWidget(buildSubject());
        await tester.pump();
        await tester.pump();

        expect(find.byType(ShareListButton), findsNothing);
      });

      testWidgets('tapping the pill toggles the subscription', (tester) async {
        when(() => mockService.unsubscribeFromList('external-list')).thenAnswer(
          (_) async {
            isSubscribed = false;
            return true;
          },
        );

        await tester.pumpWidget(buildSubject());
        await tester.pump();
        await tester.pump();

        await tester.tap(find.text(l10n.listFollowingButton));
        await tester.pumpAndSettle();

        verify(
          () => mockService.unsubscribeFromList('external-list'),
        ).called(1);
        expect(find.text(l10n.listFollowButton), findsOneWidget);
      });

      for (final following in [false, true]) {
        testWidgets(
          'a rejected ${following ? 'unfollow' : 'follow'} reports failure '
          'and preserves the subscription state',
          (tester) async {
            isSubscribed = following;
            final list = CuratedList(
              id: 'external-list',
              name: 'External List',
              pubkey: 'external-pubkey',
              videoEventIds: const [],
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
            );
            if (following) {
              when(() => mockService.unsubscribeFromList('external-list'))
                  .thenAnswer((_) async => false);
            } else {
              when(() => mockService.subscribeToList('external-list', list))
                  .thenAnswer((_) async => false);
            }
            await tester.pumpWidget(buildSubject(discoveredList: list));
            await tester.pumpAndSettle();
            final pill = following
                ? l10n.listFollowingButton
                : l10n.listFollowButton;

            await tester.tap(find.text(pill));
            await tester.pumpAndSettle();

            expect(find.text(pill), findsOneWidget);
            expect(
              find.text(l10n.discoverListsFailedToUpdateSubscription),
              findsOneWidget,
            );
            if (following) {
              verify(() => mockService.unsubscribeFromList('external-list'))
                  .called(1);
              verifyNever(
                () => mockService.subscribeToList('external-list', list),
              );
            } else {
              verify(() => mockService.subscribeToList('external-list', list))
                  .called(1);
              verifyNever(
                () => mockService.unsubscribeFromList('external-list'),
              );
            }
            expect(tester.takeException(), isNull);
          },
        );
      }

      testWidgets('a subscription result cannot update a replacement account', (
        tester,
      ) async {
        var owner = 'a' * 64;
        final auth = createMockAuthService(currentPublicKeyHex: owner);
        when(() => auth.currentPublicKeyHex).thenAnswer((_) => owner);
        final result = Completer<bool>();
        when(() => mockService.unsubscribeFromList('external-list'))
            .thenAnswer((_) => result.future);
        await tester.pumpWidget(
          buildSubject(
            extraOverrides: [authServiceProvider.overrideWithValue(auth)],
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.listFollowingButton));
        await tester.pump();

        owner = 'b' * 64;
        result.complete(false);
        await tester.pumpAndSettle();

        expect(find.byType(SnackBar), findsNothing);
        expect(find.text(l10n.listFollowingButton), findsOneWidget);
        verify(() => mockService.unsubscribeFromList('external-list'))
            .called(1);
        expect(tester.takeException(), isNull);
      });

      testWidgets(
        'a rejected subscription result cannot report failure to a replacement service',
        (
          tester,
        ) async {
          final openingService = mockService;
          final result = Completer<bool>();
          when(() => openingService.unsubscribeFromList('external-list'))
              .thenAnswer((_) => result.future);
          await tester.pumpWidget(buildSubject());
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.listFollowingButton));
          await tester.pump();

          mockService = _MockCuratedListService();
          when(() => mockService.isSubscribedToList('external-list'))
              .thenReturn(true);
          when(() => mockService.isOwnedList('external-list'))
              .thenReturn(false);
          await tester.pump();
          result.complete(false);
          await tester.pumpAndSettle();

          expect(find.text(l10n.listFollowingButton), findsOneWidget);
          verify(() => openingService.unsubscribeFromList('external-list'))
              .called(1);
          verifyNever(() => mockService.unsubscribeFromList('external-list'));
          expect(find.byType(SnackBar), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('viewer never sees the owner actions menu', (tester) async {
        isSubscribed = false;

        await tester.pumpWidget(buildSubject());
        await tester.pump();
        await tester.pump();

        expect(findByTooltip(l10n.curatedListActionsTooltip), findsNothing);
      });
    });

    group('owner actions sheet', () {
      testWidgets('owner sees the menu and no follow pill', (tester) async {
        stubOwnedList();

        await tester.pumpWidget(
          buildSubject(listId: 'owned-list', listName: 'Owned List'),
        );
        await tester.pump();
        await tester.pump();

        expect(findByTooltip(l10n.curatedListActionsTooltip), findsOneWidget);
        expect(find.text(l10n.listFollowButton), findsNothing);
        expect(find.text(l10n.listFollowingButton), findsNothing);
        final appBar = tester.widget<DiVineAppBar>(find.byType(DiVineAppBar));
        expect(appBar.customActions, isEmpty);
      });

      testWidgets('header offers Manage videos and Share for a public list', (
        tester,
      ) async {
        stubOwnedList(videoEventIds: const ['one']);

        await tester.pumpWidget(
          buildSubject(
            listId: 'owned-list',
            listName: 'Owned List',
            videoEvents: [_videoEvent()],
          ),
        );
        await tester.pump();
        await tester.pump();

        final manage = tester.getRect(manageVideosButton());
        final share = tester.getRect(find.byType(ShareListButton));
        expect(share.left, greaterThan(manage.right));
        expect(share.width, manage.width);
        // The same gap above the grid as the people-list page.
        expect(
          tester
                  .getTopLeft(find.bySemanticsIdentifier('video_thumbnail_0'))
                  .dy -
              share.bottom,
          kListHeroBottomPadding,
        );
        expect(find.byType(FollowListButton), findsNothing);
        final manageButton = tester.widget<DivineButton>(manageVideosButton());
        expect(manageButton.type, DivineButtonType.secondary);
        // Check marks for picking posts; screen readers hear the full action.
        expect(manageButton.leadingIcon, DivineIconName.listChecks);
        expect(manageButton.semanticLabel, l10n.listManageVideosAction);
      });

      testWidgets('a private list leaves Manage videos the whole row', (
        tester,
      ) async {
        stubOwnedList(isPublic: false);

        await tester.pumpWidget(
          buildSubject(
            listId: 'owned-list',
            listName: 'Owned List',
            isPublic: false,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.byType(ShareListButton), findsNothing);
        final screenWidth =
            tester.view.physicalSize.width / tester.view.devicePixelRatio;
        // The header's 16pt side padding is the only space left beside it.
        expect(tester.getSize(manageVideosButton()).width, screenWidth - 32);
      });

      testWidgets('a series names its edit and delete actions as a series', (
        tester,
      ) async {
        stubOwnedList();
        when(() => mockService.getListById('owned-list')).thenReturn(
          CuratedList(
            id: 'owned-list',
            name: 'Owned List',
            pubkey: 'owned-pubkey',
            videoEventIds: const [],
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
            preservedTags: const [
              ['series', 'true'],
            ],
          ),
        );

        await tester.pumpWidget(
          buildSubject(listId: 'owned-list', listName: 'Owned List'),
        );
        await tester.pump();
        await tester.pump();
        await openOwnerSheet(tester);

        expect(find.text(l10n.seriesEditInfoAction), findsOneWidget);
        expect(find.text(l10n.listEditInfoAction), findsNothing);
        expect(find.text(l10n.seriesDeleteAction), findsOneWidget);
        expect(find.text(l10n.listDeleteAction), findsNothing);

        await tester.tap(find.text(l10n.seriesDeleteAction));
        await tester.pumpAndSettle();

        expect(find.text(l10n.seriesDeleteConfirmTitle), findsOneWidget);
        expect(find.text(l10n.seriesDeleteConfirmBody), findsOneWidget);
        expect(find.byType(VineBottomSheetPrompt), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
      });

      group('Save as one video', () {
        final author = testPubkeyFromSeed(4);

        Future<void> openMenu(
          WidgetTester tester, {
          required bool isSeries,
          required int episodeCount,
        }) async {
          stubOwnedList();
          when(() => mockService.getListById('owned-list')).thenReturn(
            CuratedList(
              id: 'owned-list',
              name: 'Owned List',
              pubkey: author,
              videoEventIds: [
                for (var part = 1; part <= episodeCount; part++)
                  '34236:$author:part-$part',
              ],
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
              preservedTags: [
                if (isSeries) ['series', 'true'],
              ],
            ),
          );
          await tester.pumpWidget(
            buildSubject(listId: 'owned-list', listName: 'Owned List'),
          );
          await tester.pump();
          await tester.pump();
          await openOwnerSheet(tester);
          expect(
            find.text(
              isSeries ? l10n.seriesDeleteAction : l10n.listDeleteAction,
            ),
            findsOneWidget,
          );
        }

        testWidgets('opens its sheet for a series', (tester) async {
          await openMenu(tester, isSeries: true, episodeCount: 2);

          await tester.tap(find.text(l10n.seriesSaveVideoAction));
          await tester.pumpAndSettle();

          expect(find.text(l10n.shareSheetSaveToGallery), findsOneWidget);
          expect(find.text(l10n.shareSheetSaveWithWatermark), findsOneWidget);
        });

        testWidgets('is not offered for a list or a single episode', (
          tester,
        ) async {
          await openMenu(tester, isSeries: false, episodeCount: 2);
          expect(find.text(l10n.seriesSaveVideoAction), findsNothing);

          await tester.pumpWidget(const SizedBox.shrink());
          await openMenu(tester, isSeries: true, episodeCount: 1);
          expect(find.text(l10n.seriesSaveVideoAction), findsNothing);
        });
      });

      testWidgets('sheet offers edit and delete; manage and share sit below', (
        tester,
      ) async {
        stubOwnedList();

        await tester.pumpWidget(
          buildSubject(listId: 'owned-list', listName: 'Owned List'),
        );
        await tester.pump();
        await tester.pump();
        await openOwnerSheet(tester);

        expect(find.text(l10n.listEditInfoAction), findsOneWidget);
        expect(find.text(l10n.listDeleteAction), findsOneWidget);
        // Manage videos and Share are the header's buttons, not sheet tiles.
        expect(find.text(l10n.listShareButton), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text(l10n.listManageVideosAction),
          ),
          findsNothing,
        );
        // Reporting your own list stays disabled, as it is for videos.
        expect(find.text(l10n.listReportAction), findsNothing);
      });

      testWidgets('sheet tiles activate through the semantics owner', (
        tester,
      ) async {
        // The tiles exclude their child semantics, so the tap action must
        // live on the Semantics node itself — a pointer tap stays green on
        // the broken shape, only owner activation proves it (#7950).
        stubOwnedList();
        final semantics = tester.ensureSemantics();

        await tester.pumpWidget(
          buildSubject(
            listId: 'owned-list',
            listName: 'Owned List',
            videoEvents: [_videoEvent()],
          ),
        );
        await tester.pump();
        await openOwnerSheet(tester);

        tester.semantics.tap(
          find.semantics.byPredicate(
            (node) => node.identifier == 'list_edit_info_option',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ListInfoForm), findsOneWidget);
        semantics.dispose();
      });

      testWidgets('disables manage posts while the list is empty', (
        tester,
      ) async {
        stubOwnedList();

        await tester.pumpWidget(
          buildSubject(listId: 'owned-list', listName: 'Owned List'),
        );
        await tester.pump();
        await tester.pump();

        expect(
          tester.widget<DivineButton>(manageVideosButton()).onPressed,
          isNull,
        );
        await tester.tap(manageVideosButton());
        await tester.pumpAndSettle();

        // The tap is inert: no manage mode.
        expect(find.text(l10n.listRemoveVideosButton(0)), findsNothing);
      });

      group('adding episodes to an own series', () {
        const episode = '34236:owned-pubkey:one';

        void stubOwnedSeries(List<String> episodes, {bool isPublic = true}) {
          stubOwnedList();
          when(() => mockService.getListById('owned-list')).thenReturn(
            CuratedList(
              id: 'owned-list',
              name: 'Owned List',
              pubkey: 'owned-pubkey',
              videoEventIds: episodes,
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
              isPublic: isPublic,
              preservedTags: const [
                ['series', 'true'],
              ],
            ),
          );
        }

        Future<void> pumpManaging(
          WidgetTester tester, {
          List<VideoEvent> videoEvents = const [],
          bool canPost = true,
          bool episodeEditor = false,
          MockGoRouter? goRouter,
          List<Override> extraOverrides = const [],
          bool overrideVideoEvents = true,
        }) async {
          _usePhoneWindow(tester);
          await tester.pumpWidget(
            buildSubject(
              listId: 'owned-list',
              listName: 'Owned List',
              videoEvents: videoEvents,
              goRouter: goRouter,
              overrideVideoEvents: overrideVideoEvents,
              extraOverrides: [
                canPostIntoSeriesProvider.overrideWithValue(canPost),
                isFeatureEnabledProvider(
                  FeatureFlag.manageSeriesEpisodes,
                ).overrideWithValue(episodeEditor),
                ...extraOverrides,
              ],
            ),
          );
          await tester.pump();
          await tester.pump();
          await tester.tap(manageVideosButton());
          await tester.pumpAndSettle();
        }

        Finder addEpisodes() =>
            find.widgetWithText(DivineButton, l10n.seriesAddEpisodesAction);

        group('while the episode list is on', () {
          Future<MockGoRouter> pumpAndManage(
            WidgetTester tester, {
            required bool? saved,
            VoidCallback? onOpened,
          }) async {
            final goRouter = MockGoRouter();
            when(
              () => goRouter.push<bool>(any(), extra: any(named: 'extra')),
            ).thenAnswer((_) async {
              onOpened?.call();
              return saved;
            });
            await pumpManaging(
              tester,
              videoEvents: [_videoEvent()],
              goRouter: goRouter,
              episodeEditor: true,
            );
            return goRouter;
          }

          testWidgets('Manage opens it instead of the grid, and reports a '
              'save', (tester) async {
            stubOwnedSeries(const [episode]);

            final goRouter = await pumpAndManage(tester, saved: true);

            verify(
              () => goRouter.push<bool>(
                RoutePaths.seriesManageEpisodesFor(
                  pubkey: 'owned-pubkey',
                  listId: 'owned-list',
                ),
                extra: any(named: 'extra'),
              ),
            ).called(1);
            expect(find.text(l10n.listRemoveVideosButton(0)), findsNothing);
            expect(
              find.widgetWithText(
                DivineSnackbarContainer,
                l10n.seriesManageEpisodesSuccess,
              ),
              findsOneWidget,
            );
          });

          for (final (description, isPublic, fails) in [
            ('a private series with no available videos', false, false),
            ('a public series when video loading fails', true, true),
          ]) {
            testWidgets('opens the stored episodes of $description', (
              tester,
            ) async {
              stubOwnedSeries(const [episode], isPublic: isPublic);
              final goRouter = MockGoRouter();
              when(
                () => goRouter.push<bool>(any(), extra: any(named: 'extra')),
              ).thenAnswer((_) async => null);
              await pumpManaging(
                tester,
                canPost: false,
                goRouter: goRouter,
                overrideVideoEvents: false,
                episodeEditor: true,
                extraOverrides: [
                  curatedListVideoEventsProvider('owned-list').overrideWith(
                    (ref) => fails
                        ? Stream<List<VideoEvent>>.error(
                            Exception('relay unavailable'),
                          )
                        : Stream.value(const <VideoEvent>[]),
                  ),
                ],
              );

              verify(
                () => goRouter.push<bool>(
                  RoutePaths.seriesManageEpisodesFor(
                    pubkey: 'owned-pubkey',
                    listId: 'owned-list',
                  ),
                  extra: any(named: 'extra'),
                ),
              ).called(1);
            });
          }

          testWidgets('leaving it without saving reports nothing', (
            tester,
          ) async {
            stubOwnedSeries(const [episode]);

            await pumpAndManage(tester, saved: null);

            expect(manageVideosButton(), findsOneWidget);
            expect(find.byType(DivineSnackbarContainer), findsNothing);
          });
        });

        testWidgets('is offered until a video is selected for removal', (
          tester,
        ) async {
          stubOwnedSeries(const [episode]);
          await pumpManaging(tester, videoEvents: [_videoEvent()]);

          expect(addEpisodes(), findsOneWidget);

          await tester.tap(find.text('A cat video'));
          await tester.pump();

          expect(addEpisodes(), findsNothing);
          expect(find.text(l10n.listRemoveVideosButton(1)), findsOneWidget);
        });

        testWidgets('is offered on a series that has no episodes', (
          tester,
        ) async {
          stubOwnedSeries(const []);

          await pumpManaging(tester);

          expect(addEpisodes(), findsOneWidget);
        });

        testWidgets('is not offered while series are off', (tester) async {
          stubOwnedSeries(const [episode]);

          await pumpManaging(
            tester,
            videoEvents: [_videoEvent()],
            canPost: false,
          );

          expect(addEpisodes(), findsNothing);
          expect(find.text(l10n.listRemoveVideosButton(0)), findsOneWidget);
        });

        testWidgets('is not offered on a private series', (tester) async {
          stubOwnedSeries(const [episode], isPublic: false);

          await pumpManaging(tester, videoEvents: [_videoEvent()]);

          expect(addEpisodes(), findsNothing);
        });

        testWidgets('refreshes episodes after an unfinished move', (
          tester,
        ) async {
          stubOwnedSeries(const [episode]);
          final goRouter = MockGoRouter();
          var returned = false;
          when(
            () => goRouter.push<int>(any(), extra: any(named: 'extra')),
          ).thenAnswer((_) async {
            stubOwnedSeries(const [episode, '34236:owned-pubkey:two']);
            returned = true;
            return null;
          });
          await pumpManaging(
            tester,
            goRouter: goRouter,
            overrideVideoEvents: false,
            extraOverrides: [
              curatedListVideoEventsProvider('owned-list').overrideWith(
                (ref) => Stream.value([
                  _videoEvent(),
                  if (returned)
                    _videoEvent().copyWith(
                      id: 'moved-video',
                      title: 'Moved video',
                    ),
                ]),
              ),
            ],
          );

          await tester.tap(addEpisodes());
          await tester.pumpAndSettle();

          expect(find.text('Moved video'), findsOneWidget);
          expect(find.text(l10n.seriesAddEpisodesSuccess(1)), findsNothing);
        });

        testWidgets('opens the picker and reports what it added', (
          tester,
        ) async {
          stubOwnedSeries(const [episode]);
          final goRouter = MockGoRouter();
          when(
            () => goRouter.push<int>(any(), extra: any(named: 'extra')),
          ).thenAnswer((_) async => 2);
          await pumpManaging(
            tester,
            videoEvents: [_videoEvent()],
            goRouter: goRouter,
          );

          await tester.tap(addEpisodes());
          await tester.pumpAndSettle();

          verify(
            () => goRouter.push<int>(
              RoutePaths.seriesAddEpisodesFor(
                pubkey: 'owned-pubkey',
                listId: 'owned-list',
              ),
              extra: any(named: 'extra'),
            ),
          ).called(1);
          expect(
            find.widgetWithText(
              DivineSnackbarContainer,
              l10n.seriesAddEpisodesSuccess(2),
            ),
            findsOneWidget,
          );
          // Back to the series, out of manage mode.
          expect(manageVideosButton(), findsOneWidget);
        });
      });

      testWidgets('disables manage posts when the videos fail to load', (
        tester,
      ) async {
        stubOwnedList();

        await tester.pumpWidget(
          buildSubject(
            listId: 'owned-list',
            listName: 'Owned List',
            videoIds: null,
            overrideVideoEvents: false,
            extraOverrides: [
              curatedListVideoEventsProvider('owned-list').overrideWith(
                (ref) =>
                    Stream<List<VideoEvent>>.error(Exception('relay failure')),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        // The header stays above the error view, with Manage disabled: there
        // are no loaded posts to manage.
        expect(manageVideosButton(), findsOneWidget);
        expect(
          tester.widget<DivineButton>(manageVideosButton()).onPressed,
          isNull,
        );
        expect(find.text(l10n.listRemoveVideosButton(0)), findsNothing);
      });

      testWidgets("edit list info opens the sheet on the list's own values", (
        tester,
      ) async {
        stubOwnedList(name: 'Puppets', isPublic: false);
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          buildSubject(listId: 'owned-list', listName: 'Puppets'),
        );
        await tester.pump();
        await tester.pump();
        await openOwnerSheet(tester);
        await tester.tap(find.text(l10n.listEditInfoAction));
        await tester.pumpAndSettle();

        final form = find.byType(ListInfoForm);
        expect(form, findsOneWidget);
        expect(
          find.descendant(of: form, matching: find.text('Puppets')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: form,
            matching: find.text(l10n.listPrivateListSubtitle),
          ),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel(l10n.listSave), findsOneWidget);
      });

      testWidgets('hides Share for a list without an author', (
        tester,
      ) async {
        stubOwnedList(pubkey: null);

        await tester.pumpWidget(
          buildSubject(listId: 'owned-list', listName: 'Owned List'),
        );
        await tester.pump();
        await tester.pump();
        // Sharing needs the author for the list's web address.
        expect(find.byType(ShareListButton), findsNothing);
        await openOwnerSheet(tester);

        expect(find.text(l10n.listEditInfoAction), findsOneWidget);
        expect(find.text(l10n.listDeleteAction), findsOneWidget);
      });

      testWidgets('delete confirms then calls service and pops', (
        tester,
      ) async {
        stubOwnedList();
        final goRouter = MockGoRouter();
        when(goRouter.canPop).thenReturn(true);
        when(() => goRouter.pop<Object?>()).thenReturn(null);

        await tester.pumpWidget(
          buildSubject(
            listId: 'owned-list',
            listName: 'Owned List',
            goRouter: goRouter,
          ),
        );
        await tester.pump();
        await tester.pump();

        await openOwnerSheet(tester);
        await tester.tap(find.text(l10n.listDeleteAction));
        await tester.pumpAndSettle();
        expect(find.text(l10n.curatedListDeleteConfirmTitle), findsOneWidget);

        await tester.tap(find.text(l10n.commonDelete));
        await tester.pumpAndSettle();

        verify(
          () => mockService.deleteOwnedList(
            'owned-list',
            onRelayGap: any(named: 'onRelayGap'),
          ),
        ).called(1);
        verify(() => goRouter.pop<Object?>()).called(1);
        expect(find.text(l10n.curatedListDeletedSnack), findsOneWidget);
      });

      testWidgets('delete cancel dismisses without deleting', (tester) async {
        stubOwnedList();

        await tester.pumpWidget(
          buildSubject(listId: 'owned-list', listName: 'Owned List'),
        );
        await tester.pump();
        await tester.pump();

        await openOwnerSheet(tester);
        await tester.tap(find.text(l10n.listDeleteAction));
        await tester.pumpAndSettle();
        expect(find.text(l10n.curatedListDeleteConfirmTitle), findsOneWidget);

        await tester.tap(find.text(l10n.commonCancel));
        await tester.pumpAndSettle();

        verifyNever(
          () => mockService.deleteOwnedList(
            any(),
            onRelayGap: any(named: 'onRelayGap'),
          ),
        );
        expect(find.text(l10n.curatedListDeleteConfirmTitle), findsNothing);
      });

      group('while and after deleting', () {
        late Completer<bool> deletion;
        void Function(RelayGap gap)? reportGap;

        Future<void> deleteFromSheet(WidgetTester tester) async {
          await openOwnerSheet(tester);
          await tester.tap(find.text(l10n.listDeleteAction));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.commonDelete));
          // The indicator never settles, so let the dialog finish closing.
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
        }

        Future<void> confirmDeletion(WidgetTester tester) async {
          // Made inside the test body, so it completes on the test's clock.
          deletion = Completer<bool>();
          reportGap = null;
          when(
            () => mockService.deleteOwnedList(
              'owned-list',
              onRelayGap: any(named: 'onRelayGap'),
            ),
          ).thenAnswer((invocation) {
            reportGap =
                invocation.namedArguments[#onRelayGap]
                    as void Function(RelayGap gap)?;
            return deletion.future;
          });
          stubOwnedList();
          final goRouter = MockGoRouter();
          when(goRouter.canPop).thenReturn(false);
          await tester.pumpWidget(
            buildSubject(
              listId: 'owned-list',
              listName: 'Owned List',
              videoEvents: [_videoEvent()],
              goRouter: goRouter,
            ),
          );
          await tester.pump();
          await tester.pump();
          await deleteFromSheet(tester);
        }

        testWidgets('shows that the list is being deleted, and offers no '
            'second deletion', (tester) async {
          await confirmDeletion(tester);

          expect(find.bySemanticsLabel(l10n.commonLoading), findsOneWidget);
          expect(findByTooltip(l10n.curatedListActionsTooltip), findsNothing);

          deletion.complete(false);
          await tester.pumpAndSettle();

          expect(find.bySemanticsLabel(l10n.commonLoading), findsNothing);
          expect(findByTooltip(l10n.curatedListActionsTooltip), findsOneWidget);
        });

        testWidgets('cannot open the manage view while the list is being '
            'deleted', (tester) async {
          await confirmDeletion(tester);

          DivineButton manage() =>
              tester.widget<DivineButton>(manageVideosButton());
          expect(manage().onPressed, isNull);

          deletion.complete(false);
          await tester.pumpAndSettle();

          expect(manage().onPressed, isNotNull);
        });

        testWidgets('names the relay that kept the list from being deleted', (
          tester,
        ) async {
          await confirmDeletion(tester);

          reportGap?.call(const RelaysUnanswered(['wss://silent.example']));
          deletion.complete(false);
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.relaysUnansweredNothingChanged(1, 'silent.example')),
            findsOneWidget,
          );
          expect(find.text(l10n.relaysManageAction), findsOneWidget);
          expect(find.text(l10n.curatedListDeleteFailed), findsNothing);
        });

        testWidgets('takes the message back when the list is deleted again', (
          tester,
        ) async {
          final namesTheRelay = find.text(
            l10n.relaysUnansweredNothingChanged(1, 'silent.example'),
          );
          await confirmDeletion(tester);
          reportGap?.call(const RelaysUnanswered(['wss://silent.example']));
          deletion.complete(false);
          await tester.pumpAndSettle();
          expect(namesTheRelay, findsOneWidget);
          deletion = Completer<bool>();

          await deleteFromSheet(tester);
          // The frame that takes the message down, once its exit is over.
          await tester.pump(const Duration(seconds: 1));

          expect(find.bySemanticsLabel(l10n.commonLoading), findsOneWidget);
          expect(namesTheRelay, findsNothing);

          deletion.complete(true);
          await tester.pumpAndSettle();
          expect(find.text(l10n.curatedListDeletedSnack), findsOneWidget);
        });

        testWidgets('keeps its own message when no relay is to blame', (
          tester,
        ) async {
          await confirmDeletion(tester);

          deletion.complete(false);
          await tester.pumpAndSettle();

          expect(find.text(l10n.curatedListDeleteFailed), findsOneWidget);
          expect(find.text(l10n.relaysManageAction), findsNothing);
        });

        testWidgets('ends without an error when the page was left meanwhile', (
          tester,
        ) async {
          await confirmDeletion(tester);
          await tester.pumpWidget(const SizedBox.shrink());

          deletion.complete(false);
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
        });
      });

      testWidgets(
        'delete confirmation buttons no-op once their route is torn down',
        (tester) async {
          stubOwnedList();

          await tester.pumpWidget(
            buildSubject(listId: 'owned-list', listName: 'Owned List'),
          );
          await tester.pump();
          await tester.pump();

          await openOwnerSheet(tester);
          await tester.tap(find.text(l10n.listDeleteAction));
          await tester.pumpAndSettle();

          VoidCallback actionFor(String label) => tester
              .widget<TextButton>(
                find.ancestor(
                  of: find.text(label),
                  matching: find.byType(TextButton),
                ),
              )
              .onPressed!;

          final cancel = actionFor(l10n.commonCancel);
          final confirm = actionFor(l10n.commonDelete);

          // Stands in for anything that drops the dialog's route while the
          // tap is in flight — a feature-flag flip re-inflating the app
          // shell, a redirect, a deep link.
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();

          expect(cancel, returnsNormally);
          expect(confirm, returnsNormally);
        },
      );
    });

    group('playback from a list position', () {
      final author = testPubkeyFromSeed(3);
      final references = [
        for (var part = 1; part <= 3; part++) '34236:$author:part-$part',
      ];

      VideoEvent part(int number) => VideoEvent(
        id: 'part-$number-event',
        pubkey: author,
        content: '',
        title: 'Part $number',
        videoUrl: 'https://example.com/part-$number.mp4',
        thumbnailUrl: 'https://example.com/part-$number.jpg',
        duration: 5,
        createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
        timestamp: DateTime(2026),
        rawTags: {'d': 'part-$number'},
      );

      Finder player() => find.byType(ListVideoPlayerMode);

      String playing(WidgetTester tester) {
        final mode = tester.widget<ListVideoPlayerMode>(player());
        return mode.videos[mode.activeIndex].id;
      }

      testWidgets('plays the video at the requested list position', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            // Emitted out of list order, as a cache hit before a relay answer.
            videoEvents: [part(2), part(1), part(3)],
            initialListIndex: 0,
          ),
        );
        await tester.pump();

        expect(playing(tester), equals(part(1).id));
      });

      testWidgets('marks the list it plays, so its series chip hides', (
        tester,
      ) async {
        when(
          () => mockService.isOwnedList('$author:road-trip'),
        ).thenReturn(false);
        when(
          () => mockService.isSubscribedToList('$author:road-trip'),
        ).thenReturn(false);
        await tester.pumpWidget(
          buildSubject(
            listId: 'road-trip',
            authorPubkey: author,
            videoIds: references,
            videoEvents: [part(1), part(2), part(3)],
            initialListIndex: 0,
          ),
        );
        await tester.pump();

        final scope = tester.widget<PlayingListScope>(
          find.ancestor(of: player(), matching: find.byType(PlayingListScope)),
        );
        expect(scope.plays('30005:$author:road-trip'), isTrue);
        expect(scope.plays('30005:$author:other-series'), isFalse);
      });

      testWidgets('opens the grid without a requested position', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            videoEvents: [part(1), part(2), part(3)],
          ),
        );
        await tester.pump();

        expect(player(), findsNothing);
        expect(find.byType(ComposableVideoGrid), findsOneWidget);
      });

      testWidgets('opens a video also listed earlier by event id', (
        tester,
      ) async {
        final video = part(1).copyWith(id: 'a' * 64);
        await tester.pumpWidget(
          buildSubject(
            videoIds: [video.id, references.first],
            videoEvents: [video],
            initialListIndex: 1,
          ),
        );
        await tester.pump();

        expect(playing(tester), video.id);
      });

      for (final position in [-1, 3]) {
        testWidgets('stays on the grid for the position $position', (
          tester,
        ) async {
          await tester.pumpWidget(
            buildSubject(
              videoIds: references,
              videoEvents: [part(1), part(2), part(3)],
              initialListIndex: position,
            ),
          );
          await tester.pump();

          expect(player(), findsNothing);
          expect(find.byType(ComposableVideoGrid), findsOneWidget);
        });
      }

      testWidgets('stays on the grid instead of playing a later part', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            videoEvents: [part(2), part(3)],
            initialListIndex: 0,
          ),
        );
        await tester.pump();

        expect(player(), findsNothing);
        expect(find.byType(ComposableVideoGrid), findsOneWidget);
      });

      testWidgets('stays on the grid when the requested video has no media', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            videoEvents: [
              part(1).copyWith(videoUrl: ''),
              part(2),
            ],
            initialListIndex: 0,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(player(), findsNothing);
        expect(find.byType(DiVineAppBar), findsOneWidget);
      });

      testWidgets('opens a playable revision after one without media', (
        tester,
      ) async {
        final playable = part(1).copyWith(id: 'part-1-revision');
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            videoEvents: [
              part(1).copyWith(videoUrl: ''),
              playable,
              part(2),
            ],
            initialListIndex: 0,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(playing(tester), playable.id);
      });

      testWidgets(
        'stays on the grid when the requested video is known broken',
        (
          tester,
        ) async {
          final tracker = _MockBrokenVideoTracker();
          when(() => tracker.isVideoBroken(part(1).id)).thenReturn(true);
          when(() => tracker.isVideoBroken(part(2).id)).thenReturn(false);
          when(() => tracker.brokenVideoIds).thenReturn([part(1).id]);
          when(() => tracker.markedVideoIds)
              .thenAnswer((_) => const Stream.empty());
          await tester.pumpWidget(
            buildSubject(
              videoIds: references,
              videoEvents: [part(1), part(2)],
              initialListIndex: 0,
              extraOverrides: [
                brokenVideoTrackerProvider.overrideWith((_) async => tracker),
              ],
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(player(), findsNothing);
          expect(find.byType(DiVineAppBar), findsOneWidget);
        },
      );

      testWidgets('plays the selected tile after the grid filters a video', (
        tester,
      ) async {
        final tracker = _MockBrokenVideoTracker();
        when(() => tracker.isVideoBroken(part(1).id)).thenReturn(true);
        when(() => tracker.isVideoBroken(part(2).id)).thenReturn(false);
        when(() => tracker.isVideoBroken(part(3).id)).thenReturn(false);
        when(() => tracker.brokenVideoIds).thenReturn([part(1).id]);
        when(() => tracker.markedVideoIds)
            .thenAnswer((_) => const Stream.empty());
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            videoEvents: [part(1), part(2), part(3)],
            extraOverrides: [
              brokenVideoTrackerProvider.overrideWith((_) async => tracker),
            ],
          ),
        );
        await tester.pump();

        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        grid.onVideoTap([part(2), part(3)], 1, () => null);
        await tester.pump();

        expect(playing(tester), part(3).id);
      });

      testWidgets('opens the tapped video even if an earlier part arrives', (
        tester,
      ) async {
        final videos = StreamController<List<VideoEvent>>();
        addTearDown(videos.close);
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            overrideVideoEvents: false,
            extraOverrides: [
              videoEventsByIdsProvider(
                references,
              ).overrideWith((ref) => videos.stream),
            ],
          ),
        );
        videos.add([part(2)]);
        await tester.pump();

        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        grid.onVideoTap([part(2)], 0, () => null);
        videos.add([part(1), part(2)]);
        await tester.pump();

        expect(playing(tester), part(2).id);
      });

      testWidgets('can return to the grid if the tapped video disappears', (
        tester,
      ) async {
        final videos = StreamController<List<VideoEvent>>();
        addTearDown(videos.close);
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            overrideVideoEvents: false,
            extraOverrides: [
              videoEventsByIdsProvider(
                references,
              ).overrideWith((ref) => videos.stream),
            ],
          ),
        );
        videos.add([part(2)]);
        await tester.pump();

        tester
            .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
            .onVideoTap([part(2)], 0, () => null);
        videos.add([part(1)]);
        await tester.pump();

        expect(find.text(l10n.curatedListVideoNotAvailable), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pump();

        expect(find.byType(ComposableVideoGrid), findsOneWidget);
      });

      testWidgets('keeps the back button until the requested video arrives', (
        tester,
      ) async {
        final videos = StreamController<List<VideoEvent>>();
        addTearDown(videos.close);
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            initialListIndex: 1,
            overrideVideoEvents: false,
            extraOverrides: [
              videoEventsByIdsProvider(
                references,
              ).overrideWith((ref) => videos.stream),
            ],
          ),
        );
        await tester.pump();

        expect(player(), findsNothing);
        expect(find.byType(DiVineAppBar), findsOneWidget);

        videos.add([part(1)]);
        await tester.pump();
        expect(player(), findsNothing);

        videos.add([part(1), part(2)]);
        await tester.pump();
        expect(playing(tester), equals(part(2).id));
      });

      testWidgets('keeps playing when the list changes after it opened', (
        tester,
      ) async {
        final videos = StreamController<List<VideoEvent>>();
        addTearDown(videos.close);
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            initialListIndex: 0,
            overrideVideoEvents: false,
            extraOverrides: [
              videoEventsByIdsProvider(
                references,
              ).overrideWith((ref) => videos.stream),
            ],
          ),
        );
        videos.add([part(1), part(2), part(3)]);
        await tester.pump();
        await tester.pump();

        // A reload after blocking the first part's author drops it.
        videos.add([part(2), part(3)]);
        await tester.pump();

        expect(player(), findsOneWidget);
      });

      testWidgets('adds late parts without changing the playing video', (
        tester,
      ) async {
        final earlier = part(1).copyWith(
          eventKind: 34235,
          addressableDTag: 'chapter',
          vineId: 'chapter',
        );
        final selected = part(2).copyWith(
          eventKind: 34236,
          addressableDTag: 'chapter',
          vineId: 'chapter',
        );
        final list = [
          '34235:$author:chapter',
          '34236:$author:chapter',
          references.last,
        ];
        final videos = StreamController<List<VideoEvent>>();
        addTearDown(videos.close);
        await tester.pumpWidget(
          buildSubject(
            videoIds: list,
            initialListIndex: 1,
            overrideVideoEvents: false,
            extraOverrides: [
              videoEventsByIdsProvider(
                list,
              ).overrideWith((ref) => videos.stream),
            ],
          ),
        );
        videos.add([selected]);
        await tester.pump();
        await tester.pump();

        FullscreenFeedBloc playback() => tester
            .element(find.byType(FullscreenFeedContent))
            .read<FullscreenFeedBloc>();
        expect(playback().state.currentVideo?.id, selected.id);

        videos.add([earlier, selected, part(3)]);
        await tester.pump();
        await tester.pump();

        expect(playback().state.videos.map((video) => video.id), [
          earlier.id,
          selected.id,
          part(3).id,
        ]);
        expect(playback().state.currentVideo?.id, selected.id);

        final revised = selected.copyWith(id: 'part-2-revision');
        videos.add([earlier, revised, part(3)]);
        await tester.pump();
        await tester.pump();

        expect(playback().state.currentVideo?.id, revised.id);
      });

      testWidgets('backing out of the requested video lands on the grid', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            videoEvents: [part(1), part(2), part(3)],
            initialListIndex: 0,
          ),
        );
        await tester.pump();
        expect(player(), findsOneWidget);

        tester.widget<ListVideoPlayerMode>(player()).onExit();
        await tester.pump();
        await tester.pump();

        expect(player(), findsNothing);
        expect(find.byType(ComposableVideoGrid), findsOneWidget);
      });
    });

    group('series grid', () {
      final author = testPubkeyFromSeed(4);
      final noteId = 'c' * 64;
      // An entry that is not an episode, then three episodes.
      final references = [
        noteId,
        for (var part = 1; part <= 3; part++) '34236:$author:part-$part',
      ];

      VideoEvent part(int number) => VideoEvent(
        id: 'part-$number-event',
        pubkey: author,
        content: '',
        title: 'Part $number',
        videoUrl: 'https://example.com/part-$number.mp4',
        thumbnailUrl: 'https://example.com/part-$number.jpg',
        duration: 5,
        createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
        timestamp: DateTime(2026),
        rawTags: {'d': 'part-$number'},
        addressableDTag: 'part-$number',
      );

      CuratedList roadTrip({required bool isSeries}) => CuratedList(
        id: 'external-list',
        name: 'Road trip',
        pubkey: author,
        videoEventIds: references,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        preservedTags: [
          if (isSeries) ['series', 'true'],
        ],
      );

      Finder episodeBadges() => find.textContaining(RegExp('^Ep '));

      /// Signs [viewer] in with a ready signer and answers the notify list
      /// with [followedSeries], so the series bell can be offered.
      List<Override> bellOverrides({
        required String viewer,
        required NotifySubscriptionsRepository notify,
        Set<String> followedSeries = const {},
      }) {
        final client = _MockNostrClient();
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(viewer);
        when(
          () => notify.watchSeriesSubscriptions(ownerPubkey: viewer),
        ).thenAnswer((_) => Stream.value(followedSeries));
        return [
          nostrSessionProvider.overrideWith(
            () => FixedNostrSession(
              NostrSessionReadiness.nostrReady(pubkey: viewer, client: client),
            ),
          ),
          notifySubscriptionsRepositoryProvider.overrideWithValue(notify),
        ];
      }

      List<String> gridVideoIds(WidgetTester tester) => [
        for (final video
            in tester
                .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
                .videos)
          video.id,
      ];

      testWidgets(
        'withholds the episode strip thumbnail of an episode whose creator '
        'warning has a reason Divine has no label for',
        (tester) async {
          _usePhoneWindow(tester);
          final warned = part(
            2,
          ).copyWith(contentWarningLabels: const ['flashing images']);
          await tester.pumpWidget(
            buildSubject(
              videoIds: references,
              videoEvents: [
                _videoEvent(id: noteId),
                part(1),
                warned,
                part(3),
              ],
              discoveredList: roadTrip(isSeries: true),
              initialListIndex: 1,
              extraOverrides: [
                isFeatureEnabledProvider(
                  FeatureFlag.seriesPlayer,
                ).overrideWithValue(true),
              ],
            ),
          );
          await tester.pump();

          final isWarned = tester
              .widget<ListVideoPlayerMode>(find.byType(ListVideoPlayerMode))
              .isThumbnailWarned!;
          expect(isWarned(part(1)), isFalse);
          expect(isWarned(warned), isTrue);
        },
      );

      VideoEvent compatiblePart(int number) =>
          part(number).copyWith(dimensions: '720x1280');

      Widget compatibleSeries({
        List<VideoEvent>? videoEvents,
        int? initialListIndex = 2,
        bool communityWarnings = false,
        List<Override> extraOverrides = const [],
        VideoVisibilityPolicy visibilityPolicy = const VideoVisibilityPolicy(),
        DeletedVideoFilter? deletedFilter,
      }) => buildSubject(
        videoIds: references,
        videoEvents:
            videoEvents ??
            [compatiblePart(1), compatiblePart(2), compatiblePart(3)],
        discoveredList: roadTrip(isSeries: true),
        initialListIndex: initialListIndex,
        visibilityPolicy: visibilityPolicy,
        deletedFilter: deletedFilter,
        extraOverrides: [
          for (final flag in [
            FeatureFlag.seriesPlayer,
            FeatureFlag.seriesContinuousPlayback,
          ])
            isFeatureEnabledProvider(flag).overrideWithValue(true),
          isFeatureEnabledProvider(FeatureFlag.communityContentWarnings)
              .overrideWithValue(communityWarnings),
          videoEventServiceProvider.overrideWithValue(
            createMockVideoEventService(),
          ),
          ...extraOverrides,
        ],
      );

      void answerNativePlayer(WidgetTester tester) {
        const channel = MethodChannel('divine_video_player');
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method != 'create') return null;
          final arguments = call.arguments as Map<Object?, Object?>;
          installMockDivineVideoPlayer(playerId: arguments['id']! as int);
          return {'textureId': 7};
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      }

      testWidgets('uses the feed when an episode elsewhere in the series '
          'is already known broken', (tester) async {
        _usePhoneWindow(tester);
        final tracker = _MockBrokenVideoTracker();
        when(() => tracker.isVideoBroken(any())).thenReturn(false);
        when(() => tracker.isVideoBroken(part(1).id)).thenReturn(true);
        when(() => tracker.brokenVideoIds).thenReturn([part(1).id]);
        when(() => tracker.markedVideoIds)
            .thenAnswer((_) => const Stream.empty());

        await tester.pumpWidget(
          compatibleSeries(
            extraOverrides: [
              brokenVideoTrackerProvider.overrideWith((_) async => tracker),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.byType(SeriesContinuousPlayer), findsNothing);
        final feed = tester.widget<PooledFullscreenVideoFeedScreen>(
          find.byType(PooledFullscreenVideoFeedScreen),
        );
        expect(feed.initialVideoId, part(2).id);
        expect(feed.autoAdvance, isTrue);
        final feedState = tester
            .element(find.byType(FullscreenFeedContent))
            .read<FullscreenFeedBloc>()
            .state;
        expect(feedState.videos.map((video) => video.id), [
          part(2).id,
          part(3).id,
        ]);
      });

      bool isFirstPart(VideoEvent video) => video.id == part(1).id;
      for (final (reason, visibilityPolicy, deletedFilter) in [
        (
          'is hidden from the viewer',
          VideoVisibilityPolicy(isSourceHidden: isFirstPart),
          null,
        ),
        ('was deleted', const VideoVisibilityPolicy(), isFirstPart),
      ]) {
        testWidgets('uses the feed when an episode elsewhere in the series '
            '$reason', (tester) async {
          _usePhoneWindow(tester);
          // Without an answer the one-video player gives up, and the feed
          // would show for that reason instead.
          answerNativePlayer(tester);

          await tester.pumpWidget(
            compatibleSeries(
              visibilityPolicy: visibilityPolicy,
              deletedFilter: deletedFilter,
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(find.byType(SeriesContinuousPlayer), findsNothing);
          final feedState = tester
              .element(find.byType(FullscreenFeedContent))
              .read<FullscreenFeedBloc>()
              .state;
          expect(feedState.videos.map((video) => video.id), [
            part(2).id,
            part(3).id,
          ]);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        });
      }

      testWidgets('a grid tap waits on the feed when the broken-video '
          'tracker is hydrating again', (tester) async {
        _usePhoneWindow(tester);
        answerNativePlayer(tester);
        final tracker = _MockBrokenVideoTracker();
        when(() => tracker.isVideoBroken(any())).thenReturn(false);
        when(() => tracker.brokenVideoIds).thenReturn([]);
        when(() => tracker.markedVideoIds)
            .thenAnswer((_) => const Stream.empty());
        final refresh = Completer<BrokenVideoTracker>();
        var refreshing = false;
        final episodes = [compatiblePart(1), compatiblePart(2)];
        await tester.pumpWidget(
          compatibleSeries(
            videoEvents: episodes,
            initialListIndex: null,
            extraOverrides: [
              brokenVideoTrackerProvider.overrideWith(
                (_) => refreshing ? refresh.future : Future.value(tracker),
              ),
            ],
          ),
        );
        await tester.pump();

        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(ComposableVideoGrid)),
        );
        refreshing = true;
        container.invalidate(brokenVideoTrackerProvider);
        grid.onVideoTap(episodes, 1, () => null);
        await tester.pump();
        await tester.pump();

        expect(find.byType(SeriesContinuousPlayer), findsNothing);
        expect(find.byType(PooledFullscreenVideoFeedScreen), findsOneWidget);
        refresh.complete(tracker);
        await tester.pump();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });

      testWidgets('a stale series grid tap shows unavailable when every '
          'episode has become unavailable', (tester) async {
        _usePhoneWindow(tester);
        answerNativePlayer(tester);
        final tracker = _MockBrokenVideoTracker();
        final brokenIds = <String>{};
        when(() => tracker.isVideoBroken(any())).thenAnswer(
          (call) => brokenIds.contains(call.positionalArguments.single),
        );
        when(() => tracker.brokenVideoIds)
            .thenAnswer((_) => brokenIds.toList());
        when(() => tracker.markedVideoIds)
            .thenAnswer((_) => const Stream.empty());
        final episodes = [compatiblePart(1), compatiblePart(2)];
        await tester.pumpWidget(
          compatibleSeries(
            videoEvents: episodes,
            initialListIndex: null,
            extraOverrides: [
              brokenVideoTrackerProvider.overrideWith((_) async => tracker),
            ],
          ),
        );
        await tester.pump();

        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        brokenIds.addAll(episodes.map((video) => video.id));
        grid.onVideoTap(episodes, 1, () => null);
        await tester.pump();
        await tester.pump();

        expect(find.byType(PooledFullscreenVideoFeedScreen), findsNothing);
        expect(find.text(l10n.curatedListVideoNotAvailable), findsOneWidget);
      });

      for (final reactionsOnAtOpen in [true, false]) {
        testWidgets(
          reactionsOnAtOpen
              ? 'opens the feed when Reactions is already on'
              : 'hands the current episode to the feed when Reactions turns on',
          (tester) async {
            _usePhoneWindow(tester);
            final reactions = FeedReactionsCubit(
              sharedPreferences: createMockSharedPreferences(),
            );
            addTearDown(reactions.close);
            await reactions.setEnabled(enabled: reactionsOnAtOpen);
            if (!reactionsOnAtOpen) answerNativePlayer(tester);

            await tester.pumpWidget(
              BlocProvider<FeedReactionsCubit>.value(
                value: reactions,
                child: compatibleSeries(),
              ),
            );
            await tester.pump();
            await tester.pump();

            if (!reactionsOnAtOpen) {
              final continuous = tester.widget<SeriesContinuousPlayer>(
                find.byType(SeriesContinuousPlayer),
              );
              continuous.onEpisodeShown!(part(3));
              await reactions.setEnabled(enabled: true);
              await tester.pump();
            }
            expect(find.byType(SeriesContinuousPlayer), findsNothing);
            final feed = tester.widget<PooledFullscreenVideoFeedScreen>(
              find.byType(PooledFullscreenVideoFeedScreen),
            );
            expect(
              feed.initialVideoId,
              part(reactionsOnAtOpen ? 2 : 3).id,
            );
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          },
        );
      }

      for (final (multipleEpisodes, hasCaptions) in [
        (true, true),
        (true, false),
        (false, true),
      ]) {
        final usesFeed = multipleEpisodes && hasCaptions;
        testWidgets(
          'Windows ${usesFeed ? 'uses the feed' : 'keeps continuous playback'}'
          ' with ${multipleEpisodes ? 'multiple episodes' : 'one episode'}'
          ' and ${hasCaptions ? 'captions' : 'no captions'}',
          (tester) async {
            _usePhoneWindow(tester);
            answerNativePlayer(tester);
            final starting = compatiblePart(2);
            await tester.pumpWidget(
              compatibleSeries(
                videoEvents: [
                  if (multipleEpisodes) compatiblePart(1),
                  if (hasCaptions)
                    starting.copyWith(
                      textTrackContent: 'WEBVTT\n\n00:01.000 --> 00:02.000\nHi',
                    )
                  else
                    starting,
                ],
              ),
            );
            await tester.pump();
            await tester.pump();

            expect(
              find.byType(SeriesContinuousPlayer),
              usesFeed ? findsNothing : findsOneWidget,
            );
            if (usesFeed) {
              final feed = tester.widget<PooledFullscreenVideoFeedScreen>(
                find.byType(PooledFullscreenVideoFeedScreen),
              );
              expect(feed.autoAdvance, isTrue);
            }
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          },
          variant: TargetPlatformVariant.only(TargetPlatform.windows),
        );
      }

      testWidgets(
        'uncached community warnings keep a series in the feed player',
        (tester) async {
          _usePhoneWindow(tester);
          await tester.pumpWidget(compatibleSeries(communityWarnings: true));
          await tester.pump();
          expect(find.byType(PooledFullscreenVideoFeedScreen), findsOneWidget);
        },
      );

      testWidgets(
        'Linux uses the feed with Auto on for a compatible series',
        (tester) async {
          _usePhoneWindow(tester);
          await tester.pumpWidget(compatibleSeries());
          await tester.pump();
          final feed = tester.widget<PooledFullscreenVideoFeedScreen>(
            find.byType(PooledFullscreenVideoFeedScreen),
          );
          expect(feed.autoAdvance, isTrue);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.linux),
      );

      testWidgets('numbers its episodes, keeping a gap for a missing one', (
        tester,
      ) async {
        _usePhoneWindow(tester);
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            // Part 2 did not load.
            videoEvents: [
              _videoEvent(id: noteId),
              part(1),
              part(3),
            ],
            discoveredList: roadTrip(isSeries: true),
          ),
        );
        await tester.pump();

        expect(episodeBadges(), findsNWidgets(2));
        expect(find.text(l10n.videoSeriesEpisodeBadge('1')), findsOneWidget);
        final third = find.text(l10n.videoSeriesEpisodeBadge('3'));
        final tile = tester.widget<OwnerVideoActionsTile>(
          find.ancestor(
            of: third,
            matching: find.byType(OwnerVideoActionsTile),
          ),
        );
        expect(tile.video.id, equals(part(3).id));
      });

      testWidgets('numbers nothing on a list that is not a series', (
        tester,
      ) async {
        final readVideoIds = <List<String>>[];

        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            videoEvents: [
              _videoEvent(id: noteId),
              part(1),
              part(3),
            ],
            discoveredList: roadTrip(isSeries: false),
            readVideoIds: readVideoIds,
          ),
        );
        await tester.pump();

        // Every entry is read, not only the author's own videos, and the one
        // added last comes first.
        expect(readVideoIds, isNotEmpty);
        expect(
          readVideoIds,
          everyElement(equals(references.reversed.toList())),
        );
        expect(episodeBadges(), findsNothing);
        expect(
          gridVideoIds(tester),
          equals([noteId, part(1).id, part(3).id]),
        );
        expect(find.text(l10n.listVideoCount(4)), findsOneWidget);
      });

      testWidgets('reads a list put in order by hand in that order', (
        tester,
      ) async {
        final readVideoIds = <List<String>>[];

        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            videoEvents: [part(1), part(2), part(3)],
            discoveredList: roadTrip(
              isSeries: false,
            ).copyWith(playOrder: PlayOrder.manual),
            readVideoIds: readVideoIds,
          ),
        );
        await tester.pump();

        expect(readVideoIds, isNotEmpty);
        expect(readVideoIds, everyElement(equals(references)));
      });

      testWidgets('reads and counts only its episodes', (tester) async {
        final guestAuthor = testPubkeyFromSeed(5);
        final withGuest = [...references, '34236:$guestAuthor:guest'];
        final readVideoIds = <List<String>>[];

        await tester.pumpWidget(
          buildSubject(
            videoIds: withGuest,
            videoEvents: [part(1), part(3)],
            discoveredList: roadTrip(
              isSeries: true,
            ).copyWith(videoEventIds: withGuest),
            readVideoIds: readVideoIds,
          ),
        );
        await tester.pump();

        // Neither the entry named by event id nor another creator's video.
        expect(readVideoIds, isNotEmpty);
        expect(readVideoIds, everyElement(equals(references.sublist(1))));
        expect(gridVideoIds(tester), equals([part(1).id, part(3).id]));
        // Part 2 did not load but is still an episode of the series.
        expect(find.text(l10n.listVideoCount(3)), findsOneWidget);
      });

      testWidgets('reads its episodes again on Retry after a failure', (
        tester,
      ) async {
        final readVideoIds = <List<String>>[];

        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            discoveredList: roadTrip(isSeries: true),
            overrideVideoEvents: false,
            extraOverrides: [
              videoEventsByIdsProvider.overrideWith((ref, ids) {
                readVideoIds.add(ids);
                return Stream.error(Exception('relay unavailable'));
              }),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(readVideoIds, hasLength(1));

        await tester.tap(find.text(l10n.commonRetry));
        await tester.pump();
        await tester.pump();

        expect(readVideoIds, hasLength(2));
        expect(readVideoIds.last, equals(references.sublist(1)));
      });

      testWidgets('plays an episode from its list position, past an entry '
          'that is not one', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            videoEvents: [part(1), part(2), part(3)],
            discoveredList: roadTrip(isSeries: true),
            // Part 2 is the third entry of the list.
            initialListIndex: 2,
          ),
        );
        await tester.pump();

        final mode = tester.widget<ListVideoPlayerMode>(
          find.byType(ListVideoPlayerMode),
        );
        expect(mode.videos[mode.activeIndex].id, equals(part(2).id));
        expect(
          [for (final video in mode.videos) video.id],
          equals([part(1).id, part(2).id, part(3).id]),
        );
      });

      for (final enabled in [true, false]) {
        testWidgets(
          '${enabled ? 'gives' : 'does not give'} the player the series '
          'with the series player ${enabled ? 'on' : 'off'}',
          (tester) async {
            final series = roadTrip(isSeries: true);
            await tester.pumpWidget(
              buildSubject(
                videoIds: references,
                videoEvents: [part(1), part(2), part(3)],
                discoveredList: series,
                initialListIndex: 2,
                extraOverrides: [
                  isFeatureEnabledProvider(
                    FeatureFlag.seriesPlayer,
                  ).overrideWithValue(enabled),
                ],
              ),
            );
            await tester.pump();

            final mode = tester.widget<ListVideoPlayerMode>(
              find.byType(ListVideoPlayerMode),
            );
            expect(mode.series, enabled ? equals(series) : isNull);
            expect(mode.lastSeenAt, enabled ? isNotNull : isNull);
          },
        );
      }

      for (final notified in [true, false]) {
        testWidgets('shows whether the viewer is told about new episodes of '
            "someone else's series: $notified", (tester) async {
          final notify = _MockNotifySubscriptionsRepository();
          await tester.pumpWidget(
            buildSubject(
              videoIds: references,
              videoEvents: [part(1), part(2), part(3)],
              discoveredList: roadTrip(isSeries: true),
              initialListIndex: 2,
              extraOverrides: [
                isFeatureEnabledProvider(
                  FeatureFlag.seriesPlayer,
                ).overrideWithValue(true),
                ...bellOverrides(
                  viewer: testPubkeyFromSeed(5),
                  notify: notify,
                  followedSeries: {
                    if (notified) '30005:$author:external-list',
                  },
                ),
              ],
            ),
          );
          await tester.pump();
          await tester.pump();

          final mode = tester.widget<ListVideoPlayerMode>(
            find.byType(ListVideoPlayerMode),
          );
          expect(mode.seriesFollow, isNotNull);
          expect(mode.seriesFollow!.isFollowing, notified);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(minutes: 1));
        });
      }

      testWidgets('the bell asks for new episodes instead of following the '
          'list', (tester) async {
        final notify = _MockNotifySubscriptionsRepository();
        when(
          () => notify.subscribeToSeries(
            ownerPubkey: any(named: 'ownerPubkey'),
            seriesCoordinate: any(named: 'seriesCoordinate'),
          ),
        ).thenAnswer(
          (_) async => const PeopleListPublishResult.submitted(eventId: 'e'),
        );
        isSubscribed = false;
        final viewer = testPubkeyFromSeed(5);
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            videoEvents: [part(1), part(2), part(3)],
            discoveredList: roadTrip(isSeries: true),
            initialListIndex: 2,
            extraOverrides: [
              isFeatureEnabledProvider(
                FeatureFlag.seriesPlayer,
              ).overrideWithValue(true),
              ...bellOverrides(viewer: viewer, notify: notify),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        tester
            .widget<ListVideoPlayerMode>(find.byType(ListVideoPlayerMode))
            .seriesFollow!
            .onToggle!();
        await tester.pump();
        await tester.pump();

        verify(
          () => notify.subscribeToSeries(
            ownerPubkey: viewer,
            seriesCoordinate: '30005:$author:external-list',
          ),
        ).called(1);
        verifyNever(() => mockService.subscribeToList(any(), any()));
        expect(
          tester
              .widget<ListVideoPlayerMode>(find.byType(ListVideoPlayerMode))
              .seriesFollow!
              .isFollowing,
          isTrue,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(minutes: 1));
      });

      testWidgets('keeps playing when the series is stored while it plays', (
        tester,
      ) async {
        final series = roadTrip(isSeries: true);
        isSubscribed = false;
        final storedVideos = StreamController<List<VideoEvent>>();
        addTearDown(() => unawaited(storedVideos.close()));
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            discoveredList: series,
            initialListIndex: 2,
            overrideVideoEvents: false,
            extraOverrides: [
              isFeatureEnabledProvider(
                FeatureFlag.seriesPlayer,
              ).overrideWithValue(true),
              videoEventsByIdsProvider.overrideWith(
                (ref, ids) => Stream.value([part(1), part(2), part(3)]),
              ),
              curatedListVideoEventsProvider(
                'external-list',
              ).overrideWith((ref) => storedVideos.stream),
            ],
          ),
        );
        await tester.pump();
        final player = tester.state(find.byType(ListVideoPlayerMode));

        // Following it from the grid's header, or on another device, stores
        // the list, so the screen reads the stored copy from then on instead
        // of the ids it was opened with.
        when(() => mockService.getListById('external-list')).thenReturn(series);
        isSubscribed = true;
        ProviderScope.containerOf(
          tester.element(find.byType(CuratedListFeedScreen)),
        ).invalidate(curatedListsStateProvider);
        await tester.pump();
        await tester.pump();

        // The stored copy has not arrived yet; the player stays up.
        expect(find.byType(ListVideoPlayerMode), findsOneWidget);
        expect(tester.state(find.byType(ListVideoPlayerMode)), same(player));

        // Even if the stored source emits a partial list lacking episode 2 and
        // closes, the open player keeps playing episode 2 uninterrupted.
        storedVideos.add([part(1), part(3)]);
        unawaited(storedVideos.close());
        await tester.pump();

        final mode = tester.widget<ListVideoPlayerMode>(
          find.byType(ListVideoPlayerMode),
        );
        expect(tester.state(find.byType(ListVideoPlayerMode)), same(player));
        expect(mode.activeIndex, greaterThanOrEqualTo(0));
        expect(mode.videos[mode.activeIndex].id, equals(part(2).id));

        // Exiting the player switches the grid to the stored source.
        mode.onExit();
        await tester.pump();
        await tester.pump();

        expect(find.byType(ListVideoPlayerMode), findsNothing);
        expect(gridVideoIds(tester), equals([part(1).id, part(3).id]));
      });

      testWidgets(
        'keeps its episodes when an older copy loads while it plays',
        (
          tester,
        ) async {
          final series = roadTrip(isSeries: true);
          isSubscribed = false;
          await tester.pumpWidget(
            buildSubject(
              videoIds: references,
              discoveredList: series,
              initialListIndex: 2,
              overrideVideoEvents: false,
              extraOverrides: [
                isFeatureEnabledProvider(
                  FeatureFlag.seriesPlayer,
                ).overrideWithValue(true),
                videoEventsByIdsProvider.overrideWith(
                  (ref, ids) => Stream.value([part(1), part(2), part(3)]),
                ),
                curatedListVideoEventsProvider(
                  'external-list',
                ).overrideWith((ref) => Stream.value([part(1)])),
              ],
            ),
          );
          await tester.pump();

          when(() => mockService.getListById('external-list')).thenReturn(
            series.copyWith(
              videoEventIds: [part(1).addressableId!],
              updatedAt: series.updatedAt.subtract(const Duration(days: 1)),
            ),
          );
          isSubscribed = true;
          ProviderScope.containerOf(
            tester.element(find.byType(CuratedListFeedScreen)),
          ).invalidate(curatedListsStateProvider);
          await tester.pump();
          await tester.pump();

          final mode = tester.widget<ListVideoPlayerMode>(
            find.byType(ListVideoPlayerMode),
          );
          expect(mode.videos, hasLength(3));
          expect(mode.series?.seriesEpisodes, equals(series.seriesEpisodes));

          mode.onExit();
          await tester.pump();
          await tester.pump();

          expect(gridVideoIds(tester), equals([part(1).id]));
        },
      );

      testWidgets("offers to start someone else's series from its first "
          'episode', (tester) async {
        final nudges = (
          wasShown: (String _) => false,
          markShown: (String _) async {},
        );
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            videoEvents: [part(1), part(2), part(3)],
            discoveredList: roadTrip(isSeries: true),
            initialListIndex: 2,
            extraOverrides: [
              isFeatureEnabledProvider(
                FeatureFlag.seriesPlayer,
              ).overrideWithValue(true),
              seriesStartNudgesProvider.overrideWithValue(nudges),
            ],
          ),
        );
        await tester.pump();

        final mode = tester.widget<ListVideoPlayerMode>(
          find.byType(ListVideoPlayerMode),
        );
        expect(mode.startNudges, equals(nudges));
      });

      testWidgets('offers no bell on your own series', (tester) async {
        final notify = _MockNotifySubscriptionsRepository();
        when(
          () => mockService.isOwnedList('$author:external-list'),
        ).thenReturn(false);
        when(
          () => mockService.isSubscribedToList('$author:external-list'),
        ).thenReturn(false);
        // A deep link can open your own series before the owner-list sync.
        final auth = createMockAuthService(
          authState: AuthState.authenticated,
          currentPublicKeyHex: author,
        );
        await tester.pumpWidget(
          buildSubject(
            authorPubkey: author,
            videoIds: references,
            videoEvents: [part(1), part(2), part(3)],
            discoveredList: roadTrip(isSeries: true),
            initialListIndex: 2,
            extraOverrides: [
              authServiceProvider.overrideWithValue(auth),
              isFeatureEnabledProvider(
                FeatureFlag.seriesPlayer,
              ).overrideWithValue(true),
              ...bellOverrides(viewer: author, notify: notify),
              seriesStartNudgesProvider.overrideWithValue((
                wasShown: (_) => false,
                markShown: (_) async {},
              )),
            ],
          ),
        );
        await tester.pump();

        final mode = tester.widget<ListVideoPlayerMode>(
          find.byType(ListVideoPlayerMode),
        );
        expect(mode.series, isNotNull);
        expect(mode.seriesFollow, isNull);
        verifyNever(
          () => notify.watchSeriesSubscriptions(
            ownerPubkey: any(named: 'ownerPubkey'),
          ),
        );
        // Your earlier episodes need not be in this device's history.
        expect(mode.startNudges, isNull);

        // The signed-in player leaves timers running; let them fire.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(minutes: 1));
      });

      testWidgets('stays on the grid when its list position is not an '
          'episode', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            videoEvents: [part(1), part(2), part(3)],
            discoveredList: roadTrip(isSeries: true),
            // The first entry of the list is not an episode.
            initialListIndex: 0,
          ),
        );
        await tester.pump();

        expect(find.byType(ListVideoPlayerMode), findsNothing);
        expect(
          gridVideoIds(tester),
          equals([part(1).id, part(2).id, part(3).id]),
        );
      });

      testWidgets('numbers an episode resolved from a cached d-tag', (
        tester,
      ) async {
        final cachedPart = part(1).copyWith(
          clearAddressableDTag: true,
          rawTags: const {},
          vineId: 'part-1',
        );
        expect(cachedPart.addressableId, isNull);

        await tester.pumpWidget(
          buildSubject(
            videoIds: references,
            videoEvents: [cachedPart],
            discoveredList: roadTrip(isSeries: true),
          ),
        );
        await tester.pump();

        expect(find.text(l10n.videoSeriesEpisodeBadge('1')), findsOneWidget);
      });

      testWidgets('keeps episode numbers in the legacy management grid', (
        tester,
      ) async {
        final series = roadTrip(isSeries: true).copyWith(id: 'owned-list');
        stubOwnedList();
        when(() => mockService.getListById(series.id)).thenReturn(series);

        await tester.pumpWidget(
          buildSubject(
            listId: series.id,
            extraOverrides: [
              isFeatureEnabledProvider(
                FeatureFlag.manageSeriesEpisodes,
              ).overrideWithValue(false),
            ],
            videoEvents: [part(1), part(3)],
          ),
        );
        await tester.pumpAndSettle();

        final third = find.text(l10n.videoSeriesEpisodeBadge('3'));
        expect(third, findsOneWidget);

        await tester.tap(manageVideosButton());
        await tester.pumpAndSettle();

        expect(find.text(l10n.seriesAddEpisodesAction), findsOneWidget);
        expect(third, findsOneWidget);

        await tester.tap(third);
        await tester.pumpAndSettle();

        expect(find.text(l10n.listRemoveVideosButton(1)), findsOneWidget);
        expect(third, findsOneWidget);
      });
    });

    group('returning from a video', () {
      final videos = [
        for (var index = 0; index < 60; index++)
          _videoEvent(id: 'clip-$index').copyWith(title: 'Clip $index'),
      ];

      ScrollPosition gridPosition(WidgetTester tester) => tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(ComposableVideoGrid),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;

      Future<void> open(WidgetTester tester, int index) async {
        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        grid.onVideoTap(grid.videos, index, () => null);
        await tester.pump();
        await tester.pump();
        expect(find.byType(ListVideoPlayerMode), findsOneWidget);
        expect(find.byType(ComposableVideoGrid), findsNothing);
      }

      /// Scrolls the list down and opens the video at [index] from there.
      Future<double> openFromScrolledList(
        WidgetTester tester,
        int index, {
        Widget? subject,
      }) async {
        _usePhoneWindow(tester);
        await tester.pumpWidget(subject ?? buildSubject(videoEvents: videos));
        await tester.pump();
        await tester.pump();
        gridPosition(tester).jumpTo(1500);
        await tester.pump();
        final offset = gridPosition(tester).pixels;
        expect(offset, greaterThan(1000));
        expect(find.text('Clip 50').hitTestable(), findsNothing);

        await open(tester, index);
        return offset;
      }

      ListVideoPlayerMode player(WidgetTester tester) =>
          tester.widget<ListVideoPlayerMode>(find.byType(ListVideoPlayerMode));

      /// Moves the player on to [video], then goes back to the list.
      Future<void> watchAndGoBack(WidgetTester tester, VideoEvent video) async {
        player(tester).onVideoShown!(video);
        for (var frame = 0; frame < 10; frame++) {
          await tester.pump();
        }
        player(tester).onExit();
        await tester.pump();
        await tester.pump();
        expect(find.byType(ListVideoPlayerMode), findsNothing);
      }

      testWidgets('shows the list where it was scrolled', (tester) async {
        final offset = await openFromScrolledList(tester, 12);

        player(tester).onExit();
        await tester.pump();
        await tester.pump();

        expect(find.byType(ListVideoPlayerMode), findsNothing);
        expect(gridPosition(tester).pixels, offset);
        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets('shows the last video watched when it was further down', (
        tester,
      ) async {
        await openFromScrolledList(tester, 12);

        await watchAndGoBack(tester, videos[50]);

        expect(find.text('Clip 50').hitTestable(), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets('shows the last video watched again after a second visit '
          'ends on it', (tester) async {
        await openFromScrolledList(tester, 12);
        await watchAndGoBack(tester, videos[50]);

        gridPosition(tester).jumpTo(0);
        await tester.pump();
        expect(find.text('Clip 50').hitTestable(), findsNothing);
        await open(tester, 2);
        await watchAndGoBack(tester, videos[50]);

        expect(find.text('Clip 50').hitTestable(), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets('shows the last episode watched of a series', (tester) async {
        final author = testPubkeyFromSeed(4);
        final references = [
          for (var index = 0; index < 60; index++) '34236:$author:clip-$index',
        ];
        await openFromScrolledList(
          tester,
          12,
          subject: buildSubject(
            videoIds: references,
            videoEvents: videos,
            discoveredList: CuratedList(
              id: 'external-list',
              name: 'Road trip',
              pubkey: author,
              videoEventIds: references,
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
              preservedTags: const [
                ['series', 'true'],
              ],
            ),
            extraOverrides: [
              isFeatureEnabledProvider(
                FeatureFlag.seriesPlayer,
              ).overrideWithValue(true),
            ],
          ),
        );
        expect(player(tester).series, isNotNull);

        await watchAndGoBack(tester, videos[50]);

        expect(find.text('Clip 50').hitTestable(), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      });

      testWidgets('shows the last video watched when the saved copy of the '
          'list loads after the player closes', (tester) async {
        _usePhoneWindow(tester);
        final ids = [for (final video in videos) video.id];
        CuratedList revision(int day, List<String> videoIds) => CuratedList(
          id: 'external-list',
          name: 'External List',
          videoEventIds: videoIds,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026, 1, day),
          playOrder: PlayOrder.manual,
        );
        // The saved copy lacks the video asked for, so the newer one plays.
        when(
          () => mockService.getListById('external-list'),
        ).thenReturn(revision(1, ids.sublist(0, 59)));
        final savedCopyRead = Completer<void>();
        await tester.pumpWidget(
          buildSubject(
            videoIds: ids,
            discoveredList: revision(2, ids),
            initialListIndex: 59,
            overrideVideoEvents: false,
            extraOverrides: [
              videoEventsByIdsProvider.overrideWith(
                (ref, ids) => Stream.value(videos),
              ),
              curatedListVideoEventsProvider('external-list').overrideWith((
                ref,
              ) async* {
                await savedCopyRead.future;
                yield videos.sublist(0, 59);
              }),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        player(tester).onVideoShown!(videos[50]);
        player(tester).onExit();
        for (var frame = 0; frame < 10; frame++) {
          await tester.pump();
        }
        expect(find.byType(ListVideoPlayerMode), findsNothing);
        expect(find.text('Clip 50').hitTestable(), findsOneWidget);

        savedCopyRead.complete();
        for (var frame = 0; frame < 10; frame++) {
          await tester.pump();
        }
        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        expect(grid.videos, hasLength(59));
        expect(find.text('Clip 50').hitTestable(), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    });

    group('grid viewport', () {
      testWidgets('clips the scrolling grid region at the top corners', (
        tester,
      ) async {
        stubOwnedList();

        await tester.pumpWidget(
          buildSubject(listId: 'owned-list', listName: 'Owned List'),
        );
        await tester.pump();
        await tester.pump();

        final clip = tester.widget<ClipRRect>(
          find
              .ancestor(
                of: find.byType(ComposableVideoGrid),
                matching: find.byType(ClipRRect),
              )
              .first,
        );
        expect(
          clip.borderRadius,
          const BorderRadius.vertical(
            top: Radius.circular(VineTheme.shellInnerCornerRadius),
          ),
        );
      });
    });

    group('grid panel', () {
      testWidgets('feeds surface-container-high to the grid', (tester) async {
        stubOwnedList();

        await tester.pumpWidget(
          buildSubject(listId: 'owned-list', listName: 'Owned List'),
        );
        await tester.pump();
        await tester.pump();

        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        expect(
          grid.backgroundColor,
          VineTheme.darkColors.surfaceContainerHigh,
        );
        // No top padding: the first row sits flush on the panel's rounded
        // edge instead of floating on a strip of panel color.
        expect(grid.padding, const EdgeInsets.only(bottom: 4));
      });
    });

    group('manage posts mode', () {
      Future<void> enterManageMode(WidgetTester tester) async {
        await tester.tap(manageVideosButton());
        await tester.pumpAndSettle();
      }

      /// Stubs the owned list holding [item] until a removal drops it; the
      /// removal then answers with [removal].
      void stubOwnedListHolding(
        String item, {
        Future<bool> Function()? removal,
      }) {
        stubOwnedList();
        var items = [item];
        when(() => mockService.getListById('owned-list')).thenAnswer(
          (_) => CuratedList(
            id: 'owned-list',
            name: 'Owned List',
            pubkey: 'owned-pubkey',
            videoEventIds: items,
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        );
        when(
          () => mockService.removeVideoFromList('owned-list', any()),
        ).thenAnswer((invocation) {
          items = [
            for (final held in items)
              if (held != invocation.positionalArguments[1]) held,
          ];
          return removal?.call() ?? Future.value(true);
        });
      }

      testWidgets('removes an addressable post the list holds by its '
          'coordinate (#7135)', (tester) async {
        _usePhoneWindow(tester);
        final video = _videoEvent(
          id: 'a' * 64,
        ).copyWith(addressableDTag: 'clip');
        final address = '34236:${'b' * 64}:clip';
        stubOwnedListHolding(address);

        await tester.pumpWidget(
          buildSubject(
            listId: 'owned-list',
            listName: 'Owned List',
            videoEvents: [video],
          ),
        );
        await tester.pump();
        await tester.pump();
        await enterManageMode(tester);

        await tester.tap(find.text('A cat video'));
        await tester.pump();
        await tester.tap(find.text(l10n.listRemoveVideosButton(1)));
        await tester.pumpAndSettle();

        verify(
          () => mockService.removeVideoFromList('owned-list', address),
        ).called(1);
        verifyNever(
          () => mockService.removeVideoFromList('owned-list', video.id),
        );
        expect(find.text(l10n.listRemoveVideosSuccess(1)), findsOneWidget);
        final snackbar = tester.widget<DivineSnackbarContainer>(
          find.byType(DivineSnackbarContainer),
        );
        expect(snackbar.error, isFalse);
      });

      testWidgets('reports a post that could not be removed as an error', (
        tester,
      ) async {
        _usePhoneWindow(tester);
        final video = _videoEvent(id: 'a' * 64);
        stubOwnedList(videoEventIds: [video.id]);
        when(
          () => mockService.removeVideoFromList('owned-list', video.id),
        ).thenAnswer((_) async => false);

        await tester.pumpWidget(
          buildSubject(
            listId: 'owned-list',
            listName: 'Owned List',
            videoEvents: [video],
          ),
        );
        await tester.pump();
        await tester.pump();
        await enterManageMode(tester);
        await tester.tap(find.text('A cat video'));
        await tester.pump();
        await tester.tap(find.text(l10n.listRemoveVideosButton(1)));
        await tester.pumpAndSettle();

        expect(find.text(l10n.listRemoveVideosFailure(1)), findsOneWidget);
        final snackbar = tester.widget<DivineSnackbarContainer>(
          find.byType(DivineSnackbarContainer),
        );
        expect(snackbar.error, isTrue);
      });

      for (final managing in [false, true]) {
        testWidgets('the last row clears the system navigation bar '
            '${managing ? 'while managing' : 'while browsing'}', (
          tester,
        ) async {
          const barHeight = 48.0;
          _usePhoneWindow(tester);
          tester.view.padding = FakeViewPadding(
            bottom: barHeight * tester.view.devicePixelRatio,
          );
          addTearDown(tester.view.resetPadding);
          final videos = [
            for (var i = 0; i < 9; i++) _videoEvent(id: '$i' * 64),
          ];
          stubOwnedList(videoEventIds: [for (final v in videos) v.id]);

          await tester.pumpWidget(
            buildSubject(
              listId: 'owned-list',
              listName: 'Owned List',
              videoEvents: videos,
            ),
          );
          await tester.pump();
          await tester.pump();
          if (managing) await enterManageMode(tester);
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -5000),
          );
          await tester.pumpAndSettle();

          // Managing, the button bar already stands above the system's.
          final visibleBottom = managing
              ? tester.getRect(find.byType(CustomScrollView)).bottom
              : 874 - barHeight;
          expect(
            visibleBottom -
                tester
                    .getRect(find.bySemanticsIdentifier('video_thumbnail_8'))
                    .bottom,
            closeTo(4, 0.5),
          );
        });
      }

      testWidgets('entering shows the inline title and disabled remove bar', (
        tester,
      ) async {
        stubOwnedList();

        await tester.pumpWidget(
          buildSubject(
            listId: 'owned-list',
            listName: 'Owned List',
            videoEvents: [_videoEvent()],
          ),
        );
        await tester.pump();
        await tester.pump();
        await enterManageMode(tester);

        // Title moves from the hero into the app bar; with the hero hidden
        // the name renders exactly once.
        expect(find.text('Owned List'), findsOneWidget);
        expect(find.text(l10n.listRemoveVideosButton(0)), findsOneWidget);
        final button = tester.widget<DivineButton>(
          find.ancestor(
            of: find.text(l10n.listRemoveVideosButton(0)),
            matching: find.byType(DivineButton),
          ),
        );
        expect(button.onPressed, isNull);
        // Hero header is hidden while managing.
        expect(find.text(l10n.listVideoCount(0)), findsNothing);
        // The manage-mode grid keeps the design panel.
        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        expect(
          grid.backgroundColor,
          VineTheme.darkColors.surfaceContainerHigh,
        );
      });

      testWidgets('removing an addressable post drops an older version the '
          'list holds by event id (#7135)', (tester) async {
        _usePhoneWindow(tester);
        final video = _videoEvent(
          id: 'a' * 64,
        ).copyWith(addressableDTag: 'clip');
        final olderVideoId = 'c' * 64;
        stubOwnedListHolding(olderVideoId);
        final videosRepository = _MockVideosRepository();
        when(
          () => videosRepository.getVideosByIds(
            [olderVideoId],
            hydrateBulkStats: false,
            includeFeedShape: false,
          ),
        ).thenAnswer((_) async => [video.copyWith(id: olderVideoId)]);

        await tester.pumpWidget(
          buildSubject(
            listId: 'owned-list',
            listName: 'Owned List',
            videoEvents: [video],
            videosRepository: videosRepository,
          ),
        );
        await tester.pump();
        await tester.pump();
        await enterManageMode(tester);

        await tester.tap(find.text('A cat video'));
        await tester.pump();
        await tester.tap(find.text(l10n.listRemoveVideosButton(1)));
        await tester.pumpAndSettle();

        verify(
          () => mockService.removeVideoFromList('owned-list', olderVideoId),
        ).called(1);
        expect(find.text(l10n.listRemoveVideosSuccess(1)), findsOneWidget);
      });

      testWidgets('removal refreshes the id provider so the tile disappears', (
        tester,
      ) async {
        _usePhoneWindow(tester);
        stubOwnedListHolding('a' * 64);

        final video = VideoEvent(
          id: 'a' * 64,
          pubkey: 'b' * 64,
          content: 'A cat video',
          title: 'A cat video',
          videoUrl: 'https://example.com/video.mp4',
          thumbnailUrl: 'https://example.com/thumb.jpg',
          duration: 5,
          createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
          timestamp: DateTime(2026),
        );

        // Mirrors production's two cached layers: the video stream watches
        // the id-list provider. The id provider serves one id on the first
        // read and none after that, so the removed tile only disappears if
        // the removal listener invalidates the ID layer too — invalidating
        // just the stream re-runs it against the cached ids (the bug).
        var idReads = 0;
        await tester.pumpWidget(
          buildSubject(
            listId: 'owned-list',
            listName: 'Owned List',
            videoIds: null,
            overrideVideoEvents: false,
            extraOverrides: [
              curatedListVideosProvider('owned-list').overrideWith((ref) async {
                idReads++;
                return idReads == 1 ? [video.id] : const <String>[];
              }),
              curatedListVideoEventsProvider('owned-list').overrideWith((
                ref,
              ) async* {
                final ids = await ref.watch(
                  curatedListVideosProvider('owned-list').future,
                );
                yield [for (final _ in ids) video];
              }),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('A cat video'), findsOneWidget);

        await enterManageMode(tester);
        await tester.tap(find.text('A cat video'));
        await tester.pump();
        await tester.tap(find.text(l10n.listRemoveVideosButton(1)));
        await tester.pumpAndSettle();

        verify(
          () => mockService.removeVideoFromList('owned-list', video.id),
        ).called(1);
        expect(find.text(l10n.listRemoveVideosSuccess(1)), findsOneWidget);
        expect(find.text('A cat video'), findsNothing);
        expect(find.text(l10n.curatedListEmptyTitle), findsOneWidget);
      });

      testWidgets(
        'removal refreshes the grid when navigated with frozen ids (feed chip)',
        (tester) async {
          _usePhoneWindow(tester);
          stubOwnedListHolding('a' * 64);

          final video = _videoEvent(id: 'a' * 64);

          // The feed chip and search rows navigate with videoIds frozen at
          // navigation time. The frozen-ids provider always serves the video,
          // so the tile only disappears if the screen leaves that path for
          // the invalidatable local-list providers (#8453 review).
          var idReads = 0;
          await tester.pumpWidget(
            buildSubject(
              listId: 'owned-list',
              listName: 'Owned List',
              videoIds: [video.id],
              overrideVideoEvents: false,
              extraOverrides: [
                videoEventsByIdsProvider(
                  [video.id],
                ).overrideWith((ref) => Stream.value([video])),
                curatedListVideosProvider('owned-list').overrideWith((
                  ref,
                ) async {
                  idReads++;
                  return idReads == 1 ? [video.id] : const <String>[];
                }),
                curatedListVideoEventsProvider('owned-list').overrideWith((
                  ref,
                ) async* {
                  final ids = await ref.watch(
                    curatedListVideosProvider('owned-list').future,
                  );
                  yield [for (final _ in ids) video];
                }),
              ],
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(find.text('A cat video'), findsOneWidget);

          await enterManageMode(tester);
          await tester.tap(find.text('A cat video'));
          await tester.pump();
          await tester.tap(find.text(l10n.listRemoveVideosButton(1)));
          await tester.pumpAndSettle();

          expect(find.text('A cat video'), findsNothing);
          expect(find.text(l10n.curatedListEmptyTitle), findsOneWidget);
        },
      );

      testWidgets('back is held while a removal is in flight', (
        tester,
      ) async {
        _usePhoneWindow(tester);
        // Completer-gated so the test holds the racer at the race instead of
        // depending on wall-clock timing.
        final removal = Completer<bool>();
        stubOwnedListHolding('video-one', removal: () => removal.future);

        await tester.pumpWidget(
          buildSubject(
            listId: 'owned-list',
            listName: 'Owned List',
            videoEvents: [_videoEvent()],
          ),
        );
        await tester.pump();
        await tester.pump();
        await enterManageMode(tester);

        await tester.tap(find.text('A cat video'));
        await tester.pump();
        await tester.tap(find.text(l10n.listRemoveVideosButton(1)));
        await tester.pump();

        // Both exit routes are inert while the batch runs: the removals
        // would keep publishing after close() with their completion dropped.
        await tester.tap(findByTooltip('Back'));
        await tester.pump();
        final popScope = tester.widget(
          find.byWidgetPredicate((widget) => widget is PopScope).first,
        ) as PopScope;
        popScope.onPopInvokedWithResult!(false, null);
        await tester.pump();
        expect(find.text('Owned List'), findsOneWidget);
        expect(findByTooltip(l10n.curatedListActionsTooltip), findsNothing);

        removal.complete(true);
        await tester.pumpAndSettle();

        // The batch settled: completion ran (snackbar) and the mode exited.
        expect(find.text(l10n.listRemoveVideosSuccess(1)), findsOneWidget);
        expect(findByTooltip(l10n.curatedListActionsTooltip), findsOneWidget);
      });

      testWidgets('back exits manage mode instead of popping the route', (
        tester,
      ) async {
        stubOwnedList();
        final goRouter = MockGoRouter();
        when(goRouter.canPop).thenReturn(true);
        when(() => goRouter.pop<Object?>()).thenReturn(null);

        await tester.pumpWidget(
          buildSubject(
            listId: 'owned-list',
            listName: 'Owned List',
            goRouter: goRouter,
            videoEvents: [_videoEvent()],
          ),
        );
        await tester.pump();
        await tester.pump();
        await enterManageMode(tester);

        await tester.tap(findByTooltip('Back'));
        await tester.pumpAndSettle();

        verifyNever(() => goRouter.pop<Object?>());
        expect(find.text(l10n.listRemoveVideosButton(0)), findsNothing);
        expect(findByTooltip(l10n.curatedListActionsTooltip), findsOneWidget);
      });
    });

    group('while the list videos are unavailable', () {
      final author = 'a' * 64;

      Override pendingVideos(String listId) {
        final videos = StreamController<List<VideoEvent>>();
        addTearDown(videos.close);
        return curatedListVideoEventsProvider(
          listId,
        ).overrideWith((ref) => videos.stream);
      }

      Override failedVideos(String listId) => curatedListVideoEventsProvider(
        listId,
      ).overrideWith((ref) => Stream.error(Exception('relay unavailable')));

      void stubFollowedList() {
        when(() => mockService.getListById('external-list')).thenReturn(
          CuratedList(
            id: 'external-list',
            name: 'External List',
            pubkey: author,
            videoEventIds: const ['one'],
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        );
      }

      testWidgets('keeps Following and Share on a followed list while its '
          'videos load', (tester) async {
        stubFollowedList();

        await tester.pumpWidget(
          buildSubject(
            authorPubkey: author,
            videoIds: null,
            overrideVideoEvents: false,
            extraOverrides: [pendingVideos('external-list')],
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text(l10n.curatedListLoadingVideos), findsOneWidget);
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
        expect(find.text(l10n.listFollowingButton), findsOneWidget);
        expect(find.byType(ShareListButton), findsOneWidget);
      });

      testWidgets('keeps Following and Share on a followed list whose '
          'videos fail, and still unfollows it', (tester) async {
        stubFollowedList();

        await tester.pumpWidget(
          buildSubject(
            authorPubkey: author,
            videoIds: null,
            overrideVideoEvents: false,
            extraOverrides: [failedVideos('external-list')],
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text(l10n.curatedListFailedToLoad), findsOneWidget);
        expect(find.byType(ShareListButton), findsOneWidget);

        await tester.tap(find.text(l10n.listFollowingButton));
        await tester.pump();

        verify(
          () => mockService.unsubscribeFromList('external-list'),
        ).called(1);
      });

      testWidgets('shows Manage disabled beside Share on an own list while '
          'its videos load', (tester) async {
        stubOwnedList(videoEventIds: const ['one']);

        await tester.pumpWidget(
          buildSubject(
            listId: 'owned-list',
            listName: 'Owned List',
            videoIds: null,
            overrideVideoEvents: false,
            extraOverrides: [pendingVideos('owned-list')],
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text(l10n.curatedListLoadingVideos), findsOneWidget);
        expect(manageVideosButton(), findsOneWidget);
        expect(
          tester.widget<DivineButton>(manageVideosButton()).onPressed,
          isNull,
        );
        expect(find.byType(ShareListButton), findsOneWidget);
      });

      testWidgets('shows the error, not the earlier grid, when a reload '
          'fails after the videos loaded', (tester) async {
        stubFollowedList();
        final videos = StreamController<List<VideoEvent>>();
        addTearDown(videos.close);

        await tester.pumpWidget(
          buildSubject(
            authorPubkey: author,
            videoIds: null,
            overrideVideoEvents: false,
            extraOverrides: [
              curatedListVideoEventsProvider(
                'external-list',
              ).overrideWith((ref) => videos.stream),
            ],
          ),
        );
        videos.add([_videoEvent()]);
        await tester.pump();
        await tester.pump();
        expect(
          find.bySemanticsIdentifier('video_thumbnail_0'),
          findsOneWidget,
        );

        videos.addError(Exception('relay unavailable'));
        await tester.pump();
        await tester.pump();

        expect(find.text(l10n.curatedListFailedToLoad), findsOneWidget);
        expect(find.bySemanticsIdentifier('video_thumbnail_0'), findsNothing);
        expect(find.text(l10n.listFollowingButton), findsOneWidget);
        expect(find.byType(ShareListButton), findsOneWidget);
      });
    });
  });
}
