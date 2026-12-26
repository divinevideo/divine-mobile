// MPL-2.0
import 'dart:async';

import 'package:concord_protocol/concord_protocol.dart';
import 'package:concord_repository/concord_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:unified_logger/unified_logger.dart';

class ChatCommunity {
  const ChatCommunity(
    this.id,
    this.name,
    this.channels, {
    this.channelNames = const {},
  });
  final Map<String, String> channelNames;
  String channelName(String channel) => channelNames[channel] ?? channel;
  final String id;
  final String name;
  final List<String> channels;
}

/// The proof-of-concept community the chat serves; the one room catalog that
/// routing, mention enrollment and mention notifications all read.
const pocChatCommunityId = 'community-test';

/// The room a chat link without a channel opens.
const pocChatDefaultChannel = 'general';

/// Every room in [pocChatCommunityId].
const List<String> pocChatChannels = [pocChatDefaultChannel, 'introductions'];

/// Why a room could not load, or stopped receiving messages.
enum ChatLoadFailure {
  /// The room loaded, or is still loading.
  none,

  /// The relay could not be reached, reconnecting gave up, or the room's
  /// history never finished loading.
  connection,

  /// Any other load failure.
  other,
}

class ChatState {
  const ChatState({
    this.account = '',
    this.isTestCommunity = true,
    this.messages = const [],
    this.reactions = const {},
    this.communities = const [
      ChatCommunity(
        pocChatCommunityId,
        'Divine test community',
        pocChatChannels,
      ),
    ],
    this.selectedCommunityId = pocChatCommunityId,
    this.selectedChannelId = pocChatDefaultChannel,
    this.threadRootId,
    this.sending = false,
    this.loading = false,
    this.sendFailed = false,
    this.loadFailure = ChatLoadFailure.none,
    this.pendingIds = const [],
    this.retiredPendingIds = const [],
  });
  final String account;
  final bool isTestCommunity;
  final List<ChatMessage> messages;
  final Map<String, Map<String, int>> reactions;
  final List<ChatCommunity> communities;
  final String selectedCommunityId;
  final String selectedChannelId;
  final String? threadRootId;
  final bool sending;
  final bool loading;
  final bool sendFailed;
  final ChatLoadFailure loadFailure;
  final List<String> pendingIds;
  final List<String> retiredPendingIds;

  /// The room is not usable until a retry succeeds.
  bool get loadFailed => loadFailure != ChatLoadFailure.none;

  ChatState copyWith({
    List<ChatMessage>? messages,
    Map<String, Map<String, int>>? reactions,
    String? selectedCommunityId,
    String? selectedChannelId,
    String? threadRootId,
    bool clearThread = false,
    bool? sending,
    bool? loading,
    bool? sendFailed,
    ChatLoadFailure? loadFailure,
    List<String>? pendingIds,
    List<String>? retiredPendingIds,
  }) => ChatState(
    account: account,
    isTestCommunity: isTestCommunity,
    messages: messages ?? this.messages,
    reactions: reactions ?? this.reactions,
    communities: communities,
    selectedCommunityId: selectedCommunityId ?? this.selectedCommunityId,
    selectedChannelId: selectedChannelId ?? this.selectedChannelId,
    threadRootId: clearThread ? null : (threadRootId ?? this.threadRootId),
    sending: sending ?? this.sending,
    loading: loading ?? this.loading,
    sendFailed: sendFailed ?? this.sendFailed,
    loadFailure: loadFailure ?? this.loadFailure,
    pendingIds: pendingIds ?? this.pendingIds,
    retiredPendingIds: retiredPendingIds ?? this.retiredPendingIds,
  );
}

/// Cubit over [ConcordRepository]; reuses the active Divine session's
/// repository (injected), so no new login/keypair flow exists here.
class ChatCubit extends Cubit<ChatState> with CloseGuardedEmit<ChatState> {
  ChatCubit(
    this._repo, {
    this.pocStreamForChannel,
    this.sealedAuthor = '',
    this.channelIdFor,
    this.ownsRepository = false,
    this.initialize,
    this.onRead,
    this.onRoomOpened,
    ChatState? initialState,
    this.epoch = 0,
    this.canSend,
  }) : super(initialState ?? ChatState(loading: ownsRepository));
  final int epoch;
  final bool Function()? canSend;
  final ConcordRepository _repo;

  /// Starts mention alerts for the room [start] opens. A failure is logged and
  /// never blocks the room.
  final Future<void> Function(String channel)? onRoomOpened;
  final String Function(String channel)? channelIdFor;
  final bool ownsRepository;

  /// Starts the channel through its shared owner instead of
  /// [ConcordRepository.startChannel], reusing a session already running.
  final Future<void> Function()? initialize;
  final Future<void> Function(List<ChatMessage> messages)? onRead;
  StreamSubscription<void>? _updates;
  bool _starting = false;

  Future<void> start() async {
    if (_starting || isClosed) return;
    _starting = true;
    if (onRoomOpened case final enroll?) {
      runDetached(
        enroll(state.selectedChannelId),
        'enroll room mentions',
        logName: 'ChatCubit',
        category: LogCategory.storage,
      );
    }
    emitIfOpen(
      state.copyWith(loading: true, loadFailure: ChatLoadFailure.none),
    );
    _updates ??= _repo.changes.listen(
      (_) {
        refresh(now: DateTime.now().millisecondsSinceEpoch ~/ 1000);
      },
      onError: (Object error, StackTrace stack) {
        addError(error, stack);
        // Display expiry is independent of a successful store write.
        refresh(
          now: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          loadFailure: _loadFailureFor(error),
        );
      },
    );
    final stream = pocStreamForChannel?.call(state.selectedChannelId);
    try {
      if (initialize case final initialize?) {
        await initialize();
      } else {
        if (stream == null) throw StateError('missing channel key');
        await _repo.startChannel(
          channelId:
              channelIdFor?.call(state.selectedChannelId) ??
              state.selectedChannelId,
          epoch: epoch,
          streamSeedHex: stream.seedHex,
          streamPubkey: stream.pubkey,
        );
      }
      refresh(now: DateTime.now().millisecondsSinceEpoch ~/ 1000);
    } on Object catch (error, stack) {
      addError(error, stack);
      emitIfOpen(state.copyWith(loadFailure: _loadFailureFor(error)));
    } finally {
      _starting = false;
      emitIfOpen(state.copyWith(loading: false));
    }
  }

  /// A relay that cannot be reached, or never finishes sending history, is a
  /// connection problem the user can retry; anything else is [ChatLoadFailure.other].
  static ChatLoadFailure _loadFailureFor(Object error) => switch (error) {
    RelayConnectionException() ||
    TimeoutException() => ChatLoadFailure.connection,
    _ => ChatLoadFailure.other,
  };

  /// Forwards [messages] to [onRead]; callers pass only what the foreground
  /// view rendered.
  Future<void> markRead(Iterable<ChatMessage> messages) async {
    if (isClosed || state.loading || state.loadFailed || onRead == null) return;
    try {
      await onRead!(List.unmodifiable(messages));
    } on Object catch (error, stack) {
      addError(error, stack);
    }
  }

  @override
  Future<void> close() async {
    await _updates?.cancel();
    if (ownsRepository) await _repo.close();
    return super.close();
  }

  /// Signed-in pubkey used as sealed rumor author (session identity).
  final String sealedAuthor;

  /// Resolves a channel's stream key: the deterministic POC key, or the
  /// current-epoch key from verified community membership.
  final GroupKey Function(String channelId)? pocStreamForChannel;
  void refresh({required int now, ChatLoadFailure? loadFailure}) {
    final t = _repo.timeline(now: now);
    final pending = _repo.pendingIds;
    emitIfOpen(
      state.copyWith(
        messages: t.messages,
        loadFailure: loadFailure,
        reactions: t.reactions,
        pendingIds: pending,
        retiredPendingIds: pending
            .where(_repo.pendingRequiresDraftRestore)
            .toList(),
        sendFailed:
            state.sendFailed &&
            !(state.pendingIds.isNotEmpty && pending.isEmpty),
      ),
    );
  }

  void selectChannel(String communityId, String channelId) {
    emitIfOpen(
      state.copyWith(
        selectedCommunityId: communityId,
        selectedChannelId: channelId,
        clearThread: true,
      ),
    );
  }

  void openThread(String rootId) =>
      emitIfOpen(state.copyWith(threadRootId: rootId));
  void closeThread() => emitIfOpen(state.copyWith(clearThread: true));

  List<ChatMessage> visibleMessages() {
    final root = state.threadRootId;
    return state.messages
        .where(
          (m) =>
              m.channelId ==
                  (channelIdFor?.call(state.selectedChannelId) ??
                      state.selectedChannelId) &&
              (root == null || m.id == root || m.threadRootId == root),
        )
        .toList();
  }

  /// Returns whether the composer text was accepted into the durable outbox.
  Future<bool> send({
    required String communityId,
    required String channelId,
    required String author,
    required String body,
    required int nowMilliseconds,
  }) async {
    if (state.sending ||
        state.loading ||
        state.loadFailed ||
        isClosed ||
        canSend?.call() == false) {
      return false;
    }
    final before = _repo.pendingIds.toSet();
    final now = nowMilliseconds ~/ 1000;
    emitIfOpen(state.copyWith(sending: true, sendFailed: false));
    try {
      final stream = pocStreamForChannel?.call(channelId);
      final effectiveAuthor = author.isNotEmpty ? author : sealedAuthor;
      if (_repo.sealedTransport != null &&
          stream != null &&
          effectiveAuthor.isNotEmpty) {
        await _repo.sendSealedMessage(
          channelId: channelIdFor?.call(channelId) ?? channelId,
          author: effectiveAuthor,
          body: body,
          mentionedPubkeys: RegExp(r'nostr:(npub1[0-9a-z]+)\b')
              .allMatches(body)
              .map((match) => NostrKeyUtils.decode(match[1]!))
              .where(NostrKeyUtils.isValidKey)
              .toSet(),
          createdAt: now,
          epoch: epoch,
          ms: nowMilliseconds % 1000,
          streamSeedHex: stream.seedHex,
          streamPubkey: stream.pubkey,
        );
      } else {
        await _repo.send(
          communityId: communityId,
          channelId: channelId,
          author: author,
          body: body,
          createdAt: now,
        );
      }
      refresh(now: now);
      return true;
    } on Object catch (error, stack) {
      addError(error, stack);
      emitIfOpen(state.copyWith(sendFailed: true));
    } finally {
      emitIfOpen(state.copyWith(sending: false));
    }
    refresh(now: now);
    return _repo.pendingIds.any((id) => !before.contains(id));
  }

  Future<void> discardPendingDraft(String id) async {
    await _repo.discardPendingDraft(id);
    refresh(now: DateTime.now().millisecondsSinceEpoch ~/ 1000);
  }

  Future<void> retry(String id) async {
    if (state.sending ||
        state.loading ||
        state.loadFailed ||
        isClosed ||
        canSend?.call() == false) {
      return;
    }
    emitIfOpen(state.copyWith(sending: true, sendFailed: false));
    try {
      await _repo.retryPending(messageId: id);
    } on Object catch (error, stack) {
      addError(error, stack);
      emitIfOpen(state.copyWith(sendFailed: true));
    } finally {
      refresh(now: DateTime.now().millisecondsSinceEpoch ~/ 1000);
      emitIfOpen(state.copyWith(sending: false));
    }
  }
}
