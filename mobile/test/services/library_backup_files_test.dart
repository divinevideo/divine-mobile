// ABOUTME: Tests the platform client that picks backup locations and moves
// ABOUTME: their bytes, against a mocked method channel and real files.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/library_backup_files.dart';
import 'package:path/path.dart' as p;

const _channel = MethodChannel('test/library_backup_files');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(LibraryBackupFiles, () {
    late List<MethodCall> calls;
    late Object? Function(MethodCall call) answer;
    const files = LibraryBackupFiles(channel: _channel);

    setUp(() {
      calls = [];
      answer = (_) => null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (call) async {
            calls.add(call);
            return answer(call);
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, null);
    });

    group('createExport', () {
      test('returns a file to write on iOS', () async {
        answer = (_) => {'path': '/tmp/library.divinebackup'};

        final location = await files.createExport('library.divinebackup');

        expect(
          location,
          isA<LibraryBackupFileLocation>().having(
            (l) => l.path,
            'path',
            '/tmp/library.divinebackup',
          ),
        );
        expect(calls.single.arguments, {'fileName': 'library.divinebackup'});
      });

      test('returns the picked document on Android', () async {
        answer = (_) => {'uri': 'content://docs/1'};

        expect(
          await files.createExport('library.divinebackup'),
          isA<LibraryBackupDocumentLocation>().having(
            (l) => l.uri,
            'uri',
            'content://docs/1',
          ),
        );
      });

      test('returns null when the user cancels', () async {
        expect(await files.createExport('library.divinebackup'), isNull);
      });

      test('reports a platform failure by its code', () async {
        answer = (_) => throw PlatformException(code: 'NO_ACTIVITY');

        expect(
          files.createExport('library.divinebackup'),
          throwsA(
            isA<LibraryBackupFilesException>().having(
              (e) => e.code,
              'code',
              'NO_ACTIVITY',
            ),
          ),
        );
      });
    });

    group('finishExport', () {
      test('answers whether the user kept the file', () async {
        answer = (_) => true;
        expect(
          await files.finishExport(const LibraryBackupFileLocation('/tmp/a')),
          isTrue,
        );
        answer = (_) => null;
        expect(
          await files.finishExport(const LibraryBackupFileLocation('/tmp/a')),
          isFalse,
        );
        expect(calls.first.arguments, {'path': '/tmp/a'});
      });
    });

    group('discardExport and releaseImport', () {
      test('name the location to the platform', () async {
        await files.discardExport(
          const LibraryBackupDocumentLocation('content://docs/1'),
        );
        await files.releaseImport(const LibraryBackupFileLocation('/tmp/b'));

        expect(calls.map((call) => call.method), [
          'discardExport',
          'releaseImport',
        ]);
        expect(calls.first.arguments, {'uri': 'content://docs/1'});
        expect(calls.last.arguments, {'path': '/tmp/b'});
      });
    });

    group('pickImport', () {
      test('returns the picked backup and its name', () async {
        answer = (_) => {'uri': 'content://docs/2', 'name': 'old.divinebackup'};

        final source = await files.pickImport();

        expect(source!.name, equals('old.divinebackup'));
        expect(source.location, isA<LibraryBackupDocumentLocation>());
      });

      test('returns null when the user cancels', () async {
        expect(await files.pickImport(), isNull);
      });

      test('returns null for a reply without a location', () async {
        answer = (_) => {'name': 'old.divinebackup'};

        expect(await files.pickImport(), isNull);
      });
    });

    group('document bytes', () {
      test('are written through the platform in order', () async {
        answer = (call) => call.method == 'openWrite' ? 7 : null;

        final output = await files.openWrite(
          const LibraryBackupDocumentLocation('content://docs/1'),
        );
        await output.sink(const [1, 2]);
        await output.sink(Uint8List.fromList(const [3]));
        await output.close();

        expect(calls.map((call) => call.method), [
          'openWrite',
          'write',
          'write',
          'closeWrite',
        ]);
        expect(calls[1].arguments, {
          'handle': 7,
          'bytes': Uint8List.fromList(const [1, 2]),
        });
        expect(calls.last.arguments, {'handle': 7});
      });

      test('are read until the platform has no more', () async {
        final chunks = [
          Uint8List.fromList(const [1, 2]),
          Uint8List.fromList(const [3]),
          Uint8List(0),
        ];
        answer = (call) => switch (call.method) {
          'openRead' => 4,
          'read' => chunks.removeAt(0),
          _ => null,
        };

        final bytes = await files
            .openRead(const LibraryBackupDocumentLocation('content://docs/2'))
            .expand((chunk) => chunk)
            .toList();

        expect(bytes, equals(const [1, 2, 3]));
        expect(calls.last.method, equals('closeRead'));
        expect(calls[1].arguments, {
          'handle': 4,
          'count': LibraryBackupFiles.readChunkBytes,
        });
      });

      test('close the document when reading stops early', () async {
        answer = (call) => switch (call.method) {
          'openRead' => 4,
          'read' => Uint8List.fromList(const [1]),
          _ => null,
        };

        await files
            .openRead(const LibraryBackupDocumentLocation('content://docs/2'))
            .first;

        expect(calls.last.method, equals('closeRead'));
      });

      test('fail when the platform cannot open the document', () async {
        await expectLater(
          files.openWrite(const LibraryBackupDocumentLocation('content://x')),
          throwsA(isA<LibraryBackupFilesException>()),
        );
        await expectLater(
          files
              .openRead(const LibraryBackupDocumentLocation('content://x'))
              .drain<void>(),
          throwsA(isA<LibraryBackupFilesException>()),
        );
      });
    });

    group('file bytes', () {
      late Directory dir;

      setUp(() => dir = Directory.systemTemp.createTempSync('backup_files_'));
      tearDown(() => dir.deleteSync(recursive: true));

      test('replace what the file held and read back', () async {
        final path = p.join(dir.path, 'library.divinebackup');
        File(path).writeAsBytesSync(List<int>.filled(10, 9));

        final output = await files.openWrite(
          LibraryBackupFileLocation(path),
        );
        await output.sink(const [1, 2, 3]);
        await output.close();

        expect(
          await files
              .openRead(LibraryBackupFileLocation(path))
              .expand((chunk) => chunk)
              .toList(),
          equals(const [1, 2, 3]),
        );
        expect(calls, isEmpty);
      });
    });
  });
}
