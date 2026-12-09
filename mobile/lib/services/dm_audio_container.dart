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

  /// A RIFF WAVE file.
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

/// A RIFF WAVE file with a format chunk no longer than a format is and an
/// audio data chunk after it. A chunk on the way that claims to reach past
/// the file leaves no data chunk to find.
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
      if (size < 16 || size > _wavFormatLimit) return false;
      hasFormat = true;
    }
    // A chunk of odd length is followed by a byte of padding.
    at += 8 + size + size % 2;
  }
  return false;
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

/// An MP4 file that Android's player reads as one, whose movie box holds an
/// AAC sample entry (`mp4a`) and no video handler (`vide`), and is the
/// movie box that player would read.
bool _isMp4Aac(Uint8List bytes) => _mp4AacMetadata(bytes) != null;

/// Where the metadata boxes of the AAC-in-MP4 file [bytes] are named, or
/// null when [bytes] are not such a file.
List<int>? _mp4AacMetadata(Uint8List bytes) {
  if (!_hasAscii(bytes, 4, 'ftyp') || !_isReadAsMp4ByMedia3(bytes)) {
    return null;
  }
  final movie = _topLevelBox(bytes, 'moov', refusing: _steppedIntoAnywhere);
  if (movie == null) return null;
  final (start, end) = movie;
  if (_indexOfAscii(bytes, 'mp4a', start: start, end: end) < 0 ||
      _indexOfAscii(bytes, 'vide', start: start, end: end) >= 0) {
    return null;
  }
  final metadata = <int>[];
  return _boxesFit(bytes, start, end, metadata) ? metadata : null;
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

/// Boxes media3's MP4 readers step into wherever they meet one, at the top
/// of a file too. A movie box inside one of these, ahead of the real one,
/// is the movie box they play.
const Set<String> _steppedIntoAnywhere = {
  'trak', 'mdia', 'minf', 'stbl', 'edts', 'meta', 'axte', 'moof', 'traf',
  'mvex', //
};

/// Boxes of a movie whose own boxes a player reads for the audio.
const Set<String> _movieContainers = {
  'trak', 'mdia', 'minf', 'stbl', 'edts', 'dinf', 'mvex', //
};

/// Boxes of a movie that describe it and are not needed to play it.
const Set<String> _movieMetadata = {'udta', 'meta'};

/// Whether the boxes between [start] and [end] fill that stretch exactly,
/// each at least as long as its own header, and so do the boxes inside each
/// of the [_movieContainers] among them: no box claims more than the box it
/// is in holds. Adds where each of the [_movieMetadata] among them is named
/// to [metadata].
bool _boxesFit(Uint8List bytes, int start, int end, List<int> metadata) {
  final data = ByteData.sublistView(bytes);
  var at = start;
  while (at < end) {
    if (end - at < 8) return false;
    final size = data.getUint32(at);
    if (size < 8 || size > end - at) return false;
    final type = String.fromCharCodes(bytes, at + 4, at + 8);
    if (_movieMetadata.contains(type)) {
      metadata.add(at + 4);
    } else if (_movieContainers.contains(type) &&
        !_boxesFit(bytes, at + 8, at + size, metadata)) {
      return false;
    }
    at += size;
  }
  return true;
}

/// The content range of the first top-level MP4 box of [type], or null when
/// there is none, a box runs past the end of the file, or a box of one of
/// the types in [refusing] comes before it.
(int start, int end)? _topLevelBox(
  Uint8List bytes,
  String type, {
  Set<String> refusing = const {},
}) {
  final data = ByteData.sublistView(bytes);
  var offset = 0;
  while (offset + 8 <= bytes.length) {
    var size = data.getUint32(offset);
    var header = 8;
    if (size == 1) {
      if (offset + 16 > bytes.length) return null;
      size = data.getUint64(offset + 8);
      header = 16;
    } else if (size == 0) {
      size = bytes.length - offset;
    }
    // Compared this way round: a 64-bit size can be large enough that adding
    // it to the offset wraps.
    if (size < header || size > bytes.length - offset) return null;
    if (_hasAscii(bytes, offset + 4, type)) {
      return (offset + header, offset + size);
    }
    if (refusing.contains(
      String.fromCharCodes(bytes, offset + 4, offset + 8),
    )) {
      return null;
    }
    offset += size;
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

int _indexOfAscii(
  Uint8List bytes,
  String text, {
  required int end,
  int start = 0,
}) => _indexOfBytes(bytes, text.codeUnits, start: start, end: end);

/// Where [wanted] first starts between [start] and [end], or -1.
int _indexOfBytes(
  Uint8List bytes,
  List<int> wanted, {
  required int end,
  int start = 0,
}) {
  final limit = (end < bytes.length ? end : bytes.length) - wanted.length;
  for (var i = start; i <= limit; i++) {
    if (_hasBytes(bytes, i, wanted)) return i;
  }
  return -1;
}
