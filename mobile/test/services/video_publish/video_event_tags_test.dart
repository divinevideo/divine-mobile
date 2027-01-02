// ABOUTME: Tests for the pure video-event tag builders: reply threading, text
// ABOUTME: tracks, metadata, creator credits, linked pages, series and version

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart'
    show
        ClipSourceCredit,
        VideoEvent,
        VideoStickerKind,
        VideoStickerRegion,
        videoLinkTagMarker,
        videoSeriesTagMarker;
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:openvine/models/video_reply_context.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_publish/video_event_tags.dart';
import 'package:poll_repository/poll_repository.dart' show PollKind;

import '../../helpers/test_pubkeys.dart';

const _self =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _other =
    '2222222222222222222222222222222222222222222222222222222222222222';
const _third =
    '3333333333333333333333333333333333333333333333333333333333333333';
const _rootEventId =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _commentId =
    'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

void main() {
  group('addVideoReplyTags', () {
    test('threads a top-level reply onto the root video', () {
      final tags = <List<String>>[];

      addVideoReplyTags(
        tags,
        const VideoReplyContext(
          rootEventId: _rootEventId,
          rootEventKind: 34236,
          rootAuthorPubkey: _other,
          rootAddressableId: '34236:$_other:vine-1',
        ),
        addReplyToFeed: false,
      );

      expect(
        tags,
        equals([
          ['E', _rootEventId, '', _other],
          ['K', '34236'],
          ['P', _other],
          ['A', '34236:$_other:vine-1', ''],
          ['e', _rootEventId, '', _other],
          ['k', '34236'],
          ['p', _other],
          ['a', '34236:$_other:vine-1', ''],
        ]),
      );
    });

    test('threads a nested reply onto the parent comment', () {
      final tags = <List<String>>[];

      addVideoReplyTags(
        tags,
        const VideoReplyContext(
          rootEventId: _rootEventId,
          rootEventKind: 34236,
          rootAuthorPubkey: _other,
          parentCommentId: _commentId,
          parentAuthorPubkey: _third,
        ),
        addReplyToFeed: true,
      );

      expect(
        tags,
        equals([
          ['E', _rootEventId, '', _other],
          ['K', '34236'],
          ['P', _other],
          ['e', _commentId, '', _third],
          ['k', EventKind.comment.toString()],
          ['p', _third],
          ['divine:reply_visibility', 'feed'],
        ]),
      );
    });

    test('credits nobody for a parent comment whose author is unknown', () {
      final tags = <List<String>>[];

      addVideoReplyTags(
        tags,
        const VideoReplyContext(
          rootEventId: _rootEventId,
          rootEventKind: 34236,
          rootAuthorPubkey: _other,
          parentCommentId: _commentId,
        ),
        addReplyToFeed: false,
      );

      expect(
        tags,
        equals([
          ['E', _rootEventId, '', _other],
          ['K', '34236'],
          ['P', _other],
          ['e', _commentId, ''],
          ['k', EventKind.comment.toString()],
        ]),
      );
    });
  });

  group('addTextTrackTags', () {
    test('emits one captions tag per ref', () {
      final tags = <List<String>>[];

      addTextTrackTags(
        tags,
        refs: ['https://blossom.example/a.vtt', '39307:$_self:subtitles:v'],
        lang: 'de',
      );

      expect(
        tags,
        equals([
          [
            'text-track',
            'https://blossom.example/a.vtt',
            'wss://relay.divine.video',
            'captions',
            'de',
          ],
          [
            'text-track',
            '39307:$_self:subtitles:v',
            'wss://relay.divine.video',
            'captions',
            'de',
          ],
        ]),
      );
    });
  });

  group('addVideoMetadataTags', () {
    test('emits every descriptive tag in publish order', () {
      final tags = <List<String>>[];
      final upload = PendingUpload.create(
        localVideoPath: '/tmp/video.mp4',
        nostrPubkey: _self,
        title: 'Plants',
        description: 'A plant video',
        hashtags: const ['garden', 'green'],
        videoDuration: const Duration(milliseconds: 6400),
      );

      addVideoMetadataTags(
        tags,
        upload: upload,
        publishedAt: DateTime.fromMillisecondsSinceEpoch(1700000000500),
        language: 'de',
        contentWarning: 'nudity, violence',
        expirationTimestamp: 1800000000,
      );

      expect(
        tags,
        equals([
          ['title', 'Plants'],
          ['summary', 'A plant video'],
          ['t', 'garden'],
          ['t', 'green'],
          ['L', 'ISO-639-1'],
          ['l', 'de', 'ISO-639-1'],
          ['content-warning', 'nudity'],
          ['L', 'content-warning'],
          ['l', 'nudity', 'content-warning'],
          ['l', 'violence', 'content-warning'],
          ['published_at', '1700000000'],
          ['duration', '6'],
          ['alt', 'Plants'],
          ['expiration', '1800000000'],
        ]),
      );
    });

    test('falls back to the description, then a generic alt text', () {
      final withDescription = <List<String>>[];
      addVideoMetadataTags(
        withDescription,
        upload: PendingUpload.create(
          localVideoPath: '/tmp/video.mp4',
          nostrPubkey: _self,
          description: 'Only a description',
        ),
        publishedAt: DateTime.fromMillisecondsSinceEpoch(0),
      );
      expect(
        withDescription,
        anyElement(equals(['alt', 'Only a description'])),
      );
      expect(withDescription.any((tag) => tag.first == 'title'), isFalse);

      final bare = <List<String>>[];
      addVideoMetadataTags(
        bare,
        upload: PendingUpload.create(
          localVideoPath: '/tmp/video.mp4',
          nostrPubkey: _self,
        ),
        publishedAt: DateTime.fromMillisecondsSinceEpoch(0),
      );
      expect(
        bare,
        equals([
          ['published_at', '0'],
          ['alt', 'Short video'],
        ]),
      );
    });

    test('publishes hashtags lowercased, deduplicated and within limits', () {
      final tags = <List<String>>[];
      final pastedList = 'VineHashtagsMasterList' * 10;
      addVideoMetadataTags(
        tags,
        upload: PendingUpload.create(
          localVideoPath: '/tmp/video.mp4',
          nostrPubkey: _self,
          hashtags: [
            'FunnyDivines',
            'funnydivines',
            pastedList,
            for (var i = 0; i < 12; i++) 'tag$i',
          ],
        ),
        publishedAt: DateTime.fromMillisecondsSinceEpoch(0),
      );

      final hashtags = [
        for (final tag in tags)
          if (tag.first == 't') tag[1],
      ];
      expect(hashtags, [
        'funnydivines',
        for (var i = 0; i < 9; i++) 'tag$i',
      ]);
    });
  });

  group('addVideoCreditTags', () {
    test('credits collaborators, mentions and the inspired-by creator', () {
      final tags = <List<String>>[];

      addVideoCreditTags(
        tags,
        selfPubkeyHex: _self,
        isReply: false,
        collaboratorPubkeys: const [_other],
        mentionedPubkeys: const [_other, _third],
        inspiredByAddressableId: '34236:$_third:vine-9',
        inspiredByRelayUrl: 'wss://relay.example',
      );

      expect(
        tags,
        equals([
          ['p', _other, 'wss://relay.divine.video', 'collaborator'],
          ['p', _third, 'wss://relay.divine.video', 'mention'],
          ['a', '34236:$_third:vine-9', 'wss://relay.example', 'mention'],
        ]),
      );
    });

    test(
      'adds a notifying p tag for an inspired-by creator not yet tagged',
      () {
        final tags = <List<String>>[];

        addVideoCreditTags(
          tags,
          selfPubkeyHex: _self,
          isReply: false,
          inspiredByAddressableId: '34236:$_other:vine-9',
        );

        expect(
          tags,
          equals([
            [
              'a',
              '34236:$_other:vine-9',
              'wss://relay.divine.video',
              'mention',
            ],
            ['p', _other, 'wss://relay.divine.video', 'inspired-by'],
          ]),
        );
      },
    );

    test('never credits the publishing account itself', () {
      final tags = <List<String>>[];

      addVideoCreditTags(
        tags,
        selfPubkeyHex: _self.toUpperCase(),
        isReply: false,
        inspiredByAddressableId: '34236:$_self:vine-9',
        clipSourceCredits: const [
          ClipSourceCredit(
            authorPubkey: _self,
            addressableId: '34236:$_self:c',
          ),
        ],
      );

      expect(tags, isEmpty);
    });

    test('a reply keeps the a tag but emits no new inspired-by p tags', () {
      final tags = <List<String>>[];

      addVideoCreditTags(
        tags,
        selfPubkeyHex: _self,
        isReply: true,
        inspiredByAddressableId: '34236:$_other:vine-9',
        clipSourceCredits: const [
          ClipSourceCredit(
            authorPubkey: _third,
            addressableId: '34236:$_third:c',
          ),
        ],
      );

      expect(tags.where((tag) => tag.first == 'a'), hasLength(2));
      expect(tags.any((tag) => tag.first == 'p'), isFalse);
    });
  });

  group('addAppVersionTag', () {
    test('names the app version', () {
      final tags = <List<String>>[];

      addAppVersionTag(tags, ' 1.0.45 ');

      expect(tags, [
        ['version', '1.0.45'],
      ]);
    });

    test('adds nothing when the version is unknown', () {
      final tags = <List<String>>[];

      addAppVersionTag(tags, ' ');

      expect(tags, isEmpty);
    });
  });

  group('addVideoStickerTags', () {
    test('adds a sticker tag for each tappable sticker', () {
      const region = VideoStickerRegion(
        kind: VideoStickerKind.hashtag,
        target: 'summer',
        centerX: 0.5,
        centerY: 0.5,
        width: 0.2,
        height: 0.1,
      );
      final tags = <List<String>>[];

      addVideoStickerTags(tags, [region]);

      expect(tags, equals([region.toTag()]));
    });
  });

  group('addVideoSeriesTag', () {
    final creator = testPubkeyFromSeed(1);
    final series = '30005:$creator:9c1d4e2a-series';

    test('adds the marked series address', () {
      final tags = <List<String>>[];

      addVideoSeriesTag(tags, series);

      expect(tags, [
        ['a', series, '', videoSeriesTagMarker],
      ]);
    });

    test('adds nothing for a video outside any series', () {
      final tags = <List<String>>[
        ['d', 'video-d-tag'],
      ];

      addVideoSeriesTag(tags, null);

      expect(tags, [
        ['d', 'video-d-tag'],
      ]);
    });

    test('is read back as the series the video is an episode of', () {
      final tags = <List<String>>[
        ['d', 'video-d-tag'],
        ['url', 'https://media.example/video.mp4'],
        // Another `a` tag on the same video, as Inspired By writes one.
        ['a', '34236:${testPubkeyFromSeed(2)}:other-video', '', 'mention'],
      ];
      addVideoSeriesTag(tags, series);

      final video = VideoEvent.fromNostrEvent(
        Event(creator, 34236, tags, 'Episode', createdAt: 1778120201),
      );

      expect(video.seriesCoordinate, series);
    });
  });

  group('videoStickerKindOf', () {
    test('shows each kind of poll with its own sticker', () {
      expect(videoStickerKindOf(PollKind.poll), VideoStickerKind.poll);
      expect(videoStickerKindOf(PollKind.quiz), VideoStickerKind.quiz);
      expect(videoStickerKindOf(PollKind.slider), VideoStickerKind.slider);
    });
  });

  group('addVideoLinkTags', () {
    test('marks each linked page once', () {
      final tags = <List<String>>[];

      addVideoLinkTags(tags, [
        'https://divine.video/',
        'https://divine.video/',
      ]);

      expect(
        tags,
        equals([
          ['r', 'https://divine.video/', videoLinkTagMarker],
        ]),
      );
    });

    test('is never picked as the video it is posted with', () {
      // An MP4 outranks an HLS stream, so an unmarked `r` tag to one would
      // replace the video's own address.
      const stream = 'https://media.divine.video/vine-1/video.m3u8';
      final tags = <List<String>>[
        ['d', 'vine-1'],
        ['url', stream],
      ];
      addVideoLinkTags(tags, ['https://example.com/clip.mp4']);

      final video = VideoEvent.fromNostrEvent(
        Event(_self, 34236, tags, 'A video', createdAt: 1778120201),
      );

      expect(video.videoUrl, equals(stream));
    });
  });
}
