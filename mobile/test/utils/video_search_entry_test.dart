// ABOUTME: Tests for videoSearchEntry: what a video is found by, and what of
// ABOUTME: its text is left out of the search.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/utils/local_search.dart';
import 'package:openvine/utils/video_search_entry.dart';

import '../helpers/test_pubkeys.dart';

VideoEvent _video({
  String? title,
  String content = '',
  List<String> hashtags = const [],
}) => VideoEvent(
  id: 'a' * 64,
  pubkey: syntheticTestPubkey,
  createdAt: 1484265004,
  timestamp: DateTime.fromMillisecondsSinceEpoch(1484265004 * 1000),
  content: content,
  title: title,
  hashtags: hashtags,
);

bool _finds(String query, VideoEvent video) => rankLocalSearch(
  videoSearchText(query),
  [videoSearchEntry(video)],
  nearMissesAsFallback: true,
).isNotEmpty;

void main() {
  group('videoSearchEntry', () {
    test('finds a video by its title, description and hashtags', () {
      final video = _video(
        title: 'Leather Chairs',
        content: 'Every office has one',
        hashtags: ['remake'],
      );
      expect(_finds('leather', video), isTrue);
      expect(_finds('office', video), isTrue);
      expect(_finds('#remake', video), isTrue);
      expect(_finds('pokemon', video), isFalse);
    });

    test('ranks a title match before a description match', () {
      final byTitle = _video(title: 'Disney pranks').copyWith(id: 'b' * 64);
      final byDescription = _video(title: 'Pranks', content: 'Disney');
      expect(
        rankLocalSearch('disney', [
          videoSearchEntry(byDescription),
          videoSearchEntry(byTitle),
        ]).map((video) => video.id),
        [byTitle.id, byDescription.id],
      );
    });

    test('ignores punctuation and apostrophes, typed or in the title', () {
      final video = _video(title: "What's the dog doing?!");
      expect(_finds('whats the dog doing', video), isTrue);
      expect(_finds('What’s the dog doing?', video), isTrue);
      expect(_finds('dog, doing', video), isTrue);
    });

    test('finds a joke spelled apart or together, whichever way it is '
        'typed', () {
      final apart = _video(title: 'Fre sh a voca do');
      expect(_finds('freshavocado', apart), isTrue);
      expect(_finds('fresh avocado', apart), isTrue);
      expect(_finds('freesh-a-voca-do', apart), isTrue);
      expect(_finds('fresh avocado', _video(title: 'Freshavocado')), isTrue);
    });

    test('leaves out the stats line of an imported Vine', () {
      final video = _video(
        title: 'Leather Chairs',
        content:
            'Leather Chairs\n\nOriginal stats: 7041087 loops - 93,145 likes'
            '\n\n#funny',
      );
      expect(_finds('loops', video), isFalse);
      expect(_finds('original stats', video), isFalse);
      expect(_finds('funny', video), isTrue);
    });

    test('leaves out the letters of a mention', () {
      final video = _video(title: 'Magic (W/ nostr:$syntheticTestNpub)');
      final letters = syntheticTestNpub.substring(10, 14);
      expect(_finds('magic', video), isTrue);
      expect(_finds(letters, video), isFalse);
    });

    test('is found by its description when it has no title', () {
      expect(
        videoSearchEntry(_video(content: 'Only a caption')).name,
        equals('Only a caption'),
      );
    });
  });
}
