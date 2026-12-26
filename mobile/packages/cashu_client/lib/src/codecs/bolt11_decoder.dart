// ABOUTME: Pure-Dart BOLT11 Bech32 Lightning invoice decoder.
// ABOUTME: Verifies Bech32 checksum and extracts amount, expiry, and hashes.

import 'dart:typed_data';

import 'package:cashu_client/src/crypto/hex_utils.dart';
import 'package:cashu_client/src/exceptions/cashu_exception.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Parsed fields from a BOLT11 Lightning invoice.
@immutable
class Bolt11Invoice extends Equatable {
  /// Creates a [Bolt11Invoice].
  const Bolt11Invoice({
    required this.networkPrefix,
    required this.timestamp,
    required this.expirySeconds,
    this.amountMsat,
    this.paymentHashHex,
    this.descriptionHashHex,
  });

  /// Network prefix (`lnbc`, `lntb`, `lnbcrt`, or `lntbs`).
  final String networkPrefix;

  /// Invoice creation Unix timestamp in seconds.
  final int timestamp;

  /// Invoice expiry duration in seconds (BOLT11 default is 3600).
  final int expirySeconds;

  /// Exact invoice amount in millisatoshis, or `null` for amountless invoices.
  final int? amountMsat;

  /// Optional 64-char hex payment hash (`p` tag).
  final String? paymentHashHex;

  /// Optional 64-char hex description hash (`h` tag, used by NIP-57).
  final String? descriptionHashHex;

  /// Unix timestamp when this invoice expires (`timestamp + expirySeconds`).
  int get expiresAt => timestamp + expirySeconds;

  /// Whole-satoshi invoice amount, or `null` if amountless or sub-satoshi.
  int? get amountSats {
    final msat = amountMsat;
    if (msat == null || msat % 1000 != 0) return null;
    return msat ~/ 1000;
  }

  /// Whether this invoice encodes an exact amount matching [expectedSats]
  /// whole satoshis (zero sub-satoshi remainder).
  bool matchesExactSats(int expectedSats) =>
      expectedSats > 0 && amountMsat == expectedSats * 1000;

  @override
  List<Object?> get props => [
    networkPrefix,
    timestamp,
    expirySeconds,
    amountMsat,
    paymentHashHex,
    descriptionHashHex,
  ];
}

const _bech32Charset = 'qpzry9x8gf2tvdw0s3jn54khce6mua7l';
const _bech32Generators = <int>[
  0x3b6a57b2,
  0x26508e6d,
  0x1ea119fa,
  0x3d4233dd,
  0x2a1462b3,
];
const _networkPrefixes = <String>['lnbcrt', 'lntbs', 'lnbc', 'lntb'];
// 2^53 - 1 keeps exact integer precision on all Dart runtimes.
final BigInt _maxSafeMsat = BigInt.from(9007199254740991);

/// Decodes and checksum-verifies a BOLT11 Lightning [invoice] string.
///
/// Rejects mixed-case strings, invalid Bech32 checksums, unrecognized network
/// prefixes, malformed amount multipliers, and truncated tagged fields by
/// throwing [CashuException].
Bolt11Invoice decodeBolt11Invoice(String invoice) {
  final trimmed = invoice.trim();
  if (trimmed.isEmpty) {
    throw const CashuException('BOLT11 invoice must not be empty');
  }
  final hasLower = trimmed.contains(RegExp('[a-z]'));
  final hasUpper = trimmed.contains(RegExp('[A-Z]'));
  if (hasLower && hasUpper) {
    throw const CashuException(
      'BOLT11 invoice must not mix uppercase/lowercase',
    );
  }
  final lower = trimmed.toLowerCase();
  final sepIndex = lower.lastIndexOf('1');
  if (sepIndex <= 0 || sepIndex + 1 >= lower.length) {
    throw const CashuException('BOLT11 invoice missing Bech32 separator');
  }

  final hrp = lower.substring(0, sepIndex);
  final dataPart = lower.substring(sepIndex + 1);
  // 7 timestamp words + 104 signature words + 6 checksum words = 117 minimum.
  if (dataPart.length < 117) {
    throw const CashuException('BOLT11 invoice data section is too short');
  }

  final words = List<int>.filled(dataPart.length, 0);
  for (var i = 0; i < dataPart.length; i++) {
    final value = _bech32Charset.indexOf(dataPart[i]);
    if (value < 0) {
      throw const CashuException('BOLT11 invoice contains invalid Bech32 char');
    }
    words[i] = value;
  }

  if (!_verifyBech32Checksum(hrp, words)) {
    throw const CashuException('BOLT11 invoice Bech32 checksum failed');
  }

  String? networkPrefix;
  for (final candidate in _networkPrefixes) {
    if (hrp.startsWith(candidate)) {
      networkPrefix = candidate;
      break;
    }
  }
  if (networkPrefix == null) {
    throw const CashuException('BOLT11 invoice has unsupported network prefix');
  }

  final amountPart = hrp.substring(networkPrefix.length);
  final amountMsat = amountPart.isEmpty
      ? null
      : _parseBolt11AmountMsat(amountPart);

  // Strip 6 checksum words and 104 signature words.
  final payloadEnd = words.length - 110;
  final timestamp = _wordsToInt(words, 0, 7);

  var expirySeconds = 3600;
  String? paymentHashHex;
  String? descriptionHashHex;

  var cursor = 7;
  while (cursor < payloadEnd) {
    if (cursor + 3 > payloadEnd) {
      throw const CashuException('BOLT11 invoice has truncated tagged field');
    }
    final tag = words[cursor];
    final fieldLen = (words[cursor + 1] << 5) | words[cursor + 2];
    cursor += 3;
    if (cursor + fieldLen > payloadEnd) {
      throw const CashuException(
        'BOLT11 invoice tagged field overflows payload',
      );
    }
    if (tag == 6 && fieldLen > 0) {
      // 'x' tag: expiry time in seconds.
      expirySeconds = _wordsToInt(words, cursor, fieldLen);
    } else if (tag == 1 && fieldLen == 52) {
      // 'p' tag: 256-bit payment hash.
      paymentHashHex = bytesToHex(_wordsTo32Bytes(words, cursor));
    } else if (tag == 23 && fieldLen == 52) {
      // 'h' tag: 256-bit description hash.
      descriptionHashHex = bytesToHex(_wordsTo32Bytes(words, cursor));
    }
    cursor += fieldLen;
  }

  return Bolt11Invoice(
    networkPrefix: networkPrefix,
    timestamp: timestamp,
    expirySeconds: expirySeconds,
    amountMsat: amountMsat,
    paymentHashHex: paymentHashHex,
    descriptionHashHex: descriptionHashHex,
  );
}

int _parseBolt11AmountMsat(String amountPart) {
  final match = RegExp(r'^([1-9][0-9]*)([munp])?$').firstMatch(amountPart);
  if (match == null) {
    throw const CashuException('Invalid BOLT11 amount encoding');
  }
  final digits = BigInt.parse(match.group(1)!);
  final multiplier = match.group(2);
  final BigInt msat;
  switch (multiplier) {
    case null:
      msat = digits * BigInt.from(100000000000);
    case 'm':
      msat = digits * BigInt.from(100000000);
    case 'u':
      msat = digits * BigInt.from(100000);
    case 'n':
      msat = digits * BigInt.from(100);
    case 'p':
      if (digits % BigInt.from(10) != BigInt.zero) {
        throw const CashuException(
          'BOLT11 picobitcoin amount must be a multiple of 10 (whole msat)',
        );
      }
      msat = digits ~/ BigInt.from(10);
    default:
      throw const CashuException('Invalid BOLT11 amount multiplier');
  }
  if (msat <= BigInt.zero || msat > _maxSafeMsat) {
    throw const CashuException('BOLT11 amount out of supported range');
  }
  return msat.toInt();
}

int _wordsToInt(List<int> words, int start, int length) {
  var value = BigInt.zero;
  for (var i = 0; i < length; i++) {
    value = (value << 5) | BigInt.from(words[start + i]);
  }
  if (value > _maxSafeMsat) {
    throw const CashuException('BOLT11 integer field exceeds safe range');
  }
  return value.toInt();
}

Uint8List _wordsTo32Bytes(List<int> words, int start) {
  final out = Uint8List(32);
  var acc = 0;
  var bits = 0;
  var outIndex = 0;
  for (var i = 0; i < 52 && outIndex < 32; i++) {
    acc = (acc << 5) | words[start + i];
    bits += 5;
    while (bits >= 8 && outIndex < 32) {
      bits -= 8;
      out[outIndex++] = (acc >> bits) & 0xff;
    }
  }
  return out;
}

bool _verifyBech32Checksum(String hrp, List<int> data) {
  final values = <int>[
    for (var i = 0; i < hrp.length; i++) hrp.codeUnitAt(i) >> 5,
    0,
    for (var i = 0; i < hrp.length; i++) hrp.codeUnitAt(i) & 31,
    ...data,
  ];
  return _bech32Polymod(values) == 1;
}

int _bech32Polymod(List<int> values) {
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
  return chk;
}
