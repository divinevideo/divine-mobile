import 'dart:async';
import 'dart:ui' show SemanticsAction;

import 'package:bloc_test/bloc_test.dart';
import 'package:db_client/db_client.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model;
import 'package:nostr_sdk/event.dart';
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/config/official_accounts.dart' show kHqPubkeyHex;
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/creator_delete_enforcement_providers.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/repositories/creator_delete_enforcement_repository.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/screens/video_metadata/video_metadata_edit_screen.dart';
import 'package:openvine/services/content_deletion_service.dart';
import 'package:openvine/services/video_publish/video_publish_service.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/filtered_feed_notice.dart';
import 'package:openvine/widgets/profile/profile_masonry_grid.dart';
import 'package:openvine/widgets/profile/profile_series_shelf.dart';
import 'package:openvine/widgets/profile/profile_tab_empty_state.dart';
import 'package:openvine/widgets/profile/profile_tab_thumbnail.dart';
import 'package:openvine/widgets/profile/profile_videos_grid.dart';
import 'package:openvine/widgets/profile/profile_videos_grid_skeleton.dart';
import 'package:openvine/widgets/profile/profile_videos_load_failed.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:videos_repository/videos_repository.dart' show FeedHiddenReason;

import '../../helpers/go_router.dart';
import '../../helpers/semantics_nodes.dart';
import '../../helpers/test_provider_overrides.dart';

class _ObservedVideo extends model.VideoEvent {
  _ObservedVideo(this.onRead, DateTime now)
    : super(
        id: 'a' * 64,
        pubkey: _ownPubkey,
        createdAt: now.millisecondsSinceEpoch ~/ 1000,
        content: '',
        timestamp: now,
        title: 'Test Draft',
      );

  final VoidCallback onRead;

  @override
  int get createdAt {
    onRead();
    return super.createdAt;
  }
}

class _MockBackgroundPublishBloc
    extends MockBloc<BackgroundPublishEvent, BackgroundPublishState>
    implements BackgroundPublishBloc {}

class _MockDmRepository extends Mock implements DmRepository {}

class _MockContentDeletionService extends Mock
    implements ContentDeletionService {}

class _MockEnforcementRepository extends Mock
    implements CreatorDeleteEnforcementRepository {}

class _MockProfileFeedCubit extends MockBloc<ProfileFeedEvent, ProfileFeedState>
    implements ProfileFeedCubit {}

ProfileFeedCubit _stubbedProfileFeedCubit({
  ProfileFeedState state = const ProfileFeedState(
    status: ProfileFeedStatus.ready,
  ),
}) {
  final cubit = _MockProfileFeedCubit();
  whenListen(
    cubit,
    const Stream<ProfileFeedState>.empty(),
    initialState: state,
  );
  return cubit;
}

const _ownPubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _otherPubkey =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

DivineVideoDraft _createTestDraft({
  String title = 'Test Draft',
  model.AspectRatio? aspectRatio = model.AspectRatio.vertical,
}) {
  return DivineVideoDraft.create(
    clips: [
      if (aspectRatio != null)
        DivineVideoClip(
          id: 'clip-1',
          video: EditorVideo.file('/path/to/video.mp4'),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime(2025, 12, 13),
          targetAspectRatio: aspectRatio,
          originalAspectRatio: aspectRatio.value,
        ),
    ],
    title: title,
    description: 'Test description',
    hashtags: {},
    selectedApproach: 'camera',
  );
}

/// The grid tile numbered [number] (1-based), found by its semantic label
/// resolved from l10n so a copy change cannot silently break these tests.
Finder _thumbnail(int number) => find.bySemanticsLabel(
  lookupAppLocalizations(const Locale('en')).profileVideoThumbnailLabel(number),
);

/// Overrides that leave the series shelf out of the grid. It reads series
/// from relays, so these tests cover the grid alone and
/// profile_series_shelf_test.dart covers the shelf.
final List<Override> _withoutSeriesShelf = [
  isFeatureEnabledProvider(FeatureFlag.seriesPlayer).overrideWithValue(false),
];

/// The kind-5 a successful delete carries, handed on to enforcement.
final _deletionEvent = Event.fromJson({
  'id': 'delete-event-id',
  'pubkey': _ownPubkey,
  'created_at': 1757385263,
  'kind': 5,
  'tags': <List<String>>[],
  'content': '',
  'sig': '12' * 64,
});

List<model.VideoEvent> _createTestVideos({
  required String pubkey,
  int count = 2,
  bool addressable = false,
}) {
  final now = DateTime.now();
  final nowUnix = now.millisecondsSinceEpoch ~/ 1000;
  return List.generate(
    count,
    (i) => model.VideoEvent(
      id: 'video-$i',
      pubkey: pubkey,
      createdAt: nowUnix - i,
      content: 'Video $i',
      timestamp: now.subtract(Duration(seconds: i)),
      title: 'Video $i',
      videoUrl: 'https://example.com/v$i.mp4',
      thumbnailUrl: 'https://example.com/thumb$i.jpg',
      addressableDTag: addressable ? 'd-$i' : null,
    ),
  );
}

void main() {
  group(ProfileVideosGrid, () {
    late MockAuthService mockAuth;
    late _MockBackgroundPublishBloc mockBloc;
    late _MockDmRepository mockDmRepository;

    setUpAll(() {
      registerFallbackValue(const ProfileFeedStarted());
    });

    setUp(() {
      mockAuth = createMockAuthService();
      mockBloc = _MockBackgroundPublishBloc();
      mockDmRepository = _MockDmRepository();
      when(() => mockBloc.state).thenReturn(const BackgroundPublishState());
      debugProfileVideosGridBuildCount = 0;
    });

    Widget buildSubject({
      required String userIdHex,
      List<model.VideoEvent> videos = const [],
      List<PrivateVideo> hiddenVideos = const [],
      bool isLoading = false,
      List<PendingCollaboratorInviteGroup> pendingInviteGroups = const [],
      Stream<List<PendingCollaboratorInviteGroup>>? pendingInviteGroupsStream,
      Locale? locale,
      List<Override> additionalOverrides = const [],
      ProfileFeedCubit? profileFeedCubit,
    }) {
      profileFeedCubit ??= _stubbedProfileFeedCubit();
      return testProviderScope(
        additionalOverrides: [
          ..._withoutSeriesShelf,
          ...additionalOverrides,
          collaboratorInviteRecoveryRepositoryProvider.overrideWithValue(
            mockDmRepository,
          ),
          pendingCollaboratorInviteGroupsProvider.overrideWith(
            (ref) =>
                pendingInviteGroupsStream ?? Stream.value(pendingInviteGroups),
          ),
        ],
        mockAuthService: mockAuth,
        child: BlocProvider<BackgroundPublishBloc>.value(
          value: mockBloc,
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: BlocProvider<ProfileFeedCubit>.value(
                value: profileFeedCubit,
                child: ProfileVideosGrid(
                  videos: videos,
                  hiddenVideos: hiddenVideos,
                  userIdHex: userIdHex,
                  isLoading: isLoading,
                ),
              ),
            ),
          ),
        ),
      );
    }

    group('renders', () {
      testWidgets('empty state when no videos and not own profile', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.pumpWidget(buildSubject(userIdHex: _otherPubkey));

        expect(find.text(l10n.profileNoVideosTitle), findsOneWidget);
        expect(find.text(l10n.profileNoVideosOtherSubtitle), findsOneWidget);
      });

      testWidgets('empty state with own profile message when own profile', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.pumpWidget(buildSubject(userIdHex: _ownPubkey));

        expect(find.text(l10n.profileNoVideosTitle), findsOneWidget);
        expect(find.text(l10n.profileNoVideosOwnSubtitle), findsOneWidget);
      });

      testWidgets('explains why all own uploads are hidden', (tester) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        await tester.pumpWidget(
          buildSubject(
            userIdHex: _ownPubkey,
            profileFeedCubit: _stubbedProfileFeedCubit(
              state: const ProfileFeedState(
                status: ProfileFeedStatus.ready,
                hiddenReasons: {FeedHiddenReason.camera},
              ),
            ),
          ),
        );

        final notice = tester.widget<FilteredFeedNotice>(
          find.byType(FilteredFeedNotice),
        );
        expect(notice.reasons, {FeedHiddenReason.camera});
        expect(
          find.text(
            lookupAppLocalizations(const Locale('en')).feedHiddenCamera,
          ),
          findsOneWidget,
        );
        expect(find.byType(ProfileTabEmptyState), findsNothing);
      });

      testWidgets('offers the next page again when it failed behind hidden '
          'videos', (tester) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final l10n = lookupAppLocalizations(const Locale('en'));
        final cubit = _stubbedProfileFeedCubit(
          state: const ProfileFeedState(
            status: ProfileFeedStatus.ready,
            hiddenReasons: {FeedHiddenReason.camera},
            hasMoreContent: true,
            hasLoadMoreError: true,
          ),
        );
        await tester.pumpWidget(
          buildSubject(userIdHex: _otherPubkey, profileFeedCubit: cubit),
        );

        expect(find.byType(FilteredFeedNotice), findsNothing);
        expect(
          find.text(l10n.profileVideosLoadFailedOtherTitle),
          findsOneWidget,
        );

        // Opening the tab asks for a page by itself.
        clearInteractions(cubit);
        await tester.tap(find.text(l10n.profileVideosLoadFailedRetry));
        verify(
          () => cubit.add(const ProfileFeedLoadMoreRequested()),
        ).called(1);
      });

      testWidgets('skeleton grid when isLoading is true and no videos', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

        await tester.pumpWidget(
          buildSubject(userIdHex: _ownPubkey, isLoading: true),
        );

        expect(find.byType(ProfileVideosGridSkeleton), findsOneWidget);
      });

      testWidgets('shows both thumbnails when one video carries a warning', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final videos = _createTestVideos(pubkey: _otherPubkey);
        await tester.pumpWidget(
          buildSubject(
            userIdHex: _otherPubkey,
            videos: [
              videos.first.copyWith(warnLabels: ['violence']),
              videos.last,
            ],
          ),
        );
        expect(find.byType(ProfileTabThumbnail), findsNWidgets(2));
      });

      testWidgets('video grid when videos are provided', (tester) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final videos = _createTestVideos(pubkey: _otherPubkey);

        await tester.pumpWidget(
          buildSubject(userIdHex: _otherPubkey, videos: videos),
        );

        expect(find.byType(ProfileMasonryGrid), findsOneWidget);
      });

      testWidgets('reveals video thumbnails with a short fade', (tester) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

        await tester.pumpWidget(
          buildSubject(
            userIdHex: _otherPubkey,
            videos: _createTestVideos(pubkey: _otherPubkey, count: 1),
          ),
        );

        final image = tester.widget<PassiveAuthThumbnailImage>(
          find.descendant(
            of: find.byType(ProfileTabThumbnail),
            matching: find.byType(PassiveAuthThumbnailImage),
          ),
        );
        expect(image.fadeInDuration, const Duration(milliseconds: 120));
        expect(image.fadeOutDuration, const Duration(milliseconds: 1000));
      });

      testWidgets('sizes each tile from its video dimensions', (tester) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final videos = _createTestVideos(pubkey: _otherPubkey);

        await tester.pumpWidget(
          buildSubject(
            userIdHex: _otherPubkey,
            videos: [
              videos[0].copyWith(dimensions: '480x480'),
              videos[1].copyWith(dimensions: '1080x1920'),
            ],
          ),
        );

        final tiles = find.byType(ProfileTabThumbnail);
        final square = tester.getSize(tiles.at(0));
        final vertical = tester.getSize(tiles.at(1));
        expect(square.height, moreOrLessEquals(square.width));
        expect(vertical.height, moreOrLessEquals(vertical.width * 3 / 2));
      });

      testWidgets('a long HQ tile opens alone with profile attribution', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final video = _createTestVideos(pubkey: kHqPubkeyHex).first.copyWith(
          id: 'a' * 64,
          duration: 136,
        );
        final router = MockGoRouter();
        when(() => router.push<void>(any(), extra: any(named: 'extra')))
            .thenAnswer((_) async {});
        await tester.pumpWidget(
          MockGoRouterProvider(
            goRouter: router,
            child: buildSubject(userIdHex: kHqPubkeyHex, videos: [video]),
          ),
        );
        await tester.tap(_thumbnail(1));
        await tester.pump();
        final extra =
            verify(
                  () => router.push<void>(
                    '${RoutePaths.pooledFullscreenVideoFeed}?video=${video.id}',
                    extra: captureAny(named: 'extra'),
                  ),
                ).captured.single
                as PooledFullscreenVideoFeedArgs;
        expect(extra.trafficSource, ViewTrafficSource.profile);
        expect(extra.tileOrigin?.videoId, video.id);
        expect(extra.initialIndex, 0);
        expect(extra.feedRepository, isA<StaticFeedRepository>());
        expect((extra.source as SingleVideoViewSource).video, same(video));
      });

      testWidgets(
        'tapping a published tile passes seed videos and tapped identity',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final videos = _createTestVideos(pubkey: _ownPubkey, count: 4);
          Object? capturedExtra;
          final profileFeedCubit = _stubbedProfileFeedCubit();
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => testProviderScope(
                  additionalOverrides: _withoutSeriesShelf,
                  mockAuthService: mockAuth,
                  child: BlocProvider<BackgroundPublishBloc>.value(
                    value: mockBloc,
                    child: Scaffold(
                      body: BlocProvider<ProfileFeedCubit>.value(
                        value: profileFeedCubit,
                        child: ProfileVideosGrid(
                          videos: videos,
                          userIdHex: _ownPubkey,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: PooledFullscreenVideoFeedScreen.path,
                builder: (context, state) {
                  capturedExtra = state.extra;
                  return const SizedBox.shrink();
                },
              ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          );

          await tester.tap(_thumbnail(3));
          await tester.pumpAndSettle();

          final args = capturedExtra as ProfilePooledFullscreenVideoFeedArgs?;
          expect(args, isNotNull);
          expect(args!.initialIndex, 2);
          expect(args.initialVideoId, videos[2].id);
          expect(args.initialStableId, videos[2].stableId);
          expect(args.seedVideos, videos);
          // The player grows out of the tapped tile.
          expect(args.tileOrigin?.videoId, videos[2].id);
        },
      );

      testWidgets(
        'reloads pins after returning from unavailable-pin recovery',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final videos = _createTestVideos(pubkey: _ownPubkey);
          final profileFeedCubit = _stubbedProfileFeedCubit(
            state: const ProfileFeedState(
              status: ProfileFeedStatus.ready,
              unavailablePinnedCoordinates: ['34236:$_ownPubkey:gone'],
            ),
          );
          when(() => profileFeedCubit.isClosed).thenReturn(false);
          String? recoveryLocation;
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => testProviderScope(
                  additionalOverrides: _withoutSeriesShelf,
                  mockAuthService: mockAuth,
                  child: BlocProvider<BackgroundPublishBloc>.value(
                    value: mockBloc,
                    child: Scaffold(
                      body: BlocProvider<ProfileFeedCubit>.value(
                        value: profileFeedCubit,
                        child: ProfileVideosGrid(
                          videos: videos,
                          userIdHex: _ownPubkey,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: RoutePaths.profileUnavailablePins,
                builder: (context, state) {
                  recoveryLocation = state.uri.path;
                  return const SizedBox.shrink();
                },
              ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          );

          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(find.text(l10n.profilePinReviewUnavailable));
          await tester.pumpAndSettle();

          expect(
            recoveryLocation,
            RoutePaths.profileUnavailablePinsForNpub(_ownPubkey),
          );
          verifyNever(
            () => profileFeedCubit.add(const ProfileFeedPinsReloadRequested()),
          );

          router.pop();
          await tester.pumpAndSettle();

          verify(
            () => profileFeedCubit.add(const ProfileFeedPinsReloadRequested()),
          ).called(1);
        },
      );

      testWidgets(
        'active upload placeholder does not offset published tap target',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final draft = _createTestDraft();
          when(() => mockBloc.state).thenReturn(
            BackgroundPublishState(
              uploads: [
                BackgroundUpload(draft: draft, result: null, progress: 0.5),
              ],
            ),
          );

          final videos = _createTestVideos(pubkey: _ownPubkey, count: 4);
          Object? capturedExtra;
          final profileFeedCubit = _stubbedProfileFeedCubit();
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => testProviderScope(
                  additionalOverrides: _withoutSeriesShelf,
                  mockAuthService: mockAuth,
                  child: BlocProvider<BackgroundPublishBloc>.value(
                    value: mockBloc,
                    child: Scaffold(
                      body: BlocProvider<ProfileFeedCubit>.value(
                        value: profileFeedCubit,
                        child: ProfileVideosGrid(
                          videos: videos,
                          userIdHex: _ownPubkey,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: PooledFullscreenVideoFeedScreen.path,
                builder: (context, state) {
                  capturedExtra = state.extra;
                  return const SizedBox.shrink();
                },
              ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          );

          expect(find.byType(PartialCircleSpinner), findsOneWidget);
          await tester.tap(_thumbnail(3));
          await tester.pumpAndSettle();

          final args = capturedExtra as ProfilePooledFullscreenVideoFeedArgs?;
          expect(args, isNotNull);
          expect(args!.initialIndex, 1);
          expect(args.initialVideoId, videos[1].id);
          expect(args.initialStableId, videos[1].stableId);
          expect(args.seedVideos, videos);
        },
      );

      testWidgets(
        'long-pressing an own video tile shows edit and delete actions',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final videos = _createTestVideos(pubkey: _ownPubkey);
          final l10n = lookupAppLocalizations(const Locale('en'));

          await tester.pumpWidget(
            buildSubject(userIdHex: _ownPubkey, videos: videos),
          );

          await tester.longPress(_thumbnail(1));
          await tester.pumpAndSettle();

          expect(find.text(l10n.videoGridEditVideo), findsOneWidget);
          expect(find.text(l10n.videoGridDeleteVideo), findsOneWidget);
        },
      );

      testWidgets(
        'long-pressing a non-owned tile on own profile shows no actions',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final videos = _createTestVideos(pubkey: _otherPubkey);
          final l10n = lookupAppLocalizations(const Locale('en'));
          final profileFeedCubit = _stubbedProfileFeedCubit();
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => testProviderScope(
                  additionalOverrides: _withoutSeriesShelf,
                  mockAuthService: mockAuth,
                  child: BlocProvider<BackgroundPublishBloc>.value(
                    value: mockBloc,
                    child: Scaffold(
                      body: BlocProvider<ProfileFeedCubit>.value(
                        value: profileFeedCubit,
                        child: ProfileVideosGrid(
                          videos: videos,
                          userIdHex: _ownPubkey,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: PooledFullscreenVideoFeedScreen.path,
                builder: (context, state) => const SizedBox.shrink(),
              ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          );

          await tester.longPress(_thumbnail(1));
          await tester.pumpAndSettle();

          expect(find.text(l10n.videoGridEditVideo), findsNothing);
          expect(find.text(l10n.videoGridDeleteVideo), findsNothing);
        },
      );

      testWidgets('own video tile exposes long-press semantics', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final videos = _createTestVideos(pubkey: _ownPubkey);
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          buildSubject(userIdHex: _ownPubkey, videos: videos),
        );

        final node = tester.getSemantics(_thumbnail(1));
        expect(
          node.getSemanticsData().hasAction(SemanticsAction.longPress),
          isTrue,
        );

        handle.dispose();
      });

      testWidgets('labels the owner long-press action with the options hint', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final l10n = lookupAppLocalizations(const Locale('en'));
        final handle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            buildSubject(
              userIdHex: _ownPubkey,
              videos: _createTestVideos(pubkey: _ownPubkey),
            ),
          );

          expect(
            tester.getSemantics(_thumbnail(1)),
            isSemantics(onLongPressHint: l10n.videoGridOptionsTitle),
            reason:
                'Without a hint, assistive tech announces that a long-press '
                'exists but cannot say what it does.',
          );
        } finally {
          handle.dispose();
        }
      });

      testWidgets(
        'lets a screen reader open an own tile from its labelled node',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final handle = tester.ensureSemantics();
          try {
            await tester.pumpWidget(
              buildSubject(
                userIdHex: _ownPubkey,
                videos: _createTestVideos(pubkey: _ownPubkey),
              ),
            );

            final node = tester.getSemantics(_thumbnail(1));
            expect(
              node.getSemanticsData().hasAction(SemanticsAction.tap),
              isTrue,
              reason:
                  'The labelled button must open the video; a tap action on an '
                  'unlabelled twin node is announced as a second, nameless '
                  'control.',
            );
            expect(
              countSemanticsNodesWithAction(node, SemanticsAction.tap),
              equals(1),
            );
          } finally {
            handle.dispose();
          }
        },
      );

      testWidgets(
        "does not advertise a long-press action on another user's video",
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final handle = tester.ensureSemantics();
          try {
            await tester.pumpWidget(
              buildSubject(
                userIdHex: _otherPubkey,
                videos: _createTestVideos(pubkey: _otherPubkey),
              ),
            );

            expect(
              tester
                  .getSemantics(_thumbnail(1))
                  .getSemanticsData()
                  .hasAction(SemanticsAction.longPress),
              isFalse,
              reason:
                  'Advertising a long-press on a video the viewer does not '
                  'own invites assistive-tech users to perform an action that '
                  'silently does nothing.',
            );
          } finally {
            handle.dispose();
          }
        },
      );

      testWidgets(
        "long-pressing a tile on another user's profile shows no actions",
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final videos = _createTestVideos(pubkey: _otherPubkey);
          final l10n = lookupAppLocalizations(const Locale('en'));
          final profileFeedCubit = _stubbedProfileFeedCubit();
          // Without a long-press handler the gesture falls through to the
          // tap navigation, so the harness needs the fullscreen route.
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => testProviderScope(
                  additionalOverrides: _withoutSeriesShelf,
                  mockAuthService: mockAuth,
                  child: BlocProvider<BackgroundPublishBloc>.value(
                    value: mockBloc,
                    child: Scaffold(
                      body: BlocProvider<ProfileFeedCubit>.value(
                        value: profileFeedCubit,
                        child: ProfileVideosGrid(
                          videos: videos,
                          userIdHex: _otherPubkey,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: PooledFullscreenVideoFeedScreen.path,
                builder: (context, state) => const SizedBox.shrink(),
              ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          );

          await tester.longPress(_thumbnail(1));
          await tester.pumpAndSettle();

          expect(find.text(l10n.videoGridEditVideo), findsNothing);
          expect(find.text(l10n.videoGridDeleteVideo), findsNothing);
        },
      );

      testWidgets(
        'tapping Edit Video in the actions sheet opens the metadata editor',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final videos = _createTestVideos(pubkey: _ownPubkey);
          final l10n = lookupAppLocalizations(const Locale('en'));
          String? capturedVideoId;
          final profileFeedCubit = _stubbedProfileFeedCubit();
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => testProviderScope(
                  additionalOverrides: _withoutSeriesShelf,
                  mockAuthService: mockAuth,
                  child: BlocProvider<BackgroundPublishBloc>.value(
                    value: mockBloc,
                    child: Scaffold(
                      body: BlocProvider<ProfileFeedCubit>.value(
                        value: profileFeedCubit,
                        child: ProfileVideosGrid(
                          videos: videos,
                          userIdHex: _ownPubkey,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: '${VideoMetadataEditScreen.path}/:videoId',
                builder: (context, state) {
                  capturedVideoId = state.pathParameters['videoId'];
                  return const SizedBox.shrink();
                },
              ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          );

          await tester.longPress(_thumbnail(1));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.videoGridEditVideo));
          await tester.pumpAndSettle();

          expect(capturedVideoId, videos[0].id);
        },
      );

      testWidgets(
        'tapping Delete Video in the actions sheet asks for confirmation',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final videos = _createTestVideos(pubkey: _ownPubkey);
          final l10n = lookupAppLocalizations(const Locale('en'));

          await tester.pumpWidget(
            buildSubject(userIdHex: _ownPubkey, videos: videos),
          );

          await tester.longPress(_thumbnail(1));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.videoGridDeleteVideo));
          await tester.pumpAndSettle();

          expect(find.text(l10n.shareMenuDeleteConfirmation), findsOneWidget);

          await tester.tap(find.text(l10n.shareMenuCancel));
          await tester.pumpAndSettle();

          expect(find.text(l10n.shareMenuDeleteConfirmation), findsNothing);
        },
      );

      testWidgets(
        'the sheet closes on Delete, and reopens with every entry disabled '
        'while that delete is still pending',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final videos = _createTestVideos(pubkey: _ownPubkey);
          final l10n = lookupAppLocalizations(const Locale('en'));
          final deletionService = _MockContentDeletionService();
          final enforcementRepository = _MockEnforcementRepository();
          final relayCompleter = Completer<DeleteResult>();
          when(
            () => deletionService.quickDelete(
              video: videos.first,
              reason: DeleteReason.personalChoice,
            ),
          ).thenAnswer((_) => relayCompleter.future);

          await tester.pumpWidget(
            buildSubject(
              userIdHex: _ownPubkey,
              videos: videos,
              additionalOverrides: [
                contentDeletionServiceProvider.overrideWith(
                  (ref) async => deletionService,
                ),
                creatorDeleteEnforcementRepositoryProvider.overrideWithValue(
                  enforcementRepository,
                ),
              ],
            ),
          );
          await tester.longPress(_thumbnail(1));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.videoGridDeleteVideo));
          await tester.pumpAndSettle();
          // The sheet is gone; the confirmation sits over the grid.
          expect(find.text(l10n.videoGridEditVideo), findsNothing);
          await tester.tap(find.text(l10n.shareMenuDelete));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          await tester.longPress(_thumbnail(1));
          await tester.pumpAndSettle();
          ListTile tileFor(String label) => tester.widget<ListTile>(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(ListTile),
            ),
          );
          expect(tileFor(l10n.videoGridEditVideo).enabled, isFalse);
          expect(tileFor(l10n.videoGridDeleteVideo).enabled, isFalse);
          await tester.tap(find.text(l10n.videoGridDeleteVideo));
          await tester.pumpAndSettle();
          expect(find.text(l10n.shareMenuDeleteConfirmation), findsNothing);

          relayCompleter.complete(
            DeleteResult.failure('rejected', DeleteFailureKind.relayRejected),
          );
          await tester.pumpAndSettle();
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();
          await tester.longPress(_thumbnail(1));
          await tester.pumpAndSettle();
          expect(tileFor(l10n.videoGridEditVideo).enabled, isTrue);
          expect(tileFor(l10n.videoGridDeleteVideo).enabled, isTrue);

          verify(
            () => deletionService.quickDelete(
              video: videos.first,
              reason: DeleteReason.personalChoice,
            ),
          ).called(1);
        },
      );

      testWidgets('shows persistent pending invite banner on own profile', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final videos = _createTestVideos(pubkey: _ownPubkey);
        final l10n = lookupAppLocalizations(const Locale('en'));
        final pendingInviteGroups = [
          PendingCollaboratorInviteGroup(
            creatorPubkey: _ownPubkey,
            videoAddress: '34236:$_ownPubkey:video-1',
            title: 'Beach post',
            invites: [
              PendingCollaboratorInvite(
                rumorId: 'rumor-1',
                collaboratorPubkey: _otherPubkey,
                creatorPubkey: _ownPubkey,
                videoAddress: '34236:$_ownPubkey:video-1',
                recipientWrapStatus: OutgoingWrapStatus.failed,
                selfWrapStatus: OutgoingWrapStatus.failed,
                retryCount: 1,
                queuedAt: DateTime.utc(2026, 5, 22, 13),
              ),
            ],
          ),
        ];

        await tester.pumpWidget(
          buildSubject(
            userIdHex: _ownPubkey,
            videos: videos,
            pendingInviteGroups: pendingInviteGroups,
          ),
        );
        await tester.pump();

        expect(
          find.text(l10n.profileCollaboratorInvitePendingHeadline(1)),
          findsOneWidget,
        );
        expect(
          find.text(
            l10n.profileCollaboratorInvitePendingDetailWithTitle('Beach post'),
          ),
          findsOneWidget,
        );
        expect(
          find.text(l10n.profileCollaboratorInviteRetryAction),
          findsOneWidget,
        );
      });

      testWidgets('does not show pending invite banner on another profile', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final videos = _createTestVideos(pubkey: _otherPubkey);
        final l10n = lookupAppLocalizations(const Locale('en'));
        final pendingInviteGroups = [
          PendingCollaboratorInviteGroup(
            creatorPubkey: _ownPubkey,
            videoAddress: '34236:$_ownPubkey:video-1',
            invites: [
              PendingCollaboratorInvite(
                rumorId: 'rumor-1',
                collaboratorPubkey: _otherPubkey,
                creatorPubkey: _ownPubkey,
                videoAddress: '34236:$_ownPubkey:video-1',
                recipientWrapStatus: OutgoingWrapStatus.failed,
                selfWrapStatus: OutgoingWrapStatus.failed,
                retryCount: 1,
                queuedAt: DateTime.utc(2026, 5, 22, 13),
              ),
            ],
          ),
        ];

        await tester.pumpWidget(
          buildSubject(
            userIdHex: _otherPubkey,
            videos: videos,
            pendingInviteGroups: pendingInviteGroups,
          ),
        );
        await tester.pump();

        expect(
          find.text(l10n.profileCollaboratorInvitePendingHeadline(1)),
          findsNothing,
        );
      });

      testWidgets('pending invite banner copy is localized by locale', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final pendingInviteGroups = [
          PendingCollaboratorInviteGroup(
            creatorPubkey: _ownPubkey,
            videoAddress: '34236:$_ownPubkey:video-1',
            invites: [
              PendingCollaboratorInvite(
                rumorId: 'rumor-1',
                collaboratorPubkey: _otherPubkey,
                creatorPubkey: _ownPubkey,
                videoAddress: '34236:$_ownPubkey:video-1',
                recipientWrapStatus: OutgoingWrapStatus.failed,
                selfWrapStatus: OutgoingWrapStatus.failed,
                retryCount: 1,
                queuedAt: DateTime.utc(2026, 5, 22, 13),
              ),
            ],
          ),
        ];
        final en = lookupAppLocalizations(const Locale('en'));
        final de = lookupAppLocalizations(const Locale('de'));

        await tester.pumpWidget(
          buildSubject(
            userIdHex: _ownPubkey,
            videos: _createTestVideos(pubkey: _ownPubkey),
            pendingInviteGroups: pendingInviteGroups,
            locale: const Locale('de'),
          ),
        );
        await tester.pump();

        expect(
          find.text(de.profileCollaboratorInvitePendingHeadline(1)),
          findsOneWidget,
        );
        expect(
          Localizations.localeOf(
            tester.element(find.byType(ProfileVideosGrid)),
          ),
          const Locale('de'),
        );
        expect(de.localeName, isNot(equals(en.localeName)));
      });

      testWidgets('retry banner action uses queue-backed recovery', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        when(
          () => mockDmRepository.retryPendingCollaboratorInvites(any()),
        ).thenAnswer(
          (_) async => const CollaboratorInviteRetrySummary(
            attemptedCount: 1,
            successCount: 1,
            failureCount: 0,
          ),
        );
        final pendingInviteGroups = [
          PendingCollaboratorInviteGroup(
            creatorPubkey: _ownPubkey,
            videoAddress: '34236:$_ownPubkey:video-1',
            invites: [
              PendingCollaboratorInvite(
                rumorId: 'rumor-1',
                collaboratorPubkey: _otherPubkey,
                creatorPubkey: _ownPubkey,
                videoAddress: '34236:$_ownPubkey:video-1',
                recipientWrapStatus: OutgoingWrapStatus.failed,
                selfWrapStatus: OutgoingWrapStatus.failed,
                retryCount: 1,
                queuedAt: DateTime.utc(2026, 5, 22, 13),
              ),
            ],
          ),
        ];

        await tester.pumpWidget(
          buildSubject(
            userIdHex: _ownPubkey,
            videos: _createTestVideos(pubkey: _ownPubkey),
            pendingInviteGroups: pendingInviteGroups,
          ),
        );
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.profileCollaboratorInviteRetryAction));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        verify(
          () => mockDmRepository.retryPendingCollaboratorInvites(
            any(
              that: predicate<Iterable<PendingCollaboratorInvite>>(
                (invites) =>
                    invites.length == 1 &&
                    invites.single.rumorId == 'rumor-1' &&
                    invites.single.collaboratorPubkey == _otherPubkey,
              ),
            ),
          ),
        ).called(1);
        expect(
          find.text(l10n.profileCollaboratorInviteRetryResult(0)),
          findsOneWidget,
        );
      });

      testWidgets('retry banner surfaces a blocked message when a '
          'collaborator cannot receive invites', (tester) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        when(
          () => mockDmRepository.retryPendingCollaboratorInvites(any()),
        ).thenAnswer(
          (_) async => const CollaboratorInviteRetrySummary(
            attemptedCount: 1,
            successCount: 0,
            failureCount: 0,
            blockedCount: 1,
          ),
        );
        final pendingInviteGroups = [
          PendingCollaboratorInviteGroup(
            creatorPubkey: _ownPubkey,
            videoAddress: '34236:$_ownPubkey:video-1',
            invites: [
              PendingCollaboratorInvite(
                rumorId: 'rumor-1',
                collaboratorPubkey: _otherPubkey,
                creatorPubkey: _ownPubkey,
                videoAddress: '34236:$_ownPubkey:video-1',
                recipientWrapStatus: OutgoingWrapStatus.failed,
                selfWrapStatus: OutgoingWrapStatus.failed,
                retryCount: 1,
                queuedAt: DateTime.utc(2026, 5, 22, 13),
              ),
            ],
          ),
        ];

        await tester.pumpWidget(
          buildSubject(
            userIdHex: _ownPubkey,
            videos: _createTestVideos(pubkey: _ownPubkey),
            pendingInviteGroups: pendingInviteGroups,
          ),
        );
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.profileCollaboratorInviteRetryAction));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          find.text(l10n.profileCollaboratorInviteBlockedResult(1)),
          findsOneWidget,
        );
        // A blocked-only batch must not read as "all invites sent".
        expect(
          find.text(l10n.profileCollaboratorInviteRetryResult(0)),
          findsNothing,
        );
      });

      testWidgets('an in-flight retry stays on its own banner when another '
          'invite group clears', (tester) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final retryResult = Completer<CollaboratorInviteRetrySummary>();
        when(
          () => mockDmRepository.retryPendingCollaboratorInvites(any()),
        ).thenAnswer((_) => retryResult.future);
        final groups = StreamController<List<PendingCollaboratorInviteGroup>>();
        addTearDown(groups.close);
        PendingCollaboratorInviteGroup inviteGroup(String dTag, String title) {
          final address = '34236:$_ownPubkey:$dTag';
          return PendingCollaboratorInviteGroup(
            creatorPubkey: _ownPubkey,
            videoAddress: address,
            title: title,
            invites: [
              PendingCollaboratorInvite(
                rumorId: 'rumor-$dTag',
                collaboratorPubkey: _otherPubkey,
                creatorPubkey: _ownPubkey,
                videoAddress: address,
                recipientWrapStatus: OutgoingWrapStatus.failed,
                selfWrapStatus: OutgoingWrapStatus.failed,
                retryCount: 1,
                queuedAt: DateTime.utc(2026, 5, 22, 13),
              ),
            ],
          );
        }

        final beach = inviteGroup('video-1', 'Beach post');
        final park = inviteGroup('video-2', 'Park post');
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.pumpWidget(
          buildSubject(
            userIdHex: _ownPubkey,
            videos: _createTestVideos(pubkey: _ownPubkey),
            pendingInviteGroupsStream: groups.stream,
          ),
        );
        groups.add([beach, park]);
        await tester.pump();

        await tester.tap(
          find.text(l10n.profileCollaboratorInviteRetryAction).at(1),
        );
        await tester.pump();
        verify(
          () => mockDmRepository.retryPendingCollaboratorInvites(
            any(
              that: predicate<Iterable<PendingCollaboratorInvite>>(
                (invites) => invites.single.rumorId == 'rumor-video-2',
              ),
            ),
          ),
        ).called(1);

        groups.add([park]);
        await tester.pump();

        expect(
          find.text(
            l10n.profileCollaboratorInvitePendingDetailWithTitle('Park post'),
          ),
          findsOneWidget,
        );
        expect(
          find.text(l10n.profileCollaboratorInviteRetryingAction),
          findsOneWidget,
        );
        expect(
          find.text(l10n.profileCollaboratorInviteRetryAction),
          findsNothing,
        );

        retryResult.complete(
          const CollaboratorInviteRetrySummary(
            attemptedCount: 1,
            successCount: 1,
            failureCount: 0,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          find.text(l10n.profileCollaboratorInviteRetryResult(0)),
          findsOneWidget,
        );
      });
    });

    group('series shelf', () {
      /// The creator's series shelf inside [state], for the profile shown.
      ///
      /// With the series flag off in tests the shelf draws nothing, so its
      /// sliver has no height and counts as offstage.
      Finder shelfIn(Finder state) => find.descendant(
        of: state,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is ProfileSeriesShelf &&
              widget.creatorPubkey == _otherPubkey,
          skipOffstage: false,
        ),
        skipOffstage: false,
      );

      testWidgets('shows the shelf with the empty state', (tester) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

        await tester.pumpWidget(buildSubject(userIdHex: _otherPubkey));

        expect(shelfIn(find.byType(ProfileTabEmptyState)), findsOneWidget);
      });

      testWidgets('shows the shelf with the failed state', (tester) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

        await tester.pumpWidget(
          buildSubject(
            userIdHex: _otherPubkey,
            profileFeedCubit: _stubbedProfileFeedCubit(
              state: const ProfileFeedState(status: ProfileFeedStatus.failure),
            ),
          ),
        );

        expect(shelfIn(find.byType(ProfileVideosLoadFailed)), findsOneWidget);
      });

      testWidgets('shows the shelf above the videos', (tester) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

        await tester.pumpWidget(
          buildSubject(
            userIdHex: _otherPubkey,
            videos: _createTestVideos(pubkey: _otherPubkey),
          ),
        );

        expect(shelfIn(find.byType(CustomScrollView)), findsOneWidget);
      });
    });

    group('hidden videos', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final lock = find.byWidgetPredicate(
        (widget) =>
            widget is DivineIcon && widget.icon == DivineIconName.lockSimple,
      );

      PrivateVideo hiddenVideo() {
        final posted = DateTime.now().subtract(const Duration(days: 1));
        return PrivateVideo(
          video: model.VideoEvent(
            id: 'hidden',
            pubkey: _ownPubkey,
            createdAt: posted.millisecondsSinceEpoch ~/ 1000,
            content: '',
            timestamp: posted,
            vineId: 'hidden',
            addressableDTag: 'hidden',
          ),
          hiddenAt: DateTime.now(),
        );
      }

      setUp(
        () => when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey),
      );

      testWidgets('carry a lock and say that they are private', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            userIdHex: _ownPubkey,
            videos: _createTestVideos(pubkey: _ownPubkey, count: 1),
            hiddenVideos: [hiddenVideo()],
          ),
        );

        expect(lock, findsOneWidget);
        expect(
          find.ancestor(of: lock, matching: _thumbnail(2)),
          findsOneWidget,
        );
        expect(
          tester.getSemantics(_thumbnail(2)).value,
          equals(l10n.profilePrivateLabel),
        );
        expect(tester.getSemantics(_thumbnail(1)).value, isEmpty);
      });

      testWidgets('replace the empty state of a profile without others', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(userIdHex: _ownPubkey, hiddenVideos: [hiddenVideo()]),
        );

        expect(lock, findsOneWidget);
        expect(find.byType(ProfileTabEmptyState), findsNothing);
      });

      testWidgets('leave a feed that failed looking failed', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            userIdHex: _ownPubkey,
            hiddenVideos: [hiddenVideo()],
            profileFeedCubit: _stubbedProfileFeedCubit(
              state: const ProfileFeedState(status: ProfileFeedStatus.failure),
            ),
          ),
        );

        expect(find.byType(ProfileVideosLoadFailed), findsOneWidget);
      });

      testWidgets('are not reported as pins that are gone', (tester) async {
        final hidden = hiddenVideo();
        final coordinate = hidden.video.divineAddress!;
        await tester.pumpWidget(
          buildSubject(
            userIdHex: _ownPubkey,
            videos: _createTestVideos(pubkey: _ownPubkey, count: 1),
            hiddenVideos: [hidden],
            profileFeedCubit: _stubbedProfileFeedCubit(
              state: ProfileFeedState(
                status: ProfileFeedStatus.ready,
                pinnedCoordinates: [coordinate],
                unavailablePinnedCoordinates: [coordinate],
              ),
            ),
          ),
        );

        expect(find.text(l10n.profilePinReviewUnavailable), findsNothing);
        expect(
          tester.getSemantics(_thumbnail(1)).value,
          equals(
            '${l10n.profileVideoPinnedValue}, ${l10n.profilePrivateLabel}',
          ),
        );
      });

      for (final (gesture, act) in [
        ('tap', (WidgetTester tester) => tester.tap(_thumbnail(1))),
        (
          'long press',
          (WidgetTester tester) => tester.longPress(_thumbnail(1)),
        ),
      ]) {
        testWidgets('open on their own page on $gesture', (tester) async {
          final hidden = hiddenVideo();
          final goRouter = MockGoRouter();
          when(
            () => goRouter.push<void>(any(), extra: any(named: 'extra')),
          ).thenAnswer((_) async {});
          await tester.pumpWidget(
            MockGoRouterProvider(
              goRouter: goRouter,
              child: buildSubject(
                userIdHex: _ownPubkey,
                hiddenVideos: [hidden],
              ),
            ),
          );
          await act(tester);

          verify(
            () => goRouter.push<void>(
              RoutePaths.privateVideoFor('hidden'),
              extra: hidden,
            ),
          ).called(1);
        });
      }
    });

    group('pinned videos', () {
      testWidgets(
        'a pinned tile carries the pin badge and a pinned semantic value',
        (
          tester,
        ) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_otherPubkey);
          final videos = _createTestVideos(
            pubkey: _ownPubkey,
            addressable: true,
          );
          final l10n = lookupAppLocalizations(const Locale('en'));
          final cubit = _stubbedProfileFeedCubit(
            state: ProfileFeedState(
              status: ProfileFeedStatus.ready,
              pinnedCoordinates: [videos[1].addressableId!],
            ),
          );

          await tester.pumpWidget(
            buildSubject(
              userIdHex: _ownPubkey,
              videos: videos,
              profileFeedCubit: cubit,
            ),
          );

          final pinnedTile = _thumbnail(2);
          expect(
            tester.getSemantics(pinnedTile).value,
            l10n.profileVideoPinnedValue,
          );
          expect(tester.getSemantics(_thumbnail(1)).value, isEmpty);
          final badges = find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon && widget.icon == DivineIconName.pushPin,
          );
          expect(badges, findsOneWidget);
          expect(
            find.ancestor(of: badges, matching: pinnedTile),
            findsOneWidget,
          );
        },
      );

      testWidgets('Pin Video in the actions sheet dispatches a pin request', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final videos = _createTestVideos(
          pubkey: _ownPubkey,
          addressable: true,
        );
        final l10n = lookupAppLocalizations(const Locale('en'));
        final cubit = _stubbedProfileFeedCubit();

        await tester.pumpWidget(
          buildSubject(
            userIdHex: _ownPubkey,
            videos: videos,
            profileFeedCubit: cubit,
          ),
        );

        await tester.longPress(_thumbnail(1));
        await tester.pumpAndSettle();
        expect(find.text(l10n.videoGridPinVideo), findsOneWidget);

        await tester.tap(find.text(l10n.videoGridPinVideo));
        await tester.pumpAndSettle();

        verify(() => cubit.add(ProfileFeedPinRequested(videos[0]))).called(1);
        expect(find.text(l10n.videoGridPinVideo), findsNothing);
      });

      testWidgets(
        'a pinned video offers Unpin Video and dispatches an unpin request',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final videos = _createTestVideos(
            pubkey: _ownPubkey,
            addressable: true,
          );
          final l10n = lookupAppLocalizations(const Locale('en'));
          final cubit = _stubbedProfileFeedCubit(
            state: ProfileFeedState(
              status: ProfileFeedStatus.ready,
              pinnedCoordinates: [videos[0].addressableId!],
            ),
          );

          await tester.pumpWidget(
            buildSubject(
              userIdHex: _ownPubkey,
              videos: videos,
              profileFeedCubit: cubit,
            ),
          );

          await tester.longPress(_thumbnail(1));
          await tester.pumpAndSettle();
          expect(find.text(l10n.videoGridUnpinVideo), findsOneWidget);
          expect(find.text(l10n.videoGridPinVideo), findsNothing);

          await tester.tap(find.text(l10n.videoGridUnpinVideo));
          await tester.pumpAndSettle();

          verify(
            () => cubit.add(ProfileFeedUnpinRequested(videos[0])),
          ).called(1);
        },
      );

      testWidgets(
        'at the cap, Pin Video stays tappable and hands the decision to the '
        'cubit, which answers with the limit',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final videos = _createTestVideos(
            pubkey: _ownPubkey,
            count: ProfileFeedState.maxPinnedVideos + 1,
            addressable: true,
          );
          final l10n = lookupAppLocalizations(const Locale('en'));
          final cubit = _stubbedProfileFeedCubit(
            state: ProfileFeedState(
              status: ProfileFeedStatus.ready,
              pinnedCoordinates: [
                for (final video in videos.skip(1)) video.addressableId!,
              ],
            ),
          );

          await tester.pumpWidget(
            buildSubject(
              userIdHex: _ownPubkey,
              videos: videos,
              profileFeedCubit: cubit,
            ),
          );

          await tester.longPress(_thumbnail(1));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.videoGridPinVideo));
          await tester.pumpAndSettle();

          verify(
            () => cubit.add(ProfileFeedPinRequested(videos[0])),
          ).called(1);
        },
      );

      testWidgets('while a pin mutation is in flight the entry is disabled', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final videos = _createTestVideos(
          pubkey: _ownPubkey,
          addressable: true,
        );
        final l10n = lookupAppLocalizations(const Locale('en'));
        final cubit = _stubbedProfileFeedCubit(
          state: const ProfileFeedState(
            status: ProfileFeedStatus.ready,
            isPinMutationInFlight: true,
          ),
        );

        await tester.pumpWidget(
          buildSubject(
            userIdHex: _ownPubkey,
            videos: videos,
            profileFeedCubit: cubit,
          ),
        );

        await tester.longPress(_thumbnail(1));
        await tester.pumpAndSettle();

        final tile = tester.widget<ListTile>(
          find.ancestor(
            of: find.text(l10n.videoGridPinVideo),
            matching: find.byType(ListTile),
          ),
        );
        expect(tile.enabled, isFalse);
        await tester.tap(find.text(l10n.videoGridPinVideo));
        await tester.pumpAndSettle();
        verifyNever(() => cubit.add(any(that: isA<ProfileFeedPinRequested>())));
      });

      testWidgets('a legacy video without a d tag has no Pin entry', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final videos = _createTestVideos(pubkey: _ownPubkey);
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.pumpWidget(
          buildSubject(userIdHex: _ownPubkey, videos: videos),
        );

        await tester.longPress(_thumbnail(1));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoGridEditVideo), findsOneWidget);
        expect(find.text(l10n.videoGridPinVideo), findsNothing);
        expect(find.text(l10n.videoGridUnpinVideo), findsNothing);
      });

      testWidgets(
        'deleting a pinned video quietly unpins it once the delete succeeds',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final videos = _createTestVideos(
            pubkey: _ownPubkey,
            addressable: true,
          );
          final l10n = lookupAppLocalizations(const Locale('en'));
          final cubit = _stubbedProfileFeedCubit(
            state: ProfileFeedState(
              status: ProfileFeedStatus.ready,
              pinnedCoordinates: [videos[0].addressableId!],
            ),
          );
          final deletionService = _MockContentDeletionService();
          final enforcementRepository = _MockEnforcementRepository();
          when(
            () => deletionService.quickDelete(
              video: videos[0],
              reason: DeleteReason.personalChoice,
            ),
          ).thenAnswer(
            (_) async => DeleteResult.createSuccess(
              'delete-event-id',
              acceptance: DeleteAcceptance.everyRelay,
              deleteEvent: _deletionEvent,
            ),
          );
          when(
            () => enforcementRepository.enforce(
              'delete-event-id',
              deletionEvent: _deletionEvent,
            ),
          ).thenAnswer(
            (_) async => const CreatorDeleteEnforcementResult.confirmed(),
          );

          await tester.pumpWidget(
            buildSubject(
              userIdHex: _ownPubkey,
              videos: videos,
              profileFeedCubit: cubit,
              additionalOverrides: [
                contentDeletionServiceProvider.overrideWith(
                  (ref) async => deletionService,
                ),
                creatorDeleteEnforcementRepositoryProvider.overrideWithValue(
                  enforcementRepository,
                ),
              ],
            ),
          );
          await tester.longPress(_thumbnail(1));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.videoGridDeleteVideo));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.shareMenuDelete));
          await tester.pumpAndSettle();

          verify(
            () => cubit.add(const ProfileFeedRefreshRequested()),
          ).called(1);
          verify(
            () => cubit.add(ProfileFeedUnpinRequested(videos[0], quiet: true)),
          ).called(1);
        },
      );

      testWidgets('deleting an unpinned video leaves the pin list alone', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final videos = _createTestVideos(
          pubkey: _ownPubkey,
          addressable: true,
        );
        final l10n = lookupAppLocalizations(const Locale('en'));
        final cubit = _stubbedProfileFeedCubit(
          state: ProfileFeedState(
            status: ProfileFeedStatus.ready,
            pinnedCoordinates: [videos[1].addressableId!],
          ),
        );
        final deletionService = _MockContentDeletionService();
        final enforcementRepository = _MockEnforcementRepository();
        when(
          () => deletionService.quickDelete(
            video: videos[0],
            reason: DeleteReason.personalChoice,
          ),
        ).thenAnswer(
          (_) async => DeleteResult.createSuccess(
            'delete-event-id',
            acceptance: DeleteAcceptance.everyRelay,
            deleteEvent: _deletionEvent,
          ),
        );
        when(
          () => enforcementRepository.enforce(
            'delete-event-id',
            deletionEvent: _deletionEvent,
          ),
        ).thenAnswer(
          (_) async => const CreatorDeleteEnforcementResult.confirmed(),
        );

        await tester.pumpWidget(
          buildSubject(
            userIdHex: _ownPubkey,
            videos: videos,
            profileFeedCubit: cubit,
            additionalOverrides: [
              contentDeletionServiceProvider.overrideWith(
                (ref) async => deletionService,
              ),
              creatorDeleteEnforcementRepositoryProvider.overrideWithValue(
                enforcementRepository,
              ),
            ],
          ),
        );
        await tester.longPress(_thumbnail(1));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoGridDeleteVideo));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.shareMenuDelete));
        await tester.pumpAndSettle();

        verify(() => cubit.add(const ProfileFeedRefreshRequested())).called(1);
        verifyNever(
          () => cubit.add(any(that: isA<ProfileFeedUnpinRequested>())),
        );
      });
    });

    group('background uploads', () {
      testWidgets('shows uploading tile when viewing own profile '
          'with active background upload', (tester) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

        final draft = _createTestDraft();
        when(() => mockBloc.state).thenReturn(
          BackgroundPublishState(
            uploads: [
              BackgroundUpload(draft: draft, result: null, progress: 0.5),
            ],
          ),
        );

        final videos = _createTestVideos(pubkey: _ownPubkey);

        await tester.pumpWidget(
          buildSubject(userIdHex: _ownPubkey, videos: videos),
        );

        expect(find.byType(ProfileMasonryGrid), findsOneWidget);
        expect(find.byType(PartialCircleSpinner), findsOneWidget);
      });

      group('uploading tile shape', () {
        Future<Size> pumpUploadingTile(
          WidgetTester tester,
          model.AspectRatio? aspectRatio,
        ) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final draft = _createTestDraft(aspectRatio: aspectRatio);
          when(() => mockBloc.state).thenReturn(
            BackgroundPublishState(
              uploads: [
                BackgroundUpload(draft: draft, result: null, progress: 0.5),
              ],
            ),
          );

          await tester.pumpWidget(
            buildSubject(userIdHex: _ownPubkey),
          );

          return tester.getSize(
            find
                .ancestor(
                  of: find.byType(PartialCircleSpinner),
                  matching: find.byType(ClipRRect),
                )
                .first,
          );
        }

        testWidgets('gives a square draft a square tile', (tester) async {
          final size = await pumpUploadingTile(
            tester,
            model.AspectRatio.square,
          );

          expect(size.height, moreOrLessEquals(size.width));
        });

        testWidgets('gives a vertical draft a 2:3 tile', (tester) async {
          final size = await pumpUploadingTile(
            tester,
            model.AspectRatio.vertical,
          );

          expect(size.height, moreOrLessEquals(size.width * 3 / 2));
        });

        testWidgets('gives a draft without clips a 2:3 tile', (tester) async {
          final size = await pumpUploadingTile(tester, null);

          expect(size.height, moreOrLessEquals(size.width * 3 / 2));
        });
      });

      testWidgets('does not show uploading tile when viewing '
          "another user's profile with active background upload", (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

        final draft = _createTestDraft();
        when(() => mockBloc.state).thenReturn(
          BackgroundPublishState(
            uploads: [
              BackgroundUpload(draft: draft, result: null, progress: 0.5),
            ],
          ),
        );

        final videos = _createTestVideos(pubkey: _otherPubkey);

        await tester.pumpWidget(
          buildSubject(userIdHex: _otherPubkey, videos: videos),
        );

        expect(find.byType(ProfileMasonryGrid), findsOneWidget);
        expect(find.byType(PartialCircleSpinner), findsNothing);
      });

      testWidgets('does not show completed uploads on own profile', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

        final draft = _createTestDraft();
        when(() => mockBloc.state).thenReturn(
          BackgroundPublishState(
            uploads: [
              BackgroundUpload(
                draft: draft,
                result: const PublishSuccess(),
                progress: 1,
              ),
            ],
          ),
        );

        final videos = _createTestVideos(pubkey: _ownPubkey);

        await tester.pumpWidget(
          buildSubject(userIdHex: _ownPubkey, videos: videos),
        );

        expect(find.byType(PartialCircleSpinner), findsNothing);
      });
    });

    group('de-duplication', () {
      testWidgets('a parent rebuild does not scan the same videos again', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        when(() => mockBloc.state).thenReturn(
          BackgroundPublishState(
            uploads: [
              BackgroundUpload(
                draft: _createTestDraft(),
                result: null,
                progress: 0.5,
              ),
            ],
          ),
        );
        var reads = 0;
        final video = _ObservedVideo(() => reads++, DateTime.now());
        await tester.pumpWidget(
          buildSubject(userIdHex: _ownPubkey, videos: [video]),
        );
        await tester.pump();
        expect(find.byType(PartialCircleSpinner), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp('Video thumbnail')), findsNothing);
        expect(reads, greaterThan(0));
        final firstScan = reads;
        final builds = debugProfileVideosGridBuildCount;

        tester.element(find.byType(ProfileVideosGrid)).markNeedsBuild();
        await tester.pump();

        expect(debugProfileVideosGridBuildCount, greaterThan(builds));
        expect(reads, firstScan);
      });

      testWidgets('filters relay video matching active upload title '
          'on own profile', (tester) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

        // Active upload with title "Test Draft"
        final draft = _createTestDraft();
        when(() => mockBloc.state).thenReturn(
          BackgroundPublishState(
            uploads: [
              BackgroundUpload(draft: draft, result: null, progress: 0.5),
            ],
          ),
        );

        // Relay delivers a video with the same title (recent timestamp)
        final now = DateTime.now();
        final nowUnix = now.millisecondsSinceEpoch ~/ 1000;
        final videos = [
          model.VideoEvent(
            id: 'relay-duplicate',
            pubkey: _ownPubkey,
            createdAt: nowUnix,
            content: '',
            timestamp: now,
            title: 'Test Draft',
            videoUrl: 'https://example.com/v0.mp4',
            thumbnailUrl: 'https://example.com/thumb0.jpg',
          ),
          model.VideoEvent(
            id: 'relay-other',
            pubkey: _ownPubkey,
            createdAt: nowUnix - 1,
            content: '',
            timestamp: now.subtract(const Duration(seconds: 1)),
            title: 'Other Video',
            videoUrl: 'https://example.com/v1.mp4',
            thumbnailUrl: 'https://example.com/thumb1.jpg',
          ),
        ];

        await tester.pumpWidget(
          buildSubject(userIdHex: _ownPubkey, videos: videos),
        );

        // 1 upload spinner + 1 published video tile (duplicate filtered)
        expect(find.byType(PartialCircleSpinner), findsOneWidget);
        expect(
          find.bySemanticsLabel(RegExp('Video thumbnail')),
          findsOneWidget,
        );
      });

      testWidgets('does not filter videos older than 5 minutes', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

        final draft = _createTestDraft(title: 'Old Video');
        when(() => mockBloc.state).thenReturn(
          BackgroundPublishState(
            uploads: [
              BackgroundUpload(draft: draft, result: null, progress: 0.3),
            ],
          ),
        );

        // Video with matching title but created 10 minutes ago
        final now = DateTime.now();
        final oldTimestamp = now.subtract(const Duration(minutes: 10));
        final oldUnix = oldTimestamp.millisecondsSinceEpoch ~/ 1000;
        final videos = [
          model.VideoEvent(
            id: 'old-video',
            pubkey: _ownPubkey,
            createdAt: oldUnix,
            content: '',
            timestamp: oldTimestamp,
            title: 'Old Video',
            videoUrl: 'https://example.com/v0.mp4',
            thumbnailUrl: 'https://example.com/thumb0.jpg',
          ),
        ];

        await tester.pumpWidget(
          buildSubject(userIdHex: _ownPubkey, videos: videos),
        );

        // Upload spinner + the old video tile (not filtered)
        expect(find.byType(PartialCircleSpinner), findsOneWidget);
        expect(
          find.bySemanticsLabel(RegExp('Video thumbnail')),
          findsOneWidget,
        );
      });

      testWidgets('does not filter videos on another user profile', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

        // Active upload with matching title
        final draft = _createTestDraft();
        when(() => mockBloc.state).thenReturn(
          BackgroundPublishState(
            uploads: [
              BackgroundUpload(draft: draft, result: null, progress: 0.5),
            ],
          ),
        );

        final now = DateTime.now();
        final nowUnix = now.millisecondsSinceEpoch ~/ 1000;
        final videos = [
          model.VideoEvent(
            id: 'other-user-video',
            pubkey: _otherPubkey,
            createdAt: nowUnix,
            content: '',
            timestamp: now,
            title: 'Test Draft',
            videoUrl: 'https://example.com/v0.mp4',
            thumbnailUrl: 'https://example.com/thumb0.jpg',
          ),
        ];

        await tester.pumpWidget(
          buildSubject(userIdHex: _otherPubkey, videos: videos),
        );

        // No spinner (other user) and video tile is present (no filtering)
        expect(find.byType(PartialCircleSpinner), findsNothing);
        expect(
          find.bySemanticsLabel(RegExp('Video thumbnail')),
          findsOneWidget,
        );
      });
    });

    group('loading-vs-empty regression guard (#4164)', () {
      // The screens (`profile_screen_router.dart`, `other_profile_screen.dart`)
      // are responsible for threading `state.isInitialLoad` into the
      // `isLoading` parameter so the cold-start fetch window does not
      // surface as a misleading "No videos" empty state. These tests pin
      // the widget-side contract that drives the screens' wiring choice.
      testWidgets(
        'shows skeleton grid — not empty state — when isLoading is true '
        'and videos is empty',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

          await tester.pumpWidget(
            buildSubject(userIdHex: _ownPubkey, isLoading: true),
          );

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.byType(ProfileVideosGridSkeleton), findsOneWidget);
          expect(find.text(l10n.profileNoVideosTitle), findsNothing);
        },
      );

      testWidgets(
        'shows empty state — not loading state — when isLoading is false '
        'and videos is empty (preserves the genuine "user has nothing '
        'posted" path)',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

          await tester.pumpWidget(buildSubject(userIdHex: _ownPubkey));

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.profileNoVideosTitle), findsOneWidget);
          expect(find.byType(ProfileVideosGridSkeleton), findsNothing);
        },
      );
    });

    group('rebuild optimization (#3605)', () {
      // These tests pin the `context.select` contract that keeps the grid
      // from rebuilding on every `BackgroundPublishBloc` progress tick.
      //
      // The optimization hinges on [ActiveUploadsView]'s equality semantics:
      // two states that differ only in `BackgroundUpload.progress` must
      // produce equal projections so `context.select` suppresses the
      // consumer rebuild. A regression to identity-based list equality
      // would fail the first test below.

      test('ActiveUploadsView.fromState compares equal across progress-only '
          'state changes', () {
        final draft = _createTestDraft();
        final state1 = BackgroundPublishState(
          uploads: [
            BackgroundUpload(draft: draft, result: null, progress: 0.1),
          ],
        );
        final state2 = BackgroundPublishState(
          uploads: [
            BackgroundUpload(draft: draft, result: null, progress: 0.9),
          ],
        );

        expect(
          ActiveUploadsView.fromState(state1),
          equals(ActiveUploadsView.fromState(state2)),
        );
      });

      test('ActiveUploadsView.fromState compares unequal when an upload '
          'is added', () {
        final draftA = _createTestDraft(title: 'A');
        final draftB = _createTestDraft(title: 'B');
        final state1 = BackgroundPublishState(
          uploads: [
            BackgroundUpload(draft: draftA, result: null, progress: 0.5),
          ],
        );
        final state2 = BackgroundPublishState(
          uploads: [
            BackgroundUpload(draft: draftA, result: null, progress: 0.5),
            BackgroundUpload(draft: draftB, result: null, progress: 0.5),
          ],
        );

        expect(
          ActiveUploadsView.fromState(state1),
          isNot(equals(ActiveUploadsView.fromState(state2))),
        );
      });

      test('ActiveUploadsView.fromState compares unequal when a draft title '
          'changes', () {
        final draftA = _createTestDraft(title: 'Old title');
        final draftB = _createTestDraft(title: 'New title');
        final state1 = BackgroundPublishState(
          uploads: [
            BackgroundUpload(draft: draftA, result: null, progress: 0.5),
          ],
        );
        final state2 = BackgroundPublishState(
          uploads: [
            BackgroundUpload(draft: draftB, result: null, progress: 0.5),
          ],
        );

        expect(
          ActiveUploadsView.fromState(state1),
          isNot(equals(ActiveUploadsView.fromState(state2))),
        );
      });

      test(
        'ActiveUploadsView.fromState excludes uploads with a non-null result',
        () {
          final draft = _createTestDraft();
          final state = BackgroundPublishState(
            uploads: [
              BackgroundUpload(
                draft: draft,
                result: const PublishSuccess(),
                progress: 1,
              ),
            ],
          );

          expect(ActiveUploadsView.fromState(state).uploads, isEmpty);
        },
      );

      testWidgets('progress-only state emission does not rebuild the grid '
          'while the per-tile spinner still receives the update', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

        final draft = _createTestDraft();
        final initial = BackgroundPublishState(
          uploads: [
            BackgroundUpload(draft: draft, result: null, progress: 0.1),
          ],
        );
        final tick = BackgroundPublishState(
          uploads: [
            BackgroundUpload(draft: draft, result: null, progress: 0.9),
          ],
        );

        // Use an externally-driven broadcast stream so we can pump the
        // initial Riverpod async (profileFeedProvider transitions from
        // AsyncLoading → AsyncData and triggers an orthogonal rebuild
        // via `ref.watch`) to a steady state before measuring the
        // bloc-tick's incremental rebuild count.
        final controller = StreamController<BackgroundPublishState>.broadcast();
        addTearDown(controller.close);
        whenListen(mockBloc, controller.stream, initialState: initial);

        await tester.pumpWidget(buildSubject(userIdHex: _ownPubkey));
        // Settle initial async (Riverpod's profileFeedProvider, post-
        // frame callbacks, etc.) — anything not caused by our tick.
        await tester.pump();
        final baselineBuildCount = debugProfileVideosGridBuildCount;

        // Now emit the progress-only update.
        controller.add(tick);
        await tester.pump();
        // PartialCircleSpinner.animateTo runs over 200ms — settle the
        // implicit animation so we read the post-tick value.
        await tester.pump(const Duration(milliseconds: 250));

        // (a) Grid did NOT rebuild as a result of the progress-only
        // emission. A regression to identity-based list equality on
        // the selector would tick this counter higher.
        expect(debugProfileVideosGridBuildCount, equals(baselineBuildCount));

        // (b) Per-tile spinner DID receive the updated progress —
        // the tile's own context.select<...double>(...) projects to
        // a primitive whose equality compares cleanly.
        final spinner = tester.widget<PartialCircleSpinner>(
          find.byType(PartialCircleSpinner),
        );
        expect(spinner.progress, closeTo(0.9, 1e-9));
      });

      testWidgets('shape-change state emission does rebuild the grid '
          '(contrast for the rebuild-count counter)', (tester) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);

        final draftA = _createTestDraft(title: 'A');
        final draftB = _createTestDraft(title: 'B');
        final initial = BackgroundPublishState(
          uploads: [
            BackgroundUpload(draft: draftA, result: null, progress: 0.5),
          ],
        );
        final shapeChange = BackgroundPublishState(
          uploads: [
            BackgroundUpload(draft: draftA, result: null, progress: 0.5),
            BackgroundUpload(draft: draftB, result: null, progress: 0.5),
          ],
        );

        final controller = StreamController<BackgroundPublishState>.broadcast();
        addTearDown(controller.close);
        whenListen(mockBloc, controller.stream, initialState: initial);

        await tester.pumpWidget(buildSubject(userIdHex: _ownPubkey));
        await tester.pump();
        final baselineBuildCount = debugProfileVideosGridBuildCount;

        controller.add(shapeChange);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        // Shape changed (a new upload appeared) → grid must rebuild
        // so the new tile is added to the ProfileMasonryGrid.
        expect(
          debugProfileVideosGridBuildCount,
          greaterThan(baselineBuildCount),
        );
        expect(find.byType(PartialCircleSpinner), findsNWidgets(2));
      });
    });

    group('scroll coordination with NestedScrollView', () {
      testWidgets(
        'keeps its scroll position measured when videos replace the skeleton',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          await tester.pumpWidget(
            buildSubject(userIdHex: _otherPubkey, isLoading: true),
          );
          expect(find.byType(ProfileVideosGridSkeleton), findsOneWidget);
          final controller = PrimaryScrollController.of(
            tester.element(find.byType(ProfileVideosGrid)),
          );
          expect(controller.position.hasContentDimensions, isTrue);

          // A fling in the profile's NestedScrollView can read this position
          // before the tab is laid out again, so stop the frame after build.
          await tester.pumpWidget(
            buildSubject(
              userIdHex: _otherPubkey,
              videos: _createTestVideos(pubkey: _otherPubkey),
            ),
            phase: EnginePhase.build,
          );

          expect(controller.positions, hasLength(1));
          expect(controller.position.hasContentDimensions, isTrue);
          await tester.pump();
          expect(find.byType(ProfileVideosGridSkeleton), findsNothing);
          expect(find.byType(ProfileMasonryGrid), findsOneWidget);
        },
      );

      testWidgets(
        'uses PrimaryScrollController from NestedScrollView ancestor',
        (tester) async {
          when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
          final videos = _createTestVideos(pubkey: _ownPubkey, count: 6);

          await tester.pumpWidget(
            testProviderScope(
              additionalOverrides: _withoutSeriesShelf,
              mockAuthService: mockAuth,
              child: BlocProvider<BackgroundPublishBloc>.value(
                value: mockBloc,
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: Scaffold(
                    body: NestedScrollView(
                      headerSliverBuilder: (context, innerBoxIsScrolled) => [
                        const SliverToBoxAdapter(child: SizedBox(height: 200)),
                      ],
                      body: BlocProvider<ProfileFeedCubit>.value(
                        value: _stubbedProfileFeedCubit(),
                        child: ProfileVideosGrid(
                          videos: videos,
                          userIdHex: _ownPubkey,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );

          expect(find.byType(ProfileVideosGrid), findsOneWidget);
          expect(find.byType(ProfileMasonryGrid), findsOneWidget);

          final customScrollView = tester.widget<CustomScrollView>(
            find.byType(CustomScrollView).last,
          );
          expect(customScrollView.controller, isNull);
        },
      );

      testWidgets('header scrolls away when scrolling inside the grid', (
        tester,
      ) async {
        when(() => mockAuth.currentPublicKeyHex).thenReturn(_ownPubkey);
        final videos = _createTestVideos(pubkey: _ownPubkey, count: 30);

        await tester.pumpWidget(
          testProviderScope(
            additionalOverrides: _withoutSeriesShelf,
            mockAuthService: mockAuth,
            child: BlocProvider<BackgroundPublishBloc>.value(
              value: mockBloc,
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: NestedScrollView(
                    headerSliverBuilder: (context, innerBoxIsScrolled) => [
                      const SliverToBoxAdapter(
                        child: SizedBox(
                          height: 200,
                          child: ColoredBox(
                            color: Colors.red,
                            child: Center(child: Text('Header')),
                          ),
                        ),
                      ),
                    ],
                    body: BlocProvider<ProfileFeedCubit>.value(
                      value: _stubbedProfileFeedCubit(),
                      child: ProfileVideosGrid(
                        videos: videos,
                        userIdHex: _ownPubkey,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Header'), findsOneWidget);

        await tester.drag(
          find.byType(CustomScrollView).last,
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();

        // Header should have scrolled off screen (clipped from tree)
        expect(find.text('Header'), findsNothing);
      });
    });

    group('at the end of the list', () {
      late StreamController<ProfileFeedState> states;

      Future<ProfileFeedCubit> pumpFeed(
        WidgetTester tester, {
        required ProfileFeedState initial,
      }) async {
        states = StreamController<ProfileFeedState>();
        addTearDown(states.close);
        when(() => mockAuth.currentPublicKeyHex).thenReturn(null);
        final cubit = _MockProfileFeedCubit();
        whenListen(cubit, states.stream, initialState: initial);
        await tester.pumpWidget(
          buildSubject(
            videos: initial.videos,
            userIdHex: _ownPubkey,
            profileFeedCubit: cubit,
          ),
        );
        return cubit;
      }

      Future<void> showState(
        WidgetTester tester,
        ProfileFeedState state,
      ) async {
        states.add(state);
        await tester.pump();
        await tester.pump();
      }

      testWidgets('asks for the next page once one arrived', (tester) async {
        final videos = _createTestVideos(pubkey: _ownPubkey, count: 3);
        final loading = ProfileFeedState(
          status: ProfileFeedStatus.ready,
          videos: videos,
          hasMoreContent: true,
          isLoadingMore: true,
        );
        final cubit = await pumpFeed(tester, initial: loading);

        await showState(tester, loading.copyWith(isLoadingMore: false));

        verify(
          () => cubit.add(const ProfileFeedLoadMoreRequested()),
        ).called(1);
      });

      testWidgets('waits for a refresh that is still running', (tester) async {
        final videos = _createTestVideos(pubkey: _ownPubkey, count: 3);
        final loading = ProfileFeedState(
          status: ProfileFeedStatus.ready,
          videos: videos,
          hasMoreContent: true,
          isLoadingMore: true,
          isRefreshing: true,
        );
        final cubit = await pumpFeed(tester, initial: loading);

        final refreshing = loading.copyWith(isLoadingMore: false);
        await showState(tester, refreshing);
        verifyNever(() => cubit.add(const ProfileFeedLoadMoreRequested()));

        await showState(tester, refreshing.copyWith(isRefreshing: false));
        verify(
          () => cubit.add(const ProfileFeedLoadMoreRequested()),
        ).called(1);
      });

      testWidgets('asks for the next page once a finished list goes on', (
        tester,
      ) async {
        const finished = ProfileFeedState(status: ProfileFeedStatus.failure);
        final cubit = await pumpFeed(tester, initial: finished);

        // The relays send videos after the API failed.
        await showState(
          tester,
          finished.copyWith(
            status: ProfileFeedStatus.ready,
            videos: _createTestVideos(pubkey: _ownPubkey, count: 3),
            hasMoreContent: true,
          ),
        );

        verify(
          () => cubit.add(const ProfileFeedLoadMoreRequested()),
        ).called(1);
      });

      testWidgets('asks for nothing after a page that failed', (tester) async {
        final videos = _createTestVideos(pubkey: _ownPubkey, count: 3);
        final loading = ProfileFeedState(
          status: ProfileFeedStatus.ready,
          videos: videos,
          hasMoreContent: true,
          isLoadingMore: true,
        );
        final cubit = await pumpFeed(tester, initial: loading);
        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);

        await showState(
          tester,
          loading.copyWith(isLoadingMore: false, hasLoadMoreError: true),
        );

        expect(find.byType(BrandedLoadingIndicator), findsNothing);
        verifyNever(() => cubit.add(const ProfileFeedLoadMoreRequested()));
      });

      testWidgets('waits for the refresh of a list it opens with', (
        tester,
      ) async {
        final videos = _createTestVideos(pubkey: _ownPubkey, count: 3);
        final refreshing = ProfileFeedState(
          status: ProfileFeedStatus.ready,
          videos: videos,
          hasMoreContent: true,
          isRefreshing: true,
        );
        final cubit = await pumpFeed(tester, initial: refreshing);
        verifyNever(() => cubit.add(const ProfileFeedLoadMoreRequested()));

        await showState(tester, refreshing.copyWith(isRefreshing: false));

        verify(
          () => cubit.add(const ProfileFeedLoadMoreRequested()),
        ).called(1);
      });

      testWidgets('asks for the next page of a list it opens with', (
        tester,
      ) async {
        final videos = _createTestVideos(pubkey: _ownPubkey, count: 3);
        final cubit = await pumpFeed(
          tester,
          initial: ProfileFeedState(
            status: ProfileFeedStatus.ready,
            videos: videos,
            hasMoreContent: true,
          ),
        );

        verify(
          () => cubit.add(const ProfileFeedLoadMoreRequested()),
        ).called(1);
      });
    });
  });
}
