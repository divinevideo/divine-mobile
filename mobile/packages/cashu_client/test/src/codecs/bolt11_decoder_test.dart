// ABOUTME: Unit tests for pure-Dart BOLT11 Bech32 Lightning invoice decoder.
// ABOUTME: Verifies checksum, exact msat/sat multipliers, expiry, and errors.

import 'dart:typed_data';

import 'package:cashu_client/cashu_client.dart';
import 'package:test/test.dart';

import '../../fixtures/bolt11_test_helper.dart';

void main() {
  group('decodeBolt11Invoice', () {
    test(
      'decodes amounts across BTC, m, u, n, p multipliers and amountless',
      () {
        final cases = <String, (int?, int?)>{
          'lnbc1': (100000000000, 100000000),
          'lnbc2m': (200000000, 200000),
          'lnbc21u': (2100000, 2100),
          'lnbc100n': (10000, 10),
          'lnbc210n': (21000, 21),
          'lnbc10000p': (1000, 1),
          'lnbc10500p': (1050, null), // 1.05 sats (sub-satoshi)
          'lnbc': (null, null),
          'lntb210n': (21000, 21),
          'lnbcrt210n': (21000, 21),
          'lntbs210n': (21000, 21),
        };

        for (final entry in cases.entries) {
          final raw = buildSyntheticBolt11(hrp: entry.key);
          final parsed = decodeBolt11Invoice(raw);
          expect(parsed.amountMsat, equals(entry.value.$1), reason: entry.key);
          expect(parsed.amountSats, equals(entry.value.$2), reason: entry.key);
          expect(parsed.timestamp, equals(1765500000));
          expect(parsed.expirySeconds, equals(3600));
          expect(parsed.expiresAt, equals(1765503600));
        }

        final exact = decodeBolt11Invoice(
          buildSyntheticBolt11(hrp: 'lnbc210n'),
        );
        expect(exact.matchesExactSats(21), isTrue);
        expect(exact.matchesExactSats(22), isFalse);
        expect(exact.matchesExactSats(0), isFalse);
      },
    );

    test('decodes uppercase invoices, custom expiry, payment hash, and '
        'description hash', () {
      final payHash = Uint8List.fromList(List<int>.generate(32, (i) => i));
      final descHash = Uint8List.fromList(
        List<int>.generate(32, (i) => 255 - i),
      );
      final raw = buildSyntheticBolt11(
        hrp: 'lnbc500n',
        timestamp: 1765500123,
        expirySeconds: 600,
        paymentHash32: payHash,
        descriptionHash32: descHash,
      );

      final parsed = decodeBolt11Invoice(raw.toUpperCase());
      expect(parsed.networkPrefix, equals('lnbc'));
      expect(parsed.amountSats, equals(50));
      expect(parsed.timestamp, equals(1765500123));
      expect(parsed.expirySeconds, equals(600));
      expect(parsed.expiresAt, equals(1765500723));
      expect(parsed.paymentHashHex, equals(bytesToHex(payHash)));
      expect(parsed.descriptionHashHex, equals(bytesToHex(descHash)));
    });

    test(
      'rejects invalid checksum, mixed case, bad prefix, and sub-msat p',
      () {
        final valid = buildSyntheticBolt11();
        final badChecksum =
            valid.substring(0, valid.length - 1) +
            (valid.endsWith('q') ? 'p' : 'q');
        final mixedCase = valid[0].toUpperCase() + valid.substring(1);
        final subMsat = buildSyntheticBolt11(hrp: 'lnbc15p');
        final badPrefix = buildSyntheticBolt11(hrp: 'bc100n');

        for (final bad in <String>[
          '',
          'lnbc1short',
          badChecksum,
          mixedCase,
          subMsat,
          badPrefix,
        ]) {
          expect(
            () => decodeBolt11Invoice(bad),
            throwsA(isA<CashuException>()),
            reason: bad,
          );
        }
      },
    );
  });
}
