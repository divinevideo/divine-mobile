// ABOUTME: Preserves the sound attribution of clips retained in a recap.

import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Nip19;

final _nostrEventId = RegExp(r'^[0-9a-fA-F]{64}$');

/// Original credit lines and the referenced sound, without guessing a licence.
List<String> yearInReviewSoundCredits(VideoEvent video) => [
  for (final credit in video.soundCredits) credit.line,
  if (video.audioEventId case final id? when _nostrEventId.hasMatch(id))
    'nostr:${Nip19.encodeNoteId(id)}',
];
