// ABOUTME: Keeps failed source API reads in the recap's retryable load flow.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/features/year_in_review/year_in_review_cubit.dart';
import 'package:openvine/features/year_in_review/year_in_review_repository.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/test_pubkeys.dart';
import '../../helpers/year_in_review_takedowns.dart';

class _Api extends Mock implements FunnelcakeApiClient {}

class _Nostr extends Mock implements NostrClient {}

void main() {
  group('recap source API failures', () {
    late _Api api;
    late _Nostr nostr;
    late YearInReviewCubit cubit;
    const id =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

    setUp(() {
      api = _Api();
      nostr = _Nostr();
      when(() => api.isAvailable).thenReturn(true);
      final videos = VideosRepository(
        nostrClient: nostr,
        funnelcakeApiClient: api,
      );
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'period_start': '2026-01-01T00:00:00Z',
            'period_end': '2026-12-06T00:00:00Z',
            'posts': 12,
            'unique_viewers': 40,
            'comments': 28,
            'likes': 56,
            'video_ids': [id],
          }),
          200,
        ),
      );
      addTearDown(client.close);
      cubit = YearInReviewCubit(
        soundTakedowns: noSoundTakedowns(),
        owner: syntheticTestPubkey,
        repository: YearInReviewRepository(
          baseUri: Uri.parse('https://api.example.com'),
          client: client,
          authorize: (_, _) async => 'Nostr synthetic',
          loadVideos: (ids) => videos.getVideosForList(ids, apiOnly: true),
        ),
        render: (_) async => throw StateError('unexpected render'),
        cancelRender: () async {},
        publish: (_, _, _, _, _) async =>
            throw StateError('unexpected publish'),
        loadManifestSounds: () async => throw StateError('unexpected manifest'),
      );
      addTearDown(cubit.close);
    });

    test(
      'a bulk outage fails loading and a later successful retry loads',
      () async {
        when(() => api.getVideosByIds(any())).thenThrow(Exception('offline'));

        await cubit.load();

        expect(cubit.state.failure, YearInReviewFailure.load);
        expect(cubit.state.recap, isNull);
        expect(cubit.state.operation, YearInReviewOperation.idle);
        verifyZeroInteractions(nostr);

        // An empty successful answer can mean all ranked videos were omitted.
        when(() => api.getVideosByIds(any())).thenAnswer((_) async => []);
        await cubit.load();

        expect(cubit.state.failure, isNull);
        expect(cubit.state.recap?.posts, 12);
        expect(cubit.state.recap?.videos, isEmpty);
        verifyZeroInteractions(nostr);
      },
    );

    test('an unavailable bulk client fails loading', () async {
      when(() => api.isAvailable).thenReturn(false);

      await cubit.load();

      expect(cubit.state.failure, YearInReviewFailure.load);
      expect(cubit.state.recap, isNull);
      verifyZeroInteractions(nostr);
    });
  });
}
