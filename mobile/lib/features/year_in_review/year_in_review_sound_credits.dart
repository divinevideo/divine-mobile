// ABOUTME: Preserves the sound attribution of clips retained in a recap.

import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Nip19;

final _nostrEventId = RegExp(r'^[0-9a-fA-F]{64}$');

/// Whether a recap may keep [video]'s audio.
///
/// Original audio, credited sounds and Nostr sound events stay audible; a
/// Nostr reference is usually the creator's own extracted sound and travels
/// as a `nostr:` link. A reference the recap can neither credit nor link,
/// such as a legacy bundled sound, stays muted.
bool yearInReviewKeepsClipAudio(VideoEvent video) =>
    !video.hasAudioReference ||
    video.soundCredits.isNotEmpty ||
    _nostrEventId.hasMatch(video.audioEventId!);

/// Original credit lines and the referenced sound, without guessing a licence.
List<String> yearInReviewSoundCredits(VideoEvent video) => [
  for (final credit in video.soundCredits) credit.line,
  if (video.audioEventId case final id? when _nostrEventId.hasMatch(id))
    'nostr:${Nip19.encodeNoteId(id)}',
];
