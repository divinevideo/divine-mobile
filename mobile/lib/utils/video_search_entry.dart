// ABOUTME: The text a video is found by when a list of videos is searched on
// ABOUTME: the device: its title first, then its caption and hashtags.

import 'package:models/models.dart';
import 'package:openvine/utils/local_search.dart';

/// The line the Vine archive import appends to a caption. Its numbers and the
/// words "loops" and "likes" would match on every imported Vine.
final _archiveStatsLine = RegExp('^Original stats:.*', multiLine: true);

/// A Nostr reference, such as the one a mention leaves in a title. Its letters
/// are random, so short words would be found inside it.
final _nostrReference = RegExp(
  '(?:nostr:)?(?:npub|nprofile|note|nevent|naddr)1[0-9a-z]+',
  caseSensitive: false,
);

final _apostrophes = RegExp("['’‘ʼ`´]");
final _punctuation = RegExp(r'\p{P}+', unicode: true);
final _whitespace = RegExp(r'\s+');

/// [text] as a video search compares it: without apostrophes, and with other
/// punctuation as spaces, so "whats up" finds "What's up?!" and
/// "freesh-a-voca-do" is read as its syllables.
String videoSearchText(String text) =>
    text.replaceAll(_apostrophes, '').replaceAll(_punctuation, ' ');

/// The entry a search finds [video] by.
LocalSearchEntry<VideoEvent> videoSearchEntry(VideoEvent video) {
  final caption = _searchable(video.displayContent);
  final title = _searchable(video.displayTitle ?? '');
  final name = title.trim().isEmpty ? caption : title;
  return LocalSearchEntry(
    item: video,
    name: name,
    keywords: [
      caption,
      videoSearchText(video.hashtags.join(' ')),
      // The name in one word: titles spell a joke apart ("Fre sh a voca do")
      // that people type together, and the other way around.
      name.replaceAll(_whitespace, ''),
    ],
  );
}

String _searchable(String text) => videoSearchText(
  text.replaceAll(_archiveStatsLine, ' ').replaceAll(_nostrReference, ' '),
);
