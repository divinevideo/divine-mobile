// ABOUTME: Finds the fields of a serialized draft or clip that name a local
// ABOUTME: media file, so packing a draft and backing it up see the same set.

import 'package:openvine/utils/draft_audio_path_resolver.dart';

/// One field of a serialized draft or clip that names a local media file.
///
/// [index] is set for an entry of the `retainedSourcePaths` list and `null`
/// for a plain string field. [audio] marks a draft-local or processed sound,
/// whose path keeps its documents-relative subdirectory; any other file loads
/// from the documents directory by its basename. An [optional] file may be
/// missing without breaking what names it.
typedef LocalMediaField = ({
  String key,
  int? index,
  String value,
  bool audio,
  bool optional,
});

/// Fields whose file a draft or clip can do without.
const Set<String> optionalLocalMediaKeys = {
  'thumbnailPath',
  'ghostFramePath',
  'compositeThumbnailPath',
  'thumbnail',
  'customThumbnailPath',
};

const Set<String> _clipMediaKeys = {
  'file',
  'filePath',
  'forwardVideoPath',
  'reversedVideoPath',
  'chromaKeySourcePath',
  'rawSourcePath',
  'sourcePath',
  'boomerangSourcePath',
  'backgroundImage',
  'backgroundVideo',
  ...optionalLocalMediaKeys,
};

/// The fields of the single JSON [map] that name local media files, in the
/// map's order. Nested maps are not entered; walk the tree to reach them.
Iterable<LocalMediaField> localMediaFieldsOf(Map<dynamic, dynamic> map) sync* {
  final draftLocalAudio = isDraftLocalAudioJson(map);
  final audioEvent =
      draftLocalAudio ||
      playsProcessedCopyJson(map) ||
      (map['id'] is String &&
          map.containsKey('pubkey') &&
          map.containsKey('createdAt'));
  for (final entry in map.entries) {
    final key = entry.key;
    final value = entry.value;
    if (key == 'retainedSourcePaths' && value is List) {
      var index = 0;
      for (final item in value.cast<String>()) {
        yield (
          key: key as String,
          index: index++,
          value: item,
          audio: false,
          optional: false,
        );
      }
      continue;
    }
    if (key is! String || value is! String || value.isEmpty) continue;
    final audio = audioEvent && (key == 'url' || key == 'originalUrl');
    // A draft-local track only ever plays a file the draft carries.
    if (audio && !draftLocalAudio && _isSoundAddress(value)) continue;
    final localMedia =
        _clipMediaKeys.contains(key) ||
        key == 'path' ||
        (key == 'image' && map['type'] == 'image') ||
        ((key == 'video' || key == 'source') &&
            map['video'] is String &&
            map['source'] is String);
    if (audio || localMedia) {
      yield (
        key: key,
        index: null,
        value: value,
        audio: audio,
        optional: optionalLocalMediaKeys.contains(key),
      );
    }
  }
}

/// Whether [value] is a network or bundled sound's address, which names no
/// file on this device.
///
/// Only the hierarchical form counts: `http:/voice_over_recordings/a.m4a`
/// parses with a scheme but loads as a local path.
bool _isSoundAddress(String value) {
  final uri = Uri.tryParse(value);
  return uri != null &&
      uri.hasAuthority &&
      const {'http', 'https', 'asset'}.contains(uri.scheme);
}
