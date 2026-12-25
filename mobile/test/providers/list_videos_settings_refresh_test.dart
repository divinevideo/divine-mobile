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
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_pubkeys.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _MockCuratedListService extends Mock implements CuratedListService {}

class _StoredLists extends CuratedListsState {
  _StoredLists(this._service);

  final CuratedListService _service;

  @override
  CuratedListService? get service => _service;

  @override
  Future<List<CuratedList>> build() async => const [];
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

      VideoStats answer(Event event, {List<String> labels = const []}) =>
          VideoStats.fromJson({
            'id': event.id,
            'pubkey': _author,
            'created_at': event.createdAt,
            'kind': event.kind,
            'd_tag': 'classic',
            'title': 'A classic',
            'thumbnail': 'https://media.divine.video/classic.jpg',
            'video_url': 'https://media.divine.video/classic.mp4',
            'verified_archive': true,
            'archive_provenance_available': true,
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
        final older = _video('3' * 64).copyWith(
          eventKind: 34236,
          addressableDTag: 'edited',
        );
        final service = container.read(videoEventServiceProvider)
          ..addVideoEvent(older);
        final list = videoEventsByIdsProvider(['34236:$_author:edited']);
        final subscription = container.listen(list, (_, _) {});
        addTearDown(subscription.close);
        await pumpEventQueue();
        expect(subscription.read().value?.single.id, older.id);

        final newer =
            _video(
              '4' * 64,
              verified: false,
            ).copyWith(
              eventKind: 34236,
              addressableDTag: 'edited',
              createdAt: older.createdAt + 1,
            );
        service.updateVideoEvent(newer);
        expect(service.getVideoEventById(newer.id), isNotNull);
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
