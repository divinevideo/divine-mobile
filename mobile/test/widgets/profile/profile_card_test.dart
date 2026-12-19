import 'dart:async';

import 'package:badge_repository/badge_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show EventKind;
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/feed_repository_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/profile_visits_repository_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/repositories/community_content_label_repository.dart';
import 'package:openvine/repositories/profile_visits_repository.dart';
import 'package:openvine/router/profile_card_expansion_page.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/services/seen_videos_service.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/profile/follow_from_profile_button.dart';
import 'package:openvine/widgets/profile/profile_badge_chip.dart';
import 'package:openvine/widgets/profile/profile_card.dart';
import 'package:openvine/widgets/profile/profile_card_expansion.dart';
import 'package:openvine/widgets/profile/profile_header_stats_row.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/badge_fixtures.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockBadgeRepository extends Mock implements BadgeRepository {}

class _MockProfileVisitsRepository extends Mock
    implements ProfileVisitsRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockSeenVideosService extends Mock implements SeenVideosService {}

class _MockFeedRepository extends Mock implements FeedRepository {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockCommunityContentLabelRepository extends Mock
    implements CommunityContentLabelRepository {}

class _FakeVideoEvent extends Fake implements VideoEvent {}

final String _viewer = testPubkeyFromSeed(1);
final String _author = testPubkeyFromSeed(2);
final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

void main() {
  setUpAll(() => registerFallbackValue(_FakeVideoEvent()));

  group('showProfileCard', () {
    late _MockBadgeRepository badges;
    late _MockContentBlocklistRepository blocklist;
    late MockProfileRepository profiles;
    late MockFollowRepository follows;
    late _MockProfileVisitsRepository visits;
    late _MockVideosRepository videos;
    late _MockSeenVideosService watchHistory;
    late GoRouter router;
    late ValueNotifier<bool> playerShown;
    late Object? playedExtra;

    setUp(() {
      visits = _MockProfileVisitsRepository();
      videos = _MockVideosRepository();
      watchHistory = _MockSeenVideosService();
      playedExtra = null;
      when(() => visits.lastVisit(any())).thenAnswer((_) async => null);
      badges = _MockBadgeRepository();
      blocklist = _MockContentBlocklistRepository();
      profiles = createMockProfileRepository();
      follows = createMockFollowRepository();
    });

    void stubBadges({
      required bool viewerHasBadges,
      List<String> shown = const [],
    }) {
      when(() => badges.isKnownBadgeCreator).thenReturn(false);
      when(
        () => badges.hasCreatedBadges(),
      ).thenAnswer((_) async => viewerHasBadges);
      when(
        () => badges.watchAcceptedBadgesForProfile(
          any(),
          showing: any(named: 'showing'),
        ),
      ).thenAnswer(
        (_) => Stream.value([
          for (final (index, name) in shown.indexed) _badge(name, index + 1),
        ]),
      );
    }

    void stubBlocklist({bool isBlocked = false}) {
      when(() => blocklist.isBlocked(any())).thenReturn(isBlocked);
      when(() => blocklist.canUnblock(any())).thenReturn(isBlocked);
      when(() => blocklist.hasBlockedUs(any())).thenReturn(false);
      when(() => blocklist.hasMutedUs(any())).thenReturn(false);
      when(() => blocklist.shouldFilterFromFeeds(any())).thenReturn(false);
      when(() => blocklist.currentState).thenReturn(ContentPolicyState.empty());
      when(
        () => blocklist.blockUser(
          any(),
          ourPubkey: any(named: 'ourPubkey'),
        ),
      ).thenAnswer((_) async => true);
    }

    void stubProfile({String? about}) {
      final profile = UserProfile(
        pubkey: _author,
        displayName: 'Valentina',
        about: about,
        rawData: const {},
        createdAt: DateTime(2026),
        eventId: 'a' * 64,
      );
      when(
        () => profiles.getCachedProfile(pubkey: any(named: 'pubkey')),
      ).thenAnswer((_) async => profile);
      when(
        () => profiles.fetchFreshProfile(pubkey: any(named: 'pubkey')),
      ).thenAnswer((_) async => profile);
      when(
        () => profiles.fetchRawProfileForDisplay(pubkey: any(named: 'pubkey')),
      ).thenAnswer((_) async => null);
      when(() => profiles.isVanished(any())).thenReturn(false);
      when(
        () => profiles.watchProfile(pubkey: any(named: 'pubkey')),
      ).thenAnswer((_) => Stream.value(profile));
      when(
        () => follows.watchOthersFollowersCached(
          any(),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) => const Stream.empty());
    }

    /// Stubs [count] videos posted since [lastVisit], newest first. The video
    /// at an index in [warnLabels] or [contentWarningLabels] carries those
    /// labels, and every video has a picture when [withThumbnails] is set.
    void stubNewVideos({
      required DateTime lastVisit,
      required int count,
      bool withThumbnails = false,
      Map<int, List<String>> warnLabels = const {},
      Map<int, List<String>> contentWarningLabels = const {},
    }) {
      when(() => visits.lastVisit(_author)).thenAnswer((_) async => lastVisit);
      when(() => watchHistory.initialize()).thenAnswer((_) async {});
      when(() => watchHistory.lastSeenAt(any())).thenReturn(null);
      when(
        () => videos.watchVideosByAuthors(
          authorPubkeys: [_author],
          limit: any(named: 'limit'),
        ),
      ).thenAnswer(
        (_) => Stream.value([
          for (var i = 0; i < count; i++)
            VideoEvent(
              id: badgeTestEventId(500 + i),
              pubkey: _author,
              createdAt:
                  lastVisit
                      .add(Duration(minutes: count - i))
                      .millisecondsSinceEpoch ~/
                  1000,
              content: '',
              timestamp: lastVisit,
              thumbnailUrl: withThumbnails
                  ? 'https://example.com/new-$i.jpg'
                  : null,
              warnLabels: warnLabels[i] ?? const [],
              contentWarningLabels: contentWarningLabels[i] ?? const [],
            ),
        ]),
      );
    }

    Future<void> openCard(
      WidgetTester tester, {
      bool isVanished = false,
      bool isConnecting = false,
      bool reducesMotion = false,
      List<Override> overrides = const [],
    }) async {
      playerShown = ValueNotifier(true);
      addTearDown(playerShown.dispose);
      router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: Center(
                child: ValueListenableBuilder(
                  valueListenable: playerShown,
                  // As a feed refresh replaces the item under the card.
                  builder: (_, shown, _) => shown
                      ? Builder(
                          builder: (context) => TextButton(
                            onPressed: () => unawaited(
                              showProfileCard(context, pubkey: _author),
                            ),
                            child: const Text('player'),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/elsewhere',
            builder: (_, _) => const Scaffold(body: Text('elsewhere')),
          ),
          GoRoute(
            path: '/profile-view/:npub',
            pageBuilder: (_, state) => ProfileCardExpansionPage(
              key: state.pageKey,
              expansion: state.extra! as ProfileCardExpansion,
              child: const Scaffold(
                body: Align(
                  alignment: Alignment.topCenter,
                  child: Text('full profile'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: RoutePaths.pooledFullscreenVideoFeed,
            builder: (_, state) {
              playedExtra = state.extra;
              return const Scaffold(body: Text('video player'));
            },
          ),
          GoRoute(
            path: '/badges/award-to/:npub',
            builder: (_, _) => const Scaffold(body: Text('award screen')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        testProviderScope(
          mockAuthService: createMockAuthService(
            authState: AuthState.authenticated,
            currentPublicKeyHex: _viewer,
          ),
          nostrSession: NostrSessionReadiness.identityKnown(pubkey: _viewer),
          mockProfileRepository: isConnecting ? null : profiles,
          mockFollowRepository: follows,
          additionalOverrides: [
            // Until the relays connect only the read-only one exists.
            if (isConnecting) ...[
              profileRepositoryProvider.overrideWithValue(null),
              profileReadRepositoryProvider.overrideWithValue(profiles),
            ],
            badgeRepositoryProvider.overrideWithValue(badges),
            profileVisitsRepositoryProvider.overrideWithValue(visits),
            videosRepositoryProvider.overrideWithValue(videos),
            seenVideosServiceProvider.overrideWithValue(watchHistory),
            feedRepositoryProvider.overrideWithValue(_MockFeedRepository()),
            contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
            if (isVanished)
              profileVanishedProvider(_author).overrideWith((ref) => true),
            userProfileStatsReactiveProvider.overrideWith(
              (ref, pubkey) => Stream.value(
                ProfileStats(
                  pubkey: pubkey,
                  videoCount: 3,
                  totalLikes: 12,
                  followers: 8,
                  following: 31,
                  totalViews: 214,
                  lastUpdated: DateTime(2026),
                ),
              ),
            ),
            ...overrides,
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(disableAnimations: reducesMotion),
              child: child!,
            ),
          ),
        ),
      );
      await tester.tap(find.text('player'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileCard), findsOneWidget);
    }

    group('renders', () {
      testWidgets('the name, bio, stats and badges', (tester) async {
        stubBadges(viewerHasBadges: false, shown: ['Open Mic Hero']);
        stubBlocklist();
        stubProfile(about: 'Meeting one neighbor a day.');

        await openCard(tester);

        expect(find.text('Valentina'), findsOneWidget);
        expect(
          find.textContaining('Meeting one neighbor', findRichText: true),
          findsOneWidget,
        );
        expect(find.byType(ProfileHeaderStatsRow), findsOneWidget);
        expect(find.text('Open Mic Hero'), findsOneWidget);
      });

      testWidgets('Award a badge first, for a viewer who has made one', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: true, shown: ['Open Mic Hero']);
        stubBlocklist();
        stubProfile();

        await openCard(tester);

        final award = tester.getTopLeft(find.text(_l10n.profileCardAwardBadge));
        final shown = tester.getTopLeft(find.text('Open Mic Hero'));
        expect(award.dx, lessThan(shown.dx));
      });

      testWidgets('Award a badge even when this person has no badges', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: true);
        stubBlocklist();
        stubProfile();

        await openCard(tester);

        expect(find.text(_l10n.profileCardAwardBadge), findsOneWidget);
      });

      testWidgets('no Award a badge for a viewer who has made none', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false, shown: ['Open Mic Hero']);
        stubBlocklist();
        stubProfile();

        await openCard(tester);

        expect(find.text(_l10n.profileCardAwardBadge), findsNothing);
        expect(find.byType(ProfileBadgeChip), findsOneWidget);
      });

      testWidgets(
        'no Follow or Award a badge for an author who blocked or muted the '
        'viewer, while the rest of the card shows',
        (tester) async {
          stubBadges(viewerHasBadges: true, shown: ['Open Mic Hero']);
          stubBlocklist();
          stubProfile();

          await openCard(
            tester,
            overrides: [
              canTargetUserProvider(_author).overrideWithValue(false),
            ],
          );

          expect(find.byType(FollowFromProfileButtonView), findsNothing);
          expect(find.text(_l10n.profileCardAwardBadge), findsNothing);
          expect(find.text('Valentina'), findsOneWidget);
          expect(find.byType(ProfileBadgeChip), findsOneWidget);
          expect(
            find.text(_l10n.inboxConversationViewProfileButton),
            findsOneWidget,
          );
        },
      );

      testWidgets('a deleted account without stats, badges or Follow', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: true, shown: ['Open Mic Hero']);
        stubBlocklist();
        stubProfile(about: 'Meeting one neighbor a day.');

        await openCard(tester, isVanished: true);

        expect(find.text(_l10n.profileDeletedAccountName), findsOneWidget);
        expect(find.text('Valentina'), findsNothing);
        expect(find.byType(ProfileHeaderStatsRow), findsNothing);
        expect(find.text(_l10n.profileCardAwardBadge), findsNothing);
        expect(find.text(_l10n.profileFollowLabel), findsNothing);
      });

      testWidgets('without overflow at a large text size', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.physicalSize = const Size(375 * 3, 667 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        stubBadges(viewerHasBadges: true, shown: ['Open Mic Hero']);
        stubBlocklist();
        stubProfile(about: 'Meeting one neighbor a day. ' * 12);

        await openCard(tester);

        expect(tester.takeException(), isNull);
      });
    });

    group('before the relays connect', () {
      testWidgets('is already filled in', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile(about: 'Meeting one neighbor a day.');

        await openCard(tester, isConnecting: true);

        expect(find.byType(BrandedLoadingIndicator), findsNothing);
        expect(find.text('Valentina'), findsOneWidget);
        expect(find.byType(ProfileHeaderStatsRow), findsOneWidget);
        expect(find.byType(FollowFromProfileButtonView), findsOneWidget);
      });

      testWidgets('reads badges and new videos again once they do', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        final lastVisit = DateTime(2026, 12);
        stubNewVideos(lastVisit: lastVisit, count: 0);
        await openCard(tester, isConnecting: true);
        expect(find.text(_l10n.profileCardAwardBadge), findsNothing);

        stubBadges(viewerHasBadges: true, shown: ['Open Mic Hero']);
        stubNewVideos(lastVisit: lastVisit, count: 2);
        final client = createMockNostrService();
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(_viewer);
        ProviderScope.containerOf(tester.element(find.byType(ProfileCard)))
            .read(nostrSessionProvider.notifier)
            .update(
              NostrSessionReadiness.nostrReady(
                pubkey: _viewer,
                client: client,
              ),
            );
        await tester.pumpAndSettle();

        expect(find.text(_l10n.profileCardAwardBadge), findsOneWidget);
        expect(find.text('Open Mic Hero'), findsOneWidget);
        expect(find.text(_l10n.exploreNewVideosCount(2)), findsOneWidget);
      });

      testWidgets('looks for no new videos of a blocked person once they do', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist(isBlocked: true);
        stubProfile();
        stubNewVideos(lastVisit: DateTime(2026, 12), count: 2);
        await openCard(tester, isConnecting: true);

        final client = createMockNostrService();
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(_viewer);
        ProviderScope.containerOf(tester.element(find.byType(ProfileCard)))
            .read(nostrSessionProvider.notifier)
            .update(
              NostrSessionReadiness.nostrReady(
                pubkey: _viewer,
                client: client,
              ),
            );
        await tester.pumpAndSettle();

        expect(find.byType(ProfileCard), findsOneWidget);
        verifyNever(
          () => videos.watchVideosByAuthors(
            authorPubkeys: any(named: 'authorPubkeys'),
            limit: any(named: 'limit'),
          ),
        );
      });
    });

    group('new videos', () {
      testWidgets('shows how many, and since when', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        stubNewVideos(
          lastVisit: DateTime.now().subtract(const Duration(days: 9)),
          count: 3,
        );

        await openCard(tester);

        expect(find.text(_l10n.exploreNewVideosCount(3)), findsOneWidget);
        expect(find.text(_l10n.profileCardSinceLastVisit(9)), findsOneWidget);
      });

      testWidgets('opening the card is not a visit', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        stubNewVideos(lastVisit: DateTime(2026, 12), count: 2);

        await openCard(tester);

        expect(find.text(_l10n.exploreNewVideosCount(2)), findsOneWidget);
        verifyNever(
          () => visits.recordVisit(any(), at: any(named: 'at')),
        );
      });

      testWidgets('withholds the picture of a video with a content warning', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        stubNewVideos(
          lastVisit: DateTime(2026, 12),
          count: 2,
          withThumbnails: true,
          warnLabels: {
            0: ['nudity'],
          },
        );

        await openCard(tester);

        expect(find.text(_l10n.exploreNewVideosCount(2)), findsOneWidget);
        final thumbnails = tester.widgetList<VideoThumbnailWidget>(
          find.byType(VideoThumbnailWidget),
        );
        expect(thumbnails.map((t) => t.video.id), [badgeTestEventId(501)]);
      });

      testWidgets(
        'withholds the picture of a video whose creator warning has a reason '
        'Divine has no label for',
        (tester) async {
          stubBadges(viewerHasBadges: false);
          stubBlocklist();
          stubProfile();
          stubNewVideos(
            lastVisit: DateTime(2026, 12),
            count: 2,
            withThumbnails: true,
            contentWarningLabels: {
              1: ['flashing images'],
            },
          );

          await openCard(tester);

          final thumbnails = tester.widgetList<VideoThumbnailWidget>(
            find.byType(VideoThumbnailWidget),
          );
          expect(thumbnails.map((t) => t.video.id), [badgeTestEventId(500)]);
        },
      );

      testWidgets(
        'fetches the community warnings of the videos it shows and withholds '
        'a warned picture once one arrives',
        (tester) async {
          final communityLabels = _MockCommunityContentLabelRepository();
          final warned = Completer<Set<String>>();
          when(() => communityLabels.communityLabelsForVideo(any())).thenAnswer(
            (invocation) {
              final video = invocation.positionalArguments.single as VideoEvent;
              return video.id == badgeTestEventId(500)
                  ? warned.future
                  : Future.value(const <String>{});
            },
          );
          stubBadges(viewerHasBadges: false);
          stubBlocklist();
          stubProfile();
          stubNewVideos(
            lastVisit: DateTime(2026, 12),
            count: 2,
            withThumbnails: true,
          );

          await openCard(
            tester,
            overrides: [
              isFeatureEnabledProvider(
                FeatureFlag.communityContentWarnings,
              ).overrideWithValue(true),
              communityContentLabelRepositoryProvider.overrideWithValue(
                communityLabels,
              ),
            ],
          );
          expect(find.byType(VideoThumbnailWidget), findsNWidgets(2));

          warned.complete({'nudity'});
          await tester.pumpAndSettle();

          final thumbnails = tester.widgetList<VideoThumbnailWidget>(
            find.byType(VideoThumbnailWidget),
          );
          expect(thumbnails.map((t) => t.video.id), [badgeTestEventId(501)]);
        },
      );

      testWidgets('shows no row when nothing is new', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        stubNewVideos(lastVisit: DateTime(2026, 12), count: 0);

        await openCard(tester);

        expect(find.byType(VideoThumbnailWidget), findsNothing);
      });

      testWidgets('shows no row for someone never visited', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();

        await openCard(tester);

        expect(find.byType(VideoThumbnailWidget), findsNothing);
        verifyNever(
          () => videos.watchVideosByAuthors(
            authorPubkeys: any(named: 'authorPubkeys'),
            limit: any(named: 'limit'),
          ),
        );
      });

      testWidgets('shows no row for a blocked person', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist(isBlocked: true);
        stubProfile();
        stubNewVideos(lastVisit: DateTime(2026, 12), count: 2);

        await openCard(tester);

        expect(find.byType(VideoThumbnailWidget), findsNothing);
      });

      testWidgets('plays only those videos', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        stubNewVideos(lastVisit: DateTime(2026, 12), count: 2);
        await openCard(tester);

        await tester.tap(find.text(_l10n.exploreNewVideosCount(2)));
        await tester.pumpAndSettle();

        expect(find.text('video player'), findsOneWidget);
        expect(find.byType(ProfileCard), findsNothing);
        final args = playedExtra! as PooledFullscreenVideoFeedArgs;
        expect(
          (args.source as VideoListViewSource).videos.map((v) => v.id),
          [badgeTestEventId(500), badgeTestEventId(501)],
        );
        expect(args.contextTitle, 'Valentina');
      });
    });

    group('navigation', () {
      final viewProfileButton = find.text(
        _l10n.inboxConversationViewProfileButton,
      );

      testWidgets('View profile closes the card for the full profile', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        await tester.tap(find.text(_l10n.inboxConversationViewProfileButton));
        await tester.pumpAndSettle();

        expect(find.text('full profile'), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();
        expect(find.byType(ProfileCard), findsNothing);
      });

      testWidgets('tapping the avatar opens the full profile', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        await tester.tap(find.byType(UserAvatar));
        await tester.pumpAndSettle();

        expect(find.text('full profile'), findsOneWidget);
        expect(find.byType(ProfileCard), findsNothing);
      });

      testWidgets('opens the profile after the video under it is gone', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        playerShown.value = false;
        await tester.pump();
        await tester.tap(viewProfileButton);
        await tester.pumpAndSettle();

        expect(find.text('full profile'), findsOneWidget);
      });

      testWidgets(
        'opens the profile with reduced motion after the video under it is '
        'gone',
        (tester) async {
          stubBadges(viewerHasBadges: false);
          stubBlocklist();
          stubProfile();
          await openCard(tester, reducesMotion: true);

          playerShown.value = false;
          await tester.pump();
          await tester.tap(viewProfileButton);
          await tester.pumpAndSettle();

          expect(find.text('full profile'), findsOneWidget);
        },
      );

      testWidgets('awards a badge after the video under it is gone', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: true);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        playerShown.value = false;
        await tester.pump();
        await tester.tap(find.text(_l10n.profileCardAwardBadge));
        await tester.pumpAndSettle();

        expect(find.text('award screen'), findsOneWidget);
      });

      testWidgets('plays the new videos after the video under it is gone', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        stubNewVideos(lastVisit: DateTime(2026, 12), count: 2);
        await openCard(tester);

        playerShown.value = false;
        await tester.pump();
        await tester.tap(find.text(_l10n.exploreNewVideosCount(2)));
        await tester.pumpAndSettle();

        expect(find.text('video player'), findsOneWidget);
      });

      testWidgets('the name takes taps beside it too', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);
        final name = tester.getRect(find.text('Valentina'));

        await tester.tapAt(name.centerRight + const Offset(40, 0));
        await tester.pumpAndSettle();

        expect(find.text('full profile'), findsOneWidget);
      });

      testWidgets('tapping the name opens the full profile', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        await tester.tap(find.text('Valentina'));
        await tester.pumpAndSettle();

        expect(find.text('full profile'), findsOneWidget);
        expect(find.byType(ProfileCard), findsNothing);
      });

      testWidgets('swiping up opens the full profile', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        await tester.fling(find.text('Valentina'), const Offset(0, -120), 800);
        await tester.pumpAndSettle();

        expect(find.text('full profile'), findsOneWidget);
      });

      testWidgets('the card follows the finger up', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);
        final name = find.text('Valentina');
        final restingTop = tester.getTopLeft(name).dy;

        final finger = await tester.startGesture(tester.getCenter(name));
        await finger.moveBy(const Offset(0, -kTouchSlop - 1));
        await finger.moveBy(const Offset(0, -50));
        await tester.pump();

        expect(tester.getTopLeft(name).dy, closeTo(restingTop - 50, 1));
        await finger.up();
        await tester.pumpAndSettle();
      });

      testWidgets('letting go early puts the card back', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);
        final name = find.text('Valentina');
        final restingTop = tester.getTopLeft(name).dy;

        await tester.timedDrag(
          name,
          const Offset(0, -60),
          const Duration(seconds: 1),
        );
        await tester.pumpAndSettle();

        expect(find.text('full profile'), findsNothing);
        expect(tester.getTopLeft(name).dy, restingTop);
      });

      testWidgets('a slow drag far enough opens the full profile', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        await tester.timedDrag(
          find.text('Valentina'),
          const Offset(0, -140),
          const Duration(seconds: 1),
        );
        await tester.pumpAndSettle();

        expect(find.text('full profile'), findsOneWidget);
        expect(find.byType(ProfileCard), findsNothing);
      });

      testWidgets('the profile fades in without moving', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);
        final profile = find.text('full profile');
        double opacity() => tester
            .widget<Opacity>(
              find.ancestor(of: profile, matching: find.byType(Opacity)).first,
            )
            .opacity;

        await tester.tap(find.text(_l10n.inboxConversationViewProfileButton));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(opacity(), lessThan(0.1));
        final early = tester.getTopLeft(profile);

        await tester.pump(const Duration(milliseconds: 120));
        expect(opacity(), inExclusiveRange(0.1, 1));
        final halfway = tester.getTopLeft(profile);

        await tester.pumpAndSettle();
        final landed = tester.getTopLeft(profile);
        expect(early.dy, moreOrLessEquals(landed.dy, epsilon: 0.01));
        expect(halfway.dy, moreOrLessEquals(landed.dy, epsilon: 0.01));
      });

      testWidgets('following the finger does not lay the card out again', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);
        final name = find.text('Valentina');
        final card = tester.renderObject<RenderBox>(find.byType(ProfileCard));
        final restingConstraints = card.constraints;
        final restingTop = tester.getTopLeft(name).dy;

        final finger = await tester.startGesture(tester.getCenter(name));
        await finger.moveBy(const Offset(0, -kTouchSlop - 1));
        await finger.moveBy(const Offset(0, -50));
        await tester.pump();

        expect(tester.getTopLeft(name).dy, lessThan(restingTop));
        expect(card.constraints, restingConstraints);
        await finger.up();
        await tester.pumpAndSettle();
      });

      testWidgets('going back before it has grown gives the card back', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);
        final restingTop = tester.getTopLeft(find.text('Valentina')).dy;

        await tester.timedDrag(
          find.text('Valentina'),
          const Offset(0, -140),
          const Duration(seconds: 1),
        );
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('full profile'), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();

        expect(find.text('full profile'), findsNothing);
        expect(find.byType(ProfileCard), findsOneWidget);
        expect(tester.getTopLeft(find.text('Valentina')).dy, restingTop);

        await tester.tap(find.text(_l10n.inboxConversationViewProfileButton));
        await tester.pumpAndSettle();
        expect(find.text('full profile'), findsOneWidget);
      });

      testWidgets('with reduced motion nothing grows', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester, reducesMotion: true);

        await tester.tap(find.text(_l10n.inboxConversationViewProfileButton));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.getTopLeft(find.text('full profile')).dy, lessThan(100));
        expect(tester.getTopLeft(find.byType(Scaffold).last), Offset.zero);

        await tester.pumpAndSettle();
        expect(find.byType(ProfileCard), findsNothing);
        router.pop();
        await tester.pumpAndSettle();
        expect(find.text('player'), findsOneWidget);
        expect(find.text('full profile'), findsNothing);
      });

      testWidgets('swiping down only closes the card', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        await tester.fling(find.text('Valentina'), const Offset(0, 300), 1500);
        await tester.pumpAndSettle();

        expect(find.byType(ProfileCard), findsNothing);
        expect(find.text('player'), findsOneWidget);
      });

      testWidgets('Award a badge opens the award screen for this person', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: true);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        await tester.tap(find.text(_l10n.profileCardAwardBadge));
        await tester.pumpAndSettle();

        expect(find.text('award screen'), findsOneWidget);
      });

      testWidgets('a pushed screen gives the card back', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        unawaited(router.push('/elsewhere'));
        await tester.pumpAndSettle();
        expect(find.text('elsewhere'), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();

        expect(find.byType(ProfileCard), findsOneWidget);
      });

      testWidgets('leaving the page under the card closes it', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        router.go('/elsewhere');
        await tester.pumpAndSettle();

        expect(find.text('elsewhere'), findsOneWidget);
        expect(find.byType(ProfileCard), findsNothing);
      });
    });

    group('More menu', () {
      Future<void> openMenu(WidgetTester tester) async {
        await tester.tap(
          find.bySemanticsIdentifier(SemanticIds.profileMoreButton),
        );
        await tester.pumpAndSettle();
      }

      final back = find.byWidgetPredicate(
        (widget) =>
            widget is DivineIconButton &&
            widget.icon == DivineIconName.caretLeft,
      );
      final viewProfile = find.text(_l10n.inboxConversationViewProfileButton);
      final blockRow = find.text(_l10n.profileBlockDisplayName('Valentina'));

      testWidgets('turns the card into the menu, in the same sheet', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        await openMenu(tester);

        expect(find.byType(VineBottomSheet), findsOneWidget);
        expect(find.text('Valentina'), findsOneWidget);
        expect(blockRow, findsOneWidget);
        expect(viewProfile, findsNothing);
      });

      testWidgets('Back returns to the card', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);
        await openMenu(tester);

        await tester.tap(back);
        await tester.pumpAndSettle();

        expect(viewProfile, findsOneWidget);
        expect(blockRow, findsNothing);
      });

      testWidgets('the system back returns to the card, then closes it', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);
        await openMenu(tester);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(viewProfile, findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(ProfileCard), findsNothing);
        expect(find.text('player'), findsOneWidget);
      });

      testWidgets('asks before blocking on a third page', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);
        await openMenu(tester);

        await tester.tap(blockRow);
        await tester.pumpAndSettle();
        expect(find.byType(VineBottomSheet), findsOneWidget);
        expect(
          find.text(_l10n.profileBlockTitle('Valentina')),
          findsOneWidget,
        );

        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(blockRow, findsOneWidget);
      });

      testWidgets('swiping the menu up opens nothing', (tester) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);
        await openMenu(tester);

        await tester.fling(blockRow, const Offset(0, -120), 800);
        await tester.pumpAndSettle();

        expect(find.text('full profile'), findsNothing);
        expect(blockRow, findsOneWidget);
      });

      testWidgets('fits a small screen at a large text size', (tester) async {
        tester.view.physicalSize = const Size(320 * 2, 568 * 2);
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);
        await openMenu(tester);

        expect(tester.takeException(), isNull);
        await tester.ensureVisible(blockRow);
        await tester.pumpAndSettle();
        await tester.tap(blockRow);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    });

    group('interactions', () {
      testWidgets('a chip takes taps across a 48dp box', (tester) async {
        stubBadges(viewerHasBadges: true);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        final chip = tester.getRect(find.text(_l10n.profileCardAwardBadge));
        await tester.tapAt(chip.center - const Offset(0, 22));
        await tester.pumpAndSettle();

        expect(find.text('award screen'), findsOneWidget);
      });

      testWidgets('the menu leaves Award a badge to the card', (tester) async {
        stubBadges(viewerHasBadges: true);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        await tester.tap(
          find.bySemanticsIdentifier(SemanticIds.profileMoreButton),
        );
        await tester.pumpAndSettle();

        // The name, so the menu is not talking about a generic "user".
        expect(
          find.text(_l10n.profileBlockDisplayName('Valentina')),
          findsOneWidget,
        );
        expect(
          find.text(_l10n.profileAwardBadgeDisplayName('Valentina')),
          findsNothing,
        );
      });

      testWidgets('blocking closes the card and says so on the page', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        await tester.tap(
          find.bySemanticsIdentifier(SemanticIds.profileMoreButton),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(_l10n.profileBlockDisplayName('Valentina')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(_l10n.profileBlockConfirmButton('Valentina')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ProfileCard), findsNothing);
        expect(
          find.text(_l10n.profileBlockedUser('Valentina')),
          findsOneWidget,
        );
      });

      testWidgets('an unblock while the card is open says so on the card', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist(isBlocked: true);
        stubProfile();
        when(() => blocklist.unblockUser(any())).thenAnswer((_) async => true);
        await openCard(tester);

        await tester.tap(
          find.bySemanticsIdentifier(SemanticIds.profileMoreButton),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(_l10n.profileUnblockDisplayName('Valentina')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(_l10n.profileUnblockButton));
        await tester.pumpAndSettle();

        // On the sheet, not on the page it covers.
        expect(
          find.ancestor(
            of: find.text(_l10n.profileUnblockedUser('Valentina')),
            matching: find.byType(BottomSheet),
          ),
          findsOneWidget,
        );
      });

      testWidgets('an unblock finished after the card closed still says so', (
        tester,
      ) async {
        stubBadges(viewerHasBadges: false);
        stubBlocklist(isBlocked: true);
        stubProfile();
        final unblocked = Completer<bool>();
        when(
          () => blocklist.unblockUser(any()),
        ).thenAnswer((_) => unblocked.future);
        await openCard(tester);

        await tester.tap(
          find.bySemanticsIdentifier(SemanticIds.profileMoreButton),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(_l10n.profileUnblockDisplayName('Valentina')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(_l10n.profileUnblockButton));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(ProfileCard), findsNothing);

        unblocked.complete(true);
        await tester.pumpAndSettle();

        expect(
          find.text(_l10n.profileUnblockedUser('Valentina')),
          findsOneWidget,
        );
      });

      testWidgets(
        'an unblock that lands after the card was rebuilt still says so on '
        'the card',
        (tester) async {
          stubBadges(viewerHasBadges: false);
          stubBlocklist(isBlocked: true);
          stubProfile();
          final unblocked = Completer<bool>();
          when(
            () => blocklist.unblockUser(any()),
          ).thenAnswer((_) => unblocked.future);
          await openCard(tester);
          final cardView = tester.state(find.byType(ProfileCardView));

          await tester.tap(
            find.bySemanticsIdentifier(SemanticIds.profileMoreButton),
          );
          await tester.pumpAndSettle();
          await tester.tap(
            find.text(_l10n.profileUnblockDisplayName('Valentina')),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(_l10n.profileUnblockButton));
          await tester.pumpAndSettle();
          // The card's blocs are keyed on the signed-in key among others, so
          // changing it rebuilds the view that started the unblock.
          ProviderScope.containerOf(tester.element(find.byType(ProfileCard)))
              .read(nostrSessionProvider.notifier)
              .update(
                NostrSessionReadiness.identityKnown(
                  pubkey: testPubkeyFromSeed(3),
                ),
              );
          await tester.pumpAndSettle();
          expect(cardView.mounted, isFalse);
          expect(find.byType(ProfileCard), findsOneWidget);

          unblocked.complete(true);
          await tester.pumpAndSettle();

          expect(
            find.ancestor(
              of: find.text(_l10n.profileUnblockedUser('Valentina')),
              matching: find.byType(BottomSheet),
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets('copying the key confirms it on the card itself', (
        tester,
      ) async {
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (_) async => null,
        );
        addTearDown(
          () =>
              messenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );
        stubBadges(viewerHasBadges: false);
        stubBlocklist();
        stubProfile();
        await openCard(tester);

        await tester.tap(
          find.bySemanticsIdentifier(SemanticIds.profileMoreButton),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(_l10n.profileCopyPublicKey));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final receipt = tester.getRect(find.text(_l10n.profilePublicKeyCopied));
        final card = tester.getRect(find.byType(ProfileCard));
        expect(receipt.top, greaterThan(card.top));
        await tester.pumpAndSettle(const Duration(seconds: 5));
      });
    });
  });
}

ProfileBadgeViewData _badge(String name, int seed) {
  final issuer = badgeTestPubkey(2);
  final coordinate = '30009:$issuer:badge-$seed';
  return ProfileBadgeViewData(
    badge: Nip58ProfileBadgeRef(
      definitionCoordinate: coordinate,
      awardEventId: badgeTestEventId(seed),
    ),
    award: Nip58BadgeAward(
      event: badgeTestEvent(
        id: badgeTestEventId(seed),
        pubkey: issuer,
        kind: EventKind.badgeAward,
      ),
      definitionCoordinate: coordinate,
      recipientPubkeys: [_author],
    ),
    definition: Nip58BadgeDefinition(
      event: badgeTestEvent(
        id: badgeTestEventId(seed + 100),
        pubkey: issuer,
        kind: EventKind.badgeDefinition,
      ),
      coordinate: coordinate,
      dTag: 'badge-$seed',
      name: name,
    ),
  );
}
