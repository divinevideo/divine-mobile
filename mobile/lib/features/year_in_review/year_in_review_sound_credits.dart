// ABOUTME: Preserves the sound attribution of clips retained in a recap.

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Nip19;
import 'package:openvine/services/sound_library_service.dart';

final _nostrEventId = RegExp(r'^[0-9a-fA-F]{64}$');
const _bundledPrefix = '${AudioEvent.bundledMarker}_';

/// Original credit lines and the referenced sound, without guessing a licence.
List<String> yearInReviewSoundCredits(VideoEvent video) => [
  for (final credit in video.soundCredits) credit.line,
  if (video.audioEventId case final id? when _nostrEventId.hasMatch(id))
    'nostr:${Nip19.encodeNoteId(id)}',
];

/// The exact legacy event reference, normalized for metadata lookup.
String? yearInReviewSoundEventId(VideoEvent video) {
  final id = video.audioEventId;
  return id != null && _nostrEventId.hasMatch(id) ? id.toLowerCase() : null;
}

/// Whether the sound [video] names is neither an event nor an app sound, so
/// nothing can say where it came from.
bool yearInReviewHasUnknownSound(VideoEvent video) =>
    video.audioEventId != null &&
    yearInReviewSoundEventId(video) == null &&
    yearInReviewBundledSoundId(video) == null;

/// The manifest id of the app sound a legacy `bundled_` reference names.
String? yearInReviewBundledSoundId(VideoEvent video) {
  final id = video.audioEventId;
  if (id == null || !id.startsWith(_bundledPrefix)) return null;
  return id.substring(_bundledPrefix.length);
}

/// [credits] plus the line the publisher writes for [sound], when its licence
/// asks for one and the post does not already carry it.
List<String> withBundledSoundCredit(List<String> credits, VineSound sound) {
  final line = soundCreditLine(AudioEvent.fromBundledSound(sound));
  if (line == null || credits.contains(line)) return credits;
  return [...credits, line];
}

/// The sounds shipped in the app's manifest, by id. Device-local custom
/// sounds are not included.
///
/// Throws when the manifest cannot be read or parsed, so a caller can tell a
/// failed lookup from a sound that needs no credit.
Future<Map<String, VineSound>> loadYearInReviewManifestSounds([
  AssetBundle? bundle,
]) async {
  final json = await (bundle ?? rootBundle).loadString(
    SoundLibraryService.manifestPath,
  );
  return {
    for (final sound in SoundLibraryService.parseManifest(json))
      sound.id: sound,
  };
}
