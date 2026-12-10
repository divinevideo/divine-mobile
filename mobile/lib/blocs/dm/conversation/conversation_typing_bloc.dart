// ABOUTME: BLoC for the "Typing…" indicator in an open 1:1 conversation.
// ABOUTME: Shows for 30 s after an accepted typing signal; a newer signal
// ABOUTME: restarts it and a new message from the peer clears it.

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:rxdart/rxdart.dart';

part 'conversation_typing_event.dart';
part 'conversation_typing_state.dart';

/// Whether the peer of an open 1:1 chat is typing.
///
/// [DmRepository.watchTypingSignals] only emits signals it accepted, and only
/// while the chat is eligible, so the bloc decides nothing about who may
/// signal; it drops signals not newer than the peer's last message and times
/// the indicator.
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
    final peerMessages = _dmRepository
        .watchMessages(_conversationId)
        .scan<_PeerMessages>(_scanPeerMessages, const _PeerMessages.initial())
        .share();
    // The newest peer message seen. The arrival branch below reports a read
    // failure, so this copy drops it rather than report it twice.
    final newestPeerMessageAt = peerMessages
        .map((messages) => messages.newest)
        .handleError((Object _) {});
    // A signal not after the peer's newest message was sent before it, so
    // it no longer means they are typing. Until the thread has loaded no
    // signal can be checked, and none passes. One read is shared by both
    // branches below: each listen opens a relay request.
    final signals = _dmRepository
        .watchTypingSignals(peerPubkey: _peerPubkey)
        .withLatestFrom(
          newestPeerMessageAt,
          (signalAt, newest) => newest == null || signalAt > newest,
        )
        .where((isAfterNewestMessage) => isAfterNewestMessage)
        .share();
    // A debounce rather than a switchMap'd timer: switchMap waits for the old
    // timer's cancel future, which completes on the root zone, so a
    // fake-async test never sees the restart.
    final typing = Rx.merge([
      signals.map((_) => true),
      signals
          .debounceTime(dmTypingIndicatorDuration)
          .map((_) => false)
          // The first branch carries the same error; report it once.
          .handleError((Object _) {}),
    ]);
    final peerMessageArrived = peerMessages
        .where((messages) => messages.arrived)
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

  /// Folds each message list into the peer messages seen so far.
  ///
  /// The first list is the chat as it opened. After that, a peer message is
  /// new when its id was never seen and it is no older than the newest peer
  /// message at open, so a re-emit or a late older message from history does
  /// not count as the peer sending something.
  _PeerMessages _scanPeerMessages(
    _PeerMessages seen,
    List<DmMessage> messages,
    int index,
  ) {
    final fromPeer = messages.where(
      (message) => pubkeysEqual(message.senderPubkey, _peerPubkey),
    );
    final ids = {...seen.ids, for (final message in fromPeer) message.id};
    final newest = fromPeer
        .map((message) => message.createdAt)
        .fold<int?>(seen.newest, _max);
    if (index == 0) {
      return _PeerMessages(
        ids: ids,
        newestAtOpen: newest,
        newest: newest,
        arrived: false,
      );
    }
    final newestAtOpen = seen.newestAtOpen;
    final arrived = fromPeer.any(
      (message) =>
          !seen.ids.contains(message.id) &&
          (newestAtOpen == null || message.createdAt >= newestAtOpen),
    );
    return _PeerMessages(
      ids: ids,
      newestAtOpen: newestAtOpen,
      newest: newest,
      arrived: arrived,
    );
  }

  static int _max(int? a, int b) => a == null || b > a ? b : a;
}

/// The peer messages a [ConversationTypingBloc] has seen, as its scan folds
/// them: never stored on the bloc, only carried through the stream.
class _PeerMessages {
  const _PeerMessages({
    required this.ids,
    required this.newestAtOpen,
    required this.newest,
    required this.arrived,
  });

  const _PeerMessages.initial()
    : ids = const {},
      newestAtOpen = null,
      newest = null,
      arrived = false;

  final Set<String> ids;
  final int? newestAtOpen;

  /// The newest `createdAt` of any peer message seen so far.
  final int? newest;

  /// Whether the latest list brought a new message from the peer.
  final bool arrived;
}
