// ABOUTME: Cashu token codec for cashuB (CBOR v4) and cashuA (JSON v3).
// ABOUTME: Supports metadata inspection and v2 short keyset ID expansion.

import 'dart:convert';
import 'dart:typed_data';

import 'package:cashu_client/src/codecs/cashu_json.dart';
import 'package:cashu_client/src/codecs/cbor_codec.dart';
import 'package:cashu_client/src/crypto/hex_utils.dart';
import 'package:cashu_client/src/crypto/keyset_id.dart';
import 'package:cashu_client/src/exceptions/cashu_exception.dart';
import 'package:cashu_client/src/models/cashu_proof.dart';
import 'package:cashu_client/src/models/cashu_token.dart';
import 'package:cashu_client/src/models/dleq_proof.dart';

/// Encodes [token] as a canonical `cashuB` (CBOR v4, unpadded base64url)
/// string, matching `@cashu/cashu-ts@4.14.1` `getEncodedToken()`.
String encodeCashuTokenV4(CashuToken token) {
  _validateProofAmounts(token.proofs);

  // Group proofs by keyset ID preserving insertion order.
  final grouped = <String, List<CashuProof>>{};
  for (final proof in token.proofs) {
    final fullId = assertSupportedKeysetId(proof.id);
    grouped.putIfAbsent(fullId, () => <CashuProof>[]).add(proof);
  }

  final tokenEntries = <Map<String, Object?>>[];
  for (final entry in grouped.entries) {
    final shortId = shortKeysetIdBytes(entry.key);
    final proofMaps = <Map<String, Object?>>[];
    for (final proof in entry.value) {
      final Uint8List cBytes;
      try {
        cBytes = hexToBytes(proof.c);
      } on FormatException catch (error) {
        throw CashuTokenCodecException('Invalid proof C hex', error);
      }
      if (cBytes.length != 33) {
        throw const CashuTokenCodecException(
          'Proof C point must be 33 bytes compressed',
        );
      }
      final proofMap = <String, Object?>{
        'a': proof.amount,
        's': proof.secret,
        'c': cBytes,
      };
      final dleq = proof.dleq;
      if (dleq != null) {
        final Uint8List eBytes;
        final Uint8List sBytes;
        Uint8List? rBytes;
        try {
          eBytes = hexToBytes(dleq.e);
          sBytes = hexToBytes(dleq.s);
          if (dleq.r != null) {
            rBytes = hexToBytes(dleq.r!);
          }
        } on FormatException catch (error) {
          throw CashuTokenCodecException('Invalid DLEQ hex', error);
        }
        if (eBytes.length != 32 ||
            sBytes.length != 32 ||
            (rBytes != null && rBytes.length != 32)) {
          throw const CashuTokenCodecException(
            'DLEQ scalars e, s, and r must be 32 bytes',
          );
        }
        final dleqMap = <String, Object?>{
          'e': eBytes,
          's': sBytes,
          'r': ?rBytes,
        };
        proofMap['d'] = dleqMap;
      }
      if (proof.witness != null) {
        proofMap['w'] = jsonEncode(proof.witness);
      }
      proofMaps.add(proofMap);
    }
    tokenEntries.add(<String, Object?>{
      'i': shortId,
      'p': proofMaps,
    });
  }

  final root = <String, Object?>{
    'm': token.mint,
    'u': token.unit,
    't': tokenEntries,
    if (token.memo != null && token.memo!.isNotEmpty) 'd': token.memo,
  };
  final cborBytes = encodeCbor(root);
  final b64 = base64Url.encode(cborBytes).replaceAll('=', '');
  return 'cashuB$b64';
}

/// Encodes [token] as a legacy `cashuA` (base64url JSON v3) string.
String encodeCashuTokenV3(CashuToken token) {
  _validateProofAmounts(token.proofs);
  for (final proof in token.proofs) {
    assertSupportedKeysetId(proof.id);
  }
  final payload = <String, dynamic>{
    'token': <Map<String, dynamic>>[
      <String, dynamic>{
        'mint': token.mint,
        'proofs': token.proofs
            .map(
              (p) => <String, dynamic>{
                ...p.toEventJson(),
                if (p.witness != null) 'witness': jsonEncode(p.witness),
              },
            )
            .toList(),
      },
    ],
    'unit': token.unit,
    if (token.memo != null && token.memo!.isNotEmpty) 'memo': token.memo,
  };
  final jsonBytes = utf8.encode(jsonEncode(payload));
  final b64 = base64Url.encode(jsonBytes).replaceAll('=', '');
  return 'cashuA$b64';
}

/// Extracts [CashuTokenMetadata] (`mint`, `unit`, `memo`, raw `keysetIds`)
/// from a `cashuB` or `cashuA` token without requiring the mint's keyset list.
CashuTokenMetadata inspectCashuToken(String encoded) {
  final trimmed = encoded.trim();
  if (trimmed.startsWith('cashuB')) {
    final map = _decodeV4Root(trimmed.substring(6));
    final mint = map['m'];
    final unit = map['u'];
    final memo = map['d'];
    final rawEntries = map['t'];
    if (mint is! String || rawEntries is! List) {
      throw const CashuTokenCodecException('Malformed cashuB token structure');
    }
    final keysetIds = <String>[];
    var totalAmount = 0;
    for (final entry in rawEntries) {
      if (entry is! Map) {
        throw const CashuTokenCodecException('Malformed cashuB token entry');
      }
      final rawId = entry['i'];
      if (rawId is! Uint8List || rawId.isEmpty) {
        throw const CashuTokenCodecException(
          'cashuB token entry missing byte-string keyset ID',
        );
      }
      keysetIds.add(bytesToHex(rawId));
      final rawProofs = entry['p'];
      if (rawProofs is List) {
        for (final rawProof in rawProofs) {
          if (rawProof is Map && rawProof['a'] is int) {
            final amount = rawProof['a'] as int;
            if (amount <= 0) {
              throw const CashuTokenCodecException(
                'cashuB proof amount must be positive',
              );
            }
            totalAmount += amount;
          }
        }
      }
    }
    return CashuTokenMetadata(
      mint: mint,
      unit: unit is String ? unit : 'sat',
      memo: memo is String ? memo : null,
      keysetIds: List<String>.unmodifiable(keysetIds),
      totalAmount: totalAmount,
    );
  }
  if (trimmed.startsWith('cashuA')) {
    final obj = _decodeV3Root(trimmed.substring(6));
    final entries = obj['token'];
    if (entries is! List || entries.isEmpty || entries.first is! Map) {
      throw const CashuTokenCodecException('Malformed cashuA token array');
    }
    final first = entries.first as Map<String, dynamic>;
    final mint = first['mint'];
    if (mint is! String) {
      throw const CashuTokenCodecException('cashuA token missing mint');
    }
    final keysetIds = <String>{};
    var totalAmount = 0;
    final rawProofs = first['proofs'];
    if (rawProofs is List) {
      for (final rawProof in rawProofs) {
        if (rawProof is Map) {
          if (rawProof['id'] is String) {
            keysetIds.add((rawProof['id'] as String).toLowerCase());
          }
          if (rawProof['amount'] is int) {
            final amount = rawProof['amount'] as int;
            if (amount <= 0) {
              throw const CashuTokenCodecException(
                'cashuA proof amount must be positive',
              );
            }
            totalAmount += amount;
          }
        }
      }
    }
    return CashuTokenMetadata(
      mint: mint,
      unit: obj['unit'] is String ? obj['unit'] as String : 'sat',
      memo: obj['memo'] is String ? obj['memo'] as String : null,
      keysetIds: List<String>.unmodifiable(keysetIds),
      totalAmount: totalAmount,
    );
  }
  throw const CashuTokenCodecException(
    'Unsupported Cashu token prefix (expected cashuB or cashuA)',
  );
}

/// Decodes a `cashuB` (CBOR v4) or `cashuA` (JSON v3) token string.
///
/// For `cashuB` tokens carrying a v2 (`01…`) keyset, pass the mint's full
/// keyset IDs in [knownKeysetIds] (fetched from `GET /v1/keysets` after
/// calling [inspectCashuToken]). Throws [CashuTokenCodecException] if a v2
/// short keyset ID cannot be expanded, and
/// [UnsupportedKeysetVersionException] for `02` or other unsupported versions.
CashuToken decodeCashuToken(
  String encoded, {
  Iterable<String> knownKeysetIds = const <String>[],
}) {
  final trimmed = encoded.trim();
  if (trimmed.startsWith('cashuB')) {
    return _decodeCashuV4(
      trimmed.substring(6),
      knownKeysetIds: knownKeysetIds,
    );
  }
  if (trimmed.startsWith('cashuA')) {
    return _decodeCashuV3(
      trimmed.substring(6),
      knownKeysetIds: knownKeysetIds,
    );
  }
  throw const CashuTokenCodecException(
    'Unsupported Cashu token prefix (expected cashuB or cashuA)',
  );
}

CashuToken _decodeCashuV4(
  String b64Payload, {
  required Iterable<String> knownKeysetIds,
}) {
  final root = _decodeV4Root(b64Payload);
  final mint = root['m'];
  final unit = root['u'];
  final memo = root['d'];
  final rawEntries = root['t'];
  if (mint is! String || rawEntries is! List || rawEntries.isEmpty) {
    throw const CashuTokenCodecException('Malformed cashuB token structure');
  }

  final proofs = <CashuProof>[];
  for (final rawEntry in rawEntries) {
    if (rawEntry is! Map) {
      throw const CashuTokenCodecException('Malformed cashuB token entry');
    }
    final rawId = rawEntry['i'];
    final rawProofs = rawEntry['p'];
    if (rawId is! Uint8List || rawProofs is! List) {
      throw const CashuTokenCodecException(
        'cashuB token entry requires byte keyset ID i and proof list p',
      );
    }
    final fullKeysetId = resolveTokenKeysetId(
      bytesToHex(rawId),
      knownKeysetIds: knownKeysetIds,
    );
    for (final rawProof in rawProofs) {
      if (rawProof is! Map) {
        throw const CashuTokenCodecException('Malformed cashuB proof entry');
      }
      final amount = rawProof['a'];
      final secret = rawProof['s'];
      final cBytes = rawProof['c'];
      if (amount is! int ||
          amount <= 0 ||
          secret is! String ||
          cBytes is! Uint8List ||
          cBytes.length != 33) {
        throw const CashuTokenCodecException(
          'cashuB proof requires positive int a, string s, and 33-byte c',
        );
      }

      DleqProof? dleq;
      final rawDleq = rawProof['d'];
      if (rawDleq != null) {
        if (rawDleq is! Map) {
          throw const CashuTokenCodecException('cashuB proof dleq must be map');
        }
        final e = rawDleq['e'];
        final s = rawDleq['s'];
        final r = rawDleq['r'];
        if (e is! Uint8List || s is! Uint8List) {
          throw const CashuTokenCodecException(
            'cashuB DLEQ requires byte strings e and s',
          );
        }
        final Uint8List? rBytes;
        if (r == null) {
          rBytes = null;
        } else if (r is Uint8List) {
          rBytes = r;
        } else {
          throw const CashuTokenCodecException(
            'cashuB DLEQ r must be a byte string',
          );
        }
        dleq = DleqProof(
          e: bytesToHex(e),
          s: bytesToHex(s),
          r: rBytes == null ? null : bytesToHex(rBytes),
        );
      }

      Map<String, dynamic>? witness;
      final rawWitness = rawProof['w'];
      if (rawWitness != null) {
        if (rawWitness is! String) {
          throw const CashuTokenCodecException(
            'cashuB proof witness w must be a JSON string',
          );
        }
        final Object? decodedWitness;
        try {
          decodedWitness = decodeCashuJson(rawWitness);
        } on FormatException {
          throw const CashuTokenCodecException('Invalid cashuB proof witness');
        }
        if (decodedWitness is! Map<String, dynamic>) {
          throw const CashuTokenCodecException(
            'cashuB proof witness must decode to a JSON object',
          );
        }
        witness = Map<String, dynamic>.unmodifiable(decodedWitness);
      }

      proofs.add(
        CashuProof(
          id: fullKeysetId,
          amount: amount,
          secret: secret,
          c: bytesToHex(cBytes),
          dleq: dleq,
          witness: witness,
        ),
      );
    }
  }

  _validateProofAmounts(proofs);

  return CashuToken(
    mint: mint,
    unit: unit is String ? unit : 'sat',
    memo: memo is String ? memo : null,
    proofs: List<CashuProof>.unmodifiable(proofs),
  );
}

CashuToken _decodeCashuV3(
  String b64Payload, {
  required Iterable<String> knownKeysetIds,
}) {
  final root = _decodeV3Root(b64Payload);
  final rawEntries = root['token'];
  if (rawEntries is! List || rawEntries.isEmpty) {
    throw const CashuTokenCodecException('Malformed cashuA token array');
  }

  String? mint;
  final proofs = <CashuProof>[];
  for (final rawEntry in rawEntries) {
    if (rawEntry is! Map<String, dynamic>) {
      throw const CashuTokenCodecException('Malformed cashuA token entry');
    }
    final entryMint = rawEntry['mint'];
    if (entryMint is! String) {
      throw const CashuTokenCodecException('cashuA entry missing mint');
    }
    if (mint != null && mint != entryMint) {
      throw const CashuTokenCodecException(
        'Multi-mint cashuA tokens are not supported',
      );
    }
    mint = entryMint;
    final rawProofs = rawEntry['proofs'];
    if (rawProofs is! List) {
      throw const CashuTokenCodecException('cashuA entry missing proofs');
    }
    for (final rawProof in rawProofs) {
      if (rawProof is! Map<String, dynamic>) {
        throw const CashuTokenCodecException('Malformed cashuA proof entry');
      }
      final CashuProof parsed;
      try {
        parsed = CashuProof.fromJson(rawProof);
      } on FormatException {
        throw const CashuTokenCodecException('Malformed cashuA proof entry');
      }
      final resolvedId = resolveTokenKeysetId(
        parsed.id,
        knownKeysetIds: knownKeysetIds,
      );
      proofs.add(parsed.copyWith(id: resolvedId));
    }
  }

  _validateProofAmounts(proofs);

  return CashuToken(
    mint: mint!,
    unit: root['unit'] is String ? root['unit'] as String : 'sat',
    memo: root['memo'] is String ? root['memo'] as String : null,
    proofs: List<CashuProof>.unmodifiable(proofs),
  );
}

Map<Object?, Object?> _decodeV4Root(String b64Payload) {
  final bytes = _decodeBase64Url(b64Payload);
  final decoded = decodeCbor(bytes);
  if (decoded is! Map<Object?, Object?>) {
    throw const CashuTokenCodecException('cashuB root must be a CBOR map');
  }
  return decoded;
}

void _validateProofAmounts(List<CashuProof> proofs) {
  if (proofs.isEmpty) {
    throw const CashuTokenCodecException('Cashu token must contain proofs');
  }
  const maxSafeAmount = 0x1fffffffffffff;
  var total = 0;
  for (final proof in proofs) {
    if (proof.amount <= 0 || proof.amount > maxSafeAmount - total) {
      throw const CashuTokenCodecException('Invalid Cashu token amount');
    }
    total += proof.amount;
  }
}

Map<String, dynamic> _decodeV3Root(String b64Payload) {
  final bytes = _decodeBase64Url(b64Payload);
  try {
    final decoded = decodeCashuJson(utf8.decode(bytes));
    if (decoded is! Map<String, dynamic>) {
      throw const CashuTokenCodecException('cashuA root must be a JSON object');
    }
    return decoded;
  } on FormatException {
    throw const CashuTokenCodecException('Invalid JSON in cashuA token');
  }
}

Uint8List _decodeBase64Url(String input) {
  try {
    return Uint8List.fromList(base64Url.decode(base64Url.normalize(input)));
  } on FormatException {
    throw const CashuTokenCodecException('Invalid base64url token encoding');
  }
}
