// ABOUTME: Tests for dmOpusToCaf and dmOpusToOgg: Opus packets taken from an
// ABOUTME: Ogg or a WebM file and repacked, untouched, into a file written here.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/dm_audio_container.dart';
import 'package:openvine/services/dm_opus_repack.dart';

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

/// An Ogg page of the stream [serial] names that holds [packets] whole and
/// ends at [endFrames]. Its checksum is left zero, as nothing that reads a
/// file here checks it. The last packet is left unfinished when
/// [endsLastPacket] is false and its length is a multiple of 255.
Uint8List _oggPage(
  List<List<int>> packets, {
  int endFrames = 0,
  int serial = 1,
  bool endsLastPacket = true,
}) {
  final table = <int>[
    for (final (index, packet) in packets.indexed) ...[
      ...List.filled(packet.length ~/ 255, 255),
      if (endsLastPacket || index < packets.length - 1) packet.length % 255,
    ],
  ];
  expect(table.length, lessThanOrEqualTo(255));
  final page = BytesBuilder()
    ..add('OggS'.codeUnits)
    ..add([0, 0])
    ..add(
      (ByteData(
        8,
      )..setUint32(0, endFrames, Endian.little)).buffer.asUint8List(),
    )
    ..add([serial, 0, 0, 0])
    ..add(List.filled(8, 0))
    ..add([table.length])
    ..add(table);
  packets.forEach(page.add);
  return page.takeBytes();
}

/// A page of an Ogg file, as a reader takes it.
typedef _Page = ({
  int start,
  int end,
  int flags,
  int granule,
  int serial,
  int sequence,
  int checksum,
  List<int> segments,
  Uint8List packets,
});

/// The pages of [ogg], which has to be nothing else from end to end.
List<_Page> _pagesOf(Uint8List ogg) {
  final data = ByteData.sublistView(ogg);
  final pages = <_Page>[];
  var at = 0;
  while (at < ogg.length) {
    expect(String.fromCharCodes(ogg.sublist(at, at + 4)), equals('OggS'));
    expect(ogg[at + 4], equals(0), reason: 'the stream structure version');
    final segments = ogg.sublist(at + 27, at + 27 + ogg[at + 26]);
    final packets = at + 27 + segments.length;
    final end = packets + segments.fold<int>(0, (sum, length) => sum + length);
    pages.add((
      start: at,
      end: end,
      flags: ogg[at + 5],
      granule:
          data.getUint32(at + 10, Endian.little) * 0x100000000 +
          data.getUint32(at + 6, Endian.little),
      serial: data.getUint32(at + 14, Endian.little),
      sequence: data.getUint32(at + 18, Endian.little),
      checksum: data.getUint32(at + 22, Endian.little),
      segments: segments,
      packets: ogg.sublist(packets, end),
    ));
    at = end;
  }
  expect(at, equals(ogg.length));
  return pages;
}

/// The checksum [page] of [ogg] should carry: the one of its bytes with the
/// four of the checksum itself as zero.
int _checksumOf(Uint8List ogg, _Page page) {
  final copy = Uint8List.fromList(ogg.sublist(page.start, page.end))
    ..fillRange(22, 26, 0);
  return dmOggChecksum(copy, 0, copy.length);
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

/// An Ogg Opus file whose audio is [packets], after [preSkip] frames to
/// skip, and ends at [endFrames].
Uint8List _oggOf(
  List<List<int>> packets, {
  int endFrames = 0,
  int preSkip = 0,
}) => Uint8List.fromList([
  ..._oggPage([
    [..._opusHead]
      ..[10] = preSkip & 0xFF
      ..[11] = preSkip >> 8,
  ]),
  ..._oggPage(['OpusTags'.codeUnits]),
  ..._oggPage(packets, endFrames: endFrames),
]);

/// An Ogg Opus file of [count] one-byte packets, 255 to a page, that ends
/// with the last of them: each a 20 ms frame of silence, unless [packet] is
/// another, of [framesEach] frames.
Uint8List _oggOfOneBytePackets(
  int count, {
  int packet = 0x08,
  int framesEach = 960,
}) {
  final file = BytesBuilder()
    ..add(_oggPage([_opusHead]))
    ..add(_oggPage(['OpusTags'.codeUnits]));
  for (var left = count; left > 0; left -= 255) {
    file.add(
      _oggPage(
        List.filled(left < 255 ? left : 255, [packet]),
        endFrames: left <= 255 ? count * framesEach : 0,
      ),
    );
  }
  return file.takeBytes();
}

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

/// A WebM file of one Opus packet that also declares a video track inside
/// its Info element, where one player looks for tracks and this app does
/// not, with a block of that track. [marker] is what the video holds.
Uint8List _webmHidingVideo(List<int> marker) => Uint8List.fromList([
  ..._element([
    0x1A,
    0x45,
    0xDF,
    0xA3,
  ], _element([0x42, 0x82], 'webm'.codeUnits)),
  ...[0x18, 0x53, 0x80, 0x67, 0xFF],
  ..._element(
    [0x15, 0x49, 0xA9, 0x66],
    _element(
      [0xAE],
      [
        ..._element([0xD7], [2]),
        ..._element([0x86], 'V_VP9'.codeUnits),
        ..._element([0x63, 0xA2], marker),
      ],
    ),
  ),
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
  ..._element([0xA3], [0x82, 0, 0, 0, ...marker]),
  ..._element([0xA3], [0x81, 0, 0, 0, 0x08, 1, 2, 3]),
]);

bool _holds(Uint8List bytes, List<int> wanted) {
  for (var at = 0; at + wanted.length <= bytes.length; at++) {
    var matches = true;
    for (var i = 0; matches && i < wanted.length; i++) {
      matches = bytes[at + i] == wanted[i];
    }
    if (matches) return true;
  }
  return false;
}

Matcher _refusesBecause(String reason) => throwsA(
  isA<DmOpusRepackException>().having(
    (error) => error.reason,
    'reason',
    equals(reason),
  ),
);

void main() {
  group('dmOpusToOgg', () {
    const opusFixtures = [
      ('voice.ogg', DmAudioContainer.oggOpus),
      ('voice_60ms_stereo.ogg', DmAudioContainer.oggOpus),
      ('voice_mixed.ogg', DmAudioContainer.oggOpus),
      ('voice.webm', DmAudioContainer.webmOpus),
      ('voice_copy.webm', DmAudioContainer.webmOpus),
      ('voice_live.webm', DmAudioContainer.webmOpus),
    ];

    for (final (name, container) in opusFixtures) {
      test('writes $name as an Ogg file that reads back to the same audio, '
          'its start and its end', () {
        final source = _fixture(name);

        final ogg = dmOpusToOgg(source, container);

        expect(DmAudioContainer.detect(ogg), equals(DmAudioContainer.oggOpus));
        // The packets, how many frames come before the audio and how many
        // are audio: all of it is in the Core Audio file each makes.
        expect(
          dmOpusToCaf(ogg, DmAudioContainer.oggOpus),
          equals(dmOpusToCaf(source, container)),
        );
      });
    }

    test('gives each page its place in one stream, no more segments than a '
        'page holds and a checksum of its bytes', () {
      final ogg = dmOpusToOgg(
        _fixture('voice_mixed.ogg'),
        DmAudioContainer.oggOpus,
      );

      final pages = _pagesOf(ogg);

      expect(pages.length, greaterThan(3));
      expect(
        [for (final page in pages) page.sequence],
        equals([for (var i = 0; i < pages.length; i++) i]),
      );
      expect({for (final page in pages) page.serial}, hasLength(1));
      for (final page in pages) {
        expect(page.segments.length, inInclusiveRange(1, 255));
        expect(page.checksum, equals(_checksumOf(ogg, page)));
      }
    });

    test('opens with the two headers, each on its own page, and marks its '
        'first and last pages', () {
      final pages = _pagesOf(
        dmOpusToOgg(_fixture('voice.webm'), DmAudioContainer.webmOpus),
      );

      expect(
        String.fromCharCodes(pages[0].packets.take(8)),
        equals('OpusHead'),
      );
      expect(pages[0].packets, hasLength(19));
      expect(
        String.fromCharCodes(pages[1].packets.take(8)),
        equals('OpusTags'),
      );
      expect(pages[0].granule, equals(0));
      expect(pages[1].granule, equals(0));
      expect(
        [for (final page in pages) page.flags],
        equals([0x02, ...List.filled(pages.length - 2, 0), 0x04]),
      );
    });

    test('checksums a page as the file ffmpeg wrote does', () {
      final ogg = _fixture('voice.ogg');
      final pages = _pagesOf(ogg);

      expect(pages, isNotEmpty);
      for (final page in pages) {
        expect(_checksumOf(ogg, page), equals(page.checksum));
      }
    });

    test("ends the audio where the sender's Ogg file ends it", () {
      final source = _fixture('voice_mixed.ogg');

      final pages = _pagesOf(dmOpusToOgg(source, DmAudioContainer.oggOpus));

      expect(pages.last.granule, equals(_pagesOf(source).last.granule));
      expect(pages.last.granule, equals(48936));
    });

    test('ends the audio before what a WebM block says to discard', () {
      final pages = _pagesOf(
        dmOpusToOgg(_webmDiscarding(5000000), DmAudioContainer.webmOpus),
      );

      expect(pages.last.granule, equals(960 - 240));
    });

    test('starts a new page after a second of audio, and says how far the '
        'audio is by the end of each', () {
      // 120 packets of 20 ms: two seconds and two fifths.
      final pages = _pagesOf(
        dmOpusToOgg(_oggOfOneBytePackets(120), DmAudioContainer.oggOpus),
      ).skip(2).toList();

      expect(
        [for (final page in pages) page.segments.length],
        equals([1, 50, 50, 19]),
      );
      expect(
        [for (final page in pages) page.granule],
        equals([960, 51 * 960, 101 * 960, 120 * 960]),
      );
    });

    test('starts a new page when one holds all the segments it can', () {
      // 600 packets of 2.5 ms: a second and a half, 255 segments to a page.
      final pages = _pagesOf(
        dmOpusToOgg(
          _oggOfOneBytePackets(600, packet: 0x80, framesEach: 120),
          DmAudioContainer.oggOpus,
        ),
      ).skip(2).toList();

      expect(
        [for (final page in pages) page.segments.length],
        equals([1, 255, 255, 89]),
      );
      expect(pages[1].granule, equals(256 * 120));
    });

    test('ends a packet that fills its segments with an empty one', () {
      final ogg = dmOpusToOgg(
        _oggOf([
          [0x08, ...List.filled(254, 7)],
          [0x08, ...List.filled(509, 7)],
          [0x08, 7],
        ], endFrames: 3 * 960),
        DmAudioContainer.oggOpus,
      );

      final pages = _pagesOf(ogg);
      expect(pages[2].segments, equals([255, 0]));
      expect(pages.last.segments, equals([255, 255, 0, 2]));
    });

    test('puts the first audio packet on a page of its own, so that a '
        'player looking for the last page starts at a page and not inside '
        'what a sender wrote', () {
      // media3 looks for the last page from just after the first audio
      // packet, takes the first `OggS` it meets for a page and does not
      // check its checksum: a later packet on the same page could hold one.
      final pages = _pagesOf(
        dmOpusToOgg(
          _oggOf([
            [0x08, 1],
            [0x08, ...'OggS'.codeUnits, 0, 4, 0, 0, 0, 0, 0, 0, 0, 0],
            [0x08, 3],
          ], endFrames: 3 * 960),
          DmAudioContainer.oggOpus,
        ),
      );

      expect(pages, hasLength(4));
      expect(pages[2].packets, equals([0x08, 1]));
      expect(pages[2].granule, equals(960));
      expect(pages[3].segments, hasLength(2));
      expect(pages[3].granule, equals(3 * 960));
    });

    test('copies only the Opus track, whatever else the file declares '
        'where a player would find it', () {
      const marker = [0xBA, 0xDC, 0x0D, 0xE5, 0xBA, 0xDC, 0x0D, 0xE5];
      final webm = _webmHidingVideo(marker);
      expect(_holds(webm, marker), isTrue);

      final ogg = dmOpusToOgg(webm, DmAudioContainer.webmOpus);

      expect(_holds(ogg, marker), isFalse);
      expect(_holds(ogg, 'V_VP9'.codeUnits), isFalse);
      final pages = _pagesOf(ogg);
      expect(pages, hasLength(3));
      expect(pages.last.packets, equals([0x08, 1, 2, 3]));
    });

    test('takes an audio packet as long as a reader has to take, on one '
        'page, and refuses a longer one', () {
      List<int> packetOf(int length) => [0x08, ...List.filled(length - 1, 7)];

      final pages = _pagesOf(
        dmOpusToOgg(
          _oggOf([packetOf(dmOpusMaxPacketBytes)], endFrames: 960),
          DmAudioContainer.oggOpus,
        ),
      );

      expect(pages.last.segments, hasLength(241));
      expect(pages.last.packets, hasLength(dmOpusMaxPacketBytes));
      for (final repack in [dmOpusToOgg, dmOpusToCaf]) {
        expect(
          () => repack(
            _oggOf([packetOf(dmOpusMaxPacketBytes + 1)], endFrames: 960),
            DmAudioContainer.oggOpus,
          ),
          _refusesBecause('not an Opus packet'),
        );
      }
    });

    for (final (what, container, fileOf) in [
      (
        'an Ogg file whose last page ends the audio at its first frame',
        DmAudioContainer.oggOpus,
        () => _oggOf([
          [0x08],
        ]),
      ),
      (
        'a WebM file that says to discard all of its one block',
        DmAudioContainer.webmOpus,
        () => _webmDiscarding(20000000),
      ),
      (
        'a file that says to skip more than it holds',
        DmAudioContainer.oggOpus,
        () => _oggOf(
          [
            [0x08],
          ],
          endFrames: 960,
          preSkip: 960,
        ),
      ),
    ]) {
      // Written out, such a file could end its one page at frame 0, which
      // one player's Ogg reader cannot open.
      test('refuses $what: none of it is audio', () {
        final file = fileOf();

        for (final repack in [dmOpusToOgg, dmOpusToCaf]) {
          expect(() => repack(file, container), _refusesBecause('no audio'));
        }
      });
    }

    test('ends a file of a single frame of audio after that frame', () {
      final pages = _pagesOf(
        dmOpusToOgg(
          _oggOf([
            [0x08],
          ], endFrames: 1),
          DmAudioContainer.oggOpus,
        ),
      );

      expect(pages, hasLength(3));
      expect(pages.last.granule, equals(1));
    });

    test('refuses what cannot be repacked into a Core Audio file either', () {
      expect(
        () => dmOpusToOgg(_fixture('voice.m4a'), DmAudioContainer.mp4Aac),
        _refusesBecause('not Opus'),
      );
      expect(
        () => dmOpusToOgg(_fixture('voice.ogg'), DmAudioContainer.webmOpus),
        _refusesBecause('not a WebM file'),
      );
    });
  });

  group('dmOpusToCaf', () {
    final ogg = _fixture('voice.ogg');

    test('repacks Ogg Opus as a Core Audio file that describes it', () {
      final caf = _Caf(dmOpusToCaf(ogg, DmAudioContainer.oggOpus));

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
      final fromOgg = _Caf(dmOpusToCaf(ogg, DmAudioContainer.oggOpus));

      final fromWebm = _Caf(
        dmOpusToCaf(_fixture('voice_copy.webm'), DmAudioContainer.webmOpus),
      );

      expect(fromWebm.audio, equals(fromOgg.audio));
      expect(fromWebm.table, equals(fromOgg.table));
      expect(fromWebm.framesPerPacket, equals(960));
      expect(fromWebm.channels, equals(1));
      expect(fromWebm.primingFrames, equals(312));
    });

    test('repacks a WebM file written without its own length', () {
      final fromOgg = _Caf(dmOpusToCaf(ogg, DmAudioContainer.oggOpus));

      final fromLive = _Caf(
        dmOpusToCaf(_fixture('voice_live.webm'), DmAudioContainer.webmOpus),
      );

      expect(fromLive.audio, equals(fromOgg.audio));
    });

    test('repacks a WebM file whose clusters were written without their '
        'length, as a recorder in a browser writes them', () {
      final fromOgg = _Caf(dmOpusToCaf(ogg, DmAudioContainer.oggOpus));

      final fromRecorder = _Caf(
        dmOpusToCaf(
          _withUnsizedCluster(_fixture('voice_live.webm')),
          DmAudioContainer.webmOpus,
        ),
      );

      expect(fromRecorder.audio, equals(fromOgg.audio));
    });

    test('describes 60 ms stereo packets as they are', () {
      final caf = _Caf(
        dmOpusToCaf(
          _fixture('voice_60ms_stereo.ogg'),
          DmAudioContainer.oggOpus,
        ),
      );

      expect(caf.channels, equals(2));
      expect(caf.framesPerPacket, equals(2880));
      expect(caf.packets, equals(9));
    });

    test('gives each packet its own length when they are not all alike', () {
      final caf = _Caf(
        dmOpusToCaf(_fixture('voice_mixed.ogg'), DmAudioContainer.oggOpus),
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
        ),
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
        ),
      );

      expect(caf.packets, equals(1));
      expect(caf.framesPerPacket, equals(960));
      expect(caf.validFrames, equals(960 - 240));
      expect(caf.remainderFrames, equals(240));
    });

    test('keeps the whole of a block that another follows, whatever it '
        'said to discard', () {
      final caf = _Caf(
        dmOpusToCaf(
          Uint8List.fromList([
            ..._webmDiscarding(5000000),
            // Another block of the track, after the one with padding.
            ..._element([0xA3], [0x81, 0, 0, 0, 0x08, 4, 5, 6]),
          ]),
          DmAudioContainer.webmOpus,
        ),
      );

      expect(caf.packets, equals(2));
      expect(caf.validFrames, equals(2 * 960));
      expect(caf.remainderFrames, equals(0));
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
        ),
      );

      expect(caf.packets, equals(1));
      expect(caf.audio, equals([0x08, 1, 2, 3]));
    });

    test('keeps the whole audio when what a WebM block says to discard is '
        'not at its end', () {
      // A negative length discards from the start, which the count of
      // priming frames already covers.
      final caf = _Caf(
        dmOpusToCaf(_webmDiscarding(-5000000), DmAudioContainer.webmOpus),
      );

      expect(caf.validFrames, equals(960));
      expect(caf.remainderFrames, equals(0));
    });

    group('refuses', () {
      test('a file cut off partway', () {
        expect(
          () => dmOpusToCaf(
            Uint8List.sublistView(ogg, 0, ogg.length - 40),
            DmAudioContainer.oggOpus,
          ),
          _refusesBecause('cut off'),
        );
        final webm = _fixture('voice_copy.webm');
        expect(
          () => dmOpusToCaf(
            Uint8List.sublistView(webm, 0, webm.length - 40),
            DmAudioContainer.webmOpus,
          ),
          _refusesBecause('cut off'),
        );
      });

      test('a file that is not what its container says', () {
        expect(
          () => dmOpusToCaf(_fixture('voice.m4a'), DmAudioContainer.oggOpus),
          _refusesBecause('not an Ogg page'),
        );
        expect(
          () => dmOpusToCaf(ogg, DmAudioContainer.webmOpus),
          _refusesBecause('not a WebM file'),
        );
      });

      test('a container that does not hold Opus', () {
        expect(
          () => dmOpusToCaf(_fixture('voice.m4a'), DmAudioContainer.mp4Aac),
          _refusesBecause('not Opus'),
        );
        expect(
          () => dmOpusToCaf(_fixture('voice.wav'), DmAudioContainer.wav),
          _refusesBecause('not Opus'),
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
          () => dmOpusToCaf(
            Uint8List.sublistView(ogg, 0, end),
            DmAudioContainer.oggOpus,
          ),
          _refusesBecause('no whole audio packet'),
        );
      });

      test('a file with an empty packet, where it is read', () {
        expect(
          () => dmOpusToCaf(
            _oggOf([
              const [0x08],
              const [],
              const [0x08],
            ]),
            DmAudioContainer.oggOpus,
          ),
          throwsA(
            isA<DmOpusRepackException>().having(
              (error) => error.reason,
              'reason',
              equals('an empty packet'),
            ),
          ),
        );
      });

      test('more packets than a voice message holds', () {
        // The stream's two headers are packets too.
        const most = dmOpusMaxPackets - 2;
        expect(
          _Caf(
            dmOpusToCaf(
              _oggOfOneBytePackets(most),
              DmAudioContainer.oggOpus,
            ),
          ).packets,
          equals(most),
        );

        expect(
          () => dmOpusToCaf(
            _oggOfOneBytePackets(most + 1),
            DmAudioContainer.oggOpus,
          ),
          throwsA(
            isA<DmOpusRepackException>().having(
              (error) => error.reason,
              'reason',
              equals('too many packets'),
            ),
          ),
        );
      });

      test('a packet that says it holds no frame, or more than Opus '
          'allows', () {
        expect(
          () => dmOpusToCaf(
            _oggOf([
              [3, 0],
            ]),
            DmAudioContainer.oggOpus,
          ),
          _refusesBecause('not an Opus packet'),
        );
        // Three 60 ms frames are 180 ms; a packet holds at most 120.
        expect(
          () => dmOpusToCaf(
            _oggOf([
              [3 << 3 | 3, 3],
            ]),
            DmAudioContainer.oggOpus,
          ),
          _refusesBecause('not an Opus packet'),
        );
      });

      test('an Ogg file that holds a second stream', () {
        expect(
          () => dmOpusToCaf(
            Uint8List.fromList([
              ..._oggPage([_opusHead]),
              ..._oggPage(['OpusTags'.codeUnits]),
              ..._oggPage([
                [0x08],
              ], serial: 2),
            ]),
            DmAudioContainer.oggOpus,
          ),
          _refusesBecause('more than one stream'),
        );
      });

      for (final (what, at, value) in [
        ('more than two channels', 9, 3),
        ('no channel', 9, 0),
        ('several streams mapped to its channels', 18, 1),
        ('a version this does not know', 8, 0x10),
      ]) {
        test('a stream whose header gives $what', () {
          final head = [..._opusHead]..[at] = value;

          expect(
            () => dmOpusToCaf(
              Uint8List.fromList([
                ..._oggPage([head]),
                ..._oggPage(['OpusTags'.codeUnits]),
                ..._oggPage([
                  [0x08],
                ]),
              ]),
              DmAudioContainer.oggOpus,
            ),
            _refusesBecause('not an Opus header this can repack'),
          );
        });
      }

      test('an Ogg file whose last packet is not finished', () {
        expect(
          () => dmOpusToCaf(
            Uint8List.fromList([
              ..._oggPage([_opusHead]),
              ..._oggPage(['OpusTags'.codeUnits]),
              ..._oggPage([
                [0x08],
                [0x08, ...List.filled(254, 7)],
              ], endsLastPacket: false),
            ]),
            DmAudioContainer.oggOpus,
          ),
          _refusesBecause('no whole audio packet'),
        );
      });

      test('an Ogg file without the comment header', () {
        expect(
          () => dmOpusToCaf(
            Uint8List.fromList([
              ..._oggPage([_opusHead]),
              ..._oggPage([
                [0x08],
              ]),
              ..._oggPage([
                [0x08],
              ]),
            ]),
            DmAudioContainer.oggOpus,
          ),
          _refusesBecause('no Opus comment header'),
        );
      });

      test('a packet cut off before it says how many frames it holds', () {
        expect(
          () => dmOpusToCaf(
            _oggOf([
              [0x08 | 3],
            ]),
            DmAudioContainer.oggOpus,
          ),
          _refusesBecause('a cut-off packet'),
        );
      });

      test('a WebM element it steps over that gives no length', () {
        expect(
          () => dmOpusToCaf(
            // Padding without a length: where it ends cannot be known.
            _webmDiscarding(0, before: const [0xEC, 0xFF]),
            DmAudioContainer.webmOpus,
          ),
          _refusesBecause('an element of unknown length'),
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

        expect(
          () => dmOpusToCaf(webm, DmAudioContainer.webmOpus),
          throwsA(
            isA<DmOpusRepackException>()
                .having(
                  (error) => error.reason,
                  'reason',
                  equals('several frames laced into a block'),
                )
                .having(
                  (error) => '$error',
                  'text',
                  contains('several frames laced into a block'),
                ),
          ),
        );
      });
    });
  });
}
