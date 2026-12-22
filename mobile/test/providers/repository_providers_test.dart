// ABOUTME: Tests for the repository Riverpod providers.
// ABOUTME: Pins the vanish-source priming that keeps #8208 from regressing
// ABOUTME: and the contact-list flush when relays come back (#8331), and
// ABOUTME: that a disposed container's curated-list sync stays quiet (#10288),
// ABOUTME: and that a series append drops the repository's cached series,
// ABOUTME: and that an event's guest list hides who the viewer cannot see.

import 'dart:async';
import 'dart:convert';

import 'package:comments_repository/comments_repository.dart'
    show BlockedCommentFilter, Comment;
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart'
    show ContentPolicyEngine, ContentPolicyState;
import 'package:curated_list_repository/curated_list_repository.dart'
    show CuratedListRepository;
import 'package:db_client/db_client.dart' hide Filter;
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart' show getPublicKey;
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nip02/contact_list.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/relay_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/repositories/remix_consent_repository.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/personal_event_cache_service.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:rsvp_repository/rsvp_repository.dart' show RsvpRepository;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_responses_repository/video_responses_repository.dart'
    show RepliesCuration;
import 'package:videos_repository/videos_repository.dart' show VideosRepository;

import '../helpers/committed_list_account.dart';
import '../helpers/curated_list_publish_stubs.dart';

import '../helpers/stub_blocklist_mute_subscription.dart';
import '../helpers/synced_viewer.dart';
import '../helpers/test_pubkeys.dart';

class _MockMyFollowersDao extends Mock implements MyFollowersDao {}

class _MockConnectionStatus extends Mock implements ConnectionStatusService {}

class _MockPersonalEventCache extends Mock
    implements PersonalEventCacheService {}

class _MockEnvironmentConfig extends Mock implements EnvironmentConfig {}

class _TestEnvironment extends CurrentEnvironmentNotifier {
  _TestEnvironment(this.config);
  final EnvironmentConfig config;
  @override
  EnvironmentConfig build() => config;
}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockAuthService extends Mock implements AuthService {}

class _MockAppDatabase extends Mock implements AppDatabase {}

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockUserProfilesDao extends Mock implements UserProfilesDao {}

class _MockProfileStatsDao extends Mock implements ProfileStatsDao {}

class _MockPendingProfileSavesDao extends Mock
    implements PendingProfileSavesDao {}

class _MockIdentityEventsDao extends Mock implements IdentityEventsDao {}

class _MockVanishedProfilesDao extends Mock implements VanishedProfilesDao {}

class _MockProfileReader extends Mock implements ProfileReader {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _Counter extends Notifier<int> {
  @override
  int build() => 0;

  void increment() => state++;
}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _MockModerationLabelService extends Mock
    implements ModerationLabelService {}

class _TestNostrSession extends NostrSession {
  _TestNostrSession(this._readiness);

  final NostrSessionReadiness _readiness;

  @override
  NostrSessionReadiness build() => _readiness;
}

void main() {
  const pubkey =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

  group(isOwnBlockOnOwnVideo, () {
    const owner =
        '0edc2f474484769bc9bf6d471d180e4e280b0bcd719b6da791001beb730cff1b';
    const blocked =
        'b2c3d4e5f6789012345678901234567890abcdef1234567890123456789012a1';
    const stranger =
        'c3d4e5f6789012345678901234567890abcdef1234567890123456789012ab12';
    late ContentBlocklistRepository blocklistRepository;

    setUpAll(() => registerFallbackValue(<Filter>[]));

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      blocklistRepository = ContentBlocklistRepository(
        prefs: await SharedPreferences.getInstance(),
      );
      addTearDown(blocklistRepository.dispose);
      final client = _MockNostrClient();
      when(() => client.publicKey).thenReturn(owner);
      stubBlocklistMuteSubscription(client);
      when(
        () => client.subscribe(any()),
      ).thenAnswer((_) => const Stream<Event>.empty());
      await blocklistRepository.syncMuteListsInBackground(client, owner);
      await blocklistRepository.blockUser(blocked, ourPubkey: owner);
    });

    bool check({
      String authorPubkey = blocked,
      String? rootAuthorPubkey = owner,
      String viewerPubkey = owner,
    }) => isOwnBlockOnOwnVideo(
      authorPubkey: authorPubkey,
      rootAuthorPubkey: rootAuthorPubkey,
      viewerPubkey: viewerPubkey,
      blocklistRepository: blocklistRepository,
    );

    test("keeps a blocked author's comment on the viewer's own video", () {
      expect(check(), isTrue);
    });

    test("drops it on someone else's video", () {
      expect(check(rootAuthorPubkey: stranger), isFalse);
    });

    test('drops it when no coordinate names the owner', () {
      expect(check(rootAuthorPubkey: null), isFalse);
    });

    test('drops it while signed out', () {
      expect(check(viewerPubkey: '', rootAuthorPubkey: ''), isFalse);
    });

    test('ignores authors the owner did not block', () {
      expect(check(authorPubkey: stranger), isFalse);
    });

    group(commentBlockFilter, () {
      late BlockedCommentFilter filter;

      setUp(() {
        filter = commentBlockFilter(
          viewerPubkey: () => owner,
          blocklistRepository: blocklistRepository,
          engine: ContentPolicyEngine.defaultRules(),
        );
      });

      test("keeps a blocked author's comment on the owner's own video", () {
        expect(filter(blocked, rootAuthorPubkey: owner), isFalse);
      });

      test("drops a blocked author's comment on someone else's video", () {
        expect(filter(blocked, rootAuthorPubkey: stranger), isTrue);
      });

      test('keeps the comments of authors nobody blocked', () {
        expect(filter(stranger, rootAuthorPubkey: owner), isFalse);
      });

      test("drops a blocked author's comment while no viewer is signed in", () {
        final signedOut = commentBlockFilter(
          viewerPubkey: () => null,
          blocklistRepository: blocklistRepository,
          engine: ContentPolicyEngine.defaultRules(),
        );

        expect(signedOut(blocked, rootAuthorPubkey: owner), isTrue);
      });
    });
  });

  group('owner comment policy', () {
    test('preserves independent account policy while reviewing own blocks', () {
      final owner = 'a' * 64;
      final author = 'b' * 64;
      final blocks = _MockBlocklistRepository();
      when(() => blocks.blockedPubkeysForAccount(owner)).thenReturn({author});
      when(() => blocks.currentState).thenReturn(
        ContentPolicyState(
          currentUserPubkey: owner,
          mutedPubkeys: {author},
          blockedPubkeys: {author},
          pubkeysBlockingUs: {author},
          pubkeysMutingUs: const {},
        ),
      );
      final filter = commentBlockFilter(
        viewerPubkey: () => owner,
        blocklistRepository: blocks,
        engine: ContentPolicyEngine.defaultRules(),
      );
      expect(filter(author, rootAuthorPubkey: owner), isTrue);
    });
  });

  group('categoriesRepositoryProvider', () {
    // A labeler's answer, by the id of the video it names.
    ModerationLabelService labelerNaming(Map<String, String> labels) {
      final service = _MockModerationLabelService();
      when(() => service.getContentWarnings(any())).thenAnswer((i) {
        final id = i.positionalArguments.single as String;
        return [
          if (labels[id] case final value?)
            ModerationLabel(
              labelValue: value,
              labelerPubkey: syntheticTestPubkey,
              targetEventId: id,
            ),
        ];
      });
      when(
        () => service.getContentWarningsByAddressableId(any()),
      ).thenReturn([]);
      when(() => service.getContentWarningsByHash(any())).thenReturn([]);
      when(() => service.getLabelsForPubkey(any())).thenReturn([]);
      return service;
    }

    Future<ContentFilterService> unverifiedFilters() async {
      SharedPreferences.setMockInitialValues({});
      final age = AgeVerificationService(
        hasProtectedMinorClearance: () => true,
        preferences: await SharedPreferences.getInstance(),
        currentPubkeyHex: () => pubkey,
      );
      await age.initialize();
      final filters = ContentFilterService(ageVerificationService: age);
      addTearDown(filters.dispose);
      await filters.initialize();
      return filters;
    }

    // The server answers with one video the creator labeled, nudity unless
    // told otherwise, and one unlabeled.
    Future<List<VideoEvent>> Function() categoryReader(
      ContentFilterService filters, {
      List<String> creatorLabels = const ['nudity'],
      String author = syntheticTestPubkey,
      ModerationLabelService Function(Ref ref)? labelService,
      void Function(ProviderContainer container)? onContainer,
    }) {
      VideoStats stats(String id, {List<String> labels = const []}) =>
          VideoStats(
            id: id,
            pubkey: author,
            createdAt: DateTime(2026),
            kind: 34236,
            dTag: id,
            title: id,
            thumbnail: 'https://cdn.divine.video/$id.jpg',
            videoUrl: 'https://cdn.divine.video/$id.mp4',
            reactions: 0,
            comments: 0,
            reposts: 0,
            engagementScore: 0,
            contentWarningLabels: labels,
          );
      final api = _MockFunnelcakeApiClient();
      when(
        () => api.getVideosByCategory(
          category: 'music',
          before: any(named: 'before'),
          sort: any(named: 'sort'),
          platform: any(named: 'platform'),
        ),
      ).thenAnswer(
        (_) async => [
          stats('labeled', labels: creatorLabels),
          stats('plain'),
        ],
      );
      final blocks = _MockBlocklistRepository();
      when(() => blocks.currentState).thenReturn(
        const ContentPolicyState(
          currentUserPubkey: pubkey,
          mutedPubkeys: {},
          blockedPubkeys: {},
          pubkeysBlockingUs: {},
          pubkeysMutingUs: {},
        ),
      );
      final container = ProviderContainer(
        overrides: [
          funnelcakeApiClientProvider.overrideWithValue(api),
          contentFilterServiceProvider.overrideWithValue(filters),
          moderationLabelServiceProvider.overrideWith(
            labelService ?? (_) => labelerNaming(const {}),
          ),
          contentBlocklistRepositoryProvider.overrideWithValue(blocks),
          contentPolicyEngineProvider.overrideWithValue(
            ContentPolicyEngine.defaultRules(),
          ),
          nostrSessionProvider.overrideWith(
            () => _TestNostrSession(
              const NostrSessionReadiness.identityKnown(pubkey: pubkey),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      onContainer?.call(container);
      final repository = container.read(categoriesRepositoryProvider);
      return () async =>
          (await repository.getVideosForCategory(category: 'music')).videos;
    }

    void expectLabeledWithWarning(List<VideoEvent> videos) {
      expect(videos.map((video) => video.id), ['labeled', 'plain']);
      expect(videos.first.warnLabels, ['nudity']);
    }

    test('leaves out a labeled video until an adult opts in', () async {
      SharedPreferences.setMockInitialValues({});
      final age = AgeVerificationService(
        hasProtectedMinorClearance: () => true,
        preferences: await SharedPreferences.getInstance(),
        currentPubkeyHex: () => pubkey,
      );
      await age.initialize();
      final filters = ContentFilterService(ageVerificationService: age);
      addTearDown(filters.dispose);
      await filters.initialize();
      final read = categoryReader(filters);

      expect((await read()).map((video) => video.id), ['plain']);

      expect(await age.setAdultContentVerified(true), isTrue);
      await filters.setPreference(
        ContentLabel.nudity,
        ContentFilterPreference.warn,
      );
      expectLabeledWithWarning(await read());
    });

    test('leaves out a video only a labeler labeled', () async {
      final read = categoryReader(
        await unverifiedFilters(),
        creatorLabels: const [],
        labelService: (_) => labelerNaming(const {'plain': 'nudity'}),
      );

      expect((await read()).map((video) => video.id), ['labeled']);
    });

    test('keeps a video the viewer made and labeled, with a '
        'warning', () async {
      final filters = await unverifiedFilters();
      Future<List<VideoEvent>> readFrom(String author) => categoryReader(
        filters,
        creatorLabels: const ['alcohol'],
        author: author,
      )();

      expect((await readFrom(syntheticTestPubkey)).map((v) => v.id), [
        'plain',
      ]);
      final own = await readFrom(pubkey);
      expect(own.map((video) => video.id), ['labeled', 'plain']);
      expect(own.first.warnLabels, ['alcohol']);
    });

    test('follows a replaced label service without losing its '
        'cache', () async {
      late Ref labelRef;
      var labels = const <String, String>{};
      final read = categoryReader(
        await unverifiedFilters(),
        creatorLabels: const [],
        labelService: (ref) {
          labelRef = ref;
          return labelerNaming(labels);
        },
      );
      expect((await read()).map((video) => video.id), ['labeled', 'plain']);

      // A new Nostr client replaces the service while a gallery that read the
      // repository once stays open.
      labels = const {'plain': 'nudity'};
      labelRef.invalidateSelf();

      expect((await read()).map((video) => video.id), ['labeled']);
    });

    test('keeps filtering for a gallery that outlives a replaced '
        'repository', () async {
      late ProviderContainer container;
      final read = categoryReader(
        await unverifiedFilters(),
        creatorLabels: const [],
        labelService: (_) => labelerNaming(const {'plain': 'nudity'}),
        onContainer: (value) => container = value,
      );

      // A new environment or blocklist replaces the repository while a gallery
      // still reads the one it started with.
      container.invalidate(categoriesRepositoryProvider);
      container.read(categoriesRepositoryProvider);

      expect((await read()).map((video) => video.id), ['labeled']);
    });

    test('follows the choice an adult made on the website on Apple '
        'platforms', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final viewer = await createSyncedViewer(pubkey: pubkey);
      final read = categoryReader(viewer.filters);

      expect((await read()).map((video) => video.id), ['plain']);

      await viewer.receive({
        'adult_content_verified': true,
        'content_filter/nudity': 'warn',
      });
      expectLabeledWithWarning(await read());
    });

    test('leaves out a labeled video for a protected minor whatever the '
        'account says', () async {
      final viewer = await createSyncedViewer(
        pubkey: pubkey,
        protectedMinor: true,
      );
      await viewer.receive({
        'adult_content_verified': true,
        'content_filter/nudity': 'show',
      });

      expect(
        (await categoryReader(viewer.filters)()).map((video) => video.id),
        ['plain'],
      );
    });
  });

  group('rsvpRepositoryProvider', () {
    test('leaves out who the viewer muted and who blocked them', () async {
      final viewer = 'a' * 64;
      final friend = 'd' * 64;
      final muted = 'e' * 64;
      final blockedUs = '2' * 64;
      final address = '31923:${'3' * 64}:skate-1';
      final client = _MockNostrClient();
      final auth = _MockAuthService();
      final blocks = _MockBlocklistRepository();
      when(() => auth.currentPublicKeyHex).thenReturn(viewer);
      when(() => blocks.currentState).thenReturn(
        ContentPolicyState(
          currentUserPubkey: viewer,
          mutedPubkeys: {muted},
          blockedPubkeys: const {},
          pubkeysBlockingUs: {blockedUs},
          pubkeysMutingUs: const {},
        ),
      );
      Event rsvp(String pubkey) => Event.fromJson({
        'id': pubkey,
        'pubkey': pubkey,
        'created_at': 1000,
        'kind': RsvpRepository.rsvpKind,
        'tags': [
          ['a', address],
          ['d', address],
          ['status', 'accepted'],
        ],
        'content': '',
        'sig': '',
      });
      when(() => client.queryEvents(any())).thenAnswer(
        (_) async => [rsvp(friend), rsvp(muted), rsvp(blockedUs)],
      );
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(auth),
          nostrServiceProvider.overrideWithValue(client),
          contentBlocklistRepositoryProvider.overrideWithValue(blocks),
          contentPolicyEngineProvider.overrideWithValue(
            ContentPolicyEngine.defaultRules(),
          ),
        ],
      );
      addTearDown(container.dispose);

      final repository = container.read(rsvpRepositoryProvider);
      final attendance = repository.visible(
        await repository.fetchAttendance(address),
      );

      expect(attendance.going, equals([friend]));
    });

    test('asks whether the account is a protected minor when it is used, '
        'also on an instance a rebuild replaced', () {
      var restricted = false;
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(_MockAuthService()),
          nostrServiceProvider.overrideWithValue(_MockNostrClient()),
          contentBlocklistRepositoryProvider.overrideWithValue(
            _MockBlocklistRepository(),
          ),
          contentPolicyEngineProvider.overrideWithValue(
            ContentPolicyEngine.defaultRules(),
          ),
          isDmRestrictedProvider.overrideWith((ref) => restricted),
        ],
      );
      addTearDown(container.dispose);
      final repository = container.read(rsvpRepositoryProvider);
      expect(repository.isRestricted, isFalse);

      restricted = true;
      container
        ..invalidate(isDmRestrictedProvider)
        ..invalidate(rsvpRepositoryProvider);
      container.read(rsvpRepositoryProvider);

      expect(repository.isRestricted, isTrue);
    });
  });

  group('dmTicketHashFeedProvider', () {
    test(
      'hands a late subscriber the hashes emitted before it listened',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final owner = 'a' * 64;

        container.read(dmTicketHashFeedProvider).add((
          owner: owner,
          active: {'h1'},
          revoked: {'t1'},
          withheld: {'pending'},
        ));
        final late = await container
            .read(dmTicketHashFeedProvider)
            .stream
            .first;

        expect(late.owner, equals(owner));
        expect(late.active, equals({'h1'}));
        expect(late.revoked, equals({'t1'}));
        expect(late.withheld, {'pending'});
      },
    );
  });

  group('latestAddressableEventsProvider', () {
    setUpAll(() {
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(Duration.zero);
      registerFallbackValue(Event('a' * 64, 1, const [], ''));
    });

    test('lets the reply list build on a hide the comments sheet just '
        'published', () async {
      final ownerKey = '1'.padLeft(64, '0');
      final owner = getPublicKey(ownerKey);
      final address = '34236:$owner:video-d';
      final commentId = 'c' * 64;
      final client = _MockNostrClient();
      final auth = _MockAuthService();
      when(() => client.publicKey).thenReturn(owner);
      when(client.resolvePublicKey).thenAnswer((_) async => owner);
      when(() => client.isDisposed).thenReturn(false);
      // The relay does not serve the sheet's publish back yet.
      when(
        () => client.queryEventsDetailed(
          any(),
          timeout: any(named: 'timeout'),
          useCache: any(named: 'useCache'),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        ),
      ).thenAnswer(
        (_) async => (events: <Event>[], timedOut: false, noRelays: false),
      );
      when(
        () => client.publishEventAwaitOk(any(), timeout: any(named: 'timeout')),
      ).thenAnswer(
        (invocation) async => PublishOutcome(
          eventId: (invocation.positionalArguments.first as Event).id,
          acceptedBy: const ['wss://relay.divine.video'],
          rejectedBy: const {},
          noResponseFrom: const [],
        ),
      );
      final signedTags = <List<List<String>>>[];
      when(
        () => auth.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer((invocation) async {
        final tags = invocation.namedArguments[#tags] as List<List<String>>;
        signedTags.add(tags);
        return Event(
          owner,
          invocation.namedArguments[#kind] as int,
          tags,
          invocation.namedArguments[#content] as String,
          createdAt: invocation.namedArguments[#createdAt] as int?,
        )..sign(ownerKey);
      });
      final container = ProviderContainer(
        overrides: [
          nostrServiceProvider.overrideWithValue(client),
          authServiceProvider.overrideWithValue(auth),
          funnelcakeApiClientProvider.overrideWithValue(
            FunnelcakeApiClient(baseUrl: ''),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(commentModerationRepositoryProvider)
          .hideComment(
            rootAddressableId: address,
            comment: Comment(
              id: commentId,
              content: 'unwanted',
              authorPubkey: 'b' * 64,
              createdAt: DateTime.utc(2026),
              rootEventId: 'e' * 64,
              rootAuthorPubkey: owner,
            ),
          );
      await container
          .read(videoResponsesRepositoryProvider)
          .saveCuration(
            RepliesCuration(hiddenIds: {'f' * 64}),
            videoAddress: address,
            previous: const RepliesCuration(),
          );

      expect(
        signedTags.single,
        anyElement(equals(['e', commentId, '', 'hidden'])),
      );
    });
  });

  group('followRepositoryProvider follower persistence', () {
    setUpAll(() {
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(<({String pubkey, int? followedAt})>[]);
    });

    for (final (canSign, signer) in [(true, 'ready'), (false, 'starting')]) {
      test(
        'hydrates relationships from the injected database follower DAO and '
        'syncs on foreground while the signer is $signer',
        () async {
          final follower = '1' * 64;
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();
          final database = _MockAppDatabase();
          final followersDao = _MockMyFollowersDao();
          when(() => database.profileStatsDao)
              .thenReturn(_MockProfileStatsDao());
          when(() => database.myFollowersDao).thenReturn(followersDao);
          when(() => followersDao.followersOf(pubkey)).thenAnswer(
            (_) async => [
              (pubkey: follower, followedAt: 100),
            ],
          );
          final client = _MockNostrClient();
          when(() => client.publicKey).thenReturn(pubkey);
          when(() => client.hasKeys).thenReturn(false);
          when(
            () => client.subscribe(
              any(),
              subscriptionId: any(named: 'subscriptionId'),
            ),
          ).thenAnswer((_) => const Stream<Event>.empty());
          when(() => client.unsubscribe(any())).thenAnswer((_) async {});
          final personalCache = _MockPersonalEventCache();
          when(() => personalCache.isInitialized).thenReturn(false);
          final environment = _MockEnvironmentConfig();
          when(() => environment.indexerRelays).thenReturn(const []);
          final connectionStatus = _MockConnectionStatus();
          when(() => connectionStatus.isOnline).thenReturn(true);
          final auth = _MockAuthService();
          when(() => auth.canPublishNostrWritesNow).thenReturn(canSign);
          final container = ProviderContainer(
            overrides: [
              nostrServiceProvider.overrideWithValue(client),
              nostrSessionProvider.overrideWith(
                () => _TestNostrSession(
                  const NostrSessionReadiness.identityKnown(pubkey: pubkey),
                ),
              ),
              personalEventCacheServiceProvider.overrideWithValue(
                personalCache,
              ),
              pendingActionServiceProvider.overrideWithValue(null),
              authServiceProvider.overrideWithValue(auth),
              connectionStatusServiceProvider.overrideWithValue(
                connectionStatus,
              ),
              databaseProvider.overrideWithValue(database),
              sharedPreferencesProvider.overrideWithValue(prefs),
              funnelcakeApiClientProvider.overrideWithValue(
                FunnelcakeApiClient(baseUrl: ''),
              ),
              currentEnvironmentProvider.overrideWith(
                () => _TestEnvironment(environment),
              ),
              contentBlocklistRepositoryProvider.overrideWithValue(
                ContentBlocklistRepository(),
              ),
            ],
          );
          addTearDown(container.dispose);
          final repository = container.read(followRepositoryProvider);
          expect(repository.relationshipTo(follower), FollowRelationship.none);
          when(() => client.hasKeys).thenReturn(true);
          await repository.initialize();
          expect(
            repository.relationshipTo(follower),
            FollowRelationship.followsYou,
          );
          verify(() => followersDao.followersOf(pubkey)).called(1);
          verifyNever(() => client.queryEvents(any()));
          verifyNever(
            () => client.readEvents(any(), requireAllRelaysSettled: true),
          );
          when(() => client.readEvents(any(), requireAllRelaysSettled: true))
              .thenAnswer(
                (_) async => const QueryResult(
                  events: [],
                  endedBy: QueryEnd.complete,
                  confirmedExhaustive: true,
                ),
              );
          when(
            () => followersDao.replaceAll(
              ownerPubkey: pubkey,
              followers: any(named: 'followers'),
              seenAt: any(named: 'seenAt'),
            ),
          ).thenAnswer((_) async {});
          container.read(appForegroundProvider.notifier).setForeground(false);
          container.read(appForegroundProvider.notifier).setForeground(true);
          await pumpEventQueue();
          verify(() => client.readEvents(any(), requireAllRelaysSettled: true))
              .called(1);
          container.read(appForegroundProvider.notifier).setForeground(false);
          container.read(appForegroundProvider.notifier).setForeground(true);
          await pumpEventQueue();
          verifyNever(
            () => client.readEvents(any(), requireAllRelaysSettled: true),
          );
        },
      );
    }
  });

  group('followRepositoryProvider blocked follows (#10812)', () {
    setUpAll(() {
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(ContactList());
      registerFallbackValue(Duration.zero);
    });

    test(
      'publishes a follow whose block is only cached and drops one whose '
      'block is pending',
      () async {
        final cachedOnly = testPubkeyFromSeed(1);
        final pendingBlock = testPubkeyFromSeed(2);
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(pubkey): jsonEncode([
            cachedOnly,
            pendingBlock,
          ]),
          'blocklist_active_pubkey': pubkey,
          'blocked_users_list.$pubkey': jsonEncode([cachedOnly, pendingBlock]),
          'pending_blocks.$pubkey': jsonEncode({pendingBlock: 1000}),
        });
        final prefs = await SharedPreferences.getInstance();
        final database = _MockAppDatabase();
        final followersDao = _MockMyFollowersDao();
        when(() => database.profileStatsDao).thenReturn(_MockProfileStatsDao());
        when(() => database.myFollowersDao).thenReturn(followersDao);
        when(
          () => followersDao.followersOf(pubkey),
        ).thenAnswer((_) async => []);
        final client = _MockNostrClient();
        when(() => client.publicKey).thenReturn(pubkey);
        when(() => client.hasKeys).thenReturn(true);
        when(
          () => client.subscribe(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
          ),
        ).thenAnswer((_) => const Stream<Event>.empty());
        when(() => client.unsubscribe(any())).thenAnswer((_) async {});
        when(
          () => client.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: false, noRelays: false),
        );
        final published = <ContactList>[];
        when(
          () => client.sendContactList(
            any(),
            any(),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((call) async {
          published.add(call.positionalArguments.first as ContactList);
          return Event(pubkey, 3, const [], '', createdAt: 2000);
        });
        final personalCache = _MockPersonalEventCache();
        when(() => personalCache.isInitialized).thenReturn(false);
        final environment = _MockEnvironmentConfig();
        when(() => environment.indexerRelays).thenReturn(const []);
        final connectionStatus = _MockConnectionStatus();
        when(() => connectionStatus.isOnline).thenReturn(true);
        final auth = _MockAuthService();
        when(() => auth.canPublishNostrWritesNow).thenReturn(true);
        final blocklist = ContentBlocklistRepository(prefs: prefs);
        addTearDown(blocklist.dispose);
        final container = ProviderContainer(
          overrides: [
            nostrServiceProvider.overrideWithValue(client),
            nostrSessionProvider.overrideWith(
              () => _TestNostrSession(
                const NostrSessionReadiness.identityKnown(pubkey: pubkey),
              ),
            ),
            personalEventCacheServiceProvider.overrideWithValue(personalCache),
            pendingActionServiceProvider.overrideWithValue(null),
            authServiceProvider.overrideWithValue(auth),
            connectionStatusServiceProvider.overrideWithValue(
              connectionStatus,
            ),
            databaseProvider.overrideWithValue(database),
            sharedPreferencesProvider.overrideWithValue(prefs),
            funnelcakeApiClientProvider.overrideWithValue(
              FunnelcakeApiClient(baseUrl: ''),
            ),
            currentEnvironmentProvider.overrideWith(
              () => _TestEnvironment(environment),
            ),
            contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
          ],
        );
        addTearDown(container.dispose);
        final repository = container.read(followRepositoryProvider);
        await repository.initialize();

        await repository.republishContactList();

        // A cached block may have been lifted on another device; only a
        // block this device has not yet published may drop the follow.
        expect(
          published.single.list().map((contact) => contact.publicKey),
          [cachedOnly],
        );
      },
    );
  });

  group('profileReadRepositoryProvider vanish priming (#8208)', () {
    // Builds a container wired for the REAL _buildProfileRepository. Overriding
    // profileReadRepositoryProvider itself — what every test in
    // user_profile_providers_test.dart does — skips the factory entirely and
    // would make these assertions vacuous, so only its leaf dependencies are
    // replaced here.
    //
    // Deliberately a helper called from the test bodies rather than a shared
    // setUp: stubs registered in a shared setUp are inherited invisibly by
    // every descendant test (#8399).
    Future<(ProviderContainer, _MockVanishedProfilesDao)> buildContainer({
      required List<String> vanished,
      // identity-known is the cheapest gate that yields a repository: it
      // needs no NostrClient in the readiness.
      NostrSessionReadiness readiness =
          const NostrSessionReadiness.identityKnown(pubkey: pubkey),
      NostrClient? nostrClient,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final database = _MockAppDatabase();
      final vanishedProfilesDao = _MockVanishedProfilesDao();

      when(() => database.userProfilesDao).thenReturn(_MockUserProfilesDao());
      when(() => database.profileStatsDao).thenReturn(_MockProfileStatsDao());
      when(
        () => database.pendingProfileSavesDao,
      ).thenReturn(_MockPendingProfileSavesDao());
      when(
        () => database.identityEventsDao,
      ).thenReturn(_MockIdentityEventsDao());
      when(() => database.vanishedProfilesDao).thenReturn(vanishedProfilesDao);
      // ProfileRepository hydrates its in-memory vanish mirror on construction,
      // so this has to resolve or the provider throws before returning.
      when(
        vanishedProfilesDao.getAllPubkeys,
      ).thenAnswer((_) async => <String>[]);
      // The durable table's live view — the source the priming subscribes.
      when(
        vanishedProfilesDao.watchAllPubkeys,
      ).thenAnswer((_) => Stream.value(vanished));

      final container = ProviderContainer(
        overrides: [
          nostrSessionProvider.overrideWith(() => _TestNostrSession(readiness)),
          nostrServiceProvider.overrideWithValue(
            nostrClient ?? _MockNostrClient(),
          ),
          databaseProvider.overrideWithValue(database),
          sharedPreferencesProvider.overrideWithValue(prefs),
          funnelcakeApiClientProvider.overrideWithValue(
            FunnelcakeApiClient(baseUrl: 'https://api.divine.video'),
          ),
        ],
      );
      addTearDown(container.dispose);
      return (container, vanishedProfilesDao);
    }

    test('building the read repository subscribes the durable vanish source '
        'without anyone reading profileVanished', () async {
      final (container, vanishedProfilesDao) = await buildContainer(
        vanished: const [],
      );

      expect(
        container.exists(vanishedProfilePubkeysProvider),
        isFalse,
        reason: 'precondition: nothing has touched the source yet',
      );

      expect(container.read(profileReadRepositoryProvider), isNotNull);

      // The priming ref.listen in _buildProfileRepository is the only thing
      // that can have mounted this. Delete that line and both fail.
      expect(container.exists(vanishedProfilePubkeysProvider), isTrue);
      verify(vanishedProfilesDao.watchAllPubkeys).called(1);
      expect(
        container.exists(profileVanishedProvider(pubkey)),
        isFalse,
        reason: 'the derived provider must not be what mounted the source',
      );
    });

    test(
      'a vanished account reads true once the primed source emits',
      () async {
        final (container, _) = await buildContainer(vanished: const [pubkey]);

        // Hold a live listener, as production does: zendeskIdentitySync watches
        // a repository provider (auth_providers.dart) and AppRootSideEffects
        // watches that, above the router. Riverpod buffers events into a
        // provider nothing is listening to, so a bare read() would leave the
        // primed stream's first row undelivered and this would stay
        // AsyncLoading forever — which is a property of the harness, not of the
        // priming.
        final repository = container.listen(
          profileReadRepositoryProvider,
          (_, _) {},
          fireImmediately: true,
        );
        addTearDown(repository.close);
        expect(repository.read(), isNotNull);
        await pumpEventQueue();

        expect(container.read(profileVanishedProvider(pubkey)), isTrue);
      },
    );

    test('shares one vanished set with the signing repository', () async {
      // The feed batches through the signing repository while profile
      // screens read through this one, so a vanish either one records has to
      // hide the account in both (#12329).
      final client = _MockNostrClient();
      when(() => client.hasKeys).thenReturn(true);
      when(() => client.publicKey).thenReturn(pubkey);
      final (container, vanishedProfilesDao) = await buildContainer(
        vanished: const [],
        readiness: NostrSessionReadiness.nostrReady(
          pubkey: pubkey,
          client: client,
        ),
        nostrClient: client,
      );
      var table = <String>[];
      when(vanishedProfilesDao.getAllPubkeys).thenAnswer((_) async => table);
      final signing = container.read(profileRepositoryProvider);
      final reading = container.read(profileReadRepositoryProvider);
      expect(signing, isNotNull);
      expect(reading, isNotNull);
      await pumpEventQueue();
      expect(reading!.isVanished(syntheticOtherTestPubkey), isFalse);

      table = [syntheticOtherTestPubkey];
      await signing!.loadVanishedPubkeys();

      expect(reading.isVanished(syntheticOtherTestPubkey), isTrue);
    });
  });

  group('remixConsentRepositoryProvider', () {
    ProviderContainer buildContainer({
      required ProfileReader? reader,
      required String relayUrl,
      List<String> connectedRelays = const [],
      VideosRepository Function(Ref ref)? videosRepository,
    }) {
      final client = _MockNostrClient();
      when(() => client.defaultRelayUrl).thenReturn(relayUrl);
      when(() => client.connectedRelays).thenReturn(connectedRelays);
      final container = ProviderContainer(
        overrides: [
          profileReadRepositoryProvider.overrideWithValue(reader),
          nostrServiceProvider.overrideWithValue(client),
          if (videosRepository != null)
            videosRepositoryProvider.overrideWith(videosRepository),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('is null until a profile reader is available', () {
      final container = buildContainer(
        reader: null,
        relayUrl: 'wss://relay.example.com',
      );

      expect(container.read(remixConsentRepositoryProvider), isNull);
    });

    test("asks the Nostr client's default relay", () async {
      const relayUrl = 'wss://relay.staging.example.com';
      final reader = _MockProfileReader();
      when(
        () => reader.readRawProfileFromRelays(
          pubkey: any(named: 'pubkey'),
          onlyRelayUrl: any(named: 'onlyRelayUrl'),
        ),
      ).thenAnswer((_) async => (profile: null, conclusive: true));
      final repository = buildContainer(
        reader: reader,
        relayUrl: relayUrl,
      ).read(remixConsentRepositoryProvider);

      await repository!.consentFor(pubkey);

      verify(
        () => reader.readRawProfileFromRelays(
          pubkey: pubkey,
          onlyRelayUrl: relayUrl,
        ),
      ).called(1);
    });

    test(
      'lets every connected relay answer when they include the default relay',
      () async {
        const relayUrl = 'wss://relay.staging.example.com';
        final reader = _MockProfileReader();
        when(
          () => reader.readRawProfileFromRelays(pubkey: pubkey),
        ).thenAnswer((_) async => (profile: null, conclusive: true));
        when(
          () => reader.readRawProfileFromRelays(
            pubkey: pubkey,
            onlyRelayUrl: relayUrl,
          ),
        ).thenAnswer((_) => Completer<FreshProfileRead>().future);
        final repository = buildContainer(
          reader: reader,
          relayUrl: relayUrl,
          connectedRelays: const [relayUrl],
        ).read(remixConsentRepositoryProvider);

        expect(
          await repository!.consentFor(pubkey),
          RemixConsent.allowed,
        );
      },
    );

    test('asks the video repository of the moment about a video, without '
        'being replaced along with it', () async {
      final reader = _MockProfileReader();
      when(
        () => reader.readRawProfileFromRelays(
          pubkey: any(named: 'pubkey'),
          onlyRelayUrl: any(named: 'onlyRelayUrl'),
        ),
      ).thenAnswer((_) async => (profile: null, conclusive: true));
      final video = VideoEvent(
        id: 'd' * 64,
        pubkey: pubkey,
        createdAt: 1778120201,
        content: '',
        timestamp: DateTime.utc(2026),
      );
      _MockVideosRepository answering({required bool allowVideoReuse}) {
        final repository = _MockVideosRepository();
        when(() => repository.refreshAudioReusePolicy(video)).thenAnswer(
          (_) async => AudioReusePolicy(
            allowAudioReuse: true,
            allowVideoReuse: allowVideoReuse,
          ),
        );
        return repository;
      }

      final filterVersion = NotifierProvider<_Counter, int>(_Counter.new);
      final original = answering(allowVideoReuse: true);
      final replacement = answering(allowVideoReuse: false);
      final container = buildContainer(
        reader: reader,
        relayUrl: 'wss://relay.example.com',
        videosRepository: (ref) =>
            ref.watch(filterVersion) == 0 ? original : replacement,
      );
      final repository = container.read(remixConsentRepositoryProvider)!;
      expect(await repository.consentForVideo(video), RemixConsent.allowed);

      container.read(filterVersion.notifier).increment();

      expect(
        container.read(remixConsentRepositoryProvider),
        same(repository),
      );
      expect(await repository.consentForVideo(video), RemixConsent.blocked);
    });
  });

  group('contactListDirtyBroadcastBridgeProvider reconnect flush (#8331)', () {
    const grace = Duration(seconds: 1);
    const relay = 'wss://relay.divine.video';

    // A withheld kind 3 sits local until something says the relays might be
    // healthy again. Before #8331 fed ConnectionStatusService, the
    // offline-to-online edge could never fire, so this bridge only heard
    // session-ready and app-foreground — neither of which is "the relays
    // came back".
    (ProviderContainer, _MockFollowRepository, ConnectionStatusService)
    buildContainer() {
      final client = _MockNostrClient();
      when(() => client.hasKeys).thenReturn(true);
      when(() => client.publicKey).thenReturn(pubkey);
      final followRepository = _MockFollowRepository();
      when(
        followRepository.retryPendingContactListBroadcast,
      ).thenAnswer((_) async => true);
      final connectionStatus = ConnectionStatusService(offlineGrace: grace);
      addTearDown(connectionStatus.dispose);

      final container = ProviderContainer(
        overrides: [
          nostrSessionProvider.overrideWith(
            () => _TestNostrSession(
              NostrSessionReadiness.nostrReady(pubkey: pubkey, client: client),
            ),
          ),
          followRepositoryProvider.overrideWithValue(followRepository),
          connectionStatusServiceProvider.overrideWithValue(connectionStatus),
        ],
      );
      addTearDown(container.dispose);
      container.read(contactListDirtyBroadcastBridgeProvider);
      return (container, followRepository, connectionStatus);
    }

    test('retries the withheld broadcast when relays come back', () {
      fakeAsync((async) {
        final (_, followRepository, connectionStatus) = buildContainer();

        connectionStatus.updateRelayStatuses({relay: false});
        async.elapse(grace);
        verifyNever(followRepository.retryPendingContactListBroadcast);

        connectionStatus.updateRelayStatuses({relay: true});
        async.flushMicrotasks();

        verify(followRepository.retryPendingContactListBroadcast).called(1);
      });
    });

    test('stops listening once the bridge is disposed', () {
      fakeAsync((async) {
        final (container, followRepository, connectionStatus) =
            buildContainer();

        connectionStatus.updateRelayStatuses({relay: false});
        async.elapse(grace);
        container.dispose();

        connectionStatus.updateRelayStatuses({relay: true});
        async.flushMicrotasks();

        verifyNever(followRepository.retryPendingContactListBroadcast);
      });
    });
  });

  group('curatedListsStateProvider on container disposal (#10288)', () {
    // An in-place account switch disposes the outgoing account's container
    // while its list sync can still be waiting on relays. Its NostrClient's
    // dispose then closes the subscription, and the sign-in that came before
    // has already cleared the shared curated_lists key for the next account.
    late _MockNostrClient client;
    late SharedPreferences prefs;
    late StreamController<Event> relay;

    setUpAll(() => registerFallbackValue(<Filter>[]));

    Future<_MockAuthService> buildAuth() async {
      final auth = _MockAuthService();
      when(() => auth.isAuthenticated).thenReturn(true);
      when(() => auth.currentPublicKeyHex).thenReturn(pubkey);
      when(() => auth.accountActivationChanges)
          .thenAnswer((_) => const Stream.empty());
      await stubCommittedListAccount(auth: auth, preferences: prefs);
      return auth;
    }

    ProviderContainer buildContainer(_MockAuthService auth) {
      client = _MockNostrClient();
      stubListPublishing(client: client, auth: auth, pubkey: pubkey);
      relay = StreamController<Event>.broadcast();
      when(
        () => client.subscribe(
          any(),
          closeOnEose: true,
          onEose: any(named: 'onEose'),
        ),
      ).thenAnswer((_) => relay.stream);

      final container = ProviderContainer(
        overrides: [
          nostrServiceProvider.overrideWithValue(client),
          authServiceProvider.overrideWithValue(auth),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);
      container.listen(curatedListsStateProvider, (_, _) {});
      return container;
    }

    setUp(() async {
      // A list that never reached a relay, so a completed sync backs it up.
      final now = DateTime(2026, 10, 18);
      final stranded = CuratedList(
        id: CuratedListService.defaultListId,
        name: 'My List',
        videoEventIds: const ['local-only-video'],
        pubkey: pubkey,
        createdAt: now,
        updatedAt: now,
        isPublic: false,
      );
      SharedPreferences.setMockInitialValues({
        CuratedListService.listsStorageKey: jsonEncode([stranded.toJson()]),
      });
      prefs = await SharedPreferences.getInstance();
    });

    test(
      'publishes nothing when the closed relay stream ends the sync',
      () async {
        final container = buildContainer(await buildAuth());
        await container.read(curatedListsStateProvider.future);
        await pumpEventQueue();
        final service = container
            .read(curatedListsStateProvider.notifier)
            .service!;
        expect(service.isInitialized, isTrue);
        expect(service.isCurrentSession, isTrue);
        expect(relay.hasListener, isTrue);

        container.dispose();
        await relay.close();
        await pumpEventQueue();

        verifyNever(() => client.publishEventAwaitOk(any()));
      },
    );

    test(
      'leaves the cleared lists key empty when the sync times out',
      () async {
        final auth = await buildAuth();
        fakeAsync((async) {
          final container = buildContainer(auth);
          async.flushMicrotasks();
          final service = container
              .read(curatedListsStateProvider.notifier)
              .service!;
          expect(service.isInitialized, isTrue);
          expect(service.isCurrentSession, isTrue);
          expect(relay.hasListener, isTrue);
          expect(
            prefs.getString(CuratedListService.listsStorageKey),
            isNotNull,
          );
          relay.add(
            Event(pubkey, 30005, const [
              ['d', 'relay_list'],
              ['title', 'From the relay'],
              ['e', 'relay-video'],
            ], 'A public list'),
          );
          async.flushMicrotasks();

          unawaited(prefs.remove(CuratedListService.listsStorageKey));
          container.dispose();
          async
            ..elapse(const Duration(seconds: 11))
            ..flushMicrotasks();

          expect(prefs.getString(CuratedListService.listsStorageKey), isNull);
        });
      },
    );
  });

  group('curatedListsStateProvider series appends', () {
    late SharedPreferences prefs;
    late _MockCuratedListRepository repository;

    setUpAll(() => registerFallbackValue(<Filter>[]));

    setUp(() async {
      final now = DateTime(2026, 11, 28);
      final series = CuratedList(
        id: 'road-trip',
        name: 'Road trip',
        videoEventIds: const [],
        pubkey: pubkey,
        createdAt: now,
        updatedAt: now,
        playOrder: PlayOrder.manual,
        preservedTags: const [
          ['series', 'true'],
        ],
        nostrEventId: 'f' * 64,
      );
      SharedPreferences.setMockInitialValues({
        CuratedListService.listsStorageKey: jsonEncode([series.toJson()]),
      });
      prefs = await SharedPreferences.getInstance();
      repository = _MockCuratedListRepository();
      when(() => repository.forgetSeries(any())).thenAnswer((_) async {});
    });

    test(
      'forgets the repository copy of the series an episode joined',
      () async {
        final auth = _MockAuthService();
        when(() => auth.isAuthenticated).thenReturn(true);
        when(() => auth.currentPublicKeyHex).thenReturn(pubkey);
        when(
          () => auth.accountActivationChanges,
        ).thenAnswer((_) => const Stream.empty());
        await stubCommittedListAccount(auth: auth, preferences: prefs);
        final client = _MockNostrClient();
        stubListPublishing(client: client, auth: auth, pubkey: pubkey);
        when(
          () => client.subscribe(
            any(),
            closeOnEose: true,
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((_) => const Stream.empty());
        final container = ProviderContainer(
          overrides: [
            nostrServiceProvider.overrideWithValue(client),
            authServiceProvider.overrideWithValue(auth),
            sharedPreferencesProvider.overrideWithValue(prefs),
            curatedListRepositoryProvider.overrideWithValue(repository),
          ],
        );
        addTearDown(container.dispose);
        container.listen(curatedListsStateProvider, (_, _) {});
        await container.read(curatedListsStateProvider.future);
        final service = container
            .read(curatedListsStateProvider.notifier)
            .service!;

        final result = await service.appendToSeries(
          'road-trip',
          '34236:$pubkey:episode-1',
        );

        expect(result, isA<SeriesEpisodeAppended>());
        verify(
          () => repository.forgetSeries('30005:$pubkey:road-trip'),
        ).called(1);
      },
    );
  });
}
