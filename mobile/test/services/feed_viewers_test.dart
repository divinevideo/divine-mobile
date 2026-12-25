// ABOUTME: Verifies when the last open screen of a hashtag or profile is gone.
// ABOUTME: The relay request those screens share ends at that moment.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/feed_viewers.dart';

void main() {
  group(FeedViewers, () {
    late FeedViewers viewers;

    setUp(() => viewers = FeedViewers());

    test('tells when the last viewer of a feed is removed', () {
      final [first, second] = [Object(), Object()];
      viewers
        ..add('cats', first)
        ..add('cats', second);

      expect(viewers.remove('cats', first), isFalse);
      expect(viewers.remove('cats', second), isTrue);
    });

    test('counts a viewer that asks again only once', () {
      final viewer = Object();
      viewers
        ..add('cats', viewer)
        ..add('cats', viewer);

      expect(viewers.remove('cats', viewer), isTrue);
    });

    test('keeps feeds apart', () {
      final viewer = Object();
      viewers
        ..add('cats', viewer)
        ..add('dogs', viewer);

      expect(viewers.remove('cats', viewer), isTrue);
      expect(viewers.remove('dogs', viewer), isTrue);
    });

    test('is not the last one gone when it never showed the feed', () {
      final viewer = Object();
      viewers.add('cats', viewer);

      expect(viewers.remove('cats', Object()), isFalse);
      expect(viewers.remove('dogs', viewer), isFalse);
      expect(viewers.remove('cats', viewer), isTrue);
      expect(viewers.remove('cats', viewer), isFalse);
    });
  });
}
