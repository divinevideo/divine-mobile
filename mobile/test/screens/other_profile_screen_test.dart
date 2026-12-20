// ABOUTME: Widget tests for OtherProfileView integration behavior.
// ABOUTME: Verifies screen-level provider reactivity for profile affordances.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:comments_repository/comments_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:likes_repository/likes_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/other_profile/other_profile_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/features/people_lists/bloc/people_lists_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nip05_verification_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/app_router.dart'
    show profileOwnerRedirectTarget;
import 'package:openvine/router/widgets/other_profile_screen_router.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/services/auth_service.dart' show AuthState;
import 'package:openvine/services/official_accounts_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:reposts_repository/reposts_repository.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/go_router.dart';
import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _MockOtherProfileBloc
    extends MockBloc<OtherProfileEvent, OtherProfileState>
    implements OtherProfileBloc {}

class _MockPeopleListsBloc extends MockBloc<PeopleListsEvent, PeopleListsState>
    implements PeopleListsBloc {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {
  @override
  bool isBlocked(String pubkey) => false;

  @override
  bool canUnblock(String pubkey) => canUnblockProfile;

  bool canUnblockProfile = false;
}

class _MockLikesRepository extends Mock implements LikesRepository {}

class _MockRepostsRepository extends Mock implements RepostsRepository {}

class _MockCommentsRepository extends Mock implements CommentsRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _FakeVideoEvent extends Fake implements VideoEvent {}

class _MockOfficials extends Mock implements OfficialAccountsService {}

class _MockIdentityClaimsRepository extends Mock
    implements IdentityClaimsRepository {}

void main() {
  const targetPubkey =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const viewerPubkey =
      'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

  late _MockOtherProfileBloc otherProfileBloc;
  late _MockPeopleListsBloc peopleListsBloc;
  late _MockContentBlocklistRepository blocklistRepository;
  late _MockLikesRepository likesRepository;
  late _MockRepostsRepository repostsRepository;
  late _MockCommentsRepository commentsRepository;
  late _MockVideosRepository videosRepository;
  late _MockVideoEventService videoEventService;
  late _MockOfficials officials;
  late MockFollowRepository followRepository;
  late MockNostrClient nostrClient;
  late MockAuthService authService;

  UserProfile profile() => UserProfile(
    pubkey: targetPubkey,
    displayName: 'Target User',
    rawData: const {},
    createdAt: DateTime(2026),
    eventId: 'c' * 64,
  );

  AuthorFeedResult emptyAuthorFeed() => const AuthorFeedResult(
    authorPubkey: targetPubkey,
    totalCount: 0,
    hasMore: false,
  );

  setUpAll(() {
    registerFallbackValue(const OtherProfileLoadRequested());
    registerFallbackValue(_FakeVideoEvent());
    registerFallbackValue(const <List<String>>[]);
    registerFallbackValue(const <IdentityClaim>[]);
  });

  setUp(() {
    otherProfileBloc = _MockOtherProfileBloc();
    peopleListsBloc = _MockPeopleListsBloc();
    blocklistRepository = _MockContentBlocklistRepository();
    likesRepository = _MockLikesRepository();
    repostsRepository = _MockRepostsRepository();
    commentsRepository = _MockCommentsRepository();
    videosRepository = _MockVideosRepository();
    videoEventService = _MockVideoEventService();
    officials = _MockOfficials();
    followRepository = createMockFollowRepository(
      followingPubkeys: const [targetPubkey],
    );
    nostrClient = createMockNostrService();
    authService = createMockAuthService();

    final loadedState = OtherProfileLoaded(profile: profile(), isFresh: true);
    whenListen(
      otherProfileBloc,
      const Stream<OtherProfileState>.empty(),
      initialState: loadedState,
    );
    when(() => otherProfileBloc.state).thenReturn(loadedState);
    when(() => otherProfileBloc.pubkey).thenReturn(targetPubkey);
    when(() => otherProfileBloc.isBlocked).thenReturn(false);
    when(() => otherProfileBloc.isFollowing).thenReturn(true);
    whenListen(
      peopleListsBloc,
      const Stream<PeopleListsState>.empty(),
      initialState: const PeopleListsState(),
    );
    when(() => peopleListsBloc.state).thenReturn(const PeopleListsState());

    when(() => blocklistRepository.hasBlockedUs(any())).thenReturn(false);
    when(() => blocklistRepository.hasMutedUs(any())).thenReturn(false);
    when(
      () => blocklistRepository.shouldFilterFromFeeds(any()),
    ).thenReturn(false);
    when(
      () => blocklistRepository.currentState,
    ).thenReturn(ContentPolicyState.empty());
    when(
      () => blocklistRepository.stateStream,
    ).thenAnswer((_) => const Stream<ContentPolicyState>.empty());

    when(
      likesRepository.watchLikedEventIds,
    ).thenAnswer((_) => const Stream<List<String>>.empty());
    when(
      repostsRepository.watchRepostedAddressableIds,
    ).thenAnswer((_) => const Stream<Set<String>>.empty());
    when(
      () => videosRepository.removedVideoIds,
    ).thenAnswer((_) => const Stream<String>.empty());
    when(() => videosRepository.isVideoKnownDeleted(any())).thenReturn(false);

    when(
      () => videoEventService.authorVideos(any()),
    ).thenReturn(const <VideoEvent>[]);
    when(
      () => videoEventService.removedVideoIds,
    ).thenAnswer((_) => const Stream<String>.empty());
    when(
      () => videoEventService.filterVideoList(any(), includeFeedShape: false),
    ).thenAnswer(
      (invocation) => invocation.positionalArguments.first as List<VideoEvent>,
    );
    when(
      () => videoEventService.isVideoEventKnownDeleted(any()),
    ).thenReturn(false);
    when(() => videoEventService.addListener(any())).thenReturn(null);
    when(() => videoEventService.removeListener(any())).thenReturn(null);
    when(
      () => videoEventService.addVideoUpdateListener(any()),
    ).thenReturn(() {});
    when(
      () => videoEventService.subscribeToUserVideos(any()),
    ).thenAnswer((_) async {});
    when(
      () => videosRepository.getAuthorFeed(
        authorPubkey: any(named: 'authorPubkey'),
        offset: any(named: 'offset'),
        relaySeed: any(named: 'relaySeed'),
        skipCache: any(named: 'skipCache'),
      ),
    ).thenAnswer((_) async => emptyAuthorFeed());

    when(
      () => officials.isApprovedMinorDmRecipientSync(any()),
    ).thenReturn(false);
    when(() => nostrClient.publicKey).thenReturn(viewerPubkey);
    when(() => authService.currentPublicKeyHex).thenReturn(viewerPubkey);
    when(() => authService.authState).thenReturn(AuthState.authenticated);
    when(() => authService.isAuthenticated).thenReturn(true);
    when(() => authService.isAnonymous).thenReturn(false);
    when(() => authService.hasExpiredOAuthSession).thenReturn(false);
    when(() => authService.isRpcUpgradeInProgress).thenReturn(false);
  });

  Widget buildSubject({
    required ProviderContainer container,
    String? displayNameHint,
    String? avatarUrlHint,
    MockGoRouter? navigation,
    OtherProfileBloc? bloc,
    ValueListenable<bool>? showProfile,
  }) {
    final view = MultiBlocProvider(
      providers: [
        BlocProvider<OtherProfileBloc>.value(value: bloc ?? otherProfileBloc),
        BlocProvider<PeopleListsBloc>.value(value: peopleListsBloc),
      ],
      child: OtherProfileView(
        pubkey: targetPubkey,
        displayNameHint: displayNameHint,
        avatarUrlHint: avatarUrlHint,
      ),
    );
    final profile = navigation == null
        ? view
        : MockGoRouterProvider(goRouter: navigation, child: view);
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: VineTheme.theme,
        // Swapping the profile for a bare page leaves the app's
        // ScaffoldMessenger in place, as leaving the screen does.
        home: showProfile == null
            ? profile
            : ValueListenableBuilder<bool>(
                valueListenable: showProfile,
                builder: (_, shown, _) => shown ? profile : const Scaffold(),
              ),
      ),
    );
  }

  ProviderContainer createContainer(
    StateProvider<bool> restrictedProvider, {
    bool isVanished = false,
    UserProfile? sharedProfile,
    UserProfile? heldProfile,
    Nip05VerificationStatus verificationStatus =
        Nip05VerificationStatus.verified,
  }) {
    if (sharedProfile != null) {
      // The shared URL must describe the profile actually rendered by the bloc.
      when(() => otherProfileBloc.state).thenReturn(
        OtherProfileLoaded(profile: sharedProfile, isFresh: true),
      );
    }
    final profileRepository = createMockProfileRepository();
    when(() => profileRepository.getCachedProfile(pubkey: targetPubkey))
        .thenAnswer((_) async => sharedProfile);
    return ProviderContainer(
      overrides: [
        ...getStandardTestOverrides(
          mockAuthService: authService,
          mockProfileRepository: profileRepository,
          mockNostrService: nostrClient,
          nostrSession: const NostrSessionReadiness.identityKnown(
            pubkey: viewerPubkey,
          ),
          mockFollowRepository: followRepository,
        ),
        if (sharedProfile?.nip05 case final String claim)
          nip05ClaimVerificationProvider(
            Nip05Claim(pubkey: targetPubkey, nip05: claim),
          ).overrideWith((ref) async => verificationStatus),
        contentBlocklistRepositoryProvider.overrideWithValue(
          blocklistRepository,
        ),
        likesRepositoryProvider.overrideWithValue(likesRepository),
        repostsRepositoryProvider.overrideWithValue(repostsRepository),
        commentsRepositoryProvider.overrideWithValue(commentsRepository),
        videosRepositoryProvider.overrideWithValue(videosRepository),
        videoEventServiceProvider.overrideWithValue(videoEventService),
        officialAccountsServiceProvider.overrideWithValue(officials),
        isDmRestrictedProvider.overrideWith(
          (ref) => ref.watch(restrictedProvider),
        ),
        userProfileStatsReactiveProvider(
          targetPubkey,
        ).overrideWith((ref) => const Stream<ProfileStats?>.empty()),
        fetchUserProfileProvider(
          targetPubkey,
        ).overrideWith((ref) async => profile()),
        // Element-level, since the standard overrides already claim the
        // family and Riverpod rejects a second family override.
        if (heldProfile != null)
          userProfileReactiveProvider(
            targetPubkey,
          ).overrideWith((ref) => Stream.value(heldProfile)),
        if (isVanished)
          profileVanishedProvider(targetPubkey).overrideWith((ref) => true),
      ],
    );
  }

  MockProfileRepository loadableProfileRepository() {
    final profileRepo = MockProfileRepository();
    when(
      () => profileRepo.getCachedProfile(pubkey: any(named: 'pubkey')),
    ).thenAnswer((_) async => null);
    when(() => profileRepo.isVanished(any())).thenReturn(false);
    when(
      () => profileRepo.watchProfile(pubkey: any(named: 'pubkey')),
    ).thenAnswer((_) => const Stream<UserProfile?>.empty());
    when(
      () => profileRepo.fetchFreshProfile(pubkey: any(named: 'pubkey')),
    ).thenAnswer((_) async => profile());
    when(
      () => profileRepo.fetchRawProfileForDisplay(pubkey: any(named: 'pubkey')),
    ).thenAnswer((_) async => null);
    when(
      () => profileRepo.cachedIdentityTags(any()),
    ).thenAnswer((_) async => null);
    when(
      () => profileRepo.freshIdentityTags(
        pubkey: any(named: 'pubkey'),
        kind0Tags: any(named: 'kind0Tags'),
      ),
    ).thenAnswer((_) async => const <List<String>>[]);
    return profileRepo;
  }

  group('Share profile URL', () {
    for (final (nip05, status, expectedUrl) in [
      (
        '_@alice.divine.video',
        Nip05VerificationStatus.verified,
        'https://alice.divine.video',
      ),
      (
        'alice@divine.video',
        Nip05VerificationStatus.verified,
        'https://alice.divine.video',
      ),
      (
        'alice@openvine.co',
        Nip05VerificationStatus.verified,
        'https://alice.divine.video',
      ),
      (null, Nip05VerificationStatus.none, null),
      ('alice@example.com', Nip05VerificationStatus.verified, null),
      ('_@alice.divine.video', Nip05VerificationStatus.failed, null),
      ('_@alice.divine.video', Nip05VerificationStatus.error, null),
    ]) {
      testWidgets('shares the correct URL for $nip05 with $status', (
        tester,
      ) async {
        final shareCalls = <Map<Object?, Object?>>[];
        const channel = MethodChannel('dev.fluttercommunity.plus/share');
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (call) async {
            shareCalls.add(call.arguments as Map<Object?, Object?>);
            return 'com.apple.UIKit.activity.CopyToPasteboard';
          },
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            null,
          );
        });
        final container = createContainer(
          StateProvider<bool>((ref) => false),
          sharedProfile: UserProfile(
            pubkey: targetPubkey,
            nip05: nip05,
            displayName: 'Alice',
            rawData: const {},
            createdAt: DateTime(2026),
            eventId: 'c' * 64,
          ),
          verificationStatus: status,
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(buildSubject(container: container));
        await tester.pump();
        await tester.pump();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.bySemanticsLabel(l10n.profileShareLabel));
        await tester.pump();
        await tester.pump();

        final npub = NostrKeyUtils.encodePubKey(targetPubkey);
        expect(shareCalls, hasLength(1));
        expect(
          shareCalls.single['text'],
          l10n.profileShareText(
            'Alice',
            expectedUrl ?? 'https://divine.video/profile/$npub',
          ),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        // This externally owned container holds the short-link budget timer.
        // Dispose it before Flutter checks for pending timers.
        container.dispose();
        await tester.pump(const Duration(seconds: 3));
      });
    }
  });

  group('renders', () {
    testWidgets('names a deleted account instead of its route hints', (
      tester,
    ) async {
      // The hints outlive the cache: whoever navigated here supplies them, and
      // the classic-viner slider supplies the archived Vine name and avatar. So
      // evicting the profile row is not enough to stop the deleted account
      // rendering under its own identity.
      final container = createContainer(
        StateProvider<bool>((ref) => false),
        isVanished: true,
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        buildSubject(
          container: container,
          displayNameHint: 'Archived Viner',
          avatarUrlHint: 'https://example.com/archived.jpg',
        ),
      );
      await tester.pump();
      // Second frame: the vanish stream resolves after the first build.
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.profileDeletedAccountName), findsWidgets);
      expect(find.text('Archived Viner'), findsNothing);
      expect(find.text('Target User'), findsNothing);
    });

    testWidgets('shows an already known profile from the first frame', (
      tester,
    ) async {
      when(() => otherProfileBloc.state).thenReturn(
        const OtherProfileInitial(),
      );
      final container = createContainer(
        StateProvider<bool>((ref) => false),
        heldProfile: profile().copyWith(about: 'Already known bio'),
      );
      addTearDown(container.dispose);
      // As the profile card or the player keeps it.
      container.listen(userProfileReactiveProvider(targetPubkey), (_, _) {});
      await tester.pump();

      await tester.pumpWidget(buildSubject(container: container));

      expect(
        find.textContaining('Already known bio', findRichText: true),
        findsWidgets,
      );
      await tester.pump();
    });

    testWidgets('renders the profile when the account has not vanished', (
      tester,
    ) async {
      // Pins the gate: the deleted-account treatment must not leak into the
      // ordinary path.
      final container = createContainer(StateProvider<bool>((ref) => false));
      addTearDown(container.dispose);

      await tester.pumpWidget(
        buildSubject(container: container, displayNameHint: 'Archived Viner'),
      );
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text('Target User'), findsWidgets);
      expect(find.text(l10n.profileDeletedAccountName), findsNothing);
    });
  });

  group('when the videos fail to load', () {
    final backButton = find.byWidgetPredicate(
      (widget) =>
          widget is DivineIconButton &&
          widget.semanticIdentifier == SemanticIds.profileBackButton,
    );

    testWidgets('keeps Back and offers Try again', (
      tester,
    ) async {
      when(
        () => videosRepository.getAuthorFeed(
          authorPubkey: any(named: 'authorPubkey'),
          offset: any(named: 'offset'),
          relaySeed: any(named: 'relaySeed'),
          skipCache: any(named: 'skipCache'),
        ),
      ).thenThrow(Exception('unreachable'));
      final container = createContainer(StateProvider<bool>((ref) => false));
      addTearDown(container.dispose);

      await tester.pumpWidget(buildSubject(container: container));
      await tester.pump();
      await tester.pump();
      final l10n = lookupAppLocalizations(const Locale('en'));

      expect(find.text(l10n.profileVideosLoadFailedOtherTitle), findsOneWidget);
      expect(find.text(l10n.profileVideosLoadFailedTitle), findsNothing);
      expect(backButton, findsOneWidget);
      expect(find.text(l10n.profileVideosLoadFailedRetry), findsOneWidget);
    });
  });

  group('interactions', () {
    testWidgets(
      'updates Message visibility when DM restriction flips while mounted',
      (tester) async {
        final restrictedProvider = StateProvider<bool>((ref) => true);
        final container = createContainer(restrictedProvider);
        addTearDown(container.dispose);

        await tester.pumpWidget(buildSubject(container: container));
        await tester.pump();

        expect(find.text('Message'), findsNothing);

        container.read(restrictedProvider.notifier).state = false;
        await tester.pump();

        expect(find.text('Message'), findsOneWidget);

        container.read(restrictedProvider.notifier).state = true;
        await tester.pump();

        expect(find.text('Message'), findsNothing);
      },
    );

    testWidgets(
      'loads support links on mount without a feature flag',
      (tester) async {
        // Support links come only from the raw Kind 0, which the REST
        // projection strips, so mounting the screen must fetch it.
        const targetNpub =
            'npub1424242424242424242424242424242424242424242424242424qamrcaj';
        final identityClaims = _MockIdentityClaimsRepository();
        final profileRepo = MockProfileRepository();
        when(
          () => profileRepo.getCachedProfile(pubkey: any(named: 'pubkey')),
        ).thenAnswer((_) async => null);
        // Not a deleted account — the bloc short-circuits the whole load when
        // this is true.
        when(() => profileRepo.isVanished(any())).thenReturn(false);
        when(
          () => profileRepo.watchProfile(pubkey: any(named: 'pubkey')),
        ).thenAnswer((_) => const Stream<UserProfile?>.empty());
        when(
          () => profileRepo.fetchFreshProfile(pubkey: any(named: 'pubkey')),
        ).thenAnswer((_) async => profile());
        final raw = Completer<UserProfile?>();
        addTearDown(() {
          if (!raw.isCompleted) raw.complete(null);
        });
        when(
          () => profileRepo.fetchRawProfileForDisplay(
            pubkey: any(named: 'pubkey'),
          ),
        ).thenAnswer((_) => raw.future);
        // The load also drives the identity-claims flow; stub it to resolve to
        // no claims so it completes without a MissingStub TypeError.
        when(
          () => profileRepo.cachedIdentityTags(any()),
        ).thenAnswer((_) async => null);
        when(
          () => profileRepo.freshIdentityTags(
            pubkey: any(named: 'pubkey'),
            kind0Tags: any(named: 'kind0Tags'),
          ),
        ).thenAnswer((_) async => const <List<String>>[]);
        when(
          () => identityClaims.cachedVerifiedClaims(
            pubkey: any(named: 'pubkey'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => null);
        when(
          () => identityClaims.resolveClaims(
            pubkey: any(named: 'pubkey'),
            freshTags: any(named: 'freshTags'),
            cached: any(named: 'cached'),
            renderedClaims: any(named: 'renderedClaims'),
          ),
        ).thenAnswer((_) async => const <IdentityClaim>[]);

        final container = ProviderContainer(
          overrides: [
            ...getStandardTestOverrides(
              mockAuthService: authService,
              mockNostrService: nostrClient,
              nostrSession: const NostrSessionReadiness.identityKnown(
                pubkey: viewerPubkey,
              ),
              mockFollowRepository: followRepository,
              mockProfileRepository: profileRepo,
            ),
            identityClaimsRepositoryProvider.overrideWithValue(identityClaims),
            contentBlocklistRepositoryProvider.overrideWithValue(
              blocklistRepository,
            ),
            likesRepositoryProvider.overrideWithValue(likesRepository),
            repostsRepositoryProvider.overrideWithValue(repostsRepository),
            commentsRepositoryProvider.overrideWithValue(commentsRepository),
            videosRepositoryProvider.overrideWithValue(videosRepository),
            videoEventServiceProvider.overrideWithValue(videoEventService),
            officialAccountsServiceProvider.overrideWithValue(officials),
            isDmRestrictedProvider.overrideWith((ref) => false),
            userProfileStatsReactiveProvider(
              targetPubkey,
            ).overrideWith((ref) => const Stream<ProfileStats?>.empty()),
            fetchUserProfileProvider(
              targetPubkey,
            ).overrideWith((ref) async => profile()),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
              home: BlocProvider<PeopleListsBloc>.value(
                value: peopleListsBloc,
                child: const OtherProfileScreen(npub: targetNpub),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        verify(
          () => profileRepo.fetchRawProfileForDisplay(pubkey: targetPubkey),
        ).called(1);
        expect(find.byKey(const Key('profile-support-button')), findsNothing);
        raw.complete(
          profile().copyWith(
            rawData: {
              divineMonetizationLinksKey: [
                const MonetizationLink(
                  provider: MonetizationLinkProvider.cashApp,
                  category: MonetizationLinkCategory.tip,
                  url: r'https://cash.app/$creator',
                  enabled: true,
                ).toJson(),
              ],
            },
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byKey(const Key('profile-support-button')), findsOneWidget);
      },
    );

    testWidgets(
      're-creates the profile bloc when a repository it captured changes',
      (tester) async {
        const targetNpub =
            'npub1424242424242424242424242424242424242424242424242424qamrcaj';
        _MockIdentityClaimsRepository noClaims() {
          final claims = _MockIdentityClaimsRepository();
          when(
            () => claims.cachedVerifiedClaims(
              pubkey: any(named: 'pubkey'),
              tags: any(named: 'tags'),
            ),
          ).thenAnswer((_) async => null);
          when(
            () => claims.resolveClaims(
              pubkey: any(named: 'pubkey'),
              freshTags: any(named: 'freshTags'),
              cached: any(named: 'cached'),
              renderedClaims: any(named: 'renderedClaims'),
            ),
          ).thenAnswer((_) async => const <IdentityClaim>[]);
          return claims;
        }

        final claims = StateProvider<IdentityClaimsRepository>(
          (ref) => noClaims(),
        );
        final profileRepo = MockProfileRepository();
        when(
          () => profileRepo.getCachedProfile(pubkey: any(named: 'pubkey')),
        ).thenAnswer((_) async => null);
        when(() => profileRepo.isVanished(any())).thenReturn(false);
        when(
          () => profileRepo.watchProfile(pubkey: any(named: 'pubkey')),
        ).thenAnswer((_) => const Stream<UserProfile?>.empty());
        when(
          () => profileRepo.fetchFreshProfile(pubkey: any(named: 'pubkey')),
        ).thenAnswer((_) async => profile());
        when(
          () => profileRepo.fetchRawProfileForDisplay(
            pubkey: any(named: 'pubkey'),
          ),
        ).thenAnswer((_) async => null);
        when(
          () => profileRepo.cachedIdentityTags(any()),
        ).thenAnswer((_) async => null);
        when(
          () => profileRepo.freshIdentityTags(
            pubkey: any(named: 'pubkey'),
            kind0Tags: any(named: 'kind0Tags'),
          ),
        ).thenAnswer((_) async => const <List<String>>[]);

        final container = ProviderContainer(
          overrides: [
            ...getStandardTestOverrides(
              mockAuthService: authService,
              mockNostrService: nostrClient,
              nostrSession: const NostrSessionReadiness.identityKnown(
                pubkey: viewerPubkey,
              ),
              mockFollowRepository: followRepository,
              mockProfileRepository: profileRepo,
            ),
            identityClaimsRepositoryProvider.overrideWith(
              (ref) => ref.watch(claims),
            ),
            contentBlocklistRepositoryProvider.overrideWithValue(
              blocklistRepository,
            ),
            likesRepositoryProvider.overrideWithValue(likesRepository),
            repostsRepositoryProvider.overrideWithValue(repostsRepository),
            commentsRepositoryProvider.overrideWithValue(commentsRepository),
            videosRepositoryProvider.overrideWithValue(videosRepository),
            videoEventServiceProvider.overrideWithValue(videoEventService),
            officialAccountsServiceProvider.overrideWithValue(officials),
            isDmRestrictedProvider.overrideWith((ref) => false),
            userProfileStatsReactiveProvider(
              targetPubkey,
            ).overrideWith((ref) => const Stream<ProfileStats?>.empty()),
            fetchUserProfileProvider(
              targetPubkey,
            ).overrideWith((ref) async => profile()),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
              home: BlocProvider<PeopleListsBloc>.value(
                value: peopleListsBloc,
                child: const OtherProfileScreen(npub: targetNpub),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        verify(
          () => profileRepo.fetchRawProfileForDisplay(pubkey: targetPubkey),
        ).called(1);

        // An account switch hands the screen a new repository; the bloc
        // holding the old one must be replaced and load again.
        container.read(claims.notifier).state = noClaims();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        verify(
          () => profileRepo.fetchRawProfileForDisplay(pubkey: targetPubkey),
        ).called(1);
      },
    );

    testWidgets('never follows the account when More → Unfollow is chosen', (
      tester,
    ) async {
      // The sheet offered Unfollow (the bloc said following), but the follow
      // list no longer has the account by the time the user taps it.
      when(() => followRepository.isFollowing(targetPubkey)).thenReturn(false);
      when(
        () => followRepository.follow(targetPubkey),
      ).thenAnswer((_) async {});
      when(
        () => followRepository.unfollow(targetPubkey),
      ).thenAnswer((_) async {});
      final container = createContainer(StateProvider<bool>((ref) => false));
      addTearDown(container.dispose);

      await tester.pumpWidget(buildSubject(container: container));
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.bySemanticsLabel(l10n.profileMoreTooltip));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(
        find.textContaining(l10n.profileUnfollowDisplayName('')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(tester.takeException(), isNull);
      verifyNever(() => followRepository.follow(targetPubkey));
      verifyNever(() => followRepository.followWithResult(targetPubkey));
      verify(() => followRepository.unfollow(targetPubkey)).called(1);
    });

    testWidgets('reports pending sync for an unconfirmed profile unblock', (
      tester,
    ) async {
      blocklistRepository.canUnblockProfile = true;
      when(
        () => blocklistRepository.unblockUser(targetPubkey),
      ).thenAnswer((_) async {
        blocklistRepository.canUnblockProfile = false;
        return false;
      });
      final bloc = OtherProfileBloc(
        profileRepository: loadableProfileRepository(),
        pubkey: targetPubkey,
        contentBlocklistRepository: blocklistRepository,
        currentUserPubkey: viewerPubkey,
        followRepository: followRepository,
      )..add(const OtherProfileLoadRequested());
      addTearDown(bloc.close);
      final container = createContainer(StateProvider<bool>((ref) => false));
      addTearDown(container.dispose);

      await tester.pumpWidget(buildSubject(container: container, bloc: bloc));
      await tester.pump();
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.profileBlockedLabel));
      await tester.pumpAndSettle();
      final confirm = find.text(l10n.profileUnblockButton);
      await tester.ensureVisible(confirm);
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      verify(() => blocklistRepository.unblockUser(targetPubkey)).called(1);
      expect(
        find.text(l10n.relaySettingsSavedLocallyPublishPending),
        findsOneWidget,
      );
      expect(find.textContaining(l10n.profileUnblockedUser('')), findsNothing);
    });

    testWidgets('confirms an unblock from More once the mute list is sent', (
      tester,
    ) async {
      blocklistRepository.canUnblockProfile = true;
      when(
        () => blocklistRepository.unblockUser(targetPubkey),
      ).thenAnswer((_) async {
        blocklistRepository.canUnblockProfile = false;
        return true;
      });
      final bloc = OtherProfileBloc(
        profileRepository: loadableProfileRepository(),
        pubkey: targetPubkey,
        contentBlocklistRepository: blocklistRepository,
        currentUserPubkey: viewerPubkey,
        followRepository: followRepository,
      )..add(const OtherProfileLoadRequested());
      addTearDown(bloc.close);
      final container = createContainer(StateProvider<bool>((ref) => false));
      addTearDown(container.dispose);

      await tester.pumpWidget(buildSubject(container: container, bloc: bloc));
      await tester.pump();
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.bySemanticsLabel(l10n.profileMoreTooltip));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.textContaining(l10n.profileUnblockDisplayName('')));
      await tester.pumpAndSettle();
      final confirm = find.text(l10n.profileUnblockButton);
      await tester.ensureVisible(confirm);
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      verify(() => blocklistRepository.unblockUser(targetPubkey)).called(1);
      expect(
        find.text(l10n.profileUnblockedUser(l10n.profileUserFallback)),
        findsOneWidget,
      );
      expect(
        find.text(l10n.relaySettingsSavedLocallyPublishPending),
        findsNothing,
      );
    });

    testWidgets('still reports an unblock that settles after leaving', (
      tester,
    ) async {
      blocklistRepository.canUnblockProfile = true;
      final publish = Completer<bool>();
      when(
        () => blocklistRepository.unblockUser(targetPubkey),
      ).thenAnswer((_) => publish.future);
      final bloc = OtherProfileBloc(
        profileRepository: loadableProfileRepository(),
        pubkey: targetPubkey,
        contentBlocklistRepository: blocklistRepository,
        currentUserPubkey: viewerPubkey,
        followRepository: followRepository,
      )..add(const OtherProfileLoadRequested());
      addTearDown(bloc.close);
      final container = createContainer(StateProvider<bool>((ref) => false));
      addTearDown(container.dispose);
      final showProfile = ValueNotifier(true);
      addTearDown(showProfile.dispose);

      await tester.pumpWidget(
        buildSubject(
          container: container,
          bloc: bloc,
          showProfile: showProfile,
        ),
      );
      await tester.pump();
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.profileBlockedLabel));
      await tester.pumpAndSettle();
      final confirm = find.text(l10n.profileUnblockButton);
      await tester.ensureVisible(confirm);
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      showProfile.value = false;
      await tester.pump();
      expect(find.byType(OtherProfileView), findsNothing);

      publish.complete(false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        find.text(l10n.relaySettingsSavedLocallyPublishPending),
        findsOneWidget,
      );
    });

    testWidgets('tells the user when unfollowing from More fails', (
      tester,
    ) async {
      when(
        () => followRepository.unfollow(targetPubkey),
      ).thenAnswer((_) async => throw Exception('publish failed'));
      final container = createContainer(StateProvider<bool>((ref) => false));
      addTearDown(container.dispose);

      await tester.pumpWidget(buildSubject(container: container));
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.bySemanticsLabel(l10n.profileMoreTooltip));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(
        find.textContaining(l10n.profileUnfollowDisplayName('')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(tester.takeException(), isNull);
      expect(find.text(l10n.followersUpdateFollowFailed), findsOneWidget);

      // A second snackbar waits in the queue until the visible one goes, so
      // dismiss the error before checking that no confirmation follows it.
      ScaffoldMessenger.of(
        tester.element(find.byType(OtherProfileView)),
      ).removeCurrentSnackBar();
      await tester.pump();
      expect(
        find.textContaining(l10n.profileUnfollowedUser('')),
        findsNothing,
      );
    });
  });

  group('session owner', () {
    _MockIdentityClaimsRepository noClaims() {
      final claims = _MockIdentityClaimsRepository();
      when(
        () => claims.cachedVerifiedClaims(
          pubkey: any(named: 'pubkey'),
          tags: any(named: 'tags'),
        ),
      ).thenAnswer((_) async => null);
      when(
        () => claims.resolveClaims(
          pubkey: any(named: 'pubkey'),
          freshTags: any(named: 'freshTags'),
          cached: any(named: 'cached'),
          renderedClaims: any(named: 'renderedClaims'),
        ),
      ).thenAnswer((_) async => const <IdentityClaim>[]);
      return claims;
    }

    testWidgets('blocks as the session owner while the client key cache is '
        'still empty', (tester) async {
      // Before the client's key refresh its cache reads '', and passing ''
      // as ourPubkey overrides the repository's own-key fallback, so the
      // self-block guard compares against nothing.
      when(() => nostrClient.publicKey).thenReturn('');
      when(
        () => blocklistRepository.blockUser(
          any(),
          ourPubkey: any(named: 'ourPubkey'),
        ),
      ).thenAnswer((_) async => true);
      final targetNpub = NostrKeyUtils.encodePubKey(targetPubkey);

      final container = ProviderContainer(
        overrides: [
          ...getStandardTestOverrides(
            mockAuthService: authService,
            mockNostrService: nostrClient,
            nostrSession: const NostrSessionReadiness.identityKnown(
              pubkey: viewerPubkey,
            ),
            mockFollowRepository: followRepository,
            mockProfileRepository: loadableProfileRepository(),
          ),
          identityClaimsRepositoryProvider.overrideWithValue(noClaims()),
          contentBlocklistRepositoryProvider.overrideWithValue(
            blocklistRepository,
          ),
          likesRepositoryProvider.overrideWithValue(likesRepository),
          repostsRepositoryProvider.overrideWithValue(repostsRepository),
          commentsRepositoryProvider.overrideWithValue(commentsRepository),
          videosRepositoryProvider.overrideWithValue(videosRepository),
          videoEventServiceProvider.overrideWithValue(videoEventService),
          officialAccountsServiceProvider.overrideWithValue(officials),
          isDmRestrictedProvider.overrideWith((ref) => false),
          userProfileStatsReactiveProvider(
            targetPubkey,
          ).overrideWith((ref) => const Stream<ProfileStats?>.empty()),
          fetchUserProfileProvider(
            targetPubkey,
          ).overrideWith((ref) async => profile()),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: VineTheme.theme,
            home: BlocProvider<PeopleListsBloc>.value(
              value: peopleListsBloc,
              child: OtherProfileScreen(npub: targetNpub),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      BlocProvider.of<OtherProfileBloc>(
        tester.element(find.byType(OtherProfileView)),
      ).add(const OtherProfileBlockRequested());
      await tester.pump();

      verify(
        () => blocklistRepository.blockUser(
          targetPubkey,
          ourPubkey: viewerPubkey,
        ),
      ).called(1);
    });
  });

  group('navigation', () {
    testWidgets('Message routes to the canonical conversation id', (
      tester,
    ) async {
      // Regression: this screen pushed `pathForId(widget.pubkey)` — the raw peer
      // pubkey — while every other entry point and `DmRepository.sendMessage`
      // use the sha256 of the sorted participants. Both are 64-char hex, so
      // nothing caught the mismatch: the thread's id matched no stored row, so
      // history never rendered and messages sent from it never appeared.
      final restrictedProvider = StateProvider<bool>((ref) => false);
      final container = createContainer(restrictedProvider);
      addTearDown(container.dispose);

      String? pushedId;
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => MultiBlocProvider(
              providers: [
                BlocProvider<OtherProfileBloc>.value(value: otherProfileBloc),
                BlocProvider<PeopleListsBloc>.value(value: peopleListsBloc),
              ],
              child: const OtherProfileView(pubkey: targetPubkey),
            ),
          ),
          GoRoute(
            path: '/inbox/conversation/:id',
            builder: (_, state) {
              pushedId = state.pathParameters['id'];
              return const Scaffold(body: SizedBox.shrink());
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: VineTheme.theme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.profileMessageLabel));
      await tester.pumpAndSettle();

      expect(
        pushedId,
        DmRepository.computeConversationId([viewerPubkey, targetPubkey]),
      );
      expect(pushedId, isNot(targetPubkey));
    });

    testWidgets('logs a rejected Message navigation instead of leaking it', (
      tester,
    ) async {
      await LogCaptureService().clearAllLogs();
      addTearDown(LogCaptureService().clearAllLogs);
      final navigation = MockGoRouter();
      when(
        () => navigation.push<void>(any(), extra: any(named: 'extra')),
      ).thenAnswer((_) => Future<void>.error(Exception('push-failed')));
      final container = createContainer(StateProvider<bool>((ref) => false));
      addTearDown(container.dispose);

      await tester.pumpWidget(
        buildSubject(container: container, navigation: navigation),
      );
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.profileMessageLabel));
      await tester.pump();

      expect(tester.takeException(), isNull);
      final logs = LogCaptureService()
          .getRecentLogs()
          .where(
            (entry) => entry.message.contains('open direct message'),
          )
          .toList();
      expect(logs, hasLength(1));
      final log = logs.single;
      expect(log.name, equals('OtherProfileView'));
      expect(log.level, equals(LogLevel.error));
      expect(log.message, contains('push-failed'));
    });
  });

  // #8706: a link can carry a well-formed key that is no point on secp256k1.
  // No account can own it, so the screen treats it like a malformed id instead
  // of rendering a profile whose Message button cannot deliver.
  group('identifier validation', () {
    Future<void> pumpScreen(WidgetTester tester, String npub) async {
      final parent = createContainer(StateProvider<bool>((ref) => false));
      addTearDown(parent.dispose);
      final container = ProviderContainer(
        parent: parent,
        overrides: [
          identityClaimsRepositoryProvider.overrideWithValue(
            _MockIdentityClaimsRepository(),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: VineTheme.theme,
            home: BlocProvider<PeopleListsBloc>.value(
              value: peopleListsBloc,
              child: OtherProfileScreen(npub: npub),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('shows invalid profile id for a key no account can own', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await pumpScreen(
        tester,
        'npub1qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqzsfj2hcx',
      );

      expect(find.text(l10n.profileInvalidId), findsOneWidget);
      expect(find.text(l10n.profileMessageLabel), findsNothing);
    });

    testWidgets('shows invalid profile id for a malformed npub', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await pumpScreen(tester, 'npub1notavalidkey');

      expect(find.text(l10n.profileInvalidId), findsOneWidget);
    });
  });

  group('profile switching (#11043)', () {
    testWidgets(
      'navigating directly from profile A to profile B via GoRouter '
      'never shows profile A header identity on profile B',
      (tester) async {
        final pubkeyA = testPubkeyFromSeed(11);
        final pubkeyB = testPubkeyFromSeed(22);
        final npubA = NostrKeyUtils.encodePubKey(pubkeyA);
        final npubB = NostrKeyUtils.encodePubKey(pubkeyB);
        const viewerHex = syntheticTestPubkey;

        final profileA = UserProfile(
          pubkey: pubkeyA,
          displayName: 'Alice Alpha',
          nip05: '_@alice.divine.video',
          about: 'Alice bio text',
          picture: 'https://example.com/alice.jpg',
          rawData: const {},
          createdAt: DateTime(2026),
          eventId: '1' * 64,
        );
        final profileB = UserProfile(
          pubkey: pubkeyB,
          displayName: 'Bob Bravo',
          nip05: '_@bob.divine.video',
          about: 'Bob bio text',
          picture: 'https://example.com/bob.jpg',
          rawData: const {},
          createdAt: DateTime(2026),
          eventId: '2' * 64,
        );

        final bobFetchCompleter = Completer<UserProfile?>();
        addTearDown(() {
          if (!bobFetchCompleter.isCompleted) bobFetchCompleter.complete(null);
        });

        final identityClaims = _MockIdentityClaimsRepository();
        when(
          () => identityClaims.cachedVerifiedClaims(
            pubkey: any(named: 'pubkey'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => null);
        when(
          () => identityClaims.resolveClaims(
            pubkey: any(named: 'pubkey'),
            freshTags: any(named: 'freshTags'),
            cached: any(named: 'cached'),
            renderedClaims: any(named: 'renderedClaims'),
          ),
        ).thenAnswer((_) async => const <IdentityClaim>[]);

        final profileRepo = MockProfileRepository();
        when(
          () => profileRepo.getCachedProfile(pubkey: any(named: 'pubkey')),
        ).thenAnswer((_) async => null);
        when(() => profileRepo.isVanished(any())).thenReturn(false);
        when(
          () => profileRepo.watchProfile(pubkey: any(named: 'pubkey')),
        ).thenAnswer((_) => const Stream<UserProfile?>.empty());
        when(
          () => profileRepo.fetchFreshProfile(pubkey: pubkeyA),
        ).thenAnswer((_) async => profileA);
        when(
          () => profileRepo.fetchFreshProfile(pubkey: pubkeyB),
        ).thenAnswer((_) => bobFetchCompleter.future);
        when(
          () => profileRepo.fetchRawProfileForDisplay(
            pubkey: any(named: 'pubkey'),
          ),
        ).thenAnswer((_) async => null);
        when(
          () => profileRepo.cachedIdentityTags(any()),
        ).thenAnswer((_) async => null);
        when(
          () => profileRepo.freshIdentityTags(
            pubkey: any(named: 'pubkey'),
            kind0Tags: any(named: 'kind0Tags'),
          ),
        ).thenAnswer((_) async => const <List<String>>[]);

        when(() => nostrClient.publicKey).thenReturn(viewerHex);
        when(() => authService.currentPublicKeyHex).thenReturn(viewerHex);

        final container = ProviderContainer(
          overrides: [
            ...getStandardTestOverrides(
              mockAuthService: authService,
              mockNostrService: nostrClient,
              nostrSession: const NostrSessionReadiness.identityKnown(
                pubkey: viewerHex,
              ),
              mockFollowRepository: followRepository,
              mockProfileRepository: profileRepo,
            ),
            identityClaimsRepositoryProvider.overrideWithValue(identityClaims),
            contentBlocklistRepositoryProvider.overrideWithValue(
              blocklistRepository,
            ),
            likesRepositoryProvider.overrideWithValue(likesRepository),
            repostsRepositoryProvider.overrideWithValue(repostsRepository),
            commentsRepositoryProvider.overrideWithValue(commentsRepository),
            videosRepositoryProvider.overrideWithValue(videosRepository),
            videoEventServiceProvider.overrideWithValue(videoEventService),
            officialAccountsServiceProvider.overrideWithValue(officials),
            isDmRestrictedProvider.overrideWith((ref) => false),
            userProfileStatsReactiveProvider(
              pubkeyA,
            ).overrideWith((ref) => const Stream<ProfileStats?>.empty()),
            userProfileStatsReactiveProvider(
              pubkeyB,
            ).overrideWith((ref) => const Stream<ProfileStats?>.empty()),
            nip05ClaimVerificationProvider(
              Nip05Claim(pubkey: pubkeyA, nip05: '_@alice.divine.video'),
            ).overrideWith((ref) async => Nip05VerificationStatus.verified),
            nip05ClaimVerificationProvider(
              Nip05Claim(pubkey: pubkeyB, nip05: '_@bob.divine.video'),
            ).overrideWith((ref) async => Nip05VerificationStatus.verified),
          ],
        );
        addTearDown(container.dispose);

        final router = GoRouter(
          initialLocation: '/profile/$npubA',
          redirect: (_, state) => profileOwnerRedirectTarget(
            location: state.matchedLocation,
            matchedTemplate: state.fullPath,
            currentPublicKeyHex: viewerHex,
          ),
          routes: [
            GoRoute(
              path: '/profile/:npub',
              builder: (_, _) => const Scaffold(body: SizedBox.shrink()),
            ),
            GoRoute(
              path: OtherProfileScreen.pathWithNpub,
              builder: (_, state) => BlocProvider<PeopleListsBloc>.value(
                value: peopleListsBloc,
                child: OtherProfileScreenRouter(
                  npub: state.pathParameters['npub']!,
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // Profile A is displayed.
        expect(find.text('Alice Alpha'), findsOneWidget);
        expect(find.textContaining('Alice bio text'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is UserAvatar && w.imageUrl == profileA.picture,
          ),
          findsOneWidget,
        );

        // Navigate directly from profile A to profile B without going Home.
        router.go('/profile/$npubB');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // Even while profile B's fetch is still in flight, profile A's identity
        // must not appear in profile B's header.
        expect(find.text('Alice Alpha'), findsNothing);
        expect(find.textContaining('Alice bio text'), findsNothing);
        expect(find.textContaining('alice'), findsNothing);
        expect(
          find.byWidgetPredicate(
            (w) => w is UserAvatar && w.imageUrl == profileA.picture,
          ),
          findsNothing,
        );

        // Complete profile B's fetch and verify B's identity renders.
        bobFetchCompleter.complete(profileB);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Bob Bravo'), findsOneWidget);
        expect(find.textContaining('Bob bio text'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is UserAvatar && w.imageUrl == profileB.picture,
          ),
          findsOneWidget,
        );
        expect(find.text('Alice Alpha'), findsNothing);
        verify(() => profileRepo.fetchFreshProfile(pubkey: pubkeyB)).called(
          greaterThanOrEqualTo(1),
        );

        // Unmount before container teardown so no skeleton timers stay pending.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      're-creates OtherProfileBloc and resets hints when npub changes in place',
      (tester) async {
        final pubkeyA = testPubkeyFromSeed(31);
        final pubkeyB = testPubkeyFromSeed(42);
        final npubA = NostrKeyUtils.encodePubKey(pubkeyA);
        final npubB = NostrKeyUtils.encodePubKey(pubkeyB);
        const viewerHex = syntheticTestPubkey;

        final profileA = UserProfile(
          pubkey: pubkeyA,
          displayName: 'Alice Loaded',
          about: 'Alice bio',
          picture: 'https://example.com/alice-loaded.jpg',
          rawData: const {},
          createdAt: DateTime(2026),
          eventId: '3' * 64,
        );

        final identityClaims = _MockIdentityClaimsRepository();
        when(
          () => identityClaims.cachedVerifiedClaims(
            pubkey: any(named: 'pubkey'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => null);
        when(
          () => identityClaims.resolveClaims(
            pubkey: any(named: 'pubkey'),
            freshTags: any(named: 'freshTags'),
            cached: any(named: 'cached'),
            renderedClaims: any(named: 'renderedClaims'),
          ),
        ).thenAnswer((_) async => const <IdentityClaim>[]);

        final profileRepo = MockProfileRepository();
        when(
          () => profileRepo.getCachedProfile(pubkey: any(named: 'pubkey')),
        ).thenAnswer((_) async => null);
        when(() => profileRepo.isVanished(any())).thenReturn(false);
        when(
          () => profileRepo.watchProfile(pubkey: any(named: 'pubkey')),
        ).thenAnswer((_) => const Stream<UserProfile?>.empty());
        when(
          () => profileRepo.fetchFreshProfile(pubkey: pubkeyA),
        ).thenAnswer((_) async => profileA);
        when(
          () => profileRepo.fetchFreshProfile(pubkey: pubkeyB),
        ).thenAnswer((_) async => null);
        when(
          () => profileRepo.fetchRawProfileForDisplay(
            pubkey: any(named: 'pubkey'),
          ),
        ).thenAnswer((_) async => null);
        when(
          () => profileRepo.cachedIdentityTags(any()),
        ).thenAnswer((_) async => null);
        when(
          () => profileRepo.freshIdentityTags(
            pubkey: any(named: 'pubkey'),
            kind0Tags: any(named: 'kind0Tags'),
          ),
        ).thenAnswer((_) async => const <List<String>>[]);

        when(() => nostrClient.publicKey).thenReturn(viewerHex);
        when(() => authService.currentPublicKeyHex).thenReturn(viewerHex);

        final container = ProviderContainer(
          overrides: [
            ...getStandardTestOverrides(
              mockAuthService: authService,
              mockNostrService: nostrClient,
              nostrSession: const NostrSessionReadiness.identityKnown(
                pubkey: viewerHex,
              ),
              mockFollowRepository: followRepository,
              mockProfileRepository: profileRepo,
            ),
            identityClaimsRepositoryProvider.overrideWithValue(identityClaims),
            contentBlocklistRepositoryProvider.overrideWithValue(
              blocklistRepository,
            ),
            likesRepositoryProvider.overrideWithValue(likesRepository),
            repostsRepositoryProvider.overrideWithValue(repostsRepository),
            commentsRepositoryProvider.overrideWithValue(commentsRepository),
            videosRepositoryProvider.overrideWithValue(videosRepository),
            videoEventServiceProvider.overrideWithValue(videoEventService),
            officialAccountsServiceProvider.overrideWithValue(officials),
            isDmRestrictedProvider.overrideWith((ref) => false),
            userProfileStatsReactiveProvider(
              pubkeyA,
            ).overrideWith((ref) => const Stream<ProfileStats?>.empty()),
            userProfileStatsReactiveProvider(
              pubkeyB,
            ).overrideWith((ref) => const Stream<ProfileStats?>.empty()),
          ],
        );
        addTearDown(container.dispose);

        final activeProfile = ValueNotifier<(String, String?)>((
          npubA,
          'Alice Hint',
        ));
        addTearDown(activeProfile.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
              home: BlocProvider<PeopleListsBloc>.value(
                value: peopleListsBloc,
                child: ValueListenableBuilder<(String, String?)>(
                  valueListenable: activeProfile,
                  builder: (_, current, _) => OtherProfileScreen(
                    npub: current.$1,
                    displayNameHint: current.$2,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final blocA = BlocProvider.of<OtherProfileBloc>(
          tester.element(find.byType(OtherProfileView)),
        );
        expect(blocA.pubkey, equals(pubkeyA));
        expect(find.text('Alice Loaded'), findsOneWidget);

        // Switch in place to profile B (which has no kind-0, only a hint).
        activeProfile.value = (npubB, 'Bob Hint');
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final blocB = BlocProvider.of<OtherProfileBloc>(
          tester.element(find.byType(OtherProfileView)),
        );
        expect(blocB, isNot(same(blocA)));
        expect(blocB.pubkey, equals(pubkeyB));
        expect(find.text('Alice Loaded'), findsNothing);
        expect(find.text('Alice Hint'), findsNothing);
        expect(find.textContaining('Alice bio'), findsNothing);
        expect(find.text('Bob Hint'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'transitions cleanly across OwnProfile <-> OtherProfile A -> '
      'OtherProfile B -> OwnProfile without stale header names',
      (tester) async {
        const viewerHex = syntheticTestPubkey;
        final viewerNpub = NostrKeyUtils.encodePubKey(viewerHex);
        final pubkeyA = testPubkeyFromSeed(51);
        final pubkeyB = testPubkeyFromSeed(62);
        final npubA = NostrKeyUtils.encodePubKey(pubkeyA);
        final npubB = NostrKeyUtils.encodePubKey(pubkeyB);

        final profileA = UserProfile(
          pubkey: pubkeyA,
          displayName: 'Creator One',
          about: 'Creator One bio',
          rawData: const {},
          createdAt: DateTime(2026),
          eventId: '4' * 64,
        );
        final profileB = UserProfile(
          pubkey: pubkeyB,
          displayName: 'Creator Two',
          about: 'Creator Two bio',
          rawData: const {},
          createdAt: DateTime(2026),
          eventId: '5' * 64,
        );

        final identityClaims = _MockIdentityClaimsRepository();
        when(
          () => identityClaims.cachedVerifiedClaims(
            pubkey: any(named: 'pubkey'),
            tags: any(named: 'tags'),
          ),
        ).thenAnswer((_) async => null);
        when(
          () => identityClaims.resolveClaims(
            pubkey: any(named: 'pubkey'),
            freshTags: any(named: 'freshTags'),
            cached: any(named: 'cached'),
            renderedClaims: any(named: 'renderedClaims'),
          ),
        ).thenAnswer((_) async => const <IdentityClaim>[]);

        final profileRepo = MockProfileRepository();
        when(
          () => profileRepo.getCachedProfile(pubkey: any(named: 'pubkey')),
        ).thenAnswer((_) async => null);
        when(() => profileRepo.isVanished(any())).thenReturn(false);
        when(
          () => profileRepo.watchProfile(pubkey: any(named: 'pubkey')),
        ).thenAnswer((_) => const Stream<UserProfile?>.empty());
        when(
          () => profileRepo.fetchFreshProfile(pubkey: pubkeyA),
        ).thenAnswer((_) async => profileA);
        when(
          () => profileRepo.fetchFreshProfile(pubkey: pubkeyB),
        ).thenAnswer((_) async => profileB);
        when(
          () => profileRepo.fetchRawProfileForDisplay(
            pubkey: any(named: 'pubkey'),
          ),
        ).thenAnswer((_) async => null);
        when(
          () => profileRepo.cachedIdentityTags(any()),
        ).thenAnswer((_) async => null);
        when(
          () => profileRepo.freshIdentityTags(
            pubkey: any(named: 'pubkey'),
            kind0Tags: any(named: 'kind0Tags'),
          ),
        ).thenAnswer((_) async => const <List<String>>[]);

        when(() => nostrClient.publicKey).thenReturn(viewerHex);
        when(() => authService.currentPublicKeyHex).thenReturn(viewerHex);

        final container = ProviderContainer(
          overrides: [
            ...getStandardTestOverrides(
              mockAuthService: authService,
              mockNostrService: nostrClient,
              nostrSession: const NostrSessionReadiness.identityKnown(
                pubkey: viewerHex,
              ),
              mockFollowRepository: followRepository,
              mockProfileRepository: profileRepo,
            ),
            identityClaimsRepositoryProvider.overrideWithValue(identityClaims),
            contentBlocklistRepositoryProvider.overrideWithValue(
              blocklistRepository,
            ),
            likesRepositoryProvider.overrideWithValue(likesRepository),
            repostsRepositoryProvider.overrideWithValue(repostsRepository),
            commentsRepositoryProvider.overrideWithValue(commentsRepository),
            videosRepositoryProvider.overrideWithValue(videosRepository),
            videoEventServiceProvider.overrideWithValue(videoEventService),
            officialAccountsServiceProvider.overrideWithValue(officials),
            isDmRestrictedProvider.overrideWith((ref) => false),
            userProfileStatsReactiveProvider(
              pubkeyA,
            ).overrideWith((ref) => const Stream<ProfileStats?>.empty()),
            userProfileStatsReactiveProvider(
              pubkeyB,
            ).overrideWith((ref) => const Stream<ProfileStats?>.empty()),
          ],
        );
        addTearDown(container.dispose);

        final router = GoRouter(
          initialLocation: '/profile/$viewerNpub',
          redirect: (_, state) => profileOwnerRedirectTarget(
            location: state.matchedLocation,
            matchedTemplate: state.fullPath,
            currentPublicKeyHex: viewerHex,
          ),
          routes: [
            GoRoute(
              path: '/profile/:npub',
              builder: (_, _) => const Scaffold(
                body: Center(child: Text('Own Profile Surface')),
              ),
            ),
            GoRoute(
              path: OtherProfileScreen.pathWithNpub,
              builder: (_, state) => BlocProvider<PeopleListsBloc>.value(
                value: peopleListsBloc,
                child: OtherProfileScreenRouter(
                  npub: state.pathParameters['npub']!,
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pump();

        // 1. Own profile.
        expect(find.text('Own Profile Surface'), findsOneWidget);

        // 2. OwnProfile -> OtherProfile A.
        router.go('/profile/$npubA');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Creator One'), findsOneWidget);
        expect(find.text('Own Profile Surface'), findsNothing);

        // 3. OtherProfile A -> OtherProfile B directly.
        router.go('/profile/$npubB');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Creator Two'), findsOneWidget);
        expect(find.text('Creator One'), findsNothing);

        // 4. OtherProfile B -> OwnProfile.
        router.go('/profile/$viewerNpub');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Own Profile Surface'), findsOneWidget);
        expect(find.text('Creator Two'), findsNothing);
        expect(find.text('Creator One'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  });
}
