// ABOUTME: Service for sending encrypted NIP-17 (gift-wrapped) private messages
// ABOUTME: Handles three-layer encryption
// ABOUTME: (kind 14 rumor → kind 13 seal → kind 1059 gift wrap)
// ABOUTME: Works with any NostrSigner (local keys, Keycast RPC, Amber, etc.)

import 'dart:async';
import 'dart:convert';

import 'package:dm_repository/src/compute.dart';
import 'package:dm_repository/src/dm_batch_send_budget.dart';
import 'package:dm_repository/src/dm_notify.dart';
import 'package:dm_repository/src/dm_send_budget.dart';
import 'package:dm_repository/src/dm_send_policy.dart';
import 'package:dm_repository/src/gift_wrap_build_worker.dart';
import 'package:meta/meta.dart';
import 'package:models/models.dart'
    show NIP17BlockedSendDisposition, NIP17SendResult;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/nip59/gift_wrap_batch_wrap.dart';
import 'package:nostr_sdk/nip59/gift_wrap_util.dart';
import 'package:nostr_sdk/nostr.dart';
import 'package:nostr_sdk/relay/relay.dart';
import 'package:nostr_sdk/relay/relay_diagnostics.dart';
import 'package:nostr_sdk/signer/isolate_decrypt_signer.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:nostr_sdk/signer/signer_failure.dart';
import 'package:unified_logger/unified_logger.dart';

/// Builds a NIP-59 gift-wrapped event for [recipientPubkey] from
/// [rumorEvent], using [nostr] for signing. Returns `null` when the
/// underlying SDK declines to produce one (e.g. an internal encryption
/// step yields a null result without throwing).
///
/// Defaults to [GiftWrapUtil.getGiftWrapEvent]; injectable for tests
/// so the `null`-return branch in [NIP17MessageService] can be
/// exercised without conjuring valid gift-wrapped events by hand.
@internal
typedef GiftWrapBuilder =
    Future<Event?> Function(
      Nostr nostr,
      Event rumorEvent,
      String recipientPubkey,
    );

/// Builds NIP-17 gift wraps off the main isolate for local-key signers.
///
/// Defaults to running [buildGiftWrapBatch] in a [compute] isolate; injectable
/// for tests so the offload branch can be exercised inline without spawning a
/// real isolate.
@internal
typedef IsolateGiftWrapBatchBuilder =
    Future<List<BuiltGiftWrapResult>> Function(BuildGiftWrapRequest request);

/// Reports whether the device currently has no network connectivity.
///
/// Injected by the app layer (wired to `connectivity_plus`). Lets `sendRumor`
/// distinguish a genuine offline send — which must surface as a hard failure
/// (a red "Not delivered" bubble that re-drives on reconnect) — from a soft
/// "frame written, OK lost" send on a live network. Without it, an offline send
/// whose relay socket is still stale-`connected` (airplane mode is not detected
/// synchronously) buffers the frame to a dead socket, the recipient OK never
/// arrives, and the send is misclassified as soft-unconfirmed — so the bubble
/// keeps looking sent instead of turning red. See #6046.
///
/// Defaults to always-online (`false`) so callers and tests that do not wire
/// connectivity in keep their prior classification behavior.
typedef OfflineProbe = Future<bool> Function();

/// Body marker Keycast returns with HTTP 403 for a policy refusal.
///
/// NOT unique to one gate (#7337): the identical string comes from the
/// verified_minor DM containment gate, from ANY authorization whose
/// allowed-kinds policy scope excludes the kind being signed (e.g. the
/// `policy:social` default, which lacks kind 13), and from raw-key egress
/// refusal. The 403 body carries no machine-readable cause, so matching this
/// marker can only prove "some policy said no" — never that the recipient
/// specifically is disallowed. Suspended accounts return "Account restricted"
/// and token failures are 401 with their own refresh path, so the marker
/// still separates a policy refusal from a transient error; it must not be
/// escalated any further than that. Mirrors `MINOR_DM_DENIED_MSG` in
/// divinevideo/keycast.
const _keycastPolicyDenialMarker = 'Operation denied by policy';

/// What one attempt to publish the sender's own copy came to.
enum _SelfWrapPublish {
  /// A relay answered `OK true`.
  published,

  /// No relay was connected, so nothing left the device.
  reachedNoRelay,

  /// No relay accepted it: one refused it, none answered in time, the copy
  /// could not be built, or the attempt threw.
  failed,
}

/// One own-copy attempt: its outcome, the published copy's id, and the copy
/// no relay accepted, which the retry sends again unless a relay refused it
/// for good (#11524).
typedef _OwnCopyAttempt = ({
  _SelfWrapPublish status,
  String? eventId,
  Event? unconfirmed,
});

/// Separates a marker the timer may retry from one that waits for an
/// explicit trigger: a signer prompt, or a refusal no retry gets past.
enum SelfApplicationMarkerResult {
  /// At least one relay accepted the signed wrap.
  published,

  /// No relay accepted the wrap, and sending again may succeed: no relay
  /// answered, the publish reached none, or one refused it for now.
  retryableFailure,

  /// Every relay that answered refused the wrap for a reason a retry will not
  /// get past, and none is left that did not answer or could not be reached.
  refused,

  /// Building/signing needs another deliberate trigger, never a timer prompt.
  signerUnavailable,
}

/// Service for sending encrypted private messages using NIP-17 gift wrapping.
///
/// Accepts any [NostrSigner] implementation, supporting both local key
/// signing and remote signing (e.g. Keycast RPC, Amber).
class NIP17MessageService {
  /// Creates a [NIP17MessageService] with the given dependencies.
  NIP17MessageService({
    required NostrSigner signer,
    required String senderPublicKey,
    required NostrClient nostrService,
    DmSendPolicy? sendPolicy,
    OfflineProbe? isOffline,
    @visibleForTesting GiftWrapBuilder? giftWrapBuilder,
    @visibleForTesting IsolateGiftWrapBatchBuilder? isolateGiftWrapBatchBuilder,
  }) : _signer = signer,
       _senderPublicKey = senderPublicKey,
       _nostrService = nostrService,
       _sendPolicy = sendPolicy ?? allowAllDmSendPolicy,
       _isOffline = isOffline ?? _alwaysOnline,
       _giftWrapBuilder = giftWrapBuilder,
       _isolateGiftWrapBatchBuilder =
           isolateGiftWrapBatchBuilder ?? _computeGiftWrapBatch;

  final NostrSigner _signer;
  final String _senderPublicKey;
  final NostrClient _nostrService;
  final DmSendPolicy _sendPolicy;
  final OfflineProbe _isOffline;
  final GiftWrapBuilder? _giftWrapBuilder;
  final IsolateGiftWrapBatchBuilder _isolateGiftWrapBatchBuilder;

  /// Default connectivity probe: assumes the device is online. Kept as a
  /// static tear-off so the constructor's default captures no instance state.
  static Future<bool> _alwaysOnline() async => false;

  /// Default off-main-isolate builder: runs [buildGiftWrapBatch] in a
  /// [compute] isolate. Kept as a static tear-off so the constructor's
  /// default does not capture instance state.
  static Future<List<BuiltGiftWrapResult>> _computeGiftWrapBatch(
    BuildGiftWrapRequest request,
  ) => compute(buildGiftWrapBatch, request);

  /// Whether the injected [DmSendPolicy] permits delivering to
  /// [recipientPubkey]. Exposed so `DmRepository` can gate BEFORE enqueue
  /// (avoid storing a doomed intent) and enforce group all-or-nothing before
  /// any per-recipient send. The per-send gate in [sendRumor] remains the
  /// authoritative choke point (covers the drain replay); this is the earlier,
  /// cheaper check.
  Future<bool> canSendTo(String recipientPubkey) async =>
      await _sendPolicy(recipientPubkey) == DmSendPolicyDecision.allowed;

  /// What [sendRumor] returns before it builds or publishes anything for
  /// [recipientPubkey], or `null` when it would go on to send: a refusal by
  /// the send policy (#176), or the offline fail-fast (#6046). A caller that
  /// settles a send without [sendRumor] makes the same checks through this.
  /// A send policy that throws, other than by timing out, propagates.
  Future<NIP17SendResult?> preSendRefusal(String recipientPubkey) async {
    final refusal = await _policyRefusal(recipientPubkey);
    if (refusal != null) return refusal;
    // Fail fast when the device has no connectivity. A publish while offline
    // only buffers the frame to a relay socket still stale-`connected`
    // (airplane mode is not detected synchronously — the WebSocket flips to
    // disconnected only on an async OS close or a missed native pong),
    // so the OK-confirm path in [sendRumor] would misread it as a soft "frame
    // written, OK lost" send and keep the bubble looking sent. With no
    // connectivity the send definitively did not happen: return a hard
    // failure so the durable queue marks the row failed (red bubble) and the
    // reconnect sweep re-drives it. See #6046.
    if (await _isOfflineSafely()) {
      Log.info(
        'NIP-17 send skipped: device reports no connectivity',
        category: LogCategory.system,
      );
      return const NIP17SendResult.failure(
        'Message not sent: device offline',
        reachedNoRelay: true,
      );
    }
    return null;
  }

  Future<NIP17SendResult?> _policyRefusal(String recipientPubkey) async {
    // Send gate (#176): sendRumor, the lowest recipient-delivering primitive,
    // calls this, so every publisher — direct send, group fan-out, drain
    // replay, reactions, file — is covered at one seam. The injected policy
    // decides which recipients are refused. Checked before any wrap build or
    // publish, so a blocked send leaks no metadata to relays and performs no
    // signing work.
    // Bounded: the resolver behind this has its own Dio connect/receive
    // bound, but nothing here enforced it, so a wedged resolver spent the
    // publish backstop instead (#7091). Fail CLOSED to temporarily-blocked:
    // this is a safety gate, and a retryable refusal is the safe reading of
    // "we could not determine whether this recipient is permitted".
    DmSendPolicyDecision policyDecision;
    try {
      policyDecision = await _sendPolicy(
        recipientPubkey,
      ).timeout(DmSendBudget.sendPolicyCheck);
    } on TimeoutException {
      Log.warning(
        'NIP-17 send policy check exceeded '
        '${DmSendBudget.sendPolicyCheck.inSeconds}s; treating as '
        'temporarily blocked',
        category: LogCategory.system,
      );
      policyDecision = DmSendPolicyDecision.temporarilyBlocked;
    }
    if (policyDecision != DmSendPolicyDecision.allowed) {
      Log.info(
        'NIP-17 send blocked by policy for recipient',
        category: LogCategory.system,
      );
      if (policyDecision == DmSendPolicyDecision.temporarilyBlocked) {
        return const NIP17SendResult.failure(
          'temporarily blocked by send policy',
        );
      }
      return NIP17SendResult.blocked(
        'blocked: recipient not permitted by send policy',
        disposition:
            policyDecision == DmSendPolicyDecision.terminallyBlockedRetain
            ? NIP17BlockedSendDisposition.retain
            : NIP17BlockedSendDisposition.discard,
      );
    }

    return null;
  }

  /// What a retry returns before it keeps or settles on a wrap that a relay
  /// already holds for [recipientPubkey], instead of sending them another
  /// (#10012): [preSendRefusal]'s refusal, a failure when the send policy
  /// throws, as [sendRumor] reports one, or, with no relay connected, the
  /// outcome of an attempt that reached none (#8516). `null` when it may go
  /// on.
  Future<NIP17SendResult?> heldRetryRefusal(String recipientPubkey) async {
    final NIP17SendResult? refusal;
    try {
      refusal = await preSendRefusal(recipientPubkey);
    } on Object catch (e, stackTrace) {
      Log.error(
        'Send policy check failed for ${pubkeyForLogs(recipientPubkey)}: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      return NIP17SendResult.failure('Failed to send message: $e');
    }
    if (refusal != null) return refusal;
    if (_nostrService.connectedRelayCount == 0) {
      return const NIP17SendResult.failure(
        'Not sent: no relay connected',
        reachedNoRelay: true,
      );
    }
    return null;
  }

  /// Builds a single NIP-17 gift wrap for [receiverPublicKey] from
  /// [rumorEvent].
  ///
  /// Routes through a [compute] isolate when the signer can safely expose its
  /// private key bytes (local-key signers), keeping the CPU-bound pure-Dart
  /// secp256k1 work off the UI isolate. Remote signers (Amber, Keycast RPC,
  /// NIP-46) cannot cross a `SendPort`, so they fall back to the
  /// on-main-isolate [_giftWrapBuilder] — already async RPC/IPC, not a block.
  ///
  /// A thrown isolate error falls back to the main-isolate builder, mirroring
  /// the receive-side decrypt offload in DmRepository. A returned failed slot
  /// is deterministic local crypto and is not rebuilt. See #5391 and #8534.
  Future<Event?> _buildWrap({
    required Nostr nostr,
    required Event rumorEvent,
    required String receiverPublicKey,
    bool Function()? canContinue,
  }) async => (await _buildWrapWithProof(
    nostr: nostr,
    rumorEvent: rumorEvent,
    receiverPublicKey: receiverPublicKey,
    canContinue: canContinue,
  )).$1;

  /// [_buildWrap], also signing the notify request [notify] asks for with the
  /// wrap's ephemeral key inside the build. Returns `(wrap, request)`.
  ///
  /// With a proof asked for, the main-isolate build goes through
  /// [GiftWrapUtil.getGiftWrapEventWithCompanion] rather than the injected
  /// [GiftWrapBuilder], which has no way to hand back the proof.
  Future<(Event?, DmNotifyRequest?)> _buildWrapWithProof({
    required Nostr nostr,
    required Event rumorEvent,
    required String receiverPublicKey,
    bool Function()? canContinue,
    DmNotifySpec? notify,
    bool Function()? canNotify,
    Future<bool> Function()? mayRebuild,
  }) async {
    final signer = _signer;
    if (signer is IsolateDecryptSigner && signer.canDecryptInIsolate) {
      try {
        final hex = signer.withPrivateKeyHex((k) => k);
        final results = await _isolateGiftWrapBatchBuilder(
          BuildGiftWrapRequest(
            privateKeyHex: hex,
            rumorJson: rumorEvent.toJson(),
            receiverPublicKeys: [receiverPublicKey],
            recipientNotify: notify,
          ),
        );
        final result = results.single;
        if (result.isSuccess) {
          final wrap = Event.fromJson(result.giftWrap!);
          return (wrap, _requestFrom(wrap, result));
        }
        Log.warning(
          'Isolate gift-wrap build returned failure for rumor '
          '${rumorEvent.id}: ${result.error}; not rebuilding on the main '
          'isolate because it would repeat the same local crypto',
          category: LogCategory.system,
        );
        return (null, null);
      } on Object catch (e, stackTrace) {
        Log.error(
          'Isolate gift-wrap build threw for rumor ${rumorEvent.id}: $e',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
        // Fall through to the main-isolate builder below.
      }
      if (mayRebuild != null && !await mayRebuild()) return (null, null);
    }
    if (canContinue?.call() == false) return (null, null);
    if (notify == null) {
      final wrap = _giftWrapBuilder != null
          ? await _giftWrapBuilder(nostr, rumorEvent, receiverPublicKey)
          : await GiftWrapUtil.getGiftWrapEvent(
              nostr,
              rumorEvent,
              receiverPublicKey,
              canContinue: canContinue,
            );
      return (wrap, null);
    }
    final built = await GiftWrapUtil.getGiftWrapEventWithCompanion(
      nostr,
      rumorEvent,
      receiverPublicKey,
      canContinue: canContinue,
      companion: (wrap) => (canNotify?.call() ?? true)
          ? dmNotifyProofTemplate(giftWrap: wrap, spec: notify)
          : null,
    );
    if (built == null) return (null, null);
    final proof = built.companion;
    return (
      built.wrap,
      proof == null
          ? null
          : DmNotifyRequest.signed(
              wrap: built.wrap,
              proof: proof,
              body: dmNotifyBody(wrapId: built.wrap.id, ticket: notify.ticket),
            ),
    );
  }

  /// The notify request a build worker returned for [wrap], or `null`.
  static DmNotifyRequest? _requestFrom(Event wrap, BuiltGiftWrapResult result) {
    final proof = result.notifyProof;
    final body = result.notifyBody;
    if (proof == null || body == null) return null;
    return DmNotifyRequest.signed(
      wrap: wrap,
      proof: Event.fromJson(proof),
      body: body,
    );
  }

  /// Rumor kinds keycast's `nip17_wrap_batch` accepts. NIP-17 also blesses
  /// kind-7 reactions and wrapped kind-5 deletes, and this service sends both,
  /// but the server rejects them at request level ("Rumor kind must be 14 or
  /// 15"). Probing anyway would burn a round trip per reaction to learn the
  /// same answer every time.
  static const Set<int> _serverWrapBatchKinds = {
    EventKind.privateDirectMessage,
    EventKind.fileMessage,
  };

  /// Latched when the signer's backend turns out not to expose
  /// `nip17_wrap_batch`, so later sends in this session stop probing an absent
  /// verb. Set ONLY on an explicit "unsupported" answer — a transient error
  /// leaves it clear, because one blip is not evidence the verb is gone.
  bool _serverWrapBatchUnsupported = false;

  /// Builds the recipient and self-addressed gift wraps in a single isolate
  /// hop for local-key signers (one [compute] spawn covers both receivers,
  /// halving the spawn cost vs two separate [_buildWrap] calls), or — for a
  /// remote signer whose backend supports it — in a single `nip17_wrap_batch`
  /// round trip.
  ///
  /// Returns `(recipientWrap, selfWrap?)`. When no batch path applies — or a
  /// batch attempt is abandoned (it threw, returned the wrong slot count, or
  /// the server path declined) — only the recipient wrap is built here and
  /// `selfWrap` is `null`; [_publishSelfWrap] then builds the self-wrap
  /// lazily after the recipient publish confirms delivery (avoids an extra
  /// signing round-trip on publish failure).
  ///
  /// One case returns a `null` recipient wrap rather than rebuilding: the
  /// local-isolate batch reporting a failed *recipient* slot. That failure is
  /// deterministic local crypto, so the caller terminalises the send instead
  /// of spending a rebuild that would fail the same way. See the comment at
  /// that branch, and #8534.
  ///
  /// Security: `withPrivateKeyHex((k) => k)` copies the raw private-key hex
  /// out of its scoped callback so it can be serialised across the [compute]
  /// isolate boundary. This matches the receive-side pattern in
  /// `DmRepository._decryptRumor`. The key is already in the main-isolate
  /// heap; the threat model for this copy is identical to the attacker who
  /// can already read the heap. The isolate is short-lived and the key does
  /// not persist beyond the call.
  Future<(Event?, Event?, DmNotifyRequest?)> _buildBothWraps({
    required Nostr nostr,
    required Event rumorEvent,
    required String recipientPubkey,
    DmNotifySpec? notify,
    bool Function()? canNotify,
    Future<bool> Function()? mayRebuild,
    bool Function()? canContinue,
  }) async {
    final signer = _signer;
    if (signer is IsolateDecryptSigner && signer.canDecryptInIsolate) {
      try {
        final hex = signer.withPrivateKeyHex((k) => k);
        final results = await _isolateGiftWrapBatchBuilder(
          BuildGiftWrapRequest(
            privateKeyHex: hex,
            rumorJson: rumorEvent.toJson(),
            receiverPublicKeys: [recipientPubkey, _senderPublicKey],
            recipientNotify: notify,
          ),
        );
        if (results.length == 2) {
          final r = results[0];
          final s = results[1];
          if (!r.isSuccess) {
            // Local slot failures are deterministic: both builders derive the
            // same NIP-44 key from the same recipient pubkey, so rebuilding
            // repeats the failure. Server slot failures may be transient.
            Log.warning(
              'Batch gift-wrap: recipient slot failed (${r.error}); '
              'the send fails — rebuilding on the main isolate would run the '
              'same ECDH against the same recipient key and fail identically',
              category: LogCategory.system,
            );
          }
          if (!s.isSuccess) {
            Log.debug(
              'Batch gift-wrap: self-wrap slot failed (${s.error}); '
              '_publishSelfWrap will rebuild on the main isolate',
              category: LogCategory.system,
            );
          }
          final recipientWrap = r.isSuccess
              ? Event.fromJson(r.giftWrap!)
              : null;
          return (
            recipientWrap,
            s.isSuccess ? Event.fromJson(s.giftWrap!) : null,
            recipientWrap == null ? null : _requestFrom(recipientWrap, r),
          );
        }
        Log.debug(
          'Batch gift-wrap returned unexpected result count '
          '(${results.length}); falling back to main-isolate builder',
          category: LogCategory.system,
        );
      } on Object catch (e, stackTrace) {
        Log.error(
          'Batch gift-wrap build threw for rumor ${rumorEvent.id}: $e; '
          'falling back to main-isolate builder',
          category: LogCategory.system,
          error: e,
          stackTrace: stackTrace,
        );
      }
      if (mayRebuild != null && !await mayRebuild()) return (null, null, null);
    } else if (signer case final GiftWrapBatchWrapper wrapper
        when !_serverWrapBatchUnsupported &&
            _serverWrapBatchKinds.contains(rumorEvent.kind)) {
      // Remote signer whose backend builds NIP-59 wraps server-side: one round
      // trip returns both wraps, replacing the four (`nip44Encrypt` +
      // `signEvent`, per wrap) this path otherwise spends. See #7090.
      //
      // Deliberately in the `else` arm, never before the isolate check: when a
      // local-key signer's isolate hop is abandoned (it threw, or returned the
      // wrong slot count) it still falls through to [_buildWrap], which signs
      // in-process at zero round trips — reaching for the network there would
      // be a regression, not a speed-up. A failed recipient *slot* does not
      // reach here at all; it ends the send above (#8534).
      //
      // When [notify] asks for an alert, a backend that takes alert targets
      // signs the recipient wrap's notify proof before discarding that wrap's
      // ephemeral key. An older one answers `invalid_recipient`: Keycast's
      // signer asks again with the plain pubkey and sends no targets for the
      // rest of the session, and the wrap goes out with no alert.
      final wraps = await _buildBothWrapsOnServer(
        wrapper: wrapper,
        rumorEvent: rumorEvent,
        recipientPubkey: recipientPubkey,
        notify: notify,
      );
      if (wraps != null) return wraps;
      if (mayRebuild != null && !await mayRebuild()) return (null, null, null);
    }
    // No batch path applied, or one was abandoned before producing slots:
    // build only the recipient wrap. The self-wrap is built lazily by
    // _publishSelfWrap after the recipient publish confirms delivery — avoids
    // an extra signing round-trip for remote signers when the publish fails.
    if (canContinue?.call() == false) return (null, null, null);
    final (wrap, request) = await _buildWrapWithProof(
      nostr: nostr,
      rumorEvent: rumorEvent,
      receiverPublicKey: recipientPubkey,
      canContinue: canContinue,
      canNotify: canNotify,
      mayRebuild: mayRebuild,
      notify: (canNotify?.call() ?? true) ? notify : null,
    );
    return (wrap, null, request);
  }

  /// One `nip17_wrap_batch` round trip building the recipient wrap and the
  /// NIP-17 self copy from the same rumor.
  ///
  /// Returns `null` when the caller must fall back to the per-wrap path:
  /// the backend does not expose the verb (latched so later sends skip the
  /// probe), the call failed transiently, the response was misshapen, or the
  /// recipient's own slot failed. A self-slot failure is NOT a fallback — the
  /// recipient wrap is still good, and `_publishSelfWrap` rebuilds the self
  /// copy exactly as it does for a signer with no batch support at all.
  ///
  /// With [notify], the backend is asked to sign the recipient wrap's notify
  /// proof with that wrap's ephemeral key. The proof is taken only when
  /// [DmNotifyRequest.fromBackendProof] accepts it; a missing or wrong proof
  /// costs the alert, never the wrap.
  Future<(Event?, Event?, DmNotifyRequest?)?> _buildBothWrapsOnServer({
    required GiftWrapBatchWrapper wrapper,
    required Event rumorEvent,
    required String recipientPubkey,
    DmNotifySpec? notify,
  }) async {
    final List<GiftWrapSlot>? slots;
    try {
      slots = await wrapper.nip17WrapBatch(
        rumorEvent.toJson(),
        [recipientPubkey, _senderPublicKey],
        notify: {
          if (notify != null)
            recipientPubkey: GiftWrapNotifyTarget(
              url: notify.url,
              ticket: notify.ticket,
            ),
        },
      );
    } on Object catch (e) {
      // Transient: a 5xx, an expired token, a timeout, or an ambiguous
      // policy refusal (#7337). Fall back for THIS send without latching —
      // the fallback's own nip44Encrypt re-hits a policy refusal and
      // sendRumor classifies it as a hard failure, and a blip must not
      // cost the rest of the session its fast path.
      Log.warning(
        'Server gift-wrap batch failed for rumor ${rumorEvent.id}: '
        '${e.runtimeType}; '
        'falling back to the per-wrap signing path',
        category: LogCategory.system,
      );
      return null;
    }

    if (slots == null) {
      // Older backend without the verb: stop probing it this session.
      _serverWrapBatchUnsupported = true;
      return null;
    }
    if (slots.length != 2) {
      Log.warning(
        'Server gift-wrap batch returned ${slots.length} slots for 2 '
        'recipients; falling back to the per-wrap signing path',
        category: LogCategory.system,
      );
      return null;
    }

    final recipientSlot = slots[0];
    final selfSlot = slots[1];
    if (!recipientSlot.isSuccess) {
      Log.warning(
        'Server gift-wrap batch: recipient slot failed '
        '(${_safeServerWrapError(recipientSlot)}); '
        'falling back to the per-wrap signing path',
        category: LogCategory.system,
      );
      return null;
    }
    if (!selfSlot.isSuccess) {
      Log.debug(
        'Server gift-wrap batch: self-wrap slot failed '
        '(${_safeServerWrapError(selfSlot)}); '
        '_publishSelfWrap will rebuild it',
        category: LogCategory.system,
      );
    }

    final recipientWrap = _serverWrapFromSlot(
      slot: recipientSlot,
      expectedRecipientPubkey: recipientPubkey,
      slotName: 'recipient',
    );
    if (recipientWrap == null) return null;

    final Event? selfWrap;
    if (selfSlot.isSuccess) {
      selfWrap = _serverWrapFromSlot(
        slot: selfSlot,
        expectedRecipientPubkey: _senderPublicKey,
        slotName: 'self',
      );
    } else {
      selfWrap = null;
    }
    final request = notify == null
        ? null
        : DmNotifyRequest.fromBackendProof(
            wrap: recipientWrap,
            proof: recipientSlot.notifyProof,
            spec: notify,
          );
    if (notify != null && request == null) {
      Log.debug(
        'Server-built recipient wrap came back without a usable alert '
        'proof; it is sent without an alert',
        category: LogCategory.system,
      );
    }
    return (recipientWrap, selfWrap, request);
  }

  /// Server errors can quote a ticket from the request. Log known codes only:
  /// Keycast's fixed per-recipient codes, and `invalid_slot`, which
  /// keycast_flutter reports for a slot it cannot parse.
  static String _safeServerWrapError(GiftWrapSlot slot) => switch (slot.error) {
    final code?
        when const {
          'invalid_recipient',
          'permission_denied',
          'encrypt_failed',
          'sign_failed',
          'wrap_failed',
          'authorization_invalid',
          'internal',
          'invalid_slot',
        }.contains(code) =>
      code,
    _ => 'unknown_error',
  };

  Event? _serverWrapFromSlot({
    required GiftWrapSlot slot,
    required String expectedRecipientPubkey,
    required String slotName,
  }) {
    try {
      final event = Event.fromJson(slot.giftWrap!);
      final addressedToExpectedRecipient = event.tags.any(
        (tag) =>
            tag.length >= 2 &&
            tag[0] == 'p' &&
            tag[1] == expectedRecipientPubkey,
      );
      if (event.kind == EventKind.giftWrap &&
          addressedToExpectedRecipient &&
          verifyGiftWrapPart(event)) {
        return event;
      }
      Log.warning(
        'Server gift-wrap batch returned an invalid $slotName wrap; '
        'falling back to the per-wrap signing path',
        category: LogCategory.system,
      );
      return null;
    } on Object catch (e) {
      // A slot that parsed as JSON but is not a usable event. Never publish a
      // half-understood wrap; take the path that builds one we control.
      Log.warning(
        'Server gift-wrap batch returned an unusable $slotName event: '
        '${e.runtimeType}; '
        'falling back to the per-wrap signing path',
        category: LogCategory.system,
      );
      return null;
    }
  }

  /// Build the unsigned NIP-17 rumor event for a 1:1 send.
  ///
  /// Pure construction — does not touch relays or the signer. Exposed
  /// separately from [sendRumor] so the repository can persist the
  /// rumor (or its serialized JSON) into the durable outgoing-DM queue
  /// **before** publishing, keyed by the rumor's id. Without this split
  /// a publish that succeeds with the recipient relay but the app
  /// crashes before [sendPrivateMessage] returns leaves no local
  /// trace of the in-flight send.
  ///
  /// Parameters:
  /// - [recipientPubkey]: Recipient's public key (hex format)
  /// - [content]: Message content (text for kind 14, file URL for kind 15)
  /// - [eventKind]: The rumor event kind (14 = text, 15 = file)
  /// - [additionalTags]: Optional tags to include in the rumor event
  /// - [createdAt]: Optional canonical event timestamp
  Event buildRumor({
    required String recipientPubkey,
    required String content,
    int eventKind = EventKind.privateDirectMessage,
    List<List<String>> additionalTags = const [],
    int? createdAt,
  }) {
    final rumorTags = <List<String>>[
      ['p', recipientPubkey],
      ...additionalTags,
    ];

    return Event(
      _senderPublicKey,
      eventKind,
      rumorTags,
      content,
      createdAt: createdAt,
    );
  }

  /// Build the ONE unsigned NIP-17 rumor a group send wraps for every
  /// recipient.
  ///
  /// **Invariant: one byte-identical rumor per group send.** NIP-59 states it
  /// outright — "If a `rumor` is intended for more than one party […] a single
  /// `rumor` may be wrapped and addressed for each recipient individually"
  /// (`59.md:108`) — and NIP-17 assumes it: "The set of `pubkey` + `p` tags
  /// defines a chat room" (`17.md:17`), a set, unordered.
  ///
  /// [buildRumor] prepends `['p', recipientPubkey]`, so calling it once per
  /// recipient produced N rumors carrying the same p-tag SET rotated into a
  /// different ORDER. A NIP-01 id hashes the tags *array*, so the rotation
  /// alone forked the id — and a retraction, which can name only one, then
  /// reached only one participant (#8188).
  ///
  /// Recipients are sorted so the id does not depend on the caller's argument
  /// order. The receiving recipient is included, as `17.md:118-132` shows;
  /// the sender is not (matching Amethyst — the convention is split across
  /// clients and both are tolerated, since every client keys a room on the
  /// participant set).
  ///
  /// Callers must not vary any tag element per recipient. A per-recipient
  /// relay hint inside a `p` tag would re-fork the id even with canonical
  /// ordering; NIP-17 puts hints on the gift wrap's own `p` tag instead.
  Event buildGroupRumor({
    required List<String> recipientPubkeys,
    required String content,
    int eventKind = EventKind.privateDirectMessage,
    List<List<String>> additionalTags = const [],
    int? createdAt,
  }) {
    final ordered = [...recipientPubkeys]..sort();
    return Event(
      _senderPublicKey,
      eventKind,
      <List<String>>[
        for (final pubkey in ordered) ['p', pubkey],
        ...additionalTags,
      ],
      content,
      createdAt: createdAt,
    );
  }

  /// Build the unsigned NIP-09 kind-5 rumor that retracts [targetEventId], a
  /// rumor of [targetKind] this account sent. NIP-17 lets a client send it
  /// gift-wrapped to the recipient as part of the conversation (`17.md:87`);
  /// Divine wraps it to every member.
  ///
  /// It carries the deleted event and its kind (`09.md:9`) and no `p` tag:
  /// NIP-09 asks for none, and naming one member would make the rumor read,
  /// by its `pubkey` + `p` tags, as the one-to-one of the sender and that
  /// member rather than the room it was sent to (#9774).
  Event buildDeletionRumor({
    required String targetEventId,
    required int targetKind,
  }) {
    return Event(
      _senderPublicKey,
      EventKind.eventDeletion,
      <List<String>>[
        ['e', targetEventId],
        ['k', '$targetKind'],
      ],
      '',
    );
  }

  /// OK-confirmation window for the recipient wrap when [sendRumor] runs
  /// with `awaitRecipientOk: true` (reaction sends and message sends). Kept
  /// well under the caller's outer publish cap so the confirmation resolves
  /// with headroom for the subsequent self-wrap before that timeout fires.
  /// With no relay connected and none named, the reconnect in front of the
  /// send is spent from it too (#8451).
  static const Duration _recipientOkConfirmTimeout =
      DmSendBudget.recipientOkConfirm;

  /// Refusal categories a later attempt with the same wrap can get past
  /// (#8441), as [relayRefusalCategoryForDiagnostics] names them.
  static const _retryableRefusalCategories = {
    'rate-limited',
    'error',
    'auth-required',
  };

  /// How long the own copy and the read marker wait for a relay's `OK`,
  /// reconnect included. Bounded so a stalled socket cannot hang the send's
  /// tail past the caller's outer cap and misclassify a recipient-confirmed
  /// send as retryable-pending; the read marker has no outer cap and shares
  /// the bound so a silent relay cannot hold its flush either.
  static const Duration _selfWrapPublishTimeout = DmSendBudget.selfWrapPublish;

  /// The last read-marker wrap no relay accepted, keyed by what it carries.
  /// A retry of the same marker sends this signed event again, so a relay
  /// that stored it but lost its `OK` gets a duplicate id, not a second wrap,
  /// and the signer is not asked again (#11979).
  ({String key, Event wrap})? _unconfirmedMarker;

  /// Runs [onRecipientAccepted]; a callback that throws must not fail a send
  /// the recipient already has.
  void _notifyRecipientAccepted(void Function()? onRecipientAccepted) {
    if (onRecipientAccepted == null) return;
    try {
      onRecipientAccepted();
    } on Object catch (e) {
      Log.warning(
        'Recipient-accepted callback failed (${e.runtimeType})',
        category: LogCategory.system,
      );
    }
  }

  /// Wrap and publish a pre-built [rumorEvent] to the recipient and to
  /// ourselves (self-addressed gift wrap for cross-device recovery), unless
  /// [onSelfWrapDue] takes the self-addressed wrap over.
  ///
  /// When [awaitRecipientOk] is `true`, the recipient wrap publish requires
  /// an NIP-20 `OK true` from one of [targetRelays] (any relay when none are
  /// given) before it counts as landed, instead of the default
  /// frame-accept. A bare frame-accept is a false positive on a flaky
  /// single relay — it reports success even though the relay never stored the
  /// event — so both reaction and message sends opt in to confirmation and
  /// lean on their durable retry queues to re-drive a soft, unconfirmed
  /// outcome. The default (`false`) frame-accept path is retained for callers
  /// with no confirmation need.
  ///
  /// Self-wrap failure is intentionally non-fatal — the message has
  /// already been delivered to the recipient at that point, and
  /// blocking the success result on the self-wrap would cause the
  /// repository to mark a successfully-delivered message as failed and
  /// retry the recipient publish, double-delivering. A future revision
  /// (PR #3910) will surface the self-wrap outcome separately so the
  /// repository can mark each wrap status independently.
  ///
  /// [targetRelays] routes the RECIPIENT's wrap; [selfWrapTargetRelays] routes
  /// the sender's own copy, and the two are deliberately separate because they
  /// address different people. `null` on either keeps that wrap on the default
  /// pool. The self-copy's destination is the sender's own kind-10050 DM inbox
  /// unioned with the pool — a bare pool publish never reached the inbox relays
  /// the sender advertises to everyone else, so their own replies were missing
  /// from any client reading that inbox (#7328). `DmRepository` resolves the
  /// union; see `DmRepository._selfWrapTargetRelays`.
  ///
  /// [selfWrapOnSoftUnconfirmed] controls whether the self-addressed wrap is
  /// still published when the recipient publish ends soft-unconfirmed (frame
  /// written with no OK, or an OK only from a relay outside [targetRelays]).
  /// Reactions keep the default `true` — a lost OK may mean
  /// the recipient already has the reaction, and their retry service owns
  /// the follow-up (#5977). Durable message sends pass `false`: their queue
  /// re-drives the FULL send until the recipient wrap confirms (publishing
  /// both wraps on success), so a soft self-wrap buys no durability — but if
  /// it lands, its round-trip through the receive pipeline persists the
  /// message as a plain sent row, seeding a sent-looking bubble for a
  /// message the recipient may never have received (#6046). Non-queued callers
  /// that also pass `false` are choosing a hard no-self-wrap confirmation
  /// contract: soft-unconfirmed recipient publishes return retryable failure
  /// and the caller owns any fallback behavior.
  ///
  /// [recipientWrapBuildTimeout] bounds the recipient-wrap build, defaulting to
  /// [DmBatchSendBudget.recipientWrapBuild] for callers whose durable retry
  /// queue
  /// can keep a pre-publish timeout pending and re-drive it. Passing `null`
  /// leaves recipient-wrap construction uncapped; only callers with no outer
  /// cap and no retry row should do that, because a slow human-gated signer
  /// approval is otherwise indistinguishable from a hung signer.
  ///
  /// [onSelfWrapDue] moves the self-addressed wrap to the caller. When set,
  /// nothing is published to the sender: at the point the self-wrap would
  /// have been published, the callback receives the copy built alongside the
  /// recipient wrap (`null` when the signer did not build one there) and the
  /// result reports `selfWrapPublished: false`. A caller that sends one rumor
  /// to several recipients uses it to publish the sender's copy once rather
  /// than once per recipient, through [publishSelfWrap] (#8446); a message
  /// send uses it to drop the copy on an attempt it will hold rather than
  /// count as delivered (#10012). It must not throw.
  ///
  /// [selfWrapBuildTimeout] bounds the self-wrap build, defaulting to the
  /// tight [DmSendBudget.selfWrapBuild] for callers that protect the full
  /// publish with an outer cap. Durable message sends use
  /// `DmRepository._sendRumorWithTimeout`; reactions keep their existing 15s
  /// `_publishTimeout`, which can fire before these internal build bounds.
  ///
  /// Passing `null` leaves self-wrap construction uncapped, the same null
  /// semantics [recipientWrapBuildTimeout] carries. Only callers with no outer
  /// cap and no durable row should do that. A self-wrap build timeout is
  /// reported as `selfWrapPublished: false`, and the arm that is supposed to
  /// finish it out of band — `DmRepository.recoverSelfWrap` — requires an
  /// `outgoing_dms` row that those callers never create, so any bound there
  /// costs the sender their cross-device copy permanently and silently.
  /// [sendPrivateMessage] is that caller, reached by
  /// `DmRepository.sendFileMessage` and the bug-report send.
  ///
  /// [recipientWrap] is the recipient gift wrap an earlier attempt wrote to a
  /// relay without hearing its `OK`. A relay may have stored it, so when it is
  /// addressed to [recipientPubkey] it is sent again instead of a new wrap,
  /// and a relay that holds it confirms it rather than storing a second copy
  /// (#8441). Anything else is ignored and a new wrap is built. An attempt
  /// that a relay left unanswered, with no relay refusing the wrap for good,
  /// reports its wrap in `NIP17SendFailure.unconfirmedRecipientWrap`.
  ///
  /// [recipientNotify] asks for a notify request for the recipient wrap: its
  /// exact body and a proof signed at build time with that wrap's ephemeral
  /// key, which never leaves the build. A signer backend that builds the
  /// wrap signs that proof itself, where the key stays; one that returns
  /// none, or a proof that is not exactly that one, gets no request.
  /// [recipientWrapNotifyRequest] is the
  /// request kept with [recipientWrap], used as it is only when that wrap is
  /// sent again. Only a message or file rumor to someone other than the
  /// sender gets one.
  ///
  /// [sessionRefusal] checks the originating account after asynchronous
  /// preflight and wrap building, before signing or publishing can proceed.
  ///
  /// [onRecipientAccepted] runs once, as soon as a relay on the intended
  /// route answers the recipient wrap `OK true` and [sessionRefusal] still
  /// passes, before the sender's own copy is published or handed to
  /// [onSelfWrapDue]. A caller that must act on the recipient's acceptance
  /// without waiting for that copy uses it. It never runs for a rejection,
  /// a send that reached no relay, or an unconfirmed one. It applies only
  /// with [awaitRecipientOk]: the frame-accept path has no relay answer to
  /// report. It must be quick; one that throws is logged by its error type
  /// and the send carries on.
  ///
  /// When the recipient wrap has a request, [onRecipientNotify] receives it
  /// just before the wrap is published, with whether [notifyRelayUrl]
  /// answers `OK true` for it within [dmNotifyAckWindow]. That watch runs on
  /// its own clock, so it can still see an `OK` after this send settled; it
  /// ends false at once when the publish does not target [notifyRelayUrl].
  @useResult
  Future<NIP17SendResult> sendRumor({
    required Event rumorEvent,
    required String recipientPubkey,
    List<String>? targetRelays,
    List<String>? selfWrapTargetRelays,
    bool awaitRecipientOk = false,
    bool selfWrapOnSoftUnconfirmed = true,
    Duration? recipientWrapBuildTimeout = DmBatchSendBudget.recipientWrapBuild,
    Duration? selfWrapBuildTimeout = DmSendBudget.selfWrapBuild,
    void Function(Event? prebuiltSelfWrap)? onSelfWrapDue,
    Event? recipientWrap,
    FutureOr<NIP17SendResult?> Function()? publishRefusal,
    NIP17SendResult? Function()? sessionRefusal,
    NIP17SendResult? Function()? grantRefusal,
    void Function()? onRecipientAccepted,
    bool Function()? canNotify,
    DmNotifySpec? recipientNotify,
    DmNotifyRequest? recipientWrapNotifyRequest,
    String? notifyRelayUrl,
    void Function(DmNotifyRequest request, Future<bool> divineAck)?
    onRecipientNotify,
  }) async {
    // Alerts are for messages and files to someone else: never reactions,
    // deletions, ticket handoffs or the sender's own copy.
    bool mayNotify() =>
        (canNotify?.call() ?? true) &&
        dmNotifyAppliesToKind(rumorEvent.kind) &&
        recipientPubkey != _senderPublicKey;
    NIP17SendResult? beforeDispatch() =>
        sessionRefusal?.call() ?? grantRefusal?.call();
    final canContinue = sessionRefusal == null && grantRefusal == null
        ? null
        : () => beforeDispatch() == null;
    final ownCopyCurrent = sessionRefusal == null
        ? null
        : () => sessionRefusal() == null;
    final recipientWrapBound = recipientWrapBuildTimeout;
    final selfWrapBound = selfWrapBuildTimeout;
    try {
      // Send gate (#176) and offline fail-fast: see [preSendRefusal].
      final refusal = await preSendRefusal(recipientPubkey);
      if (beforeDispatch() case final ended?) return ended;
      if (refusal != null) return refusal;

      Log.info(
        'Sending NIP-17 encrypted message to recipient',
        category: LogCategory.system,
      );

      // Create a minimal Nostr instance for GiftWrapUtil.
      // Uses the injected signer (works with local or remote signing). The
      // signer stays the source of truth for the seal pubkey (it MUST match
      // the signing key, NIP-59). Every signer the app injects answers this
      // from a field — the send path receives a `NostrIdentity`, and NIP-46's
      // returns `info.userPubkey`. `KeycastRpc.getPublicKey` IS an uncached
      // RPC, but it sits behind that identity rather than on this path.
      final nostr = Nostr(
        _signer,
        [], // Empty filters - not using for subscriptions
        _dummyRelayGenerator, // Dummy relay generator - not using relays
      );
      // Bounded: every signer the app injects answers getPublicKey from a
      // field (the send path receives a NostrIdentity), so this cannot fail a
      // refresh a shipped signer would have completed. It ran inside the
      // publish backstop with no bound of its own (#7091).
      try {
        await nostr.refreshPublicKey().timeout(
          DmSendBudget.signerPubkeyRefresh,
        );
      } on TimeoutException {
        Log.warning(
          'Signer pubkey refresh exceeded '
          '${DmSendBudget.signerPubkeyRefresh.inSeconds}s',
          category: LogCategory.system,
        );
        return const NIP17SendResult.failure(
          'Signer did not answer in time',
          retryablePending: true,
        );
      }

      if (beforeDispatch() case final ended?) return ended;
      if (grantRefusal != null) {
        final policy = await _policyRefusal(recipientPubkey);
        if (beforeDispatch() case final ended?) return ended;
        if (policy != null) return policy;
      }
      Log.debug(
        'Wrapping kind ${rumorEvent.kind} rumor event',
        category: LogCategory.system,
      );

      // Build recipient and self-addressed gift wraps. For local-key signers
      // both are built in one isolate hop (half the spawn cost vs two separate
      // calls); for remote signers the self-wrap is deferred to
      // _publishSelfWrap after the recipient publish confirms delivery.
      // Bounded: the wrap build is 2 remote signer round trips, and no signer
      // interface exposes a per-call timeout — the transport's own bound is
      // whatever that signer chose. Keycast is 20s/op; Amber's NIP-55 intent
      // path for `nip44Encrypt` and `signEvent` is human-gated and unbounded; a
      // bunker can be unbounded too. Without a bound here the chain can outrun
      // the caller's publish backstop, which then fires AFTER the recipient
      // publish has already landed and misclassifies a delivered message
      // (#6586). Timing out before any publish leaves nothing delivered, so the
      // durable queue can safely keep it retryable.
      NIP17SendResult? fallbackRefusal;
      Future<bool> mayRebuild() async {
        fallbackRefusal = await _policyRefusal(recipientPubkey);
        return fallbackRefusal == null && beforeDispatch() == null;
      }

      var recipientWrapBuildTimedOut = false;
      Future<(Event?, Event?, DmNotifyRequest?)> buildWraps() {
        final build = _buildBothWraps(
          mayRebuild: grantRefusal == null ? null : mayRebuild,
          canNotify: canNotify,
          canContinue: canContinue,
          nostr: nostr,
          rumorEvent: rumorEvent,
          recipientPubkey: recipientPubkey,
          notify:
              mayNotify() &&
                  recipientNotify != null &&
                  recipientNotify.recipientPubkey == recipientPubkey
              ? recipientNotify
              : null,
        );
        if (recipientWrapBound == null) return build;
        return build.timeout(
          recipientWrapBound,
          onTimeout: () {
            recipientWrapBuildTimedOut = true;
            return (null, null, null);
          },
        );
      }

      // A wrap an earlier attempt left unconfirmed may already be stored on a
      // relay, so it is sent again as is; the self-wrap is then built when the
      // recipient wrap confirms (#8441).
      final reusableWrap = _reusableRecipientWrap(
        recipientWrap,
        recipientPubkey,
      );
      final wraps = reusableWrap != null
          ? (
              reusableWrap,
              null,
              mayNotify() &&
                      (recipientWrapNotifyRequest?.belongsTo(reusableWrap) ??
                          false)
                  ? recipientWrapNotifyRequest
                  : null,
            )
          : await buildWraps();
      if (beforeDispatch() case final ended?) return ended;
      if (fallbackRefusal case final refused?) return refused;
      final (giftWrapEvent, prebuiltSelfWrap, notifyRequest) = wraps;

      if (giftWrapEvent == null) {
        return NIP17SendResult.failure(
          recipientWrapBuildTimedOut
              ? 'Recipient gift wrap build timed out after '
                    '${recipientWrapBound!.inSeconds}s'
              : 'Failed to create gift wrap event',
          retryablePending: recipientWrapBuildTimedOut,
        );
      }

      Log.debug(
        reusableWrap != null
            ? 'Sending recipient gift wrap ${giftWrapEvent.id} again'
            : 'Created recipient gift wrap with ephemeral key: '
                  '${pubkeyForLogs(giftWrapEvent.pubkey)}',
        category: LogCategory.system,
      );

      // A local block or account change can arrive while the signer is busy.
      final policyCheck = publishRefusal?.call();
      final refused = policyCheck is Future<NIP17SendResult?>
          ? await policyCheck
          : policyCheck;
      if (beforeDispatch() case final ended?) return ended;
      if (refused != null) return refused;
      if (grantRefusal != null) {
        final policy = await _policyRefusal(recipientPubkey);
        if (beforeDispatch() case final ended?) return ended;
        if (policy != null) return policy;
      }

      if (notifyRequest != null && onRecipientNotify != null && mayNotify()) {
        onRecipientNotify(
          notifyRequest,
          _watchNotifyRelay(
            wrapId: giftWrapEvent.id,
            notifyRelayUrl: notifyRelayUrl,
            targetRelays: targetRelays,
          ),
        );
        if (beforeDispatch() case final ended?) return ended;
      }

      // Publish the recipient's gift wrap. Route it to the recipient's
      // NIP-17 kind-10050 DM inbox relays when known (so non-diVine users
      // who only read their own inbox relays actually receive it); fall
      // back to the default pool otherwise. The transport retains the check
      // with the frame through socket setup and any later resend.
      if (awaitRecipientOk) {
        // OK-confirm path (reactions): require the relay's NIP-20 OK before
        // reporting delivery, but keep this device's own durability
        // independent of it.
        final outcome = await _nostrService.publishEventAwaitOk(
          giftWrapEvent,
          targetRelays: targetRelays?.isNotEmpty == true ? targetRelays : null,
          timeout: _recipientOkConfirmTimeout,
          canPublish: canContinue,
        );

        if (sessionRefusal?.call() case final ended?) return ended;
        // Classify the outcome BEFORE deciding on the self-wrap. Only an OK on
        // the intended route is delivery: a filtered explicit target falls
        // back to the client's pool. Otherwise:
        //  * explicit OK-false → hard rejection: the recipient definitely did
        //    not get it.
        //  * nothing reached any relay (offline) → the send definitively did
        //    not happen.
        //  * anything else (no OK within the window, or an OK only from a relay
        //    outside the intended route) → inconclusive soft-unconfirmed.
        final intended = targetRelays
            ?.map((url) => normalizeRelayUrl(url) ?? url)
            .toSet();
        final recipientAccepted = outcome.acceptedBy.any(
          (url) =>
              intended == null ||
              intended.isEmpty ||
              intended.contains(normalizeRelayUrl(url) ?? url),
        );
        if (recipientAccepted) {
          _notifyRecipientAccepted(onRecipientAccepted);
        } else if (grantRefusal?.call() case final refused?) {
          return refused;
        }
        final rejected = outcome.rejectedBy.isNotEmpty;
        final reachedNoRelay =
            outcome.acceptedBy.isEmpty &&
            outcome.rejectedBy.isEmpty &&
            outcome.noResponseFrom.isEmpty;
        final softUnconfirmed = !rejected && !reachedNoRelay;

        // Kind-aware noun for logs and error strings: this path serves both
        // reaction (kind 7) and message (kind 14/15) sends, and a log that
        // says "reaction" for a text message misdirects field debugging.
        // A wrapped kind-5 is a DELETION of something, and which noun it takes
        // depends on what it deletes — a reaction removal and a message
        // delete-for-everyone both arrive here as kind 5. NIP-09's `k` tag
        // names the deleted kind, and [buildDeletionRumor] sets it for both
        // (7 for a reaction removal, the row's message kind for a delete for
        // everyone), so read it rather than guessing. Without this a reaction
        // removal logs as "message" and sends field debugging to the wrong
        // send path.
        final deletesReaction =
            rumorEvent.kind == EventKind.eventDeletion &&
            rumorEvent.tags.any(
              (tag) =>
                  tag.length >= 2 &&
                  tag[0] == 'k' &&
                  tag[1] == '${EventKind.reaction}',
            );
        final isReaction =
            rumorEvent.kind == EventKind.reaction || deletesReaction;
        final rumorNoun = isReaction ? 'reaction' : 'message';
        final rumorNounCapitalized = isReaction ? 'Reaction' : 'Message';

        // Publish the self-addressed wrap ONLY when the recipient confirmed
        // OR the send is soft-unconfirmed AND the caller opted in
        // ([selfWrapOnSoftUnconfirmed] — reactions only; see the doc above
        // for why message sends opt out). On a hard rejection or an offline
        // no-relay-reached the recipient definitely did not get it, so a
        // self-wrap would surface a phantom rumor on the sender's other
        // devices / reinstall (ingested via persistIncoming as a plain
        // `received` row with no retry metadata). The self-wrap is p-tagged
        // to the sender only, so publishing it on a soft-unconfirmed send
        // never double-delivers to the counterparty.
        // When the gate is false the self-wrap publish is never started, so it
        // is skipped entirely on rejected / reachedNoRelay.
        final ownCopy =
            (recipientAccepted ||
                (softUnconfirmed && selfWrapOnSoftUnconfirmed))
            ? await _publishSelfWrapUnlessDeferred(
                canContinue: ownCopyCurrent,
                nostr: nostr,
                rumorEvent: rumorEvent,
                wrapBuildTimeout: selfWrapBound,
                prebuiltSelfWrap: prebuiltSelfWrap,
                targetRelays: selfWrapTargetRelays,
                onSelfWrapDue: onSelfWrapDue,
              )
            : (published: false, unconfirmed: null);
        final selfWrapPublished = ownCopy.published;

        if (recipientAccepted) {
          Log.info(
            'Successfully published NIP-17 $rumorNoun '
            '(selfWrapPublished=$selfWrapPublished)',
            category: LogCategory.system,
          );
          return NIP17SendResult.success(
            rumorEventId: rumorEvent.id,
            messageEventId: giftWrapEvent.id,
            recipientPubkey: recipientPubkey,
            selfWrapPublished: selfWrapPublished,
            unconfirmedSelfWrap: ownCopy.unconfirmed,
          );
        }

        // Not confirmed. The caller's chip + retry follow from the sub-case:
        //  * rejected → mark failed (terminal-ish; failed rows skip the sweep's
        //    in-flight min-age guard so they re-drive immediately).
        //  * reachedNoRelay (no relay took it) → mark failed so the sweep
        //    re-drives it as soon as a relay connects.
        //  * softUnconfirmed → keep a dim, sweep-retryable 'pending' chip
        //    (a lost OK is not proof of loss).
        final String errorMsg;
        if (rejected) {
          errorMsg =
              '$rumorNounCapitalized rejected by relay: ${outcome.summary}';
        } else if (reachedNoRelay) {
          errorMsg = '$rumorNounCapitalized not sent: no relay reached';
        } else {
          errorMsg =
              '$rumorNounCapitalized recipient OK unconfirmed: '
              '${outcome.summary}';
        }
        Log.warning(
          'NIP-17 $rumorNoun recipient publish unconfirmed '
          '(rumor=${rumorEvent.id}, '
          'recipient=${pubkeyForLogs(recipientPubkey)}, '
          '${outcome.summary}); selfWrapPublished=$selfWrapPublished',
          category: LogCategory.system,
        );
        final recipientWrapRefused = outcome.rejectedBy.values.any(
          (reason) => !_retryableRefusalCategories.contains(
            relayRefusalCategoryForDiagnostics(reason),
          ),
        );
        return NIP17SendResult.failure(
          errorMsg,
          retryablePending: softUnconfirmed,
          // A relay that never answered may hold the wrap, also beside a
          // refusal a retry can get past (#8441).
          unconfirmedRecipientWrap:
              outcome.noResponseFrom.isNotEmpty && !recipientWrapRefused
              ? giftWrapEvent
              : null,
          recipientWrapRefused: recipientWrapRefused,
          // Retry sweeps leave an attempt that reached no relay uncounted, as
          // an outage on our side. Inbox relays the recipient names that
          // cannot be reached while our own relays are connected are not
          // that: the attempt counts, or it would be resent forever (#8516).
          reachedNoRelay:
              reachedNoRelay &&
              (targetRelays == null ||
                  targetRelays.isEmpty ||
                  _nostrService.connectedRelayCount == 0),
        );
      }

      // Frame-accept path (messages): a WebSocket-accepted frame counts as
      // sent, and the self-wrap runs only after the recipient publish lands.
      final sentEvent = await _nostrService.publishEvent(
        giftWrapEvent,
        targetRelays: targetRelays?.isNotEmpty == true ? targetRelays : null,
        canPublish: canContinue,
      );

      if (sessionRefusal?.call() case final ended?) return ended;
      if (sentEvent is! PublishSuccess) {
        if (grantRefusal?.call() case final refused?) return refused;
        const errorMsg = 'Message publish failed to relays';
        Log.error(
          '$errorMsg (rumor=${rumorEvent.id}, '
          'recipient=${pubkeyForLogs(recipientPubkey)})',
          category: LogCategory.system,
        );
        return const NIP17SendResult.failure(errorMsg);
      }

      // NIP-17: publish a self-addressed gift wrap so our own sent
      // messages are recoverable from relays after reinstall or data
      // loss. The recipient already received the message at this
      // point, so a self-wrap failure must never bubble up — the
      // helper catches everything and reports the per-wrap status
      // separately. Re-publishing the recipient wrap would
      // double-deliver, so the recovery path uses [publishSelfWrap]
      // to retry only the missing self-wrap.
      final ownCopy = await _publishSelfWrapUnlessDeferred(
        canContinue: ownCopyCurrent,
        nostr: nostr,
        rumorEvent: rumorEvent,
        wrapBuildTimeout: selfWrapBound,
        prebuiltSelfWrap: prebuiltSelfWrap,
        targetRelays: selfWrapTargetRelays,
        onSelfWrapDue: onSelfWrapDue,
      );

      Log.info(
        'Successfully published NIP-17 message '
        '(selfWrapPublished=${ownCopy.published})',
        category: LogCategory.system,
      );
      return NIP17SendResult.success(
        rumorEventId: rumorEvent.id,
        messageEventId: giftWrapEvent.id,
        recipientPubkey: recipientPubkey,
        selfWrapPublished: ownCopy.published,
        unconfirmedSelfWrap: ownCopy.unconfirmed,
      );
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to send NIP-17 message '
        '(rumor=${rumorEvent.id}, '
        'recipient=${pubkeyForLogs(recipientPubkey)}): $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      if (e.toString().contains(_keycastPolicyDenialMarker)) {
        // A bare marker match cannot tell a genuine recipient block from the
        // signer's own authorization being under-scoped (#7337) — Keycast
        // returns this identical body for both. Classify as a hard failure
        // rather than `blocked`: the row survives as a red "not delivered"
        // bubble instead of being deleted on a false-positive match. Not
        // `retryablePending` either — that would keep the bubble looking
        // in-flight for a refusal that never clears on its own. The retry
        // sweep still re-drives a hard-failed row up to its maxRetries
        // budget; a genuine policy refusal re-fails each time and the bubble
        // then stays for the user to retry or delete, which is the honest
        // outcome given the client cannot distinguish the cause. The one
        // place Divine actually knows the recipient is disallowed is the
        // `DmSendPolicy` pre-gate above, which still returns `blocked`.
        return NIP17SendResult.failure('policy refusal (cause ambiguous): $e');
      }
      if (e is TransientSignerFailure) {
        // The signer gave up instead of signing — a remote signer that bounds
        // itself and answers with an error rather than making us wait it out
        // (Keycast's 504). Classified exactly like the wrap-build
        // `.timeout(recipientWrapBound)` above, because it is the same event
        // seen from the other side of the wire: nothing was signed, so nothing
        // was published, so the durable queue can safely re-drive it.
        //
        // Without this the same slow signer produced two opposite outcomes —
        // a dim retryable chip when the client's patience ran out first, a red
        // hard failure when the server's did (#7092). Which one the user got
        // turned on a race between two bounds neither layer documented to the
        // other.
        //
        // Safe to call retryable here because every signer round trip inside
        // this `try` runs *before* the recipient publish: `refreshPublicKey`
        // and `_buildBothWraps`. Everything after it — `_publishSelfWrap` —
        // catches its own errors and reports status by return value, so no
        // post-delivery failure can reach this handler and re-drive a message
        // the recipient already has.
        return NIP17SendResult.failure(
          'Failed to send message: $e',
          retryablePending: true,
        );
      }
      return NIP17SendResult.failure('Failed to send message: $e');
    }
  }

  /// Runs the injected connectivity probe, defaulting to online on any error so
  /// a flaky probe never blocks a send that might otherwise succeed.
  Future<bool> _isOfflineSafely() async {
    try {
      // Bounded as well as guarded: `connectivity_plus`' checkConnectivity is
      // a platform-channel round trip, and a wedged channel is a hang, not a
      // throw — which is why the catch below could never cover it (#7091).
      return await _isOffline().timeout(DmSendBudget.connectivityProbe);
    } on TimeoutException {
      Log.warning(
        'Offline probe exceeded ${DmSendBudget.connectivityProbe.inSeconds}s; '
        'assuming online',
        category: LogCategory.system,
      );
      return false;
    } on Object catch (e) {
      Log.warning(
        'Offline probe failed; assuming online: $e',
        category: LogCategory.system,
      );
      return false;
    }
  }

  /// Publish only the sender self-addressed gift wrap for an
  /// already-sent [rumorEvent].
  ///
  /// Used by the recovery path when a previous [sendRumor] delivered
  /// to the recipient (the recipient kind 1059 wrap landed) but the
  /// self-addressed wrap did not. Re-running [sendRumor] would publish
  /// the recipient wrap a second time and double-deliver, so the
  /// recovery path goes through this method instead. A reaction's fan-out
  /// uses it too, to publish one copy after every recipient's send has taken
  /// it over through `onSelfWrapDue` (#8446). Receiver-side
  /// dedup keys on the rumor event id, so callers must pass the same
  /// rumor that was published originally — rebuilding it from the
  /// queue's `rumor_event_json` preserves the id, minting a fresh
  /// rumor would not.
  ///
  /// [prebuiltSelfWrap] is published as given instead of building a new
  /// wrap: the copy [sendRumor] hands to its `onSelfWrapDue` callback, so a
  /// remote signer is not asked to sign the same copy twice.
  ///
  /// [sessionRefusal] checks the account and any grant in the original rumor
  /// before each signer or relay call. A publish already accepted still counts.
  ///
  /// Returns [NIP17SendResult.success] on a successful self-wrap
  /// publish (the `messageEventId` slot carries the published self-wrap
  /// gift-wrap event id) or
  /// [NIP17SendResult.failure] when the self-wrap could not be built
  /// or no relay accepted it. The failure carries `reachedNoRelay` when
  /// nothing left the device — offline, or no relay connected — so a retry
  /// caller can leave it uncharged, as it does a full send (#8516). Its
  /// `unconfirmedSelfWrap` is the copy no relay accepted, also one that reached
  /// no relay or whose attempt threw, for the caller to keep so the next
  /// attempt sends that same event (#11524): a relay that took it without
  /// answering may hold it. It is `null` when a relay refused the copy for
  /// good, which would refuse it again, when no copy could be built, and when
  /// the device is offline, which sends nothing.
  @useResult
  Future<NIP17SendResult> publishSelfWrap({
    required Event rumorEvent,
    List<String>? targetRelays,
    Event? prebuiltSelfWrap,
    NIP17SendResult? Function()? sessionRefusal,
  }) async {
    try {
      // Same fail-fast as sendRumor: a frame buffered to a stale-`connected`
      // socket while offline would count as PublishSuccess and mark the
      // self-wrap `sent` even though it never left the device.
      if (sessionRefusal?.call() case final ended?) return ended;
      final offline = await _isOfflineSafely();
      if (sessionRefusal?.call() case final ended?) return ended;
      if (offline) {
        Log.info(
          'Self-wrap skipped: device reports no connectivity',
          category: LogCategory.system,
        );
        return const NIP17SendResult.failure(
          'Self-wrap not sent: device offline',
          reachedNoRelay: true,
        );
      }

      Log.info(
        'Publishing self-addressed NIP-17 gift wrap on its own',
        category: LogCategory.system,
      );

      final nostr = Nostr(_signer, [], _dummyRelayGenerator);
      await nostr.refreshPublicKey();
      if (sessionRefusal?.call() case final ended?) return ended;

      final published = await _publishSelfWrap(
        canContinue: sessionRefusal == null
            ? null
            : () => sessionRefusal() == null,
        nostr: nostr,
        rumorEvent: rumorEvent,
        wrapBuildTimeout: DmSendBudget.selfWrapUncappedBuild,
        prebuiltSelfWrap: _ownCopyOrNull(prebuiltSelfWrap),
        targetRelays: targetRelays,
      );
      if (published.status != _SelfWrapPublish.published) {
        if (sessionRefusal?.call() case final ended?) return ended;
      }
      return switch (published.status) {
        _SelfWrapPublish.published => NIP17SendResult.success(
          rumorEventId: rumorEvent.id,
          messageEventId: published.eventId ?? rumorEvent.id,
          recipientPubkey: _senderPublicKey,
        ),
        _SelfWrapPublish.reachedNoRelay => NIP17SendResult.failure(
          'Self-wrap not sent: no relay connected',
          reachedNoRelay: true,
          unconfirmedSelfWrap: published.unconfirmed,
        ),
        _SelfWrapPublish.failed => NIP17SendResult.failure(
          'Self-wrap not accepted by any relay',
          unconfirmedSelfWrap: published.unconfirmed,
        ),
      };
    } on Object catch (e, stackTrace) {
      if (sessionRefusal?.call() case final ended?) return ended;
      Log.error(
        'Failed to publish self-wrap on its own: $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      // No relay refused the copy it was given, so it stays the one to send.
      return NIP17SendResult.failure(
        'Failed to publish self-wrap: $e',
        unconfirmedSelfWrap: _ownCopyOrNull(prebuiltSelfWrap),
      );
    }
  }

  /// [wrap] when it is a gift wrap addressed to the sender, else `null` so
  /// the copy is built again: a prebuilt event is published as given, and a
  /// wrap meant for someone else must never go out as the sender's copy.
  Event? _ownCopyOrNull(Event? wrap) {
    if (wrap == null) return null;
    final addressedToSender =
        wrap.kind == EventKind.giftWrap &&
        wrap.tags.any(
          (tag) =>
              tag.length >= 2 && tag[0] == 'p' && tag[1] == _senderPublicKey,
        );
    if (addressedToSender) return wrap;
    Log.warning(
      'Prebuilt self-wrap ${wrap.id} is not addressed to the sender; '
      'building the copy again',
      category: LogCategory.system,
    );
    return null;
  }

  /// Whether [notifyRelayUrl] answers `OK true` for [wrapId] within
  /// [dmNotifyAckWindow]: `false` at once when it is unset or outside the
  /// publish's [targetRelays].
  Future<bool> _watchNotifyRelay({
    required String wrapId,
    required String? notifyRelayUrl,
    required List<String>? targetRelays,
  }) {
    if (notifyRelayUrl == null) return Future.value(false);
    final notifyRelay = normalizeRelayUrl(notifyRelayUrl) ?? notifyRelayUrl;
    final targeted =
        targetRelays == null ||
        targetRelays.isEmpty ||
        targetRelays.any(
          (url) => (normalizeRelayUrl(url) ?? url) == notifyRelay,
        );
    if (!targeted) return Future.value(false);
    return _nostrService.watchRelayAcceptance(
      wrapId,
      relayUrl: notifyRelay,
      within: dmNotifyAckWindow,
    );
  }

  /// [wrap] when it is a gift wrap addressed to [recipientPubkey], so it can be
  /// sent again; `null` (and a log line) for anything else.
  Event? _reusableRecipientWrap(Event? wrap, String recipientPubkey) {
    if (wrap == null) return null;
    final addressedToRecipient =
        wrap.kind == EventKind.giftWrap &&
        wrap.tags.any(
          (tag) =>
              tag.length >= 2 && tag[0] == 'p' && tag[1] == recipientPubkey,
        );
    if (addressedToRecipient) return wrap;
    Log.warning(
      'Not re-sending gift wrap ${wrap.id}: it is not addressed to '
      '${pubkeyForLogs(recipientPubkey)}; building a new one',
      category: LogCategory.system,
    );
    return null;
  }

  /// [_publishSelfWrap], or, when [onSelfWrapDue] is set, hand the copy to
  /// the caller and report it unpublished; see [sendRumor].
  Future<({bool published, Event? unconfirmed})>
  _publishSelfWrapUnlessDeferred({
    required Nostr nostr,
    required Event rumorEvent,
    required Duration? wrapBuildTimeout,
    required Event? prebuiltSelfWrap,
    required List<String>? targetRelays,
    required void Function(Event? prebuiltSelfWrap)? onSelfWrapDue,
    bool Function()? canContinue,
  }) async {
    if (onSelfWrapDue != null) {
      onSelfWrapDue(prebuiltSelfWrap);
      Log.info(
        'Self-wrap for rumor ${rumorEvent.id} handed to the caller',
        category: LogCategory.system,
      );
      return (published: false, unconfirmed: null);
    }
    final published = await _publishSelfWrap(
      canContinue: canContinue,
      nostr: nostr,
      rumorEvent: rumorEvent,
      wrapBuildTimeout: wrapBuildTimeout,
      prebuiltSelfWrap: prebuiltSelfWrap,
      targetRelays: targetRelays,
    );
    return (
      published: published.status == _SelfWrapPublish.published,
      unconfirmed: published.unconfirmed,
    );
  }

  /// Build and publish the sender self-addressed gift wrap for
  /// [rumorEvent], and say whether a relay accepted it, none was connected,
  /// or it failed. Only a relay's `OK true` counts: a socket that takes the
  /// frame says nothing about whether any relay stored it (#11524).
  ///
  /// A copy no relay accepted comes back for the next attempt to send again,
  /// also when it reached no relay or the attempt threw. Only a relay that
  /// refused it for good drops it, since that relay would refuse it again.
  ///
  /// When [prebuiltSelfWrap] is non-null (supplied by [_buildBothWraps] on a
  /// batch path, directly or through [publishSelfWrap]), the build step is
  /// skipped and the prebuilt event is published directly. Otherwise the
  /// wrap is built via [_buildWrap] on the main isolate.
  ///
  /// Catches every error — used by both the happy-path send (where the
  /// recipient has already received the message and an exception must
  /// not crash the result) and the recovery path (where an exception
  /// is just another failure mode the caller surfaces).
  Future<_OwnCopyAttempt> _publishSelfWrap({
    required Nostr nostr,
    required Event rumorEvent,
    required Duration? wrapBuildTimeout,
    bool Function()? canContinue,
    Event? prebuiltSelfWrap,
    List<String>? targetRelays,
  }) async {
    // Outside the try, so a throw still hands back the copy it was sending.
    var selfWrapEvent = prebuiltSelfWrap;
    try {
      // Bounded: letting these 2 remote round trips run unbounded is what
      // pushed a delivered send past the caller's backstop and got it
      // misclassified as unconfirmed (#6586). Timing out returns false, which
      // the caller reports as `selfWrapPublished: false` — the durable row
      // survives and the retry sweep's recoverSelfWrap arm finishes it out of
      // band (#4124).
      //
      // The bound is the caller's, because the callers are not paying for the
      // same thing: inside a send it is the tight
      // [DmSendBudget.selfWrapBuild] that keeps the chain under the backstop,
      // while recovery runs with no outer cap and uses the wider
      // [DmSendBudget.selfWrapUncappedBuild] — bounding recovery at the tight
      // one would fail rebuilds against the same slow signer that left the
      // self-wrap outstanding.
      //
      // A `null` bound means uncapped, for callers that own no `outgoing_dms`
      // row: recoverSelfWrap needs one, so for them the "durable row survives
      // and recovery finishes it" contract above does not hold and any bound
      // loses the cross-device copy outright.
      if (selfWrapEvent == null) {
        final build = _buildWrap(
          canContinue: canContinue,
          nostr: nostr,
          rumorEvent: rumorEvent,
          receiverPublicKey: _senderPublicKey,
        );
        selfWrapEvent = wrapBuildTimeout == null
            ? await build
            : await build.timeout(wrapBuildTimeout, onTimeout: () => null);
      }
      if (canContinue?.call() == false) {
        return (
          status: _SelfWrapPublish.failed,
          eventId: null,
          unconfirmed: null,
        );
      }
      if (selfWrapEvent == null) {
        Log.warning(
          'Self-wrap creation returned null — the sender will not see '
          'this message on other devices or after a reinstall.',
          category: LogCategory.system,
        );
        return (
          status: _SelfWrapPublish.failed,
          eventId: null,
          unconfirmed: null,
        );
      }
      // Naming relays here is what carries the self-copy to the sender's own
      // kind-10050 DM inbox; `null` keeps the historic plain-pool publish.
      // #7328.
      final destination = (targetRelays != null && targetRelays.isNotEmpty)
          ? targetRelays
          : null;
      // Only a relay's `OK true` makes the copy count: a socket that took the
      // frame may belong to a connection that already closed, or to a relay
      // that refuses it (#11524). The wait is bounded, reconnect included.
      final outcome = await _nostrService.publishEventAwaitOk(
        selfWrapEvent,
        targetRelays: destination,
        timeout: _selfWrapPublishTimeout,
        canPublish: canContinue,
      );
      // Name the destination on both outcomes. Reporting only a bare
      // success/failure is what let a self-copy that never reached the
      // sender's advertised inbox read as delivered (#7328), and support
      // cannot tell those apart from the event id alone. It is what was
      // requested, not what was reached. The environment lock drops a relay
      // this build may not use before any socket opens, and the publish falls
      // back to the pool when it drops them all, so name what is left (#8446).
      final allowed = destination?.where(_nostrService.isRelayAllowed).toList();
      final destinationForLog = allowed == null || allowed.isEmpty
          ? 'default pool'
          : allowed.join(', ');
      if (!outcome.acceptedByAny) {
        final reachedNoRelay =
            outcome.rejectedBy.isEmpty && outcome.noResponseFrom.isEmpty;
        final refusedForGood = outcome.rejectedBy.values.any(
          (reason) => !_retryableRefusalCategories.contains(
            relayRefusalCategoryForDiagnostics(reason),
          ),
        );
        Log.warning(
          'Self-wrap not accepted by any relay — the sender will not see '
          'this message on other devices or after a reinstall until it is '
          'sent again (event=${selfWrapEvent.id}, '
          'requested=$destinationForLog, ${outcome.summary})',
          category: LogCategory.system,
        );
        return (
          // Named relays skip the pool check, so the pool is read directly —
          // the same test sendRumor applies (#8516).
          status:
              reachedNoRelay &&
                  (destination == null ||
                      _nostrService.connectedRelayCount == 0)
              ? _SelfWrapPublish.reachedNoRelay
              : _SelfWrapPublish.failed,
          eventId: null,
          // A relay that took it without answering may hold it, and one that
          // refused it for now may take it later: send this same event again
          // rather than a new copy, unless a relay refused it for good.
          unconfirmed: refusedForGood ? null : selfWrapEvent,
        );
      }
      Log.info(
        'Self-wrap published (event=${selfWrapEvent.id}, '
        'requested=$destinationForLog, '
        'accepted by ${outcome.acceptedBy.join(', ')})',
        category: LogCategory.system,
      );
      return (
        status: _SelfWrapPublish.published,
        eventId: selfWrapEvent.id,
        unconfirmed: null,
      );
    } on Object catch (e) {
      Log.error(
        'Self-wrap failed (non-fatal): the sender will not see this '
        'message on other devices or after a reinstall: $e',
        category: LogCategory.system,
      );
      return (
        status: _SelfWrapPublish.failed,
        eventId: null,
        unconfirmed: selfWrapEvent,
      );
    }
  }

  /// Build a kind-[eventKind] rumor with [content] + [tags] and publish it as
  /// a **self-addressed** NIP-59 gift wrap (never to a counterparty) to the
  /// default pool.
  ///
  /// Used for the DM read-state cursor marker (#4977): a kind-30078
  /// application-data rumor whose `content` is the read map. The gift-wrap seal
  /// (kind 13) NIP-44-encrypts it to the user's own key, so the read map is
  /// never world-readable on the (unauthenticated) relay.
  ///
  /// Only a relay's `OK true` counts as
  /// [SelfApplicationMarkerResult.published]. Signer/build failures and a
  /// refusal for good wait for an explicit trigger; any other wrap no relay
  /// accepted stays eligible for automatic retry. A retry of the same marker
  /// sends the same signed wrap again unless a relay refused it for good.
  ///
  /// [canPublish] is checked at the socket, including when the same wrap is
  /// sent again after a reconnect; returning false stops the send.
  Future<SelfApplicationMarkerResult> publishSelfApplicationMarkerDetailed({
    required String content,
    required List<List<String>> tags,
    int eventKind = EventKind.appSpecificData,
    bool Function()? canPublish,
  }) async {
    final key = jsonEncode([eventKind, tags, content]);
    final kept = _unconfirmedMarker;
    final Event? selfWrapEvent;
    if (kept != null && kept.key == key) {
      selfWrapEvent = kept.wrap;
    } else {
      try {
        final nostr = Nostr(_signer, [], _dummyRelayGenerator);
        await nostr.refreshPublicKey();
        final rumor = Event(_senderPublicKey, eventKind, tags, content);
        selfWrapEvent = await _buildWrap(
          nostr: nostr,
          rumorEvent: rumor,
          receiverPublicKey: _senderPublicKey,
        ).timeout(DmSendBudget.selfWrapUncappedBuild, onTimeout: () => null);
      } on Object catch (error) {
        Log.warning(
          'DM read-marker signing deferred (${error.runtimeType})',
          category: LogCategory.system,
        );
        return SelfApplicationMarkerResult.signerUnavailable;
      }
    }
    if (selfWrapEvent == null) {
      return SelfApplicationMarkerResult.signerUnavailable;
    }
    // The build can outlast the session it was asked for; sending then would
    // only open a socket and log a relay failure for a publish nobody wants.
    if (canPublish?.call() == false) {
      return SelfApplicationMarkerResult.retryableFailure;
    }
    try {
      // Only a relay's `OK true` makes the marker count: a socket that took
      // the frame may belong to a connection that already closed, or to a
      // relay that refuses it (#11979).
      final outcome = await _nostrService.publishEventAwaitOk(
        selfWrapEvent,
        timeout: _selfWrapPublishTimeout,
        canPublish: canPublish,
      );
      if (outcome.acceptedByAny) {
        _unconfirmedMarker = null;
        return SelfApplicationMarkerResult.published;
      }
      // A relay that refused this wrap for good refuses it again; a fresh one
      // gets a new random `created_at`, which is what a timestamp refusal
      // needs. Otherwise send this one again.
      final anyRefusedForGood = outcome.rejectedBy.values.any(
        (reason) => !_retryableRefusalCategories.contains(
          relayRefusalCategoryForDiagnostics(reason),
        ),
      );
      _unconfirmedMarker = anyRefusedForGood
          ? null
          : (key: key, wrap: selfWrapEvent);
      if (canPublish?.call() == false) {
        return SelfApplicationMarkerResult.retryableFailure;
      }
      // Refused only when no relay can take it on a retry: one that did not
      // answer, could not be reached or refused for now still might.
      final refusedForGood =
          outcome.noResponseFrom.isEmpty &&
          outcome.unreachableTargets.isEmpty &&
          outcome.rejectedBy.isNotEmpty &&
          outcome.rejectedBy.values.every(
            (reason) => !_retryableRefusalCategories.contains(
              relayRefusalCategoryForDiagnostics(reason),
            ),
          );
      final next = refusedForGood
          ? 'waiting for the next read, start-up or reconnect'
          : 'retrying';
      Log.warning(
        'DM read marker not accepted by any relay; $next '
        '(event=${selfWrapEvent.id}, '
        'unanswered=${outcome.noResponseFrom.length}, '
        'unreachable=${outcome.unreachableTargets.length}, '
        'refusals=${outcome.rejectionCategories.values.toList()})',
        category: LogCategory.system,
      );
      return refusedForGood
          ? SelfApplicationMarkerResult.refused
          : SelfApplicationMarkerResult.retryableFailure;
    } on Object catch (e, stackTrace) {
      // The frame may have gone out before the throw: send the same wrap.
      _unconfirmedMarker = (key: key, wrap: selfWrapEvent);
      Log.error(
        'DM read-marker self-wrap failed (non-fatal): $e',
        category: LogCategory.system,
        error: e,
        stackTrace: stackTrace,
      );
      return SelfApplicationMarkerResult.retryableFailure;
    }
  }

  /// Convenience wrapper that builds a rumor and sends it in one call.
  ///
  /// Existing callers (group sends, file sends, NIP-04 fallback wiring)
  /// keep working unchanged. New callers that need to enqueue a durable
  /// queue row keyed by the rumor's id should call [buildRumor] +
  /// [sendRumor] directly so the queue insert happens between the two.
  ///
  /// [createdAt] is the rumor's `created_at`, the time now when omitted. A
  /// retry passes the first attempt's, so the same content and tags give the
  /// same rumor id and the recipient keeps one copy (A′ in
  /// `mobile/docs/NIP17_RETRY_CONTRACT.md`).
  ///
  /// [publishRefusal] can cancel delivery after wrapping, before the first
  /// publish starts.
  ///
  /// [onRecipientAccepted] is as for [sendRumor]: it runs only with
  /// [awaitRecipientOk].
  @useResult
  Future<NIP17SendResult> sendPrivateMessage({
    required String recipientPubkey,
    required String content,
    int eventKind = EventKind.privateDirectMessage,
    List<List<String>> additionalTags = const [],
    int? createdAt,
    List<String>? targetRelays,
    List<String>? selfWrapTargetRelays,
    bool awaitRecipientOk = false,
    bool selfWrapOnSoftUnconfirmed = true,
    FutureOr<NIP17SendResult?> Function()? publishRefusal,
    NIP17SendResult? Function()? sessionRefusal,
    NIP17SendResult? Function()? grantRefusal,
    void Function()? onRecipientAccepted,
    bool Function()? canNotify,
    DmNotifySpec? recipientNotify,
    String? notifyRelayUrl,
    void Function(DmNotifyRequest request, Future<bool> divineAck)?
    onRecipientNotify,
  }) async {
    final rumor = buildRumor(
      recipientPubkey: recipientPubkey,
      content: content,
      eventKind: eventKind,
      additionalTags: additionalTags,
      createdAt: createdAt,
    );
    return sendRumor(
      rumorEvent: rumor,
      recipientPubkey: recipientPubkey,
      targetRelays: targetRelays,
      selfWrapTargetRelays: selfWrapTargetRelays,
      awaitRecipientOk: awaitRecipientOk,
      selfWrapOnSoftUnconfirmed: selfWrapOnSoftUnconfirmed,
      sessionRefusal: sessionRefusal,
      grantRefusal: grantRefusal,
      onRecipientAccepted: onRecipientAccepted,
      publishRefusal: publishRefusal,
      canNotify: canNotify,
      recipientNotify: recipientNotify,
      notifyRelayUrl: notifyRelayUrl,
      onRecipientNotify: onRecipientNotify,
      // No caller of this method owns an outgoing_dms row, so a bounded
      // pre-publish Amber approval would return retryablePending with nowhere
      // to retry from. Preserve the pre-PR uncapped recipient-build contract.
      recipientWrapBuildTimeout: null,
      // Same reasoning on the self-wrap: with no outgoing_dms row there is no
      // recoverSelfWrap arm to finish a timed-out build, so any bound here
      // silently costs the sender their cross-device copy for good.
      selfWrapBuildTimeout: null,
    );
  }

  /// Dummy relay generator - we don't use relays in this Nostr instance
  /// Only needed for Nostr constructor, but not actually called
  Relay _dummyRelayGenerator(String url) {
    throw UnimplementedError(
      'Relay generation not needed for signing-only Nostr instance',
    );
  }
}
