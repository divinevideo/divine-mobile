import 'dart:async';
import 'dart:convert';

import 'package:badge_repository/badge_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:cache_sync/cache_sync.dart';
import 'package:comments_repository/comments_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:likes_repository/likes_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/my_profile/my_profile_bloc.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/people_lists/bloc/people_lists_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/models/lists_gallery_kind.dart';
import 'package:openvine/observability/screen_frame_trace.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/private_videos_providers.dart';
import 'package:openvine/providers/profile_lists_kind_provider.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/widgets/ambient_motion_stepper.dart';
import 'package:openvine/widgets/collapsing_toggle.dart';
import 'package:openvine/widgets/divine_list_thumbnail.dart';
import 'package:openvine/widgets/profile/profile_grid.dart';
import 'package:openvine/widgets/profile/profile_header_widget.dart';
import 'package:openvine/widgets/profile/profile_masonry_grid.dart';
import 'package:openvine/widgets/profile/profile_private_video_tile.dart';
import 'package:openvine/widgets/profile/profile_saved_grid.dart';
import 'package:openvine/widgets/profile/profile_tab_kind.dart';
import 'package:openvine/widgets/profile/profile_videos_grid.dart';
import 'package:openvine/widgets/profile/profile_videos_grid_skeleton.dart';
import 'package:openvine/widgets/screen_frame_trace_scope.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:reposts_repository/reposts_repository.dart';
import 'package:videos_repository/videos_repository.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../helpers/test_provider_overrides.dart';

class _MockLikesRepository extends Mock implements LikesRepository {}

class _MockRepostsRepository extends Mock implements RepostsRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockCommentsRepository extends Mock implements CommentsRepository {}

class _MockBookmarksRepository extends Mock implements BookmarksRepository {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {
  @override
  bool isBlocked(String pubkey) => false;

  @override
  bool canUnblock(String pubkey) => false;
}

/// In-memory [CacheDao] whose writes can be parked, so a test can hold a tab
/// BLoC in the post-emit snapshot write the way a real disk write does.
class _GatedCacheDao implements CacheDao {
  final Map<String, String> _store = {};

  Completer<void>? writeGate;

  /// Every key read or written, so a test can see which account an entry
  /// belonged to.
  final touchedKeys = <String>[];

  @override
  Future<CacheEntry?> readEntry(String key) async {
    touchedKeys.add(key);
    final payload = _store[key];
    return payload == null
        ? null
        : CacheEntry(payload: payload, isStale: false);
  }

  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) async {
    touchedKeys.add(key);
    await writeGate?.future;
    _store[key] = payload;
  }

  @override
  Future<void> delete(String key) async => _store.remove(key);

  @override
  Future<void> deletePrefix(String prefix) async =>
      _store.removeWhere((key, _) => key.startsWith(prefix));

  @override
  Future<int> totalPayloadBytes() async =>
      _store.values.fold<int>(0, (sum, v) => sum + v.length);

  @override
  Future<void> evictOldest(int bytesToFree) async {}
}

class _MockProfileFeedCubit extends MockBloc<ProfileFeedEvent, ProfileFeedState>
    implements ProfileFeedCubit {}

class _MockMyProfileBloc extends MockBloc<MyProfileEvent, MyProfileState>
    implements MyProfileBloc {}

class _MockPeopleListsBloc extends MockBloc<PeopleListsEvent, PeopleListsState>
    implements PeopleListsBloc {}

class _MockPrivateVideosRepository extends Mock
    implements PrivateVideosRepository {}

class _Capability extends CurrentAuthRpcCapability {
  @override
  AuthRpcCapability build() => AuthRpcCapability.unavailable;

  void set(AuthRpcCapability value) => state = value;
}

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockCuratedListService extends Mock implements CuratedListService {
  _MockCuratedListService() {
    when(() => isCurrentSession).thenReturn(true);
    when(() => isInitialized).thenReturn(true);
    when(() => initializationError).thenReturn(null);
    when(() => hasLoadedSubscriptionIds).thenReturn(true);
    when(() => subscribedLists).thenReturn(const <CuratedList>[]);
    when(() => subscribedListIds).thenReturn(const <String>{});
  }
  @override
  bool recoveryNeedsRepair = false;
}

/// Serves a mock service without running the real relay-backed build.
class _FakeCuratedListsState extends CuratedListsState {
  _FakeCuratedListsState(this._service);

  CuratedListService _service;

  @override
  CuratedListService? get service => _service;

  @override
  Future<List<CuratedList>> build() async => _service.lists;

  void replace(CuratedListService service) {
    _service = service;
    state = AsyncData(service.lists);
  }
}

/// Keeps hydration mounted while tests exercise stale refresh completions.
CuratedList _ownedRefreshList(String ownerPubkey) => CuratedList(
  id: 'refresh-safety-list',
  pubkey: ownerPubkey,
  name: 'Refresh safety list',
  videoEventIds: const [],
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
);

VideoEvent _fallbackVideoEvent() {
  final now = DateTime(2024);
  return VideoEvent(
    id: 'fallback-video',
    pubkey: '0' * 64,
    createdAt: now.millisecondsSinceEpoch ~/ 1000,
    content: '',
    timestamp: now,
    title: 'Fallback Video',
    videoUrl: 'https://example.com/video.mp4',
    thumbnailUrl: 'https://example.com/thumb.jpg',
  );
}

void main() {
  const userIdHex =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

  group(ProfileGridView, () {
    late Duration visibilityInterval;

    setUp(() {
      final visibility = VisibilityDetectorController.instance;
      visibilityInterval = visibility.updateInterval;
      visibility.updateInterval = Duration.zero;
    });

    tearDown(() {
      VisibilityDetectorController.instance.updateInterval = visibilityInterval;
    });

    late _MockLikesRepository likesRepository;
    late _MockRepostsRepository repostsRepository;
    late _MockVideosRepository videosRepository;
    late _MockCommentsRepository commentsRepository;
    late _MockContentBlocklistRepository blocklistRepository;
    late _MockProfileFeedCubit profileFeedCubit;
    late _MockMyProfileBloc myProfileBloc;
    late MockNostrClient nostrClient;
    late _GatedCacheDao cacheDao;

    setUpAll(() {
      registerFallbackValue(const MyProfileLoadRequested());
      registerFallbackValue(const ProfileFeedStarted());
      registerFallbackValue(_fallbackVideoEvent());
    });

    setUp(() async {
      cacheDao = _GatedCacheDao();
      await CacheSync.init(dao: cacheDao);
      likesRepository = _MockLikesRepository();
      repostsRepository = _MockRepostsRepository();
      videosRepository = _MockVideosRepository();
      commentsRepository = _MockCommentsRepository();
      blocklistRepository = _MockContentBlocklistRepository();
      profileFeedCubit = _MockProfileFeedCubit();
      myProfileBloc = _MockMyProfileBloc();
      nostrClient = createMockNostrService();

      when(() => nostrClient.publicKey).thenReturn(userIdHex);
      when(
        likesRepository.watchLikedEventIds,
      ).thenAnswer((_) => const Stream<List<String>>.empty());
      when(
        repostsRepository.watchRepostedAddressableIds,
      ).thenAnswer((_) => const Stream<Set<String>>.empty());
      when(
        () => blocklistRepository.stateStream,
      ).thenAnswer((_) => const Stream<ContentPolicyState>.empty());
      when(
        () => blocklistRepository.currentState,
      ).thenReturn(ContentPolicyState.empty());
      when(
        () => videosRepository.removedVideoIds,
      ).thenAnswer((_) => const Stream<String>.empty());
      when(
        () => videosRepository.isVideoKnownDeleted(any()),
      ).thenReturn(false);
      when(() => blocklistRepository.hasMutedUs(any())).thenReturn(false);
      when(() => blocklistRepository.hasBlockedUs(any())).thenReturn(false);
      whenListen(
        profileFeedCubit,
        const Stream<ProfileFeedState>.empty(),
        initialState: const ProfileFeedState(status: ProfileFeedStatus.ready),
      );
      final profile = UserProfile(
        pubkey: userIdHex,
        displayName: 'Visible Profile',
        rawData: const {},
        createdAt: DateTime(2024),
        eventId:
            'profile1234567890123456789012345678901234567890123456789012345',
      );
      whenListen(
        myProfileBloc,
        const Stream<MyProfileState>.empty(),
        initialState: MyProfileUpdated(profile: profile),
      );
      when(
        () => myProfileBloc.state,
      ).thenReturn(MyProfileUpdated(profile: profile));
      when(() => myProfileBloc.pubkey).thenReturn(userIdHex);
      when(() => myProfileBloc.add(any())).thenAnswer((invocation) {
        final event = invocation.positionalArguments.first;
        if (event is MyProfileRefreshRequested) {
          event.completer?.complete();
        }
      });
      // A MockBloc never runs a handler, so stand in for the one thing the
      // refresh waits on: the completer the real handler fires in its finally.
      when(() => profileFeedCubit.add(any())).thenAnswer((invocation) {
        final event = invocation.positionalArguments.first;
        if (event is ProfileFeedRefreshRequested) {
          event.completer?.complete();
        }
      });
    });

    var ownPeopleLists = const <UserList>[];

    PeopleListsBloc createPeopleListsBloc() {
      final bloc = _MockPeopleListsBloc();
      whenListen(
        bloc,
        const Stream<PeopleListsState>.empty(),
        initialState: PeopleListsState(
          status: PeopleListsStatus.ready,
          ownerPubkey: userIdHex,
          lists: ownPeopleLists,
        ),
      );
      return bloc;
    }

    Widget buildSubject({
      required bool isOwnProfile,
      bool isLoadingVideos = false,
      MockAuthService? mockAuthService,
      CuratedListService? curatedListService,
      BookmarksRepository? bookmarksRepository,
      Locale? locale,
      List<VideoEvent> videos = const [],
      ScrollController? scrollController,
      List<Override> additionalOverrides = const [],
      String viewedUserHex = userIdHex,
      bool coveredByOpaqueRoute = false,
      bool useNestedNavigator = false,
      ValueListenable<bool>? tickersEnabled,
      UserProfile? profile,
      ProfileStats? profileStats,
      NostrSessionReadiness? nostrSession,
    }) {
      final profileGrid = MultiBlocProvider(
        providers: [
          BlocProvider<MyProfileBloc>.value(value: myProfileBloc),
          BlocProvider<ProfileFeedCubit>.value(value: profileFeedCubit),
          BlocProvider<PeopleListsBloc>(create: (_) => createPeopleListsBloc()),
        ],
        child: ProfileGridView(
          key: const ValueKey('profile-grid'),
          userIdHex: viewedUserHex,
          isOwnProfile: isOwnProfile,
          videos: videos,
          isLoadingVideos: isLoadingVideos,
          scrollController: scrollController,
          profile: profile,
          profileStats: profileStats,
        ),
      );
      final grid = coveredByOpaqueRoute || useNestedNavigator
          ? Navigator(
              pages: [
                MaterialPage<void>(child: profileGrid),
                // An opaque page above keeps the grid built but never laid out.
                if (coveredByOpaqueRoute)
                  const MaterialPage<void>(child: SizedBox.shrink()),
              ],
              onDidRemovePage: (_) {},
            )
          : profileGrid;
      // An inactive app-shell branch mutes its tickers without a route change.
      final shelled = tickersEnabled == null
          ? grid
          : ValueListenableBuilder<bool>(
              valueListenable: tickersEnabled,
              builder: (context, enabled, child) =>
                  TickerMode(enabled: enabled, child: child!),
              child: grid,
            );

      return testMaterialApp(
        theme: VineTheme.theme,
        home: Scaffold(
          // testMaterialApp takes no locale, so override it here rather than
          // widen a helper every other profile test shares.
          body: locale == null
              ? shelled
              : Builder(
                  builder: (context) => Localizations.override(
                    context: context,
                    locale: locale,
                    child: shelled,
                  ),
                ),
        ),
        mockNostrService: nostrClient,
        nostrSession: nostrSession,
        // A known identity hands out the real profile reader, which opens a
        // live Drift query this test never closes.
        mockProfileRepository: nostrSession == null
            ? null
            : createMockProfileRepository(),
        mockAuthService: mockAuthService,
        additionalOverrides: [
          likesRepositoryProvider.overrideWithValue(likesRepository),
          repostsRepositoryProvider.overrideWithValue(repostsRepository),
          videosRepositoryProvider.overrideWithValue(videosRepository),
          commentsRepositoryProvider.overrideWithValue(commentsRepository),
          contentBlocklistRepositoryProvider.overrideWithValue(
            blocklistRepository,
          ),
          if (curatedListService != null)
            curatedListsStateProvider.overrideWith(
              () => _FakeCuratedListsState(curatedListService),
            ),
          if (bookmarksRepository != null)
            bookmarksRepositoryProvider.overrideWithValue(bookmarksRepository),
          ...additionalOverrides,
        ],
      );
    }

    Widget buildSubjectWithContainer(ProviderContainer container) {
      return UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider<MyProfileBloc>.value(value: myProfileBloc),
                BlocProvider<ProfileFeedCubit>.value(value: profileFeedCubit),
                BlocProvider<PeopleListsBloc>(
                  create: (_) => createPeopleListsBloc(),
                ),
              ],
              child: const ProfileGridView(
                key: ValueKey('profile-grid'),
                userIdHex: userIdHex,
                isOwnProfile: false,
                videos: [],
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('profile comments include video replies without a flag', (
      tester,
    ) async {
      when(
        () => commentsRepository.loadCommentsByAuthor(
          authorPubkey: userIdHex,
          includeVideoReplies: any(named: 'includeVideoReplies'),
        ),
      ).thenAnswer((_) async => const AuthorCommentsPage(comments: []));

      await tester.pumpWidget(buildSubject(isOwnProfile: false));
      await tester.pump();
      await tester.tap(
        find.bySemanticsIdentifier(SemanticIds.profileCommentsTab),
      );
      await tester.pump();

      verify(
        () => commentsRepository.loadCommentsByAuthor(
          authorPubkey: userIdHex,
          includeVideoReplies: true,
        ),
      ).called(1);
    });

    testWidgets(
      'recreates tab state when own-profile status changes in place',
      (tester) async {
        await tester.pumpWidget(buildSubject(isOwnProfile: false));
        await tester.pump();

        expect(
          find.bySemanticsIdentifier(SemanticIds.profileVideosTab),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.profileCollabsTab),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.profileListsTab),
          findsNothing,
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.profileCommentsTab),
          findsOneWidget,
        );

        await tester.pumpWidget(buildSubject(isOwnProfile: true));
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(
          find.bySemanticsIdentifier(SemanticIds.profileVideosTab),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.profileCollabsTab),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.profileLikedTab),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.profileRepostsTab),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.profileListsTab),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.profileCommentsTab),
          findsOneWidget,
        );
      },
    );

    testWidgets('shows the hidden videos of the own profile among the others', (
      tester,
    ) async {
      final signer = _Capability();
      final repository = _MockPrivateVideosRepository();
      when(
        () => repository.changes,
      ).thenAnswer((_) => const Stream<void>.empty());
      when(
        () => repository.fetchAll(
          allowUserInteraction: any(named: 'allowUserInteraction'),
        ),
      ).thenAnswer(
        (_) async => [
          PrivateVideo(
            video: VideoEvent(
              id: 'hidden',
              pubkey: 'a' * 64,
              createdAt: 1798000000,
              content: '',
              timestamp: DateTime(2026, 12, 29),
              addressableDTag: 'hidden',
            ),
            hiddenAt: DateTime(2026, 12, 29),
          ),
        ],
      );

      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: true,
          additionalOverrides: [
            privateVideosRepositoryProvider.overrideWithValue(repository),
            currentAuthRpcCapabilityProvider.overrideWith(() => signer),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePrivateVideoTile), findsOneWidget);
      // Opening a profile must not make a signer app ask for approval.
      verify(
        () => repository.fetchAll(allowUserInteraction: false),
      ).called(1);
      verifyNever(repository.fetchAll);

      // The first read may have failed because the signer was not there yet.
      signer.set(AuthRpcCapability.rpcReady);
      await tester.pumpAndSettle();
      verify(
        () => repository.fetchAll(allowUserInteraction: false),
      ).called(1);
      verifyNever(repository.fetchAll);
    });

    // ProfileTabBar's own test builds its ProfileTab records by hand, so it
    // cannot see _tabPresentationFor -- the only place a tab kind is mapped to
    // context.l10n. Without these, reverting one of those labels to its
    // SemanticIds anchor reintroduces #6951 with the whole
    // test/widgets/profile suite still green.
    //
    // Both locales are pumped through ProfileGridView on purpose: English
    // alone cannot tell l10n apart from a hardcoded English literal, which is
    // the other way this mapping regresses. The second locale must differ
    // from English on every one of the six values -- de shares Videos,
    // Collabs and Reposts verbatim, so it would leave half the strip
    // unguarded. ja differs on all six.
    for (final locale in [const Locale('en'), const Locale('ja')]) {
      testWidgets(
        'tabs announce their localized name in ${locale.languageCode}, '
        'not the test anchor',
        (tester) async {
          final handle = tester.ensureSemantics();

          await tester.pumpWidget(
            buildSubject(isOwnProfile: true, locale: locale),
          );
          await tester.pump();

          final l10n = lookupAppLocalizations(locale);
          final expectations = <String, String>{
            SemanticIds.profileVideosTab: l10n.profileVideosLabel,
            SemanticIds.profileCollabsTab: l10n.profileCollabsLabel,
            SemanticIds.profileLikedTab: l10n.profileLikedLabel,
            SemanticIds.profileRepostsTab: l10n.profileRepostsLabel,
            SemanticIds.profileListsTab: l10n.profileListsLabel,
            SemanticIds.profileCommentsTab: l10n.profileCommentsLabel,
          };

          for (final entry in expectations.entries) {
            // Merged data, not SemanticsNode.label: Material puts "Tab N of M"
            // on the node's own config and merges the icon's label up.
            final label = tester
                .getSemantics(find.bySemanticsIdentifier(entry.key))
                .getSemanticsData()
                .label;
            expect(label, contains(entry.value));
            expect(label, isNot(contains(entry.key)));
          }

          handle.dispose();
        },
      );
    }

    testWidgets(
      'does not restore another viewer identity tab index after auth change',
      (tester) async {
        const viewerA =
            '1111111111111111111111111111111111111111111111111111111111111111';
        const viewerB =
            '2222222222222222222222222222222222222222222222222222222222222222';
        var currentViewer = viewerA;
        final authService = createMockAuthService(
          authState: AuthState.authenticated,
        );
        when(
          () => authService.currentPublicKeyHex,
        ).thenAnswer((_) => currentViewer);
        when(() => authService.isAnonymous).thenReturn(false);
        when(() => authService.hasExpiredOAuthSession).thenReturn(false);
        when(() => authService.isRpcUpgradeInProgress).thenReturn(false);

        final container = ProviderContainer(
          overrides: [
            ...getStandardTestOverrides(
              mockAuthService: authService,
              mockNostrService: nostrClient,
            ),
            likesRepositoryProvider.overrideWithValue(likesRepository),
            repostsRepositoryProvider.overrideWithValue(repostsRepository),
            videosRepositoryProvider.overrideWithValue(videosRepository),
            commentsRepositoryProvider.overrideWithValue(commentsRepository),
            contentBlocklistRepositoryProvider.overrideWithValue(
              blocklistRepository,
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(buildSubjectWithContainer(container));
        await tester.pump();
        await tester.tap(
          find.bySemanticsIdentifier(SemanticIds.profileRepostsTab),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<TabBar>(find.byType(TabBar)).controller?.index, 2);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(buildSubjectWithContainer(container));
        await tester.pump();
        expect(tester.widget<TabBar>(find.byType(TabBar)).controller?.index, 2);

        currentViewer = viewerB;
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(buildSubjectWithContainer(container));
        await tester.pump();

        expect(tester.widget<TabBar>(find.byType(TabBar)).controller?.index, 0);
      },
    );

    for (final isOwnProfile in [true, false]) {
      testWidgets(
        'traces ${isOwnProfile ? 'the own' : "someone else's"} profile as '
        'profile',
        (tester) async {
          await tester.pumpWidget(buildSubject(isOwnProfile: isOwnProfile));
          await tester.pump();

          expect(
            tester
                .widget<ScreenFrameTraceScope>(
                  find.byType(ScreenFrameTraceScope),
                )
                .screen,
            TracedScreen.profile,
          );
        },
      );
    }

    testWidgets('mutes a mounted grid after swiping to another profile tab', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(isOwnProfile: false));
      await tester.pumpAndSettle();
      final videosGrid = tester.element(find.byType(ProfileVideosGrid));
      final handle = KeepAliveHandle();
      addTearDown(handle.dispose);
      KeepAliveNotification(handle).dispatch(videosGrid);
      expect(TickerMode.valuesOf(videosGrid).enabled, isTrue);

      await tester.drag(find.byType(TabBarView), const Offset(-430, 0));
      await tester.pumpAndSettle();

      expect(videosGrid.mounted, isTrue);
      expect(TickerMode.valuesOf(videosGrid).enabled, isFalse);

      await tester.drag(find.byType(TabBarView), const Offset(430, 0));
      await tester.pumpAndSettle();
      expect(TickerMode.valuesOf(videosGrid).enabled, isTrue);
    });

    testWidgets('stops badge drift behind a root avatar lightbox', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          useNestedNavigator: true,
          profile: UserProfile(
            pubkey: userIdHex,
            picture: 'https://example.com/avatar.jpg',
            rawData: const {},
            createdAt: DateTime.utc(2026),
            eventId: 'e' * 64,
          ),
          profileStats: const ProfileStats(
            pubkey: userIdHex,
            followers: 3,
            following: 5,
          ),
          additionalOverrides: [
            profileAcceptedBadgesProvider(userIdHex).overrideWith(
              () => _FixedBadges([
                ProfileBadgeViewData(
                  badge: Nip58ProfileBadgeRef(
                    definitionCoordinate: '30009:$userIdHex:synthetic',
                    awardEventId: 'd' * 64,
                  ),
                ),
              ]),
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.binding.delayed(ambientMotionLongestStepGap);
      expect(tester.binding.hasScheduledFrame, isTrue);

      final headerAvatar = find.descendant(
        of: find.byType(ProfileHeaderWidget),
        matching: find.byType(UserAvatar),
      );
      await tester.tap(headerAvatar);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      final lightboxAvatar = find.byWidgetPredicate(
        (widget) => widget is UserAvatar && widget.size == 288,
      );
      expect(lightboxAvatar, findsOneWidget);
      await tester.binding.delayed(const Duration(seconds: 1));
      expect(tester.binding.hasScheduledFrame, isFalse);

      await tester.tap(lightboxAvatar);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      expect(lightboxAvatar, findsNothing);
      await tester.binding.delayed(ambientMotionLongestStepGap);
      expect(tester.binding.hasScheduledFrame, isTrue);
    });

    testWidgets(
      'videos tab shows the skeleton grid while the cold feed load is in '
      'flight (no separate loading view)',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(isOwnProfile: false, isLoadingVideos: true),
        );
        await tester.pump();

        expect(find.byType(ProfileVideosGridSkeleton), findsOneWidget);
      },
    );

    testWidgets(
      'pull-to-refresh completes after a viewed tab settled empty',
      (tester) async {
        final curatedListService = _MockCuratedListService();
        when(() => curatedListService.lists).thenReturn(const []);
        when(() => curatedListService.myLists).thenReturn(const []);
        when(
          () => curatedListService.fetchUserListsFromRelays(
            force: any(named: 'force'),
          ),
        ).thenAnswer((_) async {});

        await tester.pumpWidget(
          buildSubject(
            isOwnProfile: true,
            curatedListService: curatedListService,
          ),
        );
        await tester.pump();

        // View Lists so it joins the set of tabs a refresh re-syncs, and let
        // it settle on the empty list collection.
        final tabBar = tester.widget<TabBar>(find.byType(TabBar));
        tabBar.controller!.animateTo(
          profileTabKinds(isOwnProfile: true).indexOf(ProfileTabKind.lists),
        );
        await tester.pumpAndSettle();

        final refreshIndicator = tester.widget<RefreshIndicator>(
          find.byType(RefreshIndicator),
        );
        var refreshed = false;
        unawaited(refreshIndicator.onRefresh().then((_) => refreshed = true));
        await tester.pumpAndSettle();

        // The spinner runs until this future resolves, so a tab that reports
        // no state change leaves the user stuck on it forever.
        expect(refreshed, isTrue);
      },
    );

    testWidgets(
      "pull-to-refresh completes when the next pull lands during a tab's "
      'snapshot write',
      (tester) async {
        when(
          likesRepository.getOrderedLikedEventIds,
        ).thenAnswer((_) async => const <String>[]);
        when(
          likesRepository.syncUserReactions,
        ).thenAnswer((_) async => const LikesSyncResult.empty());

        // Signed in as the profile's owner, so Liked syncs the viewer's own
        // reactions.
        await tester.pumpWidget(
          buildSubject(
            isOwnProfile: true,
            nostrSession: const NostrSessionReadiness.identityKnown(
              pubkey: userIdHex,
            ),
          ),
        );
        await tester.pump();

        // View Liked so it joins the set of tabs a refresh re-syncs, and let
        // it settle on the empty liked list.
        final tabBar = tester.widget<TabBar>(find.byType(TabBar));
        tabBar.controller!.animateTo(
          profileTabKinds(isOwnProfile: true).indexOf(ProfileTabKind.liked),
        );
        await tester.pumpAndSettle();

        final refreshIndicator = tester.widget<RefreshIndicator>(
          find.byType(RefreshIndicator),
        );

        // Park the first refresh in the tab's post-emit snapshot write. The
        // grid already looks settled here, so nothing on screen tells the user
        // to hold off on the next pull.
        cacheDao.writeGate = Completer<void>();
        var firstRefreshed = false;
        var secondRefreshed = false;
        unawaited(
          refreshIndicator.onRefresh().then((_) => firstRefreshed = true),
        );
        await tester.pumpAndSettle();
        expect(firstRefreshed, isFalse);

        // A pull landing in that window used to be discarded by the tab BLoC,
        // so its refresh had nothing left to wait for.
        unawaited(
          refreshIndicator.onRefresh().then((_) => secondRefreshed = true),
        );
        await tester.pumpAndSettle();

        cacheDao.writeGate!.complete();
        await tester.pumpAndSettle();

        expect(firstRefreshed, isTrue);
        expect(secondRefreshed, isTrue);
      },
    );

    testWidgets('pull-to-refresh refreshes profile metadata and feed', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(isOwnProfile: true));
      await tester.pump();

      final refreshIndicator = tester.widget<RefreshIndicator>(
        find.byType(RefreshIndicator),
      );
      await refreshIndicator.onRefresh();

      verify(
        () => myProfileBloc.add(any(that: isA<MyProfileRefreshRequested>())),
      ).called(1);
      verify(
        () => profileFeedCubit.add(const ProfileFeedRefreshRequested()),
      ).called(1);
    });

    /// The Lists tab opens on people lists.
    Future<void> showVideoLists(WidgetTester tester) async {
      await tester.tap(
        find.descendant(
          of: find.byType(CollapsingToggle<ListsGalleryKind>),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon && widget.icon == DivineIconName.play,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('pull-to-refresh re-queries relays for the lists tab', (
      tester,
    ) async {
      final curatedListService = _MockCuratedListService();
      when(() => curatedListService.lists).thenReturn(const []);
      when(() => curatedListService.myLists).thenReturn(const []);
      when(
        () => curatedListService.fetchUserListsFromRelays(
          force: any(named: 'force'),
        ),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: true,
          curatedListService: curatedListService,
        ),
      );
      await tester.pump();

      // The tab is lazy: it only participates in refresh once viewed.
      await tester.tap(find.bySemanticsIdentifier(SemanticIds.profileListsTab));
      await tester.pumpAndSettle();

      final refreshIndicator = tester.widget<RefreshIndicator>(
        find.byType(RefreshIndicator),
      );
      await refreshIndicator.onRefresh();

      // Forced, or the service returns without querying because it already
      // synced once this session.
      verify(
        () => curatedListService.fetchUserListsFromRelays(force: true),
      ).called(1);
    });

    for (final initiallyFound in [true, false]) {
      testWidgets(
        'lists refresh retries ${initiallyFound ? 'changed thumbnail metadata' : 'missing thumbnails'}',
        (tester) async {
          const eventId =
              'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
          final list = CuratedList(
            id: 'refresh-list',
            pubkey: userIdHex,
            nostrEventId: 'd' * 64,
            name: 'Refresh list',
            videoEventIds: const [eventId],
            createdAt: DateTime.utc(2026),
            updatedAt: DateTime.utc(2026),
          );
          final service = _MockCuratedListService();
          when(() => service.lists).thenReturn([list]);
          when(() => service.myLists).thenReturn([list]);
          when(
            () => service.fetchUserListsFromRelays(
              force: any(named: 'force'),
            ),
          ).thenAnswer((_) async {});
          var requests = 0;
          var found = initiallyFound;
          var thumbnail = 'https://example.com/first.jpg';
          final client = MockClient((_) async {
            requests++;
            return found
                ? http.Response(
                    jsonEncode({
                      'id': eventId,
                      'pubkey': userIdHex,
                      'kind': 34236,
                      'thumbnail': thumbnail,
                    }),
                    200,
                  )
                : http.Response('', 404);
          });
          final repository = CuratedListRepository(
            nostrClient: nostrClient,
            funnelcakeApiClient: FunnelcakeApiClient(
              baseUrl: 'https://example.com',
              httpClient: client,
            ),
          );
          addTearDown(() async {
            await repository.dispose();
            client.close();
          });
          await tester.pumpWidget(
            buildSubject(
              isOwnProfile: true,
              curatedListService: service,
              additionalOverrides: [
                curatedListRepositoryProvider.overrideWithValue(repository),
              ],
            ),
          );
          await tester.tap(
            find.bySemanticsIdentifier(SemanticIds.profileListsTab),
          );
          await tester.pumpAndSettle();
          await showVideoLists(tester);
          expect(requests, 1);
          found = true;
          thumbnail = 'https://example.com/refreshed.jpg';
          await tester
              .widget<RefreshIndicator>(find.byType(RefreshIndicator))
              .onRefresh();
          await tester.pumpAndSettle();
          expect(requests, 2);
          final container = ProviderScope.containerOf(
            tester.element(find.byType(ProfileGridView)),
          );
          expect(
            container
                .read(myListsWithThumbnailsProvider)
                .value
                ?.single
                .thumbnailUrls,
            [thumbnail],
          );
        },
      );
    }

    testWidgets('reads the series shelf again on a refresh', (tester) async {
      final repository = _MockCuratedListRepository();
      when(
        () => repository.fetchPublicSeriesBy(userIdHex),
      ).thenAnswer((_) async => const []);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          additionalOverrides: [
            isFeatureEnabledProvider(
              FeatureFlag.seriesPlayer,
            ).overrideWithValue(true),
            curatedListRepositoryProvider.overrideWithValue(repository),
          ],
        ),
      );
      await tester.pumpAndSettle();
      verify(() => repository.fetchPublicSeriesBy(userIdHex)).called(1);

      await tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await tester.pumpAndSettle();

      verify(() => repository.fetchPublicSeriesBy(userIdHex)).called(1);
    });

    testWidgets('old lists refresh does not invalidate a replacement service', (
      tester,
    ) async {
      final original = _MockCuratedListService();
      final replacement = _MockCuratedListService();
      for (final service in [original, replacement]) {
        when(() => service.lists).thenReturn([_ownedRefreshList(userIdHex)]);
        when(() => service.myLists).thenReturn([_ownedRefreshList(userIdHex)]);
      }
      final release = Completer<void>();
      addTearDown(() {
        if (!release.isCompleted) release.complete();
      });
      when(
        () => original.fetchUserListsFromRelays(
          force: any(named: 'force'),
        ),
      ).thenAnswer((_) => release.future);
      late _FakeCuratedListsState notifier;
      var thumbnailPasses = 0;
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: true,
          additionalOverrides: [
            curatedListsStateProvider.overrideWith(
              () => notifier = _FakeCuratedListsState(original),
            ),
            myListsWithThumbnailsProvider.overrideWith((_) async {
              thumbnailPasses++;
              return const [];
            }),
          ],
        ),
      );
      await tester.tap(
        find.bySemanticsIdentifier(SemanticIds.profileListsTab),
      );
      await tester.pumpAndSettle();
      await showVideoLists(tester);
      final refresh = tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      notifier.replace(replacement);
      await tester.pump();
      final passesBeforeCompletion = thumbnailPasses;
      expect(passesBeforeCompletion, 2);
      release.complete();
      await refresh;
      await tester.pumpAndSettle();
      expect(thumbnailPasses, passesBeforeCompletion);
    });

    testWidgets(
      'unmounted lists refresh completes without restarting hydration',
      (
        tester,
      ) async {
        final service = _MockCuratedListService();
        when(() => service.lists).thenReturn(const []);
        when(() => service.myLists).thenReturn(const []);
        final release = Completer<void>();
        addTearDown(() {
          if (!release.isCompleted) release.complete();
        });
        when(
          () => service.fetchUserListsFromRelays(force: any(named: 'force')),
        ).thenAnswer((_) => release.future);
        await tester.pumpWidget(
          buildSubject(isOwnProfile: true, curatedListService: service),
        );
        await tester.tap(
          find.bySemanticsIdentifier(SemanticIds.profileListsTab),
        );
        await tester.pumpAndSettle();
        final refresh = tester
            .widget<RefreshIndicator>(find.byType(RefreshIndicator))
            .onRefresh();
        await tester.pumpWidget(const SizedBox());
        release.complete();
        await refresh;
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'old refresh does not restart hydration after client replacement',
      (
        tester,
      ) async {
        final service = _MockCuratedListService();
        when(() => service.lists).thenReturn([_ownedRefreshList(userIdHex)]);
        when(() => service.myLists).thenReturn([_ownedRefreshList(userIdHex)]);
        final release = Completer<void>();
        addTearDown(() {
          if (!release.isCompleted) release.complete();
        });
        when(
          () => service.fetchUserListsFromRelays(force: any(named: 'force')),
        ).thenAnswer((_) => release.future);
        var thumbnailPasses = 0;
        final overrides = [
          myListsWithThumbnailsProvider.overrideWith((_) async {
            thumbnailPasses++;
            return const [];
          }),
        ];
        await tester.pumpWidget(
          buildSubject(
            isOwnProfile: true,
            curatedListService: service,
            additionalOverrides: overrides,
          ),
        );
        await tester.tap(
          find.bySemanticsIdentifier(SemanticIds.profileListsTab),
        );
        await tester.pumpAndSettle();
        await showVideoLists(tester);
        final refresh = tester
            .widget<RefreshIndicator>(find.byType(RefreshIndicator))
            .onRefresh();
        nostrClient = createMockNostrService();
        when(() => nostrClient.publicKey).thenReturn('b' * 64);
        await tester.pumpWidget(
          buildSubject(
            isOwnProfile: true,
            curatedListService: service,
            additionalOverrides: overrides,
          ),
        );
        await tester.pumpAndSettle();
        final passesBeforeCompletion = thumbnailPasses;
        expect(passesBeforeCompletion, 2);
        release.complete();
        await refresh;
        await tester.pumpAndSettle();
        expect(thumbnailPasses, passesBeforeCompletion);
      },
    );

    testWidgets(
      'failed lists sync retries thumbnails and preserves its error',
      (
        tester,
      ) async {
        final service = _MockCuratedListService();
        when(() => service.lists).thenReturn([_ownedRefreshList(userIdHex)]);
        when(() => service.myLists).thenReturn([_ownedRefreshList(userIdHex)]);
        when(
          () => service.fetchUserListsFromRelays(force: any(named: 'force')),
        ).thenAnswer((_) async => throw StateError('sync failed'));
        var thumbnailPasses = 0;
        await tester.pumpWidget(
          buildSubject(
            isOwnProfile: true,
            curatedListService: service,
            additionalOverrides: [
              myListsWithThumbnailsProvider.overrideWith((_) async {
                thumbnailPasses++;
                return const [];
              }),
            ],
          ),
        );
        await tester.tap(
          find.bySemanticsIdentifier(SemanticIds.profileListsTab),
        );
        await tester.pumpAndSettle();
        await showVideoLists(tester);
        expect(thumbnailPasses, 1);
        await expectLater(
          tester
              .widget<RefreshIndicator>(find.byType(RefreshIndicator))
              .onRefresh(),
          throwsStateError,
        );
        await tester.pumpAndSettle();
        expect(thumbnailPasses, 2);
      },
    );

    testWidgets(
      'old refresh cannot revive after A to B to A reuses its objects',
      (
        tester,
      ) async {
        final service = _MockCuratedListService();
        when(() => service.lists).thenReturn([_ownedRefreshList(userIdHex)]);
        when(() => service.myLists).thenReturn([_ownedRefreshList(userIdHex)]);
        final release = Completer<void>();
        addTearDown(() {
          if (!release.isCompleted) release.complete();
        });
        when(
          () => service.fetchUserListsFromRelays(force: any(named: 'force')),
        ).thenAnswer((_) => release.future);
        var thumbnailPasses = 0;
        final overrides = [
          myListsWithThumbnailsProvider.overrideWith((_) async {
            thumbnailPasses++;
            return const [];
          }),
        ];
        Widget subject() => buildSubject(
          isOwnProfile: true,
          curatedListService: service,
          additionalOverrides: overrides,
        );
        await tester.pumpWidget(subject());
        await tester.tap(
          find.bySemanticsIdentifier(SemanticIds.profileListsTab),
        );
        await tester.pumpAndSettle();
        await showVideoLists(tester);
        expect(thumbnailPasses, 1);
        final refresh = tester
            .widget<RefreshIndicator>(find.byType(RefreshIndicator))
            .onRefresh();
        await tester.pump();
        expect(thumbnailPasses, 2);
        when(() => nostrClient.publicKey).thenReturn('b' * 64);
        await tester.pumpWidget(subject());
        await tester.pumpAndSettle();
        when(() => nostrClient.publicKey).thenReturn(userIdHex);
        await tester.pumpWidget(subject());
        await tester.pumpAndSettle();
        expect(thumbnailPasses, 2);
        release.complete();
        await refresh;
        await tester.pumpAndSettle();
        expect(thumbnailPasses, 2);
      },
    );

    testWidgets('pull gesture triggers profile metadata and feed refresh', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(isOwnProfile: true));
      await tester.pump();

      await tester.fling(
        find.byType(NestedScrollView),
        const Offset(0, 500),
        1000,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      verify(
        () => myProfileBloc.add(any(that: isA<MyProfileRefreshRequested>())),
      ).called(1);
      verify(
        () => profileFeedCubit.add(const ProfileFeedRefreshRequested()),
      ).called(1);
    });

    // Bookmarks tab. Flat rather than a nested group on purpose: nesting
    // would turn this file's own setUp into one these tests inherit from a
    // distance (#8399). Each test calls [stubBookmarks] itself instead, so the
    // stubs it depends on are visible where it runs.
    late _MockBookmarksRepository bookmarksRepository;
    late StreamController<List<String>> bookmarkChanges;

    /// The video references the repository currently holds, oldest-first as
    /// NIP-51 keeps them.
    late List<String> heldBookmarks;

    VideoEvent savedVideo(String id) => VideoEvent(
      id: id,
      pubkey: '0' * 64,
      createdAt: DateTime(2024).millisecondsSinceEpoch ~/ 1000,
      content: '',
      timestamp: DateTime(2024),
      title: 'Saved $id',
      videoUrl: 'https://example.com/$id.mp4',
    );

    void stubBookmarks({List<String> held = const []}) {
      bookmarksRepository = _MockBookmarksRepository();
      bookmarkChanges = StreamController<List<String>>.broadcast();
      addTearDown(bookmarkChanges.close);
      heldBookmarks = held;
      when(
        bookmarksRepository.watchBookmarkedVideoReferences,
      ).thenAnswer((_) => bookmarkChanges.stream);
      when(
        bookmarksRepository.syncGlobalBookmarks,
      ).thenAnswer((_) async => true);
      when(
        () => bookmarksRepository.bookmarkedVideoReferences,
      ).thenAnswer((_) => heldBookmarks);
      when(
        () => bookmarksRepository.hasUnreadablePrivateItems,
      ).thenReturn(false);
      when(
        () => videosRepository.getVideosByIds(
          any(),
          cacheResults: any(named: 'cacheResults'),
        ),
      ).thenAnswer(
        (invocation) async =>
            (invocation.positionalArguments.first as List<String>)
                .map(savedVideo)
                .toList(),
      );
    }

    /// Signed in as the profile's owner: Bookmarks is the viewer's own list.
    const ownerSession = NostrSessionReadiness.identityKnown(pubkey: userIdHex);

    Future<void> openBookmarksTab(WidgetTester tester) async {
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: true,
          bookmarksRepository: bookmarksRepository,
          nostrSession: ownerSession,
        ),
      );
      await tester.pump();
      await tester.tap(
        find.bySemanticsIdentifier(SemanticIds.profileBookmarksTab),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'own profile with nobody signed in reads no cache entry owned by no '
      'account',
      (tester) async {
        stubBookmarks();
        when(
          likesRepository.getOrderedLikedEventIds,
        ).thenAnswer((_) async => const <String>[]);
        when(
          likesRepository.syncUserReactions,
        ).thenAnswer((_) async => const LikesSyncResult.empty());

        await tester.pumpWidget(
          buildSubject(
            isOwnProfile: true,
            bookmarksRepository: bookmarksRepository,
            nostrSession: const NostrSessionReadiness.signedOut(),
          ),
        );
        await tester.pump();
        // Each viewer-scoped tab syncs on first view.
        for (final tab in [
          SemanticIds.profileLikedTab,
          SemanticIds.profileRepostsTab,
          SemanticIds.profileBookmarksTab,
        ]) {
          await tester.tap(find.bySemanticsIdentifier(tab));
          await tester.pumpAndSettle();
        }

        // A ':'-prefixed key would share a cache entry across sessions.
        expect(
          cacheDao.touchedKeys.where((key) => key.startsWith(':')),
          isEmpty,
        );
      },
    );

    testWidgets('Bookmarks tab renders the saved grid with its empty state', (
      tester,
    ) async {
      stubBookmarks();
      final l10n = lookupAppLocalizations(const Locale('en'));
      await openBookmarksTab(tester);

      expect(find.byType(ProfileSavedGrid), findsOneWidget);
      // The same empty state the standalone saved-videos screen shows.
      expect(find.text(l10n.profileNoSavedVideosTitle), findsOneWidget);
      expect(find.text(l10n.profileSavedOwnEmpty), findsOneWidget);
    });

    testWidgets('Bookmarks tab announces a localized name, not its anchor', (
      tester,
    ) async {
      stubBookmarks();
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: true,
          bookmarksRepository: bookmarksRepository,
          locale: const Locale('de'),
        ),
      );
      await tester.pump();

      final label = tester
          .getSemantics(
            find.bySemanticsIdentifier(SemanticIds.profileBookmarksTab),
          )
          .getSemanticsData()
          .label;
      final de = lookupAppLocalizations(const Locale('de'));
      expect(label, contains(de.shareMenuBookmarks));
      expect(label, isNot(contains(SemanticIds.profileBookmarksTab)));

      handle.dispose();
    });

    testWidgets('Bookmarks tab does not read bookmarks until it is viewed', (
      tester,
    ) async {
      stubBookmarks();
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: true,
          bookmarksRepository: bookmarksRepository,
          nostrSession: ownerSession,
        ),
      );
      await tester.pumpAndSettle();

      verifyNever(bookmarksRepository.syncGlobalBookmarks);

      await tester.tap(
        find.bySemanticsIdentifier(SemanticIds.profileBookmarksTab),
      );
      await tester.pumpAndSettle();

      verify(bookmarksRepository.syncGlobalBookmarks).called(1);
    });

    testWidgets('Bookmarks tab shows a save made while it is already open', (
      tester,
    ) async {
      stubBookmarks(
        held: const ['video-1'],
      );
      await openBookmarksTab(tester);
      expect(
        find.bySemanticsIdentifier(SemanticIds.savedVideoThumbnail(0)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier(SemanticIds.savedVideoThumbnail(1)),
        findsNothing,
      );

      // The share sheet publishes through the same repository, which
      // announces the new list; nothing here asks for a refresh.
      bookmarkChanges.add(const ['video-1', 'video-2']);
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier(SemanticIds.savedVideoThumbnail(1)),
        findsOneWidget,
      );
      verify(bookmarksRepository.syncGlobalBookmarks).called(1);
    });

    testWidgets(
      'Bookmarks tab is re-read by pull-to-refresh once it was viewed',
      (
        tester,
      ) async {
        stubBookmarks();
        await openBookmarksTab(tester);

        final refreshIndicator = tester.widget<RefreshIndicator>(
          find.byType(RefreshIndicator),
        );
        // Driven by pumps, not runAsync: the tab blocs were created in the
        // test's fake-async zone, so under the real event loop the
        // completers this waits on would never fire.
        var refreshed = false;
        unawaited(refreshIndicator.onRefresh().then((_) => refreshed = true));
        await tester.pumpAndSettle();

        // The spinner runs until this future resolves, so the tab has to
        // complete the completer it was handed.
        expect(refreshed, isTrue);
        // Once for the first view, once for the pull.
        verify(bookmarksRepository.syncGlobalBookmarks).called(2);
      },
    );

    testWidgets("another user's profile has no Bookmarks tab", (
      tester,
    ) async {
      stubBookmarks();
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          bookmarksRepository: bookmarksRepository,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier(SemanticIds.profileBookmarksTab),
        findsNothing,
      );
      expect(find.byType(Tab), findsNWidgets(5));
      // The viewer's own list is not opened while looking at someone else.
      verifyNever(bookmarksRepository.watchBookmarkedVideoReferences);
    });

    List<VideoEvent> videos(int count) => [
      for (var i = 0; i < count; i++)
        VideoEvent(
          id: i.toRadixString(16).padLeft(64, '0'),
          pubkey: userIdHex,
          createdAt: 1704067200 - i,
          content: '',
          timestamp: DateTime.utc(2024),
          videoUrl: 'https://example.com/$i.mp4',
          thumbnailUrl: 'https://example.com/$i.jpg',
        ),
    ];

    Future<void> scrollAllTheWayUp(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.drag(
          find.byType(NestedScrollView),
          const Offset(0, -800),
        );
        await tester.pumpAndSettle();
      }
    }

    testWidgets("a kind of list chosen elsewhere leaves another profile's "
        'header where it is', (tester) async {
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          videos: videos(30),
          scrollController: scrollController,
        ),
      );
      await tester.pumpAndSettle();
      // The header scrolled fully away, with the videos still at their top.
      final headerGone = scrollController.position.maxScrollExtent;
      await tester.drag(find.byType(NestedScrollView), Offset(0, -headerGone));
      await tester.pumpAndSettle();
      expect(scrollController.offset, headerGone);
      expect(headerGone, greaterThan(0));

      // The own profile's Lists tab, open in another branch, switches kind.
      ProviderScope.containerOf(
        tester.element(find.byType(ProfileGridView)),
      ).read(profileListsKindProvider.notifier).state = {
        'another-viewer': ListsGalleryKind.videos,
      };
      await tester.pumpAndSettle();

      expect(scrollController.offset, headerGone);
    });

    testWidgets("stops once a short tab's last row reaches the bottom", (
      tester,
    ) async {
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          videos: videos(3),
          scrollController: scrollController,
        ),
      );
      await tester.pumpAndSettle();

      await scrollAllTheWayUp(tester);

      final lastRowBottom = tester
          .getBottomLeft(
            find.bySemanticsIdentifier(SemanticIds.videoThumbnail(2)),
          )
          .dy;
      final screenBottom = tester
          .getBottomLeft(find.byType(NestedScrollView))
          .dy;
      expect(lastRowBottom, moreOrLessEquals(screenBottom, epsilon: 1));
      expect(
        scrollController.offset,
        lessThan(scrollController.position.maxScrollExtent),
      );
    });

    testWidgets("a fling stops at the short tab's last row too", (
      tester,
    ) async {
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          videos: videos(3),
          scrollController: scrollController,
        ),
      );
      await tester.pumpAndSettle();

      // The drag stops short of the limit, so the fling has to cover the rest.
      await tester.fling(
        find.byType(NestedScrollView),
        const Offset(0, -60),
        1500,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        tester
            .getBottomLeft(
              find.bySemanticsIdentifier(SemanticIds.videoThumbnail(2)),
            )
            .dy,
        moreOrLessEquals(
          tester.getBottomLeft(find.byType(NestedScrollView)).dy,
          epsilon: 1,
        ),
      );
    });

    for (final isOwnProfile in [false, true]) {
      testWidgets(
        'keeps scrolling after an empty load finishes behind an opaque route '
        '(own: $isOwnProfile)',
        (tester) async {
          final controller = ScrollController();
          addTearDown(controller.dispose);
          await tester.pumpWidget(
            buildSubject(
              isOwnProfile: isOwnProfile,
              scrollController: controller,
              useNestedNavigator: true,
              isLoadingVideos: true,
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          await tester.pump();
          expect(find.byType(ProfileVideosGridSkeleton), findsOneWidget);
          await tester.fling(
            find.byType(NestedScrollView),
            const Offset(0, -60),
            2500,
          );
          expect(controller.position.isScrollingNotifier.value, isTrue);
          final navigator = tester.state<NavigatorState>(
            find.byType(Navigator).last,
          );
          navigator.push<void>(
            PageRouteBuilder<void>(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  const SizedBox.shrink(),
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(find.byType(NestedScrollView), findsNothing);
          await tester.pumpWidget(
            buildSubject(
              isOwnProfile: isOwnProfile,
              scrollController: controller,
              useNestedNavigator: true,
            ),
          );
          expect(tester.takeException(), isNull);
          expect(controller.position.isScrollingNotifier.value, isFalse);
          navigator.pop();
          await tester.pump();
          expect(tester.takeException(), isNull);
          await tester.pumpAndSettle();
          expect(
            find.text(
              lookupAppLocalizations(const Locale('en')).profileNoVideosTitle,
            ),
            findsOneWidget,
          );
          final offsetBeforeDrag = controller.offset;
          expect(offsetBeforeDrag, greaterThan(0));
          await tester.drag(
            find.byType(NestedScrollView),
            const Offset(0, 200),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(controller.offset, lessThan(offsetBeforeDrag));
        },
      );
    }

    testWidgets('keeps a tab flung behind an opaque route where it stopped', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          scrollController: controller,
          useNestedNavigator: true,
          videos: videos(30),
        ),
      );
      await tester.pumpAndSettle();
      final nested = tester.state<NestedScrollViewState>(
        find.byType(NestedScrollView),
      );
      await tester.fling(
        find.byType(NestedScrollView),
        const Offset(0, -600),
        4000,
      );
      await tester.pump(const Duration(milliseconds: 100));
      final inner = nested.innerController.positions.single;
      expect(inner.isScrollingNotifier.value, isTrue);
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).last,
      );
      navigator.push<void>(
        PageRouteBuilder<void>(
          pageBuilder: (context, animation, secondaryAnimation) =>
              const SizedBox.shrink(),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
      );
      await tester.pump();
      await tester.pump();
      final hiddenPixels = inner.pixels;
      expect(hiddenPixels, greaterThan(0));
      await tester.pump(const Duration(seconds: 2));

      navigator.pop();
      await tester.pumpAndSettle();
      expect(inner.pixels, equals(hiddenPixels));
    });

    testWidgets('keeps a profile flung in a muted tab where it stopped', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final tickersEnabled = ValueNotifier<bool>(true);
      addTearDown(tickersEnabled.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          scrollController: controller,
          isLoadingVideos: true,
          tickersEnabled: tickersEnabled,
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      await tester.fling(
        find.byType(NestedScrollView),
        const Offset(0, -60),
        2500,
      );
      expect(controller.position.isScrollingNotifier.value, isTrue);

      tickersEnabled.value = false;
      await tester.pump();
      final mutedOffset = controller.offset;
      expect(mutedOffset, greaterThan(0));
      await tester.pump(const Duration(seconds: 2));

      tickersEnabled.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull);
      expect(controller.offset, equals(mutedOffset));
    });

    testWidgets('keeps a visible fling going when the view padding changes', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          scrollController: controller,
          isLoadingVideos: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      await tester.fling(
        find.byType(NestedScrollView),
        const Offset(0, -60),
        2500,
      );
      expect(controller.position.isScrollingNotifier.value, isTrue);

      tester.view.padding = FakeViewPadding(
        top: 24 * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetPadding);
      await tester.pump();

      expect(controller.position.isScrollingNotifier.value, isTrue);
    });

    testWidgets('starts at the top when the profile changes in place', (
      tester,
    ) async {
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          videos: videos(30),
          scrollController: scrollController,
        ),
      );
      await tester.pumpAndSettle();
      await scrollAllTheWayUp(tester);
      expect(scrollController.offset, greaterThan(0));

      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          videos: videos(30),
          scrollController: scrollController,
          viewedUserHex: 'b' * 64,
        ),
      );
      await tester.pumpAndSettle();

      expect(scrollController.offset, equals(0));
    });

    testWidgets('builds under an opaque route without reading its viewport', (
      tester,
    ) async {
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          videos: videos(3),
          scrollController: scrollController,
          coveredByOpaqueRoute: true,
        ),
      );
      await tester.pump();

      // Attached to the controller but never laid out: the crash's state.
      expect(scrollController.hasClients, isTrue);
      expect(scrollController.position.hasViewportDimension, isFalse);
      expect(tester.takeException(), isNull);

      tester.state<NavigatorState>(find.byType(Navigator).last).pop();
      await tester.pumpAndSettle();

      expect(scrollController.position.hasViewportDimension, isTrue);
      expect(find.byType(NestedScrollView), findsOneWidget);
      expect(tester.takeException(), isNull);

      // The skipped measurement runs once the grid is laid out, so the short
      // tab still stops at its last row.
      await scrollAllTheWayUp(tester);
      expect(
        scrollController.offset,
        lessThan(scrollController.position.maxScrollExtent),
      );
    });

    testWidgets('flings toward the end under a status bar without errors', (
      tester,
    ) async {
      const statusBar = 47.0;
      final topInset = FakeViewPadding(
        top: statusBar * tester.view.devicePixelRatio,
      );
      tester.view
        ..padding = topInset
        ..viewPadding = topInset;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          videos: videos(30),
          scrollController: scrollController,
        ),
      );
      await tester.pumpAndSettle();

      await tester.fling(
        find.byType(NestedScrollView),
        const Offset(0, -300),
        1000,
      );
      // The pinned tab bar's inset grows as the header leaves, so the scroll
      // range changes frame by frame while the fling runs.
      for (var frame = 0; frame < 120; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull);
      }
      await tester.pumpAndSettle();

      expect(scrollController.offset, greaterThan(0));
    });

    testWidgets('keeps an empty tab and its message on screen', (
      tester,
    ) async {
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          scrollController: scrollController,
        ),
      );
      await tester.pumpAndSettle();

      await scrollAllTheWayUp(tester);

      final l10n = lookupAppLocalizations(const Locale('en'));
      final screenBottom = tester
          .getBottomLeft(find.byType(NestedScrollView))
          .dy;
      expect(
        tester.getBottomLeft(find.text(l10n.profileNoVideosTitle)).dy,
        lessThan(screenBottom),
      );
      expect(
        scrollController.offset,
        lessThan(scrollController.position.maxScrollExtent),
      );
    });

    testWidgets('leaves an empty tab one row and the safe area of room', (
      tester,
    ) async {
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      const bottomSafeArea = 34.0;
      tester.view.viewPadding = FakeViewPadding(
        bottom: bottomSafeArea * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewPadding);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          scrollController: scrollController,
        ),
      );
      await tester.pumpAndSettle();

      await scrollAllTheWayUp(tester);

      final screen = tester.getRect(find.byType(NestedScrollView));
      final rowHeight = (screen.width - 2 * 4) / 3;
      final tabsBottom = tester.getBottomLeft(find.byType(TabBar)).dy;
      expect(
        screen.bottom - tabsBottom,
        greaterThanOrEqualTo(rowHeight + bottomSafeArea),
      );
    });

    testWidgets('still scrolls the header fully away on a long tab', (
      tester,
    ) async {
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          videos: videos(30),
          scrollController: scrollController,
        ),
      );
      await tester.pumpAndSettle();

      await scrollAllTheWayUp(tester);

      expect(
        scrollController.offset,
        equals(scrollController.position.maxScrollExtent),
      );
    });

    testWidgets('brings the header down on a switch to a shorter tab', (
      tester,
    ) async {
      when(
        likesRepository.getOrderedLikedEventIds,
      ).thenAnswer((_) async => const <String>[]);
      when(
        likesRepository.syncUserReactions,
      ).thenAnswer((_) async => const LikesSyncResult.empty());
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          videos: videos(30),
          scrollController: scrollController,
        ),
      );
      await tester.pumpAndSettle();
      await scrollAllTheWayUp(tester);
      final collapsedOffset = scrollController.offset;
      expect(collapsedOffset, greaterThan(0));

      await tester.tap(find.bySemanticsIdentifier(SemanticIds.profileLikedTab));
      await tester.pumpAndSettle();

      expect(scrollController.offset, lessThan(collapsedOffset));
    });

    testWidgets('brings the header down on a switch to fewer lists', (
      tester,
    ) async {
      final service = _MockCuratedListService();
      final lists = [
        for (var i = 0; i < 30; i++)
          _ownedRefreshList(userIdHex).copyWith(id: 'list-$i', name: 'List $i'),
      ];
      when(() => service.lists).thenReturn(lists);
      when(() => service.myLists).thenReturn(lists);
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: true,
          scrollController: scrollController,
          curatedListService: service,
          additionalOverrides: [
            myListsWithThumbnailsProvider.overrideWith((_) async => const []),
          ],
        ),
      );
      await tester.tap(find.bySemanticsIdentifier(SemanticIds.profileListsTab));
      await tester.pumpAndSettle();
      await showVideoLists(tester);
      await scrollAllTheWayUp(tester);
      final collapsedOffset = scrollController.offset;
      expect(
        collapsedOffset,
        moreOrLessEquals(scrollController.position.maxScrollExtent),
      );

      // A little back down returns the switch, then there is no people list.
      await tester.drag(find.byType(NestedScrollView), const Offset(0, 60));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CollapsingToggle<ListsGalleryKind>),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon && widget.icon == DivineIconName.users,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<CollapsingToggle<ListsGalleryKind>>(
              find.byType(CollapsingToggle<ListsGalleryKind>),
            )
            .selected,
        ListsGalleryKind.people,
      );
      expect(tester.takeException(), isNull);
      expect(scrollController.offset, lessThan(collapsedOffset));
    });

    testWidgets('a flick back up brings the lists switch back', (
      tester,
    ) async {
      final service = _MockCuratedListService();
      final lists = [
        for (var i = 0; i < 30; i++)
          _ownedRefreshList(userIdHex).copyWith(id: 'list-$i', name: 'List $i'),
      ];
      when(() => service.lists).thenReturn(lists);
      when(() => service.myLists).thenReturn(lists);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: true,
          curatedListService: service,
          additionalOverrides: [
            myListsWithThumbnailsProvider.overrideWith((_) async => const []),
          ],
        ),
      );
      await tester.tap(find.bySemanticsIdentifier(SemanticIds.profileListsTab));
      await tester.pumpAndSettle();
      await showVideoLists(tester);
      final nested = find.byType(NestedScrollView);
      final kindSwitch = find
          .byType(CollapsingToggle<ListsGalleryKind>)
          .hitTestable();
      await scrollAllTheWayUp(tester);
      expect(kindSwitch, findsNothing);

      await tester.fling(nested, const Offset(0, 40), 400);
      await tester.pumpAndSettle();
      expect(kindSwitch, findsOneWidget);
      final shown = tester.getRect(kindSwitch);

      // A flick on down the lists takes it away again.
      await tester.fling(nested, const Offset(0, -150), 400);
      await tester.pumpAndSettle();
      expect(kindSwitch, findsNothing);

      // A hard one brings it back whole while the cards are still moving.
      await tester.fling(nested, const Offset(0, 60), 2500);
      for (var frame = 0; frame < 4; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      final moving = find.byType(CollapsingToggle<ListsGalleryKind>);
      expect(
        Scrollable.of(
          tester.element(moving),
        ).position.isScrollingNotifier.value,
        isTrue,
      );
      expect(tester.getRect(moving), shown);
      await tester.pumpAndSettle();
      expect(tester.getRect(kindSwitch), shown);
    });

    /// The own profile with [count] lists of each kind.
    ///
    /// Returns the controller that scrolls the profile header.
    Future<ScrollController> pumpLists(
      WidgetTester tester, {
      int count = 30,
    }) async {
      final service = _MockCuratedListService();
      final lists = [
        for (var i = 0; i < count; i++)
          _ownedRefreshList(
            userIdHex,
          ).copyWith(id: 'list-$i', name: 'List $i'),
      ];
      when(() => service.lists).thenReturn(lists);
      when(() => service.myLists).thenReturn(lists);
      ownPeopleLists = [
        for (var i = 0; i < count; i++)
          UserList(
            id: 'people-$i',
            name: 'People $i',
            pubkeys: const [],
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
      ];
      addTearDown(() => ownPeopleLists = const []);
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: true,
          videos: videos(30),
          scrollController: scrollController,
          curatedListService: service,
          additionalOverrides: [
            myListsWithThumbnailsProvider.overrideWith((_) async => const []),
          ],
        ),
      );
      await tester.pumpAndSettle();
      return scrollController;
    }

    Future<void> openLists(WidgetTester tester) async {
      await tester.tap(
        find.bySemanticsIdentifier(SemanticIds.profileListsTab),
      );
      await tester.pumpAndSettle();
    }

    Future<void> showPeopleLists(WidgetTester tester) async {
      await tester.tap(
        find.descendant(
          of: find.byType(CollapsingToggle<ListsGalleryKind>),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon && widget.icon == DivineIconName.users,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    ScrollPosition shownLists(WidgetTester tester) => Scrollable.of(
      tester.element(find.byType(DivineListThumbnail).first),
    ).position;

    void expectFirstListsShown(WidgetTester tester, {String? reason}) {
      final kindSwitch = find
          .byType(CollapsingToggle<ListsGalleryKind>)
          .hitTestable();
      expect(kindSwitch, findsOneWidget, reason: reason);
      expect(
        tester.getRect(kindSwitch).top,
        greaterThan(tester.getRect(find.byType(TabBar)).bottom),
        reason: reason,
      );
      expect(
        tester.getRect(find.byType(DivineListThumbnail).first).top,
        greaterThan(tester.getRect(kindSwitch).bottom),
        reason: reason,
      );
    }

    testWidgets('a switch shows the first lists of the other kind', (
      tester,
    ) async {
      await pumpLists(tester);
      await openLists(tester);
      await scrollAllTheWayUp(tester);
      await tester.drag(find.byType(NestedScrollView), const Offset(0, 100));
      await tester.pumpAndSettle();

      await showVideoLists(tester);

      expectFirstListsShown(tester);
    });

    testWidgets('a switch back keeps the other kind where it was left', (
      tester,
    ) async {
      Future<void> scrollThenReturnSwitch() async {
        await scrollAllTheWayUp(tester);
        await tester.drag(
          find.byType(NestedScrollView),
          const Offset(0, -400),
        );
        await tester.pumpAndSettle();
        await tester.drag(
          find.byType(NestedScrollView),
          const Offset(0, 100),
        );
        await tester.pumpAndSettle();
      }

      await pumpLists(tester);
      await openLists(tester);
      await scrollThenReturnSwitch();
      final people = shownLists(tester).pixels;
      expect(people, greaterThan(0));
      await showVideoLists(tester);
      await scrollThenReturnSwitch();

      await showPeopleLists(tester);

      expect(find.text('People 0').hitTestable(), findsNothing);
      expect(shownLists(tester).pixels, people);
    });

    testWidgets('opening the tab from a scrolled one shows the first lists', (
      tester,
    ) async {
      final scrollController = await pumpLists(tester);
      await scrollAllTheWayUp(tester);
      await tester.drag(find.byType(NestedScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
      final videosTab = tester
          .state<NestedScrollViewState>(find.byType(NestedScrollView))
          .innerController;
      expect(videosTab.offset, greaterThan(0));
      expect(scrollController.offset, greaterThan(0));

      await openLists(tester);

      expectFirstListsShown(tester);
    });

    testWidgets(
      'opening the tab shows the first lists when they almost fill it',
      (tester) async {
        // Where the tab's own limit is just past the profile header, so the
        // header is already on its way to that limit.
        for (final height in [640.0, 660.0, 680.0, 700.0]) {
          tester.view.physicalSize =
              Size(393, height) * tester.view.devicePixelRatio;
          addTearDown(tester.view.resetPhysicalSize);
          await tester.pumpWidget(const SizedBox());
          await pumpLists(tester, count: 6);
          await scrollAllTheWayUp(tester);

          await openLists(tester);

          expectFirstListsShown(tester, reason: 'height $height');
        }
      },
    );

    testWidgets(
      'reselecting the current kind keeps the profile scroll offset',
      (
        tester,
      ) async {
        final scrollController = await pumpLists(tester);
        await openLists(tester);
        scrollController.jumpTo(scrollController.position.maxScrollExtent - 22);
        await tester.pumpAndSettle();
        expect(shownLists(tester).pixels, 0);
        expect(
          find.byType(CollapsingToggle<ListsGalleryKind>).hitTestable(),
          findsOneWidget,
        );
        final before = scrollController.offset;

        await showPeopleLists(tester);

        expect(scrollController.offset, before);

        // A real switch from here does bring the header down.
        await showVideoLists(tester);
        expect(scrollController.offset, lessThan(before));
      },
    );

    testWidgets('scrolling the profile header rebuilds no card', (
      tester,
    ) async {
      tester.view.physicalSize =
          const Size(393, 852) * tester.view.devicePixelRatio;
      addTearDown(tester.view.resetPhysicalSize);
      final scrollController = await pumpLists(tester);
      await openLists(tester);
      final card = find.byType(DivineListThumbnail).first;
      final before = tester.widget(card);

      await tester.drag(find.byType(NestedScrollView), const Offset(0, -80));
      await tester.pump();

      expect(scrollController.offset, greaterThan(0));
      expect(shownLists(tester).pixels, 0);
      expect(tester.widget(card), same(before));
    });

    for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
      testWidgets(
        'a scroll leaves the kind of list not shown where it was',
        (tester) async {
          final service = _MockCuratedListService();
          final lists = [
            for (var i = 0; i < 30; i++)
              _ownedRefreshList(
                userIdHex,
              ).copyWith(id: 'list-$i', name: 'List $i'),
          ];
          when(() => service.lists).thenReturn(lists);
          when(() => service.myLists).thenReturn(lists);
          await tester.pumpWidget(
            buildSubject(
              isOwnProfile: true,
              curatedListService: service,
              additionalOverrides: [
                myListsWithThumbnailsProvider.overrideWith(
                  (_) async => const [],
                ),
              ],
            ),
          );
          await tester.tap(
            find.bySemanticsIdentifier(SemanticIds.profileListsTab),
          );
          await tester.pumpAndSettle();
          ScrollPosition videoLists() => Scrollable.of(
            tester.element(
              find.byType(DivineListThumbnail, skipOffstage: false).first,
            ),
          ).position;
          // Nothing scrolls the video lists while people lists are shown.
          await scrollAllTheWayUp(tester);
          expect(videoLists().pixels, 0);

          await showVideoLists(tester);
          await scrollAllTheWayUp(tester);
          expect(videoLists().pixels, greaterThan(0));
          expect(tester.takeException(), isNull);
        },
        variant: TargetPlatformVariant.only(platform),
      );
    }

    testWidgets('keeps the kind of list chosen when its tab comes back', (
      tester,
    ) async {
      final service = _MockCuratedListService();
      when(() => service.lists).thenReturn([_ownedRefreshList(userIdHex)]);
      when(() => service.myLists).thenReturn([_ownedRefreshList(userIdHex)]);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: true,
          curatedListService: service,
          additionalOverrides: [
            myListsWithThumbnailsProvider.overrideWith((_) async => const []),
          ],
        ),
      );
      final listsTab = find.bySemanticsIdentifier(SemanticIds.profileListsTab);
      await tester.tap(listsTab);
      await tester.pumpAndSettle();
      await showVideoLists(tester);

      await tester.tap(
        find.bySemanticsIdentifier(SemanticIds.profileVideosTab),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CollapsingToggle<ListsGalleryKind>), findsNothing);
      await tester.tap(listsTab);
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<CollapsingToggle<ListsGalleryKind>>(
              find.byType(CollapsingToggle<ListsGalleryKind>),
            )
            .selected,
        ListsGalleryKind.videos,
      );
    });

    testWidgets('waits for a loading tab before bringing the header down', (
      tester,
    ) async {
      final likes = Completer<LikesSyncResult>();
      addTearDown(() {
        if (!likes.isCompleted) likes.complete(const LikesSyncResult.empty());
      });
      when(
        likesRepository.getOrderedLikedEventIds,
      ).thenAnswer((_) async => const <String>[]);
      when(likesRepository.syncUserReactions).thenAnswer((_) => likes.future);
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      // Signed in as the viewed account, so Liked waits on the viewer's own
      // reactions sync.
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          videos: videos(30),
          scrollController: scrollController,
          nostrSession: const NostrSessionReadiness.identityKnown(
            pubkey: userIdHex,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await scrollAllTheWayUp(tester);
      final collapsedOffset = scrollController.offset;

      await tester.tap(find.bySemanticsIdentifier(SemanticIds.profileLikedTab));
      // The loading indicator never settles, so pump past the tab switch.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(scrollController.offset, equals(collapsedOffset));

      likes.complete(const LikesSyncResult.empty());
      await tester.pumpAndSettle();
      expect(scrollController.offset, lessThan(collapsedOffset));
    });

    testWidgets('flings back down from under a status bar without errors', (
      tester,
    ) async {
      const statusBar = 47.0;
      final topInset = FakeViewPadding(
        top: statusBar * tester.view.devicePixelRatio,
      );
      tester.view
        ..padding = topInset
        ..viewPadding = topInset;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          videos: videos(9),
          scrollController: scrollController,
        ),
      );
      await tester.pumpAndSettle();
      await scrollAllTheWayUp(tester);

      await tester.fling(find.byType(TabBar), const Offset(0, 200), 3000);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps a fling going when videos load under the status bar', (
      tester,
    ) async {
      const statusBar = 47.0;
      final topInset = FakeViewPadding(
        top: statusBar * tester.view.devicePixelRatio,
      );
      tester.view
        ..padding = topInset
        ..viewPadding = topInset;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          isLoadingVideos: true,
          scrollController: scrollController,
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(find.byType(ProfileVideosGridSkeleton), findsOneWidget);
      // While the header slides under the status bar, the pinned tab bar's
      // inset grows by as much as the header leaves: the scroll range changes
      // every frame, but the tab underneath is not laid out again.
      final insetStart =
          tester.getSize(find.byType(ProfileHeaderWidget)).height - statusBar;

      await tester.fling(
        find.byType(NestedScrollView),
        const Offset(0, -100),
        2500,
      );
      for (
        var ms = 0;
        ms < 1000 && scrollController.offset < insetStart + 5;
        ms++
      ) {
        await tester.pump(const Duration(milliseconds: 1));
      }
      final offsetAtLoad = scrollController.offset;
      expect(offsetAtLoad, greaterThan(insetStart));
      expect(offsetAtLoad, lessThan(insetStart + statusBar));
      expect(scrollController.position.isScrollingNotifier.value, isTrue);

      await tester.pumpWidget(
        buildSubject(
          isOwnProfile: false,
          videos: videos(30),
          scrollController: scrollController,
        ),
        duration: const Duration(milliseconds: 1),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(scrollController.offset, greaterThan(offsetAtLoad));
      expect(find.byType(ProfileVideosGridSkeleton), findsNothing);
      expect(find.byType(ProfileMasonryGrid), findsOneWidget);
    });
  });
}

/// Shows a fixed list of badges, as if every source had answered.
class _FixedBadges extends ProfileAcceptedBadgesNotifier {
  _FixedBadges(this.badges) : super('');

  final List<ProfileBadgeViewData> badges;

  @override
  Stream<List<ProfileBadgeViewData>> build() => Stream.value(badges);
}
