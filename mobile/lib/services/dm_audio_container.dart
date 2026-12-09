// ABOUTME: Recognizes the container a voice message's audio is really in from
// ABOUTME: its bytes: the sender's label is only a hint.

import 'dart:typed_data';

/// The audio containers a voice message is played from.
///
/// Other apps label their files loosely (one calls AAC `audio/mp3`), so the
/// label is never trusted: [detect] reads the file's own bytes, and a file it
/// does not recognize is never handed to a decoder.
enum DmAudioContainer {
  /// AAC in an MP4 file that carries no video track.
  mp4Aac('m4a'),

  /// Opus in WebM, as Chrome and Firefox record it, with no video track.
  webmOpus('webm'),

  /// Opus in Ogg.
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

/// How far into a WebM file its track list is looked for when the file has no
/// audio cluster to mark where the header ends.
const int _webmHeaderLimit = 64 * 1024;

const List<int> _ebmlMagic = [0x1A, 0x45, 0xDF, 0xA3];
const List<int> _webmClusterId = [0x1F, 0x43, 0xB6, 0x75];

bool _isWav(Uint8List bytes) =>
    _hasAscii(bytes, 0, 'RIFF') && _hasAscii(bytes, 8, 'WAVE');

/// An Ogg file opens with a page whose 27-byte header and segment table are
/// followed by the codec's own header packet.
bool _isOggOpus(Uint8List bytes) {
  if (bytes.length < 27 || !_hasAscii(bytes, 0, 'OggS')) return false;
  final segments = bytes[26];
  return _hasAscii(bytes, 27 + segments, 'OpusHead');
}

/// A WebM file's header names its doc type and, before any audio, its
/// tracks' codecs.
bool _isWebmOpus(Uint8List bytes) {
  if (!_hasBytes(bytes, 0, _ebmlMagic)) return false;
  if (_indexOfAscii(bytes, 'webm', end: 64) < 0) return false;
  final firstCluster = _indexOfBytes(
    bytes,
    _webmClusterId,
    end: _webmHeaderLimit,
  );
  final headerEnd = firstCluster < 0 ? _webmHeaderLimit : firstCluster;
  if (_indexOfAscii(bytes, 'A_OPUS', end: headerEnd) < 0) return false;
  return !_namesVideoCodec(bytes, headerEnd);
}

/// Whether a Matroska video codec id (`V_VP9`, `V_AV1`, ...) appears before
/// [end].
bool _namesVideoCodec(Uint8List bytes, int end) {
  final limit = end < bytes.length ? end : bytes.length;
  for (var i = 0; i + 2 < limit; i++) {
    if (bytes[i] != 0x56 || bytes[i + 1] != 0x5F) continue;
    final next = bytes[i + 2];
    if (next >= 0x41 && next <= 0x5A) return true;
  }
  return false;
}

/// An MP4 file whose movie box holds an AAC sample entry (`mp4a`) and no
/// video handler (`vide`).
bool _isMp4Aac(Uint8List bytes) {
  if (!_hasAscii(bytes, 4, 'ftyp')) return false;
  final movie = _topLevelBox(bytes, 'moov');
  if (movie == null) return false;
  final (start, end) = movie;
  return _indexOfAscii(bytes, 'mp4a', start: start, end: end) >= 0 &&
      _indexOfAscii(bytes, 'vide', start: start, end: end) < 0;
}

/// The content range of the first top-level MP4 box of [type], or null when
/// there is none or a box runs past the end of the file.
(int start, int end)? _topLevelBox(Uint8List bytes, String type) {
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
    if (size < header || offset + size > bytes.length) return null;
    if (_hasAscii(bytes, offset + 4, type)) {
      return (offset + header, offset + size);
    }
    offset += size;
  }
  return null;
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
