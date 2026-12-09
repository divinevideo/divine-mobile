// ABOUTME: Tests for the voice-message audio a DmVideoStore keeps: one fetch
// ABOUTME: per message, named for its container, deleted as its videos are.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/services/dm_video_decryptor.dart';
import 'package:openvine/services/dm_video_store.dart';
import 'package:unified_logger/unified_logger.dart';

final String _owner = 'e' * 64;
final Uint8List _audio = Uint8List.fromList(List<int>.generate(64, (i) => i));

DmMessage _voiceMessage() => DmMessage(
  id: 'a' * 64,
  conversationId: 'conversation',
  senderPubkey: 'd' * 64,
  content: 'https://media.divine.video/${'d' * 64}',
  createdAt: 1757385263,
  giftWrapId: 'c' * 64,
  messageKind: 15,
  fileMetadata: DmFileMetadata(
    // What 0xchat calls its AAC files: the name follows the bytes instead.
    fileType: 'audio/mp3',
    encryptionAlgorithm: 'aes-gcm',
    decryptionKey: '00' * 32,
    decryptionNonce: '00' * 12,
    fileHash: null,
  ),
);

/// Notes the part file of every write a store starts, and says so first.
final class _WriteLog extends IOOverrides {
  _WriteLog({this.onWrite});

  final void Function()? onWrite;
  final started = <String>[];

  @override
  File createFile(String path) {
    if (path.endsWith('.part')) {
      started.add(path);
      onWrite?.call();
    }
    return super.createFile(path);
  }
}

/// A folder that is there and can be written to, but cannot be listed, as
/// when the process has too many files open.
class _UnlistableDirectory implements Directory {
  _UnlistableDirectory(this._real);

  final Directory _real;

  @override
  String get path => _real.path;

  @override
  Uri get uri => _real.uri;

  @override
  bool existsSync() => _real.existsSync();

  @override
  Future<Directory> create({bool recursive = false}) =>
      _real.create(recursive: recursive);

  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) => _real.list(recursive: recursive, followLinks: followLinks);

  @override
  List<FileSystemEntity> listSync({
    bool recursive = false,
    bool followLinks = true,
  }) => throw FileSystemException(
    'Directory listing failed',
    path,
    const OSError('Too many open files', 24),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Makes the one folder whose path ends in [suffix] unlistable.
final class _UnlistableFolder extends IOOverrides {
  _UnlistableFolder(this.suffix);

  final String suffix;

  @override
  Directory createDirectory(String path) {
    final real = super.createDirectory(path);
    return path.endsWith(suffix) ? _UnlistableDirectory(real) : real;
  }
}

/// A file whose writes fail as on a full disk.
class _FullDiskFile implements File {
  _FullDiskFile(this._real);

  final File _real;

  @override
  String get path => _real.path;

  @override
  Directory get parent => _real.parent;

  @override
  Uri get uri => _real.uri;

  @override
  bool existsSync() => _real.existsSync();

  @override
  Future<File> writeAsBytes(
    List<int> bytes, {
    FileMode mode = FileMode.write,
    bool flush = false,
  }) => throw FileSystemException(
    'writeFrom failed',
    path,
    const OSError('No space left on device', 28),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Fills the disk for the file being written under a name that holds
/// [nameHolds], and for no other.
final class _FullDiskFor extends IOOverrides {
  _FullDiskFor(this.nameHolds);

  final String nameHolds;

  @override
  File createFile(String path) {
    final real = super.createFile(path);
    return path.endsWith('.part') && path.contains(nameHolds)
        ? _FullDiskFile(real)
        : real;
  }
}

/// Everything logged since the last clear, error text included.
List<String> _loggedLines() => [
  for (final entry in LogCaptureService().getRecentLogs())
    '${entry.message} ${entry.error}',
];

void main() {
  group(DmVideoStore, () {
    late Directory root;
    late DateTime now;
    late int fetches;
    late Future<DmPlayableAudio> Function(DmMessage message) fetch;
    late bool gone;
    late Future<void> Function()? beforeGoneLookup;

    setUp(() {
      root = Directory.systemTemp.createTempSync('dm_video_store_audio_');
      now = DateTime(2026, 10, 20, 12);
      fetches = 0;
      fetch = (_) async => (bytes: _audio, fileExtension: 'm4a');
      gone = false;
      beforeGoneLookup = null;
    });

    tearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });

    DmVideoStore createStore({
      bool fetchesAudio = true,
      int maxBytes = DmVideoStore.defaultMaxBytes,
    }) {
      // Bound to this test's folder: a store an earlier test left behind can
      // still prune, and must not reach this test's files.
      final storeRoot = root;
      return DmVideoStore(
        ownerPubkey: _owner,
        fetchVideo: (
          message, {
          maxBytes,
          timeLimit,
          limitsApply,
          stillWanted,
        }) => throw StateError('a voice message is not fetched as a video'),
        fetchAudio: fetchesAudio
            ? (message) {
                fetches++;
                return fetch(message);
              }
            : null,
        rootDirectory: () async => storeRoot,
        now: () => now,
        maxBytes: maxBytes,
        isMessageGone: (_) async {
          await beforeGoneLookup?.call();
          return gone;
        },
      );
    }

    Directory ownerDir() =>
        Directory('${root.path}/${DmVideoStore.dirName}/$_owner');

    /// Everything kept for the account, none when nothing ever was.
    List<File> keptFiles() => ownerDir().existsSync()
        ? ownerDir().listSync().whereType<File>().toList()
        : const [];

    /// Dates [file] as kept just over [DmVideoStore.defaultMaxAge] ago.
    void keptOverAMonthAgo(File file) => file.setLastModifiedSync(
      now.subtract(DmVideoStore.defaultMaxAge + const Duration(minutes: 1)),
    );

    group('audioFor', () {
      test('keeps the audio under the extension it plays under', () async {
        final message = _voiceMessage();

        final audio = await createStore().audioFor(message);

        expect(audio.path, equals('${ownerDir().path}/${message.id}.m4a'));
        expect(audio.readAsBytesSync(), equals(_audio));
      });

      test('fetches a kept voice message once', () async {
        final store = createStore();
        final message = _voiceMessage();

        final first = await store.audioFor(message);
        first.setLastModifiedSync(now);
        final second = await store.audioFor(message);

        expect(fetches, equals(1));
        expect(second.path, equals(first.path));
      });

      test(
        'fetches again a copy kept more than a month ago that nothing holds',
        () async {
          final store = createStore();
          final message = _voiceMessage();
          final first = await store.audioFor(message);
          first.setLastModifiedSync(now);
          store.releaseAudio(first);
          keptOverAMonthAgo(first);

          await store.audioFor(message);

          expect(fetches, equals(2));
        },
      );

      test('hands out nothing of a message that is gone', () async {
        gone = true;

        await expectLater(
          createStore().audioFor(_voiceMessage()),
          throwsA(isA<DmVideoGoneException>()),
        );

        expect(fetches, equals(0));
        expect(keptFiles(), isEmpty);
      });

      test(
        'writes nothing of a message that went while its audio was fetched',
        () async {
          fetch = (_) async {
            gone = true;
            return (bytes: _audio, fileExtension: 'm4a');
          };
          final writes = _WriteLog();

          await IOOverrides.runWithIOOverrides(
            () => expectLater(
              createStore().audioFor(_voiceMessage()),
              throwsA(isA<DmVideoGoneException>()),
            ),
            writes,
          );

          expect(fetches, equals(1));
          expect(writes.started, isEmpty);
          expect(keptFiles(), isEmpty);
        },
      );

      test(
        'hands out nothing of a message that went while its audio was stored',
        () async {
          final writes = _WriteLog(onWrite: () => gone = true);

          await IOOverrides.runWithIOOverrides(
            () => expectLater(
              createStore().audioFor(_voiceMessage()),
              throwsA(isA<DmVideoGoneException>()),
            ),
            writes,
          );

          expect(writes.started, isNotEmpty);
          expect(keptFiles(), isEmpty);
        },
      );

      test(
        'keeps nothing once the account was removed from this device',
        () async {
          final storeRoot = root;
          fetch = (_) async {
            await DmVideoStore.deleteOwner(
              _owner,
              rootDirectory: () async => storeRoot,
            );
            return (bytes: _audio, fileExtension: 'm4a');
          };

          await expectLater(
            createStore().audioFor(_voiceMessage()),
            throwsA(isA<DmVideoUnavailableException>()),
          );

          expect(fetches, equals(1));
          expect(keptFiles(), isEmpty);
        },
      );

      test('keeps the audio inside the account folder whatever the '
          'extension names', () async {
        fetch = (_) async => (bytes: _audio, fileExtension: '../../m4a');
        final message = _voiceMessage();

        final audio = await createStore().audioFor(message);

        expect(audio.path, equals('${ownerDir().path}/${message.id}.m4a'));
      });

      test('fetches once for callers asking at once, and each holds the '
          'audio', () async {
        final store = createStore();
        final message = _voiceMessage();
        final fetched = Completer<DmPlayableAudio>();
        fetch = (_) => fetched.future;

        final first = store.audioFor(message);
        final second = store.audioFor(message);
        fetched.complete((bytes: _audio, fileExtension: 'm4a'));
        final audio = await first;

        expect(fetches, equals(1));
        expect((await second).path, equals(audio.path));
        keptOverAMonthAgo(audio);
        store.releaseAudio(audio);
        expect(audio.existsSync(), isTrue);
        store.releaseAudio(audio);
        expect(keptFiles(), isEmpty);
      });

      test('fails every caller asking at once when their one fetch fails, '
          'and holds the audio once for the next', () async {
        final store = createStore();
        final message = _voiceMessage();
        final fetched = Completer<DmPlayableAudio>();
        final asked = Completer<void>();
        fetch = (_) {
          asked.complete();
          return fetched.future;
        };
        final first = store.audioFor(message);
        final second = store.audioFor(message);
        final bothFail = Future.wait([
          expectLater(first, throwsA(isA<DmVideoUnavailableException>())),
          expectLater(second, throwsA(isA<DmVideoUnavailableException>())),
        ]);
        await asked.future;
        fetched.completeError(
          const DmVideoUnavailableException(
            'the server did not answer',
            mayPass: true,
          ),
        );
        await bothFail;
        expect(fetches, equals(1));
        expect(keptFiles(), isEmpty);
        fetch = (_) async => (bytes: _audio, fileExtension: 'm4a');

        final audio = await store.audioFor(message);

        expect(fetches, equals(2));
        // Held once: letting go of it once is enough for its age to count.
        keptOverAMonthAgo(audio);
        store.releaseAudio(audio);
        expect(keptFiles(), isEmpty);
      });

      test('holds the audio once for each call in turn', () async {
        final store = createStore();
        final message = _voiceMessage();
        final first = await store.audioFor(message);
        store.releaseAudio(first);

        final second = await store.audioFor(message);

        expect(fetches, equals(1));
        expect(second.path, equals(first.path));
        keptOverAMonthAgo(second);
        store.releaseAudio(second);
        expect(keptFiles(), isEmpty);
      });

      test('keeps nothing of audio that cannot be written, not the record '
          'of it either, and names no file', () async {
        final store = createStore();

        Object? error;
        await IOOverrides.runWithIOOverrides(() async {
          try {
            await store.audioFor(_voiceMessage());
          } on DmVideoUnavailableException catch (caught) {
            error = caught;
          }
        }, _FullDiskFor('.m4a.'));

        expect(
          error,
          isA<DmVideoUnavailableException>().having(
            (error) => error.mayPass,
            'mayPass',
            isTrue,
          ),
        );
        expect('$error', isNot(contains(root.path)));
        expect(keptFiles(), isEmpty);
      });

      test('fetches the audio, and says why, when its folder cannot be '
          'listed', () async {
        await LogCaptureService().clearAllLogs();

        final audio = await IOOverrides.runWithIOOverrides(
          () => createStore().audioFor(_voiceMessage()),
          _UnlistableFolder(_owner),
        );

        expect(fetches, equals(1));
        expect(audio.readAsBytesSync(), equals(_audio));
        final lines = _loggedLines().where(
          (line) => line.contains('kept voice-message audio'),
        );
        expect(lines, hasLength(1));
        expect(lines.single, contains('Too many open files'));
        expect(lines.single, isNot(contains(root.path)));
      });

      test('refuses when it was given no way to fetch audio', () async {
        await expectLater(
          createStore(fetchesAudio: false).audioFor(_voiceMessage()),
          throwsA(isA<DmVideoUnavailableException>()),
        );

        expect(keptFiles(), isEmpty);
      });
    });

    group('prune', () {
      test('deletes audio kept more than a month ago', () async {
        final store = createStore();
        final audio = await store.audioFor(_voiceMessage());
        audio.setLastModifiedSync(now);
        store.releaseAudio(audio);
        keptOverAMonthAgo(audio);
        expect(audio.existsSync(), isTrue);

        await store.prune();

        expect(keptFiles(), isEmpty);
      });

      test(
        'keeps audio a caller holds past its age until it lets go',
        () async {
          final store = createStore();
          final audio = await store.audioFor(_voiceMessage());
          keptOverAMonthAgo(audio);

          await store.prune();
          expect(audio.existsSync(), isTrue);
          store.releaseAudio(audio);

          expect(keptFiles(), isEmpty);
        },
      );

      test(
        'deletes the audio of a message that is gone, held or not',
        () async {
          final store = createStore();
          final audio = await store.audioFor(_voiceMessage());
          audio.setLastModifiedSync(now);
          expect(audio.existsSync(), isTrue);
          gone = true;

          await store.prune();

          expect(keptFiles(), isEmpty);
        },
      );

      test('leaves new audio alone when it runs while that is handed out, '
          'however full the folder', () async {
        final store = createStore(maxBytes: 1);
        var lookups = 0;
        // The third lookup is the last thing before the audio is handed out.
        beforeGoneLookup = () async {
          if (++lookups == 3) await store.prune();
        };

        final audio = await store.audioFor(_voiceMessage());

        expect(lookups, greaterThanOrEqualTo(3));
        expect(audio.existsSync(), isTrue);
      });

      test('leaves kept audio alone when it runs while that is handed out, '
          'however full the folder', () async {
        final store = createStore();
        final message = _voiceMessage();
        final kept = await store.audioFor(message);
        kept.setLastModifiedSync(now);
        store.releaseAudio(kept);
        // The prune that keeping it started is over before lookups count.
        await store.prune();
        final full = createStore(maxBytes: 1);
        var lookups = 0;
        // A kept copy is looked up twice: the second is the last thing
        // before it is handed out.
        beforeGoneLookup = () async {
          if (++lookups == 2) await full.prune();
        };

        final audio = await full.audioFor(message);

        expect(fetches, equals(1));
        expect(audio.existsSync(), isTrue);
      });
    });

    group('account folders', () {
      test('deleteOwner deletes the audio kept for the account', () async {
        final storeRoot = root;
        final audio = await createStore().audioFor(_voiceMessage());
        expect(audio.existsSync(), isTrue);

        await DmVideoStore.deleteOwner(
          _owner,
          rootDirectory: () async => storeRoot,
        );

        expect(audio.existsSync(), isFalse);
      });

      test('sweepOwners deletes audio a kept account kept more than a month '
          'ago', () async {
        final storeRoot = root;
        final store = createStore();
        final audio = await store.audioFor(_voiceMessage());
        audio.setLastModifiedSync(now);
        store.releaseAudio(audio);
        keptOverAMonthAgo(audio);
        expect(audio.existsSync(), isTrue);

        await DmVideoStore.sweepOwners(
          {_owner},
          rootDirectory: () async => storeRoot,
          now: () => now,
        );

        expect(keptFiles(), isEmpty);
      });
    });
  });
}
