// ABOUTME: Pure-Dart HTTP client for Cashu mint endpoints (NUT-00 to NUT-07).
// ABOUTME: Enforces URL normalization, D12 guards, and NUT-11 wire format.

import 'dart:convert';

import 'package:cashu_client/src/codecs/mint_url.dart';
import 'package:cashu_client/src/crypto/keyset_id.dart';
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
    Duration timeout = const Duration(seconds: 15),
  }) : mintUrl = normalizeMintUrl(
         mintUrl,
         allowInsecureLocalhost: allowInsecureLocalhost,
       ),
       _httpClient = httpClient ?? http.Client(),
       _ownsHttpClient = httpClient == null,
       _timeout = timeout;

  /// Normalized mint base URL (no trailing slash).
  final String mintUrl;

  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final Duration _timeout;

  static const Map<String, String> _jsonHeaders = <String, String>{
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  /// Fetches mint capabilities (`GET /v1/info`, NUT-06).
  Future<MintInfo> getInfo() async {
    final json = await _getJson('/v1/info');
    return MintInfo.fromJson(json);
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
    return List<CashuKeysetInfo>.unmodifiable(
      rawKeysets.map(
        (item) => CashuKeysetInfo.fromJson(item as Map<String, dynamic>),
      ),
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
  /// When [keysetId] is provided, validates it with [assertSupportedKeysetId]
  /// before contacting the mint.
  Future<List<CashuKeysetKeys>> getKeys({String? keysetId}) async {
    final String path;
    if (keysetId != null) {
      final validated = assertSupportedKeysetId(keysetId);
      path = '/v1/keys/${Uri.encodeComponent(validated)}';
    } else {
      path = '/v1/keys';
    }
    final json = await _getJson(path);
    final rawKeysets = json['keysets'];
    if (rawKeysets is! List) {
      throw const CashuMintHttpException(
        'Mint /v1/keys response missing keysets array',
      );
    }
    return List<CashuKeysetKeys>.unmodifiable(
      rawKeysets.map(
        (item) => CashuKeysetKeys.fromJson(item as Map<String, dynamic>),
      ),
    );
  }

  /// Requests a Lightning mint quote (`POST /v1/mint/quote/bolt11`, NUT-04).
  Future<MintQuote> requestMintQuote({
    required int amount,
    String unit = 'sat',
  }) async {
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'Must be positive');
    }
    final json = await _postJson(
      '/v1/mint/quote/bolt11',
      <String, dynamic>{
        'amount': amount,
        'unit': unit.toLowerCase(),
      },
    );
    return MintQuote.fromJson(json);
  }

  /// Checks a Lightning mint quote state (`GET /v1/mint/quote/bolt11/{quote}`,
  /// NUT-04).
  Future<MintQuote> checkMintQuote(String quoteId) async {
    final json = await _getJson(
      '/v1/mint/quote/bolt11/${Uri.encodeComponent(quoteId)}',
    );
    return MintQuote.fromJson(json);
  }

  /// Mints blind signatures for a paid quote (`POST /v1/mint/bolt11`, NUT-04).
  ///
  /// Validates all output keyset IDs against Decision D12 (`00`/`01` only).
  Future<List<BlindSignature>> mintTokens({
    required String quoteId,
    required List<BlindedMessage> outputs,
  }) async {
    for (final output in outputs) {
      assertSupportedKeysetId(output.id);
    }
    final json = await _postJson(
      '/v1/mint/bolt11',
      <String, dynamic>{
        'quote': quoteId,
        'outputs': outputs.map((o) => o.toJson()).toList(),
      },
    );
    return _parseSignatures(json, '/v1/mint/bolt11');
  }

  /// Requests a Lightning melt quote (`POST /v1/melt/quote/bolt11`, NUT-05).
  Future<MeltQuote> requestMeltQuote({
    required String request,
    String unit = 'sat',
  }) async {
    final json = await _postJson(
      '/v1/melt/quote/bolt11',
      <String, dynamic>{
        'request': request,
        'unit': unit.toLowerCase(),
      },
    );
    return MeltQuote.fromJson(json);
  }

  /// Checks a Lightning melt quote state (`GET /v1/melt/quote/bolt11/{quote}`,
  /// NUT-05).
  Future<MeltQuote> checkMeltQuote(String quoteId) async {
    final json = await _getJson(
      '/v1/melt/quote/bolt11/${Uri.encodeComponent(quoteId)}',
    );
    return MeltQuote.fromJson(json);
  }

  /// Melts [inputs] to pay [quoteId] (`POST /v1/melt/bolt11`, NUT-05 + NUT-08).
  ///
  /// Validates every input and output keyset ID against Decision D12
  /// (`00`/`01` only) and serializes inputs via [CashuProof.toMintJson]
  /// (stripping `dleq` and encoding `witness` as a JSON string per NUT-11).
  Future<MeltQuote> meltTokens({
    required String quoteId,
    required List<CashuProof> inputs,
    List<BlindedMessage> outputs = const <BlindedMessage>[],
  }) async {
    for (final input in inputs) {
      assertSupportedKeysetId(input.id);
    }
    for (final output in outputs) {
      assertSupportedKeysetId(output.id);
    }
    final body = <String, dynamic>{
      'quote': quoteId,
      'inputs': inputs.map((p) => p.toMintJson()).toList(),
      if (outputs.isNotEmpty)
        'outputs': outputs.map((o) => o.toJson()).toList(),
    };
    final json = await _postJson('/v1/melt/bolt11', body);
    return MeltQuote.fromJson(json);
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
    for (final output in outputs) {
      assertSupportedKeysetId(output.id);
    }
    final json = await _postJson(
      '/v1/swap',
      <String, dynamic>{
        'inputs': inputs.map((p) => p.toMintJson()).toList(),
        'outputs': outputs.map((o) => o.toJson()).toList(),
      },
    );
    return _parseSignatures(json, '/v1/swap');
  }

  /// Checks proof spendability states (`POST /v1/checkstate`, NUT-07) using
  /// compressed `Y = hash_to_curve(secret)` hex points.
  Future<List<ProofStateCheck>> checkProofStates(List<String> ys) async {
    final json = await _postJson(
      '/v1/checkstate',
      <String, dynamic>{
        'Ys': ys.map((y) => y.toLowerCase()).toList(),
      },
    );
    final rawStates = json['states'];
    if (rawStates is! List) {
      throw const CashuMintHttpException(
        'Mint /v1/checkstate response missing states array',
      );
    }
    return List<ProofStateCheck>.unmodifiable(
      rawStates.map(
        (item) => ProofStateCheck.fromJson(item as Map<String, dynamic>),
      ),
    );
  }

  /// Closes the underlying [http.Client] if owned by this instance.
  void close() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }

  Future<Map<String, dynamic>> _getJson(String path) async {
    final uri = Uri.parse('$mintUrl$path');
    final http.Response response;
    try {
      response = await _httpClient
          .get(
            uri,
            headers: const <String, String>{'Accept': 'application/json'},
          )
          .timeout(_timeout);
    } on Object catch (error) {
      throw CashuMintHttpException('GET $path failed', cause: error);
    }
    return _decodeResponse(path, response);
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    final uri = Uri.parse('$mintUrl$path');
    final http.Response response;
    try {
      response = await _httpClient
          .post(uri, headers: _jsonHeaders, body: jsonEncode(body))
          .timeout(_timeout);
    } on Object catch (error) {
      throw CashuMintHttpException('POST $path failed', cause: error);
    }
    return _decodeResponse(path, response);
  }

  Map<String, dynamic> _decodeResponse(String path, http.Response response) {
    Map<String, dynamic>? decoded;
    if (response.body.isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } on FormatException {
        decoded = null;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = decoded?['detail'] as String?;
      final code = decoded?['code'] as int?;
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
    return List<BlindSignature>.unmodifiable(
      rawSigs.map(
        (item) => BlindSignature.fromJson(item as Map<String, dynamic>),
      ),
    );
  }
}
