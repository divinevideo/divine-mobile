// ABOUTME: Pure-Dart HTTP client for Cashu mint endpoints (NUT-00 to NUT-07).
// ABOUTME: Enforces URL normalization, D12 guards, and NUT-11 wire format.

import 'dart:convert';

import 'package:cashu_client/src/codecs/bolt11_decoder.dart';
import 'package:cashu_client/src/codecs/cashu_json.dart';
import 'package:cashu_client/src/codecs/mint_url.dart';
import 'package:cashu_client/src/crypto/hex_utils.dart';
import 'package:cashu_client/src/crypto/keyset_id.dart';
import 'package:cashu_client/src/crypto/p2pk.dart';
import 'package:cashu_client/src/crypto/secp256k1_utils.dart';
import 'package:cashu_client/src/exceptions/cashu_exception.dart';
import 'package:cashu_client/src/models/blind_signature.dart';
import 'package:cashu_client/src/models/blinded_message.dart';
import 'package:cashu_client/src/models/cashu_proof.dart';
import 'package:cashu_client/src/models/keyset.dart';
import 'package:cashu_client/src/models/mint_info.dart';
import 'package:cashu_client/src/models/mint_quote.dart';
import 'package:http/http.dart' as http;

/// Pure-Dart HTTP client for a single Cashu mint (NUT-00 through NUT-07).
class CashuMintClient {
  /// Creates a [CashuMintClient] targeting [mintUrl].
  ///
  /// Normalizes [mintUrl] immediately via [normalizeMintUrl] and throws
  /// [InvalidMintUrlException] if invalid.
  CashuMintClient(
    String mintUrl, {
    http.Client? httpClient,
    bool allowInsecureLocalhost = false,
    Duration timeout = const Duration(seconds: 60),
    Duration meltTimeout = const Duration(minutes: 5),
  }) : mintUrl = normalizeMintUrl(
         mintUrl,
         allowInsecureLocalhost: allowInsecureLocalhost,
       ),
       _httpClient = httpClient ?? http.Client(),
       _ownsHttpClient = httpClient == null,
       _timeout = timeout,
       _meltTimeout = meltTimeout;

  /// Normalized mint base URL (no trailing slash).
  final String mintUrl;

  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final Duration _timeout;
  final Duration _meltTimeout;

  static const Map<String, String> _jsonHeaders = <String, String>{
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  /// Fetches mint capabilities (`GET /v1/info`, NUT-06).
  Future<MintInfo> getInfo() async {
    final json = await _getJson('/v1/info');
    return _parseModel('/v1/info', () => MintInfo.fromJson(json));
  }

  /// Fetches all keyset metadata (`GET /v1/keysets`, NUT-02).
  Future<List<CashuKeysetInfo>> getKeysets() async {
    final json = await _getJson('/v1/keysets');
    final rawKeysets = json['keysets'];
    if (rawKeysets is! List) {
      throw const CashuMintHttpException(
        'Mint /v1/keysets response missing keysets array',
      );
    }
    return _parseObjectList(
      rawKeysets,
      '/v1/keysets',
      CashuKeysetInfo.fromJson,
    );
  }

  /// Returns active keysets for [unit] that satisfy the D12 version guard
  /// (`00` or `01` keyset version bytes only).
  Future<List<CashuKeysetInfo>> getSupportedActiveKeysets({
    String unit = 'sat',
  }) async {
    final normalizedUnit = unit.toLowerCase();
    final keysets = await getKeysets();
    return List<CashuKeysetInfo>.unmodifiable(
      keysets.where(
        (keyset) =>
            keyset.active &&
            keyset.unit == normalizedUnit &&
            isSupportedKeysetId(keyset.id),
      ),
    );
  }

  /// Fetches mint public keys (`GET /v1/keys` or `GET /v1/keys/{keysetId}`,
  /// NUT-01).
  ///
  /// Returns supported keysets only, checking their IDs against the returned
  /// public keys and, for v2, the metadata in the NUT-01 response. A mint
  /// must include any metadata needed to reproduce its ID. When [keysetId]
  /// is provided, the response must contain exactly that keyset.
  Future<List<CashuKeysetKeys>> getKeys({String? keysetId}) async {
    final requestedId = keysetId == null
        ? null
        : assertSupportedKeysetId(keysetId);
    final path = requestedId == null
        ? '/v1/keys'
        : '/v1/keys/${Uri.encodeComponent(requestedId)}';
    final json = await _getJson(path);
    final rawKeysets = json['keysets'];
    if (rawKeysets is! List) {
      throw const CashuMintHttpException(
        'Mint /v1/keys response missing keysets array',
      );
    }
    if (requestedId != null && rawKeysets.length != 1) {
      throw const CashuMintHttpException('Expected a single mint keyset');
    }
    final keysets = <CashuKeysetKeys>[];
    for (final item in rawKeysets) {
      if (item is! Map<String, dynamic> || item['id'] is! String) {
        throw const CashuMintHttpException('Invalid mint keyset response');
      }
      final id = (item['id'] as String).toLowerCase();
      if (requestedId != null && id != requestedId) {
        throw const CashuMintHttpException('Unexpected mint keyset ID');
      }
      if (!isSupportedKeysetId(id)) continue;
      keysets.add(_parseVerifiedKeyset(item));
    }
    return List<CashuKeysetKeys>.unmodifiable(keysets);
  }

  CashuKeysetKeys _parseVerifiedKeyset(Map<String, dynamic> json) {
    try {
      final keyset = CashuKeysetKeys.fromJson(json);
      final allKeys = keyset.keysForIdDerivation;
      if (allKeys.isEmpty) {
        throw const FormatException('Empty mint keyset');
      }
      for (final key in allKeys.values) {
        if (key.length != 66) {
          throw const FormatException('Expected compressed mint key');
        }
        decodeSecp256k1PointHex(key);
      }

      final String derivedId;
      if (keyset.id.startsWith('00')) {
        derivedId = deriveKeysetIdV1FromAmounts(allKeys);
      } else {
        final fee = json['input_fee_ppk'];
        final expiry = json['final_expiry'];
        if ((fee != null && (fee is! int || fee < 0)) ||
            (expiry != null && (expiry is! int || expiry < 0))) {
          throw const FormatException('Invalid v2 mint keyset metadata');
        }
        derivedId = deriveKeysetIdV2FromAmounts(
          keys: allKeys,
          unit: keyset.unit,
          inputFeePpk: fee is int ? fee : 0,
          finalExpiry: expiry as int?,
        );
      }
      if (keyset.id != derivedId) {
        throw const CashuMintHttpException(
          'Mint keys do not match their keyset ID',
        );
      }
      return keyset;
    } on FormatException {
      throw const CashuMintHttpException('Invalid mint keyset response');
    }
  }

  /// Requests a Lightning mint quote (`POST /v1/mint/quote/bolt11`, NUT-04 +
  /// optional NUT-20 [pubkey] lock).
  Future<MintQuote> requestMintQuote({
    required int amount,
    String unit = 'sat',
    String? pubkey,
  }) async {
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'Must be positive');
    }
    final normalizedUnit = unit.toLowerCase();
    final json = await _postJson('/v1/mint/quote/bolt11', <String, dynamic>{
      'amount': amount,
      'unit': normalizedUnit,
      if (pubkey != null) 'pubkey': normalizeP2pkLockPubkey(pubkey),
    });
    final quote = _parseModel(
      '/v1/mint/quote/bolt11',
      () => MintQuote.fromJson(json),
    );
    _verifyMintQuoteInvoiceAmount(
      quote,
      expectedAmount: amount,
      fallbackUnit: normalizedUnit,
    );
    return quote;
  }

  /// Checks a Lightning mint quote state (`GET /v1/mint/quote/bolt11/{quote}`,
  /// NUT-04 + NUT-20).
  Future<MintQuote> checkMintQuote(String quoteId) async {
    final path = '/v1/mint/quote/bolt11/${Uri.encodeComponent(quoteId)}';
    final json = await _getJson(path);
    final quote = _parseModel(path, () => MintQuote.fromJson(json));
    _verifyMintQuoteInvoiceAmount(quote);
    return quote;
  }

  /// Mints blind signatures for a paid quote (`POST /v1/mint/bolt11`, NUT-04 +
  /// optional NUT-20 [signature]).
  ///
  /// Validates all output keyset IDs against Decision D12 (`00`/`01` only).
  Future<List<BlindSignature>> mintTokens({
    required String quoteId,
    required List<BlindedMessage> outputs,
    String? signature,
  }) async {
    _validateOutputs(outputs, blank: false);
    String? normalizedSignature;
    if (signature != null) {
      normalizedSignature = signature.trim().toLowerCase();
      if (normalizedSignature.length != 128 ||
          !isValidHex(normalizedSignature)) {
        throw const CashuP2pkException(
          'NUT-20 mint signature must be 64-byte hex',
        );
      }
    }
    final json = await _postJson('/v1/mint/bolt11', <String, dynamic>{
      'quote': quoteId,
      'outputs': outputs.map((o) => o.toJson()).toList(),
      'signature': ?normalizedSignature,
    });
    return _parseSignatures(json, '/v1/mint/bolt11');
  }

  /// Requests a Lightning melt quote (`POST /v1/melt/quote/bolt11`, NUT-05).
  Future<MeltQuote> requestMeltQuote({
    required String request,
    String unit = 'sat',
  }) async {
    final json = await _postJson('/v1/melt/quote/bolt11', <String, dynamic>{
      'request': request,
      'unit': unit.toLowerCase(),
    });
    return _parseModel('/v1/melt/quote/bolt11', () => MeltQuote.fromJson(json));
  }

  /// Checks a Lightning melt quote state (`GET /v1/melt/quote/bolt11/{quote}`,
  /// NUT-05).
  Future<MeltQuote> checkMeltQuote(String quoteId) async {
    final path = '/v1/melt/quote/bolt11/${Uri.encodeComponent(quoteId)}';
    final json = await _getJson(path);
    return _parseModel(path, () => MeltQuote.fromJson(json));
  }

  /// Melts [inputs] to pay [quoteId] (`POST /v1/melt/bolt11`, NUT-05 + NUT-08).
  ///
  /// Validates every input and output keyset ID against Decision D12
  /// (`00`/`01` only) and serializes inputs via [CashuProof.toMintJson]
  /// (stripping `dleq` and encoding `witness` as a JSON string per NUT-11).
  /// Each change output must have amount zero.
  Future<MeltQuote> meltTokens({
    required String quoteId,
    required List<CashuProof> inputs,
    List<BlindedMessage> outputs = const <BlindedMessage>[],
  }) async {
    for (final input in inputs) {
      assertSupportedKeysetId(input.id);
    }
    _validateOutputs(outputs, blank: true);
    final body = <String, dynamic>{
      'quote': quoteId,
      'inputs': inputs.map((p) => p.toMintJson()).toList(),
      if (outputs.isNotEmpty)
        'outputs': outputs.map((o) => o.toJson()).toList(),
    };
    final json = await _postJson(
      '/v1/melt/bolt11',
      body,
      timeoutOverride: _meltTimeout,
    );
    return _parseModel('/v1/melt/bolt11', () => MeltQuote.fromJson(json));
  }

  /// Swaps [inputs] for fresh blind signatures on [outputs] (`POST /v1/swap`,
  /// NUT-03).
  ///
  /// Validates every input and output keyset ID against Decision D12
  /// (`00`/`01` only) and serializes inputs via [CashuProof.toMintJson]
  /// (stripping `dleq` and encoding `witness` as a JSON string per NUT-11).
  Future<List<BlindSignature>> swap({
    required List<CashuProof> inputs,
    required List<BlindedMessage> outputs,
  }) async {
    for (final input in inputs) {
      assertSupportedKeysetId(input.id);
    }
    _validateOutputs(outputs, blank: false);
    final json = await _postJson('/v1/swap', <String, dynamic>{
      'inputs': inputs.map((p) => p.toMintJson()).toList(),
      'outputs': outputs.map((o) => o.toJson()).toList(),
    });
    return _parseSignatures(json, '/v1/swap');
  }

  void _validateOutputs(List<BlindedMessage> outputs, {required bool blank}) {
    for (final output in outputs) {
      assertSupportedKeysetId(output.id);
      if (blank ? output.amount != 0 : output.amount <= 0) {
        throw ArgumentError.value(
          output.amount,
          'output.amount',
          blank ? 'Melt change outputs must be blank' : 'Must be positive',
        );
      }
    }
  }

  /// Checks proof spendability states (`POST /v1/checkstate`, NUT-07) using
  /// compressed `Y = hash_to_curve(secret)` hex points.
  Future<List<ProofStateCheck>> checkProofStates(List<String> ys) async {
    final json = await _postJson('/v1/checkstate', <String, dynamic>{
      'Ys': ys.map((y) => y.toLowerCase()).toList(),
    });
    final rawStates = json['states'];
    if (rawStates is! List) {
      throw const CashuMintHttpException(
        'Mint /v1/checkstate response missing states array',
      );
    }
    return _parseObjectList(
      rawStates,
      '/v1/checkstate',
      ProofStateCheck.fromJson,
    );
  }

  /// Restores previously issued blind signatures for [outputs]
  /// (`POST /v1/restore`, NUT-09).
  ///
  /// Sends all [outputs] in a single call and intentionally does not gate on
  /// active keyset state so rotated keysets remain recoverable.
  Future<RestoreResult> restore(List<BlindedMessage> outputs) async {
    if (outputs.isEmpty) {
      throw ArgumentError.value(outputs, 'outputs', 'Must not be empty');
    }
    final json = await _postJson('/v1/restore', <String, dynamic>{
      'outputs': outputs.map((o) => o.toJson()).toList(),
    });
    final rawOutputs = json['outputs'];
    final rawSignatures = json['signatures'];
    if (rawOutputs is! List || rawSignatures is! List) {
      throw const CashuMintHttpException(
        'Mint /v1/restore response missing outputs or signatures array',
      );
    }
    if (rawOutputs.length != rawSignatures.length) {
      throw const CashuMintHttpException(
        'Mint /v1/restore outputs and signatures length mismatch',
      );
    }
    final parsedOutputs = _parseObjectList(
      rawOutputs,
      '/v1/restore',
      BlindedMessage.fromJson,
    );
    final parsedSignatures = _parseObjectList(
      rawSignatures,
      '/v1/restore',
      BlindSignature.fromJson,
    );
    return RestoreResult(outputs: parsedOutputs, signatures: parsedSignatures);
  }

  /// Closes the underlying [http.Client] if owned by this instance.
  void close() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }

  Future<Map<String, dynamic>> _getJson(String path) async {
    final uri = Uri.parse('$mintUrl$path');
    final request = http.Request('GET', uri)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    final http.Response response;
    try {
      final streamed = await _httpClient.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed).timeout(_timeout);
    } on Object catch (error) {
      throw CashuMintHttpException('GET $path failed', cause: error);
    }
    return _decodeResponse(path, response);
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> body, {
    Duration? timeoutOverride,
  }) async {
    final effectiveTimeout = timeoutOverride ?? _timeout;
    final uri = Uri.parse('$mintUrl$path');
    final request = http.Request('POST', uri)
      ..followRedirects = false
      ..headers.addAll(_jsonHeaders)
      ..body = jsonEncode(body);
    final http.Response response;
    try {
      final streamed = await _httpClient
          .send(request)
          .timeout(effectiveTimeout);
      response = await http.Response.fromStream(
        streamed,
      ).timeout(effectiveTimeout);
    } on Object catch (error) {
      throw CashuMintHttpException('POST $path failed', cause: error);
    }
    return _decodeResponse(path, response);
  }

  void _verifyMintQuoteInvoiceAmount(
    MintQuote quote, {
    int? expectedAmount,
    String? fallbackUnit,
  }) {
    final unit = (quote.unit ?? fallbackUnit ?? 'sat').toLowerCase();
    if (fallbackUnit != null && unit != fallbackUnit) {
      throw const CashuMintHttpException(
        'Mint quote unit does not match the requested unit',
      );
    }
    if (expectedAmount != null &&
        quote.amount != null &&
        quote.amount != expectedAmount) {
      throw const CashuMintHttpException(
        'Mint quote amount does not match the requested amount',
      );
    }
    if (unit != 'sat' && unit != 'msat') return;
    final quoteAmount = expectedAmount ?? quote.amount;
    if (quoteAmount == null) return;
    final Bolt11Invoice invoice;
    try {
      invoice = decodeBolt11Invoice(quote.request);
    } on CashuException catch (error) {
      throw CashuMintHttpException(
        'Mint quote returned invalid BOLT11 invoice',
        cause: error,
      );
    }
    final expectedMsat = unit == 'sat' ? quoteAmount * 1000 : quoteAmount;
    if (invoice.amountMsat != expectedMsat) {
      throw const CashuMintHttpException(
        'Mint quote invoice amount does not match the quote',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(String path, http.Response response) {
    Map<String, dynamic>? decoded;
    if (response.bodyBytes.isNotEmpty) {
      try {
        final raw = decodeCashuJson(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } on FormatException {
        decoded = null;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final rawDetail = decoded?['detail'];
      final rawCode = decoded?['code'];
      final detail = rawDetail is String ? rawDetail : null;
      final code = rawCode is int ? rawCode : null;
      throw CashuMintHttpException(
        detail ?? 'Mint $path returned HTTP ${response.statusCode}',
        statusCode: response.statusCode,
        mintErrorCode: code,
        detail: detail,
      );
    }

    if (decoded == null) {
      throw CashuMintHttpException(
        'Mint $path returned non-object JSON body',
        statusCode: response.statusCode,
      );
    }
    return decoded;
  }

  List<BlindSignature> _parseSignatures(
    Map<String, dynamic> json,
    String path,
  ) {
    final rawSigs = json['signatures'];
    if (rawSigs is! List) {
      throw CashuMintHttpException(
        'Mint $path response missing signatures array',
      );
    }
    return _parseObjectList(rawSigs, path, BlindSignature.fromJson);
  }

  T _parseModel<T>(String path, T Function() parse) {
    try {
      return parse();
    } on FormatException catch (error) {
      throw CashuMintHttpException(
        'Mint $path returned malformed JSON payload',
        cause: error,
      );
    }
  }

  List<T> _parseObjectList<T>(
    List<dynamic> items,
    String path,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final parsed = <T>[];
    for (final item in items) {
      if (item is! Map<String, dynamic>) {
        throw CashuMintHttpException(
          'Mint $path returned non-object entry in list',
        );
      }
      parsed.add(_parseModel(path, () => fromJson(item)));
    }
    return List<T>.unmodifiable(parsed);
  }
}
