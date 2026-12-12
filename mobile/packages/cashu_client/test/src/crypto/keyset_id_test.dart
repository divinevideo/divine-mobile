// ABOUTME: Unit tests for NUT-02 keyset ID derivation (Vector 7) and D12.

import 'package:cashu_client/cashu_client.dart';
import 'package:test/test.dart';

import '../../fixtures/interop_vectors.dart';

void main() {
  group('Vector 7 — NUT-02 keyset ID derivation and D12 version guard', () {
    test('derives exact v1 (00), v2 (01), and v2+input_fee_ppk IDs', () {
      expect(
        deriveKeysetIdV1(InteropVectors.vector7Keys),
        equals(InteropVectors.vector7IdV1),
      );
      expect(
        deriveKeysetIdV2(keys: InteropVectors.vector7Keys, unit: 'sat'),
        equals(InteropVectors.vector7IdV2),
      );
      expect(
        deriveKeysetIdV2(
          keys: InteropVectors.vector7Keys,
          unit: 'sat',
          inputFeePpk: 100,
        ),
        equals(InteropVectors.vector7IdV2WithFee100),
      );
    });

    test('derives v2 ID with final_expiry', () {
      final withExpiry = deriveKeysetIdV2(
        keys: InteropVectors.vector7Keys,
        unit: 'sat',
        finalExpiry: 1765500000,
      );
      expect(
        withExpiry,
        '01a685cb5777fff074cee4fd35d75603914dd41adfd4328a60f909b95ae7eb262b',
      );
      expect(
        deriveKeysetIdV2(
          keys: InteropVectors.vector7Keys,
          unit: 'sat',
          finalExpiry: 0,
        ),
        InteropVectors.vector7IdV2,
      );
    });

    test('D12: accepts 00 (16 hex) and 01 (66 hex) and rejects 02 (v3)', () {
      expect(
        assertSupportedKeysetId(InteropVectors.vector7IdV1),
        equals(InteropVectors.vector7IdV1),
      );
      expect(
        assertSupportedKeysetId(InteropVectors.vector7IdV2),
        equals(InteropVectors.vector7IdV2),
      );
      expect(isSupportedKeysetId(InteropVectors.vector7IdV1), isTrue);
      expect(isSupportedKeysetId(InteropVectors.vector7IdV2), isTrue);

      // 02 (v3 BLS12-381) must be refused.
      final v3KeysetId = '02${'a' * 64}';
      expect(isSupportedKeysetId(v3KeysetId), isFalse);
      expect(
        () => assertSupportedKeysetId(v3KeysetId),
        throwsA(isA<UnsupportedKeysetVersionException>()),
      );

      // Short 16-char 01 ID is rejected as a full keyset ID.
      expect(
        () => assertSupportedKeysetId(InteropVectors.vector7IdV2Short),
        throwsA(isA<UnsupportedKeysetVersionException>()),
      );

      // Wrong length 00 ID or non-hex is rejected.
      expect(
        () => assertSupportedKeysetId('00abcd'),
        throwsA(isA<UnsupportedKeysetVersionException>()),
      );
      expect(
        () => assertSupportedKeysetId('zz' * 8),
        throwsA(isA<UnsupportedKeysetVersionException>()),
      );
    });

    test('resolves v1 directly and v2 short IDs only with unique match', () {
      expect(
        resolveTokenKeysetId(InteropVectors.vector7IdV1),
        equals(InteropVectors.vector7IdV1),
      );
      expect(
        resolveTokenKeysetId(
          InteropVectors.vector7IdV2Short,
          knownKeysetIds: const <String>[InteropVectors.vector7IdV2],
        ),
        equals(InteropVectors.vector7IdV2),
      );
      expect(
        resolveTokenKeysetId(InteropVectors.vector7IdV2),
        equals(InteropVectors.vector7IdV2),
      );

      // Missing keyset list throws a clear error.
      expect(
        () => resolveTokenKeysetId(InteropVectors.vector7IdV2Short),
        throwsA(isA<CashuTokenCodecException>()),
      );

      // Ambiguous v2 prefix throws.
      expect(
        () => resolveTokenKeysetId(
          InteropVectors.vector7IdV2Short,
          knownKeysetIds: <String>[
            InteropVectors.vector7IdV2,
            '${InteropVectors.vector7IdV2Short}${'0' * 50}',
          ],
        ),
        throwsA(isA<CashuTokenCodecException>()),
      );

      // v3 (02) token keyset ID throws UnsupportedKeysetVersionException.
      expect(
        () => resolveTokenKeysetId('0201020304050607'),
        throwsA(isA<UnsupportedKeysetVersionException>()),
      );
    });
  });
}
