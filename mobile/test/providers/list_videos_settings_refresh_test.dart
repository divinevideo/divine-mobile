// ABOUTME: Pins that loaded video lists follow the viewer's video settings.
// ABOUTME: Uses the real video service, repository and settings services.

import 'dart:async';

import 'package:db_client/db_client.dart' hide Filter;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/proof_verdict_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/utils/list_video_order.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_pubkeys.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {
  _MockFunnelcakeApiClient() {
    // The proof verdict gate asks this from a real 300 ms timer, so a test that
    // runs longer than that needs an answer.
    when(
      () => getBulkVideoStats(any()),
    ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
  }
}

class _MockCuratedListService extends Mock implements CuratedListService {}

class _StoredLists extends CuratedListsState {
  _StoredLists(this._service);

  final CuratedListService _service;

  @override
  CuratedListService? get service => _service;

  @override
  Future<List<CuratedList>> build() async => const [];

  /// Emits [lists] as saving a change to one of them does.
  void saved(List<CuratedList> lists) => state = AsyncData(lists);
}

/// Adds warnings of a trusted labeler that name an event by its id, or a file by
/// its hash.
class _TrustedLabels extends ModerationLabelService {
  _TrustedLabels({
    required super.accountPreferences,
    required super.nostrClient,
    required super.authService,
    required super.sharedPreferences,
  }) : super(canQueryRelays: () => false);

  final byTarget = <String, String>{};

  @override
  List<ModerationLabel> getContentWarnings(String eventId) => _naming(eventId);

  @override
  List<ModerationLabel> getContentWarningsByHash(String sha256) =>
      _naming(sha256);

  List<ModerationLabel> _naming(String target) => [
    if (byTarget[target] case final value?)
      ModerationLabel(
        labelerPubkey: testPubkeyFromSeed(4),
        labelValue: value,
        targetEventId: target,
      ),
  ];
}

typedef _VideoList = (
  ProviderListenable<AsyncValue<List<VideoEvent>>>,
  ProviderListenable<Future<List<VideoEvent>>>,
);

const _listId = 'list';
final String _viewer = testPubkeyFromSeed(1);
final String _author = testPubkeyFromSeed(2);
final String _plainId = '1' * 64;
final String _affectedId = '2' * 64;
final List<String> _ids = [_plainId, _affectedId];

void main() {
  group('loaded video lists', () {
    late ProviderContainer container;
    late _MockNostrClient nostr;
    late _MockFunnelcakeApiClient funnelcake;
    late _MockCuratedListService listService;
    late List<String> listIds;
    late _TrustedLabels trustedLabels;

    setUpAll(() => registerFallbackValue(<Filter>[]));

    setUp(() async {
      listIds = _ids;
      SharedPreferences.setMockInitialValues({});
      addTearDown(() => SharedPreferences.setMockInitialValues({}));
      final preferences = await SharedPreferences.getInstance();
      final auth = _MockAuthService();
      when(() => auth.authState).thenReturn(AuthState.authenticated);
      when(
        () => auth.authStateStream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());
      when(() => auth.currentPublicKeyHex).thenReturn(_viewer);
      when(
        () => auth.authenticationSource,
      ).thenReturn(AuthenticationSource.importedKeys);
      funnelcake = _MockFunnelcakeApiClient();
      when(() => funnelcake.isAvailable).thenReturn(false);
      listService = _MockCuratedListService();
      nostr = _MockNostrClient();
      when(() => nostr.queryEvents(any())).thenAnswer((_) async => const []);
      final database = AppDatabase.test(NativeDatabase.memory());
      addTearDown(database.close);

      container = ProviderContainer(
        overrides: [
          appVersionProvider.overrideWithValue('test'),
          sharedPreferencesProvider.overrideWithValue(preferences),
          databaseProvider.overrideWithValue(database),
          authServiceProvider.overrideWithValue(auth),
          nostrServiceProvider.overrideWithValue(nostr),
          funnelcakeApiClientProvider.overrideWithValue(funnelcake),
          moderationLabelServiceProvider.overrideWith((ref) {
            trustedLabels = _TrustedLabels(
              accountPreferences: ref.watch(accountPreferenceStoreProvider),
              nostrClient: nostr,
              authService: auth,
              sharedPreferences: preferences,
            );
            ref.onDispose(trustedLabels.dispose);
            return trustedLabels;
          }),
          curatedListsStateProvider.overrideWith(
            () => _StoredLists(listService),
          ),
          curatedListVideosProvider(_listId).overrideWith((_) => listIds),
        ],
      );
      addTearDown(container.dispose);
      await container
          .read(divineHostFilterServiceProvider)
          .setShowDivineHostedOnly(false);
    });

    final settings =
        <String, (VideoEvent, Future<void> Function({required bool hide}))>{
          'Divine-hosted': (
            _video(_affectedId, host: 'example.com'),
            ({required hide}) => container
                .read(divineHostFilterServiceProvider)
                .setShowDivineHostedOnly(hide),
          ),
          'camera-verified': (
            _video(_affectedId, verified: false),
            ({required hide}) => container
                .read(videoProvenanceFilterServiceProvider)
                .setShowVerifiedOnly(hide),
          ),
          'content filter': (
            _video(_affectedId, warnings: [ContentLabel.flashingLights.value]),
            ({required hide}) => container
                .read(contentFilterServiceProvider)
                .setPreference(
                  ContentLabel.flashingLights,
                  hide
                      ? ContentFilterPreference.hide
                      : ContentFilterPreference.show,
                ),
          ),
        };
    final byId = videoEventsByIdsProvider(_ids);
    final stored = storedListVideoEventsByIdsProvider(_listId, _ids);
    final curated = curatedListVideoEventsProvider(_listId);
    final lists = <String, _VideoList>{
      'curatedListVideoEvents': (curated, curated.future),
      'videoEventsByIds': (byId, byId.future),
      'storedListVideoEventsByIds': (stored, stored.future),
    };

    for (final MapEntry(key: list, value: (videos, loaded)) in lists.entries) {
      for (final MapEntry(key: setting, value: (affected, change))
          in settings.entries) {
        test('$list follows the $setting setting in both directions', () async {
          await change(hide: false);
          container.read(videoEventServiceProvider)
            ..addVideoEvent(_video(_plainId))
            ..addVideoEvent(affected);
          final subscription = container.listen(videos, (_, _) {});
          addTearDown(subscription.close);

          Future<List<String>> shownIds() async {
            await pumpEventQueue();
            return [for (final v in await container.read(loaded)) v.id];
          }

          expect(await shownIds(), _ids);

          await change(hide: true);
          expect(await shownIds(), [_plainId]);

          await change(hide: false);
          expect(await shownIds(), _ids);
        });
      }
    }

    test(
      'a list reads nothing again when its loaded author is blocked',
      () async {
        container.read(videoEventServiceProvider)
          ..addVideoEvent(_video(_plainId))
          ..addVideoEvent(_video(_affectedId));
        final subscription = container.listen(byId, (_, _) {});
        addTearDown(subscription.close);
        await pumpEventQueue();
        expect(subscription.read().value, hasLength(2));

        await container
            .read(contentBlocklistRepositoryProvider)
            .blockUser(_author, ourPubkey: testPubkeyFromSeed(1));
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);
        verifyNever(() => nostr.queryEvents(any()));
      },
    );

    test(
      'a list reads a video again when only its reposter is blocked',
      () async {
        final reposter = testPubkeyFromSeed(3);
        final event = Event(
          _author,
          NIP71VideoKinds.addressableShortVideo,
          [
            ['d', 'clip'],
            ['url', 'https://media.divine.video/clip.mp4'],
            ['m', 'video/mp4'],
          ],
          '',
          createdAt: 1787236269,
        );
        when(() => nostr.queryEvents(any())).thenAnswer((_) async => [event]);
        container
            .read(videoEventServiceProvider)
            .addVideoEvent(
              VideoEvent.fromNostrEvent(event)
                  .copyWith(reposterPubkey: reposter),
            );
        await container
            .read(contentBlocklistRepositoryProvider)
            .blockUser(reposter, ourPubkey: testPubkeyFromSeed(1));
        final subscription = container.listen(
          videoEventsByIdsProvider(['34236:$_author:clip']),
          (_, _) {},
        );
        addTearDown(subscription.close);
        await pumpEventQueue();

        expect(subscription.read().value?.map((video) => video.id), [event.id]);
      },
    );

    test('a revision named by its id stays when only the reposter of a newer '
        'one is blocked', () async {
      final reposter = testPubkeyFromSeed(3);
      final older = _video(
        _plainId,
      ).copyWith(eventKind: 34236, addressableDTag: 'edited');
      container.read(videoEventServiceProvider)
        ..addVideoEventForTesting(older, SubscriptionType.homeFeed)
        ..addVideoEventForTesting(
          older.copyWith(
            id: _affectedId,
            eventCreatedAt: older.nostrCreatedAt + 1,
            reposterPubkey: reposter,
            reposterPubkeys: [reposter],
          ),
          SubscriptionType.discovery,
        );
      await container
          .read(contentBlocklistRepositoryProvider)
          .blockUser(reposter, ourPubkey: testPubkeyFromSeed(1));
      final subscription = container.listen(
        videoEventsByIdsProvider([older.id]),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await pumpEventQueue();

      expect(subscription.read().value?.map((video) => video.id), [older.id]);
    });

    test('an entry that names no revision shows the older one while the '
        'reposter of the newer one is blocked', () async {
      final reposter = testPubkeyFromSeed(3);
      final older = _video(
        _plainId,
      ).copyWith(eventKind: 34236, addressableDTag: 'edited');
      when(() => nostr.readEvents(any())).thenAnswer(
        (_) async => const QueryResult(events: [], endedBy: QueryEnd.complete),
      );
      container.read(videoEventServiceProvider)
        ..addVideoEventForTesting(older, SubscriptionType.discovery)
        ..addVideoEventForTesting(
          older.copyWith(
            id: _affectedId,
            eventCreatedAt: older.nostrCreatedAt + 1,
            reposterPubkey: reposter,
            reposterPubkeys: [reposter],
          ),
          SubscriptionType.homeFeed,
        );
      await container
          .read(contentBlocklistRepositoryProvider)
          .blockUser(reposter, ourPubkey: testPubkeyFromSeed(1));
      final subscription = container.listen(
        videoEventsByIdsProvider(['34236:$_author:edited']),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await pumpEventQueue();

      expect(subscription.read().value?.map((video) => video.id), [older.id]);
    });

    test('an entry that names no revision does not show an expired older one '
        'while the reposter of the newer one is blocked', () async {
      final reposter = testPubkeyFromSeed(3);
      final older = _video(
        _plainId,
      ).copyWith(eventKind: 34236, addressableDTag: 'edited');
      final expiresAt = DateTime.now().millisecondsSinceEpoch ~/ 1000 - 1;
      when(() => nostr.readEvents(any())).thenAnswer(
        (_) async => const QueryResult(events: [], endedBy: QueryEnd.complete),
      );
      // The pool refuses an event that has expired when it arrives, not one
      // that expires while held, so the expiry is put on a held copy.
      container.read(videoEventServiceProvider)
        ..addVideoEventForTesting(older, SubscriptionType.discovery)
        ..updateVideoEvent(older.copyWith(expirationTimestamp: expiresAt));
      // An open list meets the older revision, expired by now.
      final first = container.listen(byId, (_, _) {});
      addTearDown(first.close);
      await pumpEventQueue();

      container.invalidate(videoEventServiceProvider);
      container
          .read(videoEventServiceProvider)
          .addVideoEventForTesting(
            older.copyWith(
              id: _affectedId,
              eventCreatedAt: older.nostrCreatedAt + 1,
              expirationTimestamp: expiresAt + 3600,
              reposterPubkey: reposter,
              reposterPubkeys: [reposter],
            ),
            SubscriptionType.homeFeed,
          );
      await container
          .read(contentBlocklistRepositoryProvider)
          .blockUser(reposter, ourPubkey: testPubkeyFromSeed(1));
      final subscription = container.listen(
        videoEventsByIdsProvider(['34236:$_author:edited']),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await pumpEventQueue();

      expect(subscription.read().value, isEmpty);
    });

    test('a private list does not lend its archive claim to a public one '
        'once the pool has lost the edit it claimed for', () async {
      // Neither revision is archived. The edit has a Vine's tag and date,
      // which a list read from the relays alone takes for the mark.
      Event revision(int createdAt) => Event(
        _author,
        NIP71VideoKinds.addressableShortVideo,
        [
          ['d', 'classic'],
          ['url', 'https://media.divine.video/classic.mp4'],
          ['m', 'video/mp4'],
          ['platform', 'vine'],
        ],
        '',
        createdAt: createdAt,
      );
      final older = revision(1458771798);
      final edit = revision(1458771799);
      await container
          .read(videoProvenanceFilterServiceProvider)
          .setShowVerifiedOnly(true);
      when(() => nostr.queryEvents(any())).thenAnswer((_) async => [edit]);
      final private = container.listen(
        storedListVideoEventsByIdsProvider(_listId, [edit.id]),
        (_, _) {},
      );
      addTearDown(private.close);
      await pumpEventQueue();
      expect(private.read().value?.map((video) => video.id), [edit.id]);

      container.invalidate(videoEventServiceProvider);
      container
          .read(videoEventServiceProvider)
          .addVideoEvent(
            VideoEvent.fromNostrEvent(older).copyWith(
              proofSummary: const ProofVerificationSummary(
                status: 'verified',
                version: 1,
              ),
            ),
          );
      when(() => nostr.queryEvents(any())).thenAnswer((_) async => const []);
      final public = container.listen(
        videoEventsByIdsProvider([older.id]),
        (_, _) {},
      );
      addTearDown(public.close);
      await pumpEventQueue();

      expect(public.read().value, isEmpty);
    });

    test('an older revision does not lend "could not check" to an edit that '
        'adds a Vine tag', () async {
      // The older revision passes the camera-verified setting by its proof,
      // the edit by neither proof nor mark.
      Event revision(int createdAt, {bool tagged = false}) => Event(
        _author,
        NIP71VideoKinds.addressableShortVideo,
        [
          ['d', 'clip'],
          ['url', 'https://media.divine.video/clip.mp4'],
          ['m', 'video/mp4'],
          if (tagged) ['platform', 'vine'],
        ],
        '',
        createdAt: createdAt,
      );
      final older = revision(1787236269);
      final edit = revision(1787236270, tagged: true);
      container.read(videoEventServiceProvider)
        ..addVideoEventForTesting(
          VideoEvent.fromNostrEvent(older).copyWith(
            proofSummary: const ProofVerificationSummary(
              status: 'verified',
              version: 1,
            ),
            isArchiveVerificationUnknown: true,
          ),
          SubscriptionType.discovery,
        )
        ..addVideoEventForTesting(
          VideoEvent.fromNostrEvent(edit),
          SubscriptionType.profile,
        );
      await container
          .read(videoProvenanceFilterServiceProvider)
          .setShowVerifiedOnly(true);
      final subscription = container.listen(
        videoEventsByIdsProvider([older.id]),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await pumpEventQueue();

      expect(subscription.read().value, isEmpty);
    });

    test('a public list hides an edit that Funnelcake has not checked, though '
        'it could not check the revision before', () async {
      Event revision(int createdAt, String title) => Event(
        _author,
        NIP71VideoKinds.addressableShortVideo,
        [
          ['d', 'unchecked'],
          ['url', 'https://media.divine.video/unchecked.mp4'],
          ['m', 'video/mp4'],
          ['platform', 'vine'],
          ['title', title],
        ],
        '',
        createdAt: createdAt,
      );
      final edit = revision(1787236270, 'Edited');
      when(() => nostr.readEvents(any())).thenAnswer(
        (_) async => const QueryResult(events: [], endedBy: QueryEnd.complete),
      );
      final service = container.read(videoEventServiceProvider)
        ..addVideoEvent(
          VideoEvent.fromNostrEvent(
            revision(1787236269, 'Original'),
          ).copyWith(isArchiveVerificationUnknown: true),
        )
        // As saving an edit of its title does.
        ..updateVideoEvent(VideoEvent.fromNostrEvent(edit));
      expect(service.getVideoEventById(edit.id), isNotNull);
      await container
          .read(videoProvenanceFilterServiceProvider)
          .setShowVerifiedOnly(true);
      final subscription = container.listen(
        videoEventsByIdsProvider([edit.id]),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await pumpEventQueue();

      expect(subscription.read().value, isEmpty);
    });

    test('a private list keeps a pooled Vine from after the Vine years that '
        'Funnelcake could not check', () async {
      final vine = Event(
        _author,
        NIP71VideoKinds.addressableShortVideo,
        [
          ['d', 'later'],
          ['url', 'https://media.divine.video/later.mp4'],
          ['m', 'video/mp4'],
          ['platform', 'vine'],
        ],
        '',
        createdAt: 1787236269,
      );
      container
          .read(videoEventServiceProvider)
          .addVideoEvent(
            VideoEvent.fromNostrEvent(
              vine,
            ).copyWith(isArchiveVerificationUnknown: true),
          );
      await container
          .read(videoProvenanceFilterServiceProvider)
          .setShowVerifiedOnly(true);
      final private = container.listen(
        storedListVideoEventsByIdsProvider(_listId, [vine.id]),
        (_, _) {},
      );
      addTearDown(private.close);
      await pumpEventQueue();

      final shown = private.read().value;
      expect(shown?.map((video) => video.id), [vine.id]);
      expect(shown?.single.countsAsArchiveVine, isTrue);
    });

    group('while the reposter of a newer revision is blocked', () {
      Event revision(int createdAt) => Event(
        _author,
        NIP71VideoKinds.addressableShortVideo,
        [
          ['d', 'clip'],
          ['url', 'https://media.divine.video/clip.mp4'],
          ['m', 'video/mp4'],
        ],
        '',
        createdAt: createdAt,
      );
      final older = VideoEvent.fromNostrEvent(revision(1787236269));
      final edit = revision(1787236270);

      Future<List<String>?> open(String entry) async {
        final reposter = testPubkeyFromSeed(3);
        container.read(videoEventServiceProvider)
          ..addVideoEventForTesting(older, SubscriptionType.profile)
          ..addVideoEventForTesting(
            VideoEvent.fromNostrEvent(edit).copyWith(
              reposterPubkey: reposter,
              reposterPubkeys: [reposter],
            ),
            SubscriptionType.homeFeed,
          );
        await container
            .read(contentBlocklistRepositoryProvider)
            .blockUser(reposter, ourPubkey: testPubkeyFromSeed(1));
        final list = storedListVideoEventsByIdsProvider(_listId, [entry]);
        final subscription = container.listen(list, (_, _) {});
        addTearDown(subscription.close);
        await pumpEventQueue();
        return subscription.read().value?.map((video) => video.id).toList();
      }

      test('an entry that names no revision goes on to the newer one a relay '
          'has', () async {
        when(() => nostr.readEvents(any())).thenAnswer(
          (_) async => QueryResult(events: [edit], endedBy: QueryEnd.complete),
        );

        expect(await open('34236:$_author:clip'), [edit.id]);
      });

      test('an entry that names it by id does not show another one', () async {
        expect(await open(edit.id), isEmpty);
        verify(() => nostr.queryEvents(any()));
      });
    });

    group('a video hidden by a moderation label only we know', () {
      Event clip({String dTag = 'clip', int createdAt = 1787236269}) => Event(
        _author,
        NIP71VideoKinds.addressableShortVideo,
        [
          ['d', dTag],
          ['url', 'https://media.divine.video/clip.mp4'],
          ['m', 'video/mp4'],
        ],
        '',
        createdAt: createdAt,
      );
      final list = storedListVideoEventsByIdsProvider(_listId, [
        '34236:$_author:clip',
      ]);

      QueryResult answer(Event event) =>
          QueryResult(events: [event], endedBy: QueryEnd.complete);

      Future<void> setFlashingLights(ContentFilterPreference preference) =>
          container
              .read(contentFilterServiceProvider)
              .setPreference(ContentLabel.flashingLights, preference);

      /// Opens the list with the labelled video from the pool.
      Future<ProviderSubscription<AsyncValue<List<VideoEvent>>>> open(
        Event event,
      ) async {
        container
            .read(videoEventServiceProvider)
            .addVideoEvent(
              VideoEvent.fromNostrEvent(
                event,
              ).copyWith(moderationLabels: [ContentLabel.flashingLights.value]),
            );
        await setFlashingLights(ContentFilterPreference.show);
        final subscription = container.listen(list, (_, _) {});
        addTearDown(subscription.close);
        await pumpEventQueue();
        expect(subscription.read().value?.single.id, event.id);
        return subscription;
      }

      void verifyAskedRelays() {
        final filters = verify(
          () => nostr.readEvents(captureAny()),
        ).captured.cast<List<Filter>>().expand((read) => read);
        expect(
          filters.where((filter) => filter.d?.contains('clip') ?? false),
          isNotEmpty,
        );
      }

      test('stays hidden when a relay has it without the label', () async {
        final event = clip();
        when(
          () => nostr.readEvents(any()),
        ).thenAnswer((_) async => answer(event));
        final subscription = await open(event);

        await setFlashingLights(ContentFilterPreference.hide);
        await pumpEventQueue();

        verifyAskedRelays();
        expect(subscription.read().value, isEmpty);
      });

      test(
        'is not shown for a moment when a relay has it without the label',
        () async {
          final event = clip();
          when(
            () => nostr.readEvents(any()),
          ).thenAnswer((_) async => answer(event));
          await open(event);
          final shown = <List<String>>[];
          final recording = container.listen(list, (_, next) {
            if (next.isLoading) return;
            shown.add([for (final video in next.requireValue) video.id]);
          });
          addTearDown(recording.close);

          await setFlashingLights(ContentFilterPreference.hide);
          await pumpEventQueue();

          verifyAskedRelays();
          expect(shown, isNotEmpty);
          expect(shown, everyElement(isEmpty));
        },
      );

      test('stays hidden once the pool has lost it', () async {
        final event = clip();
        when(
          () => nostr.readEvents(any()),
        ).thenAnswer((_) async => answer(event));
        final subscription = await open(event);

        container.invalidate(videoEventServiceProvider);
        await setFlashingLights(ContentFilterPreference.hide);
        await pumpEventQueue();
        verifyAskedRelays();
        expect(subscription.read().value, isEmpty);

        container.invalidate(videoEventServiceProvider);
        container.invalidate(list);
        await pumpEventQueue();
        verifyAskedRelays();
        expect(subscription.read().value, isEmpty);
      });

      test('stays hidden when a relay has a newer edit', () async {
        final edit = clip(createdAt: 1787236270);
        when(
          () => nostr.readEvents(any()),
        ).thenAnswer((_) async => answer(edit));
        final subscription = await open(clip());

        await setFlashingLights(ContentFilterPreference.hide);
        await pumpEventQueue();

        verifyAskedRelays();
        expect(subscription.read().value, isEmpty);
      });

      test('stays hidden when an edit arrives while it is read', () async {
        final event = clip();
        final read = Completer<QueryResult>();
        when(() => nostr.readEvents(any())).thenAnswer((_) => read.future);
        final subscription = await open(event);
        await setFlashingLights(ContentFilterPreference.hide);
        await pumpEventQueue();
        verifyAskedRelays();

        final service = container.read(videoEventServiceProvider)
          ..updateVideoEvent(
            VideoEvent.fromNostrEvent(clip(createdAt: 1787236270)),
          );
        expect(service.getVideoEventById(event.id), isNull);
        read.complete(answer(event));
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);
      });

      test('stays hidden when an edit has another label', () async {
        when(
          () => nostr.readEvents(any()),
        ).thenAnswer(
          (_) async => const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
          ),
        );
        final subscription = await open(clip());

        container.invalidate(videoEventServiceProvider);
        container
            .read(videoEventServiceProvider)
            .addVideoEvent(
              VideoEvent.fromNostrEvent(
                clip(createdAt: 1787236270),
              ).copyWith(moderationLabels: ['another-label']),
            );
        await setFlashingLights(ContentFilterPreference.hide);
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);
      });

      test('is hidden from the start when the pool also has an edit without '
          'the label', () async {
        when(
          () => nostr.readEvents(any()),
        ).thenAnswer(
          (_) async => const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
          ),
        );
        await setFlashingLights(ContentFilterPreference.hide);
        final service = container.read(videoEventServiceProvider);
        final labelled = VideoEvent.fromNostrEvent(
          clip(),
        ).copyWith(moderationLabels: [ContentLabel.flashingLights.value]);
        final edit = VideoEvent.fromNostrEvent(clip(createdAt: 1787236270));
        service
          ..addVideoEvent(labelled)
          ..addVideoEvent(edit);
        expect(
          service.discoveryVideos.map((video) => video.id),
          unorderedEquals([labelled.id, edit.id]),
        );
        final subscription = container.listen(list, (_, _) {});
        addTearDown(subscription.close);
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);
      });

      test('stays hidden when the open list goes on from the relays', () async {
        final event = clip();
        when(
          () => nostr.readEvents(any()),
        ).thenAnswer((_) async => answer(event));
        container
            .read(videoEventServiceProvider)
            .addVideoEvent(
              VideoEvent.fromNostrEvent(
                event,
              ).copyWith(moderationLabels: [ContentLabel.flashingLights.value]),
            );
        await setFlashingLights(ContentFilterPreference.show);
        final discovered = container.listen(
          videoEventsByIdsProvider(['34236:$_author:clip']),
          (_, _) {},
        );
        addTearDown(discovered.close);
        await pumpEventQueue();
        expect(discovered.read().value?.single.id, event.id);

        container.invalidate(videoEventServiceProvider);
        await setFlashingLights(ContentFilterPreference.hide);
        await pumpEventQueue();
        // Following the list does this.
        final followed = container.listen(list, (_, _) {});
        addTearDown(followed.close);
        discovered.close();
        await pumpEventQueue();

        verifyAskedRelays();
        expect(followed.read().value, isEmpty);
      });

      test('stays hidden when only the relay copy has a d-tag', () async {
        final event = clip();
        when(() => nostr.queryEvents(any())).thenAnswer((_) async => [event]);
        final pooled = _video(event.id).copyWith(
          eventKind: event.kind,
          moderationLabels: [ContentLabel.flashingLights.value],
        );
        expect(
          ListVideoOrder.addressOf(pooled),
          isNot(ListVideoOrder.addressOf(VideoEvent.fromNostrEvent(event))),
        );
        container.read(videoEventServiceProvider).addVideoEvent(pooled);
        await setFlashingLights(ContentFilterPreference.show);
        final subscription = container.listen(
          storedListVideoEventsByIdsProvider(_listId, [event.id]),
          (_, _) {},
        );
        addTearDown(subscription.close);
        await pumpEventQueue();
        expect(subscription.read().value?.single.id, event.id);

        container.invalidate(videoEventServiceProvider);
        await setFlashingLights(ContentFilterPreference.hide);
        await pumpEventQueue();

        verify(() => nostr.queryEvents(any()));
        expect(subscription.read().value, isEmpty);
      });

      test('hides an older revision by its edit when a later copy of it has no '
          'd-tag', () async {
        final older = clip();
        final service = container.read(videoEventServiceProvider)
          ..addVideoEventForTesting(
            VideoEvent.fromNostrEvent(older),
            SubscriptionType.discovery,
          )
          ..addVideoEventForTesting(
            VideoEvent.fromNostrEvent(
              clip(createdAt: 1787236270),
            ).copyWith(moderationLabels: [ContentLabel.flashingLights.value]),
            SubscriptionType.homeFeed,
          );
        await setFlashingLights(ContentFilterPreference.show);
        final subscription = container.listen(
          storedListVideoEventsByIdsProvider(_listId, [older.id]),
          (_, _) {},
        );
        addTearDown(subscription.close);
        await pumpEventQueue();
        expect(subscription.read().value?.single.id, older.id);

        container.invalidate(videoEventServiceProvider);
        final replaced = container.read(videoEventServiceProvider)
          ..addVideoEvent(_video(older.id).copyWith(eventKind: older.kind));
        expect(replaced, isNot(same(service)));
        expect(replaced.discoveryVideos, hasLength(1));
        await setFlashingLights(ContentFilterPreference.hide);
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);
      });

      test('does not hide a video whose d-tag differs only in case', () async {
        when(
          () => nostr.readEvents(any()),
        ).thenAnswer(
          (_) async => const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
          ),
        );
        await setFlashingLights(ContentFilterPreference.hide);
        final other = clip(dTag: 'Clip');
        container.read(videoEventServiceProvider)
          ..addVideoEvent(
            VideoEvent.fromNostrEvent(
              clip(),
            ).copyWith(moderationLabels: [ContentLabel.flashingLights.value]),
          )
          ..addVideoEvent(VideoEvent.fromNostrEvent(other));
        final subscription = container.listen(
          storedListVideoEventsByIdsProvider(_listId, [
            '34236:$_author:clip',
            '34236:$_author:Clip',
          ]),
          (_, _) {},
        );
        addTearDown(subscription.close);
        await pumpEventQueue();

        expect(subscription.read().value?.map((video) => video.id), [other.id]);
      });
    });

    group('a video whose proof the server rejected', () {
      // The tag alone earns nothing: only the server's verdict counts.
      Event revision({
        required int createdAt,
        String file = 'clip',
        bool tagged = true,
      }) => Event(
        _author,
        NIP71VideoKinds.addressableShortVideo,
        [
          ['d', 'clip'],
          ['url', 'https://media.divine.video/$file.mp4'],
          ['m', 'video/mp4'],
          if (tagged) ['verification', 'verified_web'],
        ],
        '',
        createdAt: createdAt,
      );
      final older = revision(createdAt: 1787236269);

      VideoEvent judged(Event event, String status, {DateTime? checkedAt}) =>
          VideoEvent.fromNostrEvent(event).copyWith(
            proofSummary: ProofVerificationSummary(
              status: status,
              version: 1,
              checkedAt: checkedAt,
            ),
          );

      Future<ProviderSubscription<AsyncValue<List<VideoEvent>>>> open(
        String entry,
      ) async {
        final subscription = container.listen(
          storedListVideoEventsByIdsProvider(_listId, [entry]),
          (_, _) {},
        );
        addTearDown(subscription.close);
        await pumpEventQueue();
        return subscription;
      }

      Future<void> showVerifiedOnly() => container
          .read(videoProvenanceFilterServiceProvider)
          .setShowVerifiedOnly(true);

      test('stays hidden behind a newer revision that passed', () async {
        when(() => nostr.queryEvents(any())).thenAnswer((_) async => [older]);
        final newer = revision(createdAt: 1787236270, file: 'other');
        container.read(videoEventServiceProvider)
          ..addVideoEvent(judged(older, 'failed'))
          ..addVideoEvent(judged(newer, 'verified'));
        final subscription = await open(older.id);
        expect(subscription.read().value?.single.id, older.id);

        container.invalidate(videoEventServiceProvider);
        await showVerifiedOnly();
        await pumpEventQueue();

        verify(() => nostr.queryEvents(any()));
        expect(subscription.read().value, isEmpty);
      });

      for (final latestLast in [true, false]) {
        test('hides an edit nobody has judged by the latest verdict on its '
            'file, met ${latestLast ? 'last' : 'first'}', () async {
          when(() => nostr.readEvents(any())).thenAnswer(
            (_) async =>
                const QueryResult(events: [], endedBy: QueryEnd.complete),
          );
          final verdicts = [
            judged(older, 'verified'),
            judged(revision(createdAt: 1787236270), 'failed'),
          ];
          final edit = revision(createdAt: 1787236271);
          container.read(videoEventServiceProvider)
            ..addVideoEventForTesting(
              VideoEvent.fromNostrEvent(edit),
              SubscriptionType.discovery,
            )
            ..addVideoEventForTesting(
              verdicts[latestLast ? 0 : 1],
              SubscriptionType.homeFeed,
            )
            ..addVideoEventForTesting(
              verdicts[latestLast ? 1 : 0],
              SubscriptionType.profile,
            );
          final subscription = await open('34236:$_author:clip');
          expect(subscription.read().value?.single.id, edit.id);

          await showVerifiedOnly();
          await pumpEventQueue();

          expect(subscription.read().value, isEmpty);
        });
      }

      for (final status in ['present', 'unknown']) {
        test('hides an edit by the latest verdict on its file while the server '
            'answers "$status"', () async {
          when(() => nostr.readEvents(any())).thenAnswer(
            (_) async =>
                const QueryResult(events: [], endedBy: QueryEnd.complete),
          );
          final edit = revision(createdAt: 1787236271);
          container.read(videoEventServiceProvider)
            ..addVideoEventForTesting(
              judged(older, 'failed'),
              SubscriptionType.discovery,
            )
            ..addVideoEventForTesting(
              judged(revision(createdAt: 1787236270), status),
              SubscriptionType.homeFeed,
            )
            ..addVideoEventForTesting(
              judged(edit, status),
              SubscriptionType.profile,
            );
          final subscription = await open('34236:$_author:clip');
          expect(subscription.read().value?.single.id, edit.id);

          await showVerifiedOnly();
          await pumpEventQueue();

          expect(subscription.read().value, isEmpty);
        });
      }

      for (final rejectedIn in [
        SubscriptionType.discovery,
        SubscriptionType.profile,
      ]) {
        for (final (dates, rejectedAt, otherAt) in [
          ('neither is dated', null, null),
          (
            'both are as old',
            DateTime.utc(2026, 12),
            DateTime.utc(2026, 12),
          ),
          (
            'the other has a later answer without a verdict',
            DateTime.utc(2026, 12),
            DateTime.utc(2026, 12, 2),
          ),
        ]) {
          test(
            'stays hidden when only its ${rejectedIn.name} copy says so and '
            '$dates',
            () async {
              when(() => nostr.readEvents(any())).thenAnswer(
                (_) async =>
                    const QueryResult(events: [], endedBy: QueryEnd.complete),
              );
              final service = container.read(videoEventServiceProvider);
              for (final type in [
                SubscriptionType.discovery,
                SubscriptionType.profile,
              ]) {
                service.addVideoEventForTesting(
                  judged(
                    older,
                    type == rejectedIn ? 'failed' : 'present',
                    checkedAt: type == rejectedIn ? rejectedAt : otherAt,
                  ),
                  type,
                );
              }
              final subscription = await open('34236:$_author:clip');
              expect(subscription.read().value?.single.id, older.id);

              await showVerifiedOnly();
              await pumpEventQueue();

              expect(subscription.read().value, isEmpty);
            },
          );
        }
      }

      for (final rejectedIn in [
        SubscriptionType.discovery,
        SubscriptionType.profile,
      ]) {
        for (final (dates, rejectedAt, acceptedAt, isShown) in [
          ('neither is dated', null, null, false),
          (
            'both are as old',
            DateTime.utc(2026, 12),
            DateTime.utc(2026, 12),
            false,
          ),
          (
            'the rejection is later',
            DateTime.utc(2026, 12, 2),
            DateTime.utc(2026, 12),
            false,
          ),
          (
            'the acceptance is later',
            DateTime.utc(2026, 12),
            DateTime.utc(2026, 12, 2),
            true,
          ),
        ]) {
          test(
            '${isShown ? 'is shown' : 'stays hidden'} when its '
            '${rejectedIn.name} copy says so, the other says it passed and '
            '$dates',
            () async {
              when(() => nostr.readEvents(any())).thenAnswer(
                (_) async =>
                    const QueryResult(events: [], endedBy: QueryEnd.complete),
              );
              final service = container.read(videoEventServiceProvider);
              for (final type in [
                SubscriptionType.discovery,
                SubscriptionType.profile,
              ]) {
                service.addVideoEventForTesting(
                  judged(
                    older,
                    type == rejectedIn ? 'failed' : 'verified',
                    checkedAt: type == rejectedIn ? rejectedAt : acceptedAt,
                  ),
                  type,
                );
              }
              final subscription = await open('34236:$_author:clip');
              expect(subscription.read().value?.single.id, older.id);

              await showVerifiedOnly();
              await pumpEventQueue();

              expect(subscription.read().value?.map((video) => video.id), [
                if (isShown) older.id,
              ]);
            },
          );
        }
      }

      // An undated rejection stands against any acceptance, so it outlasts a
      // dated one, and a dated acceptance outlasts an undated one: whichever
      // feed has which copy, the answer is the same.
      for (final (copies, isShown) in [
        (
          [
            ('a rejection on December 1', 'failed', DateTime.utc(2026, 12)),
            ('an undated rejection', 'failed', null),
            (
              'an acceptance on December 2',
              'verified',
              DateTime.utc(2026, 12, 2),
            ),
          ],
          false,
        ),
        (
          [
            ('an undated acceptance', 'verified', null),
            (
              'an acceptance on December 2',
              'verified',
              DateTime.utc(2026, 12, 2),
            ),
            ('a rejection on December 1', 'failed', DateTime.utc(2026, 12)),
          ],
          true,
        ),
      ]) {
        final feeds = [
          SubscriptionType.discovery,
          SubscriptionType.homeFeed,
          SubscriptionType.profile,
        ];
        for (final order in [
          [0, 1, 2],
          [0, 2, 1],
          [1, 0, 2],
          [1, 2, 0],
          [2, 0, 1],
          [2, 1, 0],
        ]) {
          final met = [for (final index in order) copies[index].$1].join(', ');
          test('${isShown ? 'is shown' : 'stays hidden'} when its copies say, '
              'feed by feed, $met', () async {
            when(() => nostr.readEvents(any())).thenAnswer(
              (_) async =>
                  const QueryResult(events: [], endedBy: QueryEnd.complete),
            );
            final service = container.read(videoEventServiceProvider);
            for (final (feed, copy) in order.indexed) {
              final (_, status, checkedAt) = copies[copy];
              service.addVideoEventForTesting(
                judged(older, status, checkedAt: checkedAt),
                feeds[feed],
              );
            }
            final expected = [if (isShown) older.id];
            await showVerifiedOnly();
            final subscription = await open('34236:$_author:clip');
            expect(
              subscription.read().value?.map((video) => video.id),
              expected,
            );

            // Each read looks at the pool again.
            container.invalidate(storedListVideoEventsByIdsProvider);
            await pumpEventQueue();

            expect(
              subscription.read().value?.map((video) => video.id),
              expected,
            );
          });
        }
      }

      // Only a verdict counts, so an edit nobody has judged stays hidden
      // whatever its file; the server's own answer on it decides.
      test('does not hide a verified edit with another file', () async {
        when(() => nostr.readEvents(any())).thenAnswer(
          (_) async =>
              const QueryResult(events: [], endedBy: QueryEnd.complete),
        );
        final edit = revision(createdAt: 1787236270, file: 'other');
        container.read(videoEventServiceProvider)
          ..addVideoEventForTesting(
            judged(older, 'failed'),
            SubscriptionType.discovery,
          )
          ..addVideoEventForTesting(
            judged(edit, 'verified'),
            SubscriptionType.profile,
          );
        await showVerifiedOnly();
        final subscription = await open('34236:$_author:clip');

        expect(subscription.read().value?.map((video) => video.id), [edit.id]);
      });

      test('stays hidden when another pooled copy lacks the verdict', () async {
        when(() => nostr.queryEvents(any())).thenAnswer((_) async => const []);
        final newer = revision(createdAt: 1787236270, file: 'other');
        container.read(videoEventServiceProvider)
          ..addVideoEventForTesting(
            VideoEvent.fromNostrEvent(older),
            SubscriptionType.homeFeed,
          )
          ..addVideoEventForTesting(
            judged(older, 'failed'),
            SubscriptionType.profile,
          )
          ..addVideoEventForTesting(
            judged(newer, 'verified'),
            SubscriptionType.profile,
          );
        final subscription = await open(older.id);
        expect(subscription.read().value?.single.id, older.id);

        await showVerifiedOnly();
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);
      });

      test('comes back once the server has accepted an edit of it', () async {
        when(() => nostr.readEvents(any())).thenAnswer(
          (_) async =>
              const QueryResult(events: [], endedBy: QueryEnd.complete),
        );
        final edit = revision(createdAt: 1787236270);
        final service = container.read(videoEventServiceProvider)
          ..addVideoEvent(
            judged(
              older,
              'failed',
              checkedAt: DateTime.utc(2026, 12, 2),
            ),
          )
          ..addVideoEventForTesting(
            VideoEvent.fromNostrEvent(edit),
            SubscriptionType.profile,
          );
        await showVerifiedOnly();
        final subscription = await open('34236:$_author:clip');
        expect(subscription.read().value, isEmpty);

        service.addVideoEventForTesting(
          judged(edit, 'verified', checkedAt: DateTime.utc(2026, 12)),
          SubscriptionType.homeFeed,
        );
        container.invalidate(storedListVideoEventsByIdsProvider);
        await pumpEventQueue();

        expect(subscription.read().value?.map((video) => video.id), [edit.id]);
      });

      test('stays hidden when a relay has an edit of the same file', () async {
        final edit = revision(createdAt: 1787236270);
        when(() => nostr.readEvents(any())).thenAnswer(
          (_) async => QueryResult(events: [edit], endedBy: QueryEnd.complete),
        );
        container
            .read(videoEventServiceProvider)
            .addVideoEvent(judged(older, 'failed'));
        final subscription = await open('34236:$_author:clip');
        expect(subscription.read().value?.single.id, older.id);

        container.invalidate(videoEventServiceProvider);
        await showVerifiedOnly();
        await pumpEventQueue();

        verify(() => nostr.readEvents(any()));
        expect(subscription.read().value, isEmpty);
      });

      test('an accepted one does not pass an edit nobody has judged', () async {
        when(() => nostr.readEvents(any())).thenAnswer(
          (_) async =>
              const QueryResult(events: [], endedBy: QueryEnd.complete),
        );
        final edit = revision(createdAt: 1787236270, tagged: false);
        container.read(videoEventServiceProvider)
          ..addVideoEventForTesting(
            judged(older, 'verified'),
            SubscriptionType.discovery,
          )
          ..addVideoEventForTesting(
            VideoEvent.fromNostrEvent(edit),
            SubscriptionType.profile,
          );
        final subscription = await open('34236:$_author:clip');
        expect(subscription.read().value?.single.id, edit.id);

        await showVerifiedOnly();
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);
      });
    });

    for (final archivedIn in [
      SubscriptionType.discovery,
      SubscriptionType.profile,
    ]) {
      test('an archived Vine passes the camera-verified setting when only the '
          '${archivedIn.name} copy says it is one', () async {
        when(() => nostr.readEvents(any())).thenAnswer(
          (_) async =>
              const QueryResult(events: [], endedBy: QueryEnd.complete),
        );
        final service = container.read(videoEventServiceProvider);
        final vine = _video(_affectedId, verified: false);
        for (final type in [
          SubscriptionType.discovery,
          SubscriptionType.profile,
        ]) {
          service.addVideoEventForTesting(
            vine.copyWith(isVerifiedArchive: type == archivedIn),
            type,
          );
        }
        await container
            .read(videoProvenanceFilterServiceProvider)
            .setShowVerifiedOnly(true);
        final subscription = container.listen(
          storedListVideoEventsByIdsProvider(_listId, [
            ListVideoOrder.addressOf(vine)!.toAString(),
          ]),
          (_, _) {},
        );
        addTearDown(subscription.close);
        await pumpEventQueue();

        expect(subscription.read().value?.map((video) => video.id), [vine.id]);
      });
    }

    group('a hidden edit that arrives while a list is read', () {
      Event clip(String dTag, {int createdAt = 1787236269}) => Event(
        _author,
        NIP71VideoKinds.addressableShortVideo,
        [
          ['d', dTag],
          ['url', 'https://media.divine.video/$dTag.mp4'],
          ['m', 'video/mp4'],
        ],
        '',
        createdAt: createdAt,
      );
      final list = storedListVideoEventsByIdsProvider(_listId, [
        '34236:$_author:shown',
        '34236:$_author:missing',
      ]);
      late Completer<QueryResult> read;

      setUp(() async {
        read = Completer();
        when(() => nostr.readEvents(any())).thenAnswer((_) => read.future);
        await container
            .read(contentFilterServiceProvider)
            .setPreference(
              ContentLabel.flashingLights,
              ContentFilterPreference.hide,
            );
      });

      Future<ProviderSubscription<AsyncValue<List<VideoEvent>>>> open() async {
        final subscription = container.listen(list, (_, _) {});
        addTearDown(subscription.close);
        await pumpEventQueue();
        return subscription;
      }

      void addHiddenEdit(String dTag) => container
          .read(videoEventServiceProvider)
          .addVideoEvent(
            VideoEvent.fromNostrEvent(
              clip(dTag, createdAt: 1787236270),
            ).copyWith(
              contentWarningLabels: [ContentLabel.flashingLights.value],
            ),
          );

      for (final (found, events) in [
        ('nothing', <Event>[]),
        ('the other video', [clip('missing')]),
      ]) {
        test('takes its video off when the read finds $found', () async {
          final shown = clip('shown');
          container
              .read(videoEventServiceProvider)
              .addVideoEvent(VideoEvent.fromNostrEvent(shown));
          final subscription = await open();
          expect(subscription.read().value?.single.id, shown.id);

          addHiddenEdit('shown');
          read.complete(
            QueryResult(events: events, endedBy: QueryEnd.complete),
          );
          await pumpEventQueue();

          expect(subscription.read().value?.map((video) => video.id), [
            for (final event in events) event.id,
          ]);
        });
      }

      test('takes its video off before showing what the read finds', () async {
        container
            .read(videoEventServiceProvider)
            .addVideoEvent(VideoEvent.fromNostrEvent(clip('shown')));
        final subscription = await open();
        expect(subscription.read().value, hasLength(1));
        final shown = <List<String>>[];
        final recording = container.listen(
          list,
          (_, next) =>
              shown.add([for (final video in next.requireValue) video.id]),
        );
        addTearDown(recording.close);

        final found = clip('missing');
        addHiddenEdit('shown');
        read.complete(QueryResult(events: [found], endedBy: QueryEnd.complete));
        await pumpEventQueue();

        expect(shown, isNotEmpty);
        expect(shown, everyElement([found.id]));
      });

      test('takes its video off when the read fails', () async {
        final readById = Completer<List<Event>>();
        when(
          () => nostr.queryEvents(any()),
        ).thenAnswer((_) => readById.future);
        final other = clip('other');
        container.read(videoEventServiceProvider)
          ..addVideoEvent(VideoEvent.fromNostrEvent(clip('shown')))
          ..addVideoEvent(VideoEvent.fromNostrEvent(other));
        final subscription = container.listen(
          storedListVideoEventsByIdsProvider(_listId, [
            '34236:$_author:shown',
            '34236:$_author:other',
            _plainId,
          ]),
          (_, _) {},
        );
        addTearDown(subscription.close);
        await pumpEventQueue();
        expect(subscription.read().value, hasLength(2));

        addHiddenEdit('shown');
        readById.completeError(Exception('offline'));
        await pumpEventQueue();

        expect(subscription.read().hasError, isFalse);
        expect(subscription.read().value?.map((video) => video.id), [other.id]);
      });

      test('takes its video off from the pool that signing in made', () async {
        container
            .read(videoEventServiceProvider)
            .addVideoEvent(VideoEvent.fromNostrEvent(clip('shown')));
        final subscription = await open();
        expect(subscription.read().value, hasLength(1));

        container.invalidate(videoEventServiceProvider);
        addHiddenEdit('shown');
        read.complete(
          const QueryResult(events: [], endedBy: QueryEnd.complete),
        );
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);
      });

      test('takes its video off when the feeds refuse the edit', () async {
        final service = container.read(videoEventServiceProvider)
          ..addVideoEvent(VideoEvent.fromNostrEvent(clip('shown')));
        final subscription = await open();
        expect(subscription.read().value, hasLength(1));

        final edit = clip('shown', createdAt: 1787236270);
        service.handleEventForTesting(
          Event(
            edit.pubkey,
            edit.kind,
            [
              ...edit.tags,
              ['content-warning', ContentLabel.flashingLights.value],
            ],
            '',
            createdAt: edit.createdAt,
          ),
          SubscriptionType.homeFeed,
        );
        expect(service.homeFeedVideos, isEmpty);
        read.complete(
          const QueryResult(events: [], endedBy: QueryEnd.complete),
        );
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);
      });

      test('takes its video off when only a hashtag feed has it', () async {
        final service = container.read(videoEventServiceProvider)
          ..addVideoEvent(VideoEvent.fromNostrEvent(clip('shown')));
        final subscription = await open();
        expect(subscription.read().value, hasLength(1));

        service.addVideoEventForTesting(
          VideoEvent.fromNostrEvent(
            clip('shown', createdAt: 1787236270),
          ).copyWith(
            contentWarningLabels: [ContentLabel.flashingLights.value],
          ),
          SubscriptionType.hashtag,
        );
        expect(service.getVideos(SubscriptionType.hashtag), hasLength(1));
        read.complete(
          const QueryResult(events: [], endedBy: QueryEnd.complete),
        );
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);
      });

      test('keeps an older revision named by its id out after signing in '
          'has emptied the pool', () async {
        final older = clip('missing');
        final readById = Completer<List<Event>>();
        when(
          () => nostr.queryEvents(any()),
        ).thenAnswer((_) => readById.future);
        addHiddenEdit('missing');
        final subscription = container.listen(
          storedListVideoEventsByIdsProvider(_listId, [older.id]),
          (_, _) {},
        );
        addTearDown(subscription.close);
        await pumpEventQueue();

        container.invalidate(videoEventServiceProvider);
        readById.complete([older]);
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);
      });

      test('keeps the older revision out that the read finds', () async {
        final subscription = await open();

        addHiddenEdit('missing');
        read.complete(
          QueryResult(events: [clip('missing')], endedBy: QueryEnd.complete),
        );
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);
      });
    });

    test('videoEventsByIds is unsettled again while a changed setting makes it '
        'read once more', () async {
      final reads = <Completer<List<Event>>>[];
      when(() => nostr.queryEvents(any())).thenAnswer((_) {
        reads.add(Completer());
        return reads.last.future;
      });
      final subscription = container.listen(byId, (_, _) {});
      addTearDown(subscription.close);
      bool isSettled() => container.read(videoEventsByIdsSettledProvider(_ids));

      await pumpEventQueue();
      reads.single.complete(const []);
      await pumpEventQueue();
      expect(isSettled(), isTrue);

      await container
          .read(videoProvenanceFilterServiceProvider)
          .setShowVerifiedOnly(true);
      await pumpEventQueue();
      expect(reads, hasLength(2));
      expect(isSettled(), isFalse);
      reads.last.complete(const []);
    });

    test('videoEventsByIds stays unsettled when a setting changes just as a '
        'read ends', () async {
      final reads = <Completer<List<Event>>>[];
      when(() => nostr.queryEvents(any())).thenAnswer((_) {
        reads.add(Completer());
        return reads.last.future;
      });
      final subscription = container.listen(byId, (_, _) {});
      addTearDown(subscription.close);

      await pumpEventQueue();
      reads.single.complete(const []);
      final changed = container
          .read(videoProvenanceFilterServiceProvider)
          .setShowVerifiedOnly(true);
      await pumpEventQueue();
      await changed;

      expect(reads, hasLength(2));
      expect(container.read(videoEventsByIdsSettledProvider(_ids)), isFalse);
      reads.last.complete(const []);
    });

    test('a loaded list survives the video service being replaced', () async {
      // Finishing sign-in does this and empties the pool, then the block list
      // syncs. Neither may shrink a list under an open player while it is read.
      container.read(videoEventServiceProvider)
        ..addVideoEvent(_video(_plainId))
        ..addVideoEvent(_video(_affectedId));
      final shown = <List<String>>[];
      final subscription = container.listen(byId, (_, next) {
        if (next case AsyncData(:final value)) {
          shown.add([for (final video in value) video.id]);
        }
      });
      addTearDown(subscription.close);
      await pumpEventQueue();

      container.invalidate(videoEventServiceProvider);
      await pumpEventQueue();

      expect(
        container.read(videoEventServiceProvider).discoveryVideos,
        isEmpty,
      );
      final read = Completer<List<Event>>();
      when(() => nostr.queryEvents(any())).thenAnswer((_) => read.future);
      container.read(blocklistVersionProvider.notifier).increment();
      await pumpEventQueue();

      expect(shown, hasLength(greaterThan(1)));
      expect(shown, everyElement(_ids));
      read.complete(const []);
    });

    test('a video edited since stays while its old id is read again', () async {
      final original = _video(
        _affectedId,
      ).copyWith(eventKind: 34236, addressableDTag: 'clip', vineId: 'clip');
      final service = container.read(videoEventServiceProvider)
        ..addVideoEvent(original);
      final list = videoEventsByIdsProvider([_affectedId]);
      final shown = <List<String>>[];
      final subscription = container.listen(list, (_, next) {
        if (next.isLoading) return;
        shown.add([for (final video in next.requireValue) video.id]);
      });
      addTearDown(subscription.close);
      await pumpEventQueue();
      expect(shown.last, [_affectedId]);

      service.updateVideoEvent(
        original.copyWith(
          id: '4' * 64,
          eventCreatedAt: original.nostrCreatedAt + 1,
        ),
      );
      expect(service.getVideoEventById(_affectedId), isNull);
      shown.clear();
      final read = Completer<List<Event>>();
      when(() => nostr.queryEvents(any())).thenAnswer((_) => read.future);
      container.read(blocklistVersionProvider.notifier).increment();
      await pumpEventQueue();

      expect(shown, isNotEmpty);
      expect(shown, everyElement([_affectedId]));
      read.complete(const []);
    });

    test(
      'a list given other videos keeps loading until they are read',
      () async {
        container
            .read(videoEventServiceProvider)
            .addVideoEvent(_video(_plainId));
        listIds = [_plainId];
        final shown = <List<String>>[];
        final subscription = container.listen(curated, (_, next) {
          if (next.isLoading) return;
          shown.add([for (final video in next.requireValue) video.id]);
        });
        addTearDown(subscription.close);
        await pumpEventQueue();
        expect(shown.last, [_plainId]);

        shown.clear();
        listIds = [_affectedId];
        final read = Completer<List<Event>>();
        when(() => nostr.queryEvents(any())).thenAnswer((_) => read.future);
        container.invalidate(curatedListVideosProvider(_listId));
        await pumpEventQueue();
        expect(shown, isEmpty);

        read.complete(const []);
        await pumpEventQueue();
        expect(shown, [isEmpty]);
      },
    );

    group('an archived Vine, which only Funnelcake marks as one', () {
      final vine = Event(
        _author,
        NIP71VideoKinds.addressableShortVideo,
        [
          ['d', 'classic'],
          ['url', 'https://media.divine.video/classic.mp4'],
          ['m', 'video/mp4'],
          ['platform', 'vine'],
        ],
        '',
        createdAt: 1458771798,
      );
      final coordinate = '${vine.kind}:$_author:classic';
      final untagged = Event(
        _author,
        vine.kind,
        vine.tags.where((tag) => tag.first != 'platform').toList(),
        '',
        createdAt: vine.createdAt,
      );

      VideoStats answer(
        Event event, {
        List<String> labels = const [],
        bool archived = true,
        bool isChecked = true,
      }) => VideoStats.fromJson({
        'id': event.id,
        'pubkey': _author,
        'created_at': event.createdAt,
        'kind': event.kind,
        'd_tag': event.tags.firstWhere((tag) => tag.first == 'd')[1],
        'title': 'A classic',
        'thumbnail': 'https://media.divine.video/classic.jpg',
        'video_url': event.tags.firstWhere((tag) => tag.first == 'url')[1],
        if (event.tags.any((tag) => tag.first == 'platform'))
          'platform': 'vine',
        'verified_archive': archived,
        'archive_provenance_available': isChecked,
        'moderation_labels': labels,
      });

      setUp(() {
        container
            .read(nostrSessionProvider.notifier)
            .update(NostrSessionReadiness.identityKnown(pubkey: _viewer));
        when(() => nostr.queryEvents(any())).thenAnswer((_) async => [vine]);
        when(() => nostr.readEvents(any())).thenAnswer(
          (_) async => QueryResult(events: [vine], endedBy: QueryEnd.complete),
        );
        when(() => funnelcake.isAvailable).thenReturn(true);
        when(
          () => funnelcake.getVideosByIds([vine.id]),
        ).thenAnswer((_) async => [answer(vine)]);
      });

      void storeList(CuratedList list) {
        listIds = list.videoEventIds;
        when(() => listService.getListById(_listId)).thenReturn(list);
      }

      final now = DateTime.utc(2026, 4, 20, 12);
      final ownList = CuratedList(
        id: _listId,
        name: 'Old Vines',
        pubkey: _viewer,
        videoEventIds: [vine.id],
        createdAt: now,
        updatedAt: now,
        nostrEventId: '3' * 64,
      );
      final privateList = ownList.copyWith(isPublic: false);

      Future<List<VideoEvent>?> open() async {
        final subscription = container.listen(curated, (_, _) {});
        addTearDown(subscription.close);
        await pumpEventQueue();
        return subscription.read().value;
      }

      for (final (whose, list) in [
        ("the viewer's public list", ownList),
        (
          'a followed list stored without its event',
          ownList.copyWith(pubkey: _author, clearNostrEventId: true),
        ),
      ]) {
        test('stays on the page of $whose, with its label, when only '
            'camera-verified videos show', () async {
          storeList(list);
          await container
              .read(videoProvenanceFilterServiceProvider)
              .setShowVerifiedOnly(true);

          final shown = await open();

          expect(shown?.map((video) => video.id), [vine.id]);
          expect(shown?.single.isClassicVine, isTrue);
        });
      }

      test('gets its label on the page of a public list when a relay copy '
          'was loaded first', () async {
        storeList(ownList);
        container
            .read(videoEventServiceProvider)
            .addVideoEvent(VideoEvent.fromNostrEvent(vine));

        final shown = await open();

        expect(shown?.map((video) => video.id), [vine.id]);
        expect(shown?.single.isClassicVine, isTrue);
      });

      test('without a platform tag gets its label on the page of a public '
          'list when a relay copy was loaded first', () async {
        storeList(ownList.copyWith(videoEventIds: [untagged.id]));
        when(
          () => funnelcake.getVideosByIds([untagged.id]),
        ).thenAnswer((_) async => [answer(untagged)]);
        container
            .read(videoEventServiceProvider)
            .addVideoEvent(VideoEvent.fromNostrEvent(untagged));

        final shown = await open();

        expect(shown?.map((video) => video.id), [untagged.id]);
        expect(shown?.single.isClassicVine, isTrue);
      });

      group('that Funnelcake labels for flashing lights, loaded first as a '
          'relay copy without that label,', () {
        final edit = Event(
          _author,
          vine.kind,
          [
            ...vine.tags,
            ['title', 'Edited'],
          ],
          '',
          createdAt: vine.createdAt + 1,
        );

        for (final (named, ref, answered) in [
          ('by id', vine.id, vine),
          ('by address', coordinate, vine),
          ('by address, in a later edit', coordinate, edit),
        ]) {
          Future<List<VideoEvent>?> openWith(
            ContentFilterPreference preference,
          ) async {
            storeList(ownList.copyWith(videoEventIds: [ref]));
            Future<List<VideoStats>> read(_) async => [
              answer(answered, labels: [ContentLabel.flashingLights.value]),
            ];
            when(() => funnelcake.getVideosByIds(any())).thenAnswer(read);
            when(
              () => funnelcake.getVideosByCoordinates(any()),
            ).thenAnswer(read);
            await container
                .read(contentFilterServiceProvider)
                .setPreference(ContentLabel.flashingLights, preference);
            container
                .read(videoEventServiceProvider)
                .addVideoEvent(VideoEvent.fromNostrEvent(vine));
            return open();
          }

          test('leaves the page of a public list that names it $named when '
              'the viewer hides those', () async {
            expect(await openWith(ContentFilterPreference.hide), isEmpty);
          });

          test('stays on the page of a public list that names it $named when '
              'the viewer allows those', () async {
            final shown = await openWith(ContentFilterPreference.show);

            expect(shown?.map((video) => video.id), [answered.id]);
            expect(shown?.single.isClassicVine, isTrue);
          });
        }

        test('is not shown for a moment when the list is read again and the '
            'viewer hides those', () async {
          storeList(ownList);
          when(() => funnelcake.getVideosByIds(any())).thenAnswer(
            (_) async => [
              answer(vine, labels: [ContentLabel.flashingLights.value]),
            ],
          );
          await container
              .read(contentFilterServiceProvider)
              .setPreference(
                ContentLabel.flashingLights,
                ContentFilterPreference.hide,
              );
          container
              .read(videoEventServiceProvider)
              .addVideoEvent(VideoEvent.fromNostrEvent(vine));
          expect(await open(), isEmpty);
          final shown = <List<String>>[];
          final recording = container.listen(curated, (_, next) {
            if (next.isLoading) return;
            shown.add([for (final video in next.requireValue) video.id]);
          });
          addTearDown(recording.close);

          container.invalidate(curated);
          await pumpEventQueue();

          expect(shown, isNotEmpty);
          expect(shown, everyElement(isEmpty));
        });
      });

      // Funnelcake marks the exact event it archived, so neither the relays
      // nor Funnelcake return an edit with the mark.
      Event edit({String file = 'classic', int? at, String? warning}) => Event(
        _author,
        vine.kind,
        [
          for (final tag in vine.tags)
            if (tag.first == 'url')
              ['url', 'https://media.divine.video/$file.mp4']
            else
              tag,
          ['title', 'Edited'],
          if (warning != null) ['content-warning', warning],
        ],
        '',
        createdAt: at ?? vine.createdAt + 1,
      );

      group('named by its id, while the pool has a relay copy of a later '
          'edit,', () {
        Future<List<VideoEvent>?> openWith(
          Event edit, {
          bool pooled = false,
          CuratedList? list,
        }) async {
          storeList(list ?? ownList);
          final service = container.read(videoEventServiceProvider);
          if (pooled) {
            service.addVideoEventForTesting(
              VideoEvent.fromNostrEvent(vine).copyWith(isVerifiedArchive: true),
              SubscriptionType.discovery,
            );
          }
          service.handleEventForTesting(edit, SubscriptionType.profile);
          await container
              .read(videoProvenanceFilterServiceProvider)
              .setShowVerifiedOnly(true);
          return open();
        }

        for (final (whence, pooled) in [
          ('read', false),
          ('pooled', true),
        ]) {
          test('stays on the page of a public list, $whence with its mark, '
              'when only camera-verified videos show and the edit keeps its '
              'file', () async {
            final shown = await openWith(edit(), pooled: pooled);

            expect(shown?.map((video) => video.id), [vine.id]);
            expect(shown?.single.isClassicVine, isTrue);
          });
        }

        for (final (era, at) in [
          ('from the Vine years', null),
          ('dated today', DateTime.utc(2026).millisecondsSinceEpoch ~/ 1000),
        ]) {
          test('stays on the page of a private list when only camera-verified '
              'videos show and the edit, $era, keeps its file', () async {
            final shown = await openWith(edit(at: at), list: privateList);

            expect(shown?.map((video) => video.id), [vine.id]);
          });
        }

        test('stays on the page of a public list when only camera-verified '
            'videos show, Funnelcake cannot check it and the edit keeps its '
            'file', () async {
          when(() => funnelcake.getVideosByIds([vine.id])).thenAnswer(
            (_) async => [answer(vine, archived: false, isChecked: false)],
          );

          final shown = await openWith(edit());

          expect(shown?.map((video) => video.id), [vine.id]);
        });

        for (final (preference, warnings) in [
          (ContentFilterPreference.show, <String>[]),
          (
            ContentFilterPreference.warn,
            [ContentLabel.flashingLights.value],
          ),
          (ContentFilterPreference.hide, null),
        ]) {
          test('on the page of a public list '
              '${warnings == null ? 'is hidden' : 'has warnings $warnings'} '
              'when the edit warns of flashing lights and the viewer chose '
              '${preference.name}', () async {
            await container
                .read(contentFilterServiceProvider)
                .setPreference(ContentLabel.flashingLights, preference);

            final shown = await openWith(
              edit(warning: ContentLabel.flashingLights.value),
            );

            expect(shown?.map((video) => video.id), [
              if (warnings != null) vine.id,
            ]);
            expect(shown?.singleOrNull?.warnLabels, warnings);
          });
        }

        test('gets the warning of an edit that arrives while the page of a '
            'public list is read', () async {
          await container
              .read(contentFilterServiceProvider)
              .setPreference(
                ContentLabel.flashingLights,
                ContentFilterPreference.warn,
              );
          storeList(ownList.copyWith(videoEventIds: [vine.id, _plainId]));
          final service = container.read(videoEventServiceProvider)
            ..addVideoEventForTesting(
              VideoEvent.fromNostrEvent(vine).copyWith(isVerifiedArchive: true),
              SubscriptionType.discovery,
            );
          final read = Completer<List<VideoStats>>();
          when(
            () => funnelcake.getVideosByIds(any()),
          ).thenAnswer((_) => read.future);
          expect((await open())?.single.warnLabels, isEmpty);

          service.handleEventForTesting(
            edit(warning: ContentLabel.flashingLights.value),
            SubscriptionType.profile,
          );
          read.complete(const []);
          await pumpEventQueue();

          final shown = container.read(curated).value;
          expect(shown?.map((video) => video.id), contains(vine.id));
          expect(
            shown?.firstWhere((video) => video.id == vine.id).warnLabels,
            [ContentLabel.flashingLights.value],
          );
        });

        for (final (whenSet, isSetBefore) in [
          ('after', false),
          ('before', true),
        ]) {
          test(
            'keeps the warning of the edit on the page of a public list '
            'read again after signing in emptied the pool, with only '
            'camera-verified videos chosen $whenSet the edit arrived',
            () async {
              const warning = ContentLabel.flashingLights;
              await container
                  .read(contentFilterServiceProvider)
                  .setPreference(warning, ContentFilterPreference.warn);
              if (isSetBefore) {
                await container
                    .read(videoProvenanceFilterServiceProvider)
                    .setShowVerifiedOnly(true);
              }
              await openWith(edit(warning: warning.value));

              container.invalidate(videoEventServiceProvider);
              await pumpEventQueue();
              container.invalidate(curated);
              await pumpEventQueue();

              final shown = container.read(curated).value;
              expect(shown?.map((video) => video.id), [vine.id]);
              expect(shown?.single.warnLabels, [warning.value]);
            },
          );
        }

        test('loses the warning on the page of a public list when a later edit '
            'that arrives during the read takes it back', () async {
          const warning = ContentLabel.flashingLights;
          await container
              .read(contentFilterServiceProvider)
              .setPreference(warning, ContentFilterPreference.warn);
          storeList(ownList.copyWith(videoEventIds: [vine.id, _plainId]));
          final service = container.read(videoEventServiceProvider)
            ..addVideoEventForTesting(
              VideoEvent.fromNostrEvent(vine).copyWith(isVerifiedArchive: true),
              SubscriptionType.discovery,
            )
            ..handleEventForTesting(
              edit(warning: warning.value),
              SubscriptionType.profile,
            );
          final read = Completer<List<VideoStats>>();
          when(
            () => funnelcake.getVideosByIds(any()),
          ).thenAnswer((_) => read.future);
          expect((await open())?.single.warnLabels, [warning.value]);

          service.handleEventForTesting(
            edit(at: vine.createdAt + 2),
            SubscriptionType.profile,
          );
          read.complete(const []);
          await pumpEventQueue();

          final shown = container.read(curated).value;
          expect(
            shown?.firstWhere((video) => video.id == vine.id).warnLabels,
            isEmpty,
          );
        });

        test('keeps the warning while a list is read further, when Funnelcake '
            'answers with another label', () async {
          const warning = ContentLabel.flashingLights;
          final filters = container.read(contentFilterServiceProvider);
          await filters.setPreference(warning, ContentFilterPreference.warn);
          await filters.setPreference(
            ContentLabel.spoiler,
            ContentFilterPreference.show,
          );
          storeList(ownList.copyWith(videoEventIds: [vine.id, _plainId]));
          // A list read puts an edit into the pool like this, which leaves the
          // service without a record of it as a newer revision.
          container.read(videoEventServiceProvider)
            ..addVideoEventForTesting(
              VideoEvent.fromNostrEvent(vine),
              SubscriptionType.discovery,
            )
            ..addVideoEventForTesting(
              VideoEvent.fromNostrEvent(edit(warning: warning.value)),
              SubscriptionType.profile,
            );
          when(() => funnelcake.getVideosByIds(any())).thenAnswer(
            (_) async => [
              answer(vine, labels: [ContentLabel.spoiler.value]),
            ],
          );
          final relays = Completer<List<Event>>();
          when(
            () => nostr.queryEvents(any()),
          ).thenAnswer((_) => relays.future);

          final shown = await open();

          expect(shown?.single.moderationLabels, [ContentLabel.spoiler.value]);
          expect(shown?.single.warnLabels, [warning.value]);
          relays.complete(const []);
        });

        for (final (whence, isPooled) in [
          ('only a relay sent', false),
          ('the pool holds', true),
        ]) {
          test('stays on the page of a public list and loses the warning when '
              'the edit $whence is deleted by its id', () async {
            const warning = ContentLabel.flashingLights;
            await container
                .read(contentFilterServiceProvider)
                .setPreference(warning, ContentFilterPreference.warn);
            final warned = edit(warning: warning.value);
            if (isPooled) {
              container
                  .read(videoEventServiceProvider)
                  .addVideoEventForTesting(
                    VideoEvent.fromNostrEvent(warned),
                    SubscriptionType.discovery,
                  );
            }
            expect((await openWith(warned))?.single.warnLabels, [
              warning.value,
            ]);

            container
                .read(videoEventServiceProvider)
                .handleEventForTesting(
                  Event(
                    _author,
                    EventKind.eventDeletion,
                    [
                      ['e', warned.id],
                    ],
                    '',
                    createdAt: warned.createdAt + 1,
                  ),
                  SubscriptionType.profile,
                );
            await pumpEventQueue();
            container.invalidate(curated);
            await pumpEventQueue();

            List<VideoEvent>? shown() => container.read(curated).value;
            expect(shown()?.map((video) => video.id), [vine.id]);
            expect(shown()?.single.warnLabels, isEmpty);

            // Signing in does this, and the new service has not heard of the
            // deletion yet.
            container.invalidate(videoEventServiceProvider);
            await pumpEventQueue();
            container.invalidate(curated);
            await pumpEventQueue();

            expect(shown()?.map((video) => video.id), [vine.id]);
            expect(shown()?.single.warnLabels, isEmpty);
          });
        }

        for (final (whose, own, edited) in [
          ('its own', 'flashing images', ContentLabel.spoiler.value),
          ("the edit's", ContentLabel.spoiler.value, 'flashing images'),
        ]) {
          test(
            'keeps $whose warning that names no category, which counts as '
            'nudity, when the other revision names one the viewer allows',
            () async {
              await container
                  .read(ageVerificationServiceProvider)
                  .setAdultContentVerified(true);
              final filters = container.read(contentFilterServiceProvider);
              await filters.setPreference(
                ContentLabel.nudity,
                ContentFilterPreference.warn,
              );
              await filters.setPreference(
                ContentLabel.spoiler,
                ContentFilterPreference.show,
              );
              final original = Event(
                _author,
                vine.kind,
                [
                  ...vine.tags,
                  ['content-warning', own],
                ],
                '',
                createdAt: vine.createdAt,
              );
              storeList(ownList.copyWith(videoEventIds: [original.id]));
              when(
                () => funnelcake.getVideosByIds(any()),
              ).thenAnswer((_) async => const []);
              container.read(videoEventServiceProvider)
                ..addVideoEventForTesting(
                  VideoEvent.fromNostrEvent(original),
                  SubscriptionType.discovery,
                )
                ..handleEventForTesting(
                  edit(warning: edited),
                  SubscriptionType.profile,
                );

              final shown = await open();

              expect(shown?.map((video) => video.id), [original.id]);
              expect(shown?.single.warnLabels, [ContentLabel.nudity.value]);
            },
          );
        }

        test(
          'gets the warning a trusted labeler gave the edit by its id',
          () async {
            const warning = ContentLabel.flashingLights;
            await container
                .read(contentFilterServiceProvider)
                .setPreference(warning, ContentFilterPreference.warn);
            final edited = edit();
            container.read(moderationLabelServiceProvider);
            trustedLabels.byTarget[edited.id] = warning.value;

            final shown = await openWith(edited);

            expect(shown?.map((video) => video.id), [vine.id]);
            expect(shown?.single.warnLabels, [warning.value]);
          },
        );

        for (final isOnFile in [false, true]) {
          test("stays when a trusted labeler's warning on its "
              "${isOnFile ? 'file' : 'id'} names no category, its creator "
              'names one the viewer allows and the edit has none', () async {
            await container
                .read(contentFilterServiceProvider)
                .setPreference(
                  ContentLabel.spoiler,
                  ContentFilterPreference.show,
                );
            final digest = 'd' * 64;
            final original = Event(
              _author,
              vine.kind,
              [
                ...vine.tags,
                ['x', digest],
                ['content-warning', ContentLabel.spoiler.value],
              ],
              '',
              createdAt: vine.createdAt,
            );
            container.read(moderationLabelServiceProvider);
            trustedLabels.byTarget[isOnFile ? digest : original.id] =
                'flashing images';
            storeList(ownList.copyWith(videoEventIds: [original.id]));
            when(
              () => funnelcake.getVideosByIds(any()),
            ).thenAnswer((_) async => const []);
            final service = container.read(videoEventServiceProvider)
              ..addVideoEventForTesting(
                VideoEvent.fromNostrEvent(original),
                SubscriptionType.discovery,
              );
            expect(service.discoveryVideos.single.sha256, digest);
            service.handleEventForTesting(
              edit(file: 'other'),
              SubscriptionType.profile,
            );

            expect((await open())?.map((video) => video.id), [original.id]);
          });
        }

        test('stays on the page of a public list, when only camera-verified '
            'videos show, after an edit that keeps its file and one with '
            'another file that is verified', () async {
          Event withFile(Event event, String digest) => Event(
            _author,
            event.kind,
            [
              ...event.tags,
              ['x', digest * 64],
            ],
            '',
            createdAt: event.createdAt,
          );
          final original = withFile(vine, 'a');
          final verified = edit(file: 'other', at: vine.createdAt + 2);
          when(
            () => funnelcake.getVideosByIds(any()),
          ).thenAnswer((_) async => const []);
          container.read(videoEventServiceProvider)
            ..addVideoEventForTesting(
              VideoEvent.fromNostrEvent(original).copyWith(
                isVerifiedArchive: true,
              ),
              SubscriptionType.discovery,
            )
            ..addVideoEventForTesting(
              VideoEvent.fromNostrEvent(withFile(verified, 'b')).copyWith(
                proofSummary: const ProofVerificationSummary(
                  status: 'verified',
                  version: 1,
                ),
              ),
              SubscriptionType.profile,
            );

          final shown = await openWith(
            withFile(edit(), 'a'),
            list: ownList.copyWith(videoEventIds: [original.id]),
          );

          expect(shown?.map((video) => video.id), [original.id]);
        });

        for (final (preference, isShown, isKnown) in [
          (ContentFilterPreference.warn, true, true),
          (ContentFilterPreference.warn, true, false),
          (ContentFilterPreference.hide, false, true),
          (ContentFilterPreference.hide, false, false),
        ]) {
          test(
            'leaves the edit ${isShown ? 'its warning' : 'hidden'} in a list '
            'that names it, when Funnelcake answers for it without the '
            'warning, ${isKnown ? 'after' : 'without'} opening another list',
            () async {
              const warning = ContentLabel.flashingLights;
              await container
                  .read(contentFilterServiceProvider)
                  .setPreference(warning, preference);
              final warned = edit(warning: warning.value);
              if (isKnown) {
                await openWith(warned);
              } else {
                container
                    .read(videoEventServiceProvider)
                    .handleEventForTesting(warned, SubscriptionType.profile);
              }
              when(
                () => funnelcake.getVideosByIds([warned.id]),
              ).thenAnswer((_) async => [answer(warned)]);

              final other = videoEventsByIdsProvider([warned.id]);
              final subscription = container.listen(other, (_, _) {});
              addTearDown(subscription.close);
              await pumpEventQueue();

              expect(
                subscription.read().value?.map((video) => video.warnLabels),
                [
                  if (isShown) [warning.value],
                ],
              );
            },
          );
        }

        test('stays away once deleted by its id, also after signing in, when '
            'the viewer hides the edit', () async {
          storeList(ownList.copyWith(videoEventIds: [coordinate]));
          when(
            () => funnelcake.getVideosByCoordinates(any()),
          ).thenAnswer((_) async => const []);
          when(
            () => funnelcake.getVideosByAuthor(pubkey: any(named: 'pubkey')),
          ).thenAnswer((_) async => const VideosByAuthorResponse(videos: []));
          when(() => nostr.queryEvents(any())).thenAnswer((_) async => []);
          when(() => nostr.readEvents(any())).thenAnswer(
            (_) async =>
                const QueryResult(events: [], endedBy: QueryEnd.complete),
          );
          final edited = VideoEvent.fromNostrEvent(edit());
          container
              .read(videoEventServiceProvider)
              .addVideoEventForTesting(
                VideoEvent.fromNostrEvent(vine)
                    .copyWith(isVerifiedArchive: true),
                SubscriptionType.discovery,
              );
          expect((await open())?.map((video) => video.id), [vine.id]);
          container.read(videoEventServiceProvider)
            ..addVideoEventForTesting(edited, SubscriptionType.discovery)
            ..handleEventForTesting(
              Event(
                _author,
                EventKind.eventDeletion,
                [
                  ['e', vine.id],
                ],
                '',
                createdAt: edited.createdAt + 1,
              ),
              SubscriptionType.profile,
            );
          await pumpEventQueue();
          container.invalidate(curated);
          await pumpEventQueue();
          expect(container.read(curated).value?.map((video) => video.id), [
            edited.id,
          ]);

          container.invalidate(videoEventServiceProvider);
          container
              .read(videoEventServiceProvider)
              .addVideoEventForTesting(edited, SubscriptionType.discovery);
          await container
              .read(videoProvenanceFilterServiceProvider)
              .setShowVerifiedOnly(true);
          await pumpEventQueue();
          container.invalidate(curated);
          await pumpEventQueue();

          expect(container.read(curated).value, isEmpty);
        });

        for (final (whence, isHidden) in [
          ('that only a relay sent', true),
          ('in the pool', false),
        ]) {
          test('keeps the warning of an edit $whence when Funnelcake answers '
              'for that edit without it', () async {
            const warning = ContentLabel.flashingLights;
            await container
                .read(contentFilterServiceProvider)
                .setPreference(warning, ContentFilterPreference.warn);
            final warned = edit(warning: warning.value);
            storeList(ownList.copyWith(videoEventIds: [vine.id, warned.id]));
            when(() => funnelcake.getVideosByIds(any())).thenAnswer(
              (_) async => [answer(vine), answer(warned, archived: false)],
            );
            if (isHidden) {
              await container
                  .read(videoProvenanceFilterServiceProvider)
                  .setShowVerifiedOnly(true);
            }
            container
                .read(videoEventServiceProvider)
                .handleEventForTesting(warned, SubscriptionType.profile);

            final shown = await open();

            expect(shown?.single.warnLabels, [warning.value]);
          });
        }

        test('has no warning on the page of a public list once a later edit '
            'that another list read takes it back', () async {
          const warning = ContentLabel.flashingLights;
          await container
              .read(contentFilterServiceProvider)
              .setPreference(warning, ContentFilterPreference.warn);
          storeList(ownList);
          final service = container.read(videoEventServiceProvider)
            ..handleEventForTesting(
              edit(warning: warning.value),
              SubscriptionType.profile,
            );
          expect((await open())?.single.warnLabels, [warning.value]);
          final later = VideoEvent.fromNostrEvent(
            edit(at: vine.createdAt + 2),
          );
          // A list read adds what it finds like this, which leaves the service
          // with the warned edit as the newest a relay sent.
          service.addVideoEventForTesting(later, SubscriptionType.discovery);
          expect(service.getVideoEventById(later.id), isNotNull);
          expect(
            service.newerRevisionOf(VideoEvent.fromNostrEvent(vine))?.id,
            isNot(later.id),
          );

          container.invalidate(curated);
          await pumpEventQueue();

          final shown = container.read(curated).value;
          expect(shown?.map((video) => video.id), [vine.id]);
          expect(shown?.single.warnLabels, isEmpty);
        });

        test('leaves the page of a public list when only camera-verified '
            'videos show and the edit has another file', () async {
          expect(await openWith(edit(file: 'other')), isEmpty);
        });

        test('stays on the page of a public list that also names its address, '
            'when Funnelcake answers that with the edit', () async {
          final later = edit();
          when(() => nostr.readEvents(any())).thenAnswer(
            (_) async =>
                QueryResult(events: [later], endedBy: QueryEnd.complete),
          );
          Future<List<VideoStats>> read(_) async => [
            answer(later, archived: false),
          ];
          when(() => funnelcake.getVideosByIds(any())).thenAnswer(read);
          when(
            () => funnelcake.getVideosByCoordinates(any()),
          ).thenAnswer(read);
          storeList(ownList.copyWith(videoEventIds: [vine.id, coordinate]));
          final service = container.read(videoEventServiceProvider)
            ..addVideoEventForTesting(
              VideoEvent.fromNostrEvent(
                vine,
              ).copyWith(isVerifiedArchive: true),
              SubscriptionType.discovery,
            )
            ..addVideoEventForTesting(
              VideoEvent.fromNostrEvent(later),
              SubscriptionType.profile,
            );
          await container
              .read(videoProvenanceFilterServiceProvider)
              .setShowVerifiedOnly(true);
          final shown = <List<String>>[];
          final recording = container.listen(curated, (_, next) {
            if (next.isLoading) return;
            shown.add([for (final video in next.requireValue) video.id]);
          });
          addTearDown(recording.close);
          await pumpEventQueue();

          expect(service.getVideoEventById(vine.id), isNotNull);
          expect(shown.last, [vine.id]);
        });
      });

      test('leaves the page of a public list when it is not found again, '
          'though Funnelcake answers for a video whose address differs in case '
          'alone', () async {
        final other = Event(
          _author,
          vine.kind,
          [
            for (final tag in vine.tags)
              if (tag.first == 'd') ['d', 'Classic'] else tag,
          ],
          '',
          createdAt: vine.createdAt + 1,
        );
        var found = [answer(vine)];
        when(
          () => funnelcake.getVideosByCoordinates(any()),
        ).thenAnswer((_) async => found);
        storeList(
          ownList.copyWith(
            videoEventIds: [coordinate, '${vine.kind}:$_author:Classic'],
          ),
        );
        await container
            .read(videoProvenanceFilterServiceProvider)
            .setShowVerifiedOnly(true);
        expect((await open())?.map((video) => video.id), [vine.id]);
        when(() => nostr.readEvents(any())).thenAnswer(
          (_) async =>
              const QueryResult(events: [], endedBy: QueryEnd.complete),
        );
        when(() => nostr.queryEvents(any())).thenAnswer((_) async => []);
        when(
          () => funnelcake.getVideosByAuthor(pubkey: any(named: 'pubkey')),
        ).thenAnswer((_) async => const VideosByAuthorResponse(videos: []));

        found = [answer(other, archived: false)];
        // Signing in does this, and empties the pool.
        container.invalidate(videoEventServiceProvider);
        await pumpEventQueue();
        container.invalidate(curated);
        await pumpEventQueue();

        expect(container.read(curated).value, isEmpty);
      });

      for (final (file, isShown) in [('classic', true), ('other', false)]) {
        test('named by its address ${isShown ? 'stays on' : 'leaves'} the page '
            'of a public list read again when Funnelcake answers with an edit '
            'of ${isShown ? 'the same' : 'another'} file', () async {
          var found = answer(vine);
          when(
            () => funnelcake.getVideosByCoordinates(any()),
          ).thenAnswer((_) async => [found]);
          storeList(ownList.copyWith(videoEventIds: [coordinate]));
          await container
              .read(videoProvenanceFilterServiceProvider)
              .setShowVerifiedOnly(true);
          expect((await open())?.map((video) => video.id), [vine.id]);

          found = answer(edit(file: file), archived: false);
          // Signing in does this, and empties the pool.
          container.invalidate(videoEventServiceProvider);
          await pumpEventQueue();
          container.invalidate(curated);
          await pumpEventQueue();

          final shown = container.read(curated).value;
          expect(shown?.map((video) => video.id), [if (isShown) vine.id]);
          expect(
            shown?.map((video) => video.isClassicVine),
            everyElement(isTrue),
          );
        });
      }

      test('is not shown on the page of a public list read after it expired, '
          'though Funnelcake leaves the expiry out', () async {
        storeList(ownList);
        final relayCopy = VideoEvent.fromNostrEvent(vine);
        // The pool refuses an event that has expired when it arrives, not one
        // that expires while held, so the expiry is put on a held copy.
        container.read(videoEventServiceProvider)
          ..addVideoEventForTesting(relayCopy, SubscriptionType.discovery)
          ..updateVideoEvent(
            relayCopy.copyWith(
              expirationTimestamp:
                  DateTime.now().millisecondsSinceEpoch ~/ 1000 - 1,
            ),
          );

        expect(await open(), isEmpty);
        verify(() => funnelcake.getVideosByIds([vine.id]));
      });

      group('missing from the pool before any list opened, is not shown on the '
          'page of a public list when Funnelcake leaves out', () {
        Event vineWith(List<String> tag, {int later = 0}) => Event(
          _author,
          vine.kind,
          [...vine.tags, tag],
          '',
          createdAt: vine.createdAt + later,
        );

        Future<void> hideFlashingLights() => container
            .read(contentFilterServiceProvider)
            .setPreference(
              ContentLabel.flashingLights,
              ContentFilterPreference.hide,
            );

        Future<List<VideoEvent>?> openNaming(Event event) {
          storeList(ownList.copyWith(videoEventIds: [event.id]));
          when(
            () => funnelcake.getVideosByIds(any()),
          ).thenAnswer((_) async => [answer(event)]);
          return open();
        }

        test('its warning, though a later edit without one reached another '
            'feed', () async {
          final warned = vineWith(['content-warning', 'flashing-lights']);
          await hideFlashingLights();
          container.read(videoEventServiceProvider)
            ..handleEventForTesting(warned, SubscriptionType.discovery)
            ..handleEventForTesting(
              vineWith(['title', 'Edited'], later: 1),
              SubscriptionType.profile,
            );
          await container
              .read(videoProvenanceFilterServiceProvider)
              .setShowVerifiedOnly(true);

          expect(await openNaming(warned), isEmpty);
          verify(() => funnelcake.getVideosByIds([warned.id]));
        });

        test('the file hash a trusted labeler warns of', () async {
          final digest = 'd' * 64;
          final hashed = vineWith(['x', digest]);
          await hideFlashingLights();
          container.read(moderationLabelServiceProvider);
          trustedLabels.byTarget[digest] = ContentLabel.flashingLights.value;
          final service = container.read(videoEventServiceProvider)
            ..handleEventForTesting(hashed, SubscriptionType.discovery);
          expect(service.discoveryVideos, isEmpty);

          expect(await openNaming(hashed), isEmpty);
          verify(() => funnelcake.getVideosByIds([hashed.id]));
        });

        test('its expiry, which has passed', () async {
          final relayCopy = VideoEvent.fromNostrEvent(vine);
          final service = container.read(videoEventServiceProvider)
            ..addVideoEventForTesting(relayCopy, SubscriptionType.discovery)
            ..updateVideoEvent(
              relayCopy.copyWith(
                expirationTimestamp:
                    DateTime.now().millisecondsSinceEpoch ~/ 1000 - 1,
              ),
            )
            ..clearVideoEvents();
          expect(service.discoveryVideos, isEmpty);

          expect(await openNaming(vine), isEmpty);
          verify(() => funnelcake.getVideosByIds([vine.id]));
        });
      });

      for (final (reader, list)
          in <(String, ProviderListenable<AsyncValue<List<VideoEvent>>>)>[
            ('its page', curated),
            (
              'a page of some of its videos',
              storedListVideoEventsByIdsProvider(_listId, [vine.id]),
            ),
          ]) {
        test('read for a private list is not shown on $reader once the list '
            'is saved public, until Funnelcake marks it', () async {
          await container
              .read(videoProvenanceFilterServiceProvider)
              .setShowVerifiedOnly(true);
          storeList(privateList);
          final shown = <List<String>>[];
          final recording = container.listen(list, (_, next) {
            if (next.isLoading) return;
            shown.add([for (final video in next.requireValue) video.id]);
          });
          addTearDown(recording.close);
          await pumpEventQueue();
          expect(shown.last, [vine.id]);

          final answered = Completer<List<VideoStats>>();
          when(
            () => funnelcake.getVideosByIds([vine.id]),
          ).thenAnswer((_) => answered.future);
          storeList(ownList);
          shown.clear();
          (container.read(curatedListsStateProvider.notifier) as _StoredLists)
              .saved([ownList]);
          await pumpEventQueue();

          expect(shown, isNotEmpty);
          expect(shown, everyElement(isEmpty));
          answered.complete([answer(vine)]);
          await pumpEventQueue();
          expect(shown.last, [vine.id]);
        });
      }

      test('is not read again when its list is renamed', () async {
        storeList(ownList);
        final emissions = <AsyncValue<List<VideoEvent>>>[];
        final recording = container.listen(
          curated,
          (_, next) => emissions.add(next),
        );
        addTearDown(recording.close);
        await pumpEventQueue();
        expect(recording.read().value, hasLength(1));
        emissions.clear();

        final renamed = ownList.copyWith(name: 'Older Vines');
        storeList(renamed);
        (container.read(curatedListsStateProvider.notifier) as _StoredLists)
            .saved([renamed]);
        await pumpEventQueue();

        expect(emissions, isEmpty);
      });

      test('leaves some of its videos unsettled again while they are read '
          'once more because the list is saved public', () async {
        storeList(privateList);
        final ids = [vine.id];
        final subscription = container.listen(
          storedListVideoEventsByIdsProvider(_listId, ids),
          (_, _) {},
        );
        addTearDown(subscription.close);
        bool isSettled() =>
            container.read(videoEventsByIdsSettledProvider(ids));
        await pumpEventQueue();
        expect(isSettled(), isTrue);

        final answered = Completer<List<VideoStats>>();
        when(
          () => funnelcake.getVideosByIds(ids),
        ).thenAnswer((_) => answered.future);
        storeList(ownList);
        (container.read(curatedListsStateProvider.notifier) as _StoredLists)
            .saved([ownList]);
        await pumpEventQueue();
        expect(isSettled(), isFalse);

        answered.complete([answer(vine)]);
        await pumpEventQueue();
        expect(isSettled(), isTrue);
      });

      test('loaded with its label is not read again on the page of a public '
          'list', () async {
        storeList(ownList);
        container
            .read(videoEventServiceProvider)
            .addVideoEvent(
              VideoEvent.fromNostrEvent(vine).copyWith(isVerifiedArchive: true),
            );

        final shown = await open();

        expect(shown?.single.isClassicVine, isTrue);
        verifyNever(() => funnelcake.getVideosByIds(any()));
      });

      for (final (named, ref) in [
        ('by id', vine.id),
        ('by address', coordinate),
      ]) {
        for (final (setting, verifiedOnly) in [
          ('only camera-verified videos show', true),
          ('every video shows', false),
        ]) {
          test(
            'is on the page of a private list that names it $named, with '
            'its label and without asking Funnelcake, when $setting',
            () async {
              storeList(privateList.copyWith(videoEventIds: [ref]));
              await container
                  .read(videoProvenanceFilterServiceProvider)
                  .setShowVerifiedOnly(verifiedOnly);

              final shown = await open();

              expect(shown?.map((video) => video.id), [vine.id]);
              expect(shown?.single.isClassicVine, isTrue);
              verifyZeroInteractions(funnelcake);
            },
          );
        }
      }

      test('read for a private list is still looked up in Funnelcake for a '
          'public one', () async {
        storeList(privateList);
        expect(await open(), hasLength(1));
        verifyZeroInteractions(funnelcake);

        final subscription = container.listen(
          videoEventsByIdsProvider([vine.id]),
          (_, _) {},
        );
        addTearDown(subscription.close);
        await pumpEventQueue();

        verify(() => funnelcake.getVideosByIds([vine.id])).called(1);
      });

      test('without a platform tag is read without asking Funnelcake once '
          'its public list turns private', () async {
        // Funnelcake does not know the Vine, so it stays unmarked: the setting
        // hides it below, which makes the list read it again.
        when(
          () => nostr.queryEvents(any()),
        ).thenAnswer((_) async => [untagged]);
        when(
          () => funnelcake.getVideosByIds(any()),
        ).thenAnswer((_) async => const []);
        when(
          () => funnelcake.getBulkVideoStats(any()),
        ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
        storeList(ownList.copyWith(videoEventIds: [untagged.id]));
        expect(await open(), hasLength(1));
        verify(() => funnelcake.getVideosByIds([untagged.id])).called(1);
        clearInteractions(funnelcake);
        clearInteractions(nostr);

        storeList(privateList.copyWith(videoEventIds: [untagged.id]));
        await container
            .read(videoProvenanceFilterServiceProvider)
            .setShowVerifiedOnly(true);
        await pumpEventQueue();

        verify(() => nostr.queryEvents(any())).called(1);
        verifyZeroInteractions(funnelcake);
      });

      test('loaded without its label gets it on the page of a private list '
          'without being read again, when only camera-verified videos '
          'show', () async {
        storeList(privateList);
        container
            .read(videoEventServiceProvider)
            .addVideoEvent(VideoEvent.fromNostrEvent(vine));
        await container
            .read(videoProvenanceFilterServiceProvider)
            .setShowVerifiedOnly(true);

        final shown = await open();

        expect(shown?.map((video) => video.id), [vine.id]);
        expect(shown?.single.isClassicVine, isTrue);
        verifyZeroInteractions(funnelcake);
        verifyNever(() => nostr.queryEvents(any()));
      });
    });

    for (final (whose, isAnswered) in [
      ('waits for its verdict', false),
      ('no server has judged', true),
    ]) {
      test(
        'a camera-verified video stays when a relay sent an edit of the same '
        'file that $whose',
        () async {
          Event revision(int createdAt) => Event(
            _author,
            NIP71VideoKinds.addressableShortVideo,
            [
              ['d', 'edited'],
              ['url', 'https://media.divine.video/edited.mp4'],
              ['m', 'video/mp4'],
              ['title', '$createdAt'],
            ],
            '',
            createdAt: createdAt,
          );
          final original = VideoEvent.fromNostrEvent(revision(1787236269))
              .copyWith(
                proofSummary: const ProofVerificationSummary(
                  status: 'verified',
                  version: 1,
                ),
              );
          final edit = revision(1787236270);
          when(() => nostr.queryEvents(any()))
              .thenAnswer((_) async => const []);
          when(() => funnelcake.isAvailable).thenReturn(isAnswered);
          when(() => funnelcake.getBulkVideoStats(any())).thenAnswer(
            (_) async => const BulkVideoStatsResponse(stats: {}),
          );
          when(
            () => funnelcake.getVideosByIds(any()),
          ).thenAnswer((_) async => const []);
          await container
              .read(videoProvenanceFilterServiceProvider)
              .setShowVerifiedOnly(true);
          final gate = container.read(proofVerdictGateProvider);
          final service = container.read(videoEventServiceProvider)
            ..addVideoEvent(original)
            ..handleEventForTesting(edit, SubscriptionType.profile);
          expect(gate.heldRevisionsOf(original), hasLength(1));
          if (isAnswered) {
            final answered = Completer<void>();
            gate.hold(
              VideoEvent.fromNostrEvent(edit),
              (_) => answered.complete(),
            );
            await answered.future;
            expect(gate.heldRevisionsOf(original), isEmpty);
          }
          expect(
            service.newerRevisionOf(original),
            isAnswered ? isNotNull : isNull,
          );
          final subscription = container.listen(
            videoEventsByIdsProvider([original.id]),
            (_, _) {},
          );
          addTearDown(subscription.close);
          await pumpEventQueue();

          expect(subscription.read().value?.map((video) => video.id), [
            original.id,
          ]);
        },
      );
    }

    group('with every video hidden and the relays silent', () {
      late List<Completer<List<Event>>> reads;

      setUp(() {
        reads = [];
        when(() => nostr.queryEvents(any())).thenAnswer((_) {
          reads.add(Completer());
          return reads.last.future;
        });
        container.read(videoEventServiceProvider)
          ..addVideoEvent(_video(_plainId, verified: false))
          ..addVideoEvent(_video(_affectedId, verified: false));
      });

      tearDown(() {
        for (final read in reads) {
          read.complete(const []);
        }
      });

      Future<void> hideUnverified() => container
          .read(videoProvenanceFilterServiceProvider)
          .setShowVerifiedOnly(true);

      test('an open list empties at once', () async {
        final subscription = container.listen(byId, (_, _) {});
        addTearDown(subscription.close);
        await pumpEventQueue();
        expect(subscription.read().value, hasLength(2));

        await hideUnverified();
        await pumpEventQueue();

        expect(reads, isNotEmpty);
        expect(subscription.read().value, isEmpty);
      });

      test('a failed read leaves an open list empty', () async {
        final subscription = container.listen(byId, (_, _) {});
        addTearDown(subscription.close);
        await pumpEventQueue();
        await hideUnverified();
        await pumpEventQueue();

        reads.single.completeError(Exception('offline'));
        reads.clear();
        await pumpEventQueue();

        expect(subscription.read().hasError, isFalse);
        expect(subscription.read().value, isEmpty);
      });

      test('a stand-in for a newer address leaves an open list', () async {
        container
            .read(videoEventServiceProvider)
            .addVideoEvent(
              _video(
                '3' * 64,
                verified: false,
              ).copyWith(eventKind: 34235, addressableDTag: 'episode'),
            );
        final list = videoEventsByIdsProvider(['34236:$_author:episode']);
        final subscription = container.listen(list, (_, _) {});
        addTearDown(subscription.close);
        await pumpEventQueue();
        expect(subscription.read().value, hasLength(1));

        await hideUnverified();
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);
      });

      test('an older revision does not replace a hidden newer one', () async {
        // Another file each time: an edit of the same file keeps its verdict.
        Event revision({required int createdAt, bool verified = false}) =>
            Event(
              _author,
              NIP71VideoKinds.addressableShortVideo,
              [
                ['d', 'edited'],
                ['url', 'https://media.divine.video/edited-$createdAt.mp4'],
                ['m', 'video/mp4'],
                if (verified) ['verification', 'verified_web'],
              ],
              '',
              createdAt: createdAt,
            );
        final olderEvent = revision(createdAt: 1787236269, verified: true);
        final older = VideoEvent.fromNostrEvent(olderEvent).copyWith(
          proofSummary: const ProofVerificationSummary(
            status: 'verified',
            version: 1,
          ),
        );
        final service = container.read(videoEventServiceProvider)
          ..addVideoEvent(older);
        final list = videoEventsByIdsProvider(['34236:$_author:edited']);
        final subscription = container.listen(list, (_, _) {});
        addTearDown(subscription.close);
        await pumpEventQueue();
        expect(subscription.read().value?.single.id, older.id);

        final newer = VideoEvent.fromNostrEvent(
          revision(createdAt: 1787236270),
        );
        service.updateVideoEvent(newer);
        expect(service.getVideoEventById(newer.id), isNotNull);
        await hideUnverified();
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);

        // A relay that never got the edit still answers with the older one.
        expect(older.hasAcceptedProof, isTrue);
        reads.single.complete([olderEvent]);
        reads.clear();
        await pumpEventQueue();
        expect(subscription.read().value, isEmpty);
      });

      test('an older revision named by its id does not replace a hidden newer '
          'one', () async {
        VideoEvent revision(String id, {required bool verified}) => _video(
          id * 64,
          verified: verified,
        ).copyWith(eventKind: 34236, addressableDTag: 'edited');
        final older = revision('5', verified: true);
        final newer = revision(
          '6',
          verified: false,
        ).copyWith(eventCreatedAt: older.nostrCreatedAt + 1);
        final service = container.read(videoEventServiceProvider)
          ..addVideoEvent(older)
          ..addVideoEvent(newer);
        expect(service.getVideoEventById(older.id), isNotNull);
        expect(service.getVideoEventById(newer.id), isNotNull);
        final subscription = container.listen(
          videoEventsByIdsProvider([older.id, '34236:$_author:edited']),
          (_, _) {},
        );
        addTearDown(subscription.close);
        await pumpEventQueue();
        expect(subscription.read().value?.single.id, newer.id);

        await hideUnverified();
        await pumpEventQueue();

        expect(subscription.read().value, isEmpty);
      });

      test(
        'a list still opening keeps loading when a setting changes',
        () async {
          await hideUnverified();
          final subscription = container.listen(byId, (_, _) {});
          addTearDown(subscription.close);
          await pumpEventQueue();
          expect(reads, hasLength(1));

          await container
              .read(divineHostFilterServiceProvider)
              .setShowDivineHostedOnly(true);
          await pumpEventQueue();

          expect(reads, hasLength(2));
          expect(subscription.read().hasValue, isFalse);
        },
      );

      test('a list being opened reports a failed read', () async {
        await hideUnverified();
        final subscription = container.listen(byId, (_, _) {});
        addTearDown(subscription.close);
        await pumpEventQueue();

        reads.single.completeError(Exception('offline'));
        reads.clear();
        await pumpEventQueue();

        expect(subscription.read().hasError, isTrue);
      });

      test('a list being opened keeps loading', () async {
        await hideUnverified();
        final subscription = container.listen(byId, (_, _) {});
        addTearDown(subscription.close);
        await pumpEventQueue();

        expect(reads, isNotEmpty);
        expect(subscription.read().hasValue, isFalse);
      });
    });
  });
}

VideoEvent _video(
  String id, {
  String host = 'media.divine.video',
  bool verified = true,
  List<String> warnings = const [],
}) {
  final created = DateTime.utc(2026, 4, 20, 12);
  return VideoEvent(
    id: id,
    pubkey: _author,
    createdAt: created.millisecondsSinceEpoch ~/ 1000,
    content: '',
    timestamp: created,
    title: id,
    videoUrl: 'https://$host/$id.mp4',
    contentWarningLabels: warnings,
    proofSummary: verified
        ? const ProofVerificationSummary(status: 'verified', version: 1)
        : null,
  );
}
