// ABOUTME: Preserves the sound attribution of clips retained in a recap.

import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Nip19;

/// Whether a recap may keep [video]'s audio: its own original sound, or a
/// referenced sound whose canonical credit lines travel with it.
///
/// A reference without credit lines (a legacy bundled sound, or a Nostr sound
/// event posted before credits existed) stays muted, since the recap cannot
/// name its creator or licence.
bool yearInReviewKeepsClipAudio(VideoEvent video) =>
    !video.hasAudioReference || video.soundCredits.isNotEmpty;

/// Original credit lines and the referenced sound, without guessing a licence.
List<String> yearInReviewSoundCredits(VideoEvent video) => [
  for (final credit in video.soundCredits) credit.line,
  if (video.audioEventId case final id?
      when RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(id))
    'nostr:${Nip19.encodeNoteId(id)}',
];
