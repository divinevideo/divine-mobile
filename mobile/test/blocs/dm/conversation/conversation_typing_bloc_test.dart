// ABOUTME: Unit tests for ConversationTypingBloc: an accepted typing signal
// ABOUTME: shows for 35 s, a newer one restarts it, a peer message clears it.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/dm/conversation/conversation_typing_bloc.dart';

import '../../../helpers/test_pubkeys.dart';

class _MockDmRepository extends Mock implements DmRepository {}

void main() {
  final ownerPubkey = testPubkeyFromSeed(1);
  final peerPubkey = testPubkeyFromSeed(2);
  const conversationId =
      'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';

  const typing = ConversationTypingState(isTyping: true);
  const notTyping = ConversationTypingState(isTyping: false);

  var messageSeed = 0;
  DmMessage messageFrom(String senderPubkey, {required int createdAt}) {
    messageSeed++;
    final id = messageSeed.toRadixString(16).padLeft(64, '0');
    return DmMessage(
      id: id,
      conversationId: conversationId,
      senderPubkey: senderPubkey,
      content: 'message $messageSeed',
      createdAt: createdAt,
      giftWrapId: id.replaceAll('0', 'f'),
    );
  }

  group(ConversationTypingBloc, () {
    late _MockDmRepository dmRepository;
    late StreamController<int?> signals;
    late StreamController<List<DmMessage>> messages;

    void stubStreams() {
      dmRepository = _MockDmRepository();
      signals = StreamController<int?>();
      messages = StreamController<List<DmMessage>>();
      when(
        () => dmRepository.watchTypingSignals(peerPubkey: peerPubkey),
      ).thenAnswer((_) => signals.stream);
      when(
        () => dmRepository.watchMessages(conversationId),
      ).thenAnswer((_) => messages.stream);
    }

    ConversationTypingBloc buildBloc() => ConversationTypingBloc(
      dmRepository: dmRepository,
      conversationId: conversationId,
      peerPubkey: peerPubkey,
    );

    test('starts not typing', () {
      stubStreams();
      expect(buildBloc().state, equals(notTyping));
    });

    group('$ConversationTypingStarted', () {
      setUp(stubStreams);

      blocTest<ConversationTypingBloc, ConversationTypingState>(
        'emits typing when an accepted signal arrives',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ConversationTypingStarted());
          messages.add(const []);
          await pumpEventQueue();
          signals.add(1700000000);
        },
        expect: () => [typing],
        verify: (_) => verify(
          () => dmRepository.watchTypingSignals(peerPubkey: peerPubkey),
        ).called(1),
      );

      test('stops typing once the indicator duration passes', () {
        fakeAsync((async) {
          final bloc = buildBloc();
          final states = <ConversationTypingState>[];
          final subscription = bloc.stream.listen(states.add);
          bloc.add(const ConversationTypingStarted());
          messages.add(const []);
          async.flushMicrotasks();

          signals.add(1700000000);
          async.flushMicrotasks();
          expect(states, equals([typing]));

          async.elapse(dmTypingIndicatorDuration - const Duration(seconds: 1));
          expect(states, equals([typing]));

          async.elapse(const Duration(seconds: 1));
          expect(states, equals([typing, notTyping]));

          unawaited(subscription.cancel());
          unawaited(bloc.close());
          async.flushMicrotasks();
        });
      });

      test('a newer signal restarts the indicator duration', () {
        fakeAsync((async) {
          final bloc = buildBloc();
          final states = <ConversationTypingState>[];
          final subscription = bloc.stream.listen(states.add);
          bloc.add(const ConversationTypingStarted());
          messages.add(const []);
          async.flushMicrotasks();

          signals.add(1700000000);
          async.flushMicrotasks();
          async.elapse(const Duration(seconds: 20));
          signals.add(1700000020);
          async.flushMicrotasks();

          // Past the first signal's expiry: the second one holds it up.
          async.elapse(dmTypingIndicatorDuration - const Duration(seconds: 5));
          expect(states, equals([typing]));

          async.elapse(const Duration(seconds: 5));
          expect(states, equals([typing, notTyping]));

          unawaited(subscription.cancel());
          unawaited(bloc.close());
          async.flushMicrotasks();
        });
      });

      test('signals 30.4 s apart keep the indicator up', () {
        fakeAsync((async) {
          final bloc = buildBloc();
          final states = <ConversationTypingState>[];
          final subscription = bloc.stream.listen(states.add);
          bloc.add(const ConversationTypingStarted());
          messages.add(const []);
          async.flushMicrotasks();

          signals.add(1700000000);
          async.flushMicrotasks();
          async.elapse(const Duration(milliseconds: 30400));
          signals.add(1700000031);
          async.flushMicrotasks();

          async.elapse(const Duration(seconds: 34));
          expect(states, equals([typing]));

          // Positive control: the indicator still ends after the second
          // signal's duration.
          async.elapse(const Duration(seconds: 1));
          expect(states, equals([typing, notTyping]));

          unawaited(subscription.cancel());
          unawaited(bloc.close());
          async.flushMicrotasks();
        });
      });

      test('signals 36 s apart let it drop', () {
        fakeAsync((async) {
          final bloc = buildBloc();
          final states = <ConversationTypingState>[];
          final subscription = bloc.stream.listen(states.add);
          bloc.add(const ConversationTypingStarted());
          messages.add(const []);
          async.flushMicrotasks();

          signals.add(1700000000);
          async.flushMicrotasks();
          async.elapse(const Duration(seconds: 36));
          expect(states, equals([typing, notTyping]));

          signals.add(1700000036);
          async.flushMicrotasks();
          expect(states, equals([typing, notTyping, typing]));

          unawaited(subscription.cancel());
          unawaited(bloc.close());
          async.flushMicrotasks();
        });
      });

      blocTest<ConversationTypingBloc, ConversationTypingState>(
        'a new message from the peer clears it',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ConversationTypingStarted());
          messages.add(const []);
          await pumpEventQueue();
          signals.add(1700000000);
          await pumpEventQueue();
          messages.add([messageFrom(peerPubkey, createdAt: 1700000005)]);
        },
        expect: () => [typing, notTyping],
      );

      blocTest<ConversationTypingBloc, ConversationTypingState>(
        "the owner's own message does not clear it",
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ConversationTypingStarted());
          messages.add(const []);
          await pumpEventQueue();
          signals.add(1700000000);
          await pumpEventQueue();

          final own = messageFrom(ownerPubkey, createdAt: 1700000005);
          messages.add([own]);
          await pumpEventQueue();
          expect(bloc.state, equals(typing));

          // Positive control: the same stream does clear on the peer's.
          messages.add([own, messageFrom(peerPubkey, createdAt: 1700000006)]);
        },
        expect: () => [typing, notTyping],
      );

      blocTest<ConversationTypingBloc, ConversationTypingState>(
        'messages sent before the signal do not clear it, even if they arrive late',
        build: buildBloc,
        act: (bloc) async {
          final earlier = messageFrom(peerPubkey, createdAt: 1700000000);
          bloc.add(const ConversationTypingStarted());
          messages.add([earlier]);
          await pumpEventQueue();
          signals.add(1700000100);
          await pumpEventQueue();

          // A re-emit of the same rows, and an older message arriving late
          // from history, are not the peer sending something new.
          messages
            ..add([earlier])
            ..add([
              messageFrom(peerPubkey, createdAt: 1699999000),
              earlier,
            ]);
          await pumpEventQueue();
          expect(bloc.state, equals(typing));

          final backfilled = messageFrom(peerPubkey, createdAt: 1700000050);
          messages.add([earlier, backfilled]);
          await pumpEventQueue();
          expect(bloc.state, equals(typing));

          // A peer message from the same second as the signal clears it.
          messages.add([
            earlier,
            backfilled,
            messageFrom(peerPubkey, createdAt: 1700000100),
          ]);
        },
        expect: () => [typing, notTyping],
      );

      blocTest<ConversationTypingBloc, ConversationTypingState>(
        'a signal not after the newest peer message in the chat never shows',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ConversationTypingStarted());
          messages.add([messageFrom(peerPubkey, createdAt: 1700000100)]);
          await pumpEventQueue();

          signals
            ..add(1700000050)
            ..add(1700000100);
          await pumpEventQueue();
          expect(bloc.state, equals(notTyping));

          // Positive control: a signal after that message shows.
          signals.add(1700000101);
        },
        expect: () => [typing],
      );

      test('a same-second post-message signal shows and a later message '
          'clears it even while the signal is still ahead of this clock', () {
        const now = 1700000100;
        fakeAsync((async) {
          final bloc = buildBloc();
          final earlier = messageFrom(peerPubkey, createdAt: now);
          bloc.add(const ConversationTypingStarted());
          messages.add([earlier]);
          async.flushMicrotasks();

          signals.add(now + 1);
          async.flushMicrotasks();
          expect(bloc.state, typing);

          final next = messageFrom(peerPubkey, createdAt: now);
          messages.add([earlier, next]);
          async.flushMicrotasks();
          expect(bloc.state, notTyping);

          signals.add(now + 20);
          async.flushMicrotasks();
          expect(bloc.state, typing);
          async.elapse(const Duration(seconds: 1));
          messages.add([
            earlier,
            next,
            messageFrom(peerPubkey, createdAt: now + 1),
          ]);
          async.flushMicrotasks();
          expect(bloc.state, notTyping);

          unawaited(bloc.close());
          async.flushMicrotasks();
        }, initialTime: DateTime.fromMillisecondsSinceEpoch(now * 1000));
      });

      blocTest<ConversationTypingBloc, ConversationTypingState>(
        'a signal that arrives before the message history loads never shows',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ConversationTypingStarted());
          await pumpEventQueue();
          signals.add(1700000000);
          await pumpEventQueue();
          expect(bloc.state, equals(notTyping));

          // Positive control: once the history is in, a signal shows.
          messages.add(const []);
          await pumpEventQueue();
          signals.add(1700000001);
        },
        expect: () => [typing],
      );

      blocTest<ConversationTypingBloc, ConversationTypingState>(
        'a signal older than the peer message that cleared it does not bring '
        'it back',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ConversationTypingStarted());
          messages.add(const []);
          await pumpEventQueue();
          signals.add(1700000000);
          await pumpEventQueue();
          messages.add([messageFrom(peerPubkey, createdAt: 1700000010)]);
          await pumpEventQueue();

          // Newer than the last signal, so the repository passes it, but
          // sent before the message that answered it.
          signals.add(1700000005);
          await pumpEventQueue();
          expect(bloc.state, equals(notTyping));

          // Positive control: a signal after the message shows again.
          signals.add(1700000020);
        },
        expect: () => [typing, notTyping, typing],
      );

      blocTest<ConversationTypingBloc, ConversationTypingState>(
        "the owner's own messages do not raise the floor",
        build: buildBloc,
        act: (bloc) async {
          final own = messageFrom(ownerPubkey, createdAt: 1700000100);
          bloc.add(const ConversationTypingStarted());
          messages.add([own]);
          await pumpEventQueue();
          signals.add(1700000050);
          await pumpEventQueue();

          // Positive control: a peer message does raise it.
          messages.add([own, messageFrom(peerPubkey, createdAt: 1700000200)]);
          await pumpEventQueue();
          signals.add(1700000150);
        },
        expect: () => [typing, notTyping],
      );

      blocTest<ConversationTypingBloc, ConversationTypingState>(
        'a null clear emission stops the indicator immediately',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ConversationTypingStarted());
          messages.add(const []);
          await pumpEventQueue();
          signals.add(1700000000);
          await pumpEventQueue();
          signals.add(null);
        },
        expect: () => [typing, notTyping],
      );

      blocTest<ConversationTypingBloc, ConversationTypingState>(
        'a signal stream error stops the indicator and keeps listening',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ConversationTypingStarted());
          messages.add(const []);
          await pumpEventQueue();
          signals.add(1700000000);
          await pumpEventQueue();
          signals.addError(StateError('eligibility read failed'));
          await pumpEventQueue();
          signals.add(1700000010);
        },
        expect: () => [typing, notTyping, typing],
        errors: () => [isA<StateError>()],
      );

      blocTest<ConversationTypingBloc, ConversationTypingState>(
        'a message stream error stops the indicator',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const ConversationTypingStarted());
          messages.add(const []);
          await pumpEventQueue();
          signals.add(1700000000);
          await pumpEventQueue();
          messages.addError(Exception('database read failed'));
        },
        expect: () => [typing, notTyping],
        errors: () => [isA<Exception>()],
      );
    });

    group('close', () {
      setUp(stubStreams);

      test('cancels the typing signal subscription', () async {
        final bloc = buildBloc()..add(const ConversationTypingStarted());
        await pumpEventQueue();
        expect(signals.hasListener, isTrue);

        await bloc.close();

        expect(signals.hasListener, isFalse);
      });
    });
  });
}
