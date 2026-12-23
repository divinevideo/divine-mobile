// ABOUTME: Unit tests for the profile/author cross-source merge policy (#3384).

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:videos_repository/videos_repository.dart';

VideoEvent _video({
  required String id,
  String pubkey = 'author',
  int createdAt = 0,
  int? eventCreatedAt,
  DateTime? timestamp,
  String content = '',
  String? title,
  String? videoUrl,
  String? publishedAt,
  String? vineId,
  String? addressableDTag,
  Map<String, String> rawTags = const {},
  List<String> hashtags = const [],
  List<String> collaboratorPubkeys = const [],
  List<List<String>> nostrEventTags = const [],
  String? textTrackRef,
  String? textTrackLang,
  List<String> textTrackRefs = const [],
  String? textTrackContent,
  List<String> contentWarningLabels = const [],
  int? originalLikes,
  int? originalComments,
  int? originalReposts,
  int? originalLoops,
  int? liveLoops,
  int? nostrLikeCount,
  int? nostrCommentCount,
  int? nostrRepostCount,
  String? seriesCoordinate,
  ProofVerificationSummary? proofSummary,
  bool isVerifiedArchive = false,
  bool isArchiveVerificationUnknown = false,
  bool archiveAudioReuseEnabled = false,
}) {
  return VideoEvent(
    id: id,
    pubkey: pubkey,
    createdAt: createdAt,
    eventCreatedAt: eventCreatedAt,
    content: content,
    timestamp:
        timestamp ?? DateTime.fromMillisecondsSinceEpoch(createdAt * 1000),
    title: title,
    videoUrl: videoUrl,
    publishedAt: publishedAt,
    vineId: vineId,
    addressableDTag: addressableDTag,
    rawTags: rawTags,
    hashtags: hashtags,
    collaboratorPubkeys: collaboratorPubkeys,
    nostrEventTags: nostrEventTags,
    textTrackRef: textTrackRef,
    textTrackLang: textTrackLang,
    textTrackRefs: textTrackRefs,
    textTrackContent: textTrackContent,
    contentWarningLabels: contentWarningLabels,
    originalLikes: originalLikes,
    originalComments: originalComments,
    originalReposts: originalReposts,
    originalLoops: originalLoops,
    liveLoops: liveLoops,
    nostrLikeCount: nostrLikeCount,
    nostrCommentCount: nostrCommentCount,
    nostrRepostCount: nostrRepostCount,
    seriesCoordinate: seriesCoordinate,
    proofSummary: proofSummary,
    isVerifiedArchive: isVerifiedArchive,
    isArchiveVerificationUnknown: isArchiveVerificationUnknown,
    archiveAudioReuseEnabled: archiveAudioReuseEnabled,
  );
}

/// [video] as the feed's snapshot restores it.
VideoEvent _snapshotOf(VideoEvent video) => VideoEvent.fromJson(
  jsonDecode(jsonEncode(video.toJson())) as Map<String, dynamic>,
);

void main() {
  group('canonicalProfileFeedVideoKey', () {
    test('keys on pubkey:stableId, lowercased', () {
      expect(
        canonicalProfileFeedVideoKey(_video(id: 'ABC', pubkey: 'PUB')),
        equals('pub:abc'),
      );
    });

    test('uses vineId as stableId when present', () {
      expect(
        canonicalProfileFeedVideoKey(
          _video(id: 'evt', pubkey: 'pub', vineId: 'vine9'),
        ),
        equals('pub:vine9'),
      );
    });
  });

  group('mergeProfileFeedVideos', () {
    test('takes the max of every engagement counter (#3384)', () {
      final merged = mergeProfileFeedVideos(
        _video(
          id: 'v',
          createdAt: 1000,
          originalLikes: 5,
          originalComments: 9,
          originalReposts: 1,
          originalLoops: 100,
          liveLoops: 40,
          nostrLikeCount: 2,
          nostrCommentCount: 3,
          nostrRepostCount: 6,
        ),
        _video(
          id: 'v',
          createdAt: 2000,
          originalLikes: 10,
          originalComments: 3,
          originalReposts: 4,
          originalLoops: 50,
          liveLoops: 30,
          nostrLikeCount: 0,
          nostrCommentCount: 5,
          nostrRepostCount: 1,
        ),
      );

      expect(merged.originalLikes, equals(10));
      expect(merged.originalComments, equals(9));
      expect(merged.originalReposts, equals(4));
      expect(merged.originalLoops, equals(100));
      expect(merged.liveLoops, equals(40));
      expect(merged.nostrLikeCount, equals(2));
      expect(merged.nostrCommentCount, equals(5));
      expect(merged.nostrRepostCount, equals(6));
    });

    test(
      'raw tags are primary-wins except maxed view counts',
      () {
        final merged = mergeProfileFeedVideos(
          _video(
            id: 'v',
            createdAt: 1000,
            rawTags: {
              'title': 'old',
              'views': '100',
              'unique_viewers': '80',
              'only_old': 'x',
            },
          ),
          _video(
            id: 'v',
            createdAt: 2000, // newer => primary
            rawTags: {
              'title': 'new',
              'views': '50',
              'unique_viewers': '5',
              'only_new': 'y',
            },
          ),
        );

        expect(merged.rawTags['title'], equals('new')); // primary wins
        expect(merged.rawTags['views'], equals('100')); // max wins
        expect(merged.rawTags['unique_viewers'], equals('80'));
        expect(merged.rawTags['only_old'], equals('x')); // secondary-only kept
        expect(merged.rawTags['only_new'], equals('y'));
      },
    );

    test('newer createdAt selects the primary metadata copy', () {
      final merged = mergeProfileFeedVideos(
        _video(id: 'v', createdAt: 1000, title: 'old', publishedAt: '1000'),
        _video(id: 'v', createdAt: 2000, title: 'new', publishedAt: '2000'),
      );

      expect(merged.title, equals('new'));
    });

    test('a later edit wins although both copies share published_at', () {
      // An edit re-emits the original published_at, so createdAt ties and
      // only the signed created_at tells the revisions apart. The original
      // carries the lower id, so an id tie-break would keep it.
      final original = _video(
        id: 'aaa',
        createdAt: 1000,
        eventCreatedAt: 1000,
        publishedAt: '1000',
        content: 'old caption',
      );
      final edited = _video(
        id: 'bbb',
        createdAt: 1000,
        eventCreatedAt: 2000,
        publishedAt: '1000',
        content: 'new caption',
      );

      expect(mergeProfileFeedVideos(original, edited).content, 'new caption');
      expect(mergeProfileFeedVideos(edited, original).content, 'new caption');
    });

    test("keeps the backend's answer about the proof next to a relay copy", () {
      const rejected = ProofVerificationSummary(status: 'invalid', version: 1);
      final fromRelay = _video(id: 'same', vineId: 'd');
      final fromApi = _video(id: 'same', vineId: 'd', proofSummary: rejected);

      expect(
        mergeProfileFeedVideos(fromRelay, fromApi).proofSummary,
        equals(rejected),
      );
      expect(
        mergeProfileFeedVideos(fromApi, fromRelay).proofSummary,
        equals(rejected),
      );
    });

    test('takes the later answer about the same proof', () {
      final stored = _video(
        id: 'same',
        vineId: 'd',
        proofSummary: ProofVerificationSummary(
          status: 'present',
          version: 1,
          checkedAt: DateTime.utc(2026, 12, 20),
        ),
      );
      final fetched = _video(
        id: 'same',
        vineId: 'd',
        proofSummary: ProofVerificationSummary(
          status: 'invalid',
          version: 1,
          checkedAt: DateTime.utc(2026, 12, 21),
        ),
      );

      expect(
        mergeProfileFeedVideos(stored, fetched).proofSummary?.status,
        equals('invalid'),
      );
    });

    test("an edit keeps its own answer over the older revision's", () {
      const videoUrl = 'https://media.example/same.mp4';
      final original = _video(
        id: 'original',
        createdAt: 1,
        vineId: 'd',
        videoUrl: videoUrl,
        proofSummary: const ProofVerificationSummary(
          status: 'present',
          version: 1,
        ),
      );
      final edited = _video(
        id: 'edited',
        createdAt: 2,
        vineId: 'd',
        videoUrl: videoUrl,
        proofSummary: const ProofVerificationSummary(
          status: 'invalid',
          version: 1,
        ),
      );

      expect(
        mergeProfileFeedVideos(original, edited).proofSummary?.status,
        equals('invalid'),
      );
    });

    group('archive answer', () {
      final fromRelay = _video(id: 'same', vineId: 'd');
      final verified = _video(
        id: 'same',
        vineId: 'd',
        isVerifiedArchive: true,
        archiveAudioReuseEnabled: true,
      );
      final unknown = _video(
        id: 'same',
        vineId: 'd',
        isArchiveVerificationUnknown: true,
      );

      test('survives next to a relay copy of the same event', () {
        for (final (held, incoming) in [
          (fromRelay, verified),
          (verified, fromRelay),
        ]) {
          final merged = mergeProfileFeedVideos(held, incoming);

          expect(merged.isVerifiedArchive, isTrue);
          expect(merged.archiveAudioReuseEnabled, isTrue);
        }
      });

      test('does not move to a newer revision', () {
        final edited = _video(id: 'edited', createdAt: 1, vineId: 'd');

        for (final original in [verified, unknown]) {
          final merged = mergeProfileFeedVideos(original, edited);

          expect(merged.id, equals('edited'));
          expect(merged.isVerifiedArchive, isFalse);
          expect(merged.isArchiveVerificationUnknown, isFalse);
          expect(merged.archiveAudioReuseEnabled, isFalse);
        }
      });
    });

    test('fills addressable d tag from the secondary copy', () {
      final merged = mergeProfileFeedVideos(
        _video(id: 'rest', vineId: 'video-d-tag'),
        _video(
          id: 'nostr',
          vineId: 'video-d-tag',
          addressableDTag: 'video-d-tag',
        ),
      );

      expect(merged.addressableDTag, equals('video-d-tag'));
      expect(merged.addressableId, equals('34236:author:video-d-tag'));
    });

    test('fills link urls and sticker regions from a snapshot copy', () {
      // The feed's snapshot keeps the two fields but not the tags they were
      // read from, so the merge has to carry them over itself.
      final snapshot = _snapshotOf(
        _video(
          id: 'nostr',
          createdAt: 1000,
          vineId: 'video-stickers',
          nostrEventTags: const [
            ['r', 'https://divine.video/about', 'link'],
            ['sticker', 'hashtag', 'divine', '0.5 0.5 0.2 0.1', '0'],
          ],
        ),
      );
      expect(snapshot.nostrEventTags, isEmpty);

      final merged = mergeProfileFeedVideos(
        _video(id: 'rest', createdAt: 2000, vineId: 'video-stickers'),
        snapshot,
      );

      expect(merged.linkUrls, equals(['https://divine.video/about']));
      expect(
        merged.stickerRegions.map((region) => region.target),
        equals(['divine']),
      );
    });

    test('keeps link urls and sticker regions from the primary copy', () {
      final merged = mergeProfileFeedVideos(
        _snapshotOf(
          _video(
            id: 'primary',
            createdAt: 2000,
            vineId: 'video-stickers',
            nostrEventTags: const [
              ['r', 'https://divine.video/new', 'link'],
              ['sticker', 'hashtag', 'new', '0.5 0.5 0.2 0.1', '0'],
            ],
          ),
        ),
        _video(
          id: 'secondary',
          createdAt: 1000,
          vineId: 'video-stickers',
          nostrEventTags: const [
            ['r', 'https://divine.video/old', 'link'],
            ['sticker', 'hashtag', 'old', '0.5 0.5 0.2 0.1', '0'],
          ],
        ),
      );

      expect(merged.linkUrls, equals(['https://divine.video/new']));
      expect(
        merged.stickerRegions.map((region) => region.target),
        equals(['new']),
      );
    });

    group('seriesCoordinate', () {
      final author = 'a' * 64;
      final series = '30005:$author:our-story';

      VideoEvent episode({
        required String id,
        required int createdAt,
        List<List<String>> nostrEventTags = const [],
        String? seriesCoordinate,
      }) => _video(
        id: id,
        pubkey: author,
        createdAt: createdAt,
        vineId: 'episode-3',
        nostrEventTags: nostrEventTags,
        seriesCoordinate: seriesCoordinate,
      );

      test('keeps the series when neither copy carries tags', () {
        // A snapshot and a compact REST row have no tags to read it from.
        final snapshot = _snapshotOf(
          episode(
            id: 'nostr',
            createdAt: 1000,
            nostrEventTags: [
              ['a', series, '', videoSeriesTagMarker],
            ],
          ),
        );
        expect(snapshot.nostrEventTags, isEmpty);

        final merged = mergeProfileFeedVideos(
          episode(id: 'rest', createdAt: 2000, seriesCoordinate: series),
          snapshot,
        );

        expect(merged.seriesCoordinate, equals(series));
      });

      test('fills the series from a snapshot of the same event', () {
        final snapshot = _snapshotOf(
          episode(
            id: 'episode',
            createdAt: 1000,
            nostrEventTags: [
              ['a', series, '', videoSeriesTagMarker],
            ],
          ),
        );

        final merged = mergeProfileFeedVideos(
          episode(id: 'episode', createdAt: 1000),
          snapshot,
        );

        expect(merged.seriesCoordinate, equals(series));
      });

      test('keeps a newer compact revision out of the old series', () {
        final older = episode(
          id: 'original',
          createdAt: 1000,
          nostrEventTags: [
            ['d', 'episode-3'],
            ['a', '34236:$author:clip', '', 'mention'],
            ['a', series, '', videoSeriesTagMarker],
          ],
        );
        final edited = episode(id: 'edited', createdAt: 2000);

        for (final original in [older, _snapshotOf(older)]) {
          final merged = mergeProfileFeedVideos(edited, original);

          expect(merged.id, equals(edited.id));
          expect(merged.seriesCoordinate, isNull);
        }
        expect(mergeProfileFeedVideos(edited, older).nostrEventTags, [
          ['d', 'episode-3'],
          ['a', '34236:$author:clip', '', 'mention'],
        ]);
      });

      test('does not bring back a series the newer tags dropped', () {
        final older = _snapshotOf(
          episode(
            id: 'original',
            createdAt: 1000,
            nostrEventTags: [
              ['a', series, '', videoSeriesTagMarker],
            ],
          ),
        );
        expect(older.seriesCoordinate, equals(series));

        final merged = mergeProfileFeedVideos(
          episode(
            id: 'edited',
            createdAt: 2000,
            nostrEventTags: const [
              ['d', 'episode-3'],
            ],
          ),
          older,
        );

        expect(merged.seriesCoordinate, isNull);
      });
    });

    test('fills plural text-track refs from the secondary copy', () {
      final merged = mergeProfileFeedVideos(
        _video(
          id: 'rest',
          pubkey: 'pubkey',
          createdAt: 2000,
          vineId: 'video-subtitles',
        ),
        _video(
          id: 'nostr',
          pubkey: 'pubkey',
          createdAt: 1000,
          vineId: 'video-subtitles',
          textTrackRef: 'https://media.divine.video/subtitle-vtt',
          textTrackLang: 'ja',
          textTrackRefs: const [
            'https://media.divine.video/subtitle-vtt',
            '39307:pubkey:subtitles:video-subtitles',
          ],
        ),
      );

      expect(
        merged.textTrackRef,
        equals('https://media.divine.video/subtitle-vtt'),
      );
      expect(merged.textTrackLang, 'ja');
      expect(merged.textTrackRefs, [
        'https://media.divine.video/subtitle-vtt',
        '39307:pubkey:subtitles:video-subtitles',
      ]);
    });

    test('keeps plural text-track refs from the primary copy', () {
      final merged = mergeProfileFeedVideos(
        _video(
          id: 'primary',
          pubkey: 'pubkey',
          createdAt: 2000,
          vineId: 'video-subtitles',
          textTrackRef: 'https://media.divine.video/current-vtt',
          textTrackLang: 'en',
          textTrackRefs: const [
            'https://media.divine.video/current-vtt',
            '39307:pubkey:subtitles:current-video-subtitles',
          ],
        ),
        _video(
          id: 'secondary',
          pubkey: 'pubkey',
          createdAt: 1000,
          vineId: 'video-subtitles',
          textTrackRef: 'https://media.divine.video/old-vtt',
          textTrackLang: 'ja',
          textTrackRefs: const ['https://media.divine.video/old-vtt'],
        ),
      );

      expect(merged.textTrackLang, 'en');
      expect(
        merged.textTrackRef,
        equals('https://media.divine.video/current-vtt'),
      );
      expect(merged.textTrackRefs, [
        'https://media.divine.video/current-vtt',
        '39307:pubkey:subtitles:current-video-subtitles',
      ]);
    });

    test('does not inherit stale embedded text when primary has refs', () {
      final merged = mergeProfileFeedVideos(
        _video(
          id: 'primary',
          pubkey: 'pubkey',
          createdAt: 2000,
          vineId: 'video-subtitles',
          textTrackRef: 'https://media.divine.video/current-vtt',
        ),
        _video(
          id: 'secondary',
          pubkey: 'pubkey',
          createdAt: 1000,
          vineId: 'video-subtitles',
          textTrackContent: 'WEBVTT\n\n00:00:00.000 --> 00:00:01.000\nstale\n',
        ),
      );

      expect(
        merged.textTrackRef,
        equals('https://media.divine.video/current-vtt'),
      );
      expect(merged.textTrackContent, isNull);
    });

    test('primary fields fall back to secondary when null', () {
      final merged = mergeProfileFeedVideos(
        _video(id: 'v', createdAt: 1000, videoUrl: 'http://old/v.mp4'),
        _video(id: 'v', createdAt: 2000, publishedAt: '2000'),
      );

      expect(merged.videoUrl, equals('http://old/v.mp4'));
    });

    test('ties on createdAt break toward the smaller id as primary', () {
      final merged = mergeProfileFeedVideos(
        _video(id: 'bbb', createdAt: 1000, title: 'b', publishedAt: '5'),
        _video(id: 'aaa', createdAt: 1000, title: 'a', publishedAt: '5'),
      );

      // incoming id 'aaa' < existing id 'bbb' => incoming is primary.
      expect(merged.title, equals('a'));
    });

    test('preserves the older createdAt when neither has publishedAt', () {
      final merged = mergeProfileFeedVideos(
        _video(id: 'v', createdAt: 1000),
        _video(id: 'v', createdAt: 2000),
      );

      expect(merged.createdAt, equals(1000));
    });

    test('primary wins on non-empty list fields and keeps its timestamp', () {
      final merged = mergeProfileFeedVideos(
        _video(id: 'v', createdAt: 1000, timestamp: DateTime.utc(2030)),
        _video(
          id: 'v',
          createdAt: 2000, // newer => primary
          timestamp: DateTime.utc(2000), // earlier than the secondary's
          hashtags: ['tag'],
          collaboratorPubkeys: ['collab'],
          nostrEventTags: [
            ['e', 'x'],
          ],
          contentWarningLabels: ['nsfw'],
        ),
      );

      expect(merged.hashtags, equals(['tag']));
      expect(merged.collaboratorPubkeys, equals(['collab']));
      expect(
        merged.nostrEventTags,
        equals([
          ['e', 'x'],
        ]),
      );
      expect(merged.contentWarningLabels, equals(['nsfw']));
      // Neither has publishedAt => keep the earlier timestamp (primary's).
      expect(merged.timestamp, equals(DateTime.utc(2000)));
    });
  });

  group('mergeProfileFeedVideoLists', () {
    test('dedups the same addressable video and keeps distinct ones', () {
      final result = mergeProfileFeedVideoLists(
        [_video(id: 'a', createdAt: 1000, originalLikes: 3, publishedAt: '1')],
        [
          _video(id: 'a', createdAt: 1000, originalLikes: 9, publishedAt: '1'),
          _video(id: 'b', createdAt: 2000, publishedAt: '2'),
        ],
      );

      expect(result, hasLength(2));
      final a = result.firstWhere((v) => v.id == 'a');
      expect(a.originalLikes, equals(9)); // max merge applied
    });

    test('sorts newest-first by published time then ascending id', () {
      final result = mergeProfileFeedVideoLists(
        [_video(id: 'old', createdAt: 1000, publishedAt: '1000')],
        [_video(id: 'new', createdAt: 3000, publishedAt: '3000')],
      );

      expect(result.map((v) => v.id).toList(), equals(['new', 'old']));
    });

    test('falls back to createdAt and breaks sort ties by ascending id', () {
      final result = mergeProfileFeedVideoLists(
        [_video(id: 'bbb', createdAt: 1000)], // no publishedAt
        [_video(id: 'aaa', createdAt: 1000)], // no publishedAt, same createdAt
      );

      // createdAt sort key (equal) => tie broken by ascending id.
      expect(result.map((v) => v.id).toList(), equals(['aaa', 'bbb']));
    });
  });
}
