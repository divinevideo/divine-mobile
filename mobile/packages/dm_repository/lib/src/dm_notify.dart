// ABOUTME: The request a sender's client makes so a Divine relay alerts a DM
// ABOUTME: recipient who gave it a push ticket: body, NIP-98 proof and client.

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';

/// The path of the relay endpoint that alerts a DM recipient.
const dmNotifyPath = '/api/dm/notify';

final _hex64 = RegExp(r'^[0-9a-f]{64}$');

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

/// The `Authorization` header value for [proof]:
/// `Nostr <base64 of the signed event JSON>`.
String dmNotifyAuthorization(Event proof) =>
    'Nostr ${base64Encode(utf8.encode(jsonEncode(proof.toJson())))}';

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

/// Where and whether a [DmNotifyClient] asks for recipient alerts.
class DmNotifyConfig {
  /// Creates the notify wiring for one environment.
  const DmNotifyConfig({
    required this.client,
    required this.url,
    required this.relayUrl,
    required this.isEnabled,
  });

  /// Sends the requests.
  final DmNotifyClient client;

  /// The environment's notify endpoint.
  final Uri url;

  /// The relay whose `OK` proves it stored the wrap the request names. Only
  /// that relay can alert the recipient.
  final String relayUrl;

  /// Sampled per send, so the switch applies without a rebuild.
  final bool Function() isEnabled;
}
