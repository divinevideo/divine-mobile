// ABOUTME: Verifies which hashtag and profile relay requests are still wanted.
// ABOUTME: Retries and the video filter are built from this record.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/open_feed_requests.dart';

import '../helpers/test_pubkeys.dart';

void main() {
  group(OpenFeedRequests, () {
    const cats = {
      'hashtags': ['cats'],
    };
    const dogs = {
      'hashtags': ['dogs'],
    };

    test('covers every open hashtag, newest last', () {
      final requests = OpenFeedRequests()
        ..add('cats-id', cats)
        ..add('dogs-id', dogs);

      expect(requests.hashtags, ['cats', 'dogs']);
      expect(requests.unanswered, [cats, dogs]);
      expect(requests.newest, (id: 'dogs-id', params: dogs));
    });

    test('makes a hashtag the newest when it is requested again', () {
      final requests = OpenFeedRequests()
        ..add('cats-id', cats)
        ..add('dogs-id', dogs)
        ..add('cats-id', cats);

      expect(requests.newest, (id: 'cats-id', params: cats));
      expect(requests.unanswered, [dogs, cats]);
    });

    test('leaves an answered hashtag out until it breaks off', () {
      final requests = OpenFeedRequests()
        ..add('cats-id', cats)
        ..add('dogs-id', dogs)
        ..markAnswered('cats-id');
      expect(requests.unanswered, [dogs]);
      expect(requests.hashtags, ['cats', 'dogs']);

      requests.markUnanswered('cats-id');

      expect(requests.unanswered, [cats, dogs]);
    });

    test('keeps the answer of a hashtag that is opened again', () {
      final requests = OpenFeedRequests()
        ..add('cats-id', cats)
        ..markAnswered('cats-id')
        ..add('cats-id', cats);

      expect(requests.unanswered, isEmpty);
    });

    test('forgets every request for a hashtag, and only that one', () {
      final requests = OpenFeedRequests()
        ..add('cats-id', cats)
        ..add('dogs-id', dogs)
        ..add('older-cats-id', {...cats, 'until': 1787236269});

      expect(requests.remove('cats'), ['cats-id', 'older-cats-id']);
      expect(requests.newest, (id: 'dogs-id', params: dogs));

      expect(requests.remove('dogs'), ['dogs-id']);
      expect(requests.newest, isNull);
      expect(requests.hashtags, isEmpty);
      requests.markUnanswered('dogs-id');
      expect(requests.unanswered, isEmpty);
    });

    test('keeps an answered profile until it is removed', () {
      final [alice, bob] = [testPubkeyFromSeed(1), testPubkeyFromSeed(2)];
      final aliceParams = {
        'authors': [alice],
      };
      final bobParams = {
        'authors': [bob],
      };
      final requests = OpenFeedRequests()
        ..add('alice-id', aliceParams)
        ..add('bob-id', bobParams)
        ..markAnswered('alice-id');
      expect(requests.wanted, [aliceParams, bobParams]);
      expect(requests.unanswered, [bobParams]);
      expect(requests.hashtags, isEmpty);

      expect(requests.remove(alice), ['alice-id']);

      expect(requests.wanted, [bobParams]);
    });
  });
}
