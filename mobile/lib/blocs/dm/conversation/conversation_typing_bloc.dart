// ABOUTME: BLoC for the "Typing…" indicator in an open 1:1 conversation.
// ABOUTME: Shows for 35 s after an accepted typing signal; a newer signal
// ABOUTME: restarts it and a new message from the peer clears it.

import 'dart:math' as math;

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:clock/clock.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:rxdart/rxdart.dart';

part 'conversation_typing_event.dart';
part 'conversation_typing_state.dart';

typedef _NewestPeerMessages = ({int? time, Set<String> ids});

/// Whether the peer of an open 1:1 chat is typing.
///
/// [DmRepository.watchTypingSignals] emits only signals it accepted while the
/// chat is eligible, and `null` when the read closes, so the bloc decides
/// nothing about who may signal. It keeps the indicator newer than the
/// peer's messages, clears it on `null` and times its expiry.
class ConversationTypingBloc
    extends Bloc<ConversationTypingEvent, ConversationTypingState> {
  ConversationTypingBloc({
    required DmRepository dmRepository,
    required String conversationId,
    required String peerPubkey,
  }) : _dmRepository = dmRepository,
       _conversationId = conversationId,
       _peerPubkey = peerPubkey,
       super(const ConversationTypingState(isTyping: false)) {
    on<ConversationTypingStarted>(_onStarted, transformer: restartable());
  }

  final DmRepository _dmRepository;
  final String _conversationId;
  final String _peerPubkey;

  Future<void> _onStarted(
    ConversationTypingStarted event,
    Emitter<ConversationTypingState> emit,
  ) {
    final newestPeerMessages = _dmRepository
        .watchMessages(_conversationId)
        .scan<_NewestPeerMessages>((newest, messages, _) {
          var time = newest.time;
          var ids = newest.ids;
          for (final message in messages) {
            if (!pubkeysEqual(message.senderPubkey, _peerPubkey)) continue;
            final createdAt = message.createdAt;
            if (time == null || createdAt > time) {
              time = createdAt;
              ids = {message.id};
            } else if (createdAt == time && !ids.contains(message.id)) {
              // A second message at the same timestamp can clear typing.
              ids = {...ids, message.id};
            }
          }
          return (time: time, ids: ids);
        }, (time: null, ids: const <String>{}))
        .distinct()
        .share();
    final rawSignals = _dmRepository
        .watchTypingSignals(peerPubkey: _peerPubkey)
        .share();
    // A signal can only show after the message history has loaded. The
    // clearing branch reports history errors, so this copy drops them.
    final signals = rawSignals
        .whereType<int>()
        .withLatestFrom(
          newestPeerMessages.handleError((Object _) {}),
          (signalAt, newest) {
            final newestAt = newest.time;
            return newestAt == null || signalAt > newestAt ? signalAt : null;
          },
        )
        .whereType<int>()
        .share();
    int? latestSignalAt;
    // A debounce rather than a switchMap'd timer: switchMap waits for the old
    // timer's cancel future, which completes on the root zone, so a
    // fake-async test never sees the restart.
    final typing = Rx.merge([
      signals.map((signalAt) {
        // A valid signal can be one second ahead to order it after a message
        // from this same second. Keep that order above when deciding whether
        // to show it. Use the local clock for clearing, like stored messages.
        final nowSeconds = clock.now().millisecondsSinceEpoch ~/ 1000;
        latestSignalAt = math.min(signalAt, nowSeconds);
        return true;
      }),
      signals
          .debounceTime(dmTypingIndicatorDuration)
          .map((_) => false)
          // The first branch carries the same error; report it once.
          .handleError((Object _) {}),
      // Eligibility drop or background hide emits null; clear immediately.
      rawSignals
          .where((signalAt) => signalAt == null)
          .map((_) {
            latestSignalAt = null;
            return false;
          })
          // The first branch carries the same error; report it once.
          .handleError((Object _) {}),
    ]);
    final peerMessageArrived = newestPeerMessages
        .where((newest) {
          final signalAt = latestSignalAt;
          final newestAt = newest.time;
          // A backfill can arrive after the live signal. Only a message the
          // peer sent at or after the signal means they stopped typing.
          return newestAt != null && signalAt != null && newestAt >= signalAt;
        })
        .map((_) => false);

    return emit.forEach<bool>(
      Rx.merge([typing, peerMessageArrived]),
      onData: (isTyping) => ConversationTypingState(isTyping: isTyping),
      onError: (error, stackTrace) {
        // The eligibility and message reads are local streams: a failure is
        // expected IO, not wrapped as Reportable, and hides only this line.
        addError(error, stackTrace);
        return const ConversationTypingState(isTyping: false);
      },
    );
  }
}
