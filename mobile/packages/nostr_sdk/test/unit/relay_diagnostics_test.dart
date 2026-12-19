// ABOUTME: Regression tests for structured relay diagnostics emitted by RelayPool.
// ABOUTME: Proves support-safe metadata is emitted while raw relay frames stay out.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';

class _DiagnosticRelay extends Relay {
  _DiagnosticRelay(String url) : super(url, RelayStatus(url));

  final List<List<dynamic>> sent = [];
  final Completer<void> firstReq = Completer<void>();

  @override
  Future<bool> doConnect() async {
    relayStatus.connected = ClientConnected.connected;
    return true;
  }

  @override
  Future<void> disconnect() async {
    relayStatus.connected = ClientConnected.disconnect;
  }

  @override
  Future<bool> send(
    List<dynamic> message, {
    bool queueIfFailed = true,
    bool skipReconnect = false,
    DateTime? deadline,
  }) async {
    sent.add(message);
    if (message.isNotEmpty && message.first == 'REQ' && !firstReq.isCompleted) {
      firstReq.complete();
    }
    return true;
  }

  Future<void> deliver(List<dynamic> message) async {
    final handler = onMessage;
    expect(handler, isNotNull);
    final dynamic result = handler!(this, message);
    if (result is Future) await result;
  }
}

/// A relay whose socket checks a guarded frame, as a production relay's does.
class _GuardedDiagnosticRelay extends _DiagnosticRelay {
  _GuardedDiagnosticRelay(super.url);

  @override
  bool get supportsGuardedPublish => true;
}

/// A pool that keeps the malformed-frame text it hands to the log.
class _RecordingPool extends RelayPool {
  _RecordingPool(super.localNostr, super.eventFilters, super.tempRelayGener);

  final List<String> malformedLines = [];

  @override
  String malformedFrameLine(
    Relay relay,
    String field,
    String type,
    int index,
    List<dynamic> frame,
  ) {
    final line = super.malformedFrameLine(relay, field, type, index, frame);
    malformedLines.add(line);
    return line;
  }
}

const _signingKey =
    '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';

Event _signed(int kind, String content) =>
    Event(getPublicKey(_signingKey), kind, [], content)..sign(_signingKey);

/// The id [_frame] gives the [n]th event.
String _frameId(int n) => n.toRadixString(16).padLeft(64, '0');

/// An EVENT frame with only what the pool reads, so a test can send hundreds
/// without signing each.
List<dynamic> _frame(int kind, int n) => [
  'EVENT',
  {'id': _frameId(n), 'kind': kind, 'content': ''},
];

void main() {
  group('Relay diagnostics', () {
    late List<RelayDiagnostic> diagnostics;
    late Nostr nostr;

    setUp(() {
      diagnostics = [];
      nostr = Nostr(
        LocalNostrSigner(
          '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12',
        ),
        [],
        (url) => _DiagnosticRelay(url),
        diagnosticsSink: diagnostics.add,
      );
    });

    test('emits connection, dispatch, and settlement metadata', () async {
      final relay = _DiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);

      final subscription = Subscription(
        const [
          {
            'kinds': [1],
          },
        ],
        (_) {},
        id: 'full-subscription-id',
      );
      expect(
        await nostr.relayPool.relayDoQuery(relay, subscription, false),
        isTrue,
      );
      await relay.deliver(['EOSE', subscription.id]);

      expect(diagnostics.map((entry) => entry.site).toList(), [
        RelayDiagnosticSite.connectionLifecycle,
        RelayDiagnosticSite.queryDispatch,
        RelayDiagnosticSite.queryDispatch,
        RelayDiagnosticSite.requestSettlement,
      ]);
      expect(
        diagnostics.map((entry) => entry.message),
        contains(contains('full-subscription-id')),
      );
    });

    test('reports a full-settlement relay that never settles', () async {
      final relay = _DiagnosticRelay('wss://silent.example');
      expect(await nostr.relayPool.add(relay), isTrue);

      await nostr.relayPool.query(
        const [
          {
            'kinds': [1],
          },
        ],
        (_) {},
        id: 'silent-full-settlement-id',
        onComplete: () {},
        requireAllRelaysSettled: true,
      );
      nostr.unsubscribe('silent-full-settlement-id');

      final settlements = diagnostics.where(
        (entry) => entry.site == RelayDiagnosticSite.requestSettlement,
      );
      expect(
        settlements.where(
          (entry) =>
              entry.relayUrl == relay.url &&
              entry.message.contains('did not settle request'),
        ),
        hasLength(1),
      );
      expect(
        settlements.map((entry) => entry.message),
        contains(
          contains(
            'answered=false, closedWithoutAnswer=false, '
            'noRelayTookRequest=false',
          ),
        ),
      );
    });

    test('reports a full-settlement query that no relay took', () async {
      await nostr.relayPool.query(
        const [
          {
            'kinds': [1],
          },
        ],
        (_) {},
        id: 'no-relay-full-settlement-id',
        onComplete: () {},
        requireAllRelaysSettled: true,
      );

      expect(
        diagnostics.map((entry) => entry.message),
        contains(contains('noRelayTookRequest=true')),
      );
      expect(
        diagnostics
            .where(
              (entry) =>
                  entry.site == RelayDiagnosticSite.requestSettlement &&
                  entry.message.contains('noRelayTookRequest=true'),
            )
            .single
            .relayUrl,
        RelayDiagnostic.poolScope,
      );
    });

    test(
      'classifies a refused full-settlement query before teardown',
      () async {
        final relay = _DiagnosticRelay('wss://refused.example');
        expect(await nostr.relayPool.add(relay), isTrue);

        await nostr.relayPool.query(
          const [
            {
              'kinds': [1],
            },
          ],
          (_) {},
          id: 'refused-full-settlement-id',
          onComplete: () {},
          requireAllRelaysSettled: true,
        );
        await relay.deliver([
          'CLOSED',
          'refused-full-settlement-id',
          'error: unavailable',
        ]);
        nostr.unsubscribe('refused-full-settlement-id');

        expect(
          diagnostics.map((entry) => entry.message),
          contains(contains('closedWithoutAnswer=true')),
        );
      },
    );

    test('does not warn when every full-settlement relay settles', () async {
      final relay = _DiagnosticRelay('wss://settled.example');
      expect(await nostr.relayPool.add(relay), isTrue);

      await nostr.relayPool.query(
        const [
          {
            'kinds': [1],
          },
        ],
        (_) {},
        id: 'settled-full-settlement-id',
        onComplete: () {},
        requireAllRelaysSettled: true,
      );
      await relay.deliver(['EOSE', 'settled-full-settlement-id']);

      expect(
        diagnostics.where(
          (entry) =>
              entry.site == RelayDiagnosticSite.requestSettlement &&
              entry.level == RelayDiagnosticLevel.warning,
        ),
        isEmpty,
      );
    });

    test('includes a sanitized NOTICE body but excludes CLOSED body', () async {
      const noticeReason = 'rate-limited: too many concurrent requests';
      const closedReason = 'raw-closed-frame-must-not-enter-support-export';
      final relay = _DiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);

      await relay.deliver(['NOTICE', noticeReason]);
      await relay.deliver(['CLOSED', 'full-subscription-id', closedReason]);

      final exportedMessages = diagnostics
          .map((entry) => entry.message)
          .join('\n');
      expect(exportedMessages, contains(noticeReason));
      expect(exportedMessages, isNot(contains(closedReason)));
      expect(
        diagnostics.map((entry) => entry.site),
        containsAll([
          RelayDiagnosticSite.notice,
          RelayDiagnosticSite.requestSettlement,
        ]),
      );
    });

    test('sanitizes and bounds NOTICE diagnostics', () async {
      final relay = _DiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      final publicEventId = 'a' * 64;

      await relay.deliver([
        'NOTICE',
        'denied\npassword=hunter2 authorization: Bearer token-value '
            'nsec1${'q' * 58} event=$publicEventId',
      ]);
      await relay.deliver(['NOTICE', 'word ${'x' * 300}']);

      final notices = diagnostics
          .where((entry) => entry.site == RelayDiagnosticSite.notice)
          .map((entry) => entry.message)
          .toList();
      expect(notices.first, isNot(contains('hunter2')));
      expect(notices.first, isNot(contains('token-value')));
      expect(notices.first, isNot(contains('nsec1')));
      expect(notices.first, isNot(contains('\n')));
      expect(notices.first, contains(publicEventId));
      expect(notices.last, contains('[truncated]'));
      expect(notices.last, isNot(contains('x')));
    });

    test('includes a sanitized AUTH rejection reason in diagnostics', () async {
      final relay = _DiagnosticRelay('wss://auth-rejects.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      final pending = nostr.queryEventsDetailed(
        [
          {
            'kinds': [1],
          },
        ],
        timeout: const Duration(milliseconds: 200),
        requireAllRelaysSettled: true,
      );

      await relay.firstReq.future;
      await relay.deliver(['AUTH', 'test-challenge']);
      final authFrame = relay.sent.firstWhere(
        (message) => message.first == 'AUTH',
      );
      final authEventId = (authFrame[1] as Map)['id'] as String;
      await relay.deliver([
        'OK',
        authEventId,
        false,
        'invalid: token=auth-secret via 203.0.113.9 and 2001:db8::4',
      ]);
      await pending;

      final authDiagnostic = diagnostics.singleWhere(
        (entry) =>
            entry.site == RelayDiagnosticSite.authentication &&
            entry.message.startsWith('Relay authentication failed (reason='),
      );
      expect(
        authDiagnostic.message,
        'Relay authentication failed (reason=invalid)',
      );
      expect(
        diagnostics.map((entry) => entry.message),
        everyElement(isNot(contains('auth-secret'))),
      );
      expect(
        diagnostics.map((entry) => entry.message),
        everyElement(isNot(contains('203.0.113.9'))),
      );
      expect(
        diagnostics.map((entry) => entry.message),
        everyElement(isNot(contains('2001:db8::4'))),
      );
    });

    test('categorizes a CLOSED reason by its NIP-01 prefix', () async {
      final relay = _DiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);

      // The human-readable half mentions auth and rate limits; neither is
      // what the relay actually said, and both are what a substring search
      // would have reported.
      await relay.deliver([
        'CLOSED',
        'blocked-subscription-id',
        'blocked: too many failed auth attempts, slow your rate down',
      ]);
      await relay.deliver([
        'CLOSED',
        'unsupported-subscription-id',
        'unsupported: filter contains unknown elements',
      ]);

      final settlements = diagnostics
          .where((entry) => entry.site == RelayDiagnosticSite.requestSettlement)
          .map((entry) => entry.message)
          .toList();
      expect(settlements, hasLength(2));
      expect(settlements.first, contains('reason=blocked'));
      expect(settlements.first, isNot(contains('auth-required')));
      expect(settlements.first, isNot(contains('rate-limited')));
      expect(settlements.last, contains('reason=unsupported'));
    });

    test('categorizes a refused publish by its NIP-01 prefix', () async {
      final relay = _DiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      final note = _signed(EventKind.textNote, 'hi');
      final eventId = note.id;
      expect(await nostr.relayPool.send(['EVENT', note.toJson()]), isTrue);

      await relay.deliver([
        'OK',
        eventId,
        false,
        'invalid: event too large: 76965 from 203.0.113.9',
      ]);

      final settlement = diagnostics.singleWhere(
        (entry) =>
            entry.site == RelayDiagnosticSite.requestSettlement &&
            entry.message.contains(eventId),
      );
      expect(settlement.level, RelayDiagnosticLevel.warning);
      expect(settlement.message, contains('reason=invalid'));
      expect(settlement.message, isNot(contains('event too large')));
      expect(settlement.message, isNot(contains('203.0.113.9')));
    });

    test('does not log an accepted OK as a refusal', () async {
      final relay = _DiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      final note = _signed(EventKind.textNote, 'hi');
      final eventId = note.id;
      expect(await nostr.relayPool.send(['EVENT', note.toJson()]), isTrue);

      await relay.deliver([
        'OK',
        eventId,
        true,
        'duplicate: already have this event',
      ]);

      final settlement = diagnostics.singleWhere(
        (entry) =>
            entry.site == RelayDiagnosticSite.requestSettlement &&
            entry.message.contains(eventId),
      );
      expect(settlement.level, RelayDiagnosticLevel.info);
      expect(settlement.message, isNot(contains('reason=')));
    });

    test('keeps a malformed OK event id out of the settlement line', () async {
      final relay = _DiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);

      await relay.deliver([
        'OK',
        'from 203.0.113.9\nforged line',
        false,
        'blocked: no',
      ]);

      final settlement = diagnostics.singleWhere(
        (entry) => entry.site == RelayDiagnosticSite.requestSettlement,
      );
      expect(settlement.message, isNot(contains('203.0.113.9')));
      expect(settlement.message, isNot(contains('\n')));
    });

    test('names no ephemeral gift wrap it sent in the OK settlement line, '
        'and still names an ordinary event in full', () async {
      final relay = _DiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      const key =
          '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';
      final wrap = Event(getPublicKey(key), EventKind.ephemeralGiftWrap, [
        ['p', getPublicKey(key)],
      ], 'sealed')..sign(key);
      final note = Event(getPublicKey(key), EventKind.textNote, [], 'hi')
        ..sign(key);
      expect(await nostr.relayPool.send(['EVENT', wrap.toJson()]), isTrue);
      expect(await nostr.relayPool.send(['EVENT', note.toJson()]), isTrue);

      await relay.deliver(['OK', wrap.id, true, '']);
      await relay.deliver(['OK', note.id, false, 'blocked: no']);

      final settled = [
        for (final entry in diagnostics)
          if (entry.site == RelayDiagnosticSite.requestSettlement)
            entry.message,
      ];
      expect(settled.where((line) => line.contains(wrap.id)), isEmpty);
      expect(settled, contains(contains('<unknown event id>')));
      expect(settled, contains(contains(note.id)));
    });

    test('names no ephemeral gift wrap it sent through a guarded frame in '
        'the OK settlement line', () async {
      final relay = _GuardedDiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      const key =
          '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';
      final wrap = Event(getPublicKey(key), EventKind.ephemeralGiftWrap, [
        ['p', getPublicKey(key)],
      ], 'sealed')..sign(key);
      // As a typing signal goes out: guarded, so the socket asks again.
      expect(
        await nostr.relayPool.send([
          'EVENT',
          wrap.toJson(),
        ], canPublish: () => true),
        isTrue,
      );
      expect(relay.sent.last, isA<GuardedPublishFrame>());

      await relay.deliver(['OK', wrap.id, true, '']);

      final settled = [
        for (final entry in diagnostics)
          if (entry.site == RelayDiagnosticSite.requestSettlement)
            entry.message,
      ];
      expect(settled, contains(contains('<unknown event id>')));
      expect(settled.where((line) => line.contains(wrap.id)), isEmpty);
    });

    test(
      'retains a regular publish for AUTH replay, but drops a typing wrap',
      () async {
        final relay = _GuardedDiagnosticRelay('wss://relay.example');
        expect(await nostr.relayPool.add(relay), isTrue);
        const key =
            '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';
        final wrap = Event(getPublicKey(key), EventKind.ephemeralGiftWrap, [
          ['p', getPublicKey(key)],
        ], 'sealed')..sign(key);
        final note = Event(getPublicKey(key), EventKind.textNote, [], 'hi')
          ..sign(key);
        for (final event in [wrap, note]) {
          expect(
            await nostr.relayPool.send([
              'EVENT',
              event.toJson(),
            ], canPublish: () => true),
            isTrue,
          );
        }

        expect(
          relay.drainSentFramesForAuthRetry().map((frame) => frame[1]['id']),
          [note.id],
        );
      },
    );

    group('naming an event in an OK line', () {
      const unknownEventId = '<unknown event id>';
      const malformedEventId = '<malformed event id>';
      late _DiagnosticRelay relay;

      setUp(() async {
        relay = _DiagnosticRelay('wss://relay.example');
        expect(await nostr.relayPool.add(relay), isTrue);
      });

      List<String> settled() => [
        for (final entry in diagnostics)
          if (entry.site == RelayDiagnosticSite.requestSettlement)
            entry.message,
      ];

      String okLine(Relay from, List<dynamic> frame) =>
          nostr.relayPool.okResponseLine(from, frame);

      test('names an ordinary publish and the relay reply in full', () async {
        final note = _signed(EventKind.textNote, 'hi');
        expect(await nostr.relayPool.send(['EVENT', note.toJson()]), isTrue);
        final frame = ['OK', note.id, false, 'blocked: not on the list'];

        await relay.deliver(frame);

        expect(settled(), contains(contains(note.id)));
        expect(
          okLine(relay, frame),
          '📡 OK response from ${relay.url}: '
          '[OK, ${note.id}, false, blocked: not on the list]',
        );
      });

      test(
        'names a guarded ordinary publish and the relay reply in full',
        () async {
          final guarded = _GuardedDiagnosticRelay('wss://guarded.example');
          expect(await nostr.relayPool.add(guarded), isTrue);
          final note = _signed(EventKind.textNote, 'hi');
          expect(
            await nostr.relayPool.send([
              'EVENT',
              note.toJson(),
            ], canPublish: () => true),
            isTrue,
          );
          expect(guarded.sent.last, isA<GuardedPublishFrame>());
          final frame = ['OK', note.id, false, 'blocked: not on the list'];

          await guarded.deliver(frame);

          expect(settled(), contains(contains(note.id)));
          expect(okLine(guarded, frame), contains('blocked: not on the list'));
        },
      );

      test('names no ephemeral gift wrap, however many wraps followed it, '
          'and drops the relay reply', () async {
        final wrap = _signed(EventKind.ephemeralGiftWrap, 'sealed');
        expect(await nostr.relayPool.send(['EVENT', wrap.toJson()]), isTrue);
        for (var n = 0; n < RelayPool.ordinaryEventIdLimit * 2; n++) {
          await nostr.relayPool.send(_frame(EventKind.ephemeralGiftWrap, n));
        }
        final frame = ['OK', wrap.id, false, 'blocked: ${wrap.id}'];

        await relay.deliver(frame);

        expect(settled().where((line) => line.contains(wrap.id)), isEmpty);
        expect(settled(), contains(contains(unknownEventId)));
        expect(
          okLine(relay, frame),
          '📡 OK response from ${relay.url}: [OK, $unknownEventId, false]',
        );
      });

      test('names no event this pool never sent, and drops the relay '
          'reply', () async {
        final stranger = 'd' * 64;
        final frame = ['OK', stranger, true, 'duplicate: $stranger'];

        await relay.deliver(frame);

        expect(settled().where((line) => line.contains(stranger)), isEmpty);
        expect(settled(), contains(contains(unknownEventId)));
        expect(
          okLine(relay, frame),
          '📡 OK response from ${relay.url}: [OK, $unknownEventId, true]',
        );
      });

      test('marks an id that cannot be an event id as malformed, and drops '
          'the relay reply', () async {
        const reply = 'blocked: from 203.0.113.9';

        await relay.deliver(['OK', 'not-a-hex-id', false, reply]);

        expect(settled(), hasLength(1));
        expect(settled().single, contains(malformedEventId));
        expect(settled().single, isNot(contains('not-a-hex-id')));
        expect(
          okLine(relay, ['OK', 'not-a-hex-id', false, reply]),
          '📡 OK response from ${relay.url}: [OK, $malformedEventId, false]',
        );
        expect(
          okLine(relay, ['OK', 42, true, reply]),
          '📡 OK response from ${relay.url}: [OK, $malformedEventId, true]',
        );
      });

      test('names no event whose kind the pool could not read', () async {
        final noKind = _frameId(1);
        final textKind = _frameId(2);
        await nostr.relayPool.send([
          'EVENT',
          {'id': noKind, 'content': ''},
        ]);
        await nostr.relayPool.send([
          'EVENT',
          {'id': textKind, 'kind': '21059', 'content': ''},
        ]);

        await relay.deliver(['OK', noKind, true, '']);
        await relay.deliver(['OK', textKind, true, '']);

        expect(
          settled().where(
            (line) => line.contains(noKind) || line.contains(textKind),
          ),
          isEmpty,
        );
        expect(settled(), hasLength(2));
        expect(settled(), everyElement(contains(unknownEventId)));
      });

      test(
        'marks an id this pool sent but that is not 64 hex as malformed',
        () async {
          await nostr.relayPool.send([
            'EVENT',
            {'id': 'not-a-hex-id', 'kind': EventKind.textNote, 'content': ''},
          ]);

          await relay.deliver(['OK', 'not-a-hex-id', true, 'duplicate: no']);

          expect(settled().single, contains(malformedEventId));
          expect(settled().single, isNot(contains('not-a-hex-id')));
          expect(
            okLine(relay, ['OK', 'not-a-hex-id', true, 'duplicate: no']),
            '📡 OK response from ${relay.url}: [OK, $malformedEventId, true]',
          );
        },
      );

      test(
        'drops the relay reply when the id slot spells a placeholder',
        () async {
          for (final slot in [malformedEventId, unknownEventId]) {
            expect(
              okLine(relay, ['OK', slot, false, 'blocked: names the relay']),
              '📡 OK response from ${relay.url}: [OK, $malformedEventId, false]',
            );
          }
        },
      );

      test('forgets an ordinary publish once newer ones push it out, and '
          'still names the newer ones', () async {
        final first = _signed(EventKind.textNote, 'first');
        expect(await nostr.relayPool.send(['EVENT', first.toJson()]), isTrue);
        for (var n = 0; n < RelayPool.ordinaryEventIdLimit; n++) {
          await nostr.relayPool.send(_frame(EventKind.textNote, n));
        }
        final newest = _frameId(RelayPool.ordinaryEventIdLimit - 1);

        await relay.deliver(['OK', first.id, true, '']);
        await relay.deliver(['OK', newest, true, '']);

        expect(settled().where((line) => line.contains(first.id)), isEmpty);
        expect(settled(), contains(contains(newest)));
        expect(
          okLine(relay, ['OK', first.id, false, 'blocked: no']),
          '📡 OK response from ${relay.url}: [OK, $unknownEventId, false]',
        );
      });

      test('still ignores an OK whose success or reply is mistyped, however '
          'its id is named', () async {
        final wrap = _signed(EventKind.ephemeralGiftWrap, 'sealed');
        expect(await nostr.relayPool.send(['EVENT', wrap.toJson()]), isTrue);
        final note = _signed(EventKind.textNote, 'hi');
        expect(await nostr.relayPool.send(['EVENT', note.toJson()]), isTrue);

        await relay.deliver(['OK', wrap.id, 'true', 'blocked: no']);
        await relay.deliver(['OK', wrap.id, true, null]);
        await relay.deliver(['OK', note.id, true, null]);

        expect(settled(), isEmpty);
      });

      test('names the AUTH answer a relay settles, with its reply', () async {
        await relay.deliver(['AUTH', 'test-challenge']);
        final authFrame = relay.sent.firstWhere(
          (message) => message.first == 'AUTH',
        );
        final authEventId = (authFrame[1] as Map)['id'] as String;
        final frame = ['OK', authEventId, false, 'restricted: not on the list'];

        expect(okLine(relay, frame), contains('restricted: not on the list'));
        await relay.deliver(frame);

        expect(settled(), contains(contains(authEventId)));
      });
    });

    group('logging a mistyped OK frame', () {
      const unknownEventId = '<unknown event id>';
      const malformedEventId = '<malformed event id>';
      const reply = 'blocked: reply that must stay out of the log';
      late _RecordingPool pool;
      late _DiagnosticRelay relay;
      final wrapId = _frameId(7);

      String lineFor(String field, String type, int index, String frame) =>
          'Malformed relay frame from wss://relay.example: expected $field '
          'as $type at index $index: $frame';

      setUp(() async {
        Relay generator(String url) => _DiagnosticRelay(url);
        pool = _RecordingPool(
          Nostr(LocalNostrSigner(_signingKey), [], generator),
          [],
          generator,
        );
        relay = _DiagnosticRelay('wss://relay.example');
        expect(await pool.add(relay), isTrue);
      });

      test('names neither an id nor the reply when the id slot is not a '
          'string', () async {
        await relay.deliver([
          'OK',
          {'id': wrapId},
          true,
          reply,
        ]);

        expect(pool.malformedLines, [
          lineFor('OK event id', 'String', 1, '[OK, $malformedEventId, true]'),
        ]);
      });

      test('names neither an unknown id nor the reply when success is '
          'mistyped', () async {
        await relay.deliver(['OK', wrapId, 'true', reply]);

        expect(pool.malformedLines, [
          lineFor('OK success', 'bool', 2, '[OK, $unknownEventId]'),
        ]);
      });

      test('names neither an unknown id nor the reply when the reply is '
          'mistyped', () async {
        await relay.deliver(['OK', wrapId, true, 42]);

        expect(pool.malformedLines, [
          lineFor('OK message', 'String', 3, '[OK, $unknownEventId, true]'),
        ]);
      });

      test('still names an ordinary publish it sent', () async {
        final note = _signed(EventKind.textNote, 'hi');
        expect(await pool.send(['EVENT', note.toJson()]), isTrue);

        await relay.deliver(['OK', note.id, true, 42]);

        expect(pool.malformedLines, [
          lineFor('OK message', 'String', 3, '[OK, ${note.id}, true, 42]'),
        ]);
      });
    });

    test('keeps an unrecognized EOSE subscription id out of the log', () async {
      final relay = _DiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);

      await relay.deliver(['EOSE', 'from 203.0.113.9']);

      final settlement = diagnostics.singleWhere(
        (entry) => entry.site == RelayDiagnosticSite.requestSettlement,
      );
      expect(settlement.message, isNot(contains('203.0.113.9')));
    });

    test(
      'keeps an unrecognized CLOSED subscription id out of the log',
      () async {
        final relay = _DiagnosticRelay('wss://relay.example');
        expect(await nostr.relayPool.add(relay), isTrue);

        await relay.deliver(['CLOSED', 'from 2001:db8::4', 'blocked: no']);

        final settlement = diagnostics.singleWhere(
          (entry) => entry.site == RelayDiagnosticSite.requestSettlement,
        );
        expect(settlement.message, isNot(contains('2001:db8::4')));
        expect(settlement.message, contains('reason=blocked'));
      },
    );

    test('still logs a subscription id the app opened', () async {
      final relay = _DiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      final subscription = Subscription(
        const [
          {
            'kinds': [1],
          },
        ],
        (_) {},
        id: 'opened-subscription-id',
      );
      expect(
        await nostr.relayPool.relayDoQuery(relay, subscription, false),
        isTrue,
      );

      await relay.deliver(['EOSE', subscription.id]);

      final settlement = diagnostics.singleWhere(
        (entry) => entry.site == RelayDiagnosticSite.requestSettlement,
      );
      expect(settlement.message, contains('opened-subscription-id'));
    });

    test('still logs a live subscription id the app opened', () async {
      final relay = _DiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      final subscription = Subscription(
        const [
          {
            'kinds': [1],
          },
        ],
        (_) {},
        id: 'live-subscription-id',
      );
      expect(
        await nostr.relayPool.relayDoSubscribe(relay, subscription, false),
        isTrue,
      );

      await relay.deliver(['EOSE', subscription.id]);

      final settlement = diagnostics.singleWhere(
        (entry) => entry.message.startsWith('Relay settled request'),
      );
      expect(settlement.message, contains('live-subscription-id'));
    });

    test('still logs a COUNT id the app registered', () async {
      final relay = _DiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      final countFails = expectLater(
        relay.registerCountQuery('count-request-id'),
        throwsA(anything),
      );

      await relay.deliver(['CLOSED', 'count-request-id', 'blocked: no']);
      await countFails;

      final settlement = diagnostics.singleWhere(
        (entry) => entry.message.startsWith('Relay closed request'),
      );
      expect(settlement.message, contains('count-request-id'));
    });

    test(
      'still logs a query id the app released before the relay answered',
      () async {
        final relay = _DiagnosticRelay('wss://relay.example');
        expect(await nostr.relayPool.add(relay), isTrue);
        final subscription = Subscription(
          const [
            {
              'kinds': [1],
            },
          ],
          (_) {},
          id: 'released-query-id',
        );
        expect(
          await nostr.relayPool.relayDoQuery(relay, subscription, false),
          isTrue,
        );
        nostr.relayPool.unsubscribe(subscription.id);

        await relay.deliver(['EOSE', subscription.id]);

        final settlement = diagnostics.singleWhere(
          (entry) => entry.message.startsWith('Relay settled request'),
        );
        expect(settlement.message, contains('released-query-id'));
      },
    );

    test('still logs a live subscription id the app closed before the relay '
        'answered', () async {
      final relay = _DiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      final id = nostr.relayPool.subscribe(
        const [
          {
            'kinds': [1],
          },
        ],
        (_) {},
        id: 'closed-live-subscription-id',
      );
      expect(
        relay.sent.where((frame) => frame.first == 'REQ' && frame[1] == id),
        isNotEmpty,
      );
      nostr.relayPool.unsubscribe(id);

      await relay.deliver(['EOSE', id]);

      final settlement = diagnostics.singleWhere(
        (entry) => entry.message.startsWith('Relay settled request'),
      );
      expect(settlement.message, contains('closed-live-subscription-id'));
    });

    test('remembers only the 64 most recently released ids', () async {
      final relay = _DiagnosticRelay('wss://relay.example');
      expect(await nostr.relayPool.add(relay), isTrue);
      for (var i = 0; i <= 64; i++) {
        final subscription = Subscription(
          const [
            {
              'kinds': [1],
            },
          ],
          (_) {},
          id: 'released-query-$i',
        );
        expect(
          await nostr.relayPool.relayDoQuery(relay, subscription, false),
          isTrue,
        );
        nostr.relayPool.unsubscribe(subscription.id);
      }

      await relay.deliver(['EOSE', 'released-query-0']);
      await relay.deliver(['EOSE', 'released-query-1']);

      final settlements = diagnostics
          .where((entry) => entry.message.startsWith('Relay settled request'))
          .map((entry) => entry.message)
          .toList();
      expect(settlements, hasLength(2));
      expect(settlements.first, contains('<unknown subscription id>'));
      expect(settlements.last, contains('released-query-1'));
    });

    test('a throwing diagnostics sink cannot break relay behavior', () async {
      final throwingNostr = Nostr(
        LocalNostrSigner(
          '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12',
        ),
        [],
        (url) => _DiagnosticRelay(url),
        diagnosticsSink: (_) => throw StateError('diagnostics unavailable'),
      );

      expect(
        await throwingNostr.relayPool.add(
          _DiagnosticRelay('wss://relay.example'),
        ),
        isTrue,
      );
    });

    test(
      'a null sink disables structured diagnostics without affecting I/O',
      () async {
        final noSinkNostr = Nostr(
          LocalNostrSigner(
            '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12',
          ),
          [],
          (url) => _DiagnosticRelay(url),
        );

        final relay = _DiagnosticRelay('wss://relay.example');
        expect(await noSinkNostr.relayPool.add(relay), isTrue);

        final subscription = Subscription(
          const [
            {
              'kinds': [1],
            },
          ],
          (_) {},
          id: 'no-sink-subscription-id',
        );
        expect(
          await noSinkNostr.relayPool.relayDoQuery(relay, subscription, false),
          isTrue,
        );
        await relay.deliver(['EOSE', subscription.id]);

        expect(relay.sent, [
          ['REQ', subscription.id, ...subscription.filters],
          ['CLOSE', subscription.id],
        ]);
      },
    );
  });

  group('connectionDiagnosticLevelFor', () {
    // Every string below is copied verbatim from a `log(...)` call in
    // web_socket_connection_manager.dart, with its interpolations resolved
    // the way the manager resolves them — a Duration renders as
    // `0:00:05.000000`, which is why none of the give-up messages contains
    // the substring `timeout`.
    test('reports how a connection gave up as a warning', () {
      const gaveUp = [
        'Connection timed out after 0:00:05.000000',
        'Max reconnect attempts reached for wss://relay.example',
        'Connect abandoned: wss://relay.example - no handshake time left',
        'Reconnect budget cannot fit the next backoff for '
            'wss://relay.example; stopping before attempt 3',
        'Timed out closing orphaned channel after 0:00:02.000000',
      ];

      for (final message in gaveUp) {
        expect(
          RelayBase.connectionDiagnosticLevelFor(message),
          RelayDiagnosticLevel.warning,
          reason: 'a support export has to surface "$message"',
        );
      }
    });

    test('keeps already-classified failures at warning', () {
      const failures = [
        'Connection failed (WebSocket): WebSocketChannelException',
        'Stream error: connection reset by peer',
        'Health check failed: connection idle, forcing disconnect',
        'Connection idle for 90s (timeout: 60s), forcing disconnect',
      ];

      for (final message in failures) {
        expect(
          RelayBase.connectionDiagnosticLevelFor(message),
          RelayDiagnosticLevel.warning,
          reason: 'a support export has to surface "$message"',
        );
      }
    });

    test('leaves ordinary lifecycle progress at info', () {
      const progress = [
        'Connecting to wss://relay.example',
        'Connected to wss://relay.example',
        'Already connected to wss://relay.example',
        'Disconnected from wss://relay.example',
        'Reconnecting in 4s (attempt 2/5)',
      ];

      for (final message in progress) {
        expect(
          RelayBase.connectionDiagnosticLevelFor(message),
          RelayDiagnosticLevel.info,
          reason: '"$message" is not a failure',
        );
      }
    });
  });

  group('relayNoticeForDiagnostics', () {
    test('redacts IP addresses but keeps ids, times and relay URLs', () {
      final eventId = 'a' * 64;
      final notice =
          'rate-limited: 203.0.113.9, 2001:db8::4, ::ffff:198.51.100.7 and '
          '2001:0db8:85a3:0000:0000:8a2e:0370:7334 at 12:30:45 for $eventId '
          'on wss://relay.example:443';

      final sanitized = relayNoticeForDiagnostics(notice);

      expect(sanitized, isNot(contains('203.0.113.9')));
      expect(sanitized, isNot(contains('2001:db8')));
      expect(sanitized, isNot(contains('198.51.100.7')));
      expect(sanitized, isNot(contains('8a2e:0370:7334')));
      expect(sanitized, contains(eventId));
      expect(sanitized, contains('12:30:45'));
      expect(sanitized, contains('wss://relay.example:443'));
    });

    test('redacts an IPv6 address that touches a colon', () {
      final eventId = 'a' * 64;
      final notice =
          'rate-limited: 2001:db8::4: slow down, ip:2001:db8::5 and '
          'client=2001:db8:1:2:3:4:5:6: banned at 12:30:45 for $eventId: bye';

      final sanitized = relayNoticeForDiagnostics(notice);

      expect(sanitized, isNot(contains('2001:db8')));
      expect(sanitized, contains('rate-limited: [REDACTED]: slow down'));
      expect(sanitized, contains('ip:[REDACTED] and'));
      expect(sanitized, contains('client=[REDACTED]: banned'));
      expect(sanitized, contains('12:30:45'));
      expect(sanitized, contains('$eventId: bye'));
    });

    test('strips Unicode controls and format characters, not just ASCII', () {
      // NEL is a C1 line break; the bidi override and zero-width joiner are
      // format characters that leave no visible trace but change how the
      // rest of the log line is read or copied.
      const notice = 'rate\u0085limited\u202e for\u200d now';

      final sanitized = relayNoticeForDiagnostics(notice);

      expect(sanitized, 'rate limited for now');
    });

    test('omits an identifier the length limit lands inside, whole', () {
      // 230 characters of prose put the 256-character limit 26 characters
      // into the event id, which is where a plain substring cut would leave
      // a partial id that looks usable and is not.
      final eventId = 'e' * 64;
      final notice = '${'w ' * 115}$eventId';

      final sanitized = relayNoticeForDiagnostics(notice);

      expect(sanitized, '${'w ' * 114}w … [truncated]');
    });

    test('keeps a message at exactly the length limit untouched', () {
      final notice = 'y' * 256;

      expect(relayNoticeForDiagnostics(notice), notice);
    });

    test('replaces an overlong message that has no token boundary', () {
      final sanitized = relayNoticeForDiagnostics('x' * 300);

      expect(sanitized, '[NOTICE omitted: message exceeds 256 characters]');
    });

    test('redacts encrypted signing material', () {
      final sanitized = relayNoticeForDiagnostics(
        'rejected ncryptsec1${'q' * 40} for this key',
      );

      expect(sanitized, 'rejected [REDACTED] for this key');
    });
  });

  group('relayRefusalCategoryForDiagnostics', () {
    test('categorizes a bare prefix carrying no human-readable half', () {
      // NIP-42's own example `OK` rejection is the prefix alone. Requiring a
      // colon reported it as `other`, which callers read as unclassified.
      expect(
        relayRefusalCategoryForDiagnostics('auth-required'),
        'auth-required',
      );
      expect(relayRefusalCategoryForDiagnostics('restricted'), 'restricted');
    });

    test('keeps the relay text out of the category', () {
      expect(
        relayRefusalCategoryForDiagnostics(
          'invalid: token=secret via 203.0.113.9',
        ),
        'invalid',
      );
    });

    test('matches the prefix rather than searching the whole message', () {
      // `blocked: too many failed auth attempts` is an account block, not a
      // NIP-42 problem; searching would send triage to the wrong place.
      expect(
        relayRefusalCategoryForDiagnostics(
          'blocked: too many failed auth-required attempts',
        ),
        'blocked',
      );
    });

    test('reports an unrecognized or absent prefix as other', () {
      expect(relayRefusalCategoryForDiagnostics('go away'), 'other');
      expect(relayRefusalCategoryForDiagnostics(''), 'other');
      expect(
        relayRefusalCategoryForDiagnostics('teapot: short and stout'),
        'other',
      );
    });

    test('maps every known prefix to itself', () {
      for (final prefix in relayRefusalPrefixes) {
        expect(
          relayRefusalCategoryForDiagnostics('$prefix: relay said so'),
          prefix,
          reason: 'one refusal vocabulary serves CLOSED and every refused OK',
        );
      }
    });

    test("reads the prefix strfry puts after its own 'ERROR: '", () {
      // strfry prefixes every CLOSED reason, so its NIP-42 refusal is
      // `ERROR: auth-required: …` (#9467).
      expect(
        relayRefusalCategoryForDiagnostics(
          'ERROR: auth-required: requested filter requires authentication',
        ),
        'auth-required',
      );
      expect(
        relayRefusalCategoryForDiagnostics('ERROR: restricted: not yours'),
        'restricted',
      );
    });

    test("keeps 'error' when no known prefix follows it", () {
      expect(
        relayRefusalCategoryForDiagnostics('error: could not complete query'),
        'error',
      );
      expect(relayRefusalCategoryForDiagnostics('error'), 'error');
      expect(
        relayRefusalCategoryForDiagnostics(
          'ERROR: the auth-required flag is off',
        ),
        'error',
        reason: 'only a prefix right after error: counts, never free text',
      );
    });
  });
}
