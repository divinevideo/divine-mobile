// ABOUTME: The pool can hold two connections to one relay: its own, and a
// ABOUTME: temporary one opened for a publish while its own was down. Each
// ABOUTME: signs in (NIP-42) without losing the other's sign-in (#12357).

import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';

import '../support/fake_web_socket.dart';

const _key = '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';
const _url = 'wss://relay.example';
const _privateMessages = {
  'kinds': [EventKind.giftWrap],
};

Event _note(String content) => Event(
  getPublicKey(_key),
  EventKind.textNote,
  const [],
  content,
  createdAt: 1700000000,
)..sign(_key);

/// The frames of [type] the client wrote to [socket], decoded.
List<List<dynamic>> _sent(FakeWebSocketChannel socket, String type) => [
  for (final raw in socket.sentMessages)
    if ((jsonDecode(raw as String) as List<dynamic>).first == type)
      jsonDecode(raw) as List<dynamic>,
];

/// Ids of the events the client published on [socket].
List<String> _published(FakeWebSocketChannel socket) => [
  for (final frame in _sent(socket, 'EVENT'))
    (frame[1] as Map<String, dynamic>)['id'] as String,
];

/// Ids of the requests the client sent on [socket].
List<String> _requested(FakeWebSocketChannel socket) => [
  for (final frame in _sent(socket, 'REQ')) frame[1] as String,
];

class _Publish {
  PublishOutcome? outcome;
}

class _Signer extends LocalNostrSigner {
  _Signer() : super(_key);

  bool signs = true;

  @override
  Future<Event?> signEvent(Event event) async =>
      signs ? super.signEvent(event) : null;
}

/// A pool whose own connection to [_url] has dropped, so that a publish naming
/// the relay goes over a temporary one.
class _Rig {
  _Rig(this.async) {
    nostr = Nostr(
      signer,
      [],
      (url) => RelayBase(url, RelayStatus(url), channelFactory: temporaryDials),
    );
    unawaited(nostr.refreshPublicKey());
    own = RelayBase(_url, RelayStatus(_url), channelFactory: _ownDials);
    unawaited(pool.add(own, autoSubscribe: true));
    async.flushMicrotasks();
    unawaited(ownSocket.closeFromRemote());
    async.flushMicrotasks();
    expect(own.relayStatus.connected, ClientConnected.disconnect);
  }

  final FakeAsync async;
  final signer = _Signer();
  final _ownDials = FakeWebSocketChannelFactory();
  final temporaryDials = FakeWebSocketChannelFactory();
  late final Nostr nostr;
  late final RelayBase own;

  RelayPool get pool => nostr.relayPool;
  FakeWebSocketChannel get ownSocket => _ownDials.lastChannel!;
  FakeWebSocketChannel get temporarySocket => temporaryDials.lastChannel!;

  void reopenOwn() {
    unawaited(own.forceReconnect());
    async.flushMicrotasks();
    expect(own.relayStatus.connected, ClientConnected.connected);
  }

  /// [frame], arriving from the relay on [socket].
  void deliver(FakeWebSocketChannel socket, List<dynamic> frame) {
    socket.simulateMessage(jsonEncode(frame));
    async.flushMicrotasks();
  }

  /// The relay asking for a sign-in on [socket].
  void challenge(FakeWebSocketChannel socket, String challenge) =>
      deliver(socket, ['AUTH', challenge]);

  /// The relay accepting the sign-in last sent on [socket], or refusing it for
  /// good.
  void answerSignIn(FakeWebSocketChannel socket, {bool accepted = true}) {
    final signIn = _sent(socket, 'AUTH').last[1] as Map<String, dynamic>;
    deliver(socket, [
      'OK',
      signIn['id'],
      accepted,
      if (accepted) '' else 'restricted: not a member',
    ]);
  }

  void accept(FakeWebSocketChannel socket, Event note) =>
      deliver(socket, ['OK', note.id, true, '']);

  void refuseUnsigned(FakeWebSocketChannel socket, Event note) =>
      deliver(socket, ['OK', note.id, false, 'auth-required: sign in first']);

  /// Publishes [note] to the relay by name, as `publishEventAwaitOk` does.
  _Publish publish(Event note) {
    final publish = _Publish();
    unawaited(
      pool
          .sendEventAwaitOk(
            ['EVENT', note.toJson()],
            eventId: note.id,
            timeout: const Duration(seconds: 15),
            targetRelays: const [_url],
            tempRelays: const [_url],
          )
          .then((outcome) => publish.outcome = outcome),
    );
    async.flushMicrotasks();
    return publish;
  }

  /// Reads once on the pool's own connection. Whether that timed out is known
  /// when the read ends.
  ({String id, bool? Function() timedOut}) query() {
    bool? timedOut;
    unawaited(
      nostr
          .queryEventsDetailed([_privateMessages])
          .then((read) => timedOut = read.timedOut),
    );
    async.flushMicrotasks();
    return (id: _requested(ownSocket).last, timedOut: () => timedOut);
  }

  /// Opens a live subscription on the pool's own connection, which the relay
  /// refuses until that connection has signed in to [challengeText].
  String subscribeRefused(String challengeText) {
    final id = nostr.subscribe([_privateMessages], (_) {});
    async.flushMicrotasks();
    challenge(ownSocket, challengeText);
    deliver(ownSocket, ['CLOSED', id, 'auth-required: sign in to read']);
    expect(_requested(ownSocket), [id]);
    return id;
  }
}

void _withRig(void Function(_Rig rig) body) => fakeAsync((async) {
  final rig = _Rig(async);
  try {
    body(rig);
  } finally {
    rig.nostr.close();
    async.flushMicrotasks();
  }
});

void main() {
  group('$RelayPool with two connections to one relay (#12357)', () {
    group('while the temporary connection signs in', () {
      test('the pool reopening its own does not lose the waiting event', () {
        _withRig((rig) {
          final note = _note('held');
          final publish = rig.publish(note);
          rig
            ..challenge(rig.temporarySocket, 'temporary')
            ..refuseUnsigned(rig.temporarySocket, note)
            ..reopenOwn()
            ..answerSignIn(rig.temporarySocket);

          expect(_published(rig.temporarySocket), [note.id, note.id]);
          rig.accept(rig.temporarySocket, note);
          expect(publish.outcome?.acceptedBy, [_url]);
        });
      });
    });

    group("while the pool's own connection signs in", () {
      test(
        'a temporary one opening does not lose the refused subscription',
        () {
          _withRig((rig) {
            final dial = Completer<void>();
            rig.temporaryDials.readyFutureFactory = () => dial.future;
            rig
              ..publish(_note('sent on the temporary connection'))
              ..reopenOwn();
            final id = rig.subscribeRefused('own');
            dial.complete();
            rig.async.flushMicrotasks();
            expect(_published(rig.temporarySocket), hasLength(1));

            rig.answerSignIn(rig.ownSocket);

            expect(_requested(rig.ownSocket), [id, id]);
          });
        },
      );

      test(
        'a temporary one closing does not lose the refused subscription',
        () {
          _withRig((rig) {
            final note = _note('sent on the temporary connection');
            rig
              ..publish(note)
              ..accept(rig.temporarySocket, note)
              ..reopenOwn();
            final id = rig.subscribeRefused('own');
            rig.pool.removeTempRelay(_url);
            rig.async.flushMicrotasks();

            rig.answerSignIn(rig.ownSocket);

            expect(_requested(rig.ownSocket), [id, id]);
          });
        },
      );

      test('a temporary one signing in does not end a refused query', () {
        _withRig((rig) {
          rig
            ..publish(_note('sent on the temporary connection'))
            ..reopenOwn()
            ..challenge(rig.ownSocket, 'own');
          final (:id, :timedOut) = rig.query();
          rig
            ..challenge(rig.temporarySocket, 'temporary')
            ..answerSignIn(rig.temporarySocket)
            ..deliver(rig.ownSocket, ['CLOSED', id, 'auth-required: sign in']);
          expect(timedOut(), isNull);

          rig.answerSignIn(rig.ownSocket);
          expect(_requested(rig.ownSocket), [id, id]);
          rig.deliver(rig.ownSocket, ['EOSE', id]);
          expect(timedOut(), isFalse);
        });
      });

      test('a temporary one closing does not leave a refused query waiting '
          'after the sign-in is refused', () {
        _withRig((rig) {
          final note = _note('sent on the temporary connection');
          rig
            ..publish(note)
            ..accept(rig.temporarySocket, note)
            ..reopenOwn()
            ..challenge(rig.ownSocket, 'own');
          final (:id, :timedOut) = rig.query();
          rig.deliver(rig.ownSocket, ['CLOSED', id, 'auth-required: sign in']);
          rig.pool.removeTempRelay(_url);
          rig.async.flushMicrotasks();
          expect(timedOut(), isNull);

          rig.answerSignIn(rig.ownSocket, accepted: false);
          expect(timedOut(), isFalse);
        });
      });
    });

    group('when the relay refuses one sign-in', () {
      test('the other one still delivers the event', () {
        _withRig((rig) {
          final note = _note('held');
          final publish = rig.publish(note);
          rig
            ..challenge(rig.temporarySocket, 'temporary')
            ..refuseUnsigned(rig.temporarySocket, note)
            ..reopenOwn()
            ..challenge(rig.ownSocket, 'own')
            ..answerSignIn(rig.temporarySocket, accepted: false);
          expect(publish.outcome, isNull);

          rig.answerSignIn(rig.ownSocket);
          expect(_published(rig.ownSocket), [note.id]);
          rig.accept(rig.ownSocket, note);
          expect(publish.outcome?.acceptedBy, [_url]);
        });
      });

      test('the event waits for the temporary one too', () {
        _withRig((rig) {
          final note = _note('held');
          final publish = rig.publish(note);
          rig
            ..reopenOwn()
            ..challenge(rig.ownSocket, 'own')
            ..challenge(rig.temporarySocket, 'temporary')
            ..refuseUnsigned(rig.temporarySocket, note)
            ..answerSignIn(rig.ownSocket, accepted: false);
          expect(publish.outcome, isNull);

          rig
            ..answerSignIn(rig.temporarySocket)
            ..accept(rig.temporarySocket, note);
          expect(publish.outcome?.acceptedBy, [_url]);
        });
      });

      test('an event the other one has re-sent waits for its answer', () {
        _withRig((rig) {
          final note = _note('held');
          final publish = rig.publish(note);
          rig
            ..challenge(rig.temporarySocket, 'temporary')
            ..refuseUnsigned(rig.temporarySocket, note)
            ..reopenOwn()
            ..challenge(rig.ownSocket, 'own')
            ..answerSignIn(rig.ownSocket);
          expect(_published(rig.ownSocket), [note.id]);
          rig.answerSignIn(rig.temporarySocket, accepted: false);
          expect(publish.outcome, isNull);

          rig.accept(rig.ownSocket, note);
          expect(publish.outcome?.acceptedBy, [_url]);
        });
      });

      test(
        'reopening the pooled connection preserves the temporary resend',
        () {
          _withRig((rig) {
            final note = _note('held');
            final publish = rig.publish(note);
            rig
              ..challenge(rig.temporarySocket, 'temporary')
              ..refuseUnsigned(rig.temporarySocket, note)
              ..answerSignIn(rig.temporarySocket);
            expect(_published(rig.temporarySocket), [note.id, note.id]);

            rig
              ..reopenOwn()
              ..challenge(rig.ownSocket, 'own')
              ..answerSignIn(rig.ownSocket, accepted: false);
            expect(publish.outcome, isNull);

            rig.accept(rig.temporarySocket, note);
            expect(publish.outcome?.acceptedBy, [_url]);
          });
        },
      );

      test('reopening the pooled connection does not resend an event already '
          'sent after temporary AUTH', () {
        _withRig((rig) {
          final note = _note('held');
          final publish = rig.publish(note);
          rig
            ..challenge(rig.temporarySocket, 'temporary')
            ..refuseUnsigned(rig.temporarySocket, note)
            ..answerSignIn(rig.temporarySocket)
            ..reopenOwn()
            ..challenge(rig.ownSocket, 'own')
            ..answerSignIn(rig.ownSocket);

          expect(_published(rig.temporarySocket), [note.id, note.id]);
          expect(_published(rig.ownSocket), isEmpty);
          rig.accept(rig.temporarySocket, note);
          expect(publish.outcome?.acceptedBy, [_url]);
        });
      });

      test('an event refused there afterwards goes over the other one', () {
        _withRig((rig) {
          final first = _note('first');
          final second = _note('second');
          rig
            ..publish(first)
            ..challenge(rig.temporarySocket, 'temporary')
            ..refuseUnsigned(rig.temporarySocket, first)
            ..answerSignIn(rig.temporarySocket, accepted: false);
          final publish = rig.publish(second);
          rig
            ..reopenOwn()
            ..challenge(rig.ownSocket, 'own')
            ..refuseUnsigned(rig.temporarySocket, second)
            ..answerSignIn(rig.ownSocket)
            ..accept(rig.ownSocket, second);

          expect(_published(rig.ownSocket), [second.id]);
          expect(publish.outcome?.acceptedBy, [_url]);
        });
      });

      test('the publish fails once it refuses the other one', () {
        _withRig((rig) {
          final note = _note('held');
          final publish = rig.publish(note);
          rig
            ..challenge(rig.temporarySocket, 'temporary')
            ..refuseUnsigned(rig.temporarySocket, note)
            ..reopenOwn()
            ..challenge(rig.ownSocket, 'own')
            ..answerSignIn(rig.temporarySocket, accepted: false)
            ..answerSignIn(rig.ownSocket, accepted: false);

          expect(publish.outcome?.rejectedBy.keys, [_url]);
        });
      });

      test('the publish fails at once when the other one cannot write', () {
        _withRig((rig) {
          rig
            ..own.relayStatus.writeAccess = false
            ..reopenOwn();
          final note = _note('held');
          final publish = rig.publish(note);
          rig
            ..challenge(rig.ownSocket, 'own')
            ..challenge(rig.temporarySocket, 'temporary')
            ..refuseUnsigned(rig.temporarySocket, note)
            ..answerSignIn(rig.temporarySocket, accepted: false);

          expect(publish.outcome?.rejectedBy.keys, [_url]);
        });
      });

      test('the publish fails at once when the other one signed in before the '
          'event was refused', () {
        _withRig((rig) {
          final note = _note('held');
          final publish = rig.publish(note);
          rig
            ..reopenOwn()
            ..challenge(rig.ownSocket, 'own')
            ..answerSignIn(rig.ownSocket)
            ..challenge(rig.temporarySocket, 'temporary')
            ..refuseUnsigned(rig.temporarySocket, note)
            ..answerSignIn(rig.temporarySocket, accepted: false);

          expect(publish.outcome?.rejectedBy.keys, [_url]);
        });
      });

      test("the pool reopening its own keeps the relay's refusal of the "
          'temporary sign-in, so a later publish there fails at once', () {
        _withRig((rig) {
          final first = _note('first');
          final second = _note('second');
          rig
            ..publish(first)
            ..challenge(rig.temporarySocket, 'temporary')
            ..refuseUnsigned(rig.temporarySocket, first)
            ..answerSignIn(rig.temporarySocket, accepted: false);
          final publish = rig.publish(second);
          rig
            ..reopenOwn()
            ..refuseUnsigned(rig.temporarySocket, second);

          expect(publish.outcome?.rejectedBy.keys, [_url]);
        });
      });
    });

    test('a failed post-auth socket write preserves the refusal if no '
        'connection retries it', () {
      _withRig((rig) {
        final note = _note('held');
        final publish = rig.publish(note);
        final socket = rig.temporarySocket;
        rig
          ..challenge(socket, 'temporary')
          ..refuseUnsigned(socket, note);

        // The write fails while the stream is still delivering the AUTH OK.
        unawaited(socket.sink.close());
        rig.answerSignIn(socket);
        expect(_published(socket), [note.id]);
        rig.async.elapse(const Duration(seconds: 15));

        expect(publish.outcome?.rejectedBy, {
          _url: 'auth-required: sign in first',
        });
        expect(publish.outcome?.noResponseFrom, isEmpty);
      });
    });

    test('an event whose re-send failed with its socket goes over the other '
        'connection', () {
      _withRig((rig) {
        final note = _note('held');
        final publish = rig.publish(note);
        final socket = rig.temporarySocket;
        rig
          ..challenge(socket, 'temporary')
          ..refuseUnsigned(socket, note)
          ..reopenOwn()
          ..challenge(rig.ownSocket, 'own');

        // The write fails while the stream is still delivering the AUTH OK.
        unawaited(socket.sink.close());
        rig.answerSignIn(socket);
        expect(_published(socket), [note.id]);
        expect(publish.outcome, isNull);

        rig
          ..answerSignIn(rig.ownSocket)
          ..accept(rig.ownSocket, note);
        expect(publish.outcome?.acceptedBy, [_url]);
      });
    });

    test('a relay that never answers the re-sent event is reported as silent, '
        'not as refusing it', () {
      _withRig((rig) {
        final note = _note('held');
        final publish = rig.publish(note);
        rig
          ..challenge(rig.temporarySocket, 'temporary')
          ..refuseUnsigned(rig.temporarySocket, note)
          ..answerSignIn(rig.temporarySocket);
        expect(_published(rig.temporarySocket), [note.id, note.id]);
        rig.async.elapse(const Duration(seconds: 15));

        expect(publish.outcome?.noResponseFrom, [_url]);
        expect(publish.outcome?.rejectedBy, isEmpty);
      });
    });

    test('the publish fails at once when the only one signing in has no '
        'signature to send', () {
      _withRig((rig) {
        final note = _note('held');
        final publish = rig.publish(note);
        rig
          ..signer.signs = false
          ..refuseUnsigned(rig.temporarySocket, note)
          ..challenge(rig.temporarySocket, 'temporary');

        expect(publish.outcome?.rejectedBy.keys, [_url]);
      });
    });

    test('both sign in when the relay gives them the same challenge', () {
      _withRig((rig) {
        final note = _note('held');
        rig
          ..publish(note)
          ..reopenOwn();
        final id = rig.subscribeRefused('shared');
        rig
          ..challenge(rig.temporarySocket, 'shared')
          ..refuseUnsigned(rig.temporarySocket, note);
        expect(_sent(rig.temporarySocket, 'AUTH'), hasLength(1));
        rig
          ..answerSignIn(rig.temporarySocket)
          ..answerSignIn(rig.ownSocket);

        expect(_published(rig.temporarySocket), [note.id, note.id]);
        expect(_requested(rig.ownSocket), [id, id]);
      });
    });

    test('a repeated challenge is not signed twice when the other connection '
        'got one in between', () {
      _withRig((rig) {
        rig
          ..publish(_note('sent on the temporary connection'))
          ..reopenOwn()
          ..challenge(rig.ownSocket, 'own')
          ..challenge(rig.temporarySocket, 'temporary')
          ..challenge(rig.ownSocket, 'own');

        expect(_sent(rig.ownSocket, 'AUTH'), hasLength(1));
      });
    });
  });
}
