// ABOUTME: Repacks Opus audio from an Ogg or a WebM file into a Core Audio
// ABOUTME: file, which Apple's players read, without decoding any of it.

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:openvine/services/dm_audio_container.dart';

/// [bytes], Opus audio in [container], repacked as a Core Audio (`.caf`)
/// file, or null when it cannot be.
///
/// Apple's players read Opus from a Core Audio file on every iOS version the
/// app supports, from an Ogg file only on recent ones, and from a WebM file
/// on none. The Opus packets are copied as they are: nothing is decoded or
/// encoded again, so the audio is the sender's, bit for bit.
///
/// Null for a container that does not hold Opus, for a file that is cut off
/// or is not what [container] says, for more than two channels, and for a
/// WebM file that laces several frames into a block. Every read is checked
/// against the end of [bytes], which come from another person.
Uint8List? dmOpusToCaf(Uint8List bytes, DmAudioContainer container) {
  try {
    return switch (container) {
      DmAudioContainer.oggOpus => _OpusAudio.fromOgg(bytes).toCaf(),
      DmAudioContainer.webmOpus => _OpusAudio.fromWebm(bytes).toCaf(),
      DmAudioContainer.mp4Aac || DmAudioContainer.wav => null,
    };
  } on FormatException {
    return null;
  }
}

/// Opus decodes at this rate whatever rate its encoder was given.
const int _opusSampleRate = 48000;

/// The longest an Opus packet may be: 120 ms of frames.
const int _maxFramesPerPacket = 5760;

/// The Opus packets of one file, and what its container said of them.
class _OpusAudio {
  _OpusAudio({
    required this.channels,
    required this.preSkip,
    required this.packets,
    this.endFrames,
    this.trailingPadding = 0,
  });

  /// Reads the packets of the one Opus stream in an Ogg file.
  factory _OpusAudio.fromOgg(Uint8List bytes) {
    final input = _Input(bytes);
    final packets = <Uint8List>[];
    final packet = BytesBuilder(copy: false);
    int? serial;
    var endFrames = 0;
    while (!input.atEnd) {
      final header = input.take(27);
      if (!_startsWith(header, 'OggS')) {
        throw const FormatException('not an Ogg page');
      }
      final fields = ByteData.sublistView(header);
      final pageSerial = fields.getUint32(14, Endian.little);
      if ((serial ??= pageSerial) != pageSerial) {
        throw const FormatException('more than one stream');
      }
      for (final length in input.take(header[26])) {
        packet.add(input.take(length));
        // A segment shorter than 255 bytes ends its packet.
        if (length < 255) packets.add(packet.takeBytes());
      }
      final low = fields.getUint32(6, Endian.little);
      final high = fields.getUint32(10, Endian.little);
      // All ones says no packet ends on the page.
      if (low != 0xFFFFFFFF || high != 0xFFFFFFFF) {
        endFrames = high * 0x100000000 + low;
      }
    }
    if (packet.isNotEmpty || packets.length < 3) {
      throw const FormatException('no whole audio packet');
    }
    if (!_startsWith(packets[1], 'OpusTags')) {
      throw const FormatException('no Opus comment header');
    }
    final head = _OpusHead(packets[0]);
    return _OpusAudio(
      channels: head.channels,
      preSkip: head.preSkip,
      packets: packets.sublist(2),
      endFrames: endFrames,
    );
  }

  /// Reads the packets of the first Opus track in a WebM file.
  ///
  /// The file is walked as one run of elements: the few that hold what is
  /// wanted are stepped into and every other one is stepped over, so a
  /// segment or a cluster written without its length, as a recorder writes
  /// them, reads like any other.
  factory _OpusAudio.fromWebm(Uint8List bytes) {
    final input = _Input(bytes);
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

    final packets = <Uint8List>[];
    var trailingPadding = 0;
    var isFirst = true;
    while (!input.atEnd) {
      final id = input.elementId();
      final size = input.elementSize();
      if (isFirst && id != _WebmId.ebml) {
        throw const FormatException('not a WebM file');
      }
      isFirst = false;
      switch (id) {
        case _WebmId.segment || _WebmId.tracks || _WebmId.blockGroup:
          continue;
        case _WebmId.trackEntry || _WebmId.cluster:
          endTrackEntry();
          continue;
      }
      if (size == null) {
        throw const FormatException('an element of unknown length');
      }
      final body = input.take(size);
      switch (id) {
        case _WebmId.trackNumber:
          entryNumber = _unsigned(body);
        case _WebmId.codecId:
          entryIsOpus = ascii.decode(body, allowInvalid: true) == 'A_OPUS';
        case _WebmId.codecPrivate:
          entryPrivate = body;
        case _WebmId.simpleBlock || _WebmId.block:
          final track = opusTrack;
          if (track == null) {
            throw const FormatException('audio before its track');
          }
          final packet = _packetOf(body, track);
          if (packet != null) {
            packets.add(packet);
            trailingPadding = 0;
          }
        case _WebmId.discardPadding:
          // Nanoseconds of the block before it that are not audio.
          trailingPadding = math.max(
            0,
            _signed(body) * _opusSampleRate ~/ 1000000000,
          );
      }
    }
    final found = head;
    if (found == null) throw const FormatException('no Opus track');
    return _OpusAudio(
      channels: found.channels,
      preSkip: found.preSkip,
      packets: packets,
      trailingPadding: trailingPadding,
    );
  }

  final int channels;

  /// Frames at the start that only prime the decoder.
  final int preSkip;

  final List<Uint8List> packets;

  /// Where the audio ends, in frames from the first one decoded, when the
  /// container says: an Ogg file's last page does.
  final int? endFrames;

  /// Frames at the end that are padding, when the container says: a WebM
  /// file's last block can.
  final int trailingPadding;

  /// The packets in a Core Audio file: what the audio is, a table of the
  /// packets, then the packets themselves.
  Uint8List toCaf() {
    if (packets.isEmpty) throw const FormatException('no audio');
    final frames = [for (final packet in packets) _framesIn(packet)];
    final total = frames.fold<int>(0, (sum, count) => sum + count);
    final priming = math.min(preSkip, total);
    final end = endFrames;
    final valid =
        (end == null ? total - priming - trailingPadding : end - priming).clamp(
          0,
          total - priming,
        );
    // Packets all of one length are described once; otherwise each carries
    // its own length in the table.
    final alike = frames.every((count) => count == frames.first);

    final table = BytesBuilder(copy: false);
    for (var i = 0; i < packets.length; i++) {
      _addVariableLength(table, packets[i].length);
      if (!alike) _addVariableLength(table, frames[i]);
    }
    final audioBytes = packets.fold<int>(0, (sum, p) => sum + p.length);

    final out = BytesBuilder(copy: false)
      ..add(ascii.encode('caff'))
      ..add(_uint16(1))
      ..add(_uint16(0))
      ..add(ascii.encode('desc'))
      ..add(_int64(32))
      ..add(_float64(_opusSampleRate.toDouble()))
      ..add(ascii.encode('opus'))
      // No format flags, and no fixed packet size: Opus packets vary.
      ..add(_uint32(0))
      ..add(_uint32(0))
      ..add(_uint32(alike ? frames.first : 0))
      ..add(_uint32(channels))
      ..add(_uint32(0))
      ..add(ascii.encode('pakt'))
      ..add(_int64(24 + table.length))
      ..add(_int64(packets.length))
      ..add(_int64(valid))
      ..add(_uint32(priming))
      ..add(_uint32(total - priming - valid))
      ..add(table.takeBytes())
      ..add(ascii.encode('data'))
      // The audio follows a four-byte edit count.
      ..add(_int64(4 + audioBytes))
      ..add(_uint32(0));
    packets.forEach(out.add);
    return out.takeBytes();
  }
}

/// The identification header of an Opus stream.
class _OpusHead {
  _OpusHead(Uint8List header) {
    // Version 0.x, and channel mapping family 0: one stream of one or two
    // channels, which is all a Core Audio description without a channel
    // layout covers.
    if (header.length < 19 ||
        !_startsWith(header, 'OpusHead') ||
        header[8] & 0xF0 != 0 ||
        header[18] != 0 ||
        header[9] < 1 ||
        header[9] > 2) {
      throw const FormatException('not an Opus header this can repack');
    }
    channels = header[9];
    preSkip = header[10] | header[11] << 8;
  }

  late final int channels;
  late final int preSkip;
}

/// The WebM elements this reads; every other is stepped over.
abstract final class _WebmId {
  static const int ebml = 0x1A45DFA3;
  static const int segment = 0x18538067;
  static const int tracks = 0x1654AE6B;
  static const int trackEntry = 0xAE;
  static const int trackNumber = 0xD7;
  static const int codecId = 0x86;
  static const int codecPrivate = 0x63A2;
  static const int cluster = 0x1F43B675;
  static const int simpleBlock = 0xA3;
  static const int blockGroup = 0xA0;
  static const int block = 0xA1;
  static const int discardPadding = 0x75A2;
}

/// The one Opus packet in a WebM block of [track], or null when the block
/// belongs to another track.
Uint8List? _packetOf(Uint8List block, int track) {
  final input = _Input(block);
  final blockTrack = input.elementSize();
  // Two bytes of time, then the flags.
  input.take(2);
  final flags = input.take(1)[0];
  if (blockTrack != track) return null;
  if (flags & 0x06 != 0) {
    throw const FormatException('several frames laced into a block');
  }
  return input.rest();
}

/// How many frames, at 48 kHz, the Opus packet [packet] decodes to, from the
/// first byte or two of it (RFC 6716, section 3.1).
int _framesIn(Uint8List packet) {
  if (packet.isEmpty) throw const FormatException('an empty packet');
  final config = packet[0] >> 3;
  final frameSize = config < 12
      ? const [480, 960, 1920, 2880][config & 3]
      : config < 16
      ? const [480, 960][config & 1]
      : const [120, 240, 480, 960][config & 3];
  final int count;
  switch (packet[0] & 3) {
    case 0:
      count = 1;
    case 1 || 2:
      count = 2;
    default:
      if (packet.length < 2) throw const FormatException('a cut-off packet');
      count = packet[1] & 0x3F;
  }
  final frames = frameSize * count;
  if (frames == 0 || frames > _maxFramesPerPacket) {
    throw const FormatException('not an Opus packet');
  }
  return frames;
}

/// Bytes read in order, with every read checked against their end.
class _Input {
  _Input(this._bytes);

  final Uint8List _bytes;
  int _offset = 0;

  bool get atEnd => _offset >= _bytes.length;

  /// The next [count] bytes, as a view of the input.
  Uint8List take(int count) {
    if (count > _bytes.length - _offset) {
      throw const FormatException('cut off');
    }
    final taken = Uint8List.sublistView(_bytes, _offset, _offset + count);
    _offset += count;
    return taken;
  }

  /// Everything not read yet.
  Uint8List rest() => take(_bytes.length - _offset);

  /// A WebM element id: one to four bytes, their length marked by the first
  /// set bit of the first, which stays part of the id.
  int elementId() {
    final first = take(1)[0];
    final length = _lengthMarkedBy(first, 4);
    var id = first;
    for (final byte in take(length - 1)) {
      id = id << 8 | byte;
    }
    return id;
  }

  /// A WebM element size: one to eight bytes with the marking bit dropped,
  /// or null when all the others are set, which says the length is unknown.
  int? elementSize() {
    final first = take(1)[0];
    final length = _lengthMarkedBy(first, 8);
    var size = first & (0xFF >> length);
    var unknown = size == 0xFF >> length;
    var tooLong = false;
    for (final byte in take(length - 1)) {
      // Kept exact where an int is a double: no file is this long.
      tooLong = tooLong || size > 0x7FFFFFFFFFFF;
      if (!tooLong) size = size * 256 + byte;
      unknown = unknown && byte == 0xFF;
    }
    if (unknown) return null;
    if (tooLong) throw const FormatException('too long');
    return size;
  }

  static int _lengthMarkedBy(int first, int longest) {
    for (var length = 1; length <= longest; length++) {
      if (first & (0x80 >> (length - 1)) != 0) return length;
    }
    throw const FormatException('not a WebM element');
  }
}

bool _startsWith(Uint8List bytes, String text) {
  if (bytes.length < text.length) return false;
  for (var i = 0; i < text.length; i++) {
    if (bytes[i] != text.codeUnitAt(i)) return false;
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

Uint8List _uint16(int value) =>
    (ByteData(2)..setUint16(0, value)).buffer.asUint8List();

Uint8List _uint32(int value) =>
    (ByteData(4)..setUint32(0, value)).buffer.asUint8List();

/// Written as two halves: a ByteData cannot set 64 bits at once on the web.
Uint8List _int64(int value) =>
    (ByteData(8)
          ..setUint32(0, value ~/ 0x100000000)
          ..setUint32(4, value % 0x100000000))
        .buffer
        .asUint8List();

Uint8List _float64(double value) =>
    (ByteData(8)..setFloat64(0, value)).buffer.asUint8List();

/// Adds [value] seven bits to a byte, most significant first, each byte but
/// the last with its high bit set: how a Core Audio packet table counts.
void _addVariableLength(BytesBuilder out, int value) {
  final bytes = <int>[value & 0x7F];
  for (var rest = value >> 7; rest > 0; rest >>= 7) {
    bytes.insert(0, 0x80 | rest & 0x7F);
  }
  out.add(bytes);
}
