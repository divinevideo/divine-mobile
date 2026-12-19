import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/curated_list_relay_gateway.dart';
import 'package:openvine/services/curated_lists/curated_list_relay_merger.dart';
import 'package:openvine/services/curated_lists/prefs_curated_list_store.dart';

class _MockStore extends Mock implements PrefsCuratedListStore {}

void main() {
  group('CuratedListRelayMerger', () {
    final owner = 'a' * 64;
    final localVideo = 'b' * 64;
    final relayVideo = 'c' * 64;
    late _MockStore store;
    late List<CuratedList> lists;
    late CuratedListRelayMerger merger;

    Event relayEvent() => Event.fromJson({
      'id': 'd' * 64,
      'pubkey': owner,
      'created_at': 200,
      'kind': 30005,
      'tags': [
        ['d', 'collection'],
        ['title', 'Relay title'],
        ['e', relayVideo],
      ],
      'content': '',
      'sig': 'e' * 128,
    });

    setUp(() {
      store = _MockStore();
      when(() => store.wasListDeleted(owner, 'collection')).thenReturn(false);
      lists = [
        CuratedList(
          id: 'collection',
          name: 'Local title',
          videoEventIds: [localVideo],
          createdAt: DateTime.fromMillisecondsSinceEpoch(1000),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(100000),
          pubkey: owner,
        ),
      ];
      merger = CuratedListRelayMerger(
        lists: lists,
        store: store,
        subscribedListIds: {},
        isSubscribedToList: (_) => false,
        defaultListId: 'default',
      );
    });

    test('pending deletion does not mask the signed description on rename', () {
      const text = 'Curated video list: short films';
      final event = relayEvent();
      event.tags.add(['description', text]);
      final pending = 'f' * 64;
      lists[0] = CuratedList.fromJson(
        lists.single
            .copyWith(
              nostrEventId: event.id,
              description: text,
              pendingPlaintextEventIds: [pending],
            )
            .toJson()
          ..remove('explicitDescription'),
      );
      expect(lists.single.description, isNull);
      expect(lists.single.needsSync, isTrue);
      merger.merge(
        event,
        const UnsealedItemTags.notSealed(),
        ownerPubkey: owner,
      );
      final renamed = lists.single.copyWith(name: 'New name');
      expect(renamed.description, text);
      expect(renamed.pendingPlaintextEventIds, [pending]);
    });

    test('matching revision preserves a pending explicit edit or clear', () {
      const oldText = 'Curated video list: Relay title';
      const newText = 'Curated video list: Local title';
      final event = relayEvent()..tags.add(['description', oldText]);
      final pending = lists.single.copyWith(
        nostrEventId: event.id,
        pendingRepublish: true,
      );
      for (final row in [
        pending.copyWith(description: newText),
        pending.copyWith(description: oldText).copyWith(clearDescription: true),
      ]) {
        lists[0] = CuratedList.fromJson(row.toJson());
        merger.merge(
          event,
          const UnsealedItemTags.notSealed(),
          ownerPubkey: owner,
        );
        expect(lists.single.description, row.description);
        expect(lists.single.unresolvedDescription, isNull);
        expect(lists.single.pendingRepublish, isTrue);
      }
    });

    test('a pending placeholder cannot acknowledge a different revision', () {
      final pending = CuratedList.fromJson(
        lists.single
            .copyWith(nostrEventId: 'a' * 64, pendingRepublish: true)
            .toJson()
          ..['description'] = 'Curated video list: Owner text',
      );
      final incoming = lists.single.copyWith(
        nostrEventId: 'b' * 64,
        updatedAt: pending.updatedAt.add(const Duration(minutes: 1)),
      );
      expect(
        CuratedListRelayMerger.samePublicationValue(pending, incoming),
        isFalse,
      );
      expect(
        CuratedListRelayMerger.samePublicationValue(incoming, pending),
        isFalse,
      );
      expect(
        CuratedListRelayMerger.hasConflictingPendingRevision(
          pending,
          incoming,
          publicationInFlight: true,
        ),
        isTrue,
      );
    });

    test('matching revision identifies a pre-draft description edit', () {
      const own = 'Curated video list: Local title';
      final event = relayEvent()..tags.add(['description', 'Previous text']);
      lists[0] = CuratedList.fromJson(
        lists.single
            .copyWith(
              nostrEventId: event.id,
              pendingRepublish: true,
            )
            .toJson()
          ..['description'] = own,
      );
      expect(lists.single.unresolvedDescription, own);
      merger.merge(
        event,
        const UnsealedItemTags.notSealed(),
        ownerPubkey: owner,
      );
      expect(lists.single.description, own);
      expect(lists.single.unresolvedDescription, isNull);
      expect(lists.single.pendingRepublish, isTrue);
    });

    test('failed unseal preserves cached private items', () {
      lists[0] = lists.single.copyWith(isPublic: false);
      final original = lists.single;
      expect(original.isPublic, isFalse);
      expect(original.videoEventIds, [localVideo]);
      merger.merge(
        relayEvent(),
        const UnsealedItemTags.failed(),
        ownerPubkey: owner,
      );
      expect(lists.single, same(original));
    });

    test('unpublished local items survive a newer relay revision', () {
      final createdAt = lists.single.createdAt;
      merger.merge(
        relayEvent(),
        const UnsealedItemTags.notSealed(),
        ownerPubkey: owner,
      );
      expect(lists.single.videoEventIds, [relayVideo, localVideo]);
      expect(lists.single.name, 'Relay title');
      expect(lists.single.createdAt, createdAt);
      expect(lists.single.nostrEventId, isNull);
    });

    test('published rows replace rather than union stale local items', () {
      lists[0] = lists.single.copyWith(nostrEventId: 'f' * 64);
      merger.merge(
        relayEvent(),
        const UnsealedItemTags.notSealed(),
        ownerPubkey: owner,
      );
      expect(lists.single.videoEventIds, [relayVideo]);
      expect(lists.single.nostrEventId, 'd' * 64);
    });

    test('deletion record blocks resurrection but not existing row sync', () {
      when(() => store.wasListDeleted(owner, 'collection')).thenReturn(true);
      lists[0] = lists.single.copyWith(nostrEventId: 'f' * 64);
      merger.merge(
        relayEvent(),
        const UnsealedItemTags.notSealed(),
        ownerPubkey: owner,
      );
      expect(lists.single.nostrEventId, 'd' * 64);
      lists.clear();
      merger.merge(
        relayEvent(),
        const UnsealedItemTags.notSealed(),
        ownerPubkey: owner,
      );
      expect(lists, isEmpty);
    });

    group('revision and privacy preservation', () {
      test(
        'observes a decoded revision before a default tombstone skips it',
        () {
          when(() => store.wasDefaultListDeleted()).thenReturn(true);
          final observed = <CuratedList>[];
          final original = lists.single;
          expect(original.videoEventIds, [localVideo]);
          CuratedListRelayMerger(
            lists: lists,
            store: store,
            subscribedListIds: {},
            isSubscribedToList: (_) => false,
            defaultListId: 'collection',
            onParsedList: observed.add,
          ).merge(
            relayEvent(),
            const UnsealedItemTags.notSealed(),
            ownerPubkey: owner,
          );
          expect(observed.single.nostrEventId, 'd' * 64);
          expect(lists.single, same(original));
        },
      );

      test('failed unseal never advances the observed revision', () {
        final observed = <CuratedList>[];
        CuratedListRelayMerger(
          lists: lists,
          store: store,
          subscribedListIds: {},
          isSubscribedToList: (_) => false,
          defaultListId: 'default',
          onParsedList: observed.add,
        ).merge(
          relayEvent(),
          const UnsealedItemTags.failed(),
          ownerPubkey: owner,
        );
        expect(observed, isEmpty);
        expect(lists.single.videoEventIds, [localVideo]);
      });

      test(
        'unpublished merge uses the injected clock and keeps privacy work',
        () {
          final instant = DateTime.utc(2026, 10, 8);
          final pending = 'f' * 64;
          lists[0] = lists.single.copyWith(pendingPlaintextEventIds: [pending]);
          CuratedListRelayMerger(
            lists: lists,
            store: store,
            subscribedListIds: {},
            isSubscribedToList: (_) => false,
            defaultListId: 'default',
            now: () => instant,
          ).merge(
            relayEvent(),
            const UnsealedItemTags.notSealed(),
            ownerPubkey: owner,
          );
          expect(lists.single.updatedAt, instant);
          expect(lists.single.videoEventIds, [relayVideo, localVideo]);
          expect(lists.single.pendingPlaintextEventIds, [pending]);
        },
      );

      test(
        'private relay replacement retains every prior plaintext target',
        () {
          final oldPublicEvent = 'f' * 64;
          final priorPending = '9' * 64;
          lists[0] = lists.single.copyWith(
            nostrEventId: oldPublicEvent,
            pendingPlaintextEventIds: [priorPending, oldPublicEvent],
          );
          final privateEvent = Event.fromJson({
            ...relayEvent().toJson(),
            'tags': [
              ['d', 'collection'],
              ['title', 'Relay title'],
            ],
          });
          merger.merge(
            privateEvent,
            UnsealedItemTags.unsealed([
              ['e', relayVideo],
            ]),
            ownerPubkey: owner,
          );
          expect(lists.single.isPublic, isFalse);
          expect(lists.single.nostrEventId, 'd' * 64);
          expect(lists.single.videoEventIds, [relayVideo]);
          expect(lists.single.pendingPlaintextEventIds, [
            priorPending,
            oldPublicEvent,
          ]);
        },
      );

      test('public replacement retains existing pending privacy work', () {
        final oldPublicEvent = 'f' * 64;
        final priorPending = '9' * 64;
        lists[0] = lists.single.copyWith(
          nostrEventId: oldPublicEvent,
          pendingPlaintextEventIds: [priorPending],
        );
        merger.merge(
          relayEvent(),
          const UnsealedItemTags.notSealed(),
          ownerPubkey: owner,
        );
        expect(lists.single.isPublic, isTrue);
        expect(lists.single.pendingPlaintextEventIds, [priorPending]);
      });

      test(
        'observes an older decoded revision without replacing the winner',
        () {
          final observed = <CuratedList>[];
          lists[0] = lists.single.copyWith(
            updatedAt: DateTime.fromMillisecondsSinceEpoch(300000),
            nostrEventId: 'f' * 64,
          );
          final winner = lists.single;
          expect(winner.nostrEventId, 'f' * 64);
          CuratedListRelayMerger(
            lists: lists,
            store: store,
            subscribedListIds: {},
            isSubscribedToList: (_) => false,
            defaultListId: 'default',
            onParsedList: observed.add,
          ).merge(
            relayEvent(),
            const UnsealedItemTags.notSealed(),
            ownerPubkey: owner,
          );
          expect(observed.single.nostrEventId, 'd' * 64);
          expect(lists.single, same(winner));
        },
      );
    });
  });
}
