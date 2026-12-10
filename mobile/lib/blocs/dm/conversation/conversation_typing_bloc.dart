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
/// signal; it only times the indicator.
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
    // One read shared by both branches: each listen opens a relay request.
    final signals = _dmRepository
        .watchTypingSignals(peerPubkey: _peerPubkey)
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
    final peerMessageArrived = _dmRepository
        .watchMessages(_conversationId)
        .scan<_PeerMessages>(_scanPeerMessages, const _PeerMessages.initial())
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
    if (index == 0) {
      return _PeerMessages(
        ids: ids,
        newestAtOpen: fromPeer.isEmpty
            ? null
            : fromPeer.map((message) => message.createdAt).reduce(_max),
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
      arrived: arrived,
    );
  }

  static int _max(int a, int b) => a > b ? a : b;
}

/// The peer messages a [ConversationTypingBloc] has seen, as its scan folds
/// them: never stored on the bloc, only carried through the stream.
class _PeerMessages {
  const _PeerMessages({
    required this.ids,
    required this.newestAtOpen,
    required this.arrived,
  });

  const _PeerMessages.initial()
    : ids = const {},
      newestAtOpen = null,
      arrived = false;

  final Set<String> ids;
  final int? newestAtOpen;

  /// Whether the latest list brought a new message from the peer.
  final bool arrived;
}
