// ABOUTME: Tests for DmVoicePlaybackCubit: one voice message at a time played
// ABOUTME: from the file the store keeps, paused, sought, and refused honestly.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/dm/voice_playback/dm_voice_playback_cubit.dart';
import 'package:openvine/services/dm_video_decryptor.dart';
import 'package:openvine/services/dm_video_store.dart';
import 'package:sound_service/sound_service.dart';

/// A player that notes what is asked of it and plays until told to stop.
class _FakePlayer implements LocalAudioPlayer {
  final positions = StreamController<Duration>.broadcast(sync: true);
  final playing = StreamController<bool>.broadcast(sync: true);
  final completions = StreamController<void>.broadcast(sync: true);
  final failures = StreamController<void>.broadcast(sync: true);

  /// What was asked of the player, in order.
  final calls = <String>[];

  /// What loading a file throws, if anything.
  Object? loadError;

  int asked(String call) => calls.where((made) => made == call).length;

  int get loads => calls.where((made) => made.startsWith('load ')).length;

  @override
  Stream<Duration> get positionStream => positions.stream;

  @override
  Stream<bool> get playingStream => playing.stream;

  @override
  Stream<void> get completionStream => completions.stream;

  @override
  Stream<void> get failureStream => failures.stream;

  @override
  Future<Duration?> load(String filePath) async {
    calls.add('load $filePath');
    final error = loadError;
    if (error != null) throw error;
    return _length;
  }

  @override
  Future<void> play() async {
    calls.add('play');
    playing.add(true);
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    playing.add(false);
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
    playing.add(false);
  }

  @override
  Future<void> seek(Duration position) async => calls.add('seek $position');

  @override
  Future<void> dispose() async => calls.add('dispose');

  Future<void> close() => Future.wait([
    positions.close(),
    playing.close(),
    completions.close(),
    failures.close(),
  ]);
}

final String _owner = 'e' * 64;
final Uint8List _audio = Uint8List.fromList(List<int>.generate(64, (i) => i));
const _length = Duration(seconds: 12);

DmMessage _voiceMessage(String idChar) => DmMessage(
  id: idChar * 64,
  conversationId: 'conversation',
  senderPubkey: 'd' * 64,
  content: 'https://media.divine.video/${'d' * 64}',
  createdAt: 1757385263,
  giftWrapId: 'c' * 64,
  messageKind: 15,
  fileMetadata: DmFileMetadata(
    fileType: 'audio/mp3',
    encryptionAlgorithm: 'aes-gcm',
    decryptionKey: '00' * 32,
    decryptionNonce: '00' * 12,
    fileHash: null,
  ),
);

void main() {
  group(DmVoicePlaybackCubit, () {
    late Directory root;
    late _FakePlayer player;
    late int fetches;
    late Future<DmPlayableAudio> Function(DmMessage message) fetch;
    late bool gone;
    late DmVideoStore? store;
    late int playersCreated;
    late DmVoicePlaybackCubit cubit;
    late List<DmVoicePlaybackState> states;
    late List<Object> errors;
    final first = _voiceMessage('a');
    final second = _voiceMessage('b');

    setUp(() {
      root = Directory.systemTemp.createTempSync('dm_voice_playback_');
      final storeRoot = root;
      fetches = 0;
      fetch = (_) async => (bytes: _audio, fileExtension: 'm4a');
      gone = false;
      store = DmVideoStore(
        ownerPubkey: _owner,
        fetchVideo: (
          message, {
          maxBytes,
          timeLimit,
          limitsApply,
          stillWanted,
        }) => throw StateError('a voice message is not fetched as a video'),
        fetchAudio: (message) {
          fetches++;
          return fetch(message);
        },
        rootDirectory: () async => storeRoot,
        isMessageGone: (_) async => gone,
      );

      player = _FakePlayer();

      playersCreated = 0;
      errors = [];
      cubit = _RecordingCubit(
        resolveStore: () => store,
        createPlayer: () {
          playersCreated++;
          return player;
        },
        errors: errors,
      );
      states = [];
      cubit.stream.listen(states.add);
    });

    tearDown(() async {
      await cubit.close();
      await player.close();
      if (root.existsSync()) root.deleteSync(recursive: true);
    });

    /// Whether the store would delete [file] for its age: only audio nothing
    /// holds goes.
    Future<bool> letGoOf(File file) async {
      file.setLastModifiedSync(
        DateTime.now().subtract(
          DmVideoStore.defaultMaxAge + const Duration(minutes: 1),
        ),
      );
      await store!.prune();
      return !file.existsSync();
    }

    File keptAudioOf(DmMessage message) => File(
      '${root.path}/${DmVideoStore.dirName}/$_owner/${message.id}.m4a',
    );

    group('toggle', () {
      test('plays a voice message from the file the store keeps', () async {
        await cubit.toggle(first);
        // The stream hands each state on a turn later than it is emitted.
        await pumpEventQueue();

        expect(
          states,
          equals([
            DmVoicePlaybackState(
              messageId: first.id,
              status: DmVoicePlaybackStatus.loading,
            ),
            DmVoicePlaybackState(
              messageId: first.id,
              status: DmVoicePlaybackStatus.loading,
              duration: _length,
            ),
            DmVoicePlaybackState(
              messageId: first.id,
              status: DmVoicePlaybackStatus.playing,
              duration: _length,
            ),
          ]),
        );
        expect(player.asked('load ${keptAudioOf(first).path}'), equals(1));
        expect(keptAudioOf(first).readAsBytesSync(), equals(_audio));
      });

      test('creates no player until a voice message is played', () async {
        expect(playersCreated, equals(0));

        await cubit.toggle(first);

        expect(playersCreated, equals(1));
      });

      test('pauses the message that plays', () async {
        await cubit.toggle(first);

        await cubit.toggle(first);

        expect(cubit.state.status, equals(DmVoicePlaybackStatus.paused));
        expect(cubit.state.messageId, equals(first.id));
        expect(player.asked('pause'), equals(1));
      });

      test('resumes a paused message without loading it again', () async {
        await cubit.toggle(first);
        await cubit.toggle(first);

        await cubit.toggle(first);

        expect(cubit.state.status, equals(DmVoicePlaybackStatus.playing));
        expect(player.loads, equals(1));
        expect(fetches, equals(1));
      });

      test('ignores a second tap while the first still loads', () async {
        final fetched = Completer<DmPlayableAudio>();
        fetch = (_) => fetched.future;

        final loading = cubit.toggle(first);
        await cubit.toggle(first);
        fetched.complete((bytes: _audio, fileExtension: 'm4a'));
        await loading;

        expect(fetches, equals(1));
        expect(cubit.state.status, equals(DmVoicePlaybackStatus.playing));
      });

      test('stops one message and lets go of its file when another is '
          'played', () async {
        await cubit.toggle(first);

        await cubit.toggle(second);

        expect(cubit.state.messageId, equals(second.id));
        expect(cubit.state.status, equals(DmVoicePlaybackStatus.playing));
        expect(player.asked('stop'), equals(1));
        expect(player.asked('load ${keptAudioOf(second).path}'), equals(1));
        expect(await letGoOf(keptAudioOf(first)), isTrue);
      });

      test('holds the file of the message that plays', () async {
        await cubit.toggle(first);

        expect(await letGoOf(keptAudioOf(first)), isFalse);
      });

      test('plays the later of two messages tapped while the first still '
          'loads, and keeps hold of nothing of the first', () async {
        final fetchedFirst = Completer<DmPlayableAudio>();
        fetch = (message) => message.id == first.id
            ? fetchedFirst.future
            : Future.value((bytes: _audio, fileExtension: 'm4a'));

        final loadingFirst = cubit.toggle(first);
        await cubit.toggle(second);
        fetchedFirst.complete((bytes: _audio, fileExtension: 'm4a'));
        await loadingFirst;

        expect(cubit.state.messageId, equals(second.id));
        expect(cubit.state.status, equals(DmVoicePlaybackStatus.playing));
        expect(player.asked('load ${keptAudioOf(first).path}'), equals(0));
        expect(player.loads, equals(1));
        expect(await letGoOf(keptAudioOf(first)), isTrue);
      });

      test('shows a retracted message as gone, and leaves it alone on a '
          'later tap', () async {
        gone = true;

        await cubit.toggle(first);
        await cubit.toggle(first);

        expect(
          cubit.state,
          equals(
            DmVoicePlaybackState(
              messageId: first.id,
              status: DmVoicePlaybackStatus.gone,
            ),
          ),
        );
        expect(errors, equals([isA<DmVideoGoneException>()]));
        expect(fetches, equals(0));
      });

      test('shows audio that was refused as unplayable, and leaves it alone '
          'on a later tap', () async {
        fetch = (_) async => throw const DmVideoUnavailableException(
          'the audio is in no container that is played',
        );

        await cubit.toggle(first);
        await cubit.toggle(first);

        expect(cubit.state.status, equals(DmVoicePlaybackStatus.unplayable));
        expect(errors, equals([isA<DmVideoUnavailableException>()]));
        expect(fetches, equals(1));
      });

      test('shows a download that may pass as failed, and tries it again on '
          'the next tap', () async {
        fetch = (_) async => throw const DmVideoUnavailableException(
          'the server did not answer',
          mayPass: true,
        );
        await cubit.toggle(first);
        expect(cubit.state.status, equals(DmVoicePlaybackStatus.failed));
        fetch = (_) async => (bytes: _audio, fileExtension: 'm4a');

        await cubit.toggle(first);

        expect(cubit.state.status, equals(DmVoicePlaybackStatus.playing));
        expect(fetches, equals(2));
      });

      test('shows audio the platform cannot play as unplayable, and lets go '
          'of its file', () async {
        player.loadError = const LocalAudioUnplayableException();

        await cubit.toggle(first);

        expect(cubit.state.status, equals(DmVoicePlaybackStatus.unplayable));
        expect(errors, equals([isA<LocalAudioUnplayableException>()]));
        expect(await letGoOf(keptAudioOf(first)), isTrue);
      });

      test('shows the message as unplayable when no account is signed '
          'in', () async {
        final kept = store!;
        store = null;
        addTearDown(() => store = kept);

        await cubit.toggle(first);

        expect(cubit.state.status, equals(DmVoicePlaybackStatus.unplayable));
        expect(playersCreated, equals(0));
      });
    });

    group('playback', () {
      test('follows the position as the message plays', () async {
        await cubit.toggle(first);

        player.positions.add(const Duration(seconds: 3));

        expect(cubit.state.position, equals(const Duration(seconds: 3)));
        expect(cubit.state.progress, equals(0.25));
      });

      test('rewinds to the start when the audio ends, ready to play '
          'again', () async {
        await cubit.toggle(first);
        player.positions.add(_length);

        player.completions.add(null);
        await pumpEventQueue();

        expect(
          cubit.state,
          equals(
            DmVoicePlaybackState(
              messageId: first.id,
              status: DmVoicePlaybackStatus.paused,
              duration: _length,
            ),
          ),
        );
        expect(
          player.calls,
          containsAllInOrder(['pause', 'seek ${Duration.zero}']),
        );
      });

      test('shows a failure while the message plays as unplayable', () async {
        await cubit.toggle(first);

        player.failures.add(null);
        await pumpEventQueue();

        expect(cubit.state.status, equals(DmVoicePlaybackStatus.unplayable));
        expect(await letGoOf(keptAudioOf(first)), isTrue);
      });
    });

    group('seek', () {
      test('moves within the message that plays', () async {
        await cubit.toggle(first);

        await cubit.seek(first.id, const Duration(seconds: 5));

        expect(cubit.state.position, equals(const Duration(seconds: 5)));
        expect(player.asked('seek ${const Duration(seconds: 5)}'), equals(1));
      });

      test('stays within the length of the audio', () async {
        await cubit.toggle(first);

        await cubit.seek(first.id, const Duration(minutes: 5));

        expect(cubit.state.position, equals(_length));
        expect(player.asked('seek $_length'), equals(1));
      });

      test('ignores a message that is not the one loaded', () async {
        await cubit.toggle(first);

        await cubit.seek(second.id, const Duration(seconds: 5));

        expect(cubit.state.position, equals(Duration.zero));
        expect(player.calls.where((call) => call.startsWith('seek ')), isEmpty);
      });
    });

    group('forMessage', () {
      test('gives the message that plays its state, and any other an idle '
          'one', () async {
        await cubit.toggle(first);

        expect(cubit.state.forMessage(first.id), equals(cubit.state));
        expect(
          cubit.state.forMessage(second.id),
          equals(const DmVoicePlaybackState()),
        );
      });
    });

    group('close', () {
      test('stops playback, lets go of the file and releases the '
          'player', () async {
        await cubit.toggle(first);

        await cubit.close();

        expect(player.calls, containsAllInOrder(['stop', 'dispose']));
        expect(await letGoOf(keptAudioOf(first)), isTrue);
      });

      test('plays nothing that finishes loading after it closed', () async {
        final fetched = Completer<DmPlayableAudio>();
        fetch = (_) => fetched.future;
        final loading = cubit.toggle(first);
        await pumpEventQueue();

        await cubit.close();
        fetched.complete((bytes: _audio, fileExtension: 'm4a'));
        await loading;

        expect(player.loads, equals(0));
        expect(await letGoOf(keptAudioOf(first)), isTrue);
      });
    });
  });
}

/// A [DmVoicePlaybackCubit] that notes what it reports through `addError`.
class _RecordingCubit extends DmVoicePlaybackCubit {
  _RecordingCubit({
    required super.resolveStore,
    required super.createPlayer,
    required this.errors,
  });

  final List<Object> errors;

  @override
  void onError(Object error, StackTrace stackTrace) {
    errors.add(error);
    super.onError(error, stackTrace);
  }
}
