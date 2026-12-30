// ABOUTME: Tests for ProfileHeaderWidget
// ABOUTME: Verifies profile header displays avatar, stats, name, bio, and npub correctly

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:badge_repository/badge_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:cache_sync/cache_sync.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:db_client/db_client.dart'
    show PendingProfileSaveEntry, PendingProfileSaveStatus;
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iap_repository/iap_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_cache/media_cache.dart' show CancellableCacheOperation;
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/blocs/my_profile/my_profile_bloc.dart';
import 'package:openvine/blocs/other_profile/other_profile_bloc.dart';
import 'package:openvine/blocs/others_followers/others_followers_bloc.dart';
import 'package:openvine/blocs/verify/confirmation_requirement.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/monetization/monetization_storefront_policy.dart';
import 'package:openvine/features/people_lists/bloc/people_lists_bloc.dart';
import 'package:openvine/features/people_lists/view/people_list_membership_indicator.dart';
import 'package:openvine/l10n/generated/app_localizations_en.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/providers/account_enforcement_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nip05_verification_provider.dart';
import 'package:openvine/providers/og_diviner_eligibility_provider.dart';
import 'package:openvine/providers/supporter_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/screens/badges/badge_editor_screen.dart';
import 'package:openvine/screens/badges/badges_screen.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/screens/settings/supporter_screen.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth/registered_key_conflict_store.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/services/og_viner_cache_service.dart';
import 'package:openvine/services/stats_visibility_preferences.dart';
import 'package:openvine/services/supporter_api_client.dart';
import 'package:openvine/services/supporter_repository.dart';
import 'package:openvine/utils/divine_login_banner_dismissal.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/secure_account_prompt_dismissal.dart';
import 'package:openvine/utils/supporter_prompt_dismissal.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/og_beta_badge.dart';
import 'package:openvine/widgets/og_viner_badge.dart';
import 'package:openvine/widgets/profile/confirmed_profile_checkmark.dart';
import 'package:openvine/widgets/profile/profile_action_buttons_widget.dart';
import 'package:openvine/widgets/profile/profile_actions_sheet/profile_actions_sheet.dart';
import 'package:openvine/widgets/profile/profile_confirmation_sheet.dart';
import 'package:openvine/widgets/profile/profile_header_stats_row.dart';
import 'package:openvine/widgets/profile/profile_header_widget.dart';
import 'package:openvine/widgets/profile/profile_stats_row_widget.dart';
import 'package:openvine/widgets/profile/profile_unique_identifier.dart';
import 'package:openvine/widgets/profile/profile_website_row.dart';
import 'package:openvine/widgets/profile/supporter_halo_wings.dart';
import 'package:openvine/widgets/profile/verified_accounts_row.dart';
import 'package:openvine/widgets/special_profile_checkmark.dart';
import 'package:openvine/widgets/supporter_membership.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/user_profile_tile.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../helpers/decoded_images.dart';
import '../../helpers/finders.dart';
import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockMyProfileBloc extends MockBloc<MyProfileEvent, MyProfileState>
    implements MyProfileBloc {}

class _MockOthersFollowersBloc
    extends MockBloc<OthersFollowersEvent, OthersFollowersState>
    implements OthersFollowersBloc {}

class _MockPeopleListsBloc extends MockBloc<PeopleListsEvent, PeopleListsState>
    implements PeopleListsBloc {}

class _MockOtherProfileBloc
    extends MockBloc<OtherProfileEvent, OtherProfileState>
    implements OtherProfileBloc {}

class _MockBackgroundPublishBloc
    extends MockBloc<BackgroundPublishEvent, BackgroundPublishState>
    implements BackgroundPublishBloc {}

class _MockSupporterApiClient extends Mock implements SupporterApiClient {}

/// English with the supporter headline's name in mid-sentence, as a
/// translation may place it.
class _MidSentenceNameLocalizations extends AppLocalizationsEn {
  @override
  String supporterLightboxHeadline(String name, String badge) =>
      'As a $badge, $name keeps Divine going';
}

class _MidSentenceNameDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _MidSentenceNameDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'en';

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(_MidSentenceNameLocalizations());

  @override
  bool shouldReload(_MidSentenceNameDelegate old) => false;
}

class _MockBadgeRepository extends Mock implements BadgeRepository {}

/// Hides [hidden] the way a mute or someone blocking us does: through the
/// feed-hide policy, with no block of ours behind it.
class _FeedHiddenBlocklistRepository extends ContentBlocklistRepository {
  _FeedHiddenBlocklistRepository(this.hidden);

  final Set<String> hidden;

  @override
  bool shouldFilterFromFeeds(String pubkey) => hidden.contains(pubkey);
}

// Mock classes
class MockFollowRepository extends Mock implements FollowRepository {
  @override
  List<String> get followingPubkeys => [];

  @override
  Stream<List<String>> get followingStream => Stream.value([]);

  @override
  bool get isInitialized => true;

  @override
  int get followingCount => 0;

  @override
  Future<List<String>> getMyFollowers() async => [];

  @override
  Future<List<String>> getFollowers(String pubkey) async => [];

  @override
  bool isFollowing(String pubkey) => false;

  @override
  Stream<FollowersSnapshot> watchMyFollowerSummary(String owner) =>
      watchMyFollowers();

  @override
  Stream<FollowersSnapshot> watchMyFollowers() {
    return Stream.value(const FollowersSnapshot(pubkeys: <String>[], count: 0));
  }

  @override
  Stream<CacheResult<FollowingSnapshot>> watchMyFollowingCached({
    bool forceRefresh = false,
  }) {
    return Stream.value(
      const CacheResult.live(FollowingSnapshot(pubkeys: <String>[], count: 0)),
    );
  }

  @override
  Future<int> getMyFollowerCount() async => 0;

  @override
  Future<int> getFollowerCount(String pubkey) async => 0;
}

class MockNostrClient extends Mock implements NostrClient {
  MockNostrClient({this.testPublicKey = testUserHex});

  final String testPublicKey;

  @override
  bool get hasKeys => true;

  @override
  String get publicKey => testPublicKey;

  @override
  bool get isInitialized => true;

  @override
  int get connectedRelayCount => 1;
}

class _FakeCacheDao implements CacheDao {
  @override
  Future<CacheEntry?> readEntry(String key) async => null;

  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) async {}

  @override
  Future<void> delete(String key) async {}

  @override
  Future<void> deletePrefix(String prefix) async {}

  @override
  Future<int> totalPayloadBytes() async => 0;

  @override
  Future<void> evictOldest(int bytesToFree) async {}
}

class MockAuthService extends Mock implements AuthService {
  @override
  Stream<AccountActivationReceipt?> get accountActivationChanges =>
      const Stream.empty();

  MockAuthService({
    this.isAnonymousValue = false,
    bool hasExpiredOAuthSessionValue = false,
    this.isRpcUpgradeInProgressValue = false,
    this.tryRefreshResult = false,
  }) : expiredOAuthSession = ValueNotifier(hasExpiredOAuthSessionValue);

  final bool isAnonymousValue;

  /// Set its value to flip the flag while the header is mounted, as a refused
  /// mid-session refresh does (#9943).
  final ValueNotifier<bool> expiredOAuthSession;
  final bool isRpcUpgradeInProgressValue;
  final bool tryRefreshResult;

  /// Number of times [tryRefreshExpiredSession] was called. The override below
  /// bypasses `noSuchMethod`, so mocktail's `verify` cannot see these calls.
  int tryRefreshCallCount = 0;

  @override
  bool get isAnonymous => isAnonymousValue;

  @override
  bool get isAuthenticated => true;

  @override
  String? get currentPublicKeyHex => testUserHex;

  @override
  Stream<AuthState> get authStateStream =>
      Stream.value(AuthState.authenticated);

  @override
  Stream<AuthRpcCapability> get authRpcCapabilityStream => const Stream.empty();

  @override
  AuthRpcCapability get authRpcCapability => AuthRpcCapability.unavailable;

  @override
  bool get canPublishNostrWritesNow => false;

  @override
  bool get hasExpiredOAuthSession => expiredOAuthSession.value;

  @override
  ValueListenable<bool> get expiredOAuthSessionListenable =>
      expiredOAuthSession;

  @override
  bool get isRpcUpgradeInProgress => isRpcUpgradeInProgressValue;

  @override
  Future<bool> tryRefreshExpiredSession() async {
    tryRefreshCallCount++;
    return tryRefreshResult;
  }
}

const String testUserHex = syntheticTestPubkey;
const issuerUserHex =
    '4f071cf08328c9d9dbb21f5d9d1e51fe2ecf4e7de5a4e59ecdf356f6a6f49f22';
const recipientUserHex =
    '4ac3abe4d7c0bdfb3e5f2f904f4c7e7f60cd4b4ebe1f8b6eea9e969fbac0b7aa';
final String _dismissedDivineLoginBannerKey =
    DivineLoginBannerDismissalStore.keyFor(testUserHex);

/// Minimal fake [DivineVideoDraft] for use in [BackgroundUpload] test fixtures.
class _FakeDraft extends Fake implements DivineVideoDraft {
  @override
  String get id => 'fake-draft-id';
}

/// The accepted "Diviner of the Day" badge, awarded to [recipients]: by
/// default the signed-in [testUserHex] and [recipientUserHex].
ProfileBadgeViewData _dailyDivinerBadgeView({
  List<String> recipients = const [testUserHex, recipientUserHex],
}) => ProfileBadgeViewData(
  badge: const Nip58ProfileBadgeRef(
    definitionCoordinate: '30009:$issuerUserHex:daily-diviner',
    awardEventId:
        '00000000000000000000000000000000000000000000000000000000000000aa',
  ),
  award: Nip58BadgeAward(
    event: _badgeAwardEvent(recipients: recipients),
    definitionCoordinate: '30009:$issuerUserHex:daily-diviner',
    recipientPubkeys: recipients,
  ),
  definition: Nip58BadgeDefinition(
    event: _badgeDefinitionEvent(),
    coordinate: '30009:$issuerUserHex:daily-diviner',
    dTag: 'daily-diviner',
    name: 'Diviner of the Day',
    description: 'A daily badge for people who keep the network weird.',
    thumbnails: const ['https://example.com/daily-diviner-thumb.png'],
  ),
);

Event _badgeDefinitionEvent() {
  return Event.fromJson({
    'id': '00000000000000000000000000000000000000000000000000000000000000bb',
    'pubkey': issuerUserHex,
    'created_at': 1000,
    'kind': EventKind.badgeDefinition,
    'tags': [
      ['d', 'daily-diviner'],
      ['name', 'Diviner of the Day'],
    ],
    'content': '',
    'sig': '',
  });
}

Event _badgeAwardEvent({
  List<String> recipients = const [testUserHex, recipientUserHex],
}) {
  return Event.fromJson({
    'id': '00000000000000000000000000000000000000000000000000000000000000aa',
    'pubkey': issuerUserHex,
    'created_at': 1001,
    'kind': EventKind.badgeAward,
    'tags': [
      ['a', '30009:$issuerUserHex:daily-diviner'],
      for (final recipient in recipients) ['p', recipient],
    ],
    'content': '',
    'sig': '',
  });
}

ProfileBadgeViewData _acceptedBadge(String name, String dTag) {
  final coordinate = '30009:$issuerUserHex:$dTag';
  return ProfileBadgeViewData(
    badge: Nip58ProfileBadgeRef(
      definitionCoordinate: coordinate,
      awardEventId:
          '00000000000000000000000000000000000000000000000000000000000000aa',
    ),
    award: Nip58BadgeAward(
      event: _badgeAwardEvent(),
      definitionCoordinate: coordinate,
      recipientPubkeys: const [testUserHex],
    ),
    definition: Nip58BadgeDefinition(
      event: _badgeDefinitionEvent(),
      coordinate: coordinate,
      dTag: dTag,
      name: name,
    ),
  );
}

void main() {
  group('ProfileHeaderWidget', () {
    late MockFollowRepository mockFollowRepository;
    late MockNostrClient mockNostrClient;

    UserProfile createTestProfile({
      String? displayName,
      String? name,
      String? about,
      String? picture,
      String? nip05,
      String? website,
      Map<String, dynamic> rawData = const {},
      DateTime? createdAt,
      String eventId = 'test-event',
      String pubkey = testUserHex,
    }) {
      return UserProfile(
        pubkey: pubkey,
        rawData: {
          'display_name': ?displayName,
          'name': ?name,
          'about': ?about,
          'picture': ?picture,
          'nip05': ?nip05,
          'website': ?website,
          ...rawData,
        },
        displayName: displayName,
        name: name,
        about: about,
        picture: picture,
        nip05: nip05,
        website: website,
        createdAt: createdAt ?? DateTime.now(),
        eventId: eventId,
      );
    }

    setUp(() async {
      mockFollowRepository = MockFollowRepository();
      mockNostrClient = MockNostrClient();
      await CacheSync.init(dao: _FakeCacheDao());

      // Profile pictures must not open the shared disk cache and leave its
      // database cleanup timer behind in the merged test isolate.
      final imageCache = createMockMediaCacheManager();
      when(() => imageCache.getFileFromCache(any()))
          .thenAnswer((_) async => null);
      when(
        () => imageCache.cacheFileCancellable(
          any(),
          key: any(named: 'key'),
          authHeaders: any(named: 'authHeaders'),
        ),
      ).thenAnswer(
        (_) => CancellableCacheOperation.fromStream(const Stream.empty()),
      );
      debugImageCacheOverride = imageCache;
    });

    tearDown(() {
      debugImageCacheOverride = null;
      debugUsesAppleAppStoreTipPolicyOverride = null;
    });

    setUpAll(() async {
      SharedPreferences.setMockInitialValues({});
    });

    final enL10n = lookupAppLocalizations(const Locale('en'));

    Widget buildTestWidget({
      required String userIdHex,
      required bool isOwnProfile,
      int videoCount = 10,
      ProfileRepository? profileRepository,
      // Backs the own-profile failed-save banner (#8389).
      ProfileRepository? pendingSaveRepository,
      UserProfile? profile,
      UserProfile? suppliedProfile,
      ProfileStats? profileStats,
      bool profileIsLoading = false,
      // Resolves the fetched profile when the test chooses to.
      Future<UserProfile?>? profileLoad,
      bool isAnonymous = false,
      bool isAccountEnforced = false,
      VoidCallback? onEnforcementRead,
      bool hasExpiredSession = false,
      bool isRpcUpgradeInProgress = false,
      bool tryRefreshResult = false,
      SharedPreferences? sharedPreferences,
      String? displayNameHint,
      String? avatarUrlHint,
      MyProfileState? myProfileState,
      MyProfileBloc? myProfileBloc,
      bool provideMyProfileBloc = true,
      PeopleListsState? peopleListsState,
      BackgroundPublishState? backgroundPublishState,
      Stream<BackgroundPublishState>? backgroundPublishStream,
      List<ProfileBadgeViewData> acceptedProfileBadges = const [],
      ContentBlocklistRepository? blocklistRepository,
      MockGoRouter? goRouter,
      bool confirmationSignIn = false,
      bool canBuyConfirmation = false,
      ThemeData? theme,
      bool disableAnimations = false,
      bool accessibleNavigation = false,
      TextScaler? textScaler,
      Locale locale = const Locale('en'),
      // Ahead of the app's own, so one of these wins for its type.
      List<LocalizationsDelegate<dynamic>> extraDelegates = const [],
      bool renderHeader = true,
      // Puts the header in a nested navigator, as the profile tab does.
      bool inTabNavigator = false,
      MockAuthService? authService,
      bool isVanished = false,
      OtherProfileState? otherProfileState,
      bool isOgDiviner = false,
      bool eligibilityIsLoading = false,
      Nip05VerificationStatus verificationStatus =
          Nip05VerificationStatus.verified,
      SupporterApiClient? supporterClient,
      SupporterRepository? supporterRepository,
      ConfirmationAccess? ownConfirmationAccess,
      ConfirmationAccessReader? ownConfirmationAccessReader,
      RegisteredKeyConflict? registeredKeyConflict,
    }) {
      // Pass authService when the test needs the same instance across pumps —
      // e.g. to read tryRefreshCallCount after the header has been unmounted.
      final effectiveAuthService =
          authService ??
          MockAuthService(
            isAnonymousValue: isAnonymous,
            hasExpiredOAuthSessionValue: hasExpiredSession,
            isRpcUpgradeInProgressValue: isRpcUpgradeInProgress,
            tryRefreshResult: tryRefreshResult,
          );

      final mockPublishBloc = _MockBackgroundPublishBloc();
      final publishState =
          backgroundPublishState ?? const BackgroundPublishState();
      when(() => mockPublishBloc.state).thenReturn(publishState);
      whenListen(
        mockPublishBloc,
        backgroundPublishStream ?? const Stream<BackgroundPublishState>.empty(),
        initialState: publishState,
      );
      final badgeRepository = _MockBadgeRepository();
      when(
        () => badgeRepository.watchAcceptedBadgesForProfile(
          any(),
          showing: any(named: 'showing'),
        ),
      ).thenAnswer((_) => Stream.value(acceptedProfileBadges));

      // renderHeader: false keeps the surrounding tree (and any route already
      // pushed on the navigator) intact while the header itself unmounts.
      Widget header = renderHeader
          ? ProfileHeaderWidget(
              userIdHex: userIdHex,
              isOwnProfile: isOwnProfile,
              videoCount: videoCount,
              profile: suppliedProfile,
              profileStats: profileStats,
              displayNameHint: displayNameHint,
              avatarUrlHint: avatarUrlHint,
            )
          : const SizedBox.shrink();

      if (isOwnProfile) {
        if (provideMyProfileBloc) {
          final MyProfileBloc effectiveMyProfileBloc;
          if (myProfileBloc != null) {
            effectiveMyProfileBloc = myProfileBloc;
          } else {
            final mockMyProfileBloc = _MockMyProfileBloc();
            final state =
                myProfileState ??
                (profile != null
                    ? MyProfileUpdated(profile: profile)
                    : const MyProfileInitial());
            when(() => mockMyProfileBloc.state).thenReturn(state);
            effectiveMyProfileBloc = mockMyProfileBloc;
          }
          header = BlocProvider<MyProfileBloc>.value(
            value: effectiveMyProfileBloc,
            child: header,
          );
        }
        // When provideMyProfileBloc is false, the header is rendered without a
        // MyProfileBloc ancestor — the cold-start pre-scope window where
        // profileRepository isn't ready yet.
      } else {
        final mockOthersFollowersBloc = _MockOthersFollowersBloc();
        when(
          () => mockOthersFollowersBloc.state,
        ).thenReturn(const OthersFollowersState());
        final mockPeopleListsBloc = _MockPeopleListsBloc();
        whenListen(
          mockPeopleListsBloc,
          const Stream<PeopleListsState>.empty(),
          initialState: peopleListsState ?? const PeopleListsState(),
        );
        _MockOtherProfileBloc? mockOtherProfileBloc;
        if (otherProfileState != null) {
          mockOtherProfileBloc = _MockOtherProfileBloc();
          whenListen(
            mockOtherProfileBloc,
            const Stream<OtherProfileState>.empty(),
            initialState: otherProfileState,
          );
        }
        header = MultiBlocProvider(
          providers: [
            BlocProvider<OthersFollowersBloc>.value(
              value: mockOthersFollowersBloc,
            ),
            BlocProvider<PeopleListsBloc>.value(value: mockPeopleListsBloc),
            if (mockOtherProfileBloc != null)
              BlocProvider<OtherProfileBloc>.value(value: mockOtherProfileBloc),
          ],
          child: header,
        );
      }

      // Wrap with BackgroundPublishBloc — available everywhere in the real app
      // tree and required by the session-expired nav deferral logic.
      header = BlocProvider<BackgroundPublishBloc>.value(
        value: mockPublishBloc,
        child: header,
      );

      final scoped = ProviderScope(
        overrides: [
          // Membership has separate account/lifecycle coverage; a supporter
          // client is only wired in by the public supporter status tests.
          supporterApiConfiguredProvider.overrideWithValue(
            supporterClient != null,
          ),
          ...getStandardTestOverrides(
            mockNostrService: mockNostrClient,
            mockSharedPreferences: sharedPreferences,
            mockNip05VerificationService: createMockNip05VerificationService(),
            mockFollowRepository: mockFollowRepository,
            supporterApiClient: supporterClient,
            confirmationAccessReader:
                ownConfirmationAccessReader ??
                (ownConfirmationAccess != null
                    ? ({bool refresh = false}) async => ownConfirmationAccess
                    : null),
          ),
          if (profileRepository != null)
            profileReadRepositoryProvider.overrideWithValue(profileRepository),
          if (pendingSaveRepository != null)
            profileRepositoryProvider.overrideWithValue(pendingSaveRepository),
          if (supporterRepository != null)
            supporterRepositoryProvider.overrideWithValue(supporterRepository),
          supporterStoreBillingAvailableProvider.overrideWithValue(
            canBuyConfirmation,
          ),
          isFeatureEnabledProvider(
            FeatureFlag.confirmationSignIn,
          ).overrideWithValue(confirmationSignIn),
          profileVanishedProvider(userIdHex).overrideWith((ref) => isVanished),
          if ((profile ?? suppliedProfile)?.nip05 case final String claim)
            nip05ClaimVerificationProvider(
              Nip05Claim(pubkey: userIdHex, nip05: claim),
            ).overrideWith((ref) async => verificationStatus),
          ogDivinerEligibilityProvider.overrideWith(
            eligibilityIsLoading
                ? (ref, pubkey) => Completer<bool>().future
                : (ref, pubkey) async => isOgDiviner && pubkey == userIdHex,
          ),
          fetchUserProfileProvider(userIdHex).overrideWith(
            profileLoad != null
                ? (ref) => profileLoad
                : profileIsLoading
                ? (ref) => Completer<UserProfile?>().future
                : (ref) async => profile,
          ),
          userProfileStatsReactiveProvider(userIdHex).overrideWith(
            (ref) => profileStats != null
                ? Stream.value(profileStats)
                : const Stream<ProfileStats?>.empty(),
          ),
          authServiceProvider.overrideWithValue(effectiveAuthService),
          isAccountEnforcedProvider.overrideWith((ref) {
            onEnforcementRead?.call();
            return isAccountEnforced;
          }),
          badgeRepositoryProvider.overrideWithValue(badgeRepository),
          if (blocklistRepository != null)
            contentBlocklistRepositoryProvider.overrideWithValue(
              blocklistRepository,
            ),
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          registeredKeyConflictProvider.overrideWithValue(
            registeredKeyConflict,
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: [
            ...extraDelegates,
            ...appLocalizationsDelegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: locale,
          theme: theme,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: disableAnimations,
                accessibleNavigation: accessibleNavigation,
                textScaler: textScaler ?? MediaQuery.textScalerOf(context),
              ),
              child: Scaffold(
                body: inTabNavigator
                    ? Navigator(
                        onGenerateRoute: (_) => MaterialPageRoute<void>(
                          builder: (_) => SingleChildScrollView(child: header),
                        ),
                      )
                    : SingleChildScrollView(child: header),
              ),
            ),
          ),
        ),
      );

      return goRouter == null
          ? scoped
          : MockGoRouterProvider(goRouter: goRouter, child: scoped);
    }

    for (final domain in ['divine.video', 'openvine.co']) {
      testWidgets(
        'sanitizes the own-profile domain from a legacy $domain claim',
        (tester) async {
          final profile = createTestProfile(
            nip05: 'a\u0301\u0301\u0301lice@$domain',
          );
          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: profile,
              verificationStatus: Nip05VerificationStatus.failed,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('a\u0301\u0301lice.divine.video'), findsOneWidget);
          expect(
            find.text('a\u0301\u0301\u0301lice.divine.video'),
            findsNothing,
          );
        },
      );
    }

    for (final ownProfile in [true, false]) {
      for (final (nip05, status) in [
        ('_@alice.divine.video', Nip05VerificationStatus.verified),
        ('alice@divine.video', Nip05VerificationStatus.verified),
        ('alice@openvine.co', Nip05VerificationStatus.verified),
        ('_@alice.divine.video', Nip05VerificationStatus.failed),
        ('_@alice.divine.video', Nip05VerificationStatus.error),
        ('_@alice.divine.video', Nip05VerificationStatus.pending),
      ]) {
        testWidgets(
          'copies the correct URL from the domain or handle on '
          '${ownProfile ? 'own' : 'other'} profile with $nip05 and $status',
          (tester) async {
            final clipboardCalls = <MethodCall>[];
            tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
              SystemChannels.platform,
              (call) async {
                if (call.method == 'Clipboard.setData') {
                  clipboardCalls.add(call);
                }
                return null;
              },
            );
            addTearDown(() {
              tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
                SystemChannels.platform,
                null,
              );
            });
            final profile = createTestProfile(nip05: nip05);
            await tester.pumpWidget(
              buildTestWidget(
                userIdHex: testUserHex,
                isOwnProfile: ownProfile,
                profile: profile,
                suppliedProfile: profile,
                verificationStatus: status,
              ),
            );
            await tester.pumpAndSettle();

            final npub = NostrKeyUtils.encodePubKey(testUserHex);
            final displayText =
                !ownProfile && status == Nip05VerificationStatus.failed
                ? truncateNpubForDisplay(npub)
                : ownProfile
                ? 'alice.divine.video'
                : '@alice';
            expect(find.text(displayText), findsOneWidget);
            expect(
              find.text(ownProfile ? '@alice' : 'alice.divine.video'),
              findsNothing,
            );
            if (ownProfile) {
              final text = tester.widget<Text>(find.text(displayText));
              expect(text.style?.decoration, TextDecoration.underline);
              expect(
                tester.getSemantics(find.text(displayText)),
                matchesSemantics(
                  label: displayText,
                  hint: enL10n.authCopyUrl,
                  isButton: true,
                  hasTapAction: true,
                ),
              );
            }
            await tester.tap(find.text(displayText));
            await tester.pumpAndSettle();

            expect(clipboardCalls, hasLength(1));
            expect(
              clipboardCalls.single.arguments,
              {
                'text': status == Nip05VerificationStatus.verified
                    ? 'https://alice.divine.video'
                    : 'https://divine.video/profile/$npub',
              },
            );
          },
        );
      }

      testWidgets(
        'shows no supporter membership button under the identifier on '
        '${ownProfile ? 'your own' : "someone else's"} profile',
        (tester) async {
          // Joining is offered as a pending action on the avatar instead.
          final supporterClient = _MockSupporterApiClient();
          when(
            () => supporterClient.fetchPublicRecognition(any()),
          ).thenAnswer((_) async => false);
          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: ownProfile,
              suppliedProfile: createTestProfile(displayName: 'Supporter'),
              supporterClient: supporterClient,
            ),
          );
          await tester.pump();

          expect(find.byType(SupporterMembership), findsNothing);
        },
      );
    }

    group('failed profile save banner (#8389)', () {
      for (final ownProfile in [true, false]) {
        testWidgets(
          '${ownProfile ? 'shows' : 'does not show'} a failed save on '
          '${ownProfile ? 'your own' : "someone else's"} profile',
          (tester) async {
            final repository = createMockProfileRepository();
            when(() => repository.watchPendingSave(testUserHex)).thenAnswer(
              (_) => Stream.value(
                PendingProfileSaveEntry(
                  userPubkey: testUserHex,
                  payloadJson: const PendingProfileSave(
                    pubkey: testUserHex,
                    displayName: 'After',
                  ).encode(),
                  claimConfirmed: true,
                  status: PendingProfileSaveStatus.failed,
                  queuedAt: DateTime.utc(2026, 12, 19),
                ),
              ),
            );

            await tester.pumpWidget(
              buildTestWidget(
                userIdHex: testUserHex,
                isOwnProfile: ownProfile,
                pendingSaveRepository: repository,
              ),
            );
            await tester.pumpAndSettle();

            expect(
              find.text(enL10n.profileSaveFailedTitle),
              ownProfile ? findsOneWidget : findsNothing,
            );
          },
        );
      }
    });

    group('supporter status', () {
      const supporterPicture = 'https://example.com/supporter.jpg';
      final l10n = lookupAppLocalizations(const Locale('en'));
      late Duration visibilityInterval;

      // The halo pauses off-screen; a zero interval keeps its visibility
      // detector from leaving a timer behind when the tree is torn down.
      setUp(() {
        visibilityInterval =
            VisibilityDetectorController.instance.updateInterval;
        VisibilityDetectorController.instance.updateInterval = Duration.zero;
      });

      tearDown(() {
        VisibilityDetectorController.instance.updateInterval =
            visibilityInterval;
      });

      SupporterApiClient supporterClient({required bool isPublicSupporter}) {
        final client = _MockSupporterApiClient();
        when(
          () => client.fetchPublicRecognition(any()),
        ).thenAnswer((_) async => isPublicSupporter);
        return client;
      }

      String accountJson({required bool active, required bool haloVisible}) =>
          jsonEncode({
            'status': active ? 'active' : 'expired',
            'entitlement': {'source': 'server', 'isActive': active},
            'recognition': {'haloVisible': haloVisible},
          });

      /// The viewer's own membership, read from a stubbed supporters API.
      Future<SupporterRepository> membership(
        WidgetTester tester, {
        required bool isSupporter,
        bool haloVisible = false,
        bool read = true,
      }) async {
        final client = SupporterApiClient(
          baseUri: Uri.parse('https://supporters.test'),
          authHeaderProvider:
              ({required url, required method, payload}) async =>
                  (authorizationHeader: 'Nostr fixture', pubkey: testUserHex),
          httpClient: MockClient((request) async {
            if (request.url.path.endsWith('/recognition')) {
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              return http.Response(
                accountJson(
                  active: isSupporter,
                  haloVisible: body['halo_visible'] as bool,
                ),
                200,
              );
            }
            return http.Response(
              accountJson(active: isSupporter, haloVisible: haloVisible),
              200,
            );
          }),
        );
        addTearDown(client.dispose);
        final prefs = await SharedPreferences.getInstance();
        if (!read) {
          // A repository starts from its cached read, and earlier tests leave
          // theirs under the same pubkey, so an unread one starts without it.
          const key = 'divine_supporter_entitlement:$testUserHex';
          final cached = prefs.getString(key);
          await prefs.remove(key);
          addTearDown(() async {
            if (cached != null) await prefs.setString(key, cached);
          });
        }
        final repository = SupporterRepository(
          pubkey: testUserHex,
          validator: StubEntitlementValidator(),
          prefs: prefs,
          apiClient: client,
        );
        addTearDown(repository.dispose);
        if (read) await tester.runAsync(repository.refreshFromServer);
        return repository;
      }

      Future<SupporterRepository> expiredCachedMembership(
        SupporterServerStatus status,
      ) async {
        final prefs = await SharedPreferences.getInstance();
        const key = 'divine_supporter_entitlement:$testUserHex';
        final previous = prefs.getString(key);
        addTearDown(() async {
          if (previous == null) {
            await prefs.remove(key);
          } else {
            await prefs.setString(key, previous);
          }
        });
        await prefs.setString(
          key,
          jsonEncode({
            ...SupporterEntitlement(
              productId: 'divine.supporter.monthly',
              source: EntitlementSource.server,
              expirationDate: DateTime.utc(2000),
            ).toJson(),
            'status': status.name,
            'recognition': {'haloVisible': true},
          }),
        );
        final repository = SupporterRepository(
          pubkey: testUserHex,
          validator: StubEntitlementValidator(),
          prefs: prefs,
        );
        addTearDown(repository.dispose);
        return repository;
      }

      Future<void> pumpHeader(
        WidgetTester tester, {
        required bool isOwnProfile,
        bool isVanished = false,
        bool isPublicSupporter = false,
        SupporterRepository? ownMembership,
        Locale locale = const Locale('en'),
        List<LocalizationsDelegate<dynamic>> extraDelegates = const [],
        ThemeData? theme,
        SharedPreferences? sharedPreferences,
      }) async {
        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: isOwnProfile,
            isVanished: isVanished,
            sharedPreferences: sharedPreferences,
            suppliedProfile: createTestProfile(
              displayName: 'Ivy',
              picture: supporterPicture,
            ),
            supporterClient: supporterClient(
              isPublicSupporter: isPublicSupporter,
            ),
            supporterRepository: ownMembership,
            locale: locale,
            extraDelegates: extraDelegates,
            theme: theme,
            // Holds the halo still so the tree can settle.
            disableAnimations: true,
          ),
        );
        await tester.pumpAndSettle();
      }

      /// Opens the supporter view, whose halo keeps looping on the pushed
      /// route, so it never settles; the first frame only lays the route
      /// out offstage for the Hero.
      Future<void> openSupporterView(WidgetTester tester) async {
        await tester.tap(find.byType(UserAvatar));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      group('become a supporter action', () {
        testWidgets(
          'shows the green mascot pill to a confirmed non-supporter',
          (
            tester,
          ) async {
            final repository = await membership(tester, isSupporter: false);

            await pumpHeader(
              tester,
              isOwnProfile: true,
              ownMembership: repository,
            );

            final pill = find.text(l10n.supporterJoinLabel);
            expect(pill, findsOneWidget);
            final row = find
                .ancestor(of: pill, matching: find.byType(Row))
                .first;
            expect(
              find.descendant(of: row, matching: find.byType(DivineIcon)),
              findsNothing,
            );
            final mascot = find.descendant(
              of: row,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Image &&
                    widget.image is ResizeImage &&
                    (widget.image as ResizeImage).imageProvider ==
                        const AssetImage('assets/icon/MascotCropped=yes.png'),
              ),
            );
            expect(mascot, findsOneWidget);
            expect(tester.getSize(mascot), const Size.square(27));
            // Drawn larger than its slot, so the row keeps the label's height.
            expect(tester.getSize(row).height, 20);
            final label = tester.widget<Text>(pill);
            expect(label.style?.color, VineTheme.onPrimary);
            final fill = tester.widget<Container>(
              find
                  .ancestor(
                    of: row,
                    matching: find.byWidgetPredicate(
                      (widget) =>
                          widget is Container &&
                          widget.decoration is BoxDecoration,
                    ),
                  )
                  .first,
            );
            expect(
              (fill.decoration! as BoxDecoration).color,
              VineTheme.primary,
            );
          },
        );

        testWidgets('is not offered to a supporter', (tester) async {
          final repository = await membership(tester, isSupporter: true);

          await pumpHeader(
            tester,
            isOwnProfile: true,
            ownMembership: repository,
          );

          expect(find.text(l10n.supporterJoinLabel), findsNothing);
        });

        testWidgets('is not offered before the membership is read', (
          tester,
        ) async {
          final repository = await membership(
            tester,
            isSupporter: false,
            read: false,
          );

          await pumpHeader(
            tester,
            isOwnProfile: true,
            ownMembership: repository,
          );

          expect(find.text(l10n.supporterJoinLabel), findsNothing);

          await tester.runAsync(repository.refreshFromServer);
          await tester.pumpAndSettle();

          expect(find.text(l10n.supporterJoinLabel), findsOneWidget);
        });

        testWidgets('is not offered on your own vanished profile', (
          tester,
        ) async {
          final repository = await membership(tester, isSupporter: false);

          await pumpHeader(
            tester,
            isOwnProfile: true,
            isVanished: true,
            ownMembership: repository,
          );

          // A vanished profile has no profile info, so the pill offers to
          // complete it; the supporter invitation must not queue behind it.
          await tester.tap(find.text(l10n.profileCompleteYourProfile));
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<ProfileActionsSheetContent>(
                  find.byType(ProfileActionsSheetContent),
                )
                .actions,
            [ProfileActionType.completeProfile],
          );
          await tester.tap(find.text(l10n.profileMaybeLaterLabel));
          await tester.pumpAndSettle();

          expect(find.byType(ProfileActionsSheetContent), findsNothing);
          expect(find.byType(SupporterContent), findsNothing);
        });

        testWidgets('opens the supporter content in the actions sheet', (
          tester,
        ) async {
          final repository = await membership(tester, isSupporter: false);
          await pumpHeader(
            tester,
            isOwnProfile: true,
            ownMembership: repository,
          );

          await tester.tap(find.text(l10n.supporterJoinLabel));
          await tester.pumpAndSettle();

          expect(
            find.descendant(
              of: find.byType(ProfileActionsSheetContent),
              matching: find.byType(SupporterContent),
            ),
            findsOneWidget,
          );
        });

        testWidgets('Maybe Later hides the action for good', (tester) async {
          final prefs = await SharedPreferences.getInstance();
          final repository = await membership(tester, isSupporter: false);
          addTearDown(
            () => prefs.remove(
              SupporterPromptDismissalStore.keyFor(testUserHex),
            ),
          );
          await pumpHeader(
            tester,
            isOwnProfile: true,
            ownMembership: repository,
            sharedPreferences: prefs,
          );

          await tester.tap(find.text(l10n.supporterJoinLabel));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.profileMaybeLaterLabel));
          await tester.pumpAndSettle();

          expect(find.text(l10n.supporterJoinLabel), findsNothing);
          expect(
            SupporterPromptDismissalStore(
              prefs: prefs,
              userIdHex: testUserHex,
            ).isDismissed(),
            isTrue,
          );

          await tester.pumpWidget(const SizedBox.shrink());
          await pumpHeader(
            tester,
            isOwnProfile: true,
            ownMembership: repository,
            sharedPreferences: prefs,
          );

          expect(find.text(l10n.supporterJoinLabel), findsNothing);
        });

        testWidgets(
          'does not chain after dismissing Complete your profile on a new '
          'account',
          (tester) async {
            final prefs = await SharedPreferences.getInstance();
            final repository = await membership(tester, isSupporter: false);
            addTearDown(
              () => prefs.remove(
                SupporterPromptDismissalStore.keyFor(testUserHex),
              ),
            );
            await tester.pumpWidget(
              buildTestWidget(
                userIdHex: testUserHex,
                isOwnProfile: true,
                sharedPreferences: prefs,
                suppliedProfile: createTestProfile(),
                supporterClient: supporterClient(isPublicSupporter: false),
                supporterRepository: repository,
                disableAnimations: true,
              ),
            );
            await tester.pumpAndSettle();

            await tester.tap(find.text(l10n.profileCompleteYourProfile));
            await tester.pumpAndSettle();
            expect(
              tester
                  .widget<ProfileActionsSheetContent>(
                    find.byType(ProfileActionsSheetContent),
                  )
                  .actions,
              [
                ProfileActionType.completeProfile,
                ProfileActionType.becomeSupporter,
              ],
            );
            await tester.tap(find.text(l10n.profileMaybeLaterLabel));
            await tester.pumpAndSettle();

            expect(find.byType(ProfileActionsSheetContent), findsNothing);
            expect(find.byType(SupporterContent), findsNothing);
            expect(
              SupporterPromptDismissalStore(
                prefs: prefs,
                userIdHex: testUserHex,
              ).isDismissed(),
              isFalse,
            );
          },
        );
      });

      group('renders', () {
        for (final ownProfile in [false, true]) {
          testWidgets(
            'keeps supporter treatment off '
            '${ownProfile ? 'your own' : "someone else's"} vanished profile',
            (tester) async {
              final ownMembership = ownProfile
                  ? await membership(
                      tester,
                      isSupporter: true,
                      haloVisible: true,
                    )
                  : null;
              await pumpHeader(
                tester,
                isOwnProfile: ownProfile,
                isPublicSupporter: true,
                ownMembership: ownMembership,
              );
              expect(find.byType(SupporterHaloWings), findsOneWidget);

              // Override values belong to the provider container. Compare a
              // fresh vanished-profile fixture, not the first cached value.
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump();
              await pumpHeader(
                tester,
                isOwnProfile: ownProfile,
                isVanished: true,
                isPublicSupporter: true,
                ownMembership: ownMembership,
              );

              expect(
                ProviderScope.containerOf(
                  tester.element(find.byType(ProfileHeaderWidget)),
                  listen: false,
                ).read(profileVanishedProvider(testUserHex)),
                isTrue,
              );
              expect(find.byType(SupporterHaloWings), findsNothing);
            },
          );
        }

        for (final confirmedExpired in [false, true]) {
          testWidgets(
            '${confirmedExpired ? 'keeps server-confirmed expiry' : 'uses public recognition after local cache expiry'} '
            'on your own profile',
            (tester) async {
              final status = confirmedExpired
                  ? SupporterServerStatus.expired
                  : SupporterServerStatus.active;
              final repository = await expiredCachedMembership(status);
              expect(repository.isSupporter, isFalse);
              expect(repository.snapshot?.status, status);
              expect(repository.snapshot?.haloVisible, isTrue);

              await pumpHeader(
                tester,
                isOwnProfile: true,
                isPublicSupporter: true,
                ownMembership: repository,
              );

              expect(
                find.byType(SupporterHaloWings),
                confirmedExpired ? findsNothing : findsOneWidget,
              );
              expect(
                find.text(l10n.supporterJoinLabel),
                confirmedExpired ? findsOneWidget : findsNothing,
              );
            },
          );
        }

        testWidgets('labels the supporter avatar with the standalone title', (
          tester,
        ) async {
          final semantics = tester.ensureSemantics();
          try {
            await pumpHeader(
              tester,
              isOwnProfile: false,
              isPublicSupporter: true,
            );

            expect(
              find.bySemanticsLabel(RegExp(RegExp.escape(l10n.supporterTitle))),
              findsOneWidget,
            );
          } finally {
            semantics.dispose();
          }
        });

        testWidgets("shows the halo and wings on someone else's public "
            'supporter profile', (tester) async {
          await pumpHeader(
            tester,
            isOwnProfile: false,
            isPublicSupporter: true,
          );

          expect(find.byType(SupporterHaloWings), findsOneWidget);
        });

        testWidgets('holds the halo level and the wings even under reduced '
            'motion', (tester) async {
          // pumpHeader turns animations off.
          await pumpHeader(
            tester,
            isOwnProfile: false,
            isPublicSupporter: true,
          );

          List<Matrix4> transformsAbove(String asset) => tester
              .widgetList<Transform>(
                find.ancestor(
                  of: find.image(AssetImage(asset)),
                  matching: find.byType(Transform),
                ),
              )
              .map((transform) => transform.transform)
              .toList();
          double tilt(Matrix4 matrix) =>
              math.atan2(matrix.entry(1, 0), matrix.entry(0, 0));

          final halo = transformsAbove('assets/supporter/halo.png');
          expect(halo, isNotEmpty);
          expect(halo, everyElement(Matrix4.identity()));
          final leftWing = transformsAbove('assets/supporter/wing_left.png');
          final rightWing = transformsAbove('assets/supporter/wing_right.png');
          expect(tilt(leftWing.first), isNot(0));
          expect(tilt(leftWing.first), closeTo(-tilt(rightWing.first), 1e-9));
        });

        testWidgets("asks for someone else's public status once, while "
            'their profile is still loading', (tester) async {
          final client = supporterClient(isPublicSupporter: true);
          final profileLoad = Completer<UserProfile?>();
          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: false,
              profileLoad: profileLoad.future,
              supporterClient: client,
              disableAnimations: true,
            ),
          );
          await tester.pump();

          expect(find.byType(SupporterHaloWings), findsNothing);
          verify(() => client.fetchPublicRecognition(testUserHex)).called(1);

          profileLoad.complete(
            createTestProfile(displayName: 'Ivy', picture: supporterPicture),
          );
          await tester.pumpAndSettle();

          expect(find.byType(SupporterHaloWings), findsOneWidget);
          verifyNever(() => client.fetchPublicRecognition(any()));
        });

        testWidgets("shows no halo on someone else's profile without public "
            'supporter status', (tester) async {
          await pumpHeader(tester, isOwnProfile: false);

          expect(find.byType(SupporterHaloWings), findsNothing);
        });

        testWidgets('shows the halo and wings on your own profile while '
            'your supporter status is public', (tester) async {
          await pumpHeader(
            tester,
            isOwnProfile: true,
            ownMembership: await membership(
              tester,
              isSupporter: true,
              haloVisible: true,
            ),
          );

          expect(find.byType(SupporterHaloWings), findsOneWidget);
        });

        testWidgets('shows no halo on your own profile while your supporter '
            'status is private', (tester) async {
          await pumpHeader(
            tester,
            isOwnProfile: true,
            // Public status from the API is stale; the account is current.
            isPublicSupporter: true,
            ownMembership: await membership(tester, isSupporter: true),
          );

          expect(find.byType(SupporterHaloWings), findsNothing);
        });

        testWidgets('shows the halo on your own profile as soon as you make '
            'your supporter status public', (tester) async {
          final repository = await membership(tester, isSupporter: true);
          await pumpHeader(
            tester,
            isOwnProfile: true,
            ownMembership: repository,
          );
          expect(find.byType(SupporterHaloWings), findsNothing);

          await tester.runAsync(
            () => repository.updateRecognition(
              haloVisible: true,
              discoveryVisible: false,
              foundingHistoryVisible: false,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(SupporterHaloWings), findsOneWidget);
        });

        for (final haloVisible in [true, false]) {
          testWidgets('shows no supporter label on your own supporter profile '
              'with public status ${haloVisible ? 'on' : 'off'}', (
            tester,
          ) async {
            await pumpHeader(
              tester,
              isOwnProfile: true,
              ownMembership: await membership(
                tester,
                isSupporter: true,
                haloVisible: haloVisible,
              ),
            );

            expect(find.text(l10n.supporterJoinLabel), findsNothing);
            expect(find.text(l10n.supporterBadgeLabel), findsNothing);
          });
        }

        testWidgets("shows no supporter label on someone else's supporter "
            'profile', (tester) async {
          await pumpHeader(
            tester,
            isOwnProfile: false,
            isPublicSupporter: true,
          );

          expect(find.text(l10n.supporterBadgeLabel), findsNothing);
        });
      });

      group('interactions', () {
        for (final language in ['ja', 'ko', 'en']) {
          testWidgets('keeps $language name suffixes attached in the '
              'supporter headline', (tester) async {
            final locale = Locale(language);
            final localized = lookupAppLocalizations(locale);
            await pumpHeader(
              tester,
              isOwnProfile: false,
              isPublicSupporter: true,
              locale: locale,
            );
            await openSupporterView(tester);

            final headline = tester.widget<Text>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is Text &&
                    widget.textSpan != null &&
                    widget.textSpan!.toPlainText().contains(
                      localized.supporterLightboxBadge,
                    ),
              ),
            );
            expect(
              headline.textSpan!.toPlainText().contains('\n'),
              language == 'en',
            );
          });
        }

        testWidgets('keeps the space after a name in the middle of the '
            'supporter headline', (tester) async {
          final strings = _MidSentenceNameLocalizations();
          await pumpHeader(
            tester,
            isOwnProfile: false,
            isPublicSupporter: true,
            extraDelegates: const [_MidSentenceNameDelegate()],
          );
          await openSupporterView(tester);

          final headline = tester.widget<Text>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Text &&
                  (widget.textSpan?.toPlainText().contains(
                        strings.supporterLightboxBadge,
                      ) ??
                      false),
            ),
          );
          // The display name is a widget, which plain text shows as U+FFFC.
          expect(
            headline.textSpan!.toPlainText(),
            strings.supporterLightboxHeadline(
              String.fromCharCode(PlaceholderSpan.placeholderCodeUnit),
              strings.supporterLightboxBadge,
            ),
          );
        });

        for (final (appearance, theme, accent) in [
          ('dark', VineTheme.theme, VineTheme.darkColors.accentBrand),
          ('light', VineTheme.lightTheme, VineTheme.lightColors.accentBrand),
        ]) {
          testWidgets('draws the supporter badge in the $appearance accent', (
            tester,
          ) async {
            await pumpHeader(
              tester,
              isOwnProfile: false,
              isPublicSupporter: true,
              theme: theme,
            );
            await openSupporterView(tester);

            final headline = tester.widget<Text>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is Text &&
                    (widget.textSpan?.toPlainText().contains(
                          l10n.supporterLightboxBadge,
                        ) ??
                        false),
              ),
            );
            final spans = <TextSpan>[];
            headline.textSpan!.visitChildren((span) {
              if (span is TextSpan &&
                  span.text == l10n.supporterLightboxBadge) {
                spans.add(span);
              }
              return true;
            });
            expect(spans, hasLength(1));
            expect(spans.single.style?.color, accent);
          });
        }

        testWidgets('keeps the wings clear of the avatar in the supporter '
            'view on a narrow screen', (tester) async {
          tester.view
            ..physicalSize = const Size(320, 800)
            ..devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await pumpHeader(
            tester,
            isOwnProfile: false,
            isPublicSupporter: true,
          );
          await openSupporterView(tester);

          // The supporter view's group, not the header's behind it.
          final group = find.byWidgetPredicate(
            (widget) =>
                widget is SupporterHaloWings && widget.avatarSize == 192,
          );
          final avatar = tester.getRect(
            find.descendant(of: group, matching: find.byType(UserAvatar)),
          );
          final rightWing = tester.getRect(
            find.descendant(
              of: group,
              matching: find.image(
                const AssetImage('assets/supporter/wing_right.png'),
              ),
            ),
          );
          // The wing tucks a few points behind the avatar by design.
          expect(avatar.right - rightWing.left, lessThan(10));
          expect(tester.takeException(), isNull);
        });

        testWidgets('keeps the halo and wings at full opacity when the '
            'supporter view closes', (tester) async {
          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: false,
              suppliedProfile: createTestProfile(
                displayName: 'Ivy',
                picture: supporterPicture,
              ),
              supporterClient: supporterClient(isPublicSupporter: true),
            ),
          );
          // The halo loops forever with motion allowed, so step past the
          // status load and its fade-in instead of settling.
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          await openSupporterView(tester);
          Navigator.of(
            tester.element(find.text(l10n.supporterLightboxBody)),
          ).pop();
          // Step frame by frame: a single long pump lands the flight
          // without the Hero ever swapping in its placeholder. ~480 ms covers
          // the 300 ms return flight with a restarted fade still short of 1.
          for (var i = 0; i < 30; i++) {
            await tester.pump(const Duration(milliseconds: 16));
          }

          for (final part in [
            'assets/supporter/halo.png',
            'assets/supporter/wing_left.png',
            'assets/supporter/wing_right.png',
          ]) {
            final fades = tester.widgetList<FadeTransition>(
              find.ancestor(
                of: find.image(AssetImage(part)),
                matching: find.byType(FadeTransition),
              ),
            );
            expect(fades, isNotEmpty, reason: part);
            expect(
              fades.map((fade) => fade.opacity.value),
              everyElement(1.0),
              reason: part,
            );
          }
        });

        testWidgets("tapping another supporter's avatar opens the supporter "
            'view', (tester) async {
          await pumpHeader(
            tester,
            isOwnProfile: false,
            isPublicSupporter: true,
          );

          await openSupporterView(tester);

          expect(find.text(l10n.supporterLightboxBody), findsOneWidget);
          expect(find.text(l10n.supporterActiveBadge), findsNothing);
        });

        testWidgets('invites a viewer who is not a supporter to become one', (
          tester,
        ) async {
          await pumpHeader(
            tester,
            isOwnProfile: false,
            isPublicSupporter: true,
          );

          await openSupporterView(tester);

          expect(find.text(l10n.supporterJoinLabel), findsOneWidget);
        });

        testWidgets('does not invite a viewer who already supports Divine', (
          tester,
        ) async {
          await pumpHeader(
            tester,
            isOwnProfile: false,
            isPublicSupporter: true,
            ownMembership: await membership(tester, isSupporter: true),
          );

          await openSupporterView(tester);

          expect(find.text(l10n.supporterLightboxBody), findsOneWidget);
          expect(find.text(l10n.supporterJoinLabel), findsNothing);
        });

        testWidgets('tapping your own supporter avatar opens your supporter '
            'view, without its public setting', (tester) async {
          await pumpHeader(
            tester,
            isOwnProfile: true,
            ownMembership: await membership(
              tester,
              isSupporter: true,
              haloVisible: true,
            ),
          );

          await openSupporterView(tester);

          expect(find.text(l10n.supporterActiveBadge), findsOneWidget);
          expect(find.byType(DivineSwitch), findsNothing);
          expect(find.text(l10n.supporterLightboxBody), findsNothing);
          expect(find.text(l10n.supporterJoinLabel), findsNothing);
        });

        for (final (label, isOwnProfile, isSupporter) in [
          ("someone else's non-supporter avatar", false, false),
          ('your own avatar without a membership', true, false),
          ('your own avatar with a private membership', true, true),
        ]) {
          testWidgets('tapping $label opens the photo lightbox', (
            tester,
          ) async {
            await pumpHeader(
              tester,
              isOwnProfile: isOwnProfile,
              ownMembership: isOwnProfile
                  ? await membership(tester, isSupporter: isSupporter)
                  : null,
            );

            await tester.tap(find.byType(UserAvatar));
            await tester.pumpAndSettle();

            expect(
              tester
                  .widgetList<UserAvatar>(find.byType(UserAvatar))
                  .where((avatar) => avatar.size == 288),
              isNotEmpty,
            );
            expect(find.text(l10n.supporterLightboxBody), findsNothing);
            expect(find.text(l10n.supporterActiveBadge), findsNothing);
          });
        }
      });
    });

    testWidgets('opens accepted NIP-58 badge details from profile header', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetDevicePixelRatio);
      final testProfile = createTestProfile(displayName: 'Badged User');
      final mockGoRouter = MockGoRouter();
      when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: testProfile,
          goRouter: mockGoRouter,
          // The static row only shows when the floating badges cannot: here,
          // for a screen reader.
          accessibleNavigation: true,
          acceptedProfileBadges: [
            ProfileBadgeViewData(
              badge: const Nip58ProfileBadgeRef(
                definitionCoordinate: '30009:$issuerUserHex:daily-diviner',
                awardEventId: '00000000000000000000000000000000000000000000000000000000000000aa',
              ),
              award: Nip58BadgeAward(
                event: _badgeAwardEvent(),
                definitionCoordinate: '30009:$issuerUserHex:daily-diviner',
                recipientPubkeys: const [testUserHex, recipientUserHex],
              ),
              definition: Nip58BadgeDefinition(
                event: _badgeDefinitionEvent(),
                coordinate: '30009:$issuerUserHex:daily-diviner',
                dTag: 'daily-diviner',
                name: 'Diviner of the Day',
                description:
                    'A daily badge for people who keep the network weird.',
                thumbnails: const [
                  'https://example.com/daily-diviner-thumb.png',
                ],
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Diviner of the Day'), findsOneWidget);
      final picture = tester.widget<VineCachedImage>(
        find.byType(VineCachedImage).first,
      );
      expect(
        picture.imageUrl,
        'https://example.com/daily-diviner-thumb.png',
      );
      // Decoded for its 20 pt circle, not at the size it was uploaded: twice
      // as wide as shown at 3x, so a wide picture still fills the circle.
      expect(picture.memCacheWidth, 120);

      await tester.tap(find.text('Diviner of the Day'));
      await tester.pumpAndSettle();

      expect(
        find.text('A daily badge for people who keep the network weird.'),
        findsOneWidget,
      );
      expect(find.text('Awarded by'), findsOneWidget);
      expect(find.text('Recipients'), findsOneWidget);
      expect(find.byType(UserProfileTile), findsNWidgets(3));

      await tester.tap(find.byType(UserProfileTile).first);
      await tester.pumpAndSettle();

      verify(
        () => mockGoRouter.push(
          OtherProfileScreen.pathForNpub(
            NostrKeyUtils.encodePubKey(issuerUserHex),
          ),
        ),
      ).called(1);
    });

    testWidgets('hides and restores the issuer while the badge sheet is open', (
      tester,
    ) async {
      late ProviderContainer container;
      final blocklist = ContentBlocklistRepository(
        onChanged: () =>
            container.read(blocklistVersionProvider.notifier).increment(),
      );
      addTearDown(blocklist.dispose);
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(displayName: 'Badged User'),
          accessibleNavigation: true,
          acceptedProfileBadges: [
            _dailyDivinerBadgeView(
              recipients: const [testUserHex, recipientUserHex, issuerUserHex],
            ),
          ],
          blocklistRepository: blocklist,
        ),
      );
      await tester.pumpAndSettle();
      final header = tester.element(find.byType(ProfileHeaderWidget));
      container = ProviderScope.containerOf(header);

      await tester.tap(find.text('Diviner of the Day'));
      await tester.pumpAndSettle();
      final awardedBy = find.text(enL10n.profileBadgeAwardedBy);
      final issuer = find.byWidgetPredicate(
        (widget) => widget is UserProfileTile && widget.pubkey == issuerUserHex,
      );
      expect(awardedBy, findsOneWidget);
      expect(issuer, findsNWidgets(2));

      await blocklist.blockUser(issuerUserHex);
      expect(blocklist.shouldFilterFromFeeds(issuerUserHex), isTrue);
      await tester.pumpAndSettle();

      expect(awardedBy, findsNothing);
      expect(issuer, findsNothing);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is UserProfileTile && widget.pubkey == recipientUserHex,
        ),
        findsOneWidget,
      );
      expect(
        find.text('A daily badge for people who keep the network weird.'),
        findsOneWidget,
      );

      await blocklist.unblockUser(issuerUserHex);
      expect(blocklist.shouldFilterFromFeeds(issuerUserHex), isFalse);
      await tester.pumpAndSettle();

      expect(awardedBy, findsOneWidget);
      expect(issuer, findsNWidgets(2));
    });

    testWidgets('hides muted accounts on the badge sheet, not only blocked', (
      tester,
    ) async {
      final blocklist = _FeedHiddenBlocklistRepository({
        issuerUserHex,
        recipientUserHex,
      });
      addTearDown(blocklist.dispose);
      expect(blocklist.isBlocked(issuerUserHex), isFalse);
      expect(blocklist.isBlocked(recipientUserHex), isFalse);
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(displayName: 'Badged User'),
          accessibleNavigation: true,
          acceptedProfileBadges: [_dailyDivinerBadgeView()],
          blocklistRepository: blocklist,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Diviner of the Day'));
      await tester.pumpAndSettle();

      Finder tileFor(String pubkey) => find.byWidgetPredicate(
        (widget) => widget is UserProfileTile && widget.pubkey == pubkey,
      );
      expect(find.text(enL10n.profileBadgeAwardedBy), findsNothing);
      expect(tileFor(issuerUserHex), findsNothing);
      expect(tileFor(recipientUserHex), findsNothing);
      expect(tileFor(testUserHex), findsOneWidget);
    });

    testWidgets('shows one row per recipient key and none for a blocked one', (
      tester,
    ) async {
      final blocklist = ContentBlocklistRepository();
      addTearDown(blocklist.dispose);
      await blocklist.blockUser(recipientUserHex);
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(displayName: 'Badged User'),
          accessibleNavigation: true,
          acceptedProfileBadges: [
            _dailyDivinerBadgeView(
              recipients: [
                testUserHex,
                testUserHex.toUpperCase(),
                recipientUserHex.toUpperCase(),
                ' $recipientUserHex',
                recipientUserHex.replaceRange(32, 32, ' '),
                NostrKeyUtils.encodePubKey(recipientUserHex),
                'not-a-pubkey',
              ],
            ),
          ],
          blocklistRepository: blocklist,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Diviner of the Day'));
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is UserProfileTile &&
              widget.pubkey != testUserHex &&
              widget.pubkey != issuerUserHex,
        ),
        findsNothing,
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is UserProfileTile && widget.pubkey == testUserHex,
        ),
        findsOneWidget,
      );
      // A count of the rows left out would hint that hidden ones exist.
      final [before, after] = enL10n.profileBadgeMoreRecipients(99).split('99');
      expect(
        find.textContaining(
          RegExp('${RegExp.escape(before)}\\d+${RegExp.escape(after)}'),
        ),
        findsNothing,
      );
    });

    // Pushing your own viewer route from above the tab shell stacks a second
    // shell page (#11097), so your own row goes to your Profile tab.
    testWidgets('opens your own Profile tab from your badge recipient row', (
      tester,
    ) async {
      final mockGoRouter = MockGoRouter();
      when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);
      when(
        () => mockGoRouter.go(any(), extra: any(named: 'extra')),
      ).thenReturn(null);

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: recipientUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(displayName: 'Badged User'),
          goRouter: mockGoRouter,
          accessibleNavigation: true,
          acceptedProfileBadges: [_dailyDivinerBadgeView()],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Diviner of the Day'));
      await tester.pumpAndSettle();
      expect(find.byType(UserProfileTile), findsNWidgets(3));

      // Issuer first, then the recipients in award order: you, then the other.
      await tester.tap(find.byType(UserProfileTile).at(1));
      await tester.pumpAndSettle();

      final ownNpub = NostrKeyUtils.encodePubKey(testUserHex);
      verify(
        () => mockGoRouter.go(
          ProfileScreenRouter.pathForNpub(ownNpub),
          extra: any(named: 'extra'),
        ),
      ).called(1);
      verifyNever(
        () => mockGoRouter.push(
          OtherProfileScreen.pathForNpub(ownNpub),
          extra: any(named: 'extra'),
        ),
      );
    });

    testWidgets('opens OG Viner explainer from profile header target', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        ogVinerPubkeysCacheKey: jsonEncode([testUserHex]),
      });
      final prefs = await SharedPreferences.getInstance();
      final l10n = lookupAppLocalizations(const Locale('en'));

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(displayName: 'OG User'),
          sharedPreferences: prefs,
        ),
      );
      await tester.pumpAndSettle();

      final button = findByTooltip(l10n.ogVinerBadgeLabel);
      expect(button, findsOneWidget);
      // The header shows the same badge as the feed, glyph and all.
      expect(find.byType(OgVinerBadge), findsOneWidget);
      // A 40dp box, hanging over the username rather than spacing it away.
      expect(tester.getSize(button), const Size.square(40));

      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text(l10n.ogVinerBadgeLabel), findsWidgets);
      expect(find.text(l10n.profileBadgeOgVinerBody), findsOneWidget);
      expect(find.text(l10n.commonClose), findsOneWidget);
    });

    testWidgets('sets the display name in headline small, flush on the '
        'username', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(displayName: 'Flush User'),
        ),
      );
      await tester.pumpAndSettle();

      final name = tester.getRect(find.text('Flush User'));
      final username = tester.getRect(
        find.text(
          truncateNpubForDisplay(NostrKeyUtils.encodePubKey(testUserHex)),
        ),
      );
      // Headline small sets a 32px line; title large set 28.
      expect(name.height, moreOrLessEquals(32));
      expect(username.top, moreOrLessEquals(name.bottom));
    });

    testWidgets('keeps the username flush when a badge sits beside the name', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        ogVinerPubkeysCacheKey: jsonEncode([testUserHex]),
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(displayName: 'OG User'),
          sharedPreferences: prefs,
        ),
      );
      await tester.pumpAndSettle();

      final name = tester.getRect(find.text('OG User'));
      final username = tester.getRect(
        find.text(
          truncateNpubForDisplay(NostrKeyUtils.encodePubKey(testUserHex)),
        ),
      );
      // The 40dp tap box is taller than the name's line, and must not push
      // the username down.
      expect(username.top, moreOrLessEquals(name.bottom));
    });

    testWidgets('gives a tap where the name badge overlaps the username to the '
        'badge', (tester) async {
      SharedPreferences.setMockInitialValues({
        ogVinerPubkeysCacheKey: jsonEncode([testUserHex]),
      });
      final prefs = await SharedPreferences.getInstance();
      final l10n = lookupAppLocalizations(const Locale('en'));

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(displayName: 'OG User'),
          sharedPreferences: prefs,
        ),
      );
      await tester.pumpAndSettle();

      final badge = tester.getRect(findByTooltip(l10n.ogVinerBadgeLabel));
      final name = tester.getRect(find.text('OG User'));
      final username = tester.getRect(
        find.text(
          truncateNpubForDisplay(NostrKeyUtils.encodePubKey(testUserHex)),
        ),
      );
      // Inside the badge's box, below the name's line, on the username.
      final overlap = Offset(badge.center.dx, name.bottom + 2);
      expect(badge.contains(overlap), isTrue);
      expect(username.contains(overlap), isTrue);

      await tester.tapAt(overlap);
      await tester.pumpAndSettle();

      expect(find.text(l10n.profileBadgeOgVinerBody), findsOneWidget);
      expect(find.text(l10n.profileLinkCopied), findsNothing);
    });

    testWidgets('leaves the static badge row to the floating badges when '
        'motion is allowed', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(displayName: 'Badged User'),
          acceptedProfileBadges: [_acceptedBadge('Badge One', 'badge-one')],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Badge One'), findsNothing);
    });

    testWidgets('opens OG Beta Tester explainer from profile header target', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      const eligiblePubkey =
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: eligiblePubkey,
          isOwnProfile: false,
          isOgDiviner: true,
          suppliedProfile: createTestProfile(
            displayName: 'Beta User',
            pubkey: eligiblePubkey,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final button = findByTooltip(l10n.ogBetaTesterBadgeLabel);
      expect(button, findsOneWidget);
      expect(find.byType(OgBetaBadge), findsOneWidget);
      // A 40dp box, hanging over the username rather than spacing it away.
      expect(tester.getSize(button), const Size.square(40));

      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text(l10n.profileBadgeOgBetaTesterBody), findsOneWidget);
      expect(find.text(l10n.commonClose), findsOneWidget);
    });

    testWidgets('shows OG Beta Tester for an eligible non-team member', (
      tester,
    ) async {
      const pubkey =
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: pubkey,
          isOwnProfile: false,
          isOgDiviner: true,
          suppliedProfile: createTestProfile(
            displayName: 'Beta User',
            pubkey: pubkey,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SpecialProfileCheckmark), findsNothing);
      expect(find.byType(OgBetaBadge), findsOneWidget);
    });

    testWidgets('hides the OG Beta Tester chit behind the team checkmark', (
      tester,
    ) async {
      final dualPubkey = kDivineTeamPubkeys.first;

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: dualPubkey,
          isOwnProfile: false,
          isOgDiviner: true,
          suppliedProfile: createTestProfile(
            displayName: 'Team Member',
            pubkey: dualPubkey,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SpecialProfileCheckmark), findsOneWidget);
      expect(find.byType(OgBetaBadge), findsNothing);
    });

    testWidgets('hides the OG Beta Tester chit on a vanished account', (
      tester,
    ) async {
      const eligiblePubkey =
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: eligiblePubkey,
          isOwnProfile: false,
          isOgDiviner: true,
          suppliedProfile: createTestProfile(
            displayName: 'Beta User',
            pubkey: eligiblePubkey,
          ),
          isVanished: true,
        ),
      );
      await tester.pumpAndSettle();

      // A vanished account renders profileDeletedAccountName; a chit beside
      // that is incoherent even when the account is otherwise eligible.
      expect(find.byType(OgBetaBadge), findsNothing);
    });

    testWidgets('hides the OG Beta Tester chit until the lookup answers', (
      tester,
    ) async {
      const unknownPubkey =
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: unknownPubkey,
          isOwnProfile: false,
          eligibilityIsLoading: true,
          suppliedProfile: createTestProfile(
            displayName: 'Beta User',
            pubkey: unknownPubkey,
          ),
        ),
      );
      await tester.pump();

      // A lookup that has not answered, or failed and resolved to false, must
      // not put the chit on an account that has not earned it.
      expect(find.byType(OgBetaBadge), findsNothing);
    });

    testWidgets('hides the verified checkmark on a vanished account', (
      tester,
    ) async {
      final teamPubkey = kDivineTeamPubkeys.first;

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: teamPubkey,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(
            displayName: 'Team Member',
            pubkey: teamPubkey,
          ),
          isVanished: true,
        ),
      );
      await tester.pumpAndSettle();

      // Same reasoning as the OG Beta chit above, and the same kind of
      // roster: `kDivineTeamPubkeys` is compiled in, so it cannot drop a
      // member who vanishes after release.
      expect(find.byType(SpecialProfileCheckmark), findsNothing);
    });

    testWidgets('hides the OG Viner chit on a vanished account', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        ogVinerPubkeysCacheKey: jsonEncode([testUserHex]),
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(displayName: 'OG User'),
          sharedPreferences: prefs,
          isVanished: true,
        ),
      );
      await tester.pumpAndSettle();

      // Same reasoning as the OG Beta chit and the checkmark above: a vanished
      // account renders profileDeletedAccountName, and the OG Viner roster is a
      // cached set that cannot drop someone who vanishes after release.
      expect(find.byType(OgVinerBadge), findsNothing);
    });

    testWidgets('opens checkmark explainer from profile header target', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: kDivineTeamPubkeys.first,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(
            displayName: 'Checked User',
            pubkey: kDivineTeamPubkeys.first,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final button = findByTooltip(l10n.profileBadgeCheckmarkTitle);
      expect(button, findsOneWidget);
      // The header shows the same blue checkmark badge as the feed.
      expect(find.byType(SpecialProfileCheckmark), findsOneWidget);
      // The badge widget carries its own label; announcing the meaning once,
      // as the tappable node, is the contract the header has to keep.
      final semantics = tester.getSemantics(button);
      expect(semantics.label, equals(l10n.profileBadgeCheckmarkTitle));
      expect(semantics.value, equals(l10n.profileBadgeCheckmarkBody));
      // A 40dp box, hanging over the username rather than spacing it away.
      expect(tester.getSize(button), const Size.square(40));

      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text(l10n.profileBadgeCheckmarkTitle), findsWidgets);
      expect(find.text(l10n.profileBadgeCheckmarkBody), findsOneWidget);
      expect(find.text(l10n.commonClose), findsOneWidget);
    });

    testWidgets('header badges keep matching diameters at capped text scale', (
      tester,
    ) async {
      final teamPubkey = kDivineTeamPubkeys.first;
      SharedPreferences.setMockInitialValues({
        ogVinerPubkeysCacheKey: jsonEncode([teamPubkey]),
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: teamPubkey,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(
            displayName: 'Checked OG User',
            pubkey: teamPubkey,
          ),
          sharedPreferences: prefs,
          textScaler: const TextScaler.linear(2),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SpecialProfileCheckmark), findsOneWidget);
      expect(find.byType(OgVinerBadge), findsOneWidget);
      expect(
        tester.getSize(find.byType(SpecialProfileCheckmark)),
        equals(tester.getSize(find.byType(OgVinerBadge))),
      );
    });

    testWidgets('badge detail sheet opens the in-app badge editor', (
      tester,
    ) async {
      final testProfile = createTestProfile(displayName: 'Badged User');
      final mockGoRouter = MockGoRouter();
      when(
        () => mockGoRouter.push<Object?>(any()),
      ).thenAnswer((_) async => null);

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: testProfile,
          goRouter: mockGoRouter,
          accessibleNavigation: true,
          acceptedProfileBadges: [
            ProfileBadgeViewData(
              badge: const Nip58ProfileBadgeRef(
                definitionCoordinate: '30009:$issuerUserHex:daily-diviner',
                awardEventId: '00000000000000000000000000000000000000000000000000000000000000aa',
              ),
              award: Nip58BadgeAward(
                event: _badgeAwardEvent(),
                definitionCoordinate: '30009:$issuerUserHex:daily-diviner',
                recipientPubkeys: const [testUserHex, recipientUserHex],
              ),
              definition: Nip58BadgeDefinition(
                event: _badgeDefinitionEvent(),
                coordinate: '30009:$issuerUserHex:daily-diviner',
                dTag: 'daily-diviner',
                name: 'Diviner of the Day',
              ),
            ),
          ],
        ),
      );
      // Let the badge row's reveal animation finish; the chip does not hit
      // test while it is still fading in.
      await tester.pumpAndSettle();

      await tester.tap(find.text('Diviner of the Day'));
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      final link = find.text(l10n.profileBadgeFooterLink);
      expect(find.text(l10n.profileBadgeFooterBody), findsOneWidget);
      expect(link, findsOneWidget);

      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      await tester.tap(link);
      await tester.pumpAndSettle();

      // Order matters: the dashboard has to sit under the editor, so that
      // publishing pops onto the badge list rather than back to the profile.
      verifyInOrder([
        () => mockGoRouter.push<Object?>(BadgesScreen.path),
        () => mockGoRouter.push<Object?>(BadgeEditorScreen.createPath),
      ]);
    });

    testWidgets('caps accepted badge recipients in detail sheet', (
      tester,
    ) async {
      final testProfile = createTestProfile(displayName: 'Badged User');
      final recipients = List<String>.generate(
        14,
        (index) => (index + 1).toRadixString(16).padLeft(64, '0'),
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: testProfile,
          accessibleNavigation: true,
          acceptedProfileBadges: [
            ProfileBadgeViewData(
              badge: const Nip58ProfileBadgeRef(
                definitionCoordinate: '30009:$issuerUserHex:daily-diviner',
                awardEventId: '00000000000000000000000000000000000000000000000000000000000000aa',
              ),
              award: Nip58BadgeAward(
                event: _badgeAwardEvent(),
                definitionCoordinate: '30009:$issuerUserHex:daily-diviner',
                recipientPubkeys: recipients,
              ),
              definition: Nip58BadgeDefinition(
                event: _badgeDefinitionEvent(),
                coordinate: '30009:$issuerUserHex:daily-diviner',
                dTag: 'daily-diviner',
                name: 'Diviner of the Day',
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Diviner of the Day'));
      await tester.pumpAndSettle();

      expect(find.byType(UserProfileTile), findsNWidgets(13));
      expect(find.text('+2 more'), findsOneWidget);
    });

    testWidgets('lays accepted badges out in a single horizontal scroll row', (
      tester,
    ) async {
      final testProfile = createTestProfile(displayName: 'Badged User');

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: testProfile,
          accessibleNavigation: true,
          acceptedProfileBadges: [
            _acceptedBadge('Badge One', 'badge-one'),
            _acceptedBadge('Badge Two', 'badge-two'),
            _acceptedBadge('Badge Three', 'badge-three'),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // All badges render — they are not truncated to a single row.
      expect(find.text('Badge One'), findsOneWidget);
      expect(find.text('Badge Two'), findsOneWidget);
      expect(find.text('Badge Three'), findsOneWidget);

      // The row scrolls horizontally instead of wrapping, so each chip lives
      // inside a horizontal SingleChildScrollView rather than a Wrap.
      Finder horizontalScrollAbove(String badgeName) => find.ancestor(
        of: find.text(badgeName),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is SingleChildScrollView &&
              widget.scrollDirection == Axis.horizontal,
        ),
      );
      expect(horizontalScrollAbove('Badge One'), findsOneWidget);
      expect(horizontalScrollAbove('Badge Three'), findsOneWidget);
    });

    testWidgets('grows the badge row in instead of snapping the layout', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(displayName: 'Badged User'),
          accessibleNavigation: true,
          acceptedProfileBadges: [_acceptedBadge('Badge One', 'badge-one')],
        ),
      );
      // Two frames: the badge future resolves, then the row is built for the
      // first time — the reveal has only just started at that point.
      await tester.pump();
      await tester.pump();

      final block = find.ancestor(
        of: find.text('Badge One'),
        matching: find.byType(AnimatedSize),
      );
      final revealingHeight = tester.getSize(block).height;

      await tester.pumpAndSettle();
      final settledHeight = tester.getSize(block).height;

      expect(settledHeight, greaterThan(0));
      expect(revealingHeight, lessThan(settledHeight));
    });

    testWidgets('lands the badge row at once under reduce motion', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(displayName: 'Badged User'),
          acceptedProfileBadges: [_acceptedBadge('Badge One', 'badge-one')],
          disableAnimations: true,
        ),
      );
      await tester.pump();
      await tester.pump();

      // A zero-duration AnimatedSize would assert here instead of rendering.
      expect(find.text('Badge One'), findsOneWidget);
      expect(find.byType(AnimatedSize), findsNothing);
    });

    testWidgets('displays user avatar when profile is loaded', (tester) async {
      final testProfile = createTestProfile(
        displayName: 'Test User',
        name: 'testuser',
        about: 'This is my bio',
        picture: 'https://example.com/avatar.jpg',
        nip05: 'test@example.com',
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: true,

          profile: testProfile,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(UserAvatar), findsOneWidget);
    });

    testWidgets('nav glyphs follow the palette on light', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: true,
          profile: createTestProfile(displayName: 'Test User'),
          theme: VineTheme.lightTheme,
        ),
      );
      await tester.pumpAndSettle();

      // A profile with no banner image and no profileColor — the default —
      // gets ProfileBanner's palette gradient (containerLow -> surface), and
      // the banner scrim is fully transparent at this height. A fixed light
      // glyph on the 15% scrim over containerLow is ~1.5:1.
      final gear = tester.widget<DivineIcon>(
        find.descendant(
          of: find.byWidgetPredicate(
            (w) => w is DivineIconButton && w.icon == DivineIconName.gear,
          ),
          matching: find.byType(DivineIcon),
        ),
      );
      expect(gear.color, VineTheme.lightColors.onSurface);
      expect(gear.color, isNot(VineTheme.onSurface));
    });

    testWidgets('settings gear carries a test anchor and an accessible name', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: true,
          profile: createTestProfile(displayName: 'Test User'),
        ),
      );
      await tester.pumpAndSettle();

      final gear = find.byWidgetPredicate(
        (w) => w is DivineIconButton && w.icon == DivineIconName.gear,
      );
      final semantics = tester.getSemantics(gear);

      // This is the only entry point to Settings, and removeKeys — the
      // teardown of every smoke flow — reaches it through here.
      expect(semantics.identifier, equals(SemanticIds.profileSettingsButton));
      expect(
        semantics.label,
        equals(lookupAppLocalizations(const Locale('en')).settingsTitle),
      );
    });

    testWidgets('announces a picture that opens as a button', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: true,
          profile: createTestProfile(
            displayName: 'Test User',
            picture: 'https://example.com/avatar.jpg',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.byType(UserAvatar)),
        isSemantics(
          label: lookupAppLocalizations(const Locale('en')).userAvatarLabel,
          isButton: true,
          hasTapAction: true,
        ),
      );
    });

    testWidgets('avatar lightbox seeds placeholder with the pubkey so the '
        'fallback colour matches the rest of the app when the image fails', (
      tester,
    ) async {
      final testProfile = createTestProfile(
        displayName: 'Test User',
        picture: 'https://example.com/broken.jpg',
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: true,
          profile: testProfile,
        ),
      );
      await tester.pumpAndSettle();

      // Only the header avatar is in the tree before the lightbox opens.
      expect(find.byType(UserAvatar), findsOneWidget);

      await tester.tap(find.byType(UserAvatar));
      await tester.pumpAndSettle();

      // After opening, the lightbox adds a second UserAvatar at size 288.
      final lightboxAvatar = tester
          .widgetList<UserAvatar>(find.byType(UserAvatar))
          .firstWhere((avatar) => avatar.size == 288);
      expect(lightboxAvatar.placeholderSeed, equals(testUserHex));
    });

    testWidgets(
      'header avatar default corner radius matches the Hero flight ratio',
      (tester) async {
        final testProfile = createTestProfile(
          displayName: 'Test User',
          picture: 'https://example.com/avatar.jpg',
        );

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
          ),
        );
        await tester.pumpAndSettle();

        final headerAvatar = tester.widget<UserAvatar>(find.byType(UserAvatar));
        expect(headerAvatar.cornerRadius, isNull);

        final avatarClip = tester.widget<ClipRRect>(
          find.descendant(
            of: find.byType(UserAvatar),
            matching: find.byType(ClipRRect),
          ),
        );
        final borderRadius = avatarClip.borderRadius as BorderRadius;

        // Mirrors the lightbox constants in profile_header_media.dart:
        // _lightboxAvatarCornerRadius / _lightboxAvatarSize == 112 / 288.
        // If the header size or UserAvatar's default radius formula changes,
        // this catches the resulting jump at the start of the Hero flight.
        final expectedRadius = headerAvatar.size * (112 / 288);
        expect(borderRadius.topLeft.x, closeTo(expectedRadius, 0.001));
        expect(borderRadius.topLeft.y, closeTo(expectedRadius, 0.001));
      },
    );

    testWidgets(
      'avatar Hero flight scales the shuttle from the header size so the '
      'corner radius stays proportional instead of clamping to a circle '
      'mid-flight',
      (tester) async {
        final testProfile = createTestProfile(
          displayName: 'Test User',
          picture: 'https://example.com/avatar.jpg',
        );

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
          ),
        );
        await tester.pumpAndSettle();

        // Open the lightbox — this starts the Hero flight.
        await tester.tap(find.byType(UserAvatar));
        await tester.pump(); // push the route, start the flight at t=0
        await tester.pump(const Duration(milliseconds: 150)); // mid-flight

        // During the flight both the header (144px) and lightbox (288px)
        // Heroes render size-preserving placeholders, so the only UserAvatar
        // in the tree is the flight shuttle. The fix drives the shuttle's size
        // and corner radius from the live flight box, so mid-flight the size
        // sits strictly between the two ends. The old default shuttle painted
        // the fixed 288px/112px destination avatar, whose 112px radius clamped
        // to a full circle while the flight box was below 224px.
        final shuttles = tester
            .widgetList<UserAvatar>(find.byType(UserAvatar))
            .where((a) => a.size > 144 && a.size < 288)
            .toList();
        expect(
          shuttles,
          hasLength(1),
          reason: 'mid-flight the only avatar is the scaling Hero shuttle',
        );

        final shuttle = shuttles.single;
        expect(shuttle.cornerRadius, isNotNull);
        // Radius never exceeds half the box → never renders as a full circle.
        expect(shuttle.cornerRadius! * 2, lessThan(shuttle.size));
        // Radius tracks the 112/288 ratio shared by both ends of the flight.
        expect(
          shuttle.cornerRadius,
          closeTo(shuttle.size * (112 / 288), 0.001),
        );

        // Let the flight finish so teardown is clean.
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'avatar Hero flight and lightbox reuse the header image decode so the '
      'real picture shows throughout instead of a placeholder',
      (tester) async {
        final testProfile = createTestProfile(
          displayName: 'Test User',
          picture: 'https://example.com/avatar.jpg',
        );

        await pumpWithDecodedImages(
          tester,
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
            profileStats: const ProfileStats(pubkey: testUserHex),
          ),
          images: find.descendant(
            of: find.byType(VineCachedImage),
            matching: find.byType(Image),
          ),
        );

        final headerDecode = tester
            .widget<VineCachedImage>(find.byType(VineCachedImage))
            .memCacheWidth;
        expect(headerDecode, isNotNull);

        await tester.tap(find.byType(UserAvatar));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        // Mid-flight the shuttle grows but keeps the header's decode, which
        // is already in memory. A decode per frame size missed the cache on
        // every frame and painted the generated placeholder instead.
        final flightDecodes = tester
            .widgetList<VineCachedImage>(find.byType(VineCachedImage))
            .map((image) => image.memCacheWidth)
            .toSet();
        expect(flightDecodes, equals({headerDecode}));

        await tester.pumpAndSettle();

        // The lightbox loads a sharper decode and shows the header one until
        // it arrives, rather than flashing the placeholder at the end.
        final lightboxDecodes = tester
            .widgetList<VineCachedImage>(
              find.descendant(
                of: find.byWidgetPredicate(
                  (widget) => widget is UserAvatar && widget.size == 288,
                ),
                matching: find.byType(VineCachedImage),
              ),
            )
            .map((image) => image.memCacheWidth)
            .toList();
        expect(lightboxDecodes.last, equals(headerDecode));
        expect(lightboxDecodes.first, greaterThan(headerDecode!));
      },
    );

    testWidgets('tapping the opened avatar lightbox pops the route', (
      tester,
    ) async {
      final testProfile = createTestProfile(
        displayName: 'Test User',
        picture: 'https://example.com/avatar.jpg',
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: true,
          profile: testProfile,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(UserAvatar));
      await tester.pumpAndSettle();

      // Lightbox is open: the 288px avatar is present.
      expect(
        tester
            .widgetList<UserAvatar>(find.byType(UserAvatar))
            .where((a) => a.size == 288),
        hasLength(1),
      );

      // Tapping the lightbox dismisses it via Navigator.pop.
      await tester.tap(
        find.byWidgetPredicate((w) => w is UserAvatar && w.size == 288),
      );
      await tester.pumpAndSettle();

      // Route popped: only the 144px header avatar remains.
      expect(
        tester
            .widgetList<UserAvatar>(find.byType(UserAvatar))
            .where((a) => a.size == 288),
        isEmpty,
      );
    });

    testWidgets(
      'uses parent-supplied profile for other users while fallback provider is unresolved',
      (tester) async {
        final suppliedProfile = createTestProfile(
          displayName: 'Cached Classic',
          about: 'Seeded bio',
        );

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: false,
            suppliedProfile: suppliedProfile,
            profileIsLoading: true,
          ),
        );
        await tester.pump();

        expect(find.text('Cached Classic'), findsOneWidget);
        expect(find.text('Seeded bio'), findsOneWidget);
      },
    );

    testWidgets(
      'shows support affordance from a newer supplied own-profile profile',
      (tester) async {
        final staleProfile = createTestProfile(
          displayName: 'Creator',
          createdAt: DateTime.utc(2026),
          eventId: 'old-kind0',
        );
        final savedProfile = createTestProfile(
          displayName: 'Creator',
          createdAt: DateTime.utc(2026, 1, 1, 0, 1),
          eventId: 'new-kind0',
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
        );

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: staleProfile,
            suppliedProfile: savedProfile,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('profile-support-button')), findsOneWidget);
      },
    );

    testWidgets('replaces a verified self-website with the username domain', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(
            nip05: '_@alice.divine.video',
            website: 'https://divine.video/profile/$testUserHex',
          ),
        ),
      );
      await tester.pumpAndSettle();
      final row = tester.widget<ProfileWebsiteRow>(
        find.byType(ProfileWebsiteRow),
      );
      expect(row.url, 'https://alice.divine.video');
      expect(find.text('alice.divine.video'), findsOneWidget);
      expect(find.text('@alice'), findsOneWidget);
    });

    testWidgets(
      'recovers the owned handle without overwriting a custom website',
      (
        tester,
      ) async {
        final repository = createMockProfileRepository();
        when(() => repository.lookupUsernameByPubkey(pubkeyHex: testUserHex))
            .thenAnswer(
              (_) async => const DivineUsernameFound(
                name: 'Alice',
                canonical: 'alice',
              ),
            );
        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: false,
            profileRepository: repository,
            suppliedProfile: createTestProfile(
              website: 'https://creator.example/shop',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('@alice'), findsOneWidget);
        final row = tester.widget<ProfileWebsiteRow>(
          find.byType(ProfileWebsiteRow),
        );
        expect(row.url, 'https://creator.example/shop');
      },
    );

    testWidgets('shows the profile website row when the profile has one', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(
            displayName: 'Creator',
            website: 'https://creator.example/shop',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProfileWebsiteRow), findsOneWidget);
    });

    testWidgets('shows support affordance for other profiles with links', (
      tester,
    ) async {
      final creatorProfile = createTestProfile(
        displayName: 'Creator',
        about: 'Creator bio',
        rawData: {
          divineMonetizationLinksKey: [
            const MonetizationLink(
              provider: MonetizationLinkProvider.patreon,
              category: MonetizationLinkCategory.subscription,
              url: 'https://www.patreon.com/creator',
              enabled: true,
            ).toJson(),
          ],
        },
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: creatorProfile,
        ),
      );
      await tester.pumpAndSettle();

      final supportButton = find.byKey(const Key('profile-support-button'));
      expect(supportButton, findsOneWidget);
      // Label-only support pill: a bolt glyph reads as Lightning-Network
      // payment, so the affordance carries copy and no icon.
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.profileSupportButtonLabel), findsOneWidget);
      expect(tester.widget<DivineButton>(supportButton).leadingIcon, isNull);

      // Centered in the identity block, between the bio and the stats.
      final supportRect = tester.getRect(supportButton);
      expect(
        supportRect.top,
        greaterThan(tester.getBottomLeft(find.text('Creator bio')).dy),
      );
      expect(
        supportRect.top,
        lessThan(tester.getTopLeft(find.text('Likes')).dy),
      );
      final screenWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      expect(supportRect.center.dx, closeTo(screenWidth / 2, 1));
    });

    testWidgets('shows the support button in the frame the links arrive', (
      tester,
    ) async {
      // The REST profile projection cannot carry Divine's custom Kind 0
      // fields, so monetization links land after the header first renders.
      final withoutLinks = createTestProfile(displayName: 'Creator');
      final withLinks = createTestProfile(
        displayName: 'Creator',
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
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: withoutLinks,
        ),
      );
      await tester.pumpAndSettle();

      final supportButton = find.byKey(const Key('profile-support-button'));
      expect(supportButton, findsNothing);

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: withLinks,
        ),
      );
      await tester.pump();

      // Visible in the frame the links land — no implicit animation may gate
      // it. AnimatedSize never completes while its subtree's tickers are
      // muted (inactive PageView / TabBarView page, route transition), which
      // stranded this button at zero width.
      expect(supportButton, findsOneWidget);
      expect(tester.getRect(supportButton).width, greaterThan(0));
    });

    testWidgets('hides subscription-only support links on iOS storefronts', (
      tester,
    ) async {
      debugUsesAppleAppStoreTipPolicyOverride = true;

      final creatorProfile = createTestProfile(
        displayName: 'Creator',
        about: 'Creator bio',
        rawData: {
          divineMonetizationLinksKey: [
            const MonetizationLink(
              provider: MonetizationLinkProvider.patreon,
              category: MonetizationLinkCategory.subscription,
              url: 'https://www.patreon.com/creator',
              enabled: true,
            ).toJson(),
          ],
        },
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: creatorProfile,
        ),
      );
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.byKey(const Key('profile-support-button')), findsNothing);
      expect(find.text(l10n.profileSupportButtonLabel), findsNothing);
    });

    testWidgets('uses tip affordance copy on iOS storefronts', (tester) async {
      debugUsesAppleAppStoreTipPolicyOverride = true;

      final creatorProfile = createTestProfile(
        displayName: 'Creator',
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
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: creatorProfile,
        ),
      );
      await tester.pumpAndSettle();

      final supportButton = find.byKey(const Key('profile-support-button'));
      expect(supportButton, findsOneWidget);
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.profileTipButtonLabel), findsOneWidget);
      expect(find.text(l10n.profileSupportButtonLabel), findsNothing);
      // Copy alone carries the tip framing — no bolt, which would read as a
      // Lightning-Network payment rather than an optional creator tip.
      expect(tester.widget<DivineButton>(supportButton).leadingIcon, isNull);
    });

    for (final isOwnProfile in [true, false]) {
      testWidgets("opens the search over the profile's videos "
          '(own profile: $isOwnProfile)', (tester) async {
        final goRouter = MockGoRouter();
        when(() => goRouter.push<Object?>(any())).thenAnswer((_) async => null);
        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: isOwnProfile,
            suppliedProfile: createTestProfile(displayName: 'Searched User'),
            videoCount: 3,
            goRouter: goRouter,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsIdentifier(SemanticIds.profileVideoSearchButton),
        );

        verify(
          () => goRouter.push<Object?>(
            RoutePaths.profileVideoSearchFor(testUserHex),
          ),
        ).called(1);
      });
    }

    testWidgets('offers no video search while the grid shows no video', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: createTestProfile(displayName: 'Empty User'),
          videoCount: 0,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier(SemanticIds.profileVideoSearchButton),
        findsNothing,
      );
    });

    testWidgets('displays stats from ProfileStats when provided', (
      tester,
    ) async {
      final testProfile = createTestProfile(displayName: 'Counted User');
      const profileStats = ProfileStats(
        pubkey: testUserHex,
        videoCount: 42,
        totalLikes: 100,
        totalViews: 50000,
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: testProfile,
          profileStats: profileStats,
          videoCount: 3,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Likes'), findsOneWidget);
      expect(find.text('Loops'), findsOneWidget);
    });

    testWidgets('follows the total-loops setting while mounted', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final testProfile = createTestProfile(displayName: 'Counted User');
      const profileStats = ProfileStats(
        pubkey: testUserHex,
        videoCount: 42,
        totalLikes: 100,
        totalViews: 50000,
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: testProfile,
          profileStats: profileStats,
          videoCount: 3,
          sharedPreferences: prefs,
        ),
      );
      await tester.pumpAndSettle();
      final settings = ProviderScope.containerOf(
        tester.element(find.byType(ProfileHeaderWidget)),
      ).read(statsVisibilityPreferencesProvider);
      expect(find.text(enL10n.profileLoopsLabel), findsOneWidget);

      await tester.runAsync(() => settings.setShowTotalLoops(false));
      await tester.pumpAndSettle();
      expect(find.text(enL10n.profileLoopsLabel), findsNothing);
      // The rest of the row is unaffected.
      expect(find.text(enL10n.profileLikesLabel), findsOneWidget);

      await tester.runAsync(() => settings.setShowTotalLoops(true));
      await tester.pumpAndSettle();
      expect(find.text(enL10n.profileLoopsLabel), findsOneWidget);
    });

    testWidgets('hides Loops when the viewer turns total loops off', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        StatsVisibilityPreferences.showTotalLoopsKey: false,
      });
      final prefs = await SharedPreferences.getInstance();
      final testProfile = createTestProfile(displayName: 'New Creator');
      const profileStats = ProfileStats(
        pubkey: testUserHex,
        videoCount: 2,
        totalLikes: 3,
        totalViews: 7,
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: testProfile,
          profileStats: profileStats,
          videoCount: 2,
          sharedPreferences: prefs,
        ),
      );
      await tester.pumpAndSettle();

      // The rest of the row still renders; only Loops is withheld.
      expect(find.text(enL10n.profileLoopsLabel), findsNothing);
      expect(find.text('Likes'), findsOneWidget);
    });

    testWidgets('shows the viewer a small Loops total by default', (
      tester,
    ) async {
      final testProfile = createTestProfile(displayName: 'New Creator');
      const profileStats = ProfileStats(
        pubkey: testUserHex,
        videoCount: 2,
        totalLikes: 3,
        totalViews: 7,
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: testProfile,
          profileStats: profileStats,
          videoCount: 2,
        ),
      );
      await tester.pumpAndSettle();

      // No visibility floor: the viewer's preference alone decides, so a
      // small total is shown rather than withheld.
      expect(find.text(enL10n.profileLoopsLabel), findsOneWidget);
    });

    testWidgets('hides a known zero loop total from visitors', (tester) async {
      final testProfile = createTestProfile(displayName: 'New Creator');
      const profileStats = ProfileStats(
        pubkey: testUserHex,
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: testProfile,
          profileStats: profileStats,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(enL10n.profileLoopsLabel), findsNothing);
    });

    testWidgets('shows the owner a known zero loop total', (tester) async {
      final testProfile = createTestProfile(displayName: 'Owner');
      const profileStats = ProfileStats(
        pubkey: testUserHex,
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: true,
          suppliedProfile: testProfile,
          profileStats: profileStats,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Loops'), findsOneWidget);
    });

    testWidgets('opens creator analytics when the owner taps Loops', (
      tester,
    ) async {
      final mockGoRouter = MockGoRouter();
      when(
        () => mockGoRouter.push<Object?>(any()),
      ).thenAnswer((_) async => null);
      final testProfile = createTestProfile(displayName: 'Owner');
      const profileStats = ProfileStats(
        pubkey: testUserHex,
        videoCount: 2,
        totalLikes: 3,
        totalViews: 7,
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: true,
          suppliedProfile: testProfile,
          profileStats: profileStats,
          videoCount: 2,
          goRouter: mockGoRouter,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Loops'));
      await tester.pumpAndSettle();

      verify(
        () => mockGoRouter.push<Object?>(RoutePaths.creatorAnalytics),
      ).called(1);
    });

    testWidgets("leaves a visitor's Loops column untappable", (tester) async {
      final mockGoRouter = MockGoRouter();
      when(
        () => mockGoRouter.push<Object?>(any()),
      ).thenAnswer((_) async => null);
      final testProfile = createTestProfile(displayName: 'Counted User');
      const profileStats = ProfileStats(
        pubkey: testUserHex,
        videoCount: 42,
        totalLikes: 100,
        totalViews: 50000,
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: testProfile,
          profileStats: profileStats,
          videoCount: 3,
          goRouter: mockGoRouter,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Loops'), findsOneWidget);
      await tester.tap(find.text('Loops'));
      await tester.pumpAndSettle();

      verifyNever(
        () => mockGoRouter.push<Object?>(RoutePaths.creatorAnalytics),
      );
    });

    testWidgets(
      "hides Loops on the owner's own profile when they turn it off",
      (tester) async {
        SharedPreferences.setMockInitialValues({
          StatsVisibilityPreferences.showTotalLoopsKey: false,
        });
        final prefs = await SharedPreferences.getInstance();
        final testProfile = createTestProfile(displayName: 'Owner');
        const profileStats = ProfileStats(
          pubkey: testUserHex,
          videoCount: 2,
          totalLikes: 3,
          totalViews: 7,
        );

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            suppliedProfile: testProfile,
            profileStats: profileStats,
            videoCount: 2,
            sharedPreferences: prefs,
          ),
        );
        await tester.pumpAndSettle();

        // The viewer's choice applies to their own profile too.
        expect(find.text(enL10n.profileLoopsLabel), findsNothing);
      },
    );

    testWidgets('displays all four stat columns when stats are available', (
      tester,
    ) async {
      final testProfile = createTestProfile(displayName: 'Test User');
      const profileStats = ProfileStats(pubkey: testUserHex);

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: true,
          profile: testProfile,
          profileStats: profileStats,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Followers'), findsOneWidget);
      expect(find.text('Following'), findsOneWidget);
      expect(find.text('Likes'), findsOneWidget);
      expect(find.text('Loops'), findsOneWidget);
    });

    testWidgets(
      'shows a placeholder, not "0", when no follower count has been cached '
      'and the followers BLoC has not loaded yet',
      (tester) async {
        // A profile row exists for the video/engagement stats, but
        // FollowRepository has not written follower counts for this pubkey
        // yet, so they arrive as null. Rendering that as "0" is the bug in
        // #6764: a settled, wrong count that never shimmers, and that sticks
        // permanently if the followers fetch fails.
        const profileStats = ProfileStats(
          pubkey: testUserHex,
          totalLikes: 10,
          totalViews: 20,
        );

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: false,
            suppliedProfile: createTestProfile(displayName: 'Unknown Counts'),
            profileStats: profileStats,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find
                .ancestor(
                  of: find.text('Followers'),
                  matching: find.byType(ProfileStatColumn),
                )
                .first,
            matching: find.text('—'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find
                .ancestor(
                  of: find.text('Followers'),
                  matching: find.byType(ProfileStatColumn),
                )
                .first,
            matching: find.text('0'),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'shows the cached follower count while the followers BLoC loads',
      (tester) async {
        const profileStats = ProfileStats(
          pubkey: testUserHex,
          followers: 7,
          following: 3,
          totalLikes: 10,
          totalViews: 20,
        );

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: false,
            suppliedProfile: createTestProfile(displayName: 'Cached Counts'),
            profileStats: profileStats,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find
                .ancestor(
                  of: find.text('Followers'),
                  matching: find.byType(ProfileStatColumn),
                )
                .first,
            matching: find.text('7'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'keeps all stat columns visible with em-dash placeholders once the '
      'skeleton timeout expires and profileStats is still null',
      (tester) async {
        final testProfile = createTestProfile(displayName: 'Test User');

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
          ),
        );
        // Advance past the 7-second skeleton timeout, then settle any
        // remaining switch animations.
        await tester.pump(const Duration(seconds: 8));
        await tester.pumpAndSettle();

        // All four labels stay in the tree; counts fall back to '—'.
        expect(find.text('Followers'), findsOneWidget);
        expect(find.text('Following'), findsOneWidget);
        expect(find.text('Likes'), findsOneWidget);
        expect(find.text('Loops'), findsOneWidget);
        expect(find.text('—'), findsNWidgets(4));

        // Stats Skeletonizer (the closest one above a stat label) must
        // be disabled after timeout — data is shown as-is.
        // bySubtype is required because Skeletonizer is abstract; the
        // concrete widget in the tree is the private _Skeletonizer subclass.
        final s = tester.widget<Skeletonizer>(
          find
              .ancestor(
                of: find.text('Followers'),
                matching: find.bySubtype<Skeletonizer>(),
              )
              .first,
        );
        expect(s.enabled, isFalse);
      },
    );

    group('Stats row skeleton timeout', () {
      testWidgets(
        'starts a fresh stats loading window when the profile changes',
        (
          tester,
        ) async {
          final activeProfile = ValueNotifier(testUserHex);
          addTearDown(activeProfile.dispose);
          await tester.pumpWidget(
            testMaterialApp(
              home: Scaffold(
                body: ValueListenableBuilder<String>(
                  valueListenable: activeProfile,
                  builder: (_, pubkey, _) => ProfileHeaderStatsRow(
                    userIdHex: pubkey,
                    displayName: null,
                    isOwnProfile: false,
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(seconds: 8));
          await tester.pumpAndSettle();
          expect(find.text('—'), findsWidgets);

          activeProfile.value = syntheticOtherTestPubkey;
          await tester.pump();
          // The first account's expired timer must not suppress the new shimmer.
          final skeleton = tester.widget<Skeletonizer>(
            find.descendant(
              of: find.byType(ProfileHeaderStatsRow),
              matching: find.bySubtype<Skeletonizer>(),
            ),
          );
          expect(skeleton.enabled, isTrue);
          await tester.pump(const Duration(seconds: 8));
          await tester.pumpAndSettle();
          expect(find.text('—'), findsWidgets);
          expect(
            tester.widget<Skeletonizer>(find.bySubtype<Skeletonizer>()).enabled,
            isFalse,
          );
        },
      );

      testWidgets(
        'shows placeholder columns as skeleton while profileStats is null before timeout',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'Test User');

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: testProfile,
              // profileStats deliberately omitted (null)
            ),
          );
          // One frame only — the 7-second skeleton timer has not fired yet.
          await tester.pump();

          // All four column labels are in the tree, rendered as skeletons.
          expect(find.text('Followers'), findsOneWidget);
          expect(find.text('Following'), findsOneWidget);
          expect(find.text('Likes'), findsOneWidget);
          expect(find.text('Loops'), findsOneWidget);

          // Stats Skeletonizer (the closest one above a stat label) must
          // be active — not just present in the tree.
          // bySubtype is required because Skeletonizer is abstract; the
          // concrete widget in the tree is the private _Skeletonizer subclass.
          final s = tester.widget<Skeletonizer>(
            find
                .ancestor(
                  of: find.text('Followers'),
                  matching: find.bySubtype<Skeletonizer>(),
                )
                .first,
          );
          expect(s.enabled, isTrue);
        },
      );

      testWidgets(
        'stat columns remain visible once profileStats arrives before timeout',
        (tester) async {
          const stats = ProfileStats(
            pubkey: testUserHex,
            totalLikes: 10,
            totalViews: 20,
          );

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: createTestProfile(displayName: 'Test User'),
              profileStats: stats,
            ),
          );
          await tester.pumpAndSettle();

          // Actual data shown — no timeout was needed.
          expect(find.text('Loops'), findsOneWidget);
          expect(find.text('Likes'), findsOneWidget);
        },
      );
    });

    testWidgets('displays user bio when present', (tester) async {
      final testProfile = createTestProfile(
        displayName: 'Test User',
        about: 'This is my bio',
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: true,

          profile: testProfile,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('This is my bio'), findsOneWidget);
    });

    testWidgets('displays NIP-05 when present', (tester) async {
      final testProfile = createTestProfile(
        displayName: 'Test User',
        nip05: 'test@example.com',
      );

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: true,

          profile: testProfile,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('test@example.com'), findsOneWidget);
    });

    testWidgets(
      'shows Complete Your Profile label for own profile without custom name',
      (tester) async {
        final profileWithDefaultName = createTestProfile();

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: profileWithDefaultName,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(enL10n.profileCompleteYourProfile), findsOneWidget);
      },
    );

    testWidgets('hides action label while profile is still loading', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: true,
          profileIsLoading: true,
        ),
      );
      // Do not pumpAndSettle — provider never resolves
      await tester.pump();

      // Action label is replaced with SizedBox.shrink() during the loading
      // window so the prompt doesn't flicker between states (#4183 review).
      expect(find.text(enL10n.profileCompleteYourProfile), findsNothing);
    });

    testWidgets('hides action label when profile has custom name', (
      tester,
    ) async {
      final testProfile = createTestProfile(displayName: 'Test User');

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: true,
          profile: testProfile,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(enL10n.profileCompleteYourProfile), findsNothing);
    });

    testWidgets('hides action label for other profiles', (tester) async {
      final profileWithDefaultName = createTestProfile();

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          profile: profileWithDefaultName,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(enL10n.profileCompleteYourProfile), findsNothing);
    });

    testWidgets('renders PeopleListMembershipIndicator for other users', (
      tester,
    ) async {
      final testProfile = createTestProfile(displayName: 'Other User');

      await tester.pumpWidget(
        buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: false,
          suppliedProfile: testProfile,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PeopleListMembershipIndicator), findsOneWidget);
    });

    testWidgets(
      'does not render PeopleListMembershipIndicator for own profile',
      (tester) async {
        final testProfile = createTestProfile(displayName: 'Self');

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PeopleListMembershipIndicator), findsNothing);
      },
    );

    testWidgets(
      'renders fallback content for others profile with null profile',
      (tester) async {
        // With the classic Viners feature, profiles without Kind 0 events
        // can still be displayed using hint values as fallbacks
        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: false,

            displayNameHint: 'Unknown',
            avatarUrlHint: 'https://example.com/fallback.png',
          ),
        );
        await tester.pumpAndSettle();

        // Should render with fallback/default avatar (not empty)
        expect(find.byType(ProfileHeaderWidget), findsOneWidget);
        expect(find.byType(UserAvatar), findsOneWidget);
      },
    );

    group('Expandable Bio', () {
      // Create a bio that will definitely exceed 3 lines on a phone screen
      // Using many short words to ensure wrapping at narrow widths
      final longBio = List.generate(
        20,
        (i) => 'This is line $i of the bio.',
      ).join(' ');

      testWidgets('short bio does not show "Show more" button', (tester) async {
        final testProfile = createTestProfile(
          displayName: 'Test User',
          about: 'Short bio',
        );

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,

            profile: testProfile,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Short bio'), findsOneWidget);
        expect(find.text('Show more'), findsNothing);
        expect(find.text('Show less'), findsNothing);
      });

      testWidgets('long bio shows "Show more" button and truncates', (
        tester,
      ) async {
        // Set a phone-like screen size to ensure text wraps
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final testProfile = createTestProfile(
          displayName: 'Test User',
          about: longBio,
        );

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,

            profile: testProfile,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Show more'), findsOneWidget);
        expect(find.text('Show less'), findsNothing);
      });

      testWidgets('tapping "Show more" expands bio and shows "Show less"', (
        tester,
      ) async {
        // Set a phone-like screen size to ensure text wraps
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final testProfile = createTestProfile(
          displayName: 'Test User',
          about: longBio,
        );

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,

            profile: testProfile,
          ),
        );
        await tester.pumpAndSettle();

        // Tap "Show more"
        await tester.tap(find.text('Show more'));
        await tester.pumpAndSettle();

        // Should now show "Show less"
        expect(find.text('Show less'), findsOneWidget);
        expect(find.text('Show more'), findsNothing);
      });

      testWidgets('expanding the bio grows it instead of snapping open', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: createTestProfile(
              displayName: 'Test User',
              about: longBio,
            ),
          ),
        );
        await tester.pumpAndSettle();

        Finder bioBlock(String toggleLabel) => find.ancestor(
          of: find.text(toggleLabel),
          matching: find.byType(AnimatedSize),
        );
        final collapsedHeight = tester.getSize(bioBlock('Show more')).height;

        await tester.tap(find.text('Show more'));
        // The expanded text is laid out on this frame, but the block is still
        // at its collapsed height — it grows from there rather than snapping.
        await tester.pump();
        expect(tester.getSize(bioBlock('Show less')).height, collapsedHeight);

        await tester.pumpAndSettle();
        expect(
          tester.getSize(bioBlock('Show less')).height,
          greaterThan(collapsedHeight),
        );
      });

      testWidgets('tapping "Show less" collapses bio and shows "Show more"', (
        tester,
      ) async {
        // Use a taller viewport so expanded bio content stays in bounds
        tester.view.physicalSize = const Size(400, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final testProfile = createTestProfile(
          displayName: 'Test User',
          about: longBio,
        );

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
          ),
        );
        await tester.pumpAndSettle();

        // First expand
        await tester.tap(find.text('Show more'));
        await tester.pumpAndSettle();

        // Scroll down to reveal "Show less" if needed
        await tester.ensureVisible(find.text('Show less'));
        await tester.pumpAndSettle();

        // Then collapse
        await tester.tap(find.text('Show less'));
        await tester.pumpAndSettle();

        // Should be back to "Show more"
        expect(find.text('Show more'), findsOneWidget);
        expect(find.text('Show less'), findsNothing);
      });
    });

    group('Action Label', () {
      testWidgets('keeps localized label inside a narrow scaled viewport', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        const locale = Locale('it');
        final l10n = lookupAppLocalizations(locale);

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: createTestProfile(displayName: 'Test User'),
            isAnonymous: true,
            textScaler: const TextScaler.linear(2),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();

        final label = find.text(l10n.profileSecureYourAccount);
        final labelRect = tester.getRect(label);
        expect(labelRect.left, greaterThanOrEqualTo(0));
        expect(
          labelRect.right,
          lessThanOrEqualTo(tester.view.physicalSize.width),
        );
      });

      testWidgets('shows Secure label when anonymous with custom name', (
        tester,
      ) async {
        final testProfile = createTestProfile(displayName: 'Test User');

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
            isAnonymous: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(enL10n.profileSecureYourAccount), findsOneWidget);
        // 1 action — badge shows "1"
        expect(find.text('1'), findsOneWidget);
      });

      testWidgets('replaces Secure action with registered-key recovery', (
        tester,
      ) async {
        final mockGoRouter = MockGoRouter();
        when(() => mockGoRouter.push<void>(any())).thenAnswer((_) async {});

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: createTestProfile(displayName: 'Test User'),
            isAnonymous: true,
            registeredKeyConflict: const RegisteredKeyConflict(
              pubkeyHex: testUserHex,
            ),
            goRouter: mockGoRouter,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(enL10n.profileSecureYourAccount), findsNothing);
        expect(find.text(enL10n.authSignInButton), findsOneWidget);

        await tester.tap(find.text(enL10n.authSignInButton));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(ProfileActionsSheetContent),
            matching: find.text(enL10n.authSignInTitle),
          ),
          findsNWidgets(2),
        );
        expect(
          find.text(enL10n.authRegisteredKeyRecoveryDescription),
          findsOneWidget,
        );
        await tester.tap(
          find.descendant(
            of: find.byType(ProfileActionsSheetContent),
            matching: find.widgetWithText(
              DivineButton,
              enL10n.authSignInButton,
            ),
          ),
        );
        await tester.pumpAndSettle();

        verify(
          () => mockGoRouter.push<void>(
            '/welcome/login-options?recovery=true',
          ),
        ).called(1);
      });

      testWidgets(
        'shows Secure label with count badge when anonymous and no name',
        (tester) async {
          final profileWithDefaultName = createTestProfile();

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: profileWithDefaultName,
              isAnonymous: true,
            ),
          );
          await tester.pumpAndSettle();

          // Secure takes precedence
          expect(find.text(enL10n.profileSecureYourAccount), findsOneWidget);
          // 2 actions — red badge with "2"
          expect(find.text('2'), findsOneWidget);
        },
      );

      testWidgets('hides label when not anonymous and has custom name', (
        tester,
      ) async {
        final testProfile = createTestProfile(displayName: 'Test User');

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(enL10n.profileSecureYourAccount), findsNothing);
        expect(find.text(enL10n.profileCompleteYourProfile), findsNothing);
      });

      testWidgets('hides label for other profiles even when anonymous', (
        tester,
      ) async {
        final testProfile = createTestProfile(displayName: 'Test User');

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: false,
            profile: testProfile,
            isAnonymous: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(enL10n.profileSecureYourAccount), findsNothing);
      });

      testWidgets('shows a persistent restriction before setup actions', (
        tester,
      ) async {
        final mockGoRouter = MockGoRouter();
        when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: createTestProfile(),
            isAnonymous: true,
            isAccountEnforced: true,
            goRouter: mockGoRouter,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(enL10n.profileAccountRestricted), findsOneWidget);
        expect(find.text('2'), findsNothing);
        expect(find.text('3'), findsOneWidget);

        await tester.tap(find.text(enL10n.profileAccountRestricted));
        await tester.pumpAndSettle();

        verify(() => mockGoRouter.push(RoutePaths.accountStatus)).called(1);
        expect(find.byType(ProfileActionsSheetContent), findsNothing);
      });

      testWidgets('healthy own profile has no restriction action', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: createTestProfile(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(enL10n.profileAccountRestricted), findsNothing);
      });

      testWidgets('secure-account dismissal does not hide a restriction', (
        tester,
      ) async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(
          SecureAccountPromptDismissalStore.keyFor(testUserHex),
          true,
        );

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: createTestProfile(),
            isAnonymous: true,
            isAccountEnforced: true,
            sharedPreferences: prefs,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(enL10n.profileAccountRestricted), findsOneWidget);
      });

      testWidgets('never shows the restriction action on another profile', (
        tester,
      ) async {
        var enforcementReads = 0;
        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: false,
            profile: createTestProfile(displayName: 'Test User'),
            isAccountEnforced: true,
            onEnforcementRead: () => enforcementReads++,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(enL10n.profileAccountRestricted), findsNothing);
        expect(enforcementReads, 0);
      });

      testWidgets('tapping label opens actions bottom sheet', (tester) async {
        final profileWithDefaultName = createTestProfile();

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: profileWithDefaultName,
            isAnonymous: true,
          ),
        );
        await tester.pumpAndSettle();

        // Tap on the action label
        await tester.tap(find.text(enL10n.profileSecureYourAccount));
        await tester.pumpAndSettle();

        // The pill and the sheet title share one ARB key, so scope the
        // title to the sheet rather than counting matches.
        expect(
          find.descendant(
            of: find.byType(ProfileActionsSheetContent),
            matching: find.text(enL10n.profileSecureYourAccount),
          ),
          findsOneWidget,
        );
        expect(find.text(enL10n.profileSecurePrimaryButton), findsOneWidget);
        expect(find.text(enL10n.profileMaybeLaterLabel), findsOneWidget);
      });

      testWidgets('Maybe Later permanently hides the secure-account action', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final testProfile = createTestProfile(displayName: 'Test User');

        Widget buildHeader() => buildTestWidget(
          userIdHex: testUserHex,
          isOwnProfile: true,
          profile: testProfile,
          isAnonymous: true,
          sharedPreferences: prefs,
        );

        await tester.pumpWidget(buildHeader());
        await tester.pumpAndSettle();
        await tester.tap(find.text(enL10n.profileSecureYourAccount));
        await tester.pumpAndSettle();
        await tester.tap(find.text(enL10n.profileMaybeLaterLabel));
        await tester.pumpAndSettle();

        expect(find.text(enL10n.profileSecureYourAccount), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(buildHeader());
        await tester.pumpAndSettle();

        expect(find.text(enL10n.profileSecureYourAccount), findsNothing);
      });

      testWidgets('Maybe Later leaves the complete-profile action pending', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            // Default name and no picture/bio/NIP-05, so both actions pend.
            profile: createTestProfile(),
            isAnonymous: true,
            sharedPreferences: prefs,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('2'), findsOneWidget);

        await tester.tap(find.text(enL10n.profileSecureYourAccount));
        await tester.pumpAndSettle();

        // Dismiss secure-account, then the complete-profile prompt behind it.
        await tester.tap(find.text(enL10n.profileMaybeLaterLabel));
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();
        await tester.tap(find.text(enL10n.profileMaybeLaterLabel));
        await tester.pumpAndSettle();

        expect(find.text(enL10n.profileSecureYourAccount), findsNothing);
        expect(find.text(enL10n.profileCompleteYourProfile), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
      });
    });

    group('Session Expired', () {
      testWidgets(
        'shows session expired bottom sheet when session is expired',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'Test User');
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: testProfile,
              hasExpiredSession: true,
              sharedPreferences: prefs,
            ),
          );
          await tester.pumpAndSettle();

          // Bottom sheet shows session expired prompt (button copy sourced
          // from the existing profileSignInButton ARB key, which is "Sign in").
          // The action-button pill in the header also surfaces "Session
          // Expired" / "Sign in" / "Maybe Later" via the actions list, so
          // assert at least one of each — finding all three at the same time
          // confirms the sheet itself opened.
          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.profileSessionExpired), findsWidgets);
          expect(find.text(l10n.profileSignInButton), findsWidgets);
          expect(find.text(l10n.profileMaybeLaterLabel), findsWidgets);
        },
      );

      testWidgets(
        'presents the session expired sheet once while the session stays '
        'expired',
        (tester) async {
          // Regression for #7308: the sheet was scheduled from build(), and
          // the condition stays true for as long as the session is expired,
          // so every qualifying rebuild pushed another identical sheet route
          // and the user had to dismiss the same prompt repeatedly.
          final testProfile = createTestProfile(displayName: 'Test User');
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: testProfile,
              hasExpiredSession: true,
              sharedPreferences: prefs,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(VineBottomSheetPrompt), findsOneWidget);

          // Rebuild the header with the session still expired. That is the
          // same expiry, not a new one, so no second sheet may be pushed.
          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: testProfile,
              hasExpiredSession: true,
              sharedPreferences: prefs,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(VineBottomSheetPrompt), findsOneWidget);
        },
      );

      testWidgets(
        'does not stack a second sheet when the RPC upgrade flag flickers',
        (tester) async {
          // Regression for #7308: `isRpcUpgradeInProgress` goes true then
          // false on every app resume while the session is expired, so the
          // condition genuinely transitions false -> true again while the
          // first sheet is still on screen. Edge detection alone would push a
          // second sheet on top of it.
          final testProfile = createTestProfile(displayName: 'Test User');
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();

          Widget build({required bool isRpcUpgradeInProgress}) =>
              buildTestWidget(
                userIdHex: testUserHex,
                isOwnProfile: true,
                profile: testProfile,
                hasExpiredSession: true,
                isRpcUpgradeInProgress: isRpcUpgradeInProgress,
                sharedPreferences: prefs,
              );

          await tester.pumpWidget(build(isRpcUpgradeInProgress: false));
          await tester.pumpAndSettle();
          expect(find.byType(VineBottomSheetPrompt), findsOneWidget);

          // App resumes: the background RPC upgrade starts, then fails.
          await tester.pumpWidget(build(isRpcUpgradeInProgress: true));
          await tester.pumpAndSettle();
          await tester.pumpWidget(build(isRpcUpgradeInProgress: false));
          await tester.pumpAndSettle();

          expect(find.byType(VineBottomSheetPrompt), findsOneWidget);
        },
      );

      testWidgets('presents the session expired sheet when it expires while '
          'the profile is open', (tester) async {
        // Covers the didUpdateWidget arm: the header mounted on a live
        // session, so initState did not present.
        final testProfile = createTestProfile(displayName: 'Test User');
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
            sharedPreferences: prefs,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VineBottomSheetPrompt), findsNothing);

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
            hasExpiredSession: true,
            sharedPreferences: prefs,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VineBottomSheetPrompt), findsOneWidget);
      });

      testWidgets('presents the session expired sheet when a refused refresh '
          'expires the session while the profile is open', (tester) async {
        // #9943: Keycast refuses a mid-session refresh. Auth state stays
        // authenticated throughout, so only the flag itself can rebuild the
        // header — the same service instance flips; nothing is re-pumped.
        final testProfile = createTestProfile(displayName: 'Test User');
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final authService = MockAuthService();

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
            sharedPreferences: prefs,
            authService: authService,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(VineBottomSheetPrompt), findsNothing);

        authService.expiredOAuthSession.value = true;
        await tester.pumpAndSettle();

        expect(find.byType(VineBottomSheetPrompt), findsOneWidget);
      });

      testWidgets(
        'does not show session expired sheet when dismissed within 30 days',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'Test User');
          final dismissedAt = DateTime.now()
              .subtract(const Duration(days: 29))
              .millisecondsSinceEpoch;

          SharedPreferences.setMockInitialValues({
            _dismissedDivineLoginBannerKey: dismissedAt,
          });
          final prefs = await SharedPreferences.getInstance();

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: testProfile,
              hasExpiredSession: true,
              sharedPreferences: prefs,
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text(
              lookupAppLocalizations(const Locale('en')).profileSessionExpired,
            ),
            findsNothing,
          );
        },
      );

      testWidgets(
        'shows secure account label for anonymous users with expired session',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'Test User');
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: testProfile,
              isAnonymous: true,
              hasExpiredSession: true,
              sharedPreferences: prefs,
            ),
          );
          await tester.pumpAndSettle();

          // Anonymous users see the action label pill, not session expired
          expect(find.text(enL10n.profileSecureYourAccount), findsOneWidget);
          expect(find.text(enL10n.profileSessionExpired), findsNothing);
        },
      );

      testWidgets(
        'does not show session expired sheet while RPC upgrade is in progress',
        (tester) async {
          // Regression for #4626: the sheet must be suppressed while a
          // background OAuth upgrade is still in flight to avoid routing the
          // user to /welcome/login-options before the silent refresh has had a
          // chance to complete.
          final testProfile = createTestProfile(displayName: 'Test User');
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: testProfile,
              hasExpiredSession: true,
              isRpcUpgradeInProgress: true,
              sharedPreferences: prefs,
            ),
          );
          await tester.pumpAndSettle();

          // Sheet must NOT appear while upgrade is running.
          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.profileSessionExpired), findsNothing);
          expect(find.text(l10n.profileSignInButton), findsNothing);
          expect(find.text(l10n.profileMaybeLaterLabel), findsNothing);
        },
      );

      testWidgets('sheet does not appear after successful RPC upgrade clears the '
          'expired-session flag', (tester) async {
        // Regression for #4626: when the background upgrade succeeds the
        // session-expired flag is cleared. The widget must not show the sheet
        // at any point — neither while the upgrade is running (suppressed by
        // isRpcUpgradeInProgress) nor after it succeeds (hasExpiredOAuthSession
        // is false).
        final testProfile = createTestProfile(displayName: 'Test User');
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        // Phase 1: session expired, upgrade in progress → sheet suppressed.
        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
            hasExpiredSession: true,
            isRpcUpgradeInProgress: true,
            sharedPreferences: prefs,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            lookupAppLocalizations(const Locale('en')).profileSessionExpired,
          ),
          findsNothing,
        );

        // Phase 2: upgrade succeeds — session flag cleared.
        // Rebuild with hasExpiredSession: false to simulate what happens
        // after a successful upgrade nudges the widget to re-evaluate.
        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
            sharedPreferences: prefs,
          ),
        );
        await tester.pumpAndSettle();

        // Sheet must not appear — session is no longer expired.
        expect(
          find.text(
            lookupAppLocalizations(const Locale('en')).profileSessionExpired,
          ),
          findsNothing,
        );
      });

      testWidgets(
        'defers nav to login-options until background upload finishes '
        'when refresh fails and upload is in progress',
        (tester) async {
          // Regression for #4626: tapping "Sign in" when an upload is active
          // must not navigate immediately. Navigation is deferred until the
          // BackgroundPublishBloc's hasUploadInProgress becomes false.
          final testProfile = createTestProfile(displayName: 'Test User');
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();

          // Simulate an in-flight upload followed by completion.
          final publishStreamController =
              StreamController<BackgroundPublishState>();
          addTearDown(publishStreamController.close);

          final mockPublishBloc = _MockBackgroundPublishBloc();
          // Upload is in progress initially.
          final inProgressState = BackgroundPublishState(
            uploads: [
              BackgroundUpload(
                draft: _FakeDraft(),
                result: null,
                progress: 0.5,
              ),
            ],
          );
          when(() => mockPublishBloc.state).thenReturn(inProgressState);
          whenListen(
            mockPublishBloc,
            publishStreamController.stream,
            initialState: inProgressState,
          );

          final authService = MockAuthService(
            hasExpiredOAuthSessionValue: true,
            // tryRefreshResult defaults to false — refresh will fail
          );

          // Use a mock GoRouter so go() calls are verifiable, not errors.
          final mockGoRouter = MockGoRouter();
          when(() => mockGoRouter.go(any())).thenReturn(null);
          final badgeRepository = _MockBadgeRepository();
          when(
            () => badgeRepository.watchAcceptedBadgesForProfile(
              any(),
              showing: any(named: 'showing'),
            ),
          ).thenAnswer((_) => Stream.value(const []));

          await tester.pumpWidget(
            MockGoRouterProvider(
              goRouter: mockGoRouter,
              child: ProviderScope(
                overrides: [
                  // Membership has separate account/lifecycle coverage.
                  supporterApiConfiguredProvider.overrideWithValue(false),
                  ...getStandardTestOverrides(
                    mockNostrService: mockNostrClient,
                    mockSharedPreferences: prefs,
                    mockNip05VerificationService:
                        createMockNip05VerificationService(),
                    mockFollowRepository: mockFollowRepository,
                  ),
                  fetchUserProfileProvider(
                    testUserHex,
                  ).overrideWith((ref) async => testProfile),
                  userProfileStatsReactiveProvider(
                    testUserHex,
                  ).overrideWith((ref) => const Stream.empty()),
                  authServiceProvider.overrideWithValue(authService),
                  badgeRepositoryProvider.overrideWithValue(badgeRepository),
                  currentAuthStateProvider.overrideWithValue(
                    AuthState.authenticated,
                  ),
                ],
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: BlocProvider<BackgroundPublishBloc>.value(
                    value: mockPublishBloc,
                    child: BlocProvider<MyProfileBloc>(
                      create: (_) {
                        final bloc = _MockMyProfileBloc();
                        when(
                          () => bloc.state,
                        ).thenReturn(MyProfileUpdated(profile: testProfile));
                        return bloc;
                      },
                      child: const Scaffold(
                        body: SingleChildScrollView(
                          child: ProfileHeaderWidget(
                            userIdHex: testUserHex,
                            isOwnProfile: true,
                            videoCount: 0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Session expired sheet should be visible.
          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.profileSessionExpired), findsWidgets);

          // Tap "Sign in" — triggers tryRefreshExpiredSession (returns false)
          // and the upload-in-progress guard should subscribe for deferred nav.
          await tester.tap(find.text(l10n.profileSignInButton).last);
          await tester.pumpAndSettle();

          // Navigation must NOT have fired yet — upload is still active.
          verifyNever(() => mockGoRouter.go(any()));

          // Simulate upload completing.
          publishStreamController.add(const BackgroundPublishState());
          await tester.pump();

          // Navigation must now have fired exactly once to login-options.
          verify(
            () => mockGoRouter.go(any(that: contains('login-options'))),
          ).called(1);
        },
      );

      testWidgets(
        'navigates immediately when upload finishes before stream listener '
        'attaches — regression for check/listen race',
        (tester) async {
          // Regression: the upload completes between the state read and the
          // stream.listen() call. With the old code (check-then-listen), no
          // further emission would arrive and navigation would be silently lost.
          // With the fix (listen-then-recheck), the recheck fires navigation.
          final testProfile = createTestProfile(displayName: 'Test User');
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();

          // Bloc already has no upload in progress — simulates upload having
          // finished just before _navigateToLoginOptionsAfterUpload attaches.
          final mockPublishBloc = _MockBackgroundPublishBloc();
          when(
            () => mockPublishBloc.state,
          ).thenReturn(const BackgroundPublishState());
          // Stream produces no further emissions — the critical race condition.
          whenListen(
            mockPublishBloc,
            const Stream<BackgroundPublishState>.empty(),
            initialState: const BackgroundPublishState(),
          );

          final authService = MockAuthService(
            hasExpiredOAuthSessionValue: true,
            // tryRefreshResult defaults to false — refresh will fail.
          );

          final mockGoRouter = MockGoRouter();
          when(() => mockGoRouter.go(any())).thenReturn(null);
          final badgeRepository = _MockBadgeRepository();
          when(
            () => badgeRepository.watchAcceptedBadgesForProfile(
              any(),
              showing: any(named: 'showing'),
            ),
          ).thenAnswer((_) => Stream.value(const []));

          await tester.pumpWidget(
            MockGoRouterProvider(
              goRouter: mockGoRouter,
              child: ProviderScope(
                overrides: [
                  // Membership has separate account/lifecycle coverage.
                  supporterApiConfiguredProvider.overrideWithValue(false),
                  ...getStandardTestOverrides(
                    mockNostrService: mockNostrClient,
                    mockSharedPreferences: prefs,
                    mockNip05VerificationService:
                        createMockNip05VerificationService(),
                    mockFollowRepository: mockFollowRepository,
                  ),
                  fetchUserProfileProvider(
                    testUserHex,
                  ).overrideWith((ref) async => testProfile),
                  userProfileStatsReactiveProvider(
                    testUserHex,
                  ).overrideWith((ref) => const Stream.empty()),
                  authServiceProvider.overrideWithValue(authService),
                  badgeRepositoryProvider.overrideWithValue(badgeRepository),
                  currentAuthStateProvider.overrideWithValue(
                    AuthState.authenticated,
                  ),
                ],
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: BlocProvider<BackgroundPublishBloc>.value(
                    value: mockPublishBloc,
                    child: BlocProvider<MyProfileBloc>(
                      create: (_) {
                        final bloc = _MockMyProfileBloc();
                        when(
                          () => bloc.state,
                        ).thenReturn(MyProfileUpdated(profile: testProfile));
                        return bloc;
                      },
                      child: const Scaffold(
                        body: SingleChildScrollView(
                          child: ProfileHeaderWidget(
                            userIdHex: testUserHex,
                            isOwnProfile: true,
                            videoCount: 0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.profileSessionExpired), findsWidgets);

          // Tap "Sign in" — triggers the deferred-nav helper.
          await tester.tap(find.text(l10n.profileSignInButton).last);
          await tester.pumpAndSettle();

          // Navigation must have fired immediately — re-check after subscribe
          // detected no upload in progress (no stream emission needed).
          verify(
            () => mockGoRouter.go(any(that: contains('login-options'))),
          ).called(1);
        },
      );

      testWidgets('"Maybe later" closes the sheet and persists the dismissal', (
        tester,
      ) async {
        // The ordinary, still-mounted path. Nothing asserted the outcome of
        // this tap before #7297 reworked the callback.
        final testProfile = createTestProfile(displayName: 'Test User');
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
            hasExpiredSession: true,
            sharedPreferences: prefs,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.byType(VineBottomSheetPrompt), findsOneWidget);

        await tester.tap(find.text(l10n.profileMaybeLaterLabel).last);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(prefs.getInt(_dismissedDivineLoginBannerKey), isNotNull);
        expect(find.byType(VineBottomSheetPrompt), findsNothing);
      });

      testWidgets('"Maybe later" closes the sheet when opened from a tab', (
        tester,
      ) async {
        // The sheet opens on the root navigator. Popping the header's nearest
        // navigator would pop the profile tab's page and leave the sheet up.
        final testProfile = createTestProfile(displayName: 'Test User');
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
            hasExpiredSession: true,
            sharedPreferences: prefs,
            inTabNavigator: true,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.byType(VineBottomSheetPrompt), findsOneWidget);

        await tester.tap(find.text(l10n.profileMaybeLaterLabel).last);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(VineBottomSheetPrompt), findsNothing);
        expect(find.byType(ProfileHeaderWidget), findsOneWidget);
      });

      testWidgets('dismisses via "Maybe later" after the header unmounts', (
        tester,
      ) async {
        // Regression for #7297: the sheet is a route, so it stays on screen
        // and tappable after the header unmounts (the profile shell route
        // collapses its content as soon as the URL moves on). The buttons
        // resolved `ref` at tap time, so the tap threw `Using "ref" when a
        // widget is about to or has been unmounted is unsafe` and the
        // dismissal was silently dropped.
        final testProfile = createTestProfile(displayName: 'Test User');
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
            hasExpiredSession: true,
            sharedPreferences: prefs,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.profileSessionExpired), findsWidgets);

        // Unmount the header, leaving the sheet route standing.
        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
            hasExpiredSession: true,
            sharedPreferences: prefs,
            renderHeader: false,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ProfileHeaderWidget), findsNothing);
        expect(find.byType(VineBottomSheetPrompt), findsOneWidget);

        await tester.tap(find.text(l10n.profileMaybeLaterLabel).last);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(prefs.getInt(_dismissedDivineLoginBannerKey), isNotNull);
        expect(find.byType(VineBottomSheetPrompt), findsNothing);
      });

      testWidgets('signs in from the sheet after the header unmounts', (
        tester,
      ) async {
        // Regression for #7297, primary action: the tap ran
        // `Navigator.of(context)` on the unmounted header's context. The sheet
        // must close and the refresh must run; navigation to login-options is
        // deliberately abandoned, because the deferred navigator is disposed
        // with the header and the user has already moved on to another screen.
        final testProfile = createTestProfile(displayName: 'Test User');
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final mockGoRouter = MockGoRouter();
        when(() => mockGoRouter.go(any())).thenReturn(null);
        final authService = MockAuthService(hasExpiredOAuthSessionValue: true);

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
            hasExpiredSession: true,
            sharedPreferences: prefs,
            goRouter: mockGoRouter,
            authService: authService,
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.profileSessionExpired), findsWidgets);

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            profile: testProfile,
            hasExpiredSession: true,
            sharedPreferences: prefs,
            goRouter: mockGoRouter,
            authService: authService,
            renderHeader: false,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ProfileHeaderWidget), findsNothing);
        expect(find.byType(VineBottomSheetPrompt), findsOneWidget);

        await tester.tap(find.text(l10n.profileSignInButton).last);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(VineBottomSheetPrompt), findsNothing);
        expect(authService.tryRefreshCallCount, 1);
        verifyNever(() => mockGoRouter.go(any()));
      });
    });

    group('MyProfile state fallbacks (own profile)', () {
      testWidgets('reads profile from MyProfileLoaded', (tester) async {
        final loadedProfile = createTestProfile(
          displayName: 'Loaded User',
          about: 'Bio from MyProfileLoaded',
        );

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            myProfileState: MyProfileLoaded(
              profile: loadedProfile,
              isFresh: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Loaded User'), findsOneWidget);
        expect(find.text('Bio from MyProfileLoaded'), findsOneWidget);
      });

      testWidgets('reads cached profile from MyProfileLoading', (tester) async {
        final cachedProfile = createTestProfile(
          displayName: 'Cached While Loading',
          about: 'Cached bio',
        );

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            myProfileState: MyProfileLoading(profile: cachedProfile),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cached While Loading'), findsOneWidget);
        expect(find.text('Cached bio'), findsOneWidget);
      });

      testWidgets(
        'falls back to widget.profile when MyProfile state has no profile',
        (tester) async {
          // Bug fix: previously only MyProfileUpdated was read; with
          // MyProfileLoading(profile: null) the header rendered an empty
          // shell even though the parent already had a cached profile.
          final fallbackProfile = createTestProfile(
            displayName: 'From Widget Param',
            about: 'Parent-supplied bio',
          );

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              suppliedProfile: fallbackProfile,
              myProfileState: const MyProfileLoading(),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('From Widget Param'), findsOneWidget);
          expect(find.text('Parent-supplied bio'), findsOneWidget);
        },
      );
    });

    group('Identity skeleton (#4163)', () {
      // Asserts the wiring contract from `_ProfileHeaderWidgetState.build`:
      // when the profile is still loading and there is no cached fallback,
      // the avatar + name/bio block is wrapped in an enabled Skeletonizer.
      // Static chrome (stats row, action buttons, people-list pill) sits
      // OUTSIDE the identity Skeletonizer so it stays both visible and
      // interactive during the loading window — pinned at the end of this
      // group.
      //
      // The header subtree always contains 2 Skeletonizers at runtime: the
      // identity one (over avatar + name/bio) and the stats one (inside
      // ProfileHeaderStatsRow, gated on profileStats == null). The identity
      // Skeletonizer is the first one encountered in widget order.

      Skeletonizer findIdentitySkeletonizer(WidgetTester tester) {
        final matches = tester
            .widgetList<Skeletonizer>(
              find.descendant(
                of: find.byType(ProfileHeaderWidget),
                matching: find.bySubtype<Skeletonizer>(),
              ),
            )
            .toList();
        expect(
          matches,
          isNotEmpty,
          reason: 'Expected at least one Skeletonizer in the header subtree',
        );
        return matches.first;
      }

      testWidgets(
        'own profile + MyProfileInitial → Skeletonizer.enabled = true',
        (tester) async {
          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              myProfileState: const MyProfileInitial(),
            ),
          );
          await tester.pump();

          expect(findIdentitySkeletonizer(tester).enabled, isTrue);
        },
      );

      testWidgets(
        'own profile with no MyProfileBloc ancestor → renders the identity '
        'skeleton instead of throwing (cold-start pre-scope window where '
        'profileRepository is not ready yet)',
        (tester) async {
          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              provideMyProfileBloc: false,
            ),
          );
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(findIdentitySkeletonizer(tester).enabled, isTrue);
        },
      );

      testWidgets('own profile + MyProfileLoading(profile: null) → '
          'Skeletonizer.enabled = true', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            myProfileState: const MyProfileLoading(),
          ),
        );
        await tester.pump();

        expect(findIdentitySkeletonizer(tester).enabled, isTrue);
      });

      testWidgets(
        'own profile + MyProfileLoading(profile: cached) → '
        'Skeletonizer.enabled = false (we have data to show, do not skeleton)',
        (tester) async {
          final cached = createTestProfile(displayName: 'Cached Display Name');

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              myProfileState: MyProfileLoading(profile: cached),
            ),
          );
          await tester.pump();

          expect(findIdentitySkeletonizer(tester).enabled, isFalse);
        },
      );

      testWidgets(
        'own profile + MyProfileError(notFound) → Skeletonizer.enabled = false '
        '(steady-state generated fallback path is preserved)',
        (tester) async {
          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              myProfileState: const MyProfileError(
                errorType: MyProfileErrorType.notFound,
              ),
            ),
          );
          await tester.pump();

          expect(findIdentitySkeletonizer(tester).enabled, isFalse);
        },
      );

      testWidgets(
        'own profile + MyProfileLoaded(profile) → Skeletonizer.enabled = false',
        (tester) async {
          final loaded = createTestProfile(displayName: 'Loaded Display Name');

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              myProfileState: MyProfileLoaded(profile: loaded, isFresh: true),
            ),
          );
          await tester.pump();

          expect(findIdentitySkeletonizer(tester).enabled, isFalse);
        },
      );

      testWidgets('other profile + suppliedProfile non-null → '
          'Skeletonizer.enabled = false (caller already has data)', (
        tester,
      ) async {
        final supplied = createTestProfile(displayName: 'Bob');

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: false,
            suppliedProfile: supplied,
          ),
        );
        await tester.pump();

        expect(findIdentitySkeletonizer(tester).enabled, isFalse);
      });

      testWidgets(
        'new profile settles out of identity skeleton immediately when '
        'fetchFreshProfile returns null without waiting for the 7s timeout',
        (tester) async {
          final profileReader = createMockProfileRepository();
          final fetchCompleter = Completer<UserProfile?>();
          final watchController = StreamController<UserProfile?>.broadcast();

          when(
            () => profileReader.getCachedProfile(pubkey: testUserHex),
          ).thenAnswer((_) async => null);
          when(
            () => profileReader.watchProfile(pubkey: testUserHex),
          ).thenAnswer((_) => watchController.stream);
          when(
            () => profileReader.fetchFreshProfile(pubkey: testUserHex),
          ).thenAnswer((_) => fetchCompleter.future);
          when(
            () => profileReader.isConfirmedMissing(testUserHex),
          ).thenReturn(true);

          final bloc =
              MyProfileBloc(
                  profileRepository: profileReader,
                  pubkey: testUserHex,
                )
                ..add(const MyProfileSubscriptionRequested())
                ..add(const MyProfileFetchRequested());

          try {
            await tester.pumpWidget(
              buildTestWidget(
                userIdHex: testUserHex,
                isOwnProfile: true,
                myProfileBloc: bloc,
              ),
            );
            await tester.pump();
            watchController.add(null);
            await tester.pump();

            // While the remote fetch is still in flight, the skeleton stays on.
            expect(findIdentitySkeletonizer(tester).enabled, isTrue);

            // As soon as fetchFreshProfile resolves to null, the skeleton drops
            // without advancing the 7-second fallback timer.
            fetchCompleter.complete(null);
            await tester.pump();
            await tester.pump();

            expect(findIdentitySkeletonizer(tester).enabled, isFalse);
          } finally {
            if (!fetchCompleter.isCompleted) fetchCompleter.complete(null);
            await tester.pumpWidget(const SizedBox.shrink());
            await watchController.close();
            await tester.pump();
            await tester.runAsync(bloc.close);
          }
        },
      );

      testWidgets(
        'skeleton dissolves to fallback after the 7s timeout — even when '
        'the parent still says loading',
        (tester) async {
          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              myProfileState: const MyProfileInitial(),
            ),
          );
          await tester.pump();

          // Before timeout — Skeletonizer is enabled.
          expect(findIdentitySkeletonizer(tester).enabled, isTrue);

          // Advance past the 7-second skeleton timeout (mirrors the
          // pattern used by ProfileHeaderStatsRow's existing test).
          await tester.pump(const Duration(seconds: 8));
          await tester.pumpAndSettle();

          // After timeout — Skeletonizer flips back to disabled even
          // though the bloc is still in an initial state. This is what
          // lets users who genuinely have no Kind 0 still see the
          // generated-name fallback rather than an infinite shimmer.
          expect(findIdentitySkeletonizer(tester).enabled, isFalse);
        },
      );

      testWidgets('stats row and action buttons sit outside the identity '
          'Skeletonizer so they stay tappable during the loading window', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            myProfileState: const MyProfileInitial(),
          ),
        );
        await tester.pump();

        // The identity Skeletonizer is the first descendant of the
        // header. Anything that should stay interactive during the
        // loading window must NOT be a descendant of it.
        final identitySkeletonizer = find
            .descendant(
              of: find.byType(ProfileHeaderWidget),
              matching: find.bySubtype<Skeletonizer>(),
            )
            .first;

        expect(
          find.descendant(
            of: identitySkeletonizer,
            matching: find.byType(ProfileActionButtons),
          ),
          findsNothing,
          reason:
              'ProfileActionButtons (Library/edit/share) must live outside '
              'the identity Skeletonizer so the buttons remain tappable '
              'during the loading window (#4183 review).',
        );

        // The stat columns ProfileHeaderStatsRow renders stand in for it:
        // their location relative to the identity skeleton is what matters.
        expect(
          find.descendant(
            of: identitySkeletonizer,
            matching: find.byType(ProfileStatColumn),
          ),
          findsNothing,
          reason:
              'Stats columns must live outside the identity Skeletonizer '
              'so the followers/following/likes/loops counts remain '
              'tappable during the loading window (#4183 review).',
        );
      });

      testWidgets('avatar is swapped for a flat bone while the identity '
          'skeleton is enabled', (tester) async {
        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            myProfileState: const MyProfileInitial(),
          ),
        );
        await tester.pump();

        expect(findIdentitySkeletonizer(tester).enabled, isTrue);
        expect(
          find.byType(UserAvatar),
          findsNothing,
          reason:
              'Skeletonizer keeps the decoration of containers that have '
              'children, so leaving the real UserAvatar in the tree shimmers '
              'its generated placeholder art (gradient tile + person '
              'silhouette) instead of a plain bone.',
        );
        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
      });

      testWidgets('avatar comes back once the identity skeleton is disabled', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: true,
            myProfileState: MyProfileLoaded(
              profile: createTestProfile(displayName: 'Loaded'),
              isFresh: true,
            ),
          ),
        );
        await tester.pump();

        expect(findIdentitySkeletonizer(tester).enabled, isFalse);
        expect(find.byType(UserAvatar), findsOneWidget);
      });

      testWidgets(
        'never mounts two avatar Heroes while the skeleton cross-fades out',
        (tester) async {
          // The hint carries the avatar URL through the loading window (the
          // feed → profile path), so the Hero is already mounted while the
          // skeleton is on. Without it there is no Hero to double.
          const avatarUrl = 'https://example.com/avatar.png';

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              avatarUrlHint: avatarUrl,
              myProfileState: const MyProfileInitial(),
            ),
          );
          await tester.pump();
          expect(findIdentitySkeletonizer(tester).enabled, isTrue);

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              avatarUrlHint: avatarUrl,
              myProfileState: MyProfileLoaded(
                profile: createTestProfile(
                  displayName: 'Loaded',
                  picture: avatarUrl,
                ),
                isFresh: true,
              ),
            ),
          );

          // enableSwitchAnimation keeps both halves of the AnimatedSwitcher
          // mounted for the length of the cross-fade. Selecting the bone off
          // Skeletonizer's own scope (as Skeleton.replace does) rebuilds the
          // outgoing half into the real avatar too, and two Heroes sharing a
          // tag in one subtree trip Hero's duplicate-tag assert on the next
          // route push.
          final heroFinder = find.byWidgetPredicate(
            (widget) =>
                widget is Hero &&
                widget.tag == 'profile_avatar_hero_$testUserHex',
          );
          for (final step in const [
            Duration.zero,
            Duration(milliseconds: 50),
            Duration(milliseconds: 100),
            Duration(milliseconds: 100),
            Duration(milliseconds: 200),
          ]) {
            await tester.pump(step);
            expect(
              heroFinder.evaluate().length,
              lessThanOrEqualTo(1),
              reason:
                  'Two avatar Heroes sharing '
                  'profile_avatar_hero_$testUserHex were mounted at once '
                  'during the skeleton cross-fade.',
            );
          }

          expect(heroFinder, findsOneWidget);
        },
      );
    });
    group('verified account chips (#6154)', () {
      // A profile whose verifier-confirmed claim is carried on the bloc state
      // must render its chip. Web renders the same claim; mobile shows nothing,
      // which is what this issue reports.
      testWidgets("renders a chip for another profile's verified claim", (
        tester,
      ) async {
        final testProfile = createTestProfile(displayName: 'Linked User');

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: false,
            suppliedProfile: testProfile,
            otherProfileState: OtherProfileLoaded(
              profile: testProfile,
              isFresh: true,
              verifiedClaims: const [
                IdentityClaim(
                  pubkey: testUserHex,
                  platform: 'twitter',
                  identity: 'linked_user',
                  proof: '123',
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VerifiedAccountsRow), findsOneWidget);
        expect(find.text(enL10n.profileLinkedAccountsHeading), findsOneWidget);
        expect(find.text('linked_user'), findsOneWidget);
        expect(find.byType(ConfirmedProfileCheckmark), findsNothing);
      });

      // The read path swallows a missing OtherProfileBloc and returns an empty
      // claim list, so the chips vanish with no error and no log. Pin that so
      // the silent branch is at least visible in the suite.
      testWidgets('renders no chip when OtherProfileBloc is absent', (
        tester,
      ) async {
        final testProfile = createTestProfile(displayName: 'Linked User');

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: false,
            suppliedProfile: testProfile,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VerifiedAccountsRow), findsNothing);
      });
    });

    group('on-profile confirmation treatment (#9298)', () {
      late Duration visibilityInterval;

      setUp(() {
        visibilityInterval =
            VisibilityDetectorController.instance.updateInterval;
        VisibilityDetectorController.instance.updateInterval = Duration.zero;
      });

      tearDown(() {
        VisibilityDetectorController.instance.updateInterval =
            visibilityInterval;
      });

      const sampleClaims = [
        IdentityClaim(
          pubkey: testUserHex,
          platform: 'github',
          identity: 'octocat',
          proof: 'gist123',
        ),
        IdentityClaim(
          pubkey: testUserHex,
          platform: 'bluesky',
          identity: 'example.bsky.social',
          proof: 'oauth',
        ),
      ];

      SupporterApiClient mockPublicSupporterClient({
        required bool isPublicSupporter,
      }) {
        final client = _MockSupporterApiClient();
        when(
          () => client.fetchPublicRecognition(any()),
        ).thenAnswer((_) async => isPublicSupporter);
        return client;
      }

      Future<SupporterRepository> cachedActiveSupporterRepository({
        required bool haloVisible,
      }) async {
        final prefs = await SharedPreferences.getInstance();
        const key = 'divine_supporter_entitlement:$testUserHex';
        final previous = prefs.getString(key);
        addTearDown(() async {
          if (previous == null) {
            await prefs.remove(key);
          } else {
            await prefs.setString(key, previous);
          }
        });
        await prefs.setString(
          key,
          jsonEncode({
            ...SupporterEntitlement(
              productId: 'divine.supporter.monthly',
              source: EntitlementSource.server,
              expirationDate: DateTime.utc(2099),
            ).toJson(),
            'status': SupporterServerStatus.active.name,
            'recognition': {'haloVisible': haloVisible},
          }),
        );
        final repository = SupporterRepository(
          pubkey: testUserHex,
          validator: StubEntitlementValidator(),
          prefs: prefs,
        );
        addTearDown(repository.dispose);
        return repository;
      }

      testWidgets(
        'shows clickable Confirmed checkmark and opens sheet on own profile '
        'with standalone Divine Confirmation and verified links',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'Confirmed User');

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: testProfile,
              myProfileState: MyProfileLoaded(
                profile: testProfile,
                isFresh: true,
                verifiedClaims: sampleClaims,
              ),
              ownConfirmationAccess: ConfirmationAccess.has,
              disableAnimations: true,
            ),
          );
          await tester.pumpAndSettle();

          // Distinct from team checkmark and Supporter halo.
          expect(find.byType(ConfirmedProfileCheckmark), findsOneWidget);
          expect(find.byType(SpecialProfileCheckmark), findsNothing);
          expect(find.byType(SupporterHaloWings), findsNothing);
          expect(
            find.text(enL10n.profileLinkedAccountsHeading),
            findsOneWidget,
          );

          final button = findByTooltip(enL10n.profileConfirmedBadgeTitle);
          expect(button, findsOneWidget);
          expect(tester.getSize(button), const Size.square(40));

          await tester.tap(button);
          await tester.pumpAndSettle();

          expect(find.byType(ProfileConfirmationSheetContent), findsOneWidget);
          expect(find.text(enL10n.profileConfirmedBadgeTitle), findsOneWidget);
          expect(
            find.text(enL10n.profileConfirmedSheetSubtitle),
            findsOneWidget,
          );
          expect(find.text('GitHub'), findsOneWidget);
          expect(find.text('Bluesky'), findsOneWidget);
          expect(
            find.text(enL10n.profileConfirmedAccountControlDisclaimer),
            findsOneWidget,
          );

          await tester.tap(find.text(enL10n.commonClose));
          await tester.pumpAndSettle();
          expect(find.byType(ProfileConfirmationSheetContent), findsNothing);
        },
      );

      testWidgets(
        'activates Confirmed checkmark on own profile for an active Supporter '
        'even when public halo is off and verifier access is unknown',
        (tester) async {
          final testProfile = createTestProfile(
            displayName: 'Private Supporter',
          );
          final repository = await cachedActiveSupporterRepository(
            haloVisible: false,
          );

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: testProfile,
              myProfileState: MyProfileLoaded(
                profile: testProfile,
                isFresh: true,
                verifiedClaims: sampleClaims,
              ),
              supporterClient: mockPublicSupporterClient(
                isPublicSupporter: false,
              ),
              supporterRepository: repository,
              ownConfirmationAccess: ConfirmationAccess.unknown,
              disableAnimations: true,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(ConfirmedProfileCheckmark), findsOneWidget);
          expect(find.byType(SupporterHaloWings), findsNothing);
        },
      );

      testWidgets(
        'shows clickable Confirmed checkmark on another profile when active '
        'public Supporter has verified external links',
        (tester) async {
          final testProfile = createTestProfile(
            displayName: 'Confirmed Creator',
          );

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: false,
              suppliedProfile: testProfile,
              otherProfileState: OtherProfileLoaded(
                profile: testProfile,
                isFresh: true,
                verifiedClaims: sampleClaims,
              ),
              supporterClient: mockPublicSupporterClient(
                isPublicSupporter: true,
              ),
              disableAnimations: true,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(ConfirmedProfileCheckmark), findsOneWidget);
          expect(find.byType(SupporterHaloWings), findsOneWidget);
          expect(
            find.text(enL10n.profileLinkedAccountsHeading),
            findsOneWidget,
          );

          await tester.tap(findByTooltip(enL10n.profileConfirmedBadgeTitle));
          await tester.pumpAndSettle();

          expect(find.byType(ProfileConfirmationSheetContent), findsOneWidget);
          expect(
            find.text(enL10n.profileConfirmedAccountControlDisclaimer),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'hides Confirmed checkmark and keeps Linked accounts on own profile '
        'when Confirmation access is absent or lapsed',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'Free Link User');
          final repository = await cachedActiveSupporterRepository(
            haloVisible: false,
          );

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: testProfile,
              myProfileState: MyProfileLoaded(
                profile: testProfile,
                isFresh: true,
                verifiedClaims: sampleClaims,
                isConfirmed: true,
              ),
              supporterClient: mockPublicSupporterClient(
                isPublicSupporter: false,
              ),
              supporterRepository: repository,
              // A signed denial wins over both the verifier and local cache.
              ownConfirmationAccess: ConfirmationAccess.hasNot,
              disableAnimations: true,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(ConfirmedProfileCheckmark), findsNothing);
          expect(find.byType(VerifiedAccountsRow), findsOneWidget);
          expect(
            find.text(enL10n.profileLinkedAccountsHeading),
            findsOneWidget,
          );
          expect(find.text('octocat'), findsOneWidget);
        },
      );

      testWidgets(
        'requires at least one verified external link before showing the '
        'Confirmed checkmark on own or other profiles',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'No Links User');

          // Own profile with active Confirmation but zero verified links.
          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: testProfile,
              myProfileState: MyProfileLoaded(
                profile: testProfile,
                isFresh: true,
              ),
              ownConfirmationAccess: ConfirmationAccess.has,
              disableAnimations: true,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(ConfirmedProfileCheckmark), findsNothing);
          expect(find.byType(VerifiedAccountsRow), findsNothing);

          // Other profile with active public Supporter but zero verified links.
          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: false,
              suppliedProfile: testProfile,
              otherProfileState: OtherProfileLoaded(
                profile: testProfile,
                isFresh: true,
              ),
              supporterClient: mockPublicSupporterClient(
                isPublicSupporter: true,
              ),
              disableAnimations: true,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(ConfirmedProfileCheckmark), findsNothing);
          expect(find.byType(VerifiedAccountsRow), findsNothing);
        },
      );

      testWidgets(
        'hides Confirmed checkmark and Linked accounts on vanished accounts',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'Vanished User');

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: testProfile,
              myProfileState: MyProfileLoaded(
                profile: testProfile,
                isFresh: true,
                verifiedClaims: sampleClaims,
              ),
              ownConfirmationAccess: ConfirmationAccess.has,
              isVanished: true,
              disableAnimations: true,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(ConfirmedProfileCheckmark), findsNothing);
          expect(find.byType(VerifiedAccountsRow), findsNothing);
        },
      );

      testWidgets(
        'refreshes confirmation access past a cached hasNot and shows '
        'Confirmed checkmark when own account becomes a Supporter',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'New Supporter');
          final prefs = await SharedPreferences.getInstance();
          // Clear any cached supporter entitlement left under testUserHex by an
          // earlier test in randomized order, and restore it on teardown.
          const key = 'divine_supporter_entitlement:$testUserHex';
          final previous = prefs.getString(key);
          await prefs.remove(key);
          addTearDown(() async {
            if (previous == null) {
              await prefs.remove(key);
            } else {
              await prefs.setString(key, previous);
            }
          });
          final apiClient = _MockSupporterApiClient();
          when(
            () => apiClient.fetchPublicRecognition(any()),
          ).thenAnswer((_) async => false);
          when(
            () =>
                apiClient.fetchMe(expectedPubkey: any(named: 'expectedPubkey')),
          ).thenAnswer(
            (_) async => SupporterAccountSnapshot(
              status: SupporterServerStatus.active,
              entitlement: SupporterEntitlement(
                productId: 'divine.supporter.monthly',
                source: EntitlementSource.server,
                expirationDate: DateTime.utc(2099),
              ),
            ),
          );
          final repository = SupporterRepository(
            pubkey: testUserHex,
            apiClient: apiClient,
            validator: StubEntitlementValidator(),
            prefs: prefs,
          );
          addTearDown(repository.dispose);

          // Simulates IdentityClaimsRepository's 60-second hasNot cache:
          // passive reads keep returning hasNot until refresh: true runs.
          var cachedAccess = ConfirmationAccess.hasNot;
          var refreshCalls = 0;
          Future<ConfirmationAccess> reader({bool refresh = false}) async {
            if (refresh) {
              refreshCalls++;
              cachedAccess = ConfirmationAccess.has;
            }
            return cachedAccess;
          }

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: testProfile,
              myProfileState: MyProfileLoaded(
                profile: testProfile,
                isFresh: true,
                verifiedClaims: sampleClaims,
              ),
              supporterClient: apiClient,
              supporterRepository: repository,
              ownConfirmationAccessReader: reader,
              disableAnimations: true,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(ConfirmedProfileCheckmark), findsNothing);
          expect(refreshCalls, isZero);

          // Supporter membership becomes active while the header is mounted.
          await repository.refreshFromServer();
          await tester.pumpAndSettle();

          expect(refreshCalls, greaterThanOrEqualTo(1));
          expect(find.byType(ConfirmedProfileCheckmark), findsOneWidget);
        },
      );

      testWidgets(
        'falls back to PublicSupporterCubit on own profile when local '
        'supporter status is inactive and verifier access is unknown',
        (tester) async {
          final testProfile = createTestProfile(
            displayName: 'Public Supporter Owner',
          );

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: true,
              profile: testProfile,
              myProfileState: MyProfileLoaded(
                profile: testProfile,
                isFresh: true,
                verifiedClaims: sampleClaims,
              ),
              supporterClient: mockPublicSupporterClient(
                isPublicSupporter: true,
              ),
              ownConfirmationAccess: ConfirmationAccess.unknown,
              disableAnimations: true,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(ConfirmedProfileCheckmark), findsOneWidget);
          expect(find.byType(SupporterHaloWings), findsOneWidget);
        },
      );

      testWidgets(
        'leaves NIP-05 handle resolution unmarked without a Confirmed checkmark',
        (tester) async {
          final testProfile = createTestProfile(
            displayName: 'NIP-05 User',
            nip05: '_@example.divine.video',
          );

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: false,
              suppliedProfile: testProfile,
              disableAnimations: true,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(ProfileUniqueIdentifier), findsOneWidget);
          expect(find.byType(ConfirmedProfileCheckmark), findsNothing);
          expect(find.byType(SpecialProfileCheckmark), findsNothing);
        },
      );
    });
    group('Divine Confirmed profile checkmark (#8278, #9298)', () {
      const claim = IdentityClaim(
        pubkey: testUserHex,
        platform: 'github',
        identity: 'octocat',
        proof: 'gist123',
      );

      for (final (flagOn, canBuy) in [
        (true, false),
        (false, true),
        (true, true),
      ]) {
        testWidgets(
          'purchase action with flag $flagOn and store billing $canBuy',
          (tester) async {
            final router = MockGoRouter();
            when(() => router.push<Object?>(any()))
                .thenAnswer((_) async => null);
            final testProfile = createTestProfile(
              displayName: 'Confirmed User',
            );
            await tester.pumpWidget(
              buildTestWidget(
                userIdHex: testUserHex,
                isOwnProfile: false,
                suppliedProfile: testProfile,
                goRouter: router,
                confirmationSignIn: flagOn,
                canBuyConfirmation: canBuy,
                otherProfileState: OtherProfileLoaded(
                  profile: testProfile,
                  isFresh: true,
                  verifiedClaims: const [claim],
                  isConfirmed: true,
                ),
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.byType(ConfirmedProfileCheckmark));
            await tester.pumpAndSettle();
            final purchase = find.text(enL10n.verifyGetConfirmation);
            if (!flagOn || !canBuy) {
              expect(purchase, findsNothing);
              return;
            }
            await tester.tap(purchase);
            await tester.pumpAndSettle();
            verify(
              () => router.push<Object?>(
                const VerifyConfirmationRouteData().location,
              ),
            ).called(1);
          },
        );
      }

      testWidgets(
        'shows clickable checkmark beside display name when confirmed with '
        'verified claims and opens confirmation sheet on tap',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'Confirmed User');
          final l10n = AppLocalizationsEn();

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: false,
              suppliedProfile: testProfile,
              otherProfileState: OtherProfileLoaded(
                profile: testProfile,
                isFresh: true,
                verifiedClaims: const [claim],
                isConfirmed: true,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final checkmark = find.byType(ConfirmedProfileCheckmark);
          expect(checkmark, findsOneWidget);
          expect(find.byType(VerifiedAccountsRow), findsOneWidget);

          await tester.tap(checkmark);
          await tester.pumpAndSettle();

          expect(find.text(l10n.profileConfirmedBadgeTitle), findsOneWidget);
          expect(
            find.text(l10n.profileConfirmedAccountControlDisclaimer),
            findsOneWidget,
          );
          expect(find.text('GitHub'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(ProfileConfirmationSheetContent),
              matching: find.text('octocat'),
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'hides checkmark for unpaid verified links while keeping plain '
        'linked account chips visible',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'Free Link User');

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: false,
              suppliedProfile: testProfile,
              otherProfileState: OtherProfileLoaded(
                profile: testProfile,
                isFresh: true,
                verifiedClaims: const [claim],
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(ConfirmedProfileCheckmark), findsNothing);
          expect(find.byType(VerifiedAccountsRow), findsOneWidget);
        },
      );

      testWidgets(
        'hides checkmark when confirmed is true without any verified claims',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'No Links User');

          await tester.pumpWidget(
            buildTestWidget(
              userIdHex: testUserHex,
              isOwnProfile: false,
              suppliedProfile: testProfile,
              otherProfileState: OtherProfileLoaded(
                profile: testProfile,
                isFresh: true,
                isConfirmed: true,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(ConfirmedProfileCheckmark), findsNothing);
        },
      );

      testWidgets('hides checkmark when profile is vanished', (tester) async {
        final vanishedProfile = createTestProfile(displayName: 'Vanished User');

        await tester.pumpWidget(
          buildTestWidget(
            userIdHex: testUserHex,
            isOwnProfile: false,
            suppliedProfile: vanishedProfile,
            isVanished: true,
            otherProfileState: OtherProfileLoaded(
              profile: vanishedProfile,
              isFresh: true,
              verifiedClaims: const [claim],
              isConfirmed: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ConfirmedProfileCheckmark), findsNothing);
      });
    });
  });
}
