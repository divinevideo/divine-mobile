// ABOUTME: Reads a WebM file element by element, every read checked against
// ABOUTME: its end: what the file says it is and which codecs its tracks use.

import 'dart:convert';
import 'dart:typed_data';

import 'package:meta/meta.dart';

/// What a WebM file declares: its document type and the codec of each of its
/// tracks, in the order they are declared.
typedef DmWebmDescription = ({String? docType, List<String> trackCodecs});

/// The WebM elements that are read; every other is stepped over by its
/// length.
abstract final class DmWebmId {
  /// The header a WebM file opens with.
  static const int ebml = 0x1A45DFA3;

  /// The document type inside [ebml]: `webm` or `matroska`.
  static const int docType = 0x4282;

  /// Everything after the header.
  static const int segment = 0x18538067;

  /// The list of tracks.
  static const int tracks = 0x1654AE6B;

  /// One track.
  static const int trackEntry = 0xAE;

  /// The number blocks use to name a track.
  static const int trackNumber = 0xD7;

  /// A track's codec, such as `A_OPUS`.
  static const int codecId = 0x86;

  /// A track's codec setup: for Opus, its identification header.
  static const int codecPrivate = 0x63A2;

  /// A run of blocks.
  static const int cluster = 0x1F43B675;

  /// One frame of one track.
  static const int simpleBlock = 0xA3;

  /// A block with what describes it.
  static const int blockGroup = 0xA0;

  /// The frame inside a [blockGroup].
  static const int block = 0xA1;

  /// Nanoseconds of a block that are padding, not audio.
  static const int discardPadding = 0x75A2;

  /// The elements whose children are read in turn. A file is walked as one
  /// run of elements: these are stepped into, whatever length they give, so a
  /// segment or a cluster written without its length reads like any other.
  static const Set<int> entered = {
    ebml,
    segment,
    tracks,
    trackEntry,
    cluster,
    blockGroup,
  };
}

/// The most tracks a file may declare: far more than any real one does. A
/// file of more, such as one made of nothing but codec ids, is refused
/// rather than listed.
@visibleForTesting
const int dmWebmMaxTracks = 32;

/// What the WebM file [bytes] declares, or null when it cannot be walked as
/// a WebM file from its first byte to its last or declares more than
/// [dmWebmMaxTracks] tracks.
///
/// The whole file is walked by its element structure, never searched for
/// byte patterns: padding that only looks like an element is stepped over
/// with the element that holds it, and a track declared late is listed.
///
/// This is this app's reading, not a player's. A player steps into
/// elements this steps over and follows the file's own index, so it can
/// find a track that is not listed here. What is listed decides whether a
/// file is taken at all; it is not what keeps the rest of the file from a
/// decoder. That is done by never handing a WebM file to a player: its Opus
/// packets are copied into a file written here (`dm_opus_repack.dart`).
DmWebmDescription? dmWebmDescribe(Uint8List bytes) {
  try {
    final input = DmByteInput(bytes);
    String? docType;
    final trackCodecs = <String>[];
    var isFirst = true;
    while (!input.atEnd) {
      final id = input.elementId();
      final size = input.elementSize();
      if (isFirst && id != DmWebmId.ebml) return null;
      isFirst = false;
      if (DmWebmId.entered.contains(id)) continue;
      if (size == null) return null;
      final body = input.take(size);
      if (id == DmWebmId.docType) {
        docType = ascii.decode(body, allowInvalid: true);
      } else if (id == DmWebmId.codecId) {
        if (trackCodecs.length == dmWebmMaxTracks) return null;
        trackCodecs.add(ascii.decode(body, allowInvalid: true));
      }
    }
    // Nothing was read: not a file at all.
    if (isFirst) return null;
    return (docType: docType, trackCodecs: trackCodecs);
  } on FormatException {
    return null;
  }
}

/// Bytes read in order, with every read checked against their end.
///
/// Throws a [FormatException] with a fixed message, never one that quotes
/// the bytes, when a read would pass the end.
class DmByteInput {
  /// Reads [_bytes] from [start] up to [end], which default to all of them.
  DmByteInput(this._bytes, {int start = 0, int? end})
    : _offset = start,
      _end = end ?? _bytes.length;

  final Uint8List _bytes;
  final int _end;
  int _offset;

  /// Whether everything was read.
  bool get atEnd => _offset >= _end;

  /// Where the next read starts.
  int get offset => _offset;

  /// The next byte.
  int byte() {
    if (_offset >= _end) throw const FormatException('cut off');
    return _bytes[_offset++];
  }

  /// The next [count] bytes, as a view of the input.
  Uint8List take(int count) {
    if (count < 0 || count > _end - _offset) {
      throw const FormatException('cut off');
    }
    final taken = Uint8List.sublistView(_bytes, _offset, _offset + count);
    _offset += count;
    return taken;
  }

  /// Steps over the next [count] bytes and says where they started, without
  /// making anything for them.
  int skip(int count) {
    if (count < 0 || count > _end - _offset) {
      throw const FormatException('cut off');
    }
    final start = _offset;
    _offset += count;
    return start;
  }

  /// A WebM element id: one to four bytes, their length marked by the first
  /// set bit of the first, which stays part of the id.
  int elementId() {
    final first = byte();
    final length = _lengthMarkedBy(first, 4);
    var id = first;
    for (var i = 1; i < length; i++) {
      id = id << 8 | byte();
    }
    return id;
  }

  /// A WebM element size: one to eight bytes with the marking bit dropped,
  /// or null when all the others are set, which says the length is unknown.
  int? elementSize() {
    final first = byte();
    final length = _lengthMarkedBy(first, 8);
    var size = first & (0xFF >> length);
    var unknown = size == 0xFF >> length;
    var tooLong = false;
    for (var i = 1; i < length; i++) {
      final next = byte();
      // Kept exact where an int is a double: no file is this long.
      tooLong = tooLong || size > 0x7FFFFFFFFFFF;
      if (!tooLong) size = size * 256 + next;
      unknown = unknown && next == 0xFF;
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
