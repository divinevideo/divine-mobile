import 'dart:convert';

import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

const _pubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

void main() {
  group('compact user video views', () {
    test('getVideosByAuthor omits view by default and sends view=compact when '
        'compact is true', () async {
      final seenUris = <Uri>[];
      final client = FunnelcakeApiClient(
        baseUrl: 'https://api.divine.video',
        httpClient: MockClient((request) async {
          seenUris.add(request.url);
          return http.Response(jsonEncode([]), 200);
        }),
      );

      await client.getVideosByAuthor(pubkey: _pubkey, limit: 25);
      await client.getVideosByAuthor(
        pubkey: _pubkey,
        limit: 25,
        compact: true,
      );

      expect(seenUris[0].queryParameters.containsKey('view'), isFalse);
      expect(seenUris[1].queryParameters['view'], equals('compact'));
    });

    test('getCollabVideos omits view by default and sends view=compact when '
        'compact is true', () async {
      final seenUris = <Uri>[];
      final client = FunnelcakeApiClient(
        baseUrl: 'https://api.divine.video',
        httpClient: MockClient((request) async {
          seenUris.add(request.url);
          return http.Response(jsonEncode([]), 200);
        }),
      );

      await client.getCollabVideos(pubkey: _pubkey, limit: 20);
      await client.getCollabVideos(
        pubkey: _pubkey,
        limit: 20,
        compact: true,
      );

      expect(seenUris[0].queryParameters.containsKey('view'), isFalse);
      expect(seenUris[1].queryParameters['view'], equals('compact'));
    });
  });

  group('getTopCreators', () {
    test('requests /api/users/top with clamped limit and platform', () async {
      late Uri seenUri;
      final client = FunnelcakeApiClient(
        baseUrl: 'https://api.divine.video',
        httpClient: MockClient((request) async {
          seenUri = request.url;
          return http.Response(
            jsonEncode([
              {
                'pubkey': _pubkey,
                'name': 'Classic Creator',
                'picture': 'https://media.divine.video/avatar.jpg',
                'total_loops': 8129352476,
                'video_count': 597,
                'platform': 'vine',
              },
              {
                'pubkey': '',
                'name': 'Missing Pubkey',
                'total_loops': 10,
                'video_count': 1,
              },
            ]),
            200,
          );
        }),
      );

      final creators = await client.getTopCreators(
        limit: 250,
        platform: 'vine',
      );

      expect(seenUri.path, equals('/api/users/top'));
      expect(seenUri.queryParameters['limit'], equals('100'));
      expect(seenUri.queryParameters['platform'], equals('vine'));
      expect(creators, hasLength(1));
      expect(creators.single.pubkey, equals(_pubkey));
      expect(creators.single.name, equals('Classic Creator'));
      expect(
        creators.single.picture,
        equals('https://media.divine.video/avatar.jpg'),
      );
      expect(creators.single.totalLoops, equals(8129352476));
      expect(creators.single.videoCount, equals(597));
      expect(creators.single.platform, equals('vine'));
    });

    test('throws FunnelcakeApiException on non-200 status', () async {
      final client = FunnelcakeApiClient(
        baseUrl: 'https://api.divine.video',
        httpClient: MockClient((_) async => http.Response('error', 503)),
      );

      await expectLater(
        () => client.getTopCreators(platform: 'vine'),
        throwsA(isA<FunnelcakeApiException>()),
      );
    });
  });
}
