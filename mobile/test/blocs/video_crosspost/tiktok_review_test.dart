// ABOUTME: Validates fresh per-post controls and consent before manual sharing.
// ABOUTME: Exercises device-local draft isolation with synthetic accounts.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_crosspost/tiktok_review_cubit.dart';
import 'package:openvine/models/tiktok_review.dart';
import 'package:openvine/repositories/crossposting_repository.dart';
import 'package:openvine/services/crossposting_api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Repository extends Mock implements CrosspostingRepository {}

void main() {
  group(TikTokReview, () {
    const id =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const connection = CrosspostingConnection(
      id: 'one',
      platform: CrosspostingPlatform.tiktok,
      status: CrosspostingConnectionStatus.connected,
    );
    const account = {
      'connectionId': 'one',
      'creatorInfo': {
        'creator_username': 'creator',
        'creator_nickname': 'Creator',
        'privacy_level_options': ['SELF_ONLY', 'PUBLIC_TO_EVERYONE'],
        'max_video_post_duration_sec': 60,
        'duet_disabled': true,
        'stitch_disabled': false,
        'comment_disabled': false,
      },
    };
    const source = {
      'caption': 'original',
      'durationSeconds': 6,
      'mediaUrl': 'https://media.divine.video/test.mp4',
    };
    final review = TikTokReview.parse(id, 'one', account, source);

    test('rejects a stale account, invalid preview or excess duration', () {
      expect(
        () => TikTokReview.parse(id, 'two', account, source),
        throwsFormatException,
      );
      expect(
        () => TikTokReview.parse(id, 'one', {
          ...account,
          'creatorInfo': {
            ...review.creator,
            'privacy_level_options': ['SELF_ONLY', 'SELF_ONLY'],
          },
        }, source),
        throwsFormatException,
      );
      for (final change in [
        {'durationSeconds': 61},
        {'durationSeconds': 0},
        {'mediaUrl': 'http://invalid'},
      ]) {
        expect(
          () => TikTokReview.parse(id, 'one', account, {...source, ...change}),
          throwsFormatException,
        );
      }
    });
    test('requires current visibility and consent and enforces interactions and disclosures', () {
      const privacy = 'SELF_ONLY';
      expect(review.confirm(text: '', visibility: null, agreed: true), isNull);
      expect(
        review.confirm(text: '', visibility: privacy, agreed: false),
        isNull,
      );
      expect(
        review.confirm(
          text: '',
          visibility: 'FOLLOWER_OF_CREATOR',
          agreed: true,
        ),
        isNull,
      );
      expect(
        review.confirm(text: '', visibility: privacy, agreed: true, duet: true),
        isNull,
      );
      expect(
        review.confirm(
          text: '',
          visibility: privacy,
          agreed: true,
          commercial: true,
        ),
        isNull,
      );
      expect(
        review.confirm(
          text: '',
          visibility: privacy,
          agreed: true,
          commercial: true,
          otherBrand: true,
        ),
        isNull,
      );
      expect(
        review.confirm(text: 'x' * 2201, visibility: privacy, agreed: true),
        isNull,
      );
      final result = review.confirm(
        text: '  edited  ',
        visibility: 'PUBLIC_TO_EVERYONE',
        agreed: true,
        commercial: true,
        otherBrand: true,
      );
      expect(result!.options['confirmedCaption'], '  edited  ');
      expect(result.options['brandedContentConfirmed'], isTrue);
      expect(result.options['creatorInfo'], account['creatorInfo']);
    });
    test('saves text alone for one owner, handles blank edits and discards without submitting', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = _Repository();
      when(() => repo.reviewTikTok(id, 'one')).thenAnswer((_) async => review);
      Future<TikTokReviewCubit> open(String owner) async {
        final cubit = TikTokReviewCubit(repo, id, connection, owner);
        addTearDown(cubit.close);
        await cubit.load();
        return cubit;
      }

      final first = await open('a' * 64);
      expect(await first.save(''), isTrue);
      expect((await open('b' * 64)).state.draft, isNull);
      final reopened = await open('a' * 64);
      expect(reopened.state.draft, '');
      expect(await reopened.save(null), isTrue);
      expect((await open('a' * 64)).state.draft, isNull);
      verify(() => repo.reviewTikTok(id, 'one')).called(4);
      verifyNoMoreInteractions(repo);
    });
  });
}
