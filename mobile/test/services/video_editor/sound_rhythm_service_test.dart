import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/models/video_editor/sound_rhythm.dart';
import 'package:openvine/services/video_editor/sound_rhythm_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../helpers/audio_samples.dart';

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

Duration _s(int seconds) => Duration(seconds: seconds);

const _assetKey = 'sound_rhythm:v1:asset:assets/sounds/drums.mp3';

AudioEvent _bundledSound() => AudioEvent(
  id: 'bundled_drums',
  pubkey: AudioEvent.bundledMarker,
  createdAt: 0,
  url: 'asset://assets/sounds/drums.mp3',
);

/// A store whose every read and write fails, like a cache that never
/// started.
class _BrokenStore implements SoundRhythmStore {
  @override
  Future<SoundRhythm?> read(String key) async =>
      throw StateError('not initialised');

  @override
  Future<void> write(String key, SoundRhythm rhythm) async =>
      throw const FileSystemException('disk full');
}

class _MemoryStore implements SoundRhythmStore {
  final kept = <String, SoundRhythm>{};

  @override
  Future<SoundRhythm?> read(String key) async => kept[key];

  @override
  Future<void> write(String key, SoundRhythm rhythm) async =>
      kept[key] = rhythm;
}

/// How long the drum loop's file is.
Future<Duration> _fiftySeconds(EditorVideo media) async => _s(50);

/// Reads a 50 s drum loop with a kick every half second from 0.25 s, and
/// remembers what it was asked for.
class _DrumLoop {
  final asked = <AudioExtractConfigs>[];

  /// The read that throws instead, counted from 1.
  int? failingRead;

  Future<Uint8List> call(AudioExtractConfigs configs) async {
    asked.add(configs);
    if (asked.length == failingRead) {
      throw const FileSystemException('unreadable');
    }
    return drumLoopWav(configs, fileLength: _s(50));
  }
}

void main() {
  group(SoundRhythmService, () {
    group('analyze', () {
      test('reads the piece around where the user is first, then outward, '
          'and ends with every kick of the sound once', () async {
        final drums = _DrumLoop();
        final service = SoundRhythmService(
          extractAudio: drums.call,
          durationOf: _fiftySeconds,
          store: _MemoryStore(),
        );

        final rhythms = await service
            .analyze(_bundledSound(), length: _s(50), around: _s(25))
            .toList();

        expect(
          [
            for (final configs in drums.asked)
              (configs.startTime, configs.endTime),
          ],
          equals([(_s(19), _s(41)), (_s(39), _s(50)), (Duration.zero, _s(21))]),
        );
        expect(rhythms.map((rhythm) => rhythm.isComplete), [
          false,
          false,
          true,
        ]);
        expect(
          rhythms.first.onsets,
          everyElement(
            allOf(greaterThanOrEqualTo(_s(20)), lessThan(_s(40))),
          ),
        );
        final onsets = rhythms.last.onsets;
        expect(onsets, hasLength(100));
        for (var i = 0; i < onsets.length; i++) {
          final kick = _ms(250 + 500 * i);
          expect(
            (onsets[i] - kick).abs(),
            lessThanOrEqualTo(_ms(10)),
            reason: 'hit $i at ${onsets[i]}',
          );
        }
        final tempo = rhythms.last.tempo!;
        expect(tempo.isSteady, isTrue);
        expect((tempo.beat - _ms(500)).abs(), lessThanOrEqualTo(_ms(1)));
      });

      test("keeps only the complete rhythm, under the sound's key", () async {
        final store = _MemoryStore();
        final service = SoundRhythmService(
          extractAudio: _DrumLoop().call,
          durationOf: _fiftySeconds,
          store: store,
        );

        final rhythms = await service
            .analyze(_bundledSound(), length: _s(50), around: Duration.zero)
            .toList();

        expect(store.kept.keys, equals([_assetKey]));
        expect(store.kept[_assetKey], equals(rhythms.last));
        expect(store.kept[_assetKey]!.isComplete, isTrue);
      });

      test('emits a kept rhythm alone, without reading the sound', () async {
        final drums = _DrumLoop();
        final kept = SoundRhythm(onsets: [_ms(250)], isComplete: true);
        final store = _MemoryStore()..kept[_assetKey] = kept;
        final service = SoundRhythmService(
          extractAudio: drums.call,
          durationOf: _fiftySeconds,
          store: store,
        );

        final rhythms = await service
            .analyze(_bundledSound(), length: _s(50), around: Duration.zero)
            .toList();

        expect(rhythms, equals([kept]));
        expect(drums.asked, isEmpty);
      });

      test('reads a sound again when what was kept is not complete', () async {
        final drums = _DrumLoop();
        final store = _MemoryStore()
          ..kept[_assetKey] = SoundRhythm(onsets: [_ms(250)]);
        final service = SoundRhythmService(
          extractAudio: drums.call,
          durationOf: _fiftySeconds,
          store: store,
        );

        final rhythms = await service
            .analyze(_bundledSound(), length: _s(50), around: Duration.zero)
            .toList();

        expect(drums.asked, hasLength(3));
        expect(rhythms.last.onsets, hasLength(100));
      });

      test('reads no further than its file lasts when a sound claims to be '
          'longer', () async {
        final drums = _DrumLoop();
        final service = SoundRhythmService(
          extractAudio: drums.call,
          durationOf: _fiftySeconds,
          store: _MemoryStore(),
        );

        final rhythms = await service
            .analyze(_bundledSound(), length: _s(120), around: Duration.zero)
            .toList();

        expect(drums.asked, hasLength(3));
        expect(drums.asked.last.endTime, _s(50));
        expect(rhythms.last.length, _s(50));
      });

      test('reads as far as a sound claims when its file cannot tell how '
          'long it is', () async {
        final drums = _DrumLoop();
        final service = SoundRhythmService(
          extractAudio: drums.call,
          durationOf: (_) async => throw const FileSystemException('unknown'),
          store: _MemoryStore(),
        );

        final rhythms = await service
            .analyze(_bundledSound(), length: _s(50), around: Duration.zero)
            .toList();

        expect(drums.asked, hasLength(3));
        expect(rhythms.last.length, _s(50));
      });

      test('reads a sound and keeps the whole rhythm when the store '
          'fails', () async {
        final drums = _DrumLoop();
        final service = SoundRhythmService(
          extractAudio: drums.call,
          durationOf: _fiftySeconds,
          store: _BrokenStore(),
        );

        final rhythms = await service
            .analyze(_bundledSound(), length: _s(50), around: Duration.zero)
            .toList();

        expect(drums.asked, hasLength(3));
        expect(rhythms.last.isComplete, isTrue);
        expect(rhythms.last.onsets, hasLength(100));
      });

      test('throws for a sound with no source', () {
        final service = SoundRhythmService(
          extractAudio: _DrumLoop().call,
          durationOf: _fiftySeconds,
          store: _MemoryStore(),
        );
        final sound = AudioEvent(id: 'silent', pubkey: 'p', createdAt: 0);

        expect(
          service.analyze(sound, length: _s(10), around: Duration.zero),
          emitsError(isStateError),
        );
      });

      test('keeps what it read before a piece that cannot be read, and keeps '
          'nothing in the store', () async {
        final drums = _DrumLoop()..failingRead = 2;
        final store = _MemoryStore();
        final service = SoundRhythmService(
          extractAudio: drums.call,
          durationOf: _fiftySeconds,
          store: store,
        );

        await expectLater(
          service.analyze(_bundledSound(), length: _s(50), around: _s(25)),
          emitsInOrder([
            isA<SoundRhythm>().having(
              (rhythm) => rhythm.isComplete,
              'isComplete',
              isFalse,
            ),
            emitsError(isA<FileSystemException>()),
          ]),
        );
        expect(store.kept, isEmpty);
      });
    });

    group('piecesAround', () {
      test('starts with the piece holding the position, then alternates '
          'after and before it, nearest first', () {
        expect(
          SoundRhythmService.piecesAround(_s(70), _s(25)),
          equals([
            (from: _s(20), to: _s(40)),
            (from: _s(40), to: _s(60)),
            (from: Duration.zero, to: _s(20)),
            (from: _s(60), to: _s(70)),
          ]),
        );
      });

      test('starts with the last piece for a position past the end', () {
        expect(
          SoundRhythmService.piecesAround(_s(30), _s(90)),
          equals([
            (from: _s(20), to: _s(30)),
            (from: Duration.zero, to: _s(20)),
          ]),
        );
      });

      test('has no pieces for a sound with no length', () {
        expect(
          SoundRhythmService.piecesAround(Duration.zero, Duration.zero),
          isEmpty,
        );
      });
    });

    group('cacheKeyFor', () {
      test('knows a bundled sound by its asset', () async {
        expect(
          await SoundRhythmService.cacheKeyFor(_bundledSound()),
          equals(_assetKey),
        );
      });

      test('knows a network sound by its hash, else by its address', () async {
        final hashed = AudioEvent(
          id: 'a',
          pubkey: 'p',
          createdAt: 0,
          url: 'https://media.example/a.mp3',
          sha256: 'abc123',
        );
        final unhashed = AudioEvent(
          id: 'b',
          pubkey: 'p',
          createdAt: 0,
          url: 'https://media.example/b.mp3',
        );

        expect(
          await SoundRhythmService.cacheKeyFor(hashed),
          equals('sound_rhythm:v1:sha256:abc123'),
        );
        expect(
          await SoundRhythmService.cacheKeyFor(unhashed),
          equals('sound_rhythm:v1:url:https://media.example/b.mp3'),
        );
      });

      test('knows a file by its path and content, and a missing file or a '
          'sound with no source not at all', () async {
        final directory = await Directory.systemTemp.createTemp('rhythm');
        addTearDown(() => directory.delete(recursive: true));
        final file = File('${directory.path}/sound.wav')
          ..writeAsBytesSync(List.filled(10, 0));
        AudioEvent sound(String path) => AudioEvent.fromLocalImport(
          id: 'local',
          filePath: path,
          createdAt: 0,
          title: 'Sound',
          mimeType: 'audio/wav',
        );

        final before = await SoundRhythmService.cacheKeyFor(sound(file.path));
        file.writeAsBytesSync(List.filled(20, 0));
        final after = await SoundRhythmService.cacheKeyFor(sound(file.path));

        expect(before, startsWith('sound_rhythm:v1:file:${file.path}:10:'));
        expect(after, startsWith('sound_rhythm:v1:file:${file.path}:20:'));
        expect(
          await SoundRhythmService.cacheKeyFor(
            sound('${directory.path}/gone.wav'),
          ),
          isNull,
        );
        expect(
          await SoundRhythmService.cacheKeyFor(
            AudioEvent(id: 'silent', pubkey: 'p', createdAt: 0),
          ),
          isNull,
        );
      });
    });
  });
}
