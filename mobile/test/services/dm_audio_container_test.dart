// ABOUTME: Tests recognizing a voice message's container from its bytes,
// ABOUTME: against real files encoded by ffmpeg (test/fixtures/dm_audio).

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/dm_audio_container.dart';

Uint8List _fixture(String name) =>
    File('test/fixtures/dm_audio/$name').readAsBytesSync();

Uint8List _bytes(List<Object> parts) => Uint8List.fromList([
  for (final part in parts)
    if (part is String) ...latin1.encode(part) else ...part as List<int>,
]);

void main() {
  group(DmAudioContainer, () {
    group('detect', () {
      test('recognizes AAC in MP4', () {
        expect(
          DmAudioContainer.detect(_fixture('voice.m4a')),
          DmAudioContainer.mp4Aac,
        );
      });

      test('recognizes Opus in WebM', () {
        expect(
          DmAudioContainer.detect(_fixture('voice.webm')),
          DmAudioContainer.webmOpus,
        );
      });

      test('recognizes Opus in Ogg', () {
        expect(
          DmAudioContainer.detect(_fixture('voice.ogg')),
          DmAudioContainer.oggOpus,
        );
      });

      test('recognizes WAV', () {
        expect(
          DmAudioContainer.detect(_fixture('voice.wav')),
          DmAudioContainer.wav,
        );
      });

      test('refuses MP3', () {
        expect(DmAudioContainer.detect(_fixture('voice.mp3')), isNull);
      });

      test('refuses an MP4 that carries a video track', () {
        expect(DmAudioContainer.detect(_fixture('video.mp4')), isNull);
      });

      test('refuses an MP4 with no AAC track', () {
        final moov = _bytes([
          [0, 0, 0, 16],
          'moov',
          [0, 0, 0, 8],
          'free',
        ]);
        final file = _bytes([
          [0, 0, 0, 16],
          'ftypM4A ',
          [0, 0, 0, 0],
          moov,
        ]);

        expect(DmAudioContainer.detect(file), isNull);
      });

      test('refuses an Ogg file that is not Opus', () {
        final page = _bytes([
          'OggS',
          [0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
          [1, 30],
          [1],
          'vorbis',
          List<int>.filled(23, 0),
        ]);

        expect(DmAudioContainer.detect(page), isNull);
      });

      test('refuses a WebM file whose audio is not Opus', () {
        final file = _bytes([
          [0x1A, 0x45, 0xDF, 0xA3, 0x9F, 0x42, 0x82, 0x84],
          'webm',
          List<int>.filled(32, 0),
          'A_VORBIS',
          List<int>.filled(32, 0),
        ]);

        expect(DmAudioContainer.detect(file), isNull);
      });

      test('refuses a WebM file that carries a video track', () {
        final file = _bytes([
          [0x1A, 0x45, 0xDF, 0xA3, 0x9F, 0x42, 0x82, 0x84],
          'webm',
          List<int>.filled(32, 0),
          'V_VP9',
          List<int>.filled(8, 0),
          'A_OPUS',
          List<int>.filled(32, 0),
        ]);

        expect(DmAudioContainer.detect(file), isNull);
      });

      test('refuses bytes too short to be any container', () {
        expect(DmAudioContainer.detect(Uint8List(0)), isNull);
        expect(DmAudioContainer.detect(_bytes(['RIFF'])), isNull);
        expect(DmAudioContainer.detect(_bytes(['OggS'])), isNull);
      });

      test('refuses a file cut off inside its first box', () {
        final cut = _fixture('voice.m4a').sublist(0, 12);

        expect(DmAudioContainer.detect(cut), isNull);
      });
    });

    group('fileExtension', () {
      test('is the one a player expects for each container', () {
        expect(DmAudioContainer.mp4Aac.fileExtension, equals('m4a'));
        expect(DmAudioContainer.webmOpus.fileExtension, equals('webm'));
        expect(DmAudioContainer.oggOpus.fileExtension, equals('ogg'));
        expect(DmAudioContainer.wav.fileExtension, equals('wav'));
      });
    });
  });
}
