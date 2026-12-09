// ABOUTME: Recognizes the container a voice message's audio is really in from
// ABOUTME: its bytes: the sender's label is only a hint.

import 'dart:typed_data';

import 'package:openvine/services/dm_webm.dart';

/// The audio containers a voice message is played from.
///
/// Other apps label their files loosely (one calls AAC `audio/mp3`), so the
/// label is never trusted: [detect] reads the file's own bytes, and a file it
/// does not recognize is never handed to a decoder.
enum DmAudioContainer {
  /// AAC in an MP4 file that carries no video track.
  mp4Aac('m4a'),

  /// Opus in WebM, as Chrome and Firefox record it, with no video track
  /// declared where this app looks for one. Repacked before it is played.
  webmOpus('webm'),

  /// Opus in Ogg. Repacked before it is played.
  oggOpus('ogg'),

  /// A RIFF WAVE file with a supported WAV codec.
  wav('wav');

  const DmAudioContainer(this.fileExtension);

  /// The extension a player expects of a file in this container.
  final String fileExtension;

  /// The container [bytes] are in, or null when it is none of these.
  static DmAudioContainer? detect(Uint8List bytes) {
    if (_isWav(bytes)) return wav;
    if (_isOggOpus(bytes)) return oggOpus;
    if (_isWebmOpus(bytes)) return webmOpus;
    if (_isMp4Aac(bytes)) return mp4Aac;
    return null;
  }
}

/// The longest a WAV file's description of its format is taken to be: the
/// longest in use is a few dozen bytes.
const int _wavFormatLimit = 1024;

/// A RIFF WAVE file with a supported format chunk and an audio data chunk
/// after it. A WAV container can also transport codecs such as MP3.
bool _isWav(Uint8List bytes) {
  if (!_hasAscii(bytes, 0, 'RIFF') || !_hasAscii(bytes, 8, 'WAVE')) {
    return false;
  }
  final data = ByteData.sublistView(bytes);
  var hasFormat = false;
  var at = 12;
  while (at + 8 <= bytes.length) {
    final size = data.getUint32(at + 4, Endian.little);
    // A recorder that writes while it records does not know how much audio
    // will follow, so what this chunk claims is not held against it.
    if (_hasAscii(bytes, at, 'data')) return hasFormat;
    if (_hasAscii(bytes, at, 'fmt ')) {
      final body = at + 8;
      if (hasFormat ||
          size < 16 ||
          size > _wavFormatLimit ||
          size > bytes.length - body ||
          !_isSupportedWavCodec(data, body, size)) {
        return false;
      }
      hasFormat = true;
    }
    // A chunk of odd length is followed by a byte of padding.
    at += 8 + size + size % 2;
  }
  return false;
}

bool _isSupportedWavCodec(ByteData data, int start, int size) {
  var format = data.getUint16(start, Endian.little);
  if (format == 0xfffe) {
    // WAVE_FORMAT_EXTENSIBLE stores the codec in the SubFormat GUID.
    if (size < 40 ||
        data.getUint16(start + 16, Endian.little) < 22 ||
        data.getUint32(start + 28) != 0x00001000 ||
        data.getUint32(start + 32) != 0x800000aa ||
        data.getUint32(start + 36) != 0x00389b71) {
      return false;
    }
    format = data.getUint32(start + 24, Endian.little);
  }
  // PCM, IEEE float, A-law, mu-law, and IMA ADPCM, as in Media3's WAV reader.
  return const {1, 3, 6, 7, 0x11}.contains(format);
}

/// An Ogg file opens with a page whose 27-byte header and segment table are
/// followed by the codec's own header packet.
bool _isOggOpus(Uint8List bytes) {
  if (bytes.length < 27 || !_hasAscii(bytes, 0, 'OggS')) return false;
  final segments = bytes[26];
  return _hasAscii(bytes, 27 + segments, 'OpusHead');
}

/// A WebM file whose every track that [dmWebmDescribe] lists is Opus audio.
///
/// A player can find tracks that reading does not list, so this decides
/// only whether the file is taken. Such a file is never played as it is:
/// its Opus packets are copied into a file written here.
bool _isWebmOpus(Uint8List bytes) {
  final described = dmWebmDescribe(bytes);
  if (described == null || described.docType != 'webm') return false;
  final codecs = described.trackCodecs;
  return codecs.isNotEmpty && codecs.every((codec) => codec == 'A_OPUS');
}

/// An MP4 file that Android's player reads as one and whose movie contains
/// only AAC audio tracks.
bool _isMp4Aac(Uint8List bytes) => _mp4AacMetadata(bytes) != null;

/// Where the metadata boxes of the AAC-in-MP4 file [bytes] are named, or
/// null when [bytes] are not such a file.
List<int>? _mp4AacMetadata(Uint8List bytes) {
  if (!_hasAscii(bytes, 4, 'ftyp') || !_isReadAsMp4ByMedia3(bytes)) {
    return null;
  }
  final metadata = <int>[];
  try {
    final data = ByteData.sublistView(bytes);
    return _checkMp4Boxes(data, '', 0, bytes.length, metadata)
        ? metadata
        : null;
  } on FormatException {
    return null;
  }
}

/// The MP4 file [bytes], AAC audio as [DmAudioContainer.detect] takes it,
/// with every metadata box of its movie turned into padding: a copy that
/// differs only in the four-byte type of each such box.
///
/// A voice message is played for its audio. What a sender wrote beside it,
/// such as a title or artwork, is the part of a file players read most
/// freely and check least, and a player that is given padding reads none of
/// it.
///
/// Throws a [FormatException] when [bytes] are not such a file.
Uint8List dmMp4WithoutMetadata(Uint8List bytes) {
  final metadata = _mp4AacMetadata(bytes);
  if (metadata == null) {
    throw const FormatException('not AAC audio in an MP4 file');
  }
  final copy = Uint8List.fromList(bytes);
  for (final type in metadata) {
    copy.setRange(type, type + 4, 'free'.codeUnits);
  }
  return copy;
}

/// Containers recognized by the player and where their children belong.
/// Requiring these relationships bounds recursion and keeps the validator
/// and the player on the same movie and tracks.
const _mp4ContainerParents = {
  'moov': '',
  'trak': 'moov',
  'mdia': 'trak',
  'minf': 'mdia',
  'stbl': 'minf',
  'edts': 'trak',
  'dinf': 'minf',
  'tref': 'trak',
  'mvex': 'moov',
  'moof': '',
  'traf': 'moof',
};

bool _checkMp4Boxes(
  ByteData data,
  String parent,
  int start,
  int end,
  List<int> metadata,
) {
  var primaryCount = 0;
  var hasAudioHandler = false;
  for (final (:type, :body, :end, :typeOffset) in _mp4Boxes(
    data,
    start,
    end,
    allowExtended: parent.isEmpty,
  )) {
    switch (type) {
      case 'meta' || 'udta':
        if (parent.isEmpty && primaryCount == 0 && type == 'meta') return false;
        metadata.add(typeOffset);
      case 'axte':
        // Auxiliary tracks have their own parsing path in Media3.
        return false;
      case 'hdlr' when parent == 'mdia':
        // The handler type follows the version/flags and predefined field.
        const soundHandler = 0x736f756e; // 'soun'
        if (hasAudioHandler ||
            end - body < 12 ||
            data.getUint32(body + 8) != soundHandler) {
          return false;
        }
        hasAudioHandler = true;
      case 'stsd' when parent == 'stbl':
        if (++primaryCount != 1 ||
            !_hasAacSampleDescriptions(data, body, end)) {
          return false;
        }
      default:
        final expectedParent = _mp4ContainerParents[type];
        if (expectedParent == null) continue;
        if (expectedParent != parent ||
            (type == 'moof' && primaryCount == 0) ||
            !_checkMp4Boxes(data, type, body, end, metadata)) {
          return false;
        }
        if (type == 'moov' ||
            type == 'trak' ||
            type == 'mdia' ||
            type == 'minf' ||
            type == 'stbl') {
          primaryCount++;
        }
    }
  }
  return switch (parent) {
    'moov' => primaryCount > 0,
    'mdia' => primaryCount == 1 && hasAudioHandler,
    '' || 'trak' || 'minf' || 'stbl' => primaryCount == 1,
    _ => true,
  };
}

Iterable<({String type, int body, int end, int typeOffset})> _mp4Boxes(
  ByteData data,
  int start,
  int end, {
  bool allowExtended = false,
}) sync* {
  final bytes = Uint8List.sublistView(data);
  var offset = start;
  while (offset < end) {
    if (end - offset < 8) {
      throw const FormatException('truncated MP4 box');
    }
    var size = data.getUint32(offset);
    var header = 8;
    if (allowExtended && size == 1 && end - offset >= 16) {
      size = data.getUint64(offset + 8);
      header = 16;
    } else if (allowExtended && size == 0) {
      size = end - offset;
    }
    if (size < header || size > end - offset) {
      throw const FormatException('invalid MP4 box length');
    }
    yield (
      type: String.fromCharCodes(bytes, offset + 4, offset + 8),
      body: offset + header,
      end: offset + size,
      typeOffset: offset + 4,
    );
    offset += size;
  }
}

bool _hasAacSampleDescriptions(ByteData data, int start, int end) {
  if (end - start < 8) return false;
  final count = data.getUint32(start + 4);
  var seen = 0;
  for (final entry in _mp4Boxes(data, start + 8, end)) {
    // The ISO AudioSampleEntry (version 0) has a 28-byte fixed header.
    if (++seen > count ||
        entry.type != 'mp4a' ||
        entry.end - entry.body < 28 ||
        data.getUint16(entry.body + 8) != 0) {
      return false;
    }
    var hasAac = false;
    for (final box in _mp4Boxes(data, entry.body + 28, entry.end)) {
      switch (box.type) {
        case 'esds':
          if (hasAac || !_hasAacDescriptor(data, box.body, box.end)) {
            return false;
          }
          hasAac = true;
        case 'btrt' || 'chan' || 'chnl' || 'srat' || 'sbtd' || 'free' || 'skip':
          break;
        default:
          // Some players read another codec's configuration from the same
          // sample entry. Only AAC setup and ancillary audio boxes belong here.
          return false;
      }
    }
    if (!hasAac) return false;
  }
  return seen > 0 && seen == count;
}

bool _hasAacDescriptor(ByteData data, int start, int end) {
  final es = _mp4Descriptor(data, 3, start + 4, end);
  if (es == null || es.end - es.body < 3) return false;
  final flags = data.getUint8(es.body + 2);
  // Voice recordings use a local elementary stream with no dependency,
  // external URL or OCR stream.
  if (flags & 0xe0 != 0) return false;
  final config = _mp4Descriptor(data, 4, es.body + 3, es.end);
  if (config == null || config.end - config.body < 13) return false;
  final objectType = data.getUint8(config.body);
  final streamType = data.getUint8(config.body + 1) >> 2;
  if (streamType != 5) return false; // AudioStream.
  if (objectType != 0x40 && (objectType < 0x66 || objectType > 0x68)) {
    return false;
  }
  final specific = _mp4Descriptor(data, 5, config.body + 13, config.end);
  if (specific == null || specific.end - specific.body < 2) return false;
  final first = data.getUint8(specific.body) >> 3;
  final audioObjectType = first == 31
      ? 32 + ((data.getUint16(specific.body) >> 5) & 0x3f)
      : first;
  // AAC profiles in ISO/IEC 14496-3, including HE-AAC and AAC-ELD.
  return const {
    1,
    2,
    3,
    4,
    5,
    6,
    17,
    19,
    20,
    23,
    29,
    39,
  }.contains(audioObjectType);
}

({int body, int end})? _mp4Descriptor(
  ByteData data,
  int tag,
  int start,
  int end,
) {
  if (start >= end || data.getUint8(start) != tag) return null;
  var size = 0;
  for (var offset = start + 1; offset < end && offset <= start + 4; offset++) {
    final byte = data.getUint8(offset);
    size = (size << 7) | (byte & 0x7f);
    final body = offset + 1;
    if (byte & 0x80 == 0) {
      return size <= end - body ? (body: body, end: body + size) : null;
    }
  }
  return null;
}

/// How far into a file media3 looks to tell whether it is MP4.
const int _media3SearchLength = 4096;

/// The file brands media3's MP4 readers take, beside any that starts `3gp`.
const Set<String> _media3Brands = {
  'isom', 'iso2', 'iso3', 'iso4', 'iso5', 'iso6', 'iso9', 'avc1', 'hvc1',
  'hev1', 'av01', 'mp41', 'mp42', '3g2a', '3g2b', '3gr6', '3gs6', '3ge6',
  '3gg6', 'M4V ', 'M4A ', 'f4v ', 'kddi', 'M4VP', 'qt  ', 'MSNV', 'dby1',
  'isml', 'piff', //
};

/// Whether media3, which plays audio on Android, takes [bytes] for an MP4
/// file: the test its MP4 readers make before they read one (`Sniffer` in
/// its `extractor.mp4`, as of 1.11), step for step.
///
/// It matters because of what happens when they do not. The player then
/// offers the file to its readers of every other format in turn, and some
/// of those carry video. A file made to be MP4 to this app and another
/// format to that player would reach a decoder no check here looked at.
bool _isReadAsMp4ByMedia3(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final length = bytes.length;
  var limit = length < _media3SearchLength ? length : _media3SearchLength;
  var searched = 0;
  var at = 0;
  var hasKnownBrand = false;
  while (searched < limit) {
    if (at == length) break;
    // The file ends partway through a box's header.
    if (at + 8 > length) return false;
    var header = 8;
    var size = data.getUint32(at);
    final type = String.fromCharCodes(bytes, at + 4, at + 8);
    if (size == 1) {
      header = 16;
      if (at + header > length) return false;
      size = data.getInt64(at + 8);
    } else if (size == 0) {
      size = length - at;
    }
    if (size < header) {
      // It takes padding written shorter than its own header as empty.
      if (type != 'free' || header != 8) return false;
      size = header;
    }
    searched += header;
    at += header;
    if (type == 'moov') {
      // The movie box is searched too, for whether the file is fragmented.
      limit = size > length - limit ? length : limit + size;
      continue;
    }
    if (type == 'trak' || type == 'mdia' || type == 'minf') continue;
    if (type == 'moof' || type == 'mvex') break;
    if (type == 'mdat') hasKnownBrand = true;
    if (type == 'stbl' && size > 1000000) break;
    final body = size - header;
    // A box that reaches past what is searched ends the search, the
    // file-type box included: one that long is never read for its brands.
    if (body >= limit - searched) break;
    searched += body;
    if (type == 'ftyp') {
      if (body < 8 || at + body > length) return false;
      for (var brand = at; brand + 4 <= at + body; brand += 4) {
        // The four bytes after the first brand are a version, not a brand.
        if (brand == at + 4) continue;
        final name = String.fromCharCodes(bytes, brand, brand + 4);
        if (name.startsWith('3gp') || _media3Brands.contains(name)) {
          hasKnownBrand = true;
          break;
        }
      }
      if (!hasKnownBrand) return false;
    }
    at += body;
    if (at > length) return false;
  }
  return hasKnownBrand;
}

bool _hasAscii(Uint8List bytes, int offset, String text) =>
    _hasBytes(bytes, offset, text.codeUnits);

bool _hasBytes(Uint8List bytes, int offset, List<int> wanted) {
  if (offset < 0 || offset + wanted.length > bytes.length) return false;
  for (var i = 0; i < wanted.length; i++) {
    if (bytes[offset + i] != wanted[i]) return false;
  }
  return true;
}
