// ABOUTME: Verifies which hashtag relay requests count as still wanted.
// ABOUTME: Retries and the video filter are built from this record.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/hashtag_requests.dart';

void main() {
  group(HashtagRequests, () {
    const cats = {
      'hashtags': ['cats'],
    };
    const dogs = {
      'hashtags': ['dogs'],
    };

    test('covers every open hashtag, newest last', () {
      final requests = HashtagRequests()
        ..add('cats-id', cats)
        ..add('dogs-id', dogs);

      expect(requests.hashtags, ['cats', 'dogs']);
      expect(requests.unanswered, [cats, dogs]);
      expect(requests.newest, (id: 'dogs-id', params: dogs));
    });

    test('makes a hashtag the newest when it is requested again', () {
      final requests = HashtagRequests()
        ..add('cats-id', cats)
        ..add('dogs-id', dogs)
        ..add('cats-id', cats);

      expect(requests.newest, (id: 'cats-id', params: cats));
      expect(requests.unanswered, [dogs, cats]);
    });

    test('leaves an answered hashtag out until it breaks off', () {
      final requests = HashtagRequests()
        ..add('cats-id', cats)
        ..add('dogs-id', dogs)
        ..markAnswered('cats-id');
      expect(requests.unanswered, [dogs]);
      expect(requests.hashtags, ['cats', 'dogs']);

      requests.markUnanswered('cats-id');

      expect(requests.unanswered, [cats, dogs]);
    });

    test('needs a new answer when a hashtag is requested again', () {
      final requests = HashtagRequests()
        ..add('cats-id', cats)
        ..markAnswered('cats-id')
        ..add('cats-id', cats);

      expect(requests.unanswered, [cats]);
    });

    test('forgets every request for a hashtag, and only that one', () {
      final requests = HashtagRequests()
        ..add('cats-id', cats)
        ..add('dogs-id', dogs)
        ..add('older-cats-id', {...cats, 'until': 1787236269});

      expect(requests.removeHashtag('cats'), ['cats-id', 'older-cats-id']);
      expect(requests.newest, (id: 'dogs-id', params: dogs));

      expect(requests.removeHashtag('dogs'), ['dogs-id']);
      expect(requests.newest, isNull);
      expect(requests.hashtags, isEmpty);
      requests.markUnanswered('dogs-id');
      expect(requests.unanswered, isEmpty);
    });
  });
}
