// ABOUTME: Repacks Opus audio from an Ogg or a WebM file into a file this app
// ABOUTME: writes itself, Core Audio or Ogg, without decoding any of it.

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:meta/meta.dart';
import 'package:openvine/services/dm_audio_container.dart';
import 'package:openvine/services/dm_webm.dart';

/// Thrown when Opus audio cannot be repacked.
///
/// [reason] is a fixed phrase that says what was wrong with the file's
/// structure. It never quotes the file, which comes from another person.
class DmOpusRepackException implements Exception {
  /// Creates a [DmOpusRepackException].
  const DmOpusRepackException(this.reason);

  /// What about the file's structure could not be repacked.
  final String reason;

  @override
  String toString() => 'DmOpusRepackException: $reason';
}

/// The most packets a file may hold: over an hour and a half of the usual
/// 20 ms ones. A file of more, such as one made of one-byte packets, is
/// refused rather than counted, and at this many the frame counts still fit
/// the 32 bits a Core Audio packet table gives them.
@visibleForTesting
const int dmOpusMaxPackets = 300000;

/// The longest audio packet taken. A reader of Ogg Opus may refuse a longer
/// one (RFC 7845, section 6), and one this long still fits a single Ogg page.
@visibleForTesting
const int dmOpusMaxPacketBytes = 61440;

/// [bytes], Opus audio in [container], repacked as a Core Audio (`.caf`)
/// file.
///
/// Apple's players read Opus from a Core Audio file on every iOS version the
/// app supports, from an Ogg file only on recent ones, and from a WebM file
/// on none.
///
/// Reads and refuses [bytes] as [dmOpusToOgg] does.
Uint8List dmOpusToCaf(Uint8List bytes, DmAudioContainer container) =>
    _repacked(bytes, container, _caf);

/// [bytes], Opus audio in [container], repacked as an Ogg file.
///
/// A player is given this file, never the one that arrived: only the
/// packets of the one Opus stream are copied into it, so whatever else the
/// sender's file holds, such as a video track declared where this app does
/// not look for one and a player does, reaches no decoder.
///
/// The Opus packets are copied as they are: nothing is decoded or encoded
/// again, so the audio is the sender's, bit for bit.
///
/// [bytes] come from another person. Every read is checked against their
/// end, an empty packet is refused where it is read and no more than
/// [dmOpusMaxPackets] are counted, so the work and the memory this takes
/// stay within a few times the size of the file, whatever the file says.
///
/// Throws a [DmOpusRepackException] for a container that does not hold
/// Opus, for a file that is cut off or is not what [container] says, for
/// more than two channels, for an audio packet longer than
/// [dmOpusMaxPacketBytes], for a file that says none of its frames are
/// audio, and for a WebM file that laces several frames into a block.
Uint8List dmOpusToOgg(Uint8List bytes, DmAudioContainer container) =>
    _repacked(bytes, container, _ogg);

Uint8List _repacked(
  Uint8List bytes,
  DmAudioContainer container,
  Uint8List Function(_OpusAudio audio) write,
) {
  try {
    return write(switch (container) {
      DmAudioContainer.oggOpus => _fromOgg(bytes),
      DmAudioContainer.webmOpus => _fromWebm(bytes),
      DmAudioContainer.mp4Aac ||
      DmAudioContainer.wav => throw const FormatException('not Opus'),
    });
  } on FormatException catch (error) {
    throw DmOpusRepackException(error.message);
  }
}

/// Opus decodes at this rate whatever rate its encoder was given.
const int _opusSampleRate = 48000;

/// The longest an Opus packet may be: 120 ms of frames.
const int _maxFramesPerPacket = 5760;

/// Reads the packets of the one Opus stream in an Ogg file.
_OpusAudio _fromOgg(Uint8List bytes) {
  final input = DmByteInput(bytes);
  final packets = _Packets(bytes.length);
  int? serial;
  var endFrames = 0;
  while (!input.atEnd) {
    // A page: 27 bytes of header, a table of segment lengths, the segments.
    final page = input.skip(_oggPageHeader);
    if (!_hasAscii(bytes, page, 'OggS')) {
      throw const FormatException('not an Ogg page');
    }
    final fields = ByteData.sublistView(bytes, page, page + _oggPageHeader);
    final pageSerial = fields.getUint32(14, Endian.little);
    if ((serial ??= pageSerial) != pageSerial) {
      throw const FormatException('more than one stream');
    }
    final segments = bytes[page + 26];
    final table = input.skip(segments);
    for (var i = 0; i < segments; i++) {
      final length = bytes[table + i];
      packets.add(bytes, input.skip(length), length);
      // A segment shorter than 255 bytes ends its packet.
      if (length < 255) packets.end();
    }
    final low = fields.getUint32(6, Endian.little);
    final high = fields.getUint32(10, Endian.little);
    // All ones says no packet ends on the page.
    if (low != 0xFFFFFFFF || high != 0xFFFFFFFF) {
      endFrames = high * 0x100000000 + low;
    }
  }
  // The stream's two headers come first, each a packet of its own.
  if (packets.hasOpenPacket || packets.count < 3) {
    throw const FormatException('no whole audio packet');
  }
  if (!_hasAscii(packets.data, packets.sizes[0], 'OpusTags')) {
    throw const FormatException('no Opus comment header');
  }
  return _OpusAudio(
    packets,
    firstPacket: 2,
    head: _OpusHead(packets.view(0, packets.sizes[0])),
    endFrames: endFrames,
  );
}

/// Reads the packets of the first Opus track in a WebM file, walked as
/// [DmWebmId.entered] says.
_OpusAudio _fromWebm(Uint8List bytes) {
  final input = DmByteInput(bytes);
  final packets = _Packets(bytes.length);
  _OpusHead? head;
  int? opusTrack;
  int? entryNumber;
  var entryIsOpus = false;
  Uint8List? entryPrivate;
  void endTrackEntry() {
    final number = entryNumber;
    final private = entryPrivate;
    if (head == null && entryIsOpus && number != null && private != null) {
      head = _OpusHead(private);
      opusTrack = number;
    }
    entryNumber = null;
    entryIsOpus = false;
    entryPrivate = null;
  }

  var trailingPadding = 0;
  var isFirst = true;
  while (!input.atEnd) {
    final id = input.elementId();
    final size = input.elementSize();
    if (isFirst && id != DmWebmId.ebml) {
      throw const FormatException('not a WebM file');
    }
    isFirst = false;
    if (id == DmWebmId.trackEntry || id == DmWebmId.cluster) endTrackEntry();
    if (DmWebmId.entered.contains(id)) continue;
    if (size == null) {
      throw const FormatException('an element of unknown length');
    }
    switch (id) {
      case DmWebmId.trackNumber:
        entryNumber = _unsigned(input.take(size));
      case DmWebmId.codecId:
        entryIsOpus = _hasAscii(input.take(size), 0, 'A_OPUS') && size == 6;
      case DmWebmId.codecPrivate:
        entryPrivate = input.take(size);
      case DmWebmId.simpleBlock || DmWebmId.block:
        final track = opusTrack;
        if (track == null) {
          throw const FormatException('audio before its track');
        }
        final start = input.skip(size);
        final block = DmByteInput(bytes, start: start, end: start + size);
        final blockTrack = block.elementSize();
        // Two bytes of time, then the flags.
        block.skip(2);
        final flags = block.byte();
        if (blockTrack != track) continue;
        if (flags & 0x06 != 0) {
          throw const FormatException('several frames laced into a block');
        }
        packets
          ..add(bytes, block.offset, start + size - block.offset)
          ..end();
        trailingPadding = 0;
      case DmWebmId.discardPadding:
        // Nanoseconds of the block before it that are not audio.
        trailingPadding = math.max(
          0,
          _signed(input.take(size)) * _opusSampleRate ~/ 1000000000,
        );
      default:
        input.skip(size);
    }
  }
  final found = head;
  if (found == null) throw const FormatException('no Opus track');
  return _OpusAudio(
    packets,
    firstPacket: 0,
    head: found,
    trailingPadding: trailingPadding,
  );
}

/// The packets of a file, copied one after another into one buffer no
/// longer than the file, with the length of each: nothing is made per packet.
class _Packets {
  _Packets(int capacity) : data = Uint8List(capacity);

  /// Every packet's bytes, one after another.
  final Uint8List data;

  /// The length of each packet, in order.
  final List<int> sizes = [];

  int _length = 0;
  int _packetStart = 0;

  int get count => sizes.length;

  /// Whether bytes were added to a packet that was not ended.
  bool get hasOpenPacket => _length != _packetStart;

  /// Adds [count] bytes of [source], from [start], to the packet being read.
  void add(Uint8List source, int start, int count) {
    if (count > data.length - _length) {
      throw const FormatException('more audio than the file holds');
    }
    data.setRange(_length, _length + count, source, start);
    _length += count;
  }

  /// Ends the packet being read. An empty one is refused here, where it is
  /// read: no encoder writes one, and a file of nothing else would otherwise
  /// be counted through.
  void end() {
    final size = _length - _packetStart;
    if (size == 0) throw const FormatException('an empty packet');
    if (sizes.length == dmOpusMaxPackets) {
      throw const FormatException('too many packets');
    }
    sizes.add(size);
    _packetStart = _length;
  }

  Uint8List view(int start, int length) =>
      Uint8List.sublistView(data, start, start + length);
}

/// The audio of one Opus stream as its container gave it: the packets, how
/// many frames each decodes to, and which of those frames are audio.
class _OpusAudio {
  /// The audio in [packets] from [firstPacket] on.
  ///
  /// [endFrames] is where the audio ends, in frames from the first one
  /// decoded, when the container says: an Ogg file's last page does.
  /// [trailingPadding] is how many frames at the end are padding, when the
  /// container says that instead: a WebM file's last block can.
  _OpusAudio(
    _Packets packets, {
    required int firstPacket,
    required this.head,
    int? endFrames,
    int trailingPadding = 0,
  }) : data = packets.data,
       _sizes = packets.sizes,
       _firstPacket = firstPacket,
       count = packets.count - firstPacket,
       frames = Uint16List(math.max(0, packets.count - firstPacket)) {
    if (count <= 0) throw const FormatException('no audio');
    var offset = 0;
    for (var i = 0; i < firstPacket; i++) {
      offset += packets.sizes[i];
    }
    start = offset;
    var total = 0;
    for (var i = 0; i < count; i++) {
      final size = sizeOf(i);
      if (size > dmOpusMaxPacketBytes) {
        throw const FormatException('not an Opus packet');
      }
      frames[i] = _framesIn(data, offset, size);
      total += frames[i];
      offset += size;
    }
    length = offset - start;
    totalFrames = total;
    priming = math.min(head.preSkip, total);
    validFrames =
        (endFrames == null
                ? total - priming - trailingPadding
                : endFrames - priming)
            .clamp(0, total - priming);
    // Nothing to play, and written as an Ogg file it could end its one page
    // at frame 0, which media3's reader cannot open.
    if (validFrames == 0) throw const FormatException('no audio');
  }

  /// The stream's identification header.
  final _OpusHead head;

  /// The buffer the packets are in, one after another from [start].
  final Uint8List data;

  final List<int> _sizes;
  final int _firstPacket;

  /// How many audio packets there are.
  final int count;

  /// How many frames, at 48 kHz, each packet decodes to.
  final Uint16List frames;

  /// Where in [data] the first audio packet starts.
  late final int start;

  /// How many bytes the audio packets take together.
  late final int length;

  /// How many frames all the packets decode to.
  late final int totalFrames;

  /// How many frames at the start a decoder drops before the audio.
  late final int priming;

  /// How many frames after [priming] are audio.
  late final int validFrames;

  /// The length of the audio packet at [index].
  int sizeOf(int index) => _sizes[_firstPacket + index];
}

/// [audio] in a Core Audio file: what the audio is, a table of the packets,
/// then the packets themselves.
Uint8List _caf(_OpusAudio audio) {
  final count = audio.count;
  final frames = audio.frames;
  var tableLength = 0;
  for (var i = 0; i < count; i++) {
    tableLength += _variableLengthOf(audio.sizeOf(i));
  }
  // Packets all of one length are described once; otherwise each carries its
  // own length in the table.
  var alike = true;
  for (var i = 1; i < count && alike; i++) {
    alike = frames[i] == frames[0];
  }
  if (!alike) {
    for (var i = 0; i < count; i++) {
      tableLength += _variableLengthOf(frames[i]);
    }
  }

  const headerLength = 8;
  const chunkHeader = 12;
  const descLength = 32;
  const tableHeader = 24;
  // The audio follows a four-byte edit count.
  const editCount = 4;
  final out = Uint8List(
    headerLength +
        chunkHeader +
        descLength +
        chunkHeader +
        tableHeader +
        tableLength +
        chunkHeader +
        editCount +
        audio.length,
  );
  final write = _Writer(out)
    ..ascii('caff')
    ..uint16(1)
    ..uint16(0)
    ..ascii('desc')
    ..int64(descLength)
    ..float64(_opusSampleRate.toDouble())
    ..ascii('opus')
    // No format flags, and no fixed packet size: Opus packets vary.
    ..uint32(0)
    ..uint32(0)
    ..uint32(alike ? frames[0] : 0)
    ..uint32(audio.head.channels)
    ..uint32(0)
    ..ascii('pakt')
    ..int64(tableHeader + tableLength)
    ..int64(count)
    ..int64(audio.validFrames)
    ..uint32(audio.priming)
    ..uint32(audio.totalFrames - audio.priming - audio.validFrames);
  for (var i = 0; i < count; i++) {
    write.variableLength(audio.sizeOf(i));
    if (!alike) write.variableLength(frames[i]);
  }
  write
    ..ascii('data')
    ..int64(editCount + audio.length)
    ..uint32(0)
    ..bytes(audio.data, audio.start, audio.length);
  return out;
}

/// Length of an Ogg page's header before its table of segment lengths.
const int _oggPageHeader = 27;

/// The most segments an Ogg page holds, and the most bytes a segment does.
const int _oggSegmentLimit = 255;

/// Set on the first page of an Ogg stream, and on its last.
const int _oggFirstPage = 0x02;
const int _oggLastPage = 0x04;

/// The serial number of the one stream in a file written here.
const int _oggSerial = 1;

/// The comment header written into an Ogg file: who wrote the file, and no
/// comments. The sender's own comments are not copied.
final Uint8List _opusTags = () {
  const vendor = 'divine';
  // The vendor's length and the count of comments are 32 bits each, the
  // low byte first: the count stays zero.
  return Uint8List(8 + 4 + vendor.length + 4)
    ..setRange(0, 8, 'OpusTags'.codeUnits)
    ..[8] = vendor.length
    ..setRange(12, 12 + vendor.length, vendor.codeUnits);
}();

/// [audio] in an Ogg file: a page for each of the stream's two headers, a
/// page for the first audio packet, then the rest, each whole on its page,
/// a second of them to a page.
///
/// The first audio packet has a page to itself for media3's sake. To learn
/// how long the audio is it looks for the last page, starting just after
/// that packet, and takes the first `OggS` it meets for a page without
/// checking the page's checksum. Were other packets on the same page, one
/// of them could hold those bytes, and the file would not open. With audio
/// longer than a page can be, it starts that search a page's length from
/// the end instead, inside a page: there a packet that holds those bytes,
/// which one honest file in some 65,000 does by chance, still stops the
/// file from opening on Android. It reaches no other decoder.
Uint8List _ogg(_OpusAudio audio) {
  // Which packet each page ends before, and how many segments it takes.
  final pageEnds = <int>[];
  final pageSegments = <int>[];
  var segments = 0;
  var onPage = 0;
  var framesOnPage = 0;
  for (var i = 0; i < audio.count; i++) {
    final needed = audio.sizeOf(i) ~/ _oggSegmentLimit + 1;
    if (onPage > 0 &&
        (i == 1 ||
            onPage + needed > _oggSegmentLimit ||
            framesOnPage >= _opusSampleRate)) {
      pageEnds.add(i);
      pageSegments.add(onPage);
      onPage = 0;
      framesOnPage = 0;
    }
    onPage += needed;
    framesOnPage += audio.frames[i];
    segments += needed;
  }
  pageEnds.add(audio.count);
  pageSegments.add(onPage);

  final out = Uint8List(
    _oggPageHeader +
        1 +
        _OpusHead.length +
        _oggPageHeader +
        1 +
        _opusTags.length +
        pageEnds.length * _oggPageHeader +
        segments +
        audio.length,
  );
  final pages = _OggPages(out)
    ..begin(flags: _oggFirstPage, granule: 0, segments: 1)
    ..packet(audio.head.rewritten, 0, _OpusHead.length)
    ..end()
    ..begin(flags: 0, granule: 0, segments: 1)
    ..packet(_opusTags, 0, _opusTags.length)
    ..end();
  var packet = 0;
  var offset = audio.start;
  var framesSoFar = 0;
  for (var page = 0; page < pageEnds.length; page++) {
    final framesBefore = framesSoFar;
    for (var i = packet; i < pageEnds[page]; i++) {
      framesSoFar += audio.frames[i];
    }
    final isLast = page == pageEnds.length - 1;
    pages.begin(
      flags: isLast ? _oggLastPage : 0,
      // Where the audio is by the end of the page, in frames from the first
      // one decoded. The last page says where the audio ends, which is not
      // before the page starts.
      granule: isLast
          ? math.max(framesBefore, audio.priming + audio.validFrames)
          : framesSoFar,
      segments: pageSegments[page],
    );
    for (; packet < pageEnds[page]; packet++) {
      final size = audio.sizeOf(packet);
      pages.packet(audio.data, offset, size);
      offset += size;
    }
    pages.end();
  }
  return out;
}

/// Writes Ogg pages one after another into a buffer made for them.
class _OggPages {
  _OggPages(this._out) : _data = ByteData.sublistView(_out);

  final Uint8List _out;
  final ByteData _data;
  int _sequence = 0;
  int _pageStart = 0;
  int _tableAt = 0;
  int _packetsAt = 0;

  /// Starts a page with [flags] that ends at [granule] and whose packets
  /// take [segments] segments.
  void begin({
    required int flags,
    required int granule,
    required int segments,
  }) {
    _pageStart = _packetsAt;
    _out.setRange(_pageStart, _pageStart + 4, 'OggS'.codeUnits);
    // Version 0, then the flags.
    _out[_pageStart + 5] = flags;
    _data
      ..setUint32(_pageStart + 6, granule % 0x100000000, Endian.little)
      ..setUint32(_pageStart + 10, granule ~/ 0x100000000, Endian.little)
      ..setUint32(_pageStart + 14, _oggSerial, Endian.little)
      ..setUint32(_pageStart + 18, _sequence++, Endian.little);
    _out[_pageStart + 26] = segments;
    _tableAt = _pageStart + _oggPageHeader;
    _packetsAt = _tableAt + segments;
  }

  /// Adds a whole packet to the page: as many full segments as it fills,
  /// then one that is not full, which ends it.
  void packet(Uint8List source, int start, int length) {
    for (var rest = length; rest >= 0; rest -= _oggSegmentLimit) {
      _out[_tableAt++] = math.min(rest, _oggSegmentLimit);
    }
    _out.setRange(_packetsAt, _packetsAt + length, source, start);
    _packetsAt += length;
  }

  /// Ends the page with its checksum, taken over all of it.
  void end() => _data.setUint32(
    _pageStart + 22,
    dmOggChecksum(_out, _pageStart, _packetsAt),
    Endian.little,
  );
}

final Uint32List _oggChecksumTable = () {
  final table = Uint32List(256);
  for (var i = 0; i < 256; i++) {
    var remainder = i << 24;
    for (var bit = 0; bit < 8; bit++) {
      final carries = remainder & 0x80000000 != 0;
      remainder = (remainder << 1) & 0xFFFFFFFF;
      if (carries) remainder ^= 0x04C11DB7;
    }
    table[i] = remainder;
  }
  return table;
}();

/// The checksum an Ogg page carries: a 32-bit CRC of the page's bytes, from
/// [start] to [end] of [bytes], taken with its own four bytes as zero.
@visibleForTesting
int dmOggChecksum(Uint8List bytes, int start, int end) {
  var checksum = 0;
  for (var i = start; i < end; i++) {
    checksum =
        ((checksum << 8) & 0xFFFFFFFF) ^
        _oggChecksumTable[(checksum >> 24) ^ bytes[i]];
  }
  return checksum;
}

/// The identification header of an Opus stream.
class _OpusHead {
  _OpusHead(Uint8List header) {
    // Version 0.x, and channel mapping family 0: one stream of one or two
    // channels, which is all a Core Audio description without a channel
    // layout covers.
    if (header.length < length ||
        !_hasAscii(header, 0, 'OpusHead') ||
        header[8] & 0xF0 != 0 ||
        header[18] != 0 ||
        header[9] < 1 ||
        header[9] > 2) {
      throw const FormatException('not an Opus header this can repack');
    }
    channels = header[9];
    preSkip = header[10] | header[11] << 8;
    // What follows a header of this family is not part of it.
    rewritten = Uint8List.fromList(Uint8List.sublistView(header, 0, length))
      ..[8] = 1;
  }

  /// Length of the header of a stream with channel mapping family 0.
  static const int length = 19;

  late final int channels;
  late final int preSkip;

  /// The header as an Ogg file written here carries it: the sender's, as
  /// version 1.
  late final Uint8List rewritten;
}

/// How many frames, at 48 kHz, the Opus packet of [size] bytes at [start] in
/// [data] decodes to, from the first byte or two of it (RFC 6716, section
/// 3.1).
int _framesIn(Uint8List data, int start, int size) {
  final config = data[start] >> 3;
  final frameSize = config < 12
      ? const [480, 960, 1920, 2880][config & 3]
      : config < 16
      ? const [480, 960][config & 1]
      : const [120, 240, 480, 960][config & 3];
  final int count;
  switch (data[start] & 3) {
    case 0:
      count = 1;
    case 1 || 2:
      count = 2;
    default:
      if (size < 2) throw const FormatException('a cut-off packet');
      count = data[start + 1] & 0x3F;
  }
  final frames = frameSize * count;
  if (frames == 0 || frames > _maxFramesPerPacket) {
    throw const FormatException('not an Opus packet');
  }
  return frames;
}

bool _hasAscii(Uint8List bytes, int offset, String text) {
  if (offset < 0 || text.length > bytes.length - offset) return false;
  for (var i = 0; i < text.length; i++) {
    if (bytes[offset + i] != text.codeUnitAt(i)) return false;
  }
  return true;
}

/// A big-endian unsigned number of up to six bytes, as WebM writes a track
/// number.
int _unsigned(Uint8List bytes) {
  if (bytes.length > 6) throw const FormatException('too long a number');
  return bytes.fold<int>(0, (number, byte) => number * 256 + byte);
}

/// A big-endian two's-complement number of up to six bytes, as WebM writes
/// padding to discard.
int _signed(Uint8List bytes) {
  final number = _unsigned(bytes);
  if (bytes.isEmpty || bytes[0] & 0x80 == 0) return number;
  return number - math.pow(256, bytes.length).toInt();
}

/// How many bytes [_Writer.variableLength] writes for [value].
int _variableLengthOf(int value) {
  var length = 1;
  for (var rest = value >> 7; rest > 0; rest >>= 7) {
    length++;
  }
  return length;
}

/// Writes big-endian fields one after another into a buffer made for them.
class _Writer {
  _Writer(this._out) : _data = ByteData.sublistView(_out);

  final Uint8List _out;
  final ByteData _data;
  int _at = 0;

  void ascii(String text) {
    for (var i = 0; i < text.length; i++) {
      _out[_at++] = text.codeUnitAt(i);
    }
  }

  void uint16(int value) {
    _data.setUint16(_at, value);
    _at += 2;
  }

  void uint32(int value) {
    _data.setUint32(_at, value);
    _at += 4;
  }

  /// Written as two halves: a ByteData cannot set 64 bits at once on the web.
  void int64(int value) {
    uint32(value ~/ 0x100000000);
    uint32(value % 0x100000000);
  }

  void float64(double value) {
    _data.setFloat64(_at, value);
    _at += 8;
  }

  /// Writes [value] seven bits to a byte, most significant first, each byte
  /// but the last with its high bit set: how a Core Audio packet table
  /// counts.
  void variableLength(int value) {
    for (
      var shift = 7 * (_variableLengthOf(value) - 1);
      shift > 0;
      shift -= 7
    ) {
      _out[_at++] = 0x80 | (value >> shift) & 0x7F;
    }
    _out[_at++] = value & 0x7F;
  }

  void bytes(Uint8List source, int start, int length) {
    _out.setRange(_at, _at + length, source, start);
    _at += length;
  }
}
