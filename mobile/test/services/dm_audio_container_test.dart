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

/// An MP4 box: a four-byte length, [type], then [body].
List<int> _box(String type, List<int> body) {
  final length = 8 + body.length;
  return [
    length >> 24 & 0xFF,
    length >> 16 & 0xFF,
    length >> 8 & 0xFF,
    length & 0xFF,
    ...type.codeUnits,
    ...body,
  ];
}

/// A file-type box of [major] and the brands it is [compatible] with.
List<int> _fileType(String major, [List<String> compatible = const []]) =>
    _box('ftyp', [
      ...major.codeUnits,
      ...[0, 0, 0, 0],
      for (final brand in compatible) ...brand.codeUnits,
    ]);

/// A movie box of one AAC track and no video, with [inMovie] before the
/// track, [inTrack] before what is in it and [afterTrack] after it.
List<int> _aacMovie({
  List<int> inMovie = const [],
  List<int> inTrack = const [],
  List<int> afterTrack = const [],
  int objectType = 0x40,
  int audioObjectType = 2,
}) => _box('moov', [
  ...inMovie,
  ..._box('trak', [
    ...inTrack,
    ..._box('mdia', [
      ..._box('hdlr', [...List.filled(8, 0), ...'soun'.codeUnits]),
      ..._box(
        'minf',
        _box(
          'stbl',
          _box('stsd', [
            ...[0, 0, 0, 0, 0, 0, 0, 1], // FullBox header and one entry.
            ..._box('mp4a', [
              ...List.filled(28, 0), // AudioSampleEntry version 0.
              ..._box('esds', [
                ...[0, 0, 0, 0], // FullBox header.
                ...[3, 22, 0, 1, 0], // ES_Descriptor, stream ID and flags.
                ...[4, 17, objectType, 0x15], // DecoderConfigDescriptor.
                ...List.filled(11, 0), // Buffer size and bitrates.
                ...[5, 2, audioObjectType << 3 | 4, 8], // AudioSpecificConfig.
              ]),
            ]),
          ]),
        ),
      ),
    ]),
  ]),
  ...afterTrack,
]);

/// A WAV file of a format chunk of [formatLength] bytes and four bytes of
/// audio.
Uint8List _wavWithFormatOf(
  int formatLength, {
  List<int> format = const [1, 0],
}) => _bytes([
  'RIFF',
  [0, 0, 0, 0],
  'WAVEfmt ',
  [formatLength & 0xFF, formatLength >> 8, 0, 0],
  Uint8List(formatLength)..setRange(0, format.length, format),
  'data',
  [4, 0, 0, 0],
  [1, 2, 3, 4],
]);

/// A movie box of one video track.
List<int> _videoMovie() => _box(
  'moov',
  _box(
    'trak',
    _box('mdia', _box('hdlr', [...List.filled(8, 0), ...'vide'.codeUnits])),
  ),
);

/// [wav] with the four-byte length of its first [chunk] chunk set to
/// [length].
Uint8List _withChunkLength(Uint8List wav, String chunk, int length) {
  final at = latin1.decode(wav).indexOf(chunk);
  expect(at, greaterThan(0));
  return Uint8List.fromList(wav)
    ..buffer.asByteData().setUint32(at + 4, length, Endian.little);
}

/// A WebM element: [id], a one-byte length, then [body].
List<int> _element(List<int> id, List<int> body) {
  expect(body.length, lessThan(127));
  return [...id, 0x80 | body.length, ...body];
}

const _tracksId = [0x16, 0x54, 0xAE, 0x6B];

/// A WebM track entry: its number and its codec.
List<int> _track(int number, String codec) => _element(
  [0xAE],
  [
    ..._element([0xD7], [number]),
    ..._element([0x86], codec.codeUnits),
  ],
);

/// A WebM file that declares [tracks], then holds [afterTracks].
Uint8List _webm(
  List<int> tracks, {
  String docType = 'webm',
  List<int> afterTracks = const [],
}) => Uint8List.fromList([
  ..._element([
    0x1A,
    0x45,
    0xDF,
    0xA3,
  ], _element([0x42, 0x82], docType.codeUnits)),
  // A segment without its length, as a recorder writes it.
  ...[0x18, 0x53, 0x80, 0x67, 0xFF],
  ..._element(_tracksId, tracks),
  ...afterTracks,
]);

void main() {
  group(DmAudioContainer, () {
    group('detect', () {
      test('recognizes AAC in MP4', () {
        expect(
          DmAudioContainer.detect(_fixture('voice.m4a')),
          equals(DmAudioContainer.mp4Aac),
        );
      });

      test('recognizes Opus in WebM', () {
        expect(
          DmAudioContainer.detect(_fixture('voice.webm')),
          equals(DmAudioContainer.webmOpus),
        );
      });

      test('recognizes Opus in Ogg', () {
        expect(
          DmAudioContainer.detect(_fixture('voice.ogg')),
          equals(DmAudioContainer.oggOpus),
        );
      });

      test('recognizes WAV', () {
        expect(
          DmAudioContainer.detect(_fixture('voice.wav')),
          equals(DmAudioContainer.wav),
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

      test('refuses MP3 in an MP4 audio sample entry', () {
        final file = _bytes([_fileType('isom'), _aacMovie(objectType: 0x69)]);

        expect(DmAudioContainer.detect(file), isNull);
      });

      test('refuses CELP in an MPEG-4 audio sample entry', () {
        final file = _bytes([_fileType('isom'), _aacMovie(audioObjectType: 8)]);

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

      test('recognizes a WebM file whose only track is Opus', () {
        expect(
          DmAudioContainer.detect(_webm(_track(1, 'A_OPUS'))),
          equals(DmAudioContainer.webmOpus),
        );
      });

      test('refuses a WebM file whose audio is not Opus', () {
        expect(DmAudioContainer.detect(_webm(_track(1, 'A_VORBIS'))), isNull);
      });

      test('refuses a WebM file that carries a video track', () {
        final file = _webm([..._track(1, 'A_OPUS'), ..._track(2, 'V_VP9')]);

        expect(DmAudioContainer.detect(file), isNull);
      });

      test('refuses a video track behind bytes that only look like the start '
          'of the audio', () {
        // Padding that holds the four bytes a cluster starts with.
        final padding = _element([0xEC], [0x1F, 0x43, 0xB6, 0x75]);

        final file = _webm([
          ..._track(1, 'A_OPUS'),
          ...padding,
          ..._track(2, 'V_VP9'),
        ]);

        expect(DmAudioContainer.detect(file), isNull);
      });

      test('refuses a video track declared far into the file', () {
        final file = _webm(
          _track(1, 'A_OPUS'),
          afterTracks: [
            // 70,000 bytes of padding, its length written in three bytes.
            ...[0xEC, 0x21, 0x11, 0x70],
            ...List<int>.filled(70000, 0),
            ..._element(_tracksId, _track(2, 'V_VP9')),
          ],
        );

        expect(DmAudioContainer.detect(file), isNull);
      });

      test('refuses a Matroska file that is not WebM', () {
        expect(
          DmAudioContainer.detect(
            _webm(_track(1, 'A_OPUS'), docType: 'matroska'),
          ),
          isNull,
        );
      });

      group('of an MP4 file, takes only what the Android player reads as '
          'MP4, since it offers a file it does not to its readers of '
          'other formats, some of which carry video', () {
        for (final major in ['M4A ', 'isom', 'mp42', '3gp4']) {
          test('takes a file of the brand "$major"', () {
            final file = _bytes([_fileType(major), _aacMovie()]);

            expect(
              DmAudioContainer.detect(file),
              equals(DmAudioContainer.mp4Aac),
            );
          });
        }

        test('takes a file for a brand it is compatible with', () {
          final file = _bytes([
            _fileType('zzzz', ['yyyy', 'isom']),
            _aacMovie(),
          ]);

          expect(
            DmAudioContainer.detect(file),
            equals(DmAudioContainer.mp4Aac),
          );
        });

        test('refuses a file of no brand that player knows', () {
          final file = _bytes([
            _fileType('zzzz', ['yyyy']),
            _aacMovie(),
          ]);

          expect(DmAudioContainer.detect(file), isNull);
        });

        test('refuses a file of no brand that player knows though media '
            'data follows, which alone would do for a file without a '
            'file-type box', () {
          final file = _bytes([
            _fileType('zzzz', ['yyyy']),
            _box('mdat', [1, 2, 3, 4]),
            _aacMovie(),
          ]);

          expect(DmAudioContainer.detect(file), isNull);
        });

        test('refuses a file-type box too long for that player to read, '
            'whatever brands it names', () {
          final file = _bytes([
            _fileType('M4A ', List.filled(1100, 'isom')),
            _aacMovie(),
          ]);

          expect(DmAudioContainer.detect(file), isNull);
        });

        for (final (where, movie) in [
          ('its movie', _aacMovie(inMovie: [0, 0, 0, 4, ...'junk'.codeUnits])),
          ('a track', _aacMovie(inTrack: [0, 0, 0, 4, ...'junk'.codeUnits])),
        ]) {
          test('refuses a file with a box in $where shorter than its own '
              'header', () {
            final file = _bytes([_fileType('M4A '), movie]);

            expect(DmAudioContainer.detect(file), isNull);
          });
        }

        test('refuses a file that ends partway through the header of a '
            'box', () {
          final file = _bytes([
            _fileType('M4A '),
            _aacMovie(),
            [0, 0, 0],
          ]);

          expect(DmAudioContainer.detect(file), isNull);
        });

        test('takes a file whose movie holds an empty box of padding', () {
          final file = _bytes([
            _fileType('M4A '),
            _aacMovie(inMovie: _box('free', const [])),
          ]);

          expect(
            DmAudioContainer.detect(file),
            equals(DmAudioContainer.mp4Aac),
          );
        });
      });

      group('of an MP4 file, refuses what that player would read '
          'differently from this check or cannot read safely', () {
        for (final wrapper in [
          'edts',
          'trak',
          'mdia',
          'minf',
          'stbl',
          'axte',
          'meta',
          'mvex',
          'traf',
          'moof',
        ]) {
          test('a movie box inside a "$wrapper" box ahead of the real one, '
              'which that player would step into and play', () {
            final file = _bytes([
              _fileType('M4A '),
              _box(wrapper, _videoMovie()),
              _aacMovie(),
            ]);

            expect(DmAudioContainer.detect(file), isNull);
          });
        }

        test('takes a file with padding ahead of its movie box, whatever '
            'the padding holds', () {
          final file = _bytes([
            _fileType('M4A '),
            _box('free', _videoMovie()),
            _aacMovie(),
          ]);

          expect(
            DmAudioContainer.detect(file),
            equals(DmAudioContainer.mp4Aac),
          );
        });

        test('a box inside the movie box that claims to reach past it', () {
          final file = _bytes([
            _fileType('M4A '),
            _aacMovie(inMovie: [0x7F, 0xFF, 0xFF, 0xFF, ...'mvhd'.codeUnits]),
            _box('mdat', [1, 2, 3, 4]),
          ]);

          expect(DmAudioContainer.detect(file), isNull);
        });

        test('a box inside a track that claims to reach past it', () {
          final file = _bytes([
            _fileType('M4A '),
            _aacMovie(inTrack: [0, 1, 0, 0, ...'tkhd'.codeUnits]),
            _box('mdat', [1, 2, 3, 4]),
          ]);

          expect(DmAudioContainer.detect(file), isNull);
        });

        test('a movie box with bytes left over after its last box', () {
          final file = _bytes([
            _fileType('M4A '),
            _aacMovie(afterTrack: [0, 0, 0]),
            _box('mdat', [1, 2, 3, 4]),
          ]);

          expect(DmAudioContainer.detect(file), isNull);
        });
      });

      group('of a WAV file', () {
        test('refuses MPEG Layer III inside a WAV file', () {
          final mp3 = _wavWithFormatOf(30, format: [0x55, 0]);

          expect(DmAudioContainer.detect(mp3), isNull);
        });

        test('recognizes PCM with the WAVE_FORMAT_EXTENSIBLE header', () {
          final pcm = _wavWithFormatOf(
            40,
            format: [
              0xfe, 0xff, // WAVE_FORMAT_EXTENSIBLE.
              ...List.filled(14, 0),
              22, 0, // Extension bytes.
              ...List.filled(6, 0),
              1, 0, 0, 0, 0, 0, 0x10, 0, 0x80, 0, 0, 0xaa, 0, 0x38, 0x9b, 0x71,
            ],
          );

          expect(DmAudioContainer.detect(pcm), equals(DmAudioContainer.wav));
        });

        final wav = _fixture('voice.wav');

        test('takes a format chunk as long as a format is', () {
          for (final length in [16, 18, 40, 1024]) {
            expect(
              DmAudioContainer.detect(_wavWithFormatOf(length)),
              equals(DmAudioContainer.wav),
              reason: 'a format of $length bytes',
            );
          }
        });

        test('refuses a format chunk longer than a format is, or shorter, '
            'though the file holds all of it', () {
          expect(DmAudioContainer.detect(_wavWithFormatOf(1026)), isNull);
          expect(DmAudioContainer.detect(_wavWithFormatOf(8)), isNull);
        });

        test('refuses a format chunk that claims more than the file '
            'holds', () {
          expect(
            DmAudioContainer.detect(
              _withChunkLength(wav, 'fmt ', 200 * 1024 * 1024),
            ),
            isNull,
          );
        });

        test('refuses a file with no audio data chunk', () {
          final at = latin1.decode(wav).indexOf('data');
          expect(at, greaterThan(0));

          expect(DmAudioContainer.detect(wav.sublist(0, at)), isNull);
        });

        test('refuses a chunk ahead of the audio that claims to reach past '
            'the file', () {
          final at = latin1.decode(wav).indexOf('data');
          final file = _bytes([
            wav.sublist(0, at),
            'LIST',
            [0xFF, 0xFF, 0xFF, 0x7F],
            wav.sublist(at),
          ]);

          expect(DmAudioContainer.detect(file), isNull);
        });

        test('takes a file whose audio data claims more than the file '
            'holds, as a recorder that writes while it records leaves '
            'it', () {
          expect(
            DmAudioContainer.detect(_withChunkLength(wav, 'data', 0xFFFFFFFF)),
            equals(DmAudioContainer.wav),
          );
        });
      });

      test('refuses an MP4 whose box claims a length no file has', () {
        final file = _bytes([
          [0, 0, 0, 16],
          'ftypM4A ',
          [0, 0, 0, 0],
          // A box whose 64-bit length is the largest there is.
          [0, 0, 0, 1],
          'free',
          [0x7F, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF],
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

    group('dmMp4WithoutMetadata', () {
      final aac = _fixture('voice.m4a');

      test('accepts and removes metadata containing video text', () {
        final file = _bytes([
          _fileType('M4A '),
          _aacMovie(inMovie: _box('udta', 'video note'.codeUnits)),
        ]);

        expect(latin1.decode(dmMp4WithoutMetadata(file)), contains('free'));
      });

      test('turns the metadata boxes of a movie into padding, and leaves '
          'every length and all else as it was', () {
        expect(latin1.decode(aac), contains('udta'));

        final played = dmMp4WithoutMetadata(aac);

        expect(played, hasLength(aac.length));
        expect(latin1.decode(played), isNot(contains('udta')));
        // Nothing changed but box types: each a `udta` or a `meta` that is
        // now `free`.
        final retyped = <int>{
          for (var at = 0; at + 4 <= aac.length; at++)
            if (latin1.decode(played.sublist(at, at + 4)) == 'free' &&
                const [
                  'udta',
                  'meta',
                ].contains(latin1.decode(aac.sublist(at, at + 4))))
              for (var i = at; i < at + 4; i++) i,
        };
        expect(retyped, isNotEmpty);
        expect(
          [
            for (var i = 0; i < aac.length; i++)
              if (played[i] != aac[i]) i,
          ],
          everyElement(isIn(retyped)),
        );
        expect(
          DmAudioContainer.detect(played),
          equals(DmAudioContainer.mp4Aac),
        );
      });

      for (final type in ['udta', 'meta']) {
        test('turns a "$type" box in the movie or in a track into padding, '
            'whatever is in it, so that the player reads none of it', () {
          // Not boxes at all: nothing in it is read to find that out.
          final described = _box(type, [1, 2, 3, 4, 5, 6, 7, 8, 9]);
          final file = _bytes([
            _fileType('M4A '),
            _aacMovie(inMovie: described, inTrack: described),
          ]);
          expect(
            DmAudioContainer.detect(file),
            equals(DmAudioContainer.mp4Aac),
          );

          final played = dmMp4WithoutMetadata(file);

          final movie = latin1.decode(played);
          expect('free'.allMatches(movie), hasLength(2));
          expect(played, hasLength(file.length));
          expect(
            DmAudioContainer.detect(played),
            equals(DmAudioContainer.mp4Aac),
          );
        });
      }

      test('refuses a file it would not take for AAC in MP4', () {
        expect(
          () => dmMp4WithoutMetadata(_fixture('video.mp4')),
          throwsFormatException,
        );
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
