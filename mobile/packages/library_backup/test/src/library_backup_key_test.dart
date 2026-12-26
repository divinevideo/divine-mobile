import 'dart:convert';
import 'dart:math';

import 'package:library_backup/library_backup.dart';
import 'package:test/test.dart';

import '../helpers/archive_fixtures.dart';

void main() {
  group(LibraryBackupKey, () {
    test('rejects a key of the wrong length', () {
      expect(
        () => LibraryBackupKey(bytes: const [1, 2, 3], wrapped: 'w'),
        throwsArgumentError,
      );
    });

    test('rejects an empty wrapped form', () {
      expect(
        () => LibraryBackupKey(
          bytes: List<int>.filled(backupKeyLength, 1),
          wrapped: '',
        ),
        throwsArgumentError,
      );
    });

    group('generate', () {
      test('wraps the base64 of the key it draws', () async {
        final key = await LibraryBackupKey.generate(
          fakeWrapKey,
          random: Random(1),
        );

        expect(key.bytes, hasLength(backupKeyLength));
        expect(key.wrapped, equals(await fakeWrapKey(base64Encode(key.bytes))));
      });

      test('draws a different key every time', () async {
        final first = await LibraryBackupKey.generate(fakeWrapKey);
        final second = await LibraryBackupKey.generate(fakeWrapKey);

        expect(first.bytes, isNot(equals(second.bytes)));
      });

      test('passes on a signer that refuses to wrap', () {
        expect(
          LibraryBackupKey.generate((_) async => throw StateError('refused')),
          throwsStateError,
        );
      });
    });
  });
}
