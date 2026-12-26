import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:library_backup/library_backup.dart';
import 'package:test/test.dart';

import '../helpers/archive_fixtures.dart';

LibraryBackupHeader _header({int version = libraryBackupFormatVersion}) =>
    LibraryBackupHeader(
      createdAt: DateTime.utc(2026, 12, 7, 10, 30),
      appVersion: '1.2.3+45',
      ownerPubkey: testOwner,
      ownerSalt: testOwnerSalt,
      wrappedKey: 'wrapped-key',
      chunkSize: defaultBackupChunkSize,
      noncePrefix: const [1, 2, 3, 4, 5, 6, 7],
      version: version,
    );

Map<String, Object?> _validJson() => {
  'createdAt': '2026-12-07T10:30:00.000Z',
  'appVersion': '1.2.3',
  'ownerSalt': base64Encode(testOwnerSalt),
  'ownerHash': LibraryBackupHeader.ownerHashOf(testOwner, testOwnerSalt),
  'wrappedKey': 'wrapped-key',
  'cipher': libraryBackupCipher,
  'chunkSize': testChunkSize,
  'noncePrefix': base64Encode(const [1, 2, 3, 4, 5, 6, 7]),
};

Uint8List _preamble({
  List<int> magic = libraryBackupMagic,
  int version = libraryBackupFormatVersion,
  int length = 10,
}) {
  final data = ByteData(backupPreambleLength);
  for (var i = 0; i < magic.length; i++) {
    data.setUint8(i, magic[i]);
  }
  data
    ..setUint16(4, version)
    ..setUint32(6, length);
  return data.buffer.asUint8List();
}

LibraryBackupHeader _parse(Object? json) {
  final bytes = utf8.encode(jsonEncode(json));
  return LibraryBackupHeader.parse(_preamble(length: bytes.length), bytes);
}

Matcher _notABackup(String message) => isA<NotALibraryBackupException>().having(
  (e) => e.message,
  'message',
  contains(message),
);

void main() {
  group(LibraryBackupHeader, () {
    group('encode', () {
      test('starts with the magic, the version and the JSON length', () {
        final bytes = _header().encode();

        expect(bytes.sublist(0, 4), equals(libraryBackupMagic));
        expect(
          LibraryBackupHeader.jsonLengthOf(bytes),
          equals(bytes.length - backupPreambleLength),
        );
      });

      test('round-trips through parse', () {
        final bytes = _header().encode();
        final parsed = LibraryBackupHeader.parse(
          bytes.sublist(0, backupPreambleLength),
          bytes.sublist(backupPreambleLength),
        );

        expect(parsed.createdAt, equals(DateTime.utc(2026, 12, 7, 10, 30)));
        expect(parsed.appVersion, equals('1.2.3+45'));
        expect(parsed.ownerSalt, equals(testOwnerSalt));
        expect(parsed.belongsTo(testOwner), isTrue);
        expect(parsed.wrappedKey, equals('wrapped-key'));
        expect(parsed.chunkSize, equals(defaultBackupChunkSize));
        expect(parsed.noncePrefix, equals(const [1, 2, 3, 4, 5, 6, 7]));
        expect(parsed.version, equals(libraryBackupFormatVersion));
        expect(parsed.associatedData, equals(_header().associatedData));
      });

      test('stores the creation time in UTC', () {
        final header = LibraryBackupHeader(
          createdAt: DateTime.utc(2026, 12, 7, 10).toLocal(),
          appVersion: '1',
          ownerPubkey: testOwner,
          ownerSalt: testOwnerSalt,
          wrappedKey: 'w',
          chunkSize: testChunkSize,
          noncePrefix: List<int>.filled(backupNoncePrefixLength, 0),
        );
        final json = utf8.decode(
          header.encode().sublist(backupPreambleLength),
        );

        expect(json, contains('"createdAt":"2026-12-07T10:00:00.000Z"'));
      });
    });

    group('owner', () {
      test('recognises its owner in either case', () {
        expect(_header().belongsTo(testOwner), isTrue);
        expect(_header().belongsTo(testOwner.toUpperCase()), isTrue);
      });

      test('does not recognise another account', () {
        expect(_header().belongsTo('4' * 64), isFalse);
      });

      test('stores the owner only as a hash', () {
        final json = utf8.decode(
          _header().encode().sublist(backupPreambleLength),
        );

        expect(json, isNot(contains(testOwner)));
        expect(
          json,
          contains(LibraryBackupHeader.ownerHashOf(testOwner, testOwnerSalt)),
        );
      });

      test('rejects a salt that is not 16 bytes', () {
        expect(
          () => LibraryBackupHeader(
            createdAt: DateTime.utc(2026),
            appVersion: '1',
            ownerPubkey: testOwner,
            ownerSalt: const [1, 2, 3],
            wrappedKey: 'w',
            chunkSize: testChunkSize,
            noncePrefix: List<int>.filled(backupNoncePrefixLength, 0),
          ),
          throwsArgumentError,
        );
      });
    });

    group('associatedData', () {
      test('hashes the header bytes exactly as they were stored', () {
        final json = utf8.encode(
          '{ "chunkSize": $testChunkSize, '
          '"cipher": "$libraryBackupCipher", '
          '"createdAt": "2026-12-07T10:30:00.000Z", "appVersion": "1", '
          '"ownerSalt": "${base64Encode(testOwnerSalt)}", '
          '"ownerHash": '
          '"${LibraryBackupHeader.ownerHashOf(testOwner, testOwnerSalt)}", '
          '"wrappedKey": "w", '
          '"noncePrefix": "${base64Encode(const [1, 2, 3, 4, 5, 6, 7])}" }',
        );
        final preamble = _preamble(length: json.length);
        final parsed = LibraryBackupHeader.parse(preamble, json);

        expect(
          parsed.associatedData,
          equals(sha256.convert([...preamble, ...json]).bytes),
        );
        expect(
          parsed.associatedData,
          isNot(equals(sha256.convert(parsed.encode()).bytes)),
        );
      });
    });

    group('jsonLengthOf', () {
      test('rejects a file shorter than the preamble', () {
        expect(
          () => LibraryBackupHeader.jsonLengthOf(const [0x44, 0x56]),
          throwsA(_notABackup('too short')),
        );
      });

      test('rejects a file without the magic', () {
        expect(
          () => LibraryBackupHeader.jsonLengthOf(
            _preamble(magic: utf8.encode('DVD1')),
          ),
          throwsA(_notABackup('magic')),
        );
      });

      test('rejects format 0', () {
        expect(
          () => LibraryBackupHeader.jsonLengthOf(_preamble(version: 0)),
          throwsA(_notABackup('format 0')),
        );
      });

      test('rejects a newer format with its version', () {
        expect(
          () => LibraryBackupHeader.jsonLengthOf(
            _header(version: libraryBackupFormatVersion + 1).encode(),
          ),
          throwsA(
            isA<UnsupportedLibraryBackupException>().having(
              (e) => e.version,
              'version',
              libraryBackupFormatVersion + 1,
            ),
          ),
        );
      });

      test('rejects an empty or oversized header', () {
        expect(
          () => LibraryBackupHeader.jsonLengthOf(_preamble(length: 0)),
          throwsA(_notABackup('length')),
        );
        expect(
          () => LibraryBackupHeader.jsonLengthOf(
            _preamble(length: maxBackupHeaderBytes + 1),
          ),
          throwsA(_notABackup('length')),
        );
      });

      test('returns the length of a header of the largest size', () {
        expect(
          LibraryBackupHeader.jsonLengthOf(
            _preamble(length: maxBackupHeaderBytes),
          ),
          equals(maxBackupHeaderBytes),
        );
      });
    });

    group('parse', () {
      test('accepts a complete header', () {
        expect(_parse(_validJson()).chunkSize, equals(testChunkSize));
      });

      test('rejects bytes that are not JSON', () {
        final bytes = [0xFF, 0xFE];

        expect(
          () => LibraryBackupHeader.parse(_preamble(length: 2), bytes),
          throwsA(_notABackup('not JSON')),
        );
        expect(
          () => LibraryBackupHeader.parse(
            _preamble(length: 1),
            utf8.encode('{'),
          ),
          throwsA(_notABackup('not JSON')),
        );
      });

      test('rejects JSON that is not an object', () {
        expect(() => _parse([1, 2]), throwsA(_notABackup('not an object')));
      });

      test('rejects a missing or mistyped field', () {
        for (final field in _validJson().keys) {
          expect(
            () => _parse(_validJson()..remove(field)),
            throwsA(_notABackup(field)),
            reason: field,
          );
        }
        expect(
          () => _parse(_validJson()..['chunkSize'] = '64'),
          throwsA(_notABackup('chunkSize')),
        );
      });

      test('rejects another cipher', () {
        expect(
          () => _parse(_validJson()..['cipher'] = 'aes-256-gcm'),
          throwsA(_notABackup('cipher')),
        );
      });

      test('rejects a chunk size out of range', () {
        for (final size in [minBackupChunkSize - 1, maxBackupChunkSize + 1]) {
          expect(
            () => _parse(_validJson()..['chunkSize'] = size),
            throwsA(_notABackup('chunk size')),
            reason: '$size',
          );
        }
      });

      test('rejects a creation time that is not a date', () {
        expect(
          () => _parse(_validJson()..['createdAt'] = 'yesterday'),
          throwsA(_notABackup('creation time')),
        );
      });

      test('rejects a nonce prefix that is not base64 of seven bytes', () {
        expect(
          () => _parse(_validJson()..['noncePrefix'] = '***'),
          throwsA(_notABackup('not base64')),
        );
        expect(
          () => _parse(
            _validJson()..['noncePrefix'] = base64Encode(const [1, 2, 3]),
          ),
          throwsA(_notABackup('length')),
        );
      });

      test('rejects an owner salt that is not base64 or not 16 bytes', () {
        expect(
          () => _parse(_validJson()..['ownerSalt'] = '!!'),
          throwsA(_notABackup('owner salt is not base64')),
        );
        expect(
          () => _parse(
            _validJson()..['ownerSalt'] = base64Encode(const [1, 2, 3]),
          ),
          throwsA(_notABackup('owner salt length')),
        );
      });

      test('rejects an owner hash that is not a lowercase hex SHA-256', () {
        for (final hash in [
          'A' * 64,
          '3' * 63,
          testOwner.replaceRange(0, 1, 'g'),
        ]) {
          expect(
            () => _parse(_validJson()..['ownerHash'] = hash),
            throwsA(_notABackup('owner hash')),
            reason: hash,
          );
        }
      });

      test('rejects an empty wrapped key', () {
        expect(
          () => _parse(_validJson()..['wrappedKey'] = ''),
          throwsA(_notABackup('wrapped key')),
        );
      });
    });
  });
}
