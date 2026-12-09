// ABOUTME: Verifies lease ownership with real processes and synthetic files
// ABOUTME: Covers nested ordering, failure release, abandoned callbacks and process exit

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/file_storage_transaction.dart';
import 'package:path/path.dart' as path;

String _dartExecutable() {
  var directory = File(Platform.resolvedExecutable).parent;
  while (directory.parent.path != directory.path) {
    final candidate = File(
      path.join(
        directory.path,
        'bin',
        'cache',
        'dart-sdk',
        'bin',
        Platform.isWindows ? 'dart.exe' : 'dart',
      ),
    );
    if (candidate.existsSync()) return candidate.path;
    directory = directory.parent;
  }
  throw StateError('Cannot locate the Flutter test host Dart SDK');
}

void main() {
  group(FileStorageTransaction, () {
    late Directory directory;
    late File lock;
    late File state;
    late FileStorageTransaction transaction;
    final children = <Process>[];
    final childErrors = <Future<String>>[];

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('storage-lease-test-');
      lock = File(path.join(directory.path, 'lease'));
      state = File(path.join(directory.path, 'state.json'));
      transaction = FileStorageTransaction(lock);
    });
    tearDown(() async {
      for (final child in children) {
        child.kill();
        await child.exitCode;
      }
      children.clear();
      for (final errors in childErrors) {
        expect(await errors, isEmpty);
      }
      childErrors.clear();
      await directory.delete(recursive: true);
    });

    Future<(Process, StreamIterator<String>)> worker(
      String id,
      String mode,
    ) async {
      final process = await Process.start(_dartExecutable(), [
        'test/fixtures/file_storage_transaction_worker.dart',
        lock.path,
        state.path,
        id,
        mode,
      ]);
      children.add(process);
      childErrors.add(process.stderr.transform(utf8.decoder).join());
      final lines = StreamIterator(
        process.stdout.transform(utf8.decoder).transform(const LineSplitter()),
      );
      expect(await lines.moveNext(), isTrue);
      expect(lines.current, 'started');
      return (process, lines);
    }

    test(
      'complete operations exclude a second process and preserve both writes',
      () async {
        final (first, firstLines) = await worker('first', 'hold');
        expect(await firstLines.moveNext(), isTrue);
        expect(firstLines.current, 'entered');
        final probe = await lock.open(mode: FileMode.append);
        try {
          await expectLater(probe.lock(), throwsA(isA<FileSystemException>()));
        } finally {
          await probe.close();
        }
        final (second, secondLines) = await worker('second', 'write');
        first.stdin.writeln('release');
        await first.stdin.flush();
        expect(await first.exitCode, 0);
        expect(await secondLines.moveNext(), isTrue);
        expect(secondLines.current, 'entered');
        expect(await second.exitCode, 0);
        expect(jsonDecode(await state.readAsString()), {
          'first': 'first',
          'second': 'second',
        });
      },
    );

    test(
      'process termination releases its lease for the next process',
      () async {
        final (first, lines) = await worker('first', 'hold');
        expect(await lines.moveNext(), isTrue);
        expect(lines.current, 'entered');
        final (second, secondLines) = await worker('second', 'write');
        first.kill();
        await first.exitCode;
        expect(await secondLines.moveNext(), isTrue);
        expect(secondLines.current, 'entered');
        expect(await second.exitCode, 0);
        expect(jsonDecode(await state.readAsString()), {'second': 'second'});
      },
    );

    test(
      'failure releases the lease and does not poison the local queue',
      () async {
        await expectLater(
          transaction.run<void>(() async {
            throw StateError('synthetic failure');
          }),
          throwsStateError,
        );
        expect(await transaction.run(() async => 42), 42);
        final (child, _) = await worker('after-failure', 'write');
        expect(await child.exitCode, 0);
      },
    );

    test(
      'nested platform siblings serialize while retaining the outer lease',
      () async {
        final values = <int>[];
        await transaction.run(() async {
          await Future.wait(
            List.generate(
              12,
              (index) => transaction.runPlatformOperation(() async {
                final snapshot = List<int>.of(values);
                await Future<void>.delayed(Duration.zero);
                values
                  ..clear()
                  ..addAll([...snapshot, index]);
              }),
            ),
          );
          expect(values, List.generate(12, (index) => index));
        });
      },
    );

    test(
      'a callback retained after completion must acquire a new transaction',
      () async {
        final resume = Completer<void>();
        late Future<void> lateCall;
        final events = <String>[];
        await transaction.run(() async {
          lateCall = () async {
            await resume.future;
            await transaction.runPlatformOperation(
              () async => events.add('late'),
            );
          }();
        });
        await transaction.run(() async {
          events.add('outer-start');
          resume.complete();
          await Future<void>.delayed(Duration.zero);
          events.add('outer-end');
        });
        await lateCall;
        expect(events, ['outer-start', 'outer-end', 'late']);
      },
    );
  });
}
