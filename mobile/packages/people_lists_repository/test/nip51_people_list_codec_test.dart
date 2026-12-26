// ABOUTME: Tests for Nip51PeopleListCodec encoding and decoding.
// ABOUTME: Covers kind 30000 follow-set tags, block-list filtering, pubkeys.

import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:people_lists_repository/src/nip51_people_list_codec.dart';
import 'package:test/test.dart';

void main() {
  group(Nip51PeopleListCodec, () {
    const ownerPubkey =
        'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
    const memberPubkeyA =
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
    const memberPubkeyB =
        'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';

    group('encode', () {
      test('edits members over the complete source event', () {
        final list = UserList(
          id: 'punk-friends',
          name: 'Punk Friends',
          pubkeys: const [memberPubkeyA, memberPubkeyB],
          createdAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
        );
        const ciphertext = 'nip44-ciphertext-written-by-another-client';

        final payload = Nip51PeopleListCodec.encode(
          list,
          sourceTags: const [
            ['d', 'punk-friends', 'extra-position'],
            ['alt', 'Follow set'],
            ['p', memberPubkeyA, 'wss://relay.example', 'friend'],
            ['p', memberPubkeyA, 'wss://backup.example'],
            ['t', 'nostr'],
          ],
          sourceContent: ciphertext,
        );

        expect(payload.tags, const [
          ['d', 'punk-friends', 'extra-position'],
          ['alt', 'Follow set'],
          ['p', memberPubkeyA, 'wss://relay.example', 'friend'],
          ['p', memberPubkeyA, 'wss://backup.example'],
          ['t', 'nostr'],
          ['p', memberPubkeyB],
        ]);
        expect(payload.content, ciphertext);
      });

      test('removes every source tag for a removed member', () {
        final list = UserList(
          id: 'punk-friends',
          name: 'Punk Friends',
          pubkeys: const [memberPubkeyB],
          createdAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
        );

        final payload = Nip51PeopleListCodec.encode(
          list,
          sourceTags: const [
            ['d', 'punk-friends'],
            ['p', memberPubkeyA, 'wss://relay.example'],
            ['p', memberPubkeyA, 'wss://backup.example'],
            ['p', memberPubkeyB, 'wss://relay.example'],
          ],
          sourceContent: '',
        );

        expect(payload.tags, const [
          ['d', 'punk-friends'],
          ['p', memberPubkeyB, 'wss://relay.example'],
        ]);
      });

      test('rejects a source for a different addressable list', () {
        final list = UserList(
          id: 'punk-friends',
          name: 'Punk Friends',
          pubkeys: const [memberPubkeyA],
          createdAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
        );

        expect(
          () => Nip51PeopleListCodec.encode(
            list,
            sourceTags: const [
              ['d', 'some-other-list'],
              ['p', memberPubkeyA],
            ],
            sourceContent: '',
          ),
          throwsArgumentError,
        );
      });

      test('creates a kind 30000 follow set with all optional tags', () {
        final list = UserList(
          id: 'punk-friends',
          name: 'Punk Friends',
          description: 'people from the early crew',
          imageUrl: 'https://example.com/list.png',
          pubkeys: const [memberPubkeyA, memberPubkeyB],
          createdAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
        );

        final payload = Nip51PeopleListCodec.encode(list);

        expect(payload.kind, equals(30000));
        expect(payload.content, isEmpty);
        expect(
          payload.tags,
          containsAll(<List<String>>[
            const ['d', 'punk-friends'],
            const ['title', 'Punk Friends'],
            const ['description', 'people from the early crew'],
            const ['image', 'https://example.com/list.png'],
          ]),
        );
        final pTagValues = payload.tags
            .where((tag) => tag.isNotEmpty && tag.first == 'p')
            .map((tag) => tag[1])
            .toList();
        expect(pTagValues, equals(list.pubkeys));
      });

      test('omits description and image when empty or whitespace', () {
        final list = UserList(
          id: 'no-extras',
          name: 'No Extras',
          description: '   ',
          imageUrl: '',
          pubkeys: const [memberPubkeyA],
          createdAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
        );

        final payload = Nip51PeopleListCodec.encode(list);

        final tagNames = payload.tags.map((tag) => tag.first).toList();
        expect(tagNames, isNot(contains('description')));
        expect(tagNames, isNot(contains('image')));
      });

      test('emits exactly one p tag per full pubkey', () {
        final list = UserList(
          id: 'two-members',
          name: 'Two Members',
          pubkeys: const [memberPubkeyA, memberPubkeyB],
          createdAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
        );

        final payload = Nip51PeopleListCodec.encode(list);
        final pTags = payload.tags
            .where((tag) => tag.isNotEmpty && tag.first == 'p')
            .toList();

        expect(pTags, hasLength(2));
        expect(pTags[0][1], equals(memberPubkeyA));
        expect(pTags[1][1], equals(memberPubkeyB));
      });
    });

    group('encodeInfoEdit', () {
      UserList renamed({String? description}) => UserList(
        id: 'punk-friends',
        name: 'Punk Family',
        description: description,
        pubkeys: const [memberPubkeyA],
        createdAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
      );

      test('rewrites title and description in place, keeping the rest', () {
        const ciphertext = 'nip44-ciphertext-written-by-another-client';

        final payload = Nip51PeopleListCodec.encodeInfoEdit(
          renamed(description: 'the whole family'),
          sourceTags: const [
            ['d', 'punk-friends', 'extra-position'],
            ['title', 'Punk Friends'],
            ['description', 'people from the early crew'],
            ['image', 'https://example.com/list.png'],
            ['p', memberPubkeyA, 'wss://relay.example', 'friend'],
            ['t', 'nostr'],
          ],
          sourceContent: ciphertext,
        );

        expect(payload.kind, Nip51PeopleListCodec.kind);
        expect(payload.tags, const [
          ['d', 'punk-friends', 'extra-position'],
          ['title', 'Punk Family'],
          ['description', 'the whole family'],
          ['image', 'https://example.com/list.png'],
          ['p', memberPubkeyA, 'wss://relay.example', 'friend'],
          ['t', 'nostr'],
        ]);
        expect(payload.content, ciphertext);
      });

      test('adds a title after d and a description after it when the '
          'source has neither', () {
        final payload = Nip51PeopleListCodec.encodeInfoEdit(
          renamed(description: 'the whole family'),
          sourceTags: const [
            ['alt', 'Follow set'],
            ['d', 'punk-friends'],
            ['p', memberPubkeyA],
          ],
          sourceContent: '',
        );

        expect(payload.tags, const [
          ['alt', 'Follow set'],
          ['d', 'punk-friends'],
          ['title', 'Punk Family'],
          ['description', 'the whole family'],
          ['p', memberPubkeyA],
        ]);
      });

      test('drops the description tag for a blank description', () {
        final payload = Nip51PeopleListCodec.encodeInfoEdit(
          renamed(description: '   '),
          sourceTags: const [
            ['d', 'punk-friends'],
            ['title', 'Punk Friends'],
            ['description', 'people from the early crew'],
            ['p', memberPubkeyA],
          ],
          sourceContent: '',
        );

        expect(payload.tags, const [
          ['d', 'punk-friends'],
          ['title', 'Punk Family'],
          ['p', memberPubkeyA],
        ]);
      });

      test('keeps one title and one description', () {
        final payload = Nip51PeopleListCodec.encodeInfoEdit(
          renamed(description: 'the whole family'),
          sourceTags: const [
            ['d', 'punk-friends'],
            ['title', 'Punk Friends'],
            ['title', 'Stale duplicate'],
            ['description', 'people from the early crew'],
            ['description', 'stale duplicate'],
          ],
          sourceContent: '',
        );

        expect(payload.tags, const [
          ['d', 'punk-friends'],
          ['title', 'Punk Family'],
          ['description', 'the whole family'],
        ]);
      });

      test('rejects a source for a different addressable list', () {
        expect(
          () => Nip51PeopleListCodec.encodeInfoEdit(
            renamed(),
            sourceTags: const [
              ['d', 'some-other-list'],
              ['title', 'Punk Friends'],
            ],
            sourceContent: '',
          ),
          throwsArgumentError,
        );
      });

      test('round-trips through decode', () {
        final payload = Nip51PeopleListCodec.encodeInfoEdit(
          renamed(description: 'the whole family'),
          sourceTags: const [
            ['d', 'punk-friends'],
            ['title', 'Punk Friends'],
            ['p', memberPubkeyA],
          ],
          sourceContent: '',
        );
        final event = Event(
          ownerPubkey,
          payload.kind,
          payload.tags,
          payload.content,
          createdAt: 1710000000,
        );

        final decoded = Nip51PeopleListCodec.decode(event);
        expect(decoded, isNotNull);
        expect(decoded!.name, 'Punk Family');
        expect(decoded.description, 'the whole family');
        expect(decoded.pubkeys, const [memberPubkeyA]);
      });
    });

    group('encodeReserved', () {
      test('edits members over the complete source event', () {
        final payload = Nip51PeopleListCodec.encodeReserved(
          dTag: Nip51PeopleListCodec.notifyDTag,
          title: 'Notify',
          pubkeys: const [memberPubkeyA, memberPubkeyB],
          sourceTags: const [
            ['d', 'notify', 'extra-position'],
            ['title', 'Renamed elsewhere'],
            ['p', memberPubkeyA, 'wss://relay.example', 'friend'],
            ['p', memberPubkeyA, 'wss://backup.example'],
            ['alt', 'Notification subscriptions'],
          ],
          sourceContent: 'nip44-ciphertext-written-by-another-client',
        );

        expect(payload.tags, const [
          ['d', 'notify', 'extra-position'],
          ['title', 'Renamed elsewhere'],
          ['p', memberPubkeyA, 'wss://relay.example', 'friend'],
          ['p', memberPubkeyA, 'wss://backup.example'],
          ['alt', 'Notification subscriptions'],
          ['p', memberPubkeyB],
        ]);
        expect(payload.content, 'nip44-ciphertext-written-by-another-client');
      });

      test('removes every source tag for a removed member', () {
        final payload = Nip51PeopleListCodec.encodeReserved(
          dTag: Nip51PeopleListCodec.notifyDTag,
          title: 'Notify',
          pubkeys: const [memberPubkeyB],
          sourceTags: const [
            ['d', 'notify'],
            ['p', memberPubkeyA, 'wss://relay.example'],
            ['p', memberPubkeyA, 'wss://backup.example'],
            ['p', memberPubkeyB, 'wss://relay.example'],
          ],
          sourceContent: '',
        );

        expect(payload.tags, const [
          ['d', 'notify'],
          ['p', memberPubkeyB, 'wss://relay.example'],
        ]);
      });

      test('rejects partial or mismatched source data', () {
        expect(
          () => Nip51PeopleListCodec.encodeReserved(
            dTag: Nip51PeopleListCodec.notifyDTag,
            title: 'Notify',
            pubkeys: const [],
            sourceTags: const [
              ['d', 'notify'],
            ],
          ),
          throwsArgumentError,
        );
        expect(
          () => Nip51PeopleListCodec.encodeReserved(
            dTag: Nip51PeopleListCodec.notifyDTag,
            title: 'Notify',
            pubkeys: const [],
            sourceTags: const [
              ['d', 'block'],
            ],
            sourceContent: '',
          ),
          throwsArgumentError,
        );
      });
    });

    group('decode', () {
      test('review regression repeated p tags represent one member', () {
        final event = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'crew'],
            ['title', 'Crew'],
            ['p', memberPubkeyA, 'wss://first.example'],
            ['p', memberPubkeyA, 'wss://second.example'],
            ['p', memberPubkeyB],
          ],
          'ciphertext',
          createdAt: 100,
        );
        final decoded = Nip51PeopleListCodec.decode(event)!;
        expect(decoded.pubkeys, [memberPubkeyA, memberPubkeyB]);
        final encoded = Nip51PeopleListCodec.encode(
          decoded,
          sourceTags: event.tags,
          sourceContent: event.content,
        );
        expect(encoded.tags, event.tags);
        expect(encoded.content, event.content);
      });
      test('parses a kind 30000 event into a UserList', () {
        final event = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'punk-friends'],
            ['title', 'Punk Friends'],
            ['description', 'people from the early crew'],
            ['image', 'https://example.com/list.png'],
            ['p', memberPubkeyA],
            ['p', memberPubkeyB],
          ],
          '',
          createdAt: 1710000000,
        );

        final decoded = Nip51PeopleListCodec.decode(event);

        expect(decoded, isNotNull);
        expect(decoded!.id, equals('punk-friends'));
        expect(decoded.name, equals('Punk Friends'));
        expect(decoded.description, equals('people from the early crew'));
        expect(decoded.imageUrl, equals('https://example.com/list.png'));
        expect(decoded.pubkeys, equals([memberPubkeyA, memberPubkeyB]));
        expect(
          decoded.createdAt,
          equals(
            DateTime.fromMillisecondsSinceEpoch(1710000000 * 1000, isUtc: true),
          ),
        );
      });

      test('prefers title over d when both are present', () {
        final event = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'punk-friends'],
            ['title', 'Punk Friends'],
            ['p', memberPubkeyA],
          ],
          '',
          createdAt: 1710000000,
        );

        expect(
          Nip51PeopleListCodec.decode(event)!.name,
          equals('Punk Friends'),
        );
      });

      test('falls back to d when title is missing', () {
        final event = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'punk-friends'],
            ['p', memberPubkeyA],
          ],
          '',
          createdAt: 1710000000,
        );

        expect(
          Nip51PeopleListCodec.decode(event)!.name,
          equals('punk-friends'),
        );
      });

      test('returns null when d tag is missing', () {
        final event = Event(
          ownerPubkey,
          30000,
          const [
            ['title', 'Nameless'],
            ['p', memberPubkeyA],
          ],
          '',
          createdAt: 1710000000,
        );

        expect(Nip51PeopleListCodec.decode(event), isNull);
      });

      test('returns null for the app block-list kind 30000 event', () {
        final event = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'block'],
            ['p', memberPubkeyA],
          ],
          '',
          createdAt: 1710000000,
        );

        expect(Nip51PeopleListCodec.decode(event), isNull);
      });

      test('returns null for the app notify-list kind 30000 event', () {
        final event = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'notify'],
            ['title', 'Notify'],
            ['p', memberPubkeyA],
          ],
          '',
          createdAt: 1710000000,
        );

        expect(Nip51PeopleListCodec.decode(event), isNull);
      });

      test('decodeReservedMembers reads members of the notify list', () {
        final event = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'notify'],
            ['p', memberPubkeyA],
            ['p', memberPubkeyB],
          ],
          '',
          createdAt: 1710000000,
        );

        expect(
          Nip51PeopleListCodec.decodeReservedMembers(event, dTag: 'notify'),
          equals([memberPubkeyA, memberPubkeyB]),
        );
      });

      test('decodeReservedMembers distinguishes empty from absent', () {
        final emptyList = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'notify'],
          ],
          '',
          createdAt: 1710000000,
        );
        final otherList = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'block'],
            ['p', memberPubkeyA],
          ],
          '',
          createdAt: 1710000000,
        );

        expect(
          Nip51PeopleListCodec.decodeReservedMembers(emptyList, dTag: 'notify'),
          isEmpty,
        );
        expect(
          Nip51PeopleListCodec.decodeReservedMembers(otherList, dTag: 'notify'),
          isNull,
        );
      });

      test('encodeReserved edits a tags when addresses are given', () {
        const seriesA = '30005:$memberPubkeyA:one';
        const seriesB = '30005:$memberPubkeyB:two';
        final payload = Nip51PeopleListCodec.encodeReserved(
          dTag: Nip51PeopleListCodec.notifyDTag,
          title: 'Notify',
          pubkeys: const [memberPubkeyA],
          addresses: const [seriesB],
          sourceTags: const [
            ['d', 'notify'],
            ['p', memberPubkeyA],
            ['a', seriesA, 'wss://relay.example'],
            ['a', ''],
          ],
          sourceContent: '',
        );

        expect(payload.tags, const [
          ['d', 'notify'],
          ['p', memberPubkeyA],
          ['a', ''],
          ['a', seriesB],
        ]);
      });

      test('encodeReserved keeps every a tag when addresses are null', () {
        const series = '30005:$memberPubkeyA:one';
        final payload = Nip51PeopleListCodec.encodeReserved(
          dTag: Nip51PeopleListCodec.notifyDTag,
          title: 'Notify',
          pubkeys: const [memberPubkeyB],
          sourceTags: const [
            ['d', 'notify'],
            ['p', memberPubkeyA],
            ['a', series],
          ],
          sourceContent: '',
        );

        expect(payload.tags, const [
          ['d', 'notify'],
          ['a', series],
          ['p', memberPubkeyB],
        ]);
      });

      test('encodeReserved writes addresses on a new list', () {
        const series = '30005:$memberPubkeyA:one';
        final payload = Nip51PeopleListCodec.encodeReserved(
          dTag: Nip51PeopleListCodec.notifyDTag,
          title: 'Notify',
          pubkeys: const [memberPubkeyB],
          addresses: const [series, series, ''],
        );

        expect(payload.tags, const [
          ['d', 'notify'],
          ['title', 'Notify'],
          ['p', memberPubkeyB],
          ['a', series],
        ]);
      });

      test('decodeReservedAddresses reads a tags of the notify list only', () {
        const series = '30005:$memberPubkeyA:one';
        Event list(String dTag) => Event(
          ownerPubkey,
          30000,
          [
            ['d', dTag],
            ['p', memberPubkeyA],
            const ['a', series],
            const ['a', series],
          ],
          '',
          createdAt: 1710000000,
        );

        expect(
          Nip51PeopleListCodec.decodeReservedAddresses(
            list('notify'),
            dTag: 'notify',
          ),
          equals([series]),
        );
        expect(
          Nip51PeopleListCodec.decodeReservedAddresses(
            list('block'),
            dTag: 'notify',
          ),
          isNull,
        );
        expect(
          Nip51PeopleListCodec.decodeReservedAddresses(
            Event(
              ownerPubkey,
              30001,
              const [
                ['d', 'notify'],
              ],
              '',
              createdAt: 1710000000,
            ),
            dTag: 'notify',
          ),
          isNull,
        );
      });

      test('encodeReserved round-trips through decodeReservedMembers', () {
        final payload = Nip51PeopleListCodec.encodeReserved(
          dTag: Nip51PeopleListCodec.notifyDTag,
          title: 'Notify',
          pubkeys: [memberPubkeyA, memberPubkeyB],
        );
        final event = Event(
          ownerPubkey,
          payload.kind,
          payload.tags,
          payload.content,
          createdAt: 1710000000,
        );

        expect(
          Nip51PeopleListCodec.decodeReservedMembers(
            event,
            dTag: Nip51PeopleListCodec.notifyDTag,
          ),
          equals([memberPubkeyA, memberPubkeyB]),
        );
        // Must stay invisible to the user-facing list collection.
        expect(Nip51PeopleListCodec.decode(event), isNull);
      });

      test('returns null for non kind 30000 events', () {
        final event = Event(
          ownerPubkey,
          30001,
          const [
            ['d', 'punk-friends'],
            ['p', memberPubkeyA],
          ],
          '',
          createdAt: 1710000000,
        );

        expect(Nip51PeopleListCodec.decode(event), isNull);
      });

      test('preserves full 64-char pubkeys without truncating', () {
        final event = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'full-pubkeys'],
            ['p', memberPubkeyA],
            ['p', memberPubkeyB],
          ],
          '',
          createdAt: 1710000000,
        );

        final decoded = Nip51PeopleListCodec.decode(event)!;

        expect(decoded.pubkeys[0], equals(memberPubkeyA));
        expect(decoded.pubkeys[0], hasLength(64));
        expect(decoded.pubkeys[1], equals(memberPubkeyB));
        expect(decoded.pubkeys[1], hasLength(64));
      });

      test('skips p tags with empty pubkey values', () {
        final event = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'mixed-p-tags'],
            ['p', ''],
            ['p', memberPubkeyA],
          ],
          '',
          createdAt: 1710000000,
        );

        final decoded = Nip51PeopleListCodec.decode(event)!;
        expect(decoded.pubkeys, equals([memberPubkeyA]));
      });

      test('populates nostrEventId from the event id when non-empty', () {
        final event = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'with-id'],
            ['p', memberPubkeyA],
          ],
          '',
          createdAt: 1710000000,
        );

        final decoded = Nip51PeopleListCodec.decode(event)!;
        expect(decoded.nostrEventId, equals(event.id));
        expect(decoded.nostrEventId, isNotEmpty);
      });

      test('sets updatedAt to a UTC DateTime derived from createdAt', () {
        final event = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'utc-check'],
            ['p', memberPubkeyA],
          ],
          '',
          createdAt: 1710000000,
        );

        final decoded = Nip51PeopleListCodec.decode(event)!;

        expect(decoded.updatedAt.isUtc, isTrue);
        expect(
          decoded.updatedAt,
          equals(
            DateTime.fromMillisecondsSinceEpoch(1710000000 * 1000, isUtc: true),
          ),
        );
      });

      test('sets createdAt to a UTC DateTime derived from createdAt', () {
        final event = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'utc-created'],
            ['p', memberPubkeyA],
          ],
          '',
          createdAt: 1710000000,
        );

        final decoded = Nip51PeopleListCodec.decode(event)!;

        expect(decoded.createdAt.isUtc, isTrue);
      });

      test('returns a UserList with empty pubkeys when no p tags present', () {
        // The codec itself does not filter by membership — empty
        // member lists decode to a `UserList` with `pubkeys: []`.
        // Callers (e.g. public search) are responsible for rejecting
        // these when empty lists are not a meaningful result.
        final event = Event(
          ownerPubkey,
          30000,
          const [
            ['d', 'no-members'],
            ['title', 'No Members'],
          ],
          '',
          createdAt: 1710000000,
        );

        final decoded = Nip51PeopleListCodec.decode(event);

        expect(decoded, isNotNull);
        expect(decoded!.pubkeys, isEmpty);
      });
    });

    group('hasExpired', () {
      final now = DateTime.utc(2027);
      final nowSeconds = now.millisecondsSinceEpoch ~/ 1000;

      test('is true once the expiration timestamp has been reached', () {
        expect(
          Nip51PeopleListCodec.hasExpired([
            ['d', 'l'],
            ['expiration', '$nowSeconds'],
          ], now: now),
          isTrue,
        );
      });

      test('is false while the expiration is still ahead', () {
        expect(
          Nip51PeopleListCodec.hasExpired([
            ['d', 'l'],
            ['expiration', '${nowSeconds + 1}'],
          ], now: now),
          isFalse,
        );
      });

      test('is false without an expiration tag', () {
        expect(
          Nip51PeopleListCodec.hasExpired(const [
            ['d', 'l'],
          ], now: now),
          isFalse,
        );
      });

      test('ignores an expiration value that is not a timestamp', () {
        expect(
          Nip51PeopleListCodec.hasExpired(const [
            ['d', 'l'],
            ['expiration', 'soon'],
          ], now: now),
          isFalse,
        );
      });
    });

    group('client tag', () {
      final list = UserList(
        id: 'shared',
        name: 'Renamed',
        pubkeys: const [memberPubkeyA],
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );
      const source = [
        ['d', 'shared'],
        ['title', 'Shared'],
        ['client', 'Another App', '31990:abc:app'],
        ['p', memberPubkeyA],
      ];

      test('a membership edit drops the source client tag', () {
        final payload = Nip51PeopleListCodec.encode(
          list,
          sourceTags: source,
          sourceContent: '',
        );

        expect(payload.tags.where((t) => t.first == 'client'), isEmpty);
        expect(payload.tags, contains(equals(const ['title', 'Shared'])));
      });

      test('an info edit drops the source client tag', () {
        final payload = Nip51PeopleListCodec.encodeInfoEdit(
          list,
          sourceTags: source,
          sourceContent: '',
        );

        expect(payload.tags.where((t) => t.first == 'client'), isEmpty);
        expect(payload.tags, contains(equals(const ['title', 'Renamed'])));
      });

      test('a reserved list edit drops the source client tag', () {
        final payload = Nip51PeopleListCodec.encodeReserved(
          dTag: Nip51PeopleListCodec.notifyDTag,
          title: 'Notify',
          pubkeys: const [memberPubkeyA],
          sourceTags: const [
            ['d', 'notify'],
            ['client', 'Another App'],
            ['p', memberPubkeyA],
          ],
          sourceContent: '',
        );

        expect(payload.tags.where((t) => t.first == 'client'), isEmpty);
      });
    });
  });
}
