// ABOUTME: Tests the Creator tab beside the desktop stage: who the creator is,
// ABOUTME: following and messaging them, who follows them, and their loops

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/my_following/my_following_bloc.dart';
import 'package:openvine/blocs/other_profile/other_profile_bloc.dart';
import 'package:openvine/blocs/others_followers/others_followers_bloc.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/features/consumption_analytics/consumption_analytics_tracker.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nip05_verification_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/repositories/community_content_label_repository.dart';
import 'package:openvine/services/stats_visibility_preferences.dart';
import 'package:openvine/widgets/blurhash_display.dart';
import 'package:openvine/widgets/desktop_stage/desktop_stage_creator.dart';
import 'package:openvine/widgets/video_feed_item/video_follow_button.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:riverpod/misc.dart' show Override;

import '../../helpers/recording_consumption_analytics.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockMyFollowingBloc extends MockBloc<MyFollowingEvent, MyFollowingState>
    implements MyFollowingBloc {}

class _MockOthersFollowersBloc
    extends MockBloc<OthersFollowersEvent, OthersFollowersState>
    implements OthersFollowersBloc {}

class _MockProfileFeedCubit extends MockCubit<ProfileFeedState>
    implements ProfileFeedCubit {}

class _MockOtherProfileBloc
    extends MockBloc<OtherProfileEvent, OtherProfileState>
    implements OtherProfileBloc {}

class _MockStatsVisibility extends Mock implements StatsVisibilityPreferences {}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _CommunityLabels extends Fake implements CommunityContentLabelRepository {
  final requested = <String>[];
  final second = Completer<Set<String>>();

  @override
  Future<Set<String>> communityLabelsForVideo(VideoEvent video) async {
    requested.add(video.id);
    if (video.id == '2' * 64) return second.future;
    return const {};
  }

  @override
  Future<Map<String, CommunityLabelLookupOutcome>> communityLabelsForVideos(
    List<VideoEvent> videos,
  ) async {
    requested.addAll(videos.map((v) => v.id));
    final outcomes = <String, CommunityLabelLookupOutcome>{};
    for (final video in videos) {
      if (video.id == '2' * 64) {
        final labels = await second.future;
        outcomes[video.id] = CommunityLabelLookupOutcome.complete(labels);
      } else {
        outcomes[video.id] = const CommunityLabelLookupOutcome.complete({});
      }
    }
    return outcomes;
  }
}

/// A follow list edited the way [FollowRepository] edits it: it names the
/// viewer's edit, shows it at once, and takes it back when its publish fails.
class _FakeFollowRepository extends Fake implements FollowRepository {
  _FakeFollowRepository({required this.followers});

  /// Who follows every profile asked about.
  final FollowersSnapshot followers;

  final _lists = StreamController<List<String>>.broadcast();
  final _localEdits = StreamController<String>.broadcast(sync: true);
  List<String> _following = const [];

  /// Ends the follow in flight: complete it to publish, fail it to roll back.
  final publish = Completer<void>();

  /// A list arriving from a cache or a relay, which is nobody's edit here.
  void loadList(List<String> pubkeys) {
    _following = pubkeys;
    _lists.add(followingPubkeys);
  }

  @override
  List<String> get followingPubkeys => List.unmodifiable(_following);

  @override
  bool isFollowing(String pubkey) => _following.contains(pubkey);

  @override
  Stream<List<String>> get followingStream => _lists.stream;

  @override
  Stream<String> get localFollowEditStream => _localEdits.stream;

  @override
  Stream<CacheResult<FollowingSnapshot>> watchMyFollowingCached() =>
      Stream.value(
        CacheResult.live(
          FollowingSnapshot(
            pubkeys: followingPubkeys,
            count: _following.length,
          ),
        ),
      );

  @override
  Stream<CacheResult<FollowersSnapshot>> watchOthersFollowersCached(
    String pubkey, {
    bool forceRefresh = false,
  }) => Stream.value(CacheResult.live(followers));

  @override
  Future<FollowOutcome> followWithResult(String pubkey) async {
    _localEdits.add(pubkey);
    _following = [..._following, pubkey];
    _lists.add(followingPubkeys);
    try {
      await publish.future;
    } on Object {
      _following = _following.where((other) => other != pubkey).toList();
      _lists.add(followingPubkeys);
      rethrow;
    }
    return FollowOutcome.published;
  }
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final viewer = testPubkeyFromSeed(1);
  final creator = testPubkeyFromSeed(2);
  final names = {
    creator: 'valentinaaa',
    testPubkeyFromSeed(3): 'sofi_k',
    testPubkeyFromSeed(4): 'dan.spurgin',
    testPubkeyFromSeed(5): 'Ana',
  };
  final friends = [for (var i = 3; i <= 5; i++) testPubkeyFromSeed(i)];

  VideoEvent video(
    int index, {
    bool hasPoster = false,
    List<String> warnLabels = const [],
    List<String> contentWarningLabels = const [],
  }) => VideoEvent(
    id: '$index' * 64,
    pubkey: creator,
    createdAt: 1757385263 - index,
    content: '',
    title: 'Loop $index',
    timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
    originalLoops: 1200,
    thumbnailUrl: hasPoster ? 'https://example.com/loop-$index.jpg' : null,
    blurhash: hasPoster ? 'LEHV6nWB2yk8pyo0adR*.7kCMdnj' : null,
    warnLabels: warnLabels,
    contentWarningLabels: contentWarningLabels,
  );

  group(DesktopStageCreatorView, () {
    late _MockMyFollowingBloc following;
    late _MockOthersFollowersBloc followers;
    late _MockProfileFeedCubit feed;
    late _MockStatsVisibility stats;

    setUpAll(() {
      registerFallbackValue(const MyFollowingListLoadRequested());
      registerFallbackValue(const OthersFollowersIncrementRequested(''));
    });

    setUp(() {
      following = _MockMyFollowingBloc();
      followers = _MockOthersFollowersBloc();
      feed = _MockProfileFeedCubit();
      stats = _MockStatsVisibility();
      when(() => following.state).thenReturn(const MyFollowingState());
      when(() => followers.state).thenReturn(const OthersFollowersState());
      when(() => feed.state).thenReturn(const ProfileFeedState());
      when(() => stats.showVideoLoops).thenReturn(false);
      when(() => stats.showTotalLoops).thenReturn(true);
    });

    Future<void> pumpTab(
      WidgetTester tester, {
      String? pubkey,
      bool canTarget = true,
      bool isDmRestricted = false,
      Nip05VerificationStatus verification = Nip05VerificationStatus.verified,
      MyFollowingBloc? followingBloc,
      OthersFollowersBloc? followersBloc,
      OtherProfileBloc? otherProfileBloc,
      FollowRepository? followRepository,
      Widget? beside,
      Locale? locale,
      List<Override> moreOverrides = const [],
    }) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        testMaterialApp(
          locale: locale,
          additionalOverrides: [
            userProfileReactiveProvider.overrideWith(
              (ref, pubkey) => Stream.value(
                UserProfile(
                  pubkey: pubkey,
                  displayName: names[pubkey],
                  about: pubkey == creator ? 'New loop every Sunday.' : null,
                  nip05: pubkey == creator ? 'valentina@example.com' : null,
                  rawData: const {},
                  createdAt: DateTime(2026),
                  eventId: 'e' * 64,
                ),
              ),
            ),
            userProfileStatsReactiveProvider.overrideWith(
              (ref, pubkey) => Stream.value(
                ProfileStats(
                  pubkey: pubkey,
                  videoCount: 312,
                  followers: 23200,
                  following: 410,
                  lastUpdated: DateTime(2026),
                ),
              ),
            ),
            nip05ClaimVerificationProvider.overrideWith(
              (ref, claim) async => verification,
            ),
            canTargetUserProvider.overrideWith((ref, pubkey) => canTarget),
            isDmRestrictedProvider.overrideWithValue(isDmRestricted),
            statsVisibilityPreferencesProvider.overrideWithValue(stats),
            ...moreOverrides,
          ],
          nostrSession: NostrSessionReadiness.identityKnown(pubkey: viewer),
          mockFollowRepository: followRepository,
          home: Scaffold(
            body: Column(
              children: [
                ?beside,
                Expanded(
                  child: MultiBlocProvider(
                    providers: [
                      BlocProvider<MyFollowingBloc>.value(
                        value: followingBloc ?? following,
                      ),
                      BlocProvider<OthersFollowersBloc>.value(
                        value: followersBloc ?? followers,
                      ),
                      BlocProvider<ProfileFeedCubit>.value(value: feed),
                      if (otherProfileBloc != null)
                        BlocProvider<OtherProfileBloc>.value(
                          value: otherProfileBloc,
                        ),
                    ],
                    child: DesktopStageCreatorView(
                      pubkey: pubkey ?? creator,
                      viewerPubkey: viewer,
                      videoId: '1' * 64,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    group('renders', () {
      testWidgets('who the creator is, with their counts', (tester) async {
        await pumpTab(tester);

        expect(find.text('valentinaaa'), findsOneWidget);
        expect(find.text('valentina@example.com'), findsOneWidget);
        expect(find.text('New loop every Sunday.'), findsOneWidget);
        expect(find.text('312'), findsOneWidget);
        expect(find.text('23.2K'), findsOneWidget);
        expect(find.text('410'), findsOneWidget);
      });

      testWidgets(
        'keeps all counts inside a narrow desktop panel at double text size',
        (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          const locale = Locale('pl');
          final labels = lookupAppLocalizations(locale);
          await pumpTab(tester, locale: locale);

          expect(tester.takeException(), isNull);
          final panel = tester.getRect(find.byType(DesktopStageCreatorView));
          for (final label in [
            labels.profileVideosLabel,
            labels.profileFollowersLabel,
            labels.profileFollowingStatLabel,
          ]) {
            final rect = tester.getRect(find.text(label));
            expect(rect.left, greaterThanOrEqualTo(panel.left));
            expect(rect.right, lessThanOrEqualTo(panel.right));
          }
        },
      );

      testWidgets('no identifier that belongs to someone else', (
        tester,
      ) async {
        await pumpTab(tester, verification: Nip05VerificationStatus.failed);

        expect(find.text('valentinaaa'), findsOneWidget);
        expect(find.text('valentina@example.com'), findsNothing);
      });

      testWidgets('who follows them among the people the viewer follows', (
        tester,
      ) async {
        when(
          () => following.state,
        ).thenReturn(MyFollowingState(followingPubkeys: friends));
        when(() => followers.state).thenReturn(
          OthersFollowersState(followersPubkeys: [viewer, ...friends]),
        );

        await pumpTab(tester);

        expect(
          find.text(
            l10n.desktopCreatorFollowedByMore('sofi_k', 'dan.spurgin', '1'),
          ),
          findsOneWidget,
        );
      });

      testWidgets('two names without a count when there are only two', (
        tester,
      ) async {
        when(
          () => following.state,
        ).thenReturn(MyFollowingState(followingPubkeys: friends));
        when(() => followers.state).thenReturn(
          OthersFollowersState(followersPubkeys: friends.take(2).toList()),
        );

        await pumpTab(tester);

        expect(
          find.text(l10n.desktopCreatorFollowedByTwo('sofi_k', 'dan.spurgin')),
          findsOneWidget,
        );
      });

      testWidgets('their six newest loops, without loop counts unless the '
          'viewer asked for them', (tester) async {
        when(() => feed.state).thenReturn(
          ProfileFeedState(videos: [for (var i = 1; i <= 8; i++) video(i)]),
        );

        await pumpTab(tester);

        expect(find.text(l10n.desktopCreatorLatestLoops), findsOneWidget);
        expect(find.bySemanticsLabel('Loop 6'), findsOneWidget);
        expect(find.bySemanticsLabel('Loop 7'), findsNothing);
        expect(find.text('1.2K'), findsNothing);
      });

      testWidgets('loop counts on the posters when the viewer shows them', (
        tester,
      ) async {
        when(() => stats.showVideoLoops).thenReturn(true);
        when(
          () => feed.state,
        ).thenReturn(ProfileFeedState(videos: [video(1), video(2)]));

        await pumpTab(tester);

        expect(find.text('1.2K'), findsNWidgets(2));
      });

      testWidgets('live loops on a poster when they are ahead of the views', (
        tester,
      ) async {
        when(() => stats.showVideoLoops).thenReturn(true);
        when(() => feed.state).thenReturn(
          ProfileFeedState(
            videos: [
              video(1).copyWith(
                originalLoops: 0,
                rawTags: const {'views': '359'},
                liveLoops: 400,
              ),
            ],
          ),
        );

        await pumpTab(tester);

        expect(find.text('400'), findsOneWidget);
      });

      testWidgets('the poster of a loop that carries no warning', (
        tester,
      ) async {
        when(
          () => feed.state,
        ).thenReturn(ProfileFeedState(videos: [video(1, hasPoster: true)]));

        await pumpTab(tester);

        expect(find.byType(PassiveAuthThumbnailImage), findsOneWidget);
      });

      testWidgets('no poster, sharp or blurred, for a loop labelled with a '
          'warning, which stays in the list', (tester) async {
        when(() => feed.state).thenReturn(
          ProfileFeedState(
            videos: [
              video(1, hasPoster: true),
              video(2, hasPoster: true, warnLabels: const ['nudity']),
            ],
          ),
        );

        await pumpTab(tester);

        expect(find.byType(PassiveAuthThumbnailImage), findsOneWidget);
        expect(
          find.descendant(
            of: find.bySemanticsLabel('Loop 2'),
            matching: find.byType(BlurhashDisplay),
          ),
          findsNothing,
        );
        expect(find.bySemanticsLabel('Loop 2'), findsOneWidget);
      });

      testWidgets('no poster for a loop whose creator warned about it', (
        tester,
      ) async {
        when(() => feed.state).thenReturn(
          ProfileFeedState(
            videos: [
              video(1, hasPoster: true),
              video(
                2,
                hasPoster: true,
                contentWarningLabels: const ['flashing images'],
              ),
            ],
          ),
        );

        await pumpTab(tester);

        expect(find.byType(PassiveAuthThumbnailImage), findsOneWidget);
      });

      testWidgets('keeps a pending then warned creator poster covered', (
        tester,
      ) async {
        final labels = _CommunityLabels();
        when(() => feed.state).thenReturn(
          ProfileFeedState(
            videos: [for (var i = 1; i <= 7; i++) video(i, hasPoster: true)],
          ),
        );
        await pumpTab(
          tester,
          moreOverrides: [
            isFeatureEnabledProvider(
              FeatureFlag.communityContentWarnings,
            ).overrideWithValue(true),
            communityContentLabelRepositoryProvider.overrideWithValue(labels),
          ],
        );
        final second = find.bySemanticsLabel('Loop 2');
        void expectCovered({required int revealedPosters}) {
          expect(second, findsOneWidget);
          expect(
            find.byType(PassiveAuthThumbnailImage),
            findsNWidgets(revealedPosters),
          );
          expect(
            find.descendant(of: second, matching: find.byType(BlurhashDisplay)),
            findsNothing,
          );
          expect(
            find.descendant(
              of: second,
              matching: find.byType(PassiveAuthThumbnailImage),
            ),
            findsNothing,
          );
        }

        expectCovered(revealedPosters: 0);
        labels.second.complete({'nudity'});
        await tester.pump();
        await tester.pump();
        expectCovered(revealedPosters: 5);
        expect(
          labels.requested,
          unorderedEquals([
            for (var i = 1; i <= 6; i++) '$i' * 64,
          ]),
        );
      });

      testWidgets('no actions on the viewer themselves', (tester) async {
        await pumpTab(tester, pubkey: viewer);

        expect(find.byType(DivineButton), findsNothing);
        expect(find.byType(DivineIconButton), findsNothing);
        expect(find.text(l10n.desktopCreatorOpenProfile), findsOneWidget);
      });

      testWidgets('neither Follow nor Message for someone who does not accept '
          'them', (tester) async {
        await pumpTab(tester, canTarget: false);

        expect(find.text(l10n.profileFollowLabel), findsNothing);
        expect(find.text(l10n.profileMessageLabel), findsNothing);
      });

      testWidgets('no Message where the viewer may not write to them', (
        tester,
      ) async {
        await pumpTab(tester, isDmRestricted: true);

        expect(find.text(l10n.profileFollowLabel), findsOneWidget);
        expect(find.text(l10n.profileMessageLabel), findsNothing);
      });
    });

    group('interactions', () {
      testWidgets('Follow asks to follow the creator, for this video', (
        tester,
      ) async {
        await pumpTab(tester);

        await tester.tap(find.text(l10n.profileFollowLabel));
        await tester.pump();

        expect(
          verify(() => following.add(captureAny())).captured.single,
          isA<MyFollowingFollowRequested>()
              .having((event) => event.pubkey, 'pubkey', creator)
              .having((event) => event.targetVideoId, 'video', '1' * 64),
        );
      });

      testWidgets('counts the viewer when their follow shows in their list, '
          'and takes them back out when it is undone', (tester) async {
        final edits = StreamController<MyFollowingState>();
        addTearDown(edits.close);
        whenListen(
          following,
          edits.stream,
          initialState: const MyFollowingState(),
        );
        await pumpTab(tester);

        edits.add(
          MyFollowingState(
            followingPubkeys: [creator],
            hasLocalFollowEdit: true,
          ),
        );
        await tester.pump();
        edits.add(const MyFollowingState(hasLocalFollowEdit: true));
        await tester.pump();

        expect(
          verify(() => followers.add(captureAny())).captured,
          equals([
            isA<OthersFollowersIncrementRequested>().having(
              (event) => event.followerPubkey,
              'followerPubkey',
              viewer,
            ),
            isA<OthersFollowersDecrementRequested>().having(
              (event) => event.followerPubkey,
              'followerPubkey',
              viewer,
            ),
          ]),
        );
      });

      testWidgets('does not count a follow that only loaded with the list', (
        tester,
      ) async {
        whenListen(
          following,
          Stream.value(MyFollowingState(followingPubkeys: [creator])),
          initialState: const MyFollowingState(),
        );
        await pumpTab(tester);
        await tester.pump();

        expect(find.text(l10n.profileFollowingLabel), findsWidgets);
        verifyNever(() => followers.add(any()));
      });

      testWidgets('the count shown rises by one with a Follow made here, and '
          'comes back when it fails', (tester) async {
        final followRepository = _MockFollowRepository();
        final blocklist = _MockContentBlocklistRepository();
        when(() => blocklist.isBlocked(any())).thenReturn(false);
        when(() => followRepository.isFollowing(any())).thenReturn(false);
        when(
          () => followRepository.watchOthersFollowersCached(
            any(),
            forceRefresh: any(named: 'forceRefresh'),
          ),
        ).thenAnswer(
          (_) => Stream.value(
            CacheResult.live(FollowersSnapshot(pubkeys: friends, count: 41)),
          ),
        );
        final realFollowers = OthersFollowersBloc(
          followRepository: followRepository,
          contentBlocklistRepository: blocklist,
          currentUserPubkey: viewer,
        )..add(OthersFollowersListLoadRequested(creator));
        addTearDown(realFollowers.close);
        final edits = StreamController<MyFollowingState>();
        addTearDown(edits.close);
        whenListen(
          following,
          edits.stream,
          initialState: const MyFollowingState(),
        );
        await pumpTab(tester, followersBloc: realFollowers);
        await tester.pump();
        expect(find.text('41'), findsOneWidget);

        edits.add(
          MyFollowingState(
            followingPubkeys: [creator],
            hasLocalFollowEdit: true,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('42'), findsOneWidget);
        expect(find.text('41'), findsNothing);

        // The follow could not be published: the list takes it back.
        edits.add(
          const MyFollowingState(
            status: MyFollowingStatus.toggleFailure,
            hasLocalFollowEdit: true,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('41'), findsOneWidget);
        expect(find.text('42'), findsNothing);
      });

      testWidgets('Unfollow in More asks the list the Following button asks, '
          'so the count and a failure follow it the same way', (tester) async {
        final otherProfile = _MockOtherProfileBloc();
        when(() => otherProfile.state).thenReturn(const OtherProfileInitial());
        when(() => otherProfile.isBlocked).thenReturn(false);
        when(() => otherProfile.isFollowing).thenReturn(true);
        when(
          () => following.state,
        ).thenReturn(MyFollowingState(followingPubkeys: [creator]));
        final followRepository = _MockFollowRepository();
        when(() => followRepository.unfollow(any())).thenAnswer((_) async {});
        when(
          () => followRepository.localFollowEditStream,
        ).thenAnswer((_) => const Stream.empty());
        await pumpTab(
          tester,
          otherProfileBloc: otherProfile,
          followRepository: followRepository,
        );

        await tester.tap(find.bySemanticsLabel(l10n.profileMoreSemanticLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(
          find.textContaining(l10n.profileUnfollowDisplayName('')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(
          verify(() => following.add(captureAny())).captured.single,
          isA<MyFollowingUnfollowRequested>().having(
            (event) => event.pubkey,
            'pubkey',
            creator,
          ),
        );
        verifyNever(() => followRepository.unfollow(any()));
      });

      testWidgets('the count shown falls by one with an Unfollow made here, '
          'and comes back when it fails', (tester) async {
        final followRepository = _MockFollowRepository();
        final blocklist = _MockContentBlocklistRepository();
        when(() => blocklist.isBlocked(any())).thenReturn(false);
        when(() => followRepository.isFollowing(any())).thenReturn(true);
        when(
          () => followRepository.watchOthersFollowersCached(
            any(),
            forceRefresh: any(named: 'forceRefresh'),
          ),
        ).thenAnswer(
          (_) => Stream.value(
            CacheResult.live(FollowersSnapshot(pubkeys: friends, count: 41)),
          ),
        );
        final realFollowers = OthersFollowersBloc(
          followRepository: followRepository,
          contentBlocklistRepository: blocklist,
          currentUserPubkey: viewer,
        )..add(OthersFollowersListLoadRequested(creator));
        addTearDown(realFollowers.close);
        final edits = StreamController<MyFollowingState>();
        addTearDown(edits.close);
        whenListen(
          following,
          edits.stream,
          initialState: MyFollowingState(followingPubkeys: [creator]),
        );
        await pumpTab(tester, followersBloc: realFollowers);
        await tester.pump();
        expect(find.text('41'), findsOneWidget);

        edits.add(const MyFollowingState(hasLocalFollowEdit: true));
        await tester.pump();
        await tester.pump();

        expect(find.text('40'), findsOneWidget);
        expect(find.text('41'), findsNothing);

        // The unfollow could not be published: the list takes it back.
        edits.add(
          MyFollowingState(
            status: MyFollowingStatus.toggleFailure,
            followingPubkeys: [creator],
            hasLocalFollowEdit: true,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('41'), findsOneWidget);
        expect(find.text('40'), findsNothing);
      });

      testWidgets('the count follows an unfollow made here where Follow is not '
          'offered', (tester) async {
        final edits = StreamController<MyFollowingState>();
        addTearDown(edits.close);
        whenListen(
          following,
          edits.stream,
          initialState: MyFollowingState(followingPubkeys: [creator]),
        );
        await pumpTab(tester, canTarget: false);
        // The count's label says the same word; the button is not there.
        expect(find.text(l10n.profileFollowingLabel), findsOneWidget);

        edits.add(const MyFollowingState(hasLocalFollowEdit: true));
        await tester.pump();

        expect(
          verify(() => followers.add(captureAny())).captured.single,
          isA<OthersFollowersDecrementRequested>().having(
            (event) => event.followerPubkey,
            'followerPubkey',
            viewer,
          ),
        );
      });

      group('with the follow badge of the video beside it', () {
        /// The tab over the lists [DesktopStageCreator] makes for it, under
        /// the badge the video carries, which makes a list of its own.
        ///
        /// Returns the follow list all three share. It is made here, inside
        /// the test: a future made in `setUp` never completes for a widget
        /// test.
        Future<_FakeFollowRepository> pumpTabBesideBadge(
          WidgetTester tester,
        ) async {
          final follows = _FakeFollowRepository(
            followers: FollowersSnapshot(pubkeys: friends, count: 41),
          );
          final blocklist = _MockContentBlocklistRepository();
          when(() => blocklist.isBlocked(any())).thenReturn(false);
          final realFollowing = MyFollowingBloc(
            followRepository: follows,
            contentBlocklistRepository: blocklist,
            consumptionAnalytics: ConsumptionAnalyticsTracker(
              analytics: RecordingConsumptionAnalytics.new,
            ),
          )..add(const MyFollowingListLoadRequested());
          // Not awaited: awaited from a widget test, this close never returns.
          addTearDown(() => unawaited(realFollowing.close()));
          final realFollowers = OthersFollowersBloc(
            followRepository: follows,
            contentBlocklistRepository: blocklist,
            currentUserPubkey: viewer,
          )..add(OthersFollowersListLoadRequested(creator));
          addTearDown(realFollowers.close);
          await pumpTab(
            tester,
            followingBloc: realFollowing,
            followersBloc: realFollowers,
            followRepository: follows,
            beside: VideoFollowButton(pubkey: creator, videoId: '1' * 64),
            moreOverrides: [
              contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
            ],
          );
          await tester.pump();
          return follows;
        }

        testWidgets('the count shown rises by one with a follow made on the '
            'badge, and stays once it is published', (tester) async {
          final follows = await pumpTabBesideBadge(tester);
          expect(find.text('41'), findsOneWidget);

          await tester.tap(find.byType(DivineFollowButton));
          await tester.pump();
          await tester.pump();

          expect(follows.isFollowing(creator), isTrue);
          expect(find.text('42'), findsOneWidget);
          expect(find.text('41'), findsNothing);

          follows.publish.complete();
          await tester.pump();
          await tester.pump();

          expect(find.text('42'), findsOneWidget);
        });

        testWidgets('the count comes back when the follow made on the badge '
            'fails', (tester) async {
          final follows = await pumpTabBesideBadge(tester);
          await tester.tap(find.byType(DivineFollowButton));
          await tester.pump();
          await tester.pump();
          expect(find.text('42'), findsOneWidget);

          // The follow could not be published: the list takes it back.
          follows.publish.completeError(Exception('publish failed'));
          await tester.pump();
          await tester.pump();

          expect(follows.isFollowing(creator), isFalse);
          expect(find.text('41'), findsOneWidget);
          expect(find.text('42'), findsNothing);
        });

        testWidgets('does not count a follow that only arrived with the '
            'list', (tester) async {
          final follows = await pumpTabBesideBadge(tester);
          expect(find.text('41'), findsOneWidget);

          follows.loadList([creator]);
          await tester.pump();
          await tester.pump();

          // The list reached the tab: its button says so.
          expect(
            find.widgetWithText(DivineButton, l10n.profileFollowingLabel),
            findsOneWidget,
          );
          expect(find.text('41'), findsOneWidget);
          expect(find.text('42'), findsNothing);
        });
      });

      testWidgets('asks before it unfollows', (tester) async {
        when(
          () => following.state,
        ).thenReturn(MyFollowingState(followingPubkeys: [creator]));
        await pumpTab(tester);

        // The count's label and the button say the same word.
        await tester.tap(
          find.widgetWithText(DivineButton, l10n.profileFollowingLabel),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('valentinaaa?'), findsOneWidget);
        verifyNever(() => following.add(any()));
      });
    });
  });
}
