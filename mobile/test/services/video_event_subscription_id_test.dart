import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/services/video_event_subscription_id.dart';

void main() {
  group(videoEventSubscriptionId, () {
    test('identical parameters should generate same subscription ID', () {
      final id1 = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.discovery,
        limit: 100,
      );

      final id2 = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.discovery,
        limit: 100,
      );

      expect(id1, equals(id2));
      expect(id1, startsWith('discovery_'));
    });

    test('different subscription types should generate different IDs', () {
      final discoveryId = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.discovery,
        limit: 100,
      );

      final homeFeedId = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.homeFeed,
        limit: 100,
      );

      expect(discoveryId, isNot(equals(homeFeedId)));
      expect(discoveryId, startsWith('discovery_'));
      expect(homeFeedId, startsWith('homeFeed_'));
    });

    test('different authors should generate different IDs', () {
      final id1 = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.homeFeed,
        authors: ['author1', 'author2'],
        limit: 100,
      );

      final id2 = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.homeFeed,
        authors: ['author3', 'author4'],
        limit: 100,
      );

      expect(id1, isNot(equals(id2)));
    });

    test('author order should not affect ID', () {
      final id1 = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.homeFeed,
        authors: ['author1', 'author2', 'author3'],
        limit: 100,
      );

      final id2 = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.homeFeed,
        authors: ['author3', 'author1', 'author2'],
        limit: 100,
      );

      expect(id1, equals(id2));
    });

    test('hashtag order should not affect ID', () {
      final id1 = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.hashtag,
        hashtags: ['funny', 'music', 'art'],
        limit: 100,
      );

      final id2 = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.hashtag,
        hashtags: ['art', 'funny', 'music'],
        limit: 100,
      );

      expect(id1, equals(id2));
    });

    test('different limits should generate different IDs', () {
      final id1 = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.discovery,
        limit: 50,
      );

      final id2 = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.discovery,
        limit: 100,
      );

      expect(id1, isNot(equals(id2)));
    });

    test('includeReposts flag should affect ID', () {
      final id1 = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.discovery,
        limit: 100,
        includeReposts: true,
      );

      final id2 = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.discovery,
        limit: 100,
      );

      expect(id1, isNot(equals(id2)));
    });

    test('time constraints should affect ID', () {
      final id1 = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.discovery,
        limit: 100,
        until: 1234567890,
      );

      final id2 = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.discovery,
        limit: 100,
        until: 1234567900,
      );

      expect(id1, isNot(equals(id2)));
    });

    test('complex subscription should generate consistent ID', () {
      final params = {
        'subscriptionType': SubscriptionType.homeFeed,
        'authors': ['author1', 'author2', 'author3', 'author4', 'author5'],
        'hashtags': ['funny', 'music'],
        'until': 1234567900,
        'limit': 100,
        'includeReposts': true,
      };

      // Generate ID multiple times with same parameters
      final id1 = videoEventSubscriptionId(
        subscriptionType: params['subscriptionType']! as SubscriptionType,
        authors: params['authors']! as List<String>,
        hashtags: params['hashtags']! as List<String>,
        until: params['until']! as int,
        limit: params['limit']! as int,
        includeReposts: params['includeReposts']! as bool,
      );

      final id2 = videoEventSubscriptionId(
        subscriptionType: params['subscriptionType']! as SubscriptionType,
        authors: params['authors']! as List<String>,
        hashtags: params['hashtags']! as List<String>,
        until: params['until']! as int,
        limit: params['limit']! as int,
        includeReposts: params['includeReposts']! as bool,
      );

      expect(id1, equals(id2));
      expect(id1, startsWith('homeFeed_'));
    });

    test('empty parameters should still generate valid ID', () {
      final id = videoEventSubscriptionId(
        subscriptionType: SubscriptionType.discovery,
      );

      expect(id, isNotEmpty);
      expect(id, startsWith('discovery_'));
      expect(id, matches(RegExp(r'^discovery_\d+$')));
    });
  });
}
