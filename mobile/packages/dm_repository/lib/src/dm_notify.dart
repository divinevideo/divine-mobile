// ABOUTME: The request a sender's client makes so a Divine relay alerts a DM
// ABOUTME: recipient who gave it a push ticket: body, NIP-98 proof and client.

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dm_repository/src/dm_send_budget.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';

/// The path of the relay endpoint that alerts a DM recipient.
const dmNotifyPath = '/api/dm/notify';

/// How long the Divine notify relay's `OK` for a recipient wrap is watched,
/// from just before the wrap is published.
///
/// [DmSendBudget.recipientOkConfirm], the wait a send gives the recipient's
/// relays, but on its own clock: the send settles about a second after the
/// first relay answers, so a faster relay can end it before the Divine
/// relay's `OK` arrives. Without that `OK` no alert is asked for.
const Duration dmNotifyAckWindow = DmSendBudget.recipientOkConfirm;

/// The oldest notify proof the relay accepts, counted from its `created_at`.
const Duration dmNotifyProofMaxAge = Duration(days: 7);

/// How long after its proof was signed a request may still be sent or kept
/// for a retry: a day inside [dmNotifyProofMaxAge], for clock skew.
const Duration dmNotifyRequestLifetime = Duration(days: 6);

/// How far ahead of this device's clock a signer backend may date an alert
/// proof. The request expires [dmNotifyRequestLifetime] after that date, so
/// this bounds how long a future-dated proof can keep it; it also allows for
/// a device clock that runs behind the backend's.
const Duration dmNotifyProofMaxFutureSkew = Duration(minutes: 5);

/// Whether a send of a rumor of [kind] may ask for an alert: messages and
/// files only, never reactions, deletions or ticket handoffs.
bool dmNotifyAppliesToKind(int kind) =>
    kind == EventKind.privateDirectMessage || kind == EventKind.fileMessage;

final _hex64 = RegExp(r'^[0-9a-f]{64}$');
final _signatureHex = RegExp(r'^[0-9a-f]{128}$');

/// The exact bytes of a notify request body:
/// `{"wrapId":"<64 hex>","ticket":"<64 hex>"}`, in that key order, with no
/// whitespace.
///
/// The one place the body is written, so the proof's `payload` hash and the
/// body sent can never differ.
///
/// Throws an [ArgumentError] when either value is not 64 lowercase hex
/// characters; the message never quotes the value.
String dmNotifyBody({required String wrapId, required String ticket}) {
  if (!_hex64.hasMatch(wrapId)) {
    throw ArgumentError('wrapId must be 64 lowercase hex characters');
  }
  if (!_hex64.hasMatch(ticket)) {
    throw ArgumentError('ticket must be 64 lowercase hex characters');
  }
  return '{"wrapId":"$wrapId","ticket":"$ticket"}';
}

/// The NIP-98 `payload` value for [body]: the SHA-256 of its UTF-8 bytes, in
/// lowercase hex.
String dmNotifyPayloadHash(String body) =>
    sha256.convert(utf8.encode(body)).toString();

/// What a gift-wrap build needs to sign a notify proof for one recipient.
///
/// Carries the recipient's push ticket, a secret: [toString] never prints it.
class DmNotifySpec {
  /// Creates a request to sign a proof for the wrap addressed to
  /// [recipientPubkey], posting [ticket] to [url].
  const DmNotifySpec({
    required this.url,
    required this.recipientPubkey,
    required this.ticket,
  });

  /// The absolute notify URL the proof's `u` tag names.
  final String url;

  /// The receiver whose wrap the proof is for.
  final String recipientPubkey;

  /// The ticket the recipient gave the sender.
  final String ticket;

  @override
  String toString() => 'DmNotifySpec(url: $url)';
}

/// The unsigned NIP-98 proof for [giftWrap]'s notify request, to be signed
/// with the wrap's own ephemeral key.
///
/// [createdAt] defaults to now, never the wrap's backdated time, so the
/// relay's maximum proof age is not spent before the request is sent.
///
/// Throws an [ArgumentError] when [giftWrap]'s id or [spec]'s ticket is not
/// 64 lowercase hex characters, or [giftWrap]'s pubkey is not a 64-character
/// hex key. No message quotes the ticket.
Event dmNotifyProofTemplate({
  required Event giftWrap,
  required DmNotifySpec spec,
  int? createdAt,
}) => Event(
  giftWrap.pubkey,
  EventKind.httpAuth,
  [
    ['u', spec.url],
    ['method', 'POST'],
    [
      'payload',
      dmNotifyPayloadHash(
        dmNotifyBody(wrapId: giftWrap.id, ticket: spec.ticket),
      ),
    ],
  ],
  '',
  createdAt: createdAt ?? DateTime.now().millisecondsSinceEpoch ~/ 1000,
);

/// The `payload` tag of [proof], or `null` when it has none.
String? dmNotifyPayloadOf(Event proof) {
  for (final tag in proof.tags) {
    if (tag.length >= 2 && tag[0] == 'payload') return tag[1];
  }
  return null;
}

/// The exact notify request for one recipient wrap: the body bytes and the
/// NIP-98 proof the wrap's ephemeral key signed over them.
///
/// A credential: the body carries the recipient's push ticket, and the proof
/// authorizes the request until the relay's proof age runs out. [toString]
/// prints neither.
class DmNotifyRequest {
  const DmNotifyRequest._({
    required this.wrapId,
    required this.body,
    required this.proofJson,
    required int proofCreatedAt,
    required String proofPubkey,
    required String? proofUrl,
  }) : _proofCreatedAt = proofCreatedAt,
       _proofPubkey = proofPubkey,
       _proofUrl = proofUrl;

  /// The request for [wrap], signed as [proof] over [body].
  factory DmNotifyRequest.signed({
    required Event wrap,
    required Event proof,
    required String body,
  }) => DmNotifyRequest._(
    wrapId: wrap.id,
    body: body,
    proofJson: jsonEncode(proof.toJson()),
    proofCreatedAt: proof.createdAt,
    proofPubkey: proof.pubkey,
    proofUrl: _tagValue(proof, 'u'),
  );

  /// The request for [wrap] from [proof], an alert proof a signer backend
  /// signed with the wrap's ephemeral key for [spec], or `null` when [proof]
  /// is absent or is not exactly that proof.
  ///
  /// The proof is taken only when it is a valid, signed kind-27235 event by
  /// [wrap]'s key, naming [spec]'s URL and `POST`, over the SHA-256 of
  /// [dmNotifyBody] for [wrap] and [spec]'s ticket, and dated no more than
  /// [dmNotifyProofMaxFutureSkew] ahead of this device's clock, since
  /// [expiresAt] counts from that date, and less than
  /// [dmNotifyRequestLifetime] ago. The request is then the one
  /// [DmNotifyRequest.signed] makes for a locally signed proof, so it is
  /// stored and sent the same way. Never throws: anything else costs the
  /// alert, never the wrap.
  static DmNotifyRequest? fromBackendProof({
    required Event wrap,
    required Map<String, dynamic>? proof,
    required DmNotifySpec spec,
  }) {
    if (proof == null) return null;
    try {
      final event = Event.fromJson(proof);
      final body = dmNotifyBody(wrapId: wrap.id, ticket: spec.ticket);
      final authentic =
          event.kind == EventKind.httpAuth &&
          event.pubkey == wrap.pubkey &&
          event.isValid &&
          event.isSigned;
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final sendable =
          event.createdAt <= now + dmNotifyProofMaxFutureSkew.inSeconds &&
          event.createdAt + dmNotifyRequestLifetime.inSeconds > now;
      if (!authentic ||
          !sendable ||
          _tagValue(event, 'u') != spec.url ||
          _tagValue(event, 'method') != 'POST' ||
          dmNotifyPayloadOf(event) != dmNotifyPayloadHash(body)) {
        return null;
      }
      return DmNotifyRequest.signed(wrap: wrap, proof: event, body: body);
    } on Object {
      // Neither the cause nor the proof is reported: the proof is a
      // credential, and a malformed one only costs this wrap its alert.
      return null;
    }
  }

  static String? _tagValue(Event event, String name) {
    for (final tag in event.tags) {
      if (tag.length >= 2 && tag[0] == name) return tag[1];
    }
    return null;
  }

  /// Restores the original bytes only if the signed POST proof still matches
  /// the canonical request body and the wrap named by this outbox row.
  static DmNotifyRequest? stored({
    required String wrapId,
    required String body,
    required String proofJson,
  }) {
    try {
      final fields = jsonDecode(body) as Map<String, dynamic>;
      if (body !=
          dmNotifyBody(wrapId: wrapId, ticket: fields['ticket'] as String)) {
        return null;
      }
      final proof = Event.fromJson(
        jsonDecode(proofJson) as Map<String, dynamic>,
      );
      // Multiple values for a required authorization tag are ambiguous.
      String? singleTag(String name) {
        final tag = proof.tags
            .where((t) => t.isNotEmpty && t.first == name)
            .singleOrNull;
        return tag != null && tag.length == 2 ? tag[1] : null;
      }

      final url = singleTag('u');
      final uri = url == null ? null : Uri.tryParse(url);
      if (uri == null ||
          uri.host.isEmpty ||
          (uri.scheme != 'https' && uri.scheme != 'http') ||
          proof.kind != EventKind.httpAuth ||
          singleTag('method') != 'POST' ||
          singleTag('payload') != dmNotifyPayloadHash(body) ||
          !_hex64.hasMatch(proof.pubkey) ||
          !_signatureHex.hasMatch(proof.sig) ||
          !proof.isValid ||
          !proof.isSigned) {
        return null;
      }
      return DmNotifyRequest._(
        wrapId: wrapId,
        body: body,
        proofJson: proofJson,
        proofCreatedAt: proof.createdAt,
        proofPubkey: proof.pubkey,
        proofUrl: url,
      );
    } on Object {
      return null;
    }
  }

  /// The recipient gift wrap the request names.
  final String wrapId;

  /// The exact request body.
  final String body;

  /// The signed proof, exactly as stored.
  final String proofJson;

  final int _proofCreatedAt;
  final String _proofPubkey;
  final String? _proofUrl;

  /// Whether the proof authorizes sending the stored credentials to [url].
  bool authorizesUrl(Uri url) => _proofUrl == url.toString();

  /// The `Authorization` header: `Nostr <base64 of [proofJson]>`.
  String get authorization => 'Nostr ${base64Encode(utf8.encode(proofJson))}';

  /// Unix seconds after which the request is no longer sent:
  /// [dmNotifyRequestLifetime] after the proof was signed.
  int get expiresAt => _proofCreatedAt + dmNotifyRequestLifetime.inSeconds;

  /// Whether this is the request for [wrap], signed with its key.
  bool belongsTo(Event wrap) =>
      wrap.id == wrapId && wrap.pubkey == _proofPubkey;

  @override
  String toString() => 'DmNotifyRequest(<redacted>)';
}

/// How one notify request ended.
enum DmNotifyOutcome {
  /// The relay took the request.
  accepted,

  /// The relay could not be reached or asked to be tried again later.
  retryable,

  /// The relay refused the request; sending it again would not help.
  rejected,
}

/// Sends notify requests to a Divine relay.
// A named port rather than a bare function: the app implements it over HTTP
// and the tests with a recording fake.
// ignore: one_member_abstracts
abstract interface class DmNotifyClient {
  /// POSTs [body], exactly as given, to [url] with [authorization] as the
  /// `Authorization` header. Never throws: a failure is an outcome.
  Future<DmNotifyOutcome> send({
    required Uri url,
    required String body,
    required String authorization,
  });
}

/// Whether alerts may be asked for right now.
enum DmNotifyStatus {
  /// On: requests are built and sent.
  enabled,

  /// Off for good, by the switch or because the account is a protected
  /// minor: nothing is built, and a stored request is dropped unsent.
  disabled,

  /// Not known yet, for example before the switch's stored value is loaded:
  /// nothing is built, and a stored request waits for a later start.
  unknown,
}

/// Where and whether a [DmNotifyClient] asks for recipient alerts.
class DmNotifyConfig {
  /// Creates the notify wiring for one environment.
  const DmNotifyConfig({
    required this.client,
    required this.url,
    required this.relayUrl,
    required this.status,
  });

  /// Sends the requests.
  final DmNotifyClient client;

  /// The environment's notify endpoint.
  final Uri url;

  /// The relay whose `OK` proves it stored the wrap the request names. Only
  /// that relay can alert the recipient.
  final String relayUrl;

  /// Sampled per send and per post, so a change applies without a rebuild.
  final DmNotifyStatus Function() status;
}
