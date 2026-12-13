// ABOUTME: Direct LNURL-pay resolution and NIP-57 zap request/receipt helpers.
// ABOUTME: Verifies BOLT11 invoice amounts exactly before any melt is paid.

import 'dart:convert';
import 'dart:typed_data';

import 'package:cashu_client/cashu_client.dart';
import 'package:equatable/equatable.dart';
import 'package:http/http.dart' as http;
import 'package:meta/meta.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:wallet_repository/src/models/wallet_models.dart';

/// Resolved LNURL-pay endpoint metadata (LUD-06 / LUD-16 / NIP-57).
@immutable
class LnurlPayMetadata extends Equatable {
  /// Creates an [LnurlPayMetadata].
  const LnurlPayMetadata({
    required this.callbackUrl,
    required this.minSendableMsat,
    required this.maxSendableMsat,
    required this.allowsNostr,
    this.nostrPubkey,
    this.commentAllowed = 0,
  });

  /// Callback URL for requesting a BOLT11 invoice.
  final String callbackUrl;

  /// Minimum invoice amount in millisatoshis.
  final int minSendableMsat;

  /// Maximum invoice amount in millisatoshis.
  final int maxSendableMsat;

  /// Whether the endpoint supports NIP-57 `nostr` zap requests.
  final bool allowsNostr;

  /// Optional LNURL server Nostr pubkey that signs kind `9735` receipts.
  final String? nostrPubkey;

  /// Maximum allowed comment length in characters.
  final int commentAllowed;

  @override
  List<Object?> get props => [
    callbackUrl,
    minSendableMsat,
    maxSendableMsat,
    allowsNostr,
    nostrPubkey,
    commentAllowed,
  ];
}

/// Exception thrown during LNURL-pay resolution or invoice verification.
class LnurlZapException implements Exception {
  /// Creates an [LnurlZapException].
  const LnurlZapException(this.message, [this.cause]);

  /// Human-readable reason.
  final String message;

  /// Optional underlying error.
  final Object? cause;

  @override
  String toString() => cause == null
      ? 'LnurlZapException: $message'
      : 'LnurlZapException: $message ($cause)';
}

/// Resolves a `lud16` (`name@domain`) address into its `https://` LNURL-pay
/// endpoint URL.
String resolveLud16Url(
  String lud16, {
  bool allowInsecureLocalhost = false,
}) {
  final trimmed = lud16.trim();
  final parts = trimmed.split('@');
  if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
    throw const LnurlZapException('Invalid lud16 Lightning address');
  }
  final name = parts[0];
  final domain = parts[1].toLowerCase();
  if (name.contains('/') ||
      name.contains('?') ||
      name.contains('#') ||
      name == '.' ||
      name == '..') {
    throw const LnurlZapException('Invalid lud16 username segment');
  }
  final scheme =
      allowInsecureLocalhost &&
          (domain == 'localhost' ||
              domain.startsWith('localhost:') ||
              domain == '127.0.0.1' ||
              domain.startsWith('127.0.0.1:'))
      ? 'http'
      : 'https';
  final uri = Uri.tryParse(
    '$scheme://$domain/.well-known/lnurlp/${Uri.encodeComponent(name)}',
  );
  if (uri == null ||
      !uri.hasAuthority ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    throw const LnurlZapException('Invalid lud16 host');
  }
  return uri.toString();
}

const _bech32Charset = 'qpzry9x8gf2tvdw0s3jn54khce6mua7l';
const _bech32Generators = <int>[
  0x3b6a57b2,
  0x26508e6d,
  0x1ea119fa,
  0x3d4233dd,
  0x2a1462b3,
];

/// Decodes a Bech32 `lud06` (`lnurl1...`) string into its validated `https://`
/// URL.
String decodeLud06Url(
  String lud06, {
  bool allowInsecureLocalhost = false,
}) {
  final trimmed = lud06.trim();
  if (trimmed.isEmpty) {
    throw const LnurlZapException('Empty lud06 string');
  }
  final hasLower = trimmed.contains(RegExp('[a-z]'));
  final hasUpper = trimmed.contains(RegExp('[A-Z]'));
  if (hasLower && hasUpper) {
    throw const LnurlZapException('Mixed-case lud06 Bech32 string');
  }
  final lower = trimmed.toLowerCase();
  final sep = lower.lastIndexOf('1');
  if (sep <= 0 || lower.substring(0, sep) != 'lnurl') {
    throw const LnurlZapException('lud06 must start with lnurl1');
  }
  final dataPart = lower.substring(sep + 1);
  if (dataPart.length < 7) {
    throw const LnurlZapException('lud06 Bech32 payload too short');
  }
  final words = List<int>.filled(dataPart.length, 0);
  for (var i = 0; i < dataPart.length; i++) {
    final idx = _bech32Charset.indexOf(dataPart[i]);
    if (idx < 0) {
      throw const LnurlZapException('Invalid Bech32 character in lud06');
    }
    words[i] = idx;
  }
  if (!_verifyBech32('lnurl', words)) {
    throw const LnurlZapException('Invalid lud06 Bech32 checksum');
  }
  final payloadWords = words.sublist(0, words.length - 6);
  final bytes = _convert5To8Bits(payloadWords);
  final url = utf8.decode(bytes);
  return _validateEndpointUrl(
    url,
    allowInsecureLocalhost: allowInsecureLocalhost,
  );
}

/// Pure-Dart LNURL-pay & NIP-57 client.
class LnurlZapClient {
  /// Creates an [LnurlZapClient].
  LnurlZapClient({
    http.Client? httpClient,
    bool allowInsecureLocalhost = false,
    Duration timeout = const Duration(seconds: 20),
  }) : _httpClient = httpClient ?? http.Client(),
       _ownsClient = httpClient == null,
       _allowInsecureLocalhost = allowInsecureLocalhost,
       _timeout = timeout;

  final http.Client _httpClient;
  final bool _ownsClient;
  final bool _allowInsecureLocalhost;
  final Duration _timeout;

  /// Resolves LNURL-pay metadata directly from [lud16] or [lud06].
  Future<({String endpointUrl, LnurlPayMetadata metadata})> fetchPayMetadata({
    String? lud16,
    String? lud06,
  }) async {
    final String endpointUrl;
    if (lud16 != null && lud16.trim().isNotEmpty) {
      endpointUrl = resolveLud16Url(
        lud16,
        allowInsecureLocalhost: _allowInsecureLocalhost,
      );
    } else if (lud06 != null && lud06.trim().isNotEmpty) {
      endpointUrl = decodeLud06Url(
        lud06,
        allowInsecureLocalhost: _allowInsecureLocalhost,
      );
    } else {
      throw const LnurlZapException('Recipient has neither lud16 nor lud06');
    }

    final json = await _getJson(endpointUrl);
    final callback = json['callback'];
    final minSendable = json['minSendable'];
    final maxSendable = json['maxSendable'];
    if (callback is! String || minSendable is! int || maxSendable is! int) {
      throw const LnurlZapException(
        'LNURL-pay response missing required fields',
      );
    }
    final validatedCallback = _validateEndpointUrl(
      callback,
      allowInsecureLocalhost: _allowInsecureLocalhost,
    );
    final rawNostrPubkey = json['nostrPubkey'];
    final nostrPubkey =
        rawNostrPubkey is String &&
            rawNostrPubkey.trim().length == 64 &&
            isValidHex(rawNostrPubkey.trim().toLowerCase())
        ? rawNostrPubkey.trim().toLowerCase()
        : null;
    final commentAllowed = json['commentAllowed'] is int
        ? json['commentAllowed'] as int
        : 0;

    return (
      endpointUrl: endpointUrl,
      metadata: LnurlPayMetadata(
        callbackUrl: validatedCallback,
        minSendableMsat: minSendable,
        maxSendableMsat: maxSendable,
        allowsNostr: json['allowsNostr'] == true && nostrPubkey != null,
        nostrPubkey: nostrPubkey,
        commentAllowed: commentAllowed < 0 ? 0 : commentAllowed,
      ),
    );
  }

  /// Requests a BOLT11 invoice from `metadata.callbackUrl` for exact
  /// [amountSats] and verifies the decoded BOLT11 invoice amount matches
  /// [amountSats] before returning it.
  Future<({String bolt11, Bolt11Invoice decoded})> requestVerifiedInvoice({
    required LnurlPayMetadata metadata,
    required int amountSats,
    Event? signedZapRequest9734,
    String comment = '',
  }) async {
    if (amountSats <= 0) {
      throw const LnurlZapException('Zap amount must be positive');
    }
    final amountMsat = amountSats * 1000;
    if (amountMsat < metadata.minSendableMsat ||
        amountMsat > metadata.maxSendableMsat) {
      throw LnurlZapException(
        'Amount $amountSats sats outside LNURL sendable range',
      );
    }

    final sep = metadata.callbackUrl.contains('?') ? '&' : '?';
    final params = <String>[
      'amount=${Uri.encodeQueryComponent('$amountMsat')}',
    ];
    String? zapRequestJson;
    if (signedZapRequest9734 != null && metadata.allowsNostr) {
      zapRequestJson = jsonEncode(signedZapRequest9734.toJson());
      params.add('nostr=${Uri.encodeQueryComponent(zapRequestJson)}');
      final lnurl = signedZapRequest9734.tags
          .where((tag) => tag.length >= 2 && tag.first == 'lnurl')
          .map((tag) => tag[1])
          .firstOrNull;
      if (lnurl != null) {
        params.add('lnurl=${Uri.encodeQueryComponent(lnurl)}');
      }
    } else if (comment.isNotEmpty && metadata.commentAllowed > 0) {
      final clipped = comment.length > metadata.commentAllowed
          ? comment.substring(0, metadata.commentAllowed)
          : comment;
      params.add('comment=${Uri.encodeQueryComponent(clipped)}');
    }

    final callbackUri = '${metadata.callbackUrl}$sep${params.join('&')}';
    final json = await _getJson(callbackUri);
    if (json['status'] == 'ERROR') {
      final reason = json['reason'] is String
          ? json['reason'] as String
          : 'LNURL callback returned ERROR';
      throw LnurlZapException(reason);
    }
    final pr = json['pr'];
    if (pr is! String || pr.trim().isEmpty) {
      throw const LnurlZapException('LNURL callback missing BOLT11 pr');
    }
    final Bolt11Invoice decoded;
    try {
      decoded = decodeBolt11Invoice(pr);
    } on CashuException catch (error) {
      throw LnurlZapException('LNURL returned malformed BOLT11 invoice', error);
    }
    if (!decoded.matchesExactSats(amountSats)) {
      throw LnurlZapException(
        'LNURL invoice amount does not match requested $amountSats sats',
      );
    }
    if (zapRequestJson != null &&
        decoded.descriptionHashHex != _descriptionHash(zapRequestJson)) {
      throw const LnurlZapException(
        'Invoice description hash does not match the signed zap request',
      );
    }
    return (bolt11: pr.trim(), decoded: decoded);
  }

  /// Closes owned HTTP resources.
  void close() {
    if (_ownsClient) {
      _httpClient.close();
    }
  }

  Future<Map<String, dynamic>> _getJson(String url) async {
    final uri = Uri.parse(url);
    final request = http.Request('GET', uri)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    final http.Response response;
    try {
      final streamed = await _httpClient.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed).timeout(_timeout);
    } on Object catch (error) {
      throw LnurlZapException('LNURL request failed', error);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw LnurlZapException('LNURL returned HTTP ${response.statusCode}');
    }
    try {
      final raw = jsonDecode(response.body);
      if (raw is! Map<String, dynamic>) {
        throw const LnurlZapException('LNURL response is not a JSON object');
      }
      return raw;
    } on FormatException catch (error) {
      throw LnurlZapException('LNURL response is not valid JSON', error);
    }
  }
}

/// Builds an unsigned NIP-57 kind `9734` zap request event (never published
/// directly to relays; sent only to the recipient's LNURL callback).
Event buildUnsignedZapRequest9734({
  required String senderPubkey,
  required ZapTarget target,
  required int amountSats,
  required List<String> relays,
  String comment = '',
  String? lnurl,
}) {
  final amountMsat = amountSats * 1000;
  final tags = <List<String>>[
    if (relays.isNotEmpty) <String>['relays', ...relays],
    <String>['amount', amountMsat.toString()],
    if (lnurl != null && lnurl.isNotEmpty) <String>['lnurl', lnurl],
    <String>['p', target.recipientPubkey.toLowerCase()],
    if (target.videoEventId != null && target.videoEventId!.isNotEmpty)
      <String>['e', target.videoEventId!.toLowerCase()],
    if (target.videoAddressableCoord != null &&
        target.videoAddressableCoord!.isNotEmpty)
      <String>['a', target.videoAddressableCoord!],
    if (target.videoKind != null) <String>['k', target.videoKind.toString()],
  ];
  return Event(
    senderPubkey.toLowerCase(),
    WalletKind.zapRequest,
    tags,
    comment,
  );
}

/// Verifies a NIP-57 kind `9735` zap receipt event against its embedded `9734`
/// zap request and BOLT11 invoice amount.
///
/// Never trusts raw `amount` tags without verifying:
/// 1. `9735` itself has a valid NIP-01 ID and signature (and matches
///    [expectedLnurlPubkey] if supplied).
/// 2. Embedded `description` tag parses as a valid, signed kind `9734` event.
/// 3. `bolt11` tag decodes to a BOLT11 invoice whose amount matches the
///    embedded `9734` `amount` tag (if present) and whose description hash
///    matches `sha256(utf8(description))`.
VerifiedZapReceipt? verifyZapReceipt9735(
  Event receipt, {
  String? expectedLnurlPubkey,
}) {
  if (receipt.kind != WalletKind.zapReceipt) return null;
  if (!receipt.isValid || !(receipt.hasVerifiedSignature || receipt.isSigned)) {
    return null;
  }
  if (expectedLnurlPubkey != null &&
      receipt.pubkey.toLowerCase() != expectedLnurlPubkey.toLowerCase()) {
    return null;
  }

  String? bolt11Raw;
  String? descriptionRaw;
  for (final tag in receipt.tags) {
    if (tag.length < 2) continue;
    if (tag[0] == 'bolt11') bolt11Raw = tag[1];
    if (tag[0] == 'description') descriptionRaw = tag[1];
  }
  if (bolt11Raw == null || descriptionRaw == null) return null;

  final Bolt11Invoice invoice;
  try {
    invoice = decodeBolt11Invoice(bolt11Raw);
  } on CashuException {
    return null;
  }
  final amountSats = invoice.amountSats;
  if (amountSats == null || amountSats <= 0) return null;

  if (invoice.descriptionHashHex != _descriptionHash(descriptionRaw)) {
    return null;
  }

  final Event zapRequest;
  try {
    final decoded = jsonDecode(descriptionRaw);
    if (decoded is! Map<String, dynamic>) return null;
    zapRequest = Event.fromJson(decoded);
  } on Object {
    return null;
  }
  if (zapRequest.kind != WalletKind.zapRequest) return null;
  if (!zapRequest.isValid ||
      !(zapRequest.hasVerifiedSignature || zapRequest.isSigned)) {
    return null;
  }

  String? recipientPubkey;
  String? targetEventId;
  String? targetAddress;
  int? requestedMsat;

  for (final tag in zapRequest.tags) {
    if (tag.length < 2) continue;
    switch (tag[0]) {
      case 'p':
        recipientPubkey ??= tag[1].toLowerCase();
      case 'e':
        targetEventId ??= tag[1].toLowerCase();
      case 'a':
        targetAddress ??= tag[1];
      case 'amount':
        requestedMsat ??= int.tryParse(tag[1]);
    }
  }
  if (recipientPubkey == null) return null;
  if (requestedMsat != null && invoice.amountMsat != requestedMsat) {
    return null;
  }

  return VerifiedZapReceipt(
    eventId: receipt.id,
    rail: ZapRail.lightningMelt,
    senderPubkey: zapRequest.pubkey,
    recipientPubkey: recipientPubkey,
    amountSats: amountSats,
    createdAt: receipt.createdAt,
    comment: zapRequest.content,
    targetEventId: targetEventId,
    targetAddress: targetAddress,
  );
}

String _descriptionHash(String description) =>
    bytesToHex(sha256Bytes(Uint8List.fromList(utf8.encode(description))));

String _validateEndpointUrl(
  String rawUrl, {
  required bool allowInsecureLocalhost,
}) {
  final uri = Uri.tryParse(rawUrl.trim());
  if (uri == null || !uri.hasAuthority || uri.host.isEmpty) {
    throw const LnurlZapException('Invalid LNURL URL');
  }
  if (uri.userInfo.isNotEmpty || uri.hasFragment) {
    throw const LnurlZapException(
      'LNURL URL must not have credentials/fragment',
    );
  }
  final scheme = uri.scheme.toLowerCase();
  final host = uri.host.toLowerCase();
  final isLocal = host == 'localhost' || host == '127.0.0.1';
  if (scheme == 'https' ||
      (allowInsecureLocalhost && scheme == 'http' && isLocal)) {
    return uri.toString();
  }
  throw const LnurlZapException('LNURL URL must use https');
}

bool _verifyBech32(String hrp, List<int> data) {
  final values = <int>[
    for (var i = 0; i < hrp.length; i++) hrp.codeUnitAt(i) >> 5,
    0,
    for (var i = 0; i < hrp.length; i++) hrp.codeUnitAt(i) & 31,
    ...data,
  ];
  var chk = 1;
  for (final value in values) {
    final top = chk >> 25;
    chk = ((chk & 0x1ffffff) << 5) ^ value;
    for (var i = 0; i < 5; i++) {
      if (((top >> i) & 1) != 0) {
        chk ^= _bech32Generators[i];
      }
    }
  }
  return chk == 1;
}

Uint8List _convert5To8Bits(List<int> words) {
  final out = <int>[];
  var acc = 0;
  var bits = 0;
  for (final w in words) {
    acc = (acc << 5) | w;
    bits += 5;
    while (bits >= 8) {
      bits -= 8;
      out.add((acc >> bits) & 0xff);
    }
  }
  if (bits >= 5 || ((acc << (8 - bits)) & 0xff) != 0) {
    throw const LnurlZapException('Invalid lud06 Bech32 bit padding');
  }
  return Uint8List.fromList(out);
}
