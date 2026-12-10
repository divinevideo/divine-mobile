// ABOUTME: Receives ephemeral typing signals for one open 1:1 chat: a
// ABOUTME: kind-21059 REQ open only while the chat is eligible, never stored.

import 'package:dm_repository/src/dm_clock.dart';
import 'package:dm_repository/src/dm_subscription_ids.dart';
import 'package:dm_repository/src/dm_typing_signals.dart';
import 'package:dm_repository/src/dm_wrap_lookup.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart' as nostr_filter;
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/nip59/gift_wrap_util.dart';
import 'package:nostr_sdk/nostr.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';

/// The signed-in account a typing read decrypts for, or `null` while no
/// account with a signer is attached.
typedef DmTypingSession = ({String owner, NostrSigner signer});

/// One open, eligible 1:1 chat; its owner and peer are lowercase hex.
typedef _TypingWindow = ({String ownerHex, String peer, NostrSigner signer});

/// Opens the typing read for an open 1:1 chat and validates what it hears.
///
/// Nothing here writes: typing wraps never reach the processed-wrap ledger,
/// the pending-wrap queue, message rows or notifications. The DM inbox REQ is
/// untouched; this read is a separate subscription with its own id.
class DmTypingReceiver {
  /// Creates a receiver from the repository's sources.
  ///
  /// [watchHasSent] answers whether the owner has sent in the chat with a
  /// peer; [watchAudience] emits the owner's blocks, mutes and follows, `null`
  /// while unknown; [inboxRelays] resolves the owner's own kind-10050 relays.
  DmTypingReceiver({
    required NostrClient nostrClient,
    required DmTypingPolicy policy,
    required Stream<DmTypingSession?> Function() watchSession,
    required Stream<bool> Function(String ownerHex, String peer) watchHasSent,
    required Stream<DmWrapAudience?> Function(String owner) watchAudience,
    required Future<List<String>?> Function() inboxRelays,
    required Future<GiftWrapPartVerifier?> Function() verifyPart,
  }) : _nostrClient = nostrClient,
       _policy = policy,
       _watchSession = watchSession,
       _watchHasSent = watchHasSent,
       _watchAudience = watchAudience,
       _inboxRelays = inboxRelays,
       _verifyPart = verifyPart;

  final NostrClient _nostrClient;
  final DmTypingPolicy _policy;
  final Stream<DmTypingSession?> Function() _watchSession;
  final Stream<bool> Function(String ownerHex, String peer) _watchHasSent;
  final Stream<DmWrapAudience?> Function(String owner) _watchAudience;
  final Future<List<String>?> Function() _inboxRelays;
  final Future<GiftWrapPartVerifier?> Function() _verifyPart;

  /// Emits the rumor `created_at` (unix seconds) of each typing signal
  /// accepted from [peerPubkey].
  ///
  /// The REQ is open only while the chat is eligible and the stream is
  /// listened to; cancelling the subscription closes it. Policy answers are
  /// sampled each time the conversation or the audience changes.
  Stream<int> watch({required String peerPubkey}) {
    final peer = peerPubkey.toLowerCase();
    return Rx.defer(() {
      int? lastAccepted;
      return _watchSession()
          .switchMap((session) => _windows(session, peer))
          .distinct()
          .switchMap(
            (window) => window == null
                ? const Stream<int>.empty()
                : _signals(
                    window,
                    lastAccepted: () => lastAccepted,
                    onAccepted: (at) => lastAccepted = at,
                  ),
          );
    });
  }

  Stream<_TypingWindow?> _windows(DmTypingSession? session, String peer) {
    if (session == null) return Stream.value(null);
    final ownerHex = session.owner.toLowerCase();
    if (ownerHex == peer) return Stream.value(null);
    return Rx.combineLatest2<bool, DmWrapAudience?, _TypingWindow?>(
      _watchHasSent(ownerHex, peer),
      _watchAudience(session.owner),
      (hasSent, audience) =>
          _isOpen(ownerHex, peer, hasSent: hasSent, audience: audience)
          ? (ownerHex: ownerHex, peer: peer, signer: session.signer)
          : null,
    );
  }

  bool _isOpen(
    String ownerHex,
    String peer, {
    required bool hasSent,
    required DmWrapAudience? audience,
  }) {
    // An unknown audience fails closed: a blocked peer must not get through.
    if (audience == null) return false;
    bool names(Set<String> keys) =>
        keys.any((key) => key.toLowerCase() == peer);
    if (names(audience.hidden)) return false;
    if (!hasSent && !names(audience.followed)) return false;
    return _policy.sharesTyping(ownerHex) &&
        !_policy.isRestricted() &&
        !_policy.isOfficialAccount(peer);
  }

  Stream<int> _signals(
    _TypingWindow window, {
    required int? Function() lastAccepted,
    required void Function(int at) onAccepted,
  }) {
    final nostr = Nostr(window.signer, [], _noRelay);
    return Stream.fromFuture(_inboxRelays())
        .asyncExpand(
          (relays) => _nostrClient.subscribe(
            [
              nostr_filter.Filter(
                kinds: const [EventKind.ephemeralGiftWrap],
                p: [window.ownerHex],
                since: DmClock.now().nowSeconds - dmTypingMaxAge.inSeconds,
              ),
            ],
            subscriptionId: dmTypingSubscriptionId(
              window.ownerHex,
              window.peer,
            ),
            tempRelays: relays,
          ),
        )
        .where((event) => event.kind == EventKind.ephemeralGiftWrap)
        .exhaustMap(
          (wrap) => Stream.fromFuture(
            _accept(nostr, window, wrap, lastAccepted: lastAccepted()),
          ),
        )
        .whereType<int>()
        .doOnData(onAccepted)
        .handleError((Object error) {
          Log.warning(
            'Typing signal read for ${pubkeyForLogs(window.peer)} failed: '
            '$error',
            category: LogCategory.system,
          );
        });
  }

  Future<int?> _accept(
    Nostr nostr,
    _TypingWindow window,
    Event wrap, {
    required int? lastAccepted,
  }) async {
    final opened = await GiftWrapUtil.openGiftWrap(
      nostr,
      wrap,
      verifyPart: await _verifyPart(),
    );
    if (opened == null) {
      Log.debug(
        'Dropped typing wrap ${wrap.id}: it could not be opened',
        category: LogCategory.system,
      );
      return null;
    }
    final rejection = rejectTypingRumor(
      rumorJson: opened.rumorJson,
      ownerPubkey: window.ownerHex,
      peerPubkey: window.peer,
      nowSeconds: DmClock.now().nowSeconds,
      lastAcceptedAtSeconds: lastAccepted,
    );
    if (rejection != null) {
      Log.debug(
        'Dropped typing wrap ${wrap.id} sealed by '
        '${pubkeyForLogs(opened.seal.pubkey)}: ${rejection.name}',
        category: LogCategory.system,
      );
      return null;
    }
    return opened.rumorJson['created_at'] as int;
  }

  // coverage:ignore-start
  // Unreachable: opening a wrap only asks the signer, but Nostr needs a dialer.
  static Never _noRelay(String url) =>
      throw UnimplementedError('Relay not needed for decryption');
  // coverage:ignore-end
}
