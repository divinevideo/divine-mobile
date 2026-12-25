// ABOUTME: Synthetic BOLT11 Bech32 invoice generator for unit tests only.
// ABOUTME: Produces checksum-valid test invoices with chosen amounts and tags.

import 'dart:typed_data';

const _charset = 'qpzry9x8gf2tvdw0s3jn54khce6mua7l';
const _generators = <int>[
  0x3b6a57b2,
  0x26508e6d,
  0x1ea119fa,
  0x3d4233dd,
  0x2a1462b3,
];

/// Builds a checksum-valid synthetic BOLT11 invoice for tests.
String buildSyntheticBolt11({
  String hrp = 'lnbc100n',
  int timestamp = 1765500000,
  int? expirySeconds,
  Uint8List? paymentHash32,
  Uint8List? descriptionHash32,
}) {
  final words = <int>[..._intToWords(timestamp, 7)];
  if (paymentHash32 != null) {
    words
      ..add(1) // 'p'
      ..add(52 >> 5)
      ..add(52 & 31)
      ..addAll(_bytesTo5BitWords(paymentHash32));
  }
  if (descriptionHash32 != null) {
    words
      ..add(23) // 'h'
      ..add(52 >> 5)
      ..add(52 & 31)
      ..addAll(_bytesTo5BitWords(descriptionHash32));
  }
  if (expirySeconds != null) {
    final expWords = _intToMinWords(expirySeconds);
    words
      ..add(6) // 'x'
      ..add(expWords.length >> 5)
      ..add(expWords.length & 31)
      ..addAll(expWords);
  }
  // 104 zero words for a synthetic 65-byte signature placeholder.
  words.addAll(List<int>.filled(104, 0));
  final checksum = _createChecksum(hrp, words);
  final encoded = StringBuffer('${hrp}1');
  for (final w in [...words, ...checksum]) {
    encoded.write(_charset[w]);
  }
  return encoded.toString();
}

List<int> _intToWords(int value, int count) {
  final result = List<int>.filled(count, 0);
  var remaining = value;
  for (var i = count - 1; i >= 0; i--) {
    result[i] = remaining & 31;
    remaining >>= 5;
  }
  return result;
}

List<int> _intToMinWords(int value) {
  if (value == 0) return const <int>[0];
  final words = <int>[];
  var remaining = value;
  while (remaining > 0) {
    words.add(remaining & 31);
    remaining >>= 5;
  }
  return words.reversed.toList();
}

List<int> _bytesTo5BitWords(Uint8List bytes) {
  final words = <int>[];
  var acc = 0;
  var bits = 0;
  for (final b in bytes) {
    acc = (acc << 8) | b;
    bits += 8;
    while (bits >= 5) {
      bits -= 5;
      words.add((acc >> bits) & 31);
    }
  }
  if (bits > 0) {
    words.add((acc << (5 - bits)) & 31);
  }
  return words;
}

List<int> _createChecksum(String hrp, List<int> data) {
  final values = <int>[
    for (var i = 0; i < hrp.length; i++) hrp.codeUnitAt(i) >> 5,
    0,
    for (var i = 0; i < hrp.length; i++) hrp.codeUnitAt(i) & 31,
    ...data,
    0,
    0,
    0,
    0,
    0,
    0,
  ];
  final polymod = _polymod(values) ^ 1;
  return List<int>.generate(6, (i) => (polymod >> (5 * (5 - i))) & 31);
}

int _polymod(List<int> values) {
  var chk = 1;
  for (final value in values) {
    final top = chk >> 25;
    chk = ((chk & 0x1ffffff) << 5) ^ value;
    for (var i = 0; i < 5; i++) {
      if (((top >> i) & 1) != 0) {
        chk ^= _generators[i];
      }
    }
  }
  return chk;
}
