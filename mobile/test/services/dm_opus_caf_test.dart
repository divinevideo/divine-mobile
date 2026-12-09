// ABOUTME: Tests for dmOpusToCaf: Opus packets taken from an Ogg or a WebM
// ABOUTME: file and repacked, untouched, into a Core Audio file.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/dm_audio_container.dart';
import 'package:openvine/services/dm_opus_caf.dart';

Uint8List _fixture(String name) =>
    File('test/fixtures/dm_audio/$name').readAsBytesSync();

/// What a Core Audio file made by [dmOpusToCaf] says of its audio.
class _Caf {
  _Caf(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    expect(String.fromCharCodes(bytes.sublist(0, 4)), equals('caff'));
    expect(data.getUint16(4), equals(1));
    var offset = 8;
    while (offset < bytes.length) {
      final type = String.fromCharCodes(bytes.sublist(offset, offset + 4));
      final size = data.getInt64(offset + 4);
      chunks[type] = bytes.sublist(offset + 12, offset + 12 + size);
      offset += 12 + size;
    }
    expect(offset, equals(bytes.length));
    final desc = ByteData.sublistView(chunks['desc']!);
    sampleRate = desc.getFloat64(0);
    format = String.fromCharCodes(chunks['desc']!.sublist(8, 12));
    framesPerPacket = desc.getUint32(20);
    channels = desc.getUint32(24);
    final pakt = ByteData.sublistView(chunks['pakt']!);
    packets = pakt.getInt64(0);
    validFrames = pakt.getInt64(8);
    primingFrames = pakt.getInt32(16);
    remainderFrames = pakt.getInt32(20);
    table = _numbers(chunks['pakt']!.sublist(24));
    audio = chunks['data']!.sublist(4);
  }

  final chunks = <String, Uint8List>{};
  late final double sampleRate;
  late final String format;
  late final int framesPerPacket;
  late final int channels;
  late final int packets;
  late final int validFrames;
  late final int primingFrames;
  late final int remainderFrames;

  /// The numbers of the packet table, each written seven bits to a byte.
  late final List<int> table;

  /// The packets themselves, one after another.
  late final Uint8List audio;

  static List<int> _numbers(Uint8List bytes) {
    final numbers = <int>[];
    var number = 0;
    for (final byte in bytes) {
      number = (number << 7) | (byte & 0x7F);
      if (byte & 0x80 == 0) {
        numbers.add(number);
        number = 0;
      }
    }
    return numbers;
  }
}

/// [webm] with the length of its one cluster left out, as a recorder that
/// writes while it records leaves it.
Uint8List _withUnsizedCluster(Uint8List webm) {
  const clusterId = [0x1F, 0x43, 0xB6, 0x75];
  var at = -1;
  for (var i = 0; i + 4 <= webm.length; i++) {
    if (webm[i] == clusterId[0] &&
        webm[i + 1] == clusterId[1] &&
        webm[i + 2] == clusterId[2] &&
        webm[i + 3] == clusterId[3]) {
      at = i + 4;
      break;
    }
  }
  expect(at, greaterThan(0));
  // The fixture writes the length in two bytes: a first byte of 01xxxxxx.
  expect(webm[at] & 0xC0, equals(0x40));
  return Uint8List.fromList([
    ...webm.sublist(0, at),
    0xFF,
    ...webm.sublist(at + 2),
  ]);
}

/// An Ogg page of [packets], each shorter than 255 bytes, ending at
/// [endFrames]. Its checksum is left zero, as nothing here checks it.
Uint8List _oggPage(List<List<int>> packets, {int endFrames = 0}) {
  final page = BytesBuilder()
    ..add('OggS'.codeUnits)
    ..add([0, 0])
    ..add(
      (ByteData(
        8,
      )..setUint32(0, endFrames, Endian.little)).buffer.asUint8List(),
    )
    ..add([1, 0, 0, 0])
    ..add(List.filled(8, 0))
    ..add([packets.length])
    ..add([for (final packet in packets) packet.length]);
  packets.forEach(page.add);
  return page.takeBytes();
}

final List<int> _opusHead = [
  ...'OpusHead'.codeUnits,
  1, // version
  1, // channels
  0, 0, // pre-skip
  0x80, 0xBB, 0, 0, // 48000 Hz
  0, 0, // gain
  0, // one stream, mono or stereo
];

/// An Ogg Opus file whose audio is [packets].
Uint8List _oggOf(List<List<int>> packets, {int endFrames = 0}) =>
    Uint8List.fromList([
      ..._oggPage([_opusHead]),
      ..._oggPage(['OpusTags'.codeUnits]),
      ..._oggPage(packets, endFrames: endFrames),
    ]);

/// A WebM element: [id], a one-byte length, then [body].
List<int> _element(List<int> id, List<int> body) {
  expect(body.length, lessThan(127));
  return [...id, 0x80 | body.length, ...body];
}

/// A WebM file of one Opus packet in a block group that discards
/// [paddingNanoseconds] of it, after [before], more of its cluster.
Uint8List _webmDiscarding(
  int paddingNanoseconds, {
  List<int> before = const [],
}) {
  // A 20 ms packet, and before it the track number, its time and no flags.
  final block = [0x81, 0, 0, 0, 0x08, 1, 2, 3];
  final padding = (ByteData(
    4,
  )..setInt32(0, paddingNanoseconds)).buffer.asUint8List();
  return Uint8List.fromList([
    ..._element([0x1A, 0x45, 0xDF, 0xA3], const []),
    // A segment, then a cluster, both without their lengths.
    ...[0x18, 0x53, 0x80, 0x67, 0xFF],
    ..._element(
      [0x16, 0x54, 0xAE, 0x6B],
      _element(
        [0xAE],
        [
          ..._element([0xD7], [1]),
          ..._element([0x86], 'A_OPUS'.codeUnits),
          ..._element([0x63, 0xA2], _opusHead),
        ],
      ),
    ),
    ...[0x1F, 0x43, 0xB6, 0x75, 0xFF],
    ...before,
    ..._element(
      [0xA0],
      [
        ..._element([0xA1], block),
        ..._element([0x75, 0xA2], padding),
      ],
    ),
  ]);
}

void main() {
  group('dmOpusToCaf', () {
    final ogg = _fixture('voice.ogg');

    test('repacks Ogg Opus as a Core Audio file that describes it', () {
      final caf = _Caf(dmOpusToCaf(ogg, DmAudioContainer.oggOpus)!);

      expect(caf.format, equals('opus'));
      expect(caf.sampleRate, equals(48000));
      expect(caf.channels, equals(1));
      expect(caf.framesPerPacket, equals(960));
      expect(caf.packets, equals(26));
      expect(caf.primingFrames, equals(312));
      expect(caf.validFrames, equals(24000));
      expect(
        caf.primingFrames + caf.validFrames + caf.remainderFrames,
        equals(26 * 960),
      );
      // One size per packet, and together they are all of the audio.
      expect(caf.table, hasLength(26));
      expect(caf.table.reduce((a, b) => a + b), equals(caf.audio.length));
    });

    test('repacks WebM Opus to the very packets of the Ogg file it was '
        'copied from', () {
      final fromOgg = _Caf(dmOpusToCaf(ogg, DmAudioContainer.oggOpus)!);

      final fromWebm = _Caf(
        dmOpusToCaf(_fixture('voice_copy.webm'), DmAudioContainer.webmOpus)!,
      );

      expect(fromWebm.audio, equals(fromOgg.audio));
      expect(fromWebm.table, equals(fromOgg.table));
      expect(fromWebm.framesPerPacket, equals(960));
      expect(fromWebm.channels, equals(1));
      expect(fromWebm.primingFrames, equals(312));
    });

    test('repacks a WebM file written without its own length', () {
      final fromOgg = _Caf(dmOpusToCaf(ogg, DmAudioContainer.oggOpus)!);

      final fromLive = _Caf(
        dmOpusToCaf(_fixture('voice_live.webm'), DmAudioContainer.webmOpus)!,
      );

      expect(fromLive.audio, equals(fromOgg.audio));
    });

    test('repacks a WebM file whose clusters were written without their '
        'length, as a recorder in a browser writes them', () {
      final fromOgg = _Caf(dmOpusToCaf(ogg, DmAudioContainer.oggOpus)!);

      final fromRecorder = _Caf(
        dmOpusToCaf(
          _withUnsizedCluster(_fixture('voice_live.webm')),
          DmAudioContainer.webmOpus,
        )!,
      );

      expect(fromRecorder.audio, equals(fromOgg.audio));
    });

    test('describes 60 ms stereo packets as they are', () {
      final caf = _Caf(
        dmOpusToCaf(
          _fixture('voice_60ms_stereo.ogg'),
          DmAudioContainer.oggOpus,
        )!,
      );

      expect(caf.channels, equals(2));
      expect(caf.framesPerPacket, equals(2880));
      expect(caf.packets, equals(9));
    });

    test('gives each packet its own length when they are not all alike', () {
      final caf = _Caf(
        dmOpusToCaf(_fixture('voice_mixed.ogg'), DmAudioContainer.oggOpus)!,
      );

      expect(caf.framesPerPacket, equals(0));
      expect(caf.packets, equals(77));
      // A size and a length for each packet.
      expect(caf.table, hasLength(2 * 77));
      final lengths = [
        for (var i = 1; i < caf.table.length; i += 2) caf.table[i],
      ];
      expect(lengths.toSet(), equals({480, 960}));
      expect(
        caf.primingFrames + caf.validFrames + caf.remainderFrames,
        equals(lengths.reduce((a, b) => a + b)),
      );
      expect(caf.validFrames, equals(48936 - 312));
    });

    test('reads how long hybrid and multi-frame packets are from their '
        'first bytes', () {
      final caf = _Caf(
        dmOpusToCaf(
          _oggOf([
            // Hybrid, one 10 ms frame.
            [12 << 3, 1],
            // Hybrid, two 20 ms frames.
            [13 << 3 | 1, 1],
            // Speech, three 10 ms frames, the count in the second byte.
            [3, 3, 1],
          ], endFrames: 480 + 1920 + 1440),
          DmAudioContainer.oggOpus,
        )!,
      );

      expect(caf.framesPerPacket, equals(0));
      expect(caf.table, equals([2, 480, 2, 1920, 3, 1440]));
      expect(caf.validFrames, equals(480 + 1920 + 1440));
    });

    test('leaves out of the audio what a WebM block says to discard', () {
      const millisecond = 1000000;

      final caf = _Caf(
        dmOpusToCaf(
          _webmDiscarding(5 * millisecond),
          DmAudioContainer.webmOpus,
        )!,
      );

      expect(caf.packets, equals(1));
      expect(caf.framesPerPacket, equals(960));
      expect(caf.validFrames, equals(960 - 240));
      expect(caf.remainderFrames, equals(240));
    });

    test('takes only the blocks of the Opus track from a WebM file', () {
      final caf = _Caf(
        dmOpusToCaf(
          _webmDiscarding(
            0,
            // A block of a second track: its number, time, flags, a frame.
            before: _element([0xA3], [0x82, 0, 0, 0, 9, 9, 9]),
          ),
          DmAudioContainer.webmOpus,
        )!,
      );

      expect(caf.packets, equals(1));
      expect(caf.audio, equals([0x08, 1, 2, 3]));
    });

    test('keeps the whole audio when what a WebM block says to discard is '
        'not at its end', () {
      // A negative length discards from the start, which the count of
      // priming frames already covers.
      final caf = _Caf(
        dmOpusToCaf(_webmDiscarding(-5000000), DmAudioContainer.webmOpus)!,
      );

      expect(caf.validFrames, equals(960));
      expect(caf.remainderFrames, equals(0));
    });

    group('gives nothing for', () {
      test('a file cut off partway', () {
        expect(
          dmOpusToCaf(
            Uint8List.sublistView(ogg, 0, ogg.length - 40),
            DmAudioContainer.oggOpus,
          ),
          isNull,
        );
        final webm = _fixture('voice_copy.webm');
        expect(
          dmOpusToCaf(
            Uint8List.sublistView(webm, 0, webm.length - 40),
            DmAudioContainer.webmOpus,
          ),
          isNull,
        );
      });

      test('a file that is not what its container says', () {
        expect(
          dmOpusToCaf(_fixture('voice.m4a'), DmAudioContainer.oggOpus),
          isNull,
        );
        expect(dmOpusToCaf(ogg, DmAudioContainer.webmOpus), isNull);
      });

      test('a container that does not hold Opus', () {
        expect(
          dmOpusToCaf(_fixture('voice.m4a'), DmAudioContainer.mp4Aac),
          isNull,
        );
        expect(
          dmOpusToCaf(_fixture('voice.wav'), DmAudioContainer.wav),
          isNull,
        );
      });

      test('an Ogg file with no audio after its headers', () {
        // The first two pages of the fixture carry only its two headers.
        var end = 0;
        for (var page = 0; page < 2; page++) {
          final segments = ogg[end + 26];
          var size = 27 + segments;
          for (var i = 0; i < segments; i++) {
            size += ogg[end + 27 + i];
          }
          end += size;
        }

        expect(
          dmOpusToCaf(
            Uint8List.sublistView(ogg, 0, end),
            DmAudioContainer.oggOpus,
          ),
          isNull,
        );
      });

      test('a packet that says it holds no frame, or more than Opus '
          'allows', () {
        expect(
          dmOpusToCaf(
            _oggOf([
              [3, 0],
            ]),
            DmAudioContainer.oggOpus,
          ),
          isNull,
        );
        // Three 60 ms frames are 180 ms; a packet holds at most 120.
        expect(
          dmOpusToCaf(
            _oggOf([
              [3 << 3 | 3, 3],
            ]),
            DmAudioContainer.oggOpus,
          ),
          isNull,
        );
      });

      test('a WebM file whose blocks hold several frames each', () {
        final webm = Uint8List.fromList(_fixture('voice_copy.webm'));
        // The first SimpleBlock: its id, a one-byte length, the track number,
        // two bytes of time, then the flags, where bits 0x06 say how the
        // frames are laced.
        var block = -1;
        for (var i = 0; i + 6 < webm.length; i++) {
          if (webm[i] == 0xA3 &&
              webm[i + 1] & 0x80 != 0 &&
              webm[i + 2] == 0x81 &&
              webm[i + 5] == 0x80) {
            block = i;
            break;
          }
        }
        expect(block, greaterThan(0));
        webm[block + 5] = 0x80 | 0x02;

        expect(dmOpusToCaf(webm, DmAudioContainer.webmOpus), isNull);
      });
    });
  });
}
