// ABOUTME: Tests publishing a video's calendar event, reading who said they
// ABOUTME: come to it, and publishing a viewer's RSVP.

import 'dart:async';

import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:rsvp_repository/rsvp_repository.dart';
import 'package:test/test.dart';

class _MockNostrClient extends Mock implements NostrClient {}

String _hex(int n) => n.toRadixString(16).padLeft(64, '0');

final String _host = _hex(1);
final String _viewer = _hex(2);
final String _address = '31923:$_host:skate-1';
const _relay = 'wss://relay.divine.video';
const _silentRelay = 'wss://silent.example';

final _event = CalendarEvent(
  id: 'skate-1',
  title: 'Skate session',
  start: DateTime.utc(2026, 12, 5, 14),
);

Event _signed({
  required int kind,
  required List<List<String>> tags,
  String? pubkey,
  int createdAt = 1000,
  String? id,
}) => Event.fromJson({
  'id': id ?? _hex(kind + createdAt + (pubkey ?? _viewer).hashCode),
  'pubkey': pubkey ?? _viewer,
  'created_at': createdAt,
  'kind': kind,
  'tags': tags,
  'content': '',
  'sig': '',
});

Event _rsvp(
  String pubkey,
  String status, {
  int createdAt = 1000,
  String? address,
  String? id,
}) => _signed(
  kind: RsvpRepository.rsvpKind,
  pubkey: pubkey,
  createdAt: createdAt,
  id: id,
  tags: [
    ['a', address ?? _address],
    ['d', address ?? _address],
    ['status', status],
  ],
);

PublishOutcome _outcome({required bool accepted}) => PublishOutcome(
  eventId: _hex(5),
  acceptedBy: accepted ? const [_relay] : const [],
  rejectedBy: accepted ? const {} : const {_relay: 'blocked: kind'},
  noResponseFrom: const [],
);

void main() {
  late _MockNostrClient nostrClient;
  late List<({int kind, List<List<String>> tags, int? createdAt})> signed;
  late bool signs;
  late String? pubkey;
  late String? signAs;
  late int now;
  late RsvpBlockFilter? blockFilter;
  late bool restricted;
  late Future<void>? approval;

  setUpAll(() {
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(_rsvp(_viewer, 'accepted'));
  });

  setUp(() {
    nostrClient = _MockNostrClient();
    signed = [];
    signs = true;
    pubkey = _viewer;
    signAs = null;
    now = 1500;
    blockFilter = null;
    restricted = false;
    approval = null;
  });

  RsvpRepository repository() => RsvpRepository(
    nostrClient: nostrClient,
    currentPubkey: () => pubkey,
    blockFilter: blockFilter,
    isRestricted: () => restricted,
    now: () => now,
    signEvent:
        ({required kind, required content, required tags, createdAt}) async {
          signed.add((kind: kind, tags: tags, createdAt: createdAt));
          // An external signer waits for the account to approve.
          await approval;
          if (!signs) return null;
          return _signed(
            kind: kind,
            tags: tags,
            pubkey: signAs ?? pubkey,
            createdAt: createdAt ?? now,
          );
        },
  );

  void stubCurrent(CurrentVersionRead read) => when(
    () => nostrClient.readCurrentVersion(
      kind: any(named: 'kind'),
      pubkey: any(named: 'pubkey'),
      dTag: any(named: 'dTag'),
    ),
  ).thenAnswer((_) async => read);

  void stubSilentRelay() {
    when(() => nostrClient.defaultRelayUrl).thenReturn(_relay);
    stubCurrent(
      const CurrentVersionFailed(
        noRelay: false,
        answeredRelays: [_relay],
        unansweredRelays: [_silentRelay],
      ),
    );
  }

  final namesTheSilentRelay = isA<RsvpException>().having(
    (error) => error.gap,
    'gap',
    equals(const RelaysUnanswered([_silentRelay])),
  );

  void stubPublish({bool accepted = true}) => when(
    () => nostrClient.publishEventAwaitOk(any()),
  ).thenAnswer((_) async => _outcome(accepted: accepted));

  void stubRsvps(List<Event> events) => when(
    () => nostrClient.queryEvents(any()),
  ).thenAnswer((_) async => events);

  group('publishCalendarEvent', () {
    setUp(() => pubkey = _host);

    test('publishes a new event and returns its address', () async {
      stubCurrent(const CurrentVersionAbsent());
      stubPublish();

      final address = await repository().publishCalendarEvent(_event);

      expect(address, equals(_address));
      expect(signed.single.kind, equals(CalendarEvent.eventKind));
      expect(signed.single.tags, equals(_event.toTags()));
      expect(signed.single.createdAt, isNull);
      verify(
        () => nostrClient.readCurrentVersion(
          kind: CalendarEvent.eventKind,
          pubkey: _host,
          dTag: 'skate-1',
        ),
      ).called(1);
    });

    test('stamps a replacement after the version it replaces', () async {
      stubCurrent(
        CurrentVersionFound(
          _signed(kind: CalendarEvent.eventKind, tags: [], createdAt: 2000),
        ),
      );
      stubPublish();

      await repository().publishCalendarEvent(_event);

      expect(signed.single.createdAt, equals(2001));
    });

    test('refuses an account that may not plan an event, as asked after the '
        'read', () async {
      when(
        () => nostrClient.readCurrentVersion(
          kind: any(named: 'kind'),
          pubkey: any(named: 'pubkey'),
          dTag: any(named: 'dTag'),
        ),
      ).thenAnswer((_) async {
        // The verdict arrives while the version it replaces is read.
        restricted = true;
        return const CurrentVersionAbsent();
      });

      await expectLater(
        repository().publishCalendarEvent(_event),
        throwsA(isA<RsvpRestrictedException>()),
      );
      expect(signed, isEmpty);
      verifyNever(() => nostrClient.publishEventAwaitOk(any()));
    });

    test('sends nothing when the account may no longer plan an event once '
        'it is signed', () async {
      stubCurrent(const CurrentVersionAbsent());
      stubPublish();
      final approved = Completer<void>();
      approval = approved.future;

      final publishing = repository().publishCalendarEvent(_event);
      await pumpEventQueue();
      expect(signed, hasLength(1));
      // The verdict arrives while the signer waits for approval.
      restricted = true;
      approved.complete();

      await expectLater(publishing, throwsA(isA<RsvpRestrictedException>()));
      verifyNever(() => nostrClient.publishEventAwaitOk(any()));
    });

    test('publishes the event stamped now when a relay did not answer the '
        'read', () async {
      stubCurrent(
        const CurrentVersionFailed(
          noRelay: false,
          answeredRelays: [_relay],
          unansweredRelays: ['wss://silent.example'],
        ),
      );
      stubPublish();

      final address = await repository().publishCalendarEvent(_event);

      expect(address, equals(_address));
      expect(signed.single.tags, equals(_event.toTags()));
      expect(signed.single.createdAt, isNull);
      verify(() => nostrClient.publishEventAwaitOk(any())).called(1);
    });

    test('throws without an account to publish as', () async {
      pubkey = null;

      await expectLater(
        repository().publishCalendarEvent(_event),
        throwsA(isA<RsvpException>()),
      );
    });

    test('throws when it cannot be signed', () async {
      stubCurrent(const CurrentVersionAbsent());
      signs = false;

      await expectLater(
        repository().publishCalendarEvent(_event),
        throwsA(isA<RsvpException>()),
      );
    });

    test('sends nothing signed by an account it did not read for', () async {
      stubCurrent(const CurrentVersionAbsent());
      stubPublish();
      signAs = _viewer;

      await expectLater(
        repository().publishCalendarEvent(_event),
        throwsA(isA<RsvpException>()),
      );
      verifyNever(() => nostrClient.publishEventAwaitOk(any()));
    });

    test('throws with the outcome when no relay took it', () async {
      stubCurrent(const CurrentVersionAbsent());
      stubPublish(accepted: false);

      await expectLater(
        repository().publishCalendarEvent(_event),
        throwsA(
          isA<RsvpException>().having(
            (e) => e.outcome?.failed,
            'outcome failed',
            isTrue,
          ),
        ),
      );
    });

    test('throws when the publish itself fails', () async {
      stubCurrent(const CurrentVersionAbsent());
      when(
        () => nostrClient.publishEventAwaitOk(any()),
      ).thenThrow(Exception('socket closed'));

      await expectLater(
        repository().publishCalendarEvent(_event),
        throwsA(
          isA<RsvpException>().having(
            (e) => e.toString(),
            'toString',
            contains('socket closed'),
          ),
        ),
      );
    });
  });

  group('fetchAttendance', () {
    test("counts each person's latest RSVP, the newest first", () async {
      final first = _hex(10);
      final second = _hex(11);
      final changedMind = _hex(12);
      stubRsvps([
        _rsvp(first, 'accepted'),
        _rsvp(second, 'accepted', createdAt: 1200),
        _rsvp(changedMind, 'accepted'),
        _rsvp(changedMind, 'declined', createdAt: 1100),
        _rsvp(_viewer, 'tentative'),
      ]);

      final attendance = await repository().fetchAttendance(_address);

      expect(
        attendance,
        equals(
          RsvpAttendance(
            going: [second, first],
            ownStatus: RsvpStatus.tentative,
          ),
        ),
      );
      expect(attendance.count, equals(2));
      expect(attendance.isGoing, isFalse);
      final filters =
          verify(() => nostrClient.queryEvents(captureAny())).captured.single
              as List<Filter>;
      expect(filters, hasLength(2));
      final [crowd, own] = filters;
      expect(crowd.kinds, equals([RsvpRepository.rsvpKind]));
      expect(crowd.a, equals([_address]));
      expect(own.kinds, equals([RsvpRepository.rsvpKind]));
      expect(own.authors, equals([_viewer]));
      expect(own.d, equals([_address]));
    });

    test(
      'keeps those the block filter hides, for visible to leave out',
      () async {
        final friend = _hex(10);
        final blocked = _hex(11);
        blockFilter = {blocked}.contains;
        stubRsvps([
          _rsvp(friend, 'accepted'),
          _rsvp(blocked, 'accepted', createdAt: 1200),
        ]);

        final attendance = await repository().fetchAttendance(_address);

        expect(attendance.going, equals([blocked, friend]));
      },
    );

    test('breaks a tie between versions by the lower id', () async {
      final person = _hex(10);
      stubRsvps([
        _rsvp(person, 'declined', id: _hex(901)),
        _rsvp(person, 'accepted', id: _hex(900)),
      ]);

      final attendance = await repository().fetchAttendance(_address);

      expect(attendance.going, equals([person]));
    });

    test('ignores RSVPs to another event or with no status it knows', () async {
      stubRsvps([
        _rsvp(_hex(10), 'accepted', address: '31923:$_host:other'),
        _rsvp(_hex(11), 'maybe'),
        _signed(
          kind: 1,
          pubkey: _hex(12),
          tags: [
            ['a', _address],
            ['status', 'accepted'],
          ],
        ),
      ]);

      final attendance = await repository().fetchAttendance(_address);

      expect(attendance.going, isEmpty);
      expect(attendance.ownStatus, isNull);
    });

    test('says the count is a floor when the read was full', () async {
      stubRsvps([
        for (var i = 0; i < RsvpRepository.maxRsvpsRead; i++)
          _rsvp(_hex(1000 + i), 'accepted'),
      ]);

      final attendance = await repository().fetchAttendance(_address);

      expect(attendance.countIsAtLeast, isTrue);
    });

    test('counts the viewer answer both reads return once', () async {
      final own = _rsvp(_viewer, 'accepted');
      stubRsvps([
        for (var i = 0; i < RsvpRepository.maxRsvpsRead - 2; i++)
          _rsvp(_hex(1000 + i), 'accepted'),
        own,
        own,
      ]);

      final attendance = await repository().fetchAttendance(_address);

      expect(attendance.countIsAtLeast, isFalse);
      expect(attendance.count, equals(RsvpRepository.maxRsvpsRead - 1));
      expect(attendance.isGoing, isTrue);
    });

    test('has no own answer when signed out', () async {
      pubkey = null;
      stubRsvps([_rsvp(_viewer, 'accepted')]);

      final attendance = await repository().fetchAttendance(_address);

      expect(attendance.ownStatus, isNull);
      expect(attendance.going, equals([_viewer]));
      final filters =
          verify(() => nostrClient.queryEvents(captureAny())).captured.single
              as List<Filter>;
      expect(filters, hasLength(1));
    });

    test('throws for an address of no calendar event', () async {
      expect(
        () => repository().fetchAttendance('34236:$_host:x'),
        throwsArgumentError,
      );
    });
  });

  group('visible', () {
    final friend = _hex(10);
    final blocked = _hex(11);
    final everyone = RsvpAttendance(
      going: [_viewer, friend, blocked],
      countIsAtLeast: true,
      ownStatus: RsvpStatus.accepted,
    );

    test('leaves out and does not count those the viewer cannot see', () {
      blockFilter = {blocked}.contains;

      final attendance = repository().visible(everyone);

      expect(attendance.going, equals([_viewer, friend]));
      expect(attendance.count, equals(2));
      expect(attendance.countIsAtLeast, isTrue);
      expect(attendance.ownStatus, equals(RsvpStatus.accepted));
    });

    test('keeps the viewer coming whatever the block filter says', () {
      blockFilter = (_) => true;

      final attendance = repository().visible(everyone);

      expect(attendance.going, equals([_viewer]));
      expect(attendance.isGoing, isTrue);
    });

    test('asks the block filter each time, without reading again', () {
      final hidden = <String>{};
      blockFilter = hidden.contains;
      final rsvps = repository();

      final before = rsvps.visible(everyone);
      hidden.add(friend);
      final after = rsvps.visible(everyone);

      expect(before.going, equals([_viewer, friend, blocked]));
      expect(after.going, equals([_viewer, blocked]));
      verifyNever(() => nostrClient.queryEvents(any()));
    });
  });

  group('isRestricted', () {
    test('is false without a restriction to ask', () {
      final rsvps = RsvpRepository(
        nostrClient: nostrClient,
        currentPubkey: () => pubkey,
        signEvent:
            ({
              required kind,
              required content,
              required tags,
              createdAt,
            }) async => null,
      );

      expect(rsvps.isRestricted, isFalse);
    });

    test('follows the restriction as it changes', () {
      final rsvps = repository();
      expect(rsvps.isRestricted, isFalse);

      restricted = true;

      expect(rsvps.isRestricted, isTrue);
    });
  });

  group('respond', () {
    test('replaces the RSVP the viewer sent before on the event', () async {
      stubCurrent(
        CurrentVersionFound(_rsvp(_viewer, 'declined', createdAt: 1600)),
      );
      stubPublish();

      await repository().respond(_address, status: RsvpStatus.accepted);

      expect(signed.single.kind, equals(RsvpRepository.rsvpKind));
      expect(signed.single.createdAt, equals(1601));
      expect(
        signed.single.tags,
        equals([
          ['a', _address],
          ['d', _address],
          ['status', 'accepted'],
          ['p', _host],
        ]),
      );
      verify(
        () => nostrClient.readCurrentVersion(
          kind: RsvpRepository.rsvpKind,
          pubkey: _viewer,
          dTag: _address,
        ),
      ).called(1);
    });

    test(
      'counts its own answer before the relays return it, for a while',
      () async {
        stubCurrent(const CurrentVersionAbsent());
        stubPublish();
        stubRsvps([]);
        final rsvps = repository();

        await rsvps.respond(_address, status: RsvpStatus.accepted);
        final soon = await rsvps.fetchAttendance(_address);
        now += RsvpRepository.ownResponseKept.inSeconds;
        final later = await rsvps.fetchAttendance(_address);

        expect(soon.isGoing, isTrue);
        expect(soon.going, equals([_viewer]));
        expect(later.ownStatus, isNull);
      },
    );

    test('stamps a second answer after the first it sent', () async {
      stubCurrent(const CurrentVersionAbsent());
      stubPublish();
      final rsvps = repository();

      await rsvps.respond(_address, status: RsvpStatus.accepted);
      await rsvps.respond(_address, status: RsvpStatus.declined);

      expect(signed.first.createdAt, isNull);
      expect(signed.last.createdAt, equals(now + 1));
    });

    test('stamps an answer after one another client filed elsewhere', () async {
      final elsewhere = _signed(
        kind: RsvpRepository.rsvpKind,
        createdAt: now + 60,
        tags: [
          ['a', _address],
          ['d', 'another-client'],
          ['status', 'declined'],
        ],
      );
      stubCurrent(const CurrentVersionAbsent());
      stubPublish();
      stubRsvps([elsewhere]);
      final rsvps = repository();

      expect((await rsvps.fetchAttendance(_address)).isGoing, isFalse);
      await rsvps.respond(_address, status: RsvpStatus.accepted);

      expect(signed.single.createdAt, equals(now + 61));
      expect((await rsvps.fetchAttendance(_address)).isGoing, isTrue);
    });

    test('keeps stamping after it when a later read misses it', () async {
      final elsewhere = _signed(
        kind: RsvpRepository.rsvpKind,
        createdAt: now + 60,
        tags: [
          ['a', _address],
          ['d', 'another-client'],
          ['status', 'declined'],
        ],
      );
      stubCurrent(const CurrentVersionAbsent());
      stubPublish();
      final rsvps = repository();
      stubRsvps([elsewhere]);
      await rsvps.fetchAttendance(_address);
      stubRsvps([_rsvp(_viewer, 'accepted', createdAt: now - 100)]);
      await rsvps.fetchAttendance(_address);

      await rsvps.respond(_address, status: RsvpStatus.accepted);

      expect(signed.single.createdAt, equals(now + 61));
    });

    for (final status in [RsvpStatus.accepted, RsvpStatus.tentative]) {
      test('refuses to say a restricted account comes (${status.name}), as '
          'asked after the read', () async {
        when(
          () => nostrClient.readCurrentVersion(
            kind: any(named: 'kind'),
            pubkey: any(named: 'pubkey'),
            dTag: any(named: 'dTag'),
          ),
        ).thenAnswer((_) async {
          // The verdict arrives while the answer it replaces is read.
          restricted = true;
          return const CurrentVersionAbsent();
        });

        await expectLater(
          repository().respond(_address, status: status),
          throwsA(
            isA<RsvpRestrictedException>().having(
              (e) => e.toString(),
              'toString',
              startsWith('RsvpRestrictedException: '),
            ),
          ),
        );
        expect(signed, isEmpty);
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });

      test('sends nothing saying a restricted account comes (${status.name}) '
          'once it is signed', () async {
        stubCurrent(const CurrentVersionAbsent());
        stubPublish();
        final approved = Completer<void>();
        approval = approved.future;

        final answering = repository().respond(_address, status: status);
        await pumpEventQueue();
        expect(signed, hasLength(1));
        // The verdict arrives while the signer waits for approval.
        restricted = true;
        approved.complete();

        await expectLater(
          answering,
          throwsA(isA<RsvpRestrictedException>()),
        );
        verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      });
    }

    test('lets a restricted account say it no longer comes', () async {
      restricted = true;
      stubCurrent(const CurrentVersionAbsent());
      stubPublish();

      await repository().respond(_address, status: RsvpStatus.declined);

      expect(signed.single.tags, contains(equals(['status', 'declined'])));
      verify(() => nostrClient.publishEventAwaitOk(any())).called(1);
    });

    test('sends nothing when a relay did not answer the read, and names '
        'it', () async {
      stubSilentRelay();

      await expectLater(
        repository().respond(_address, status: RsvpStatus.accepted),
        throwsA(namesTheSilentRelay),
      );
      expect(signed, isEmpty);
    });

    test("says so when it was Divine's own relay", () async {
      stubSilentRelay();
      when(() => nostrClient.defaultRelayUrl).thenReturn(_silentRelay);

      await expectLater(
        repository().respond(_address, status: RsvpStatus.accepted),
        throwsA(
          isA<RsvpException>().having(
            (error) => error.gap,
            'gap',
            equals(const DefaultRelayUnanswered()),
          ),
        ),
      );
    });

    test('throws when signed out', () async {
      pubkey = null;

      await expectLater(
        repository().respond(_address, status: RsvpStatus.accepted),
        throwsA(isA<RsvpException>()),
      );
    });

    test('throws when it cannot be signed', () async {
      stubCurrent(const CurrentVersionAbsent());
      signs = false;

      await expectLater(
        repository().respond(_address, status: RsvpStatus.accepted),
        throwsA(isA<RsvpException>()),
      );
    });

    test('sends and keeps nothing signed by another account', () async {
      stubCurrent(const CurrentVersionAbsent());
      stubPublish();
      stubRsvps([]);
      signAs = _hex(3);
      final rsvps = repository();

      await expectLater(
        rsvps.respond(_address, status: RsvpStatus.accepted),
        throwsA(isA<RsvpException>()),
      );
      verifyNever(() => nostrClient.publishEventAwaitOk(any()));
      expect((await rsvps.fetchAttendance(_address)).ownStatus, isNull);
    });

    test('keeps no answer no relay took', () async {
      stubCurrent(const CurrentVersionAbsent());
      stubPublish(accepted: false);
      stubRsvps([]);
      final rsvps = repository();

      await expectLater(
        rsvps.respond(_address, status: RsvpStatus.accepted),
        throwsA(isA<RsvpException>()),
      );
      expect((await rsvps.fetchAttendance(_address)).ownStatus, isNull);
    });

    test('throws for an address of no calendar event', () async {
      await expectLater(
        repository().respond('nope', status: RsvpStatus.accepted),
        throwsArgumentError,
      );
    });
  });
}
