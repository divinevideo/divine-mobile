// ABOUTME: Tests that the panel beside the desktop stage follows the video on
// ABOUTME: it: newer data for the same video shows in place, another starts over

import 'dart:async';

import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/blocs/others_followers/others_followers_bloc.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_scope.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/repositories/profile_pins_repository.dart';
import 'package:openvine/screens/comments/comments_panel_scope.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_creator.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_panel.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_expanded_sheet.dart';
import 'package:reposts_repository/reposts_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_responses_repository/video_responses_repository.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockVideoInteractionsBloc extends Mock
    implements VideoInteractionsBloc {}

class _MockProfilePinsRepository extends Mock
    implements ProfilePinsRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockBookmarksRepository extends Mock implements BookmarksRepository {}

class _MockRepostsRepository extends Mock implements RepostsRepository {}

class _MockVideoResponsesRepository extends Mock
    implements VideoResponsesRepository {}

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockVideoEventService extends Mock implements VideoEventService {
  @override
  Stream<void> get deletionTombstonesChanged => const Stream<void>.empty();
}

/// Stands in for the comments: a field to type in, and the comment the panel
/// was last asked to show.
class _CommentsStandIn extends StatefulWidget {
  const _CommentsStandIn({required this.focusRequest});

  final CommentsPanelRequest? focusRequest;

  @override
  State<_CommentsStandIn> createState() => _CommentsStandInState();
}

class _CommentsStandInState extends State<_CommentsStandIn> {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('asked to show ${widget.focusRequest?.focusCommentId}'),
      const TextField(),
    ],
  );
}

void main() {
  final creator = testPubkeyFromSeed(1);
  final viewer = testPubkeyFromSeed(2);

  VideoEvent video(String id, {String? title}) => VideoEvent(
    id: id * 64,
    pubkey: creator,
    createdAt: 1757385263,
    content: '',
    title: title,
    videoUrl: 'https://example.com/video.mp4',
    timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
  );

  group(DesktopStagePanel, () {
    late DesktopStageCubit stage;
    late CommentsPanelCubit comments;
    late _MockVideoInteractionsBloc interactions;
    late SharedPreferences prefs;

    setUpAll(() {
      registerFallbackValue(video('f'));
      registerFallbackValue(const CuratedListVideo(eventId: ''));
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      stage = DesktopStageCubit();
      comments = CommentsPanelCubit();
      interactions = _MockVideoInteractionsBloc();
      when(
        () => interactions.stream,
      ).thenAnswer((_) => const Stream<VideoInteractionsState>.empty());
      when(() => interactions.state).thenReturn(
        const VideoInteractionsState(status: VideoInteractionsStatus.success),
      );
    });

    tearDown(() async {
      await stage.close();
      await comments.close();
    });

    Future<void> pumpPanel(
      WidgetTester tester, {
      bool commentsStandIn = false,
    }) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final videosRepository = _MockVideosRepository();
      when(
        () => videosRepository.fetchVideoWithStatsForRouteId(any()),
      ).thenAnswer((_) async => null);
      final reposts = _MockRepostsRepository();
      when(
        () => reposts.fetchEventReposters(
          eventId: any(named: 'eventId'),
          addressableId: any(named: 'addressableId'),
        ),
      ).thenAnswer((_) async => const RepostersPage(pubkeys: []));
      final responses = _MockVideoResponsesRepository();
      when(
        () => responses.fetchRemixesOf(any(), filter: any(named: 'filter')),
      ).thenAnswer((_) async => const []);
      final lists = _MockCuratedListRepository();
      when(() => lists.fetchPublicListsHolding(any())).thenAnswer(
        (_) async => const ListsHoldingVideo(lists: [], isComplete: true),
      );
      final events = _MockVideoEventService();
      when(
        () => events.removedVideoIds,
      ).thenAnswer((_) => const Stream.empty());
      when(() => events.shouldHideVideo(any())).thenReturn(false);

      final auth = createMockAuthService(
        authState: AuthState.authenticated,
        currentPublicKeyHex: viewer,
      );
      when(auth.activeAccountKeycastToken).thenAnswer((_) async => null);
      final follows = createMockFollowRepository();
      when(() => follows.watchOthersFollowersCached(creator))
          .thenAnswer((_) => const Stream.empty());
      final pins = _MockProfilePinsRepository();
      when(() => pins.readCached(creator)).thenAnswer((_) async => null);
      when(() => pins.fetch(creator)).thenAnswer((_) async => const []);
      when(() => events.authorVideos(creator)).thenReturn(const []);
      when(() => events.filterVideoList(any(), includeFeedShape: false))
          .thenReturn(const []);
      when(() => events.addVideoUpdateListener(any())).thenReturn(() {});
      when(() => events.subscribeToUserVideos(creator))
          .thenAnswer((_) async {});
      when(() => events.unsubscribeFromUserVideos(creator))
          .thenAnswer((_) async {});
      when(() => videosRepository.getPinnedVideos(creator))
          .thenAnswer((_) async => null);
      when(
        () => videosRepository.getAuthorFeed(
          authorPubkey: creator,
          relaySeed: any(named: 'relaySeed'),
        ),
      ).thenAnswer(
        (_) async => AuthorFeedResult(
          authorPubkey: creator,
          hasMore: false,
        ),
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: ProviderContainer(
            overrides: [
              nostrServiceProvider.overrideWithValue(createMockNostrService()),
              nostrSessionProvider.overrideWith(
                () => FixedNostrSession(
                  NostrSessionReadiness.identityKnown(pubkey: viewer),
                ),
              ),
              canTargetUserProvider.overrideWith((_, _) => false),
              profileRepositoryProvider.overrideWithValue(null),
              profileReadRepositoryProvider.overrideWithValue(null),
              followRepositoryProvider.overrideWithValue(follows),
              profilePinsRepositoryProvider.overrideWithValue(pins),
              profileFeedRetryTriggersProvider.overrideWithValue(
                const Stream.empty(),
              ),
              userProfileReactiveProvider.overrideWith(
                (_, _) => const Stream.empty(),
              ),
              userProfileStatsReactiveProvider.overrideWith(
                (_, _) => const Stream.empty(),
              ),
              sharedPreferencesProvider.overrideWithValue(prefs),
              videosRepositoryProvider.overrideWithValue(videosRepository),
              authServiceProvider.overrideWithValue(auth),
              bookmarksRepositoryProvider.overrideWith(
                (ref) => _MockBookmarksRepository(),
              ),
              repostsRepositoryProvider.overrideWithValue(reposts),
              videoResponsesRepositoryProvider.overrideWithValue(responses),
              curatedListRepositoryProvider.overrideWithValue(lists),
              videoEventServiceProvider.overrideWithValue(events),
              fetchUserProfileProvider(creator).overrideWith(
                (ref) async => null,
              ),
            ],
          ),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: BlocProvider<DesktopStageCubit>.value(
                value: stage,
                child: Row(
                  children: [
                    const Spacer(),
                    if (commentsStandIn)
                      DesktopStagePanel(
                        commentsPanel: comments,
                        commentsBuilder: (_, focusRequest) =>
                            _CommentsStandIn(focusRequest: focusRequest),
                      )
                    else
                      DesktopStagePanel(commentsPanel: comments),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    State<VideoMetadataPanel> about(WidgetTester tester) =>
        tester.state(find.byType(VideoMetadataPanel));

    testWidgets('shows what is filled in for the video on the stage, and '
        'keeps its place', (tester) async {
      await pumpPanel(tester);
      final first = DesktopStageItem(
        video: video('1'),
        interactions: interactions,
      );
      stage.itemActivated(first);
      await tester.pumpAndSettle();
      final before = about(tester);
      expect(find.text('Filled in later'), findsNothing);

      stage.itemActivated(
        first.withVideo(video('1', title: 'Filled in later')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Filled in later'), findsOneWidget);
      expect(about(tester), same(before));
    });

    testWidgets('keeps all tabs reachable at double text size', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpPanel(tester);

      expect(tester.takeException(), isNull);
      final panel = tester.getRect(find.byType(DesktopStagePanel));
      for (final id in ['about', 'comments', 'creator']) {
        final tab = find.bySemanticsIdentifier('desktop_stage_tab_$id');
        expect(panel.contains(tester.getCenter(tab)), isTrue);
      }
    });

    testWidgets('starts over for another video', (tester) async {
      await pumpPanel(tester);
      stage.itemActivated(
        DesktopStageItem(
          video: video('1', title: 'First'),
          interactions: interactions,
        ),
      );
      await tester.pumpAndSettle();
      final before = about(tester);

      stage.itemActivated(
        DesktopStageItem(
          video: video('2', title: 'Second'),
          interactions: interactions,
        ),
      );
      await tester.pumpAndSettle();
      // Riverpod lets go of what the first video's sections watched on a
      // timer.
      await tester.pump(const Duration(milliseconds: 1));

      expect(find.text('Second'), findsOneWidget);
      expect(find.text('First'), findsNothing);
      expect(about(tester), isNot(same(before)));
    });

    testWidgets('opening Comments for the first time keeps Creator mounted', (
      tester,
    ) async {
      await pumpPanel(tester, commentsStandIn: true);
      stage
        ..itemActivated(
          DesktopStageItem(video: video('1'), interactions: interactions),
        )
        ..showTab(DesktopStageTab.creator);
      await tester.pumpAndSettle();
      final creatorView = find.byType(DesktopStageCreatorView);
      final before = tester.element(creatorView);
      final followers = before.read<OthersFollowersBloc>();

      stage.showTab(DesktopStageTab.comments);
      await tester.pumpAndSettle();
      expect(find.byType(_CommentsStandIn), findsOneWidget);
      stage.showTab(DesktopStageTab.creator);
      await tester.pumpAndSettle();
      expect(tester.element(creatorView), same(before));
      expect(
        tester.element(creatorView).read<OthersFollowersBloc>(),
        same(followers),
      );
    });

    group('a comment asked for while the Comments tab is open', () {
      const draft = 'half a thought';
      final commentId = 'c' * 64;

      /// Opens the Comments tab on a video and types [draft] into it.
      Future<void> typeDraft(WidgetTester tester) async {
        await pumpPanel(tester, commentsStandIn: true);
        stage
          ..itemActivated(
            DesktopStageItem(video: video('1'), interactions: interactions),
          )
          ..showTab(DesktopStageTab.comments);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), draft);
        await tester.pump();
      }

      testWidgets('shows in the thread already open, which keeps what was '
          'being typed', (tester) async {
        await typeDraft(tester);
        final before = tester.state(find.byType(_CommentsStandIn));

        unawaited(
          comments.open(
            CommentsPanelRequest(video: video('1'), focusCommentId: commentId),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('asked to show $commentId'), findsOneWidget);
        expect(find.text(draft), findsOneWidget);
        expect(tester.state(find.byType(_CommentsStandIn)), same(before));
      });

      testWidgets('is left alone when it is on another video', (tester) async {
        await typeDraft(tester);

        unawaited(
          comments.open(
            CommentsPanelRequest(video: video('2'), focusCommentId: commentId),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('asked to show null'), findsOneWidget);
        expect(find.text(draft), findsOneWidget);
      });
    });
  });
}
