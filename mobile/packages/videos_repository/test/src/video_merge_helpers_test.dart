// ABOUTME: Unit tests for shared profile/enrichment tag merge (#3384).

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' show ProofVerificationSummary, VideoEvent;
import 'package:videos_repository/videos_repository.dart';

void main() {
  group('mergeVideoRawTagsPrimaryWins', () {
    test('primary wins on ordinary keys; views uses max', () {
      final merged = mergeVideoRawTagsPrimaryWins(
        {'d': 'x', 'title': 'Nostr', 'views': '0'},
        {'d': 'x', 'views': '100', 'k': 'rest-only'},
      );
      expect(merged['title'], equals('Nostr'));
      expect(merged['k'], equals('rest-only'));
      expect(merged['views'], equals('100'));
    });

    test('leaves merged map unchanged when neither side parses views', () {
      final merged = mergeVideoRawTagsPrimaryWins(
        {'d': 'x', 'views': ''},
        {'d': 'x', 'views': '   '},
      );
      expect(merged['views'], equals(''));
    });

    test('parses comma-separated and fractional views then takes max', () {
      expect(
        mergeVideoRawTagsPrimaryWins(
          {'views': '1,000'},
          {'views': '999'},
        )['views'],
        equals('1000'),
      );
      expect(
        mergeVideoRawTagsPrimaryWins(
          {'views': '3'},
          {'views': '12.7'},
        )['views'],
        equals('13'),
      );
    });

    test('keeps the higher count when aliases differ across edits', () {
      final merged = mergeVideoRawTagsPrimaryWins(
        {'unique_viewers': '5'},
        {'unique_views': '100'},
      );
      expect(merged['unique_viewers'], equals('100'));
      expect(merged.containsKey('unique_views'), isFalse);
    });

    test('keeps the higher unique-viewer count across edits', () {
      final merged = mergeVideoRawTagsPrimaryWins(
        {'unique_viewers': '5', 'title': 'newer'},
        {'unique_viewers': '100', 'title': 'older'},
      );
      expect(merged['title'], equals('newer'));
      expect(merged['unique_viewers'], equals('100'));
    });

    test('ignores negative parsed counts for max', () {
      final merged = mergeVideoRawTagsPrimaryWins(
        {'views': '-1'},
        {'views': '40'},
      );
      expect(merged['views'], equals('40'));
    });
  });

  group('mergeNullableEngagementMax', () {
    test('null handling and max with zero', () {
      expect(mergeNullableEngagementMax(null, null), isNull);
      expect(mergeNullableEngagementMax(0, 9), equals(9));
      expect(mergeNullableEngagementMax(9, 0), equals(9));
    });

    test('equal non-null values', () {
      expect(mergeNullableEngagementMax(12, 12), equals(12));
    });

    test('non-null with null picks present value', () {
      expect(mergeNullableEngagementMax(null, 7), equals(7));
      expect(mergeNullableEngagementMax(7, null), equals(7));
    });
  });

  group('mergeProofSummary', () {
    VideoEvent copy({
      String id = 'event',
      String? sha256,
      String? videoUrl,
      ProofVerificationSummary? answer,
    }) => VideoEvent(
      id: id,
      pubkey: 'author',
      createdAt: 1757385263,
      content: '',
      timestamp: DateTime.utc(2025, 9, 9),
      sha256: sha256,
      videoUrl: videoUrl,
      proofSummary: answer,
    );

    ProofVerificationSummary answer(String status, {DateTime? checkedAt}) =>
        ProofVerificationSummary(
          status: status,
          version: 1,
          checkedAt: checkedAt,
        );

    test('takes the only answer, whichever copy of the event has it', () {
      final rejected = answer('invalid');

      expect(
        mergeProofSummary(copy(), copy(answer: rejected)),
        equals(rejected),
      );
      expect(
        mergeProofSummary(copy(answer: rejected), copy()),
        equals(rejected),
      );
      expect(mergeProofSummary(copy(), copy()), isNull);
    });

    test('takes the later check of two answers about one event', () {
      final earlier = answer('present', checkedAt: DateTime.utc(2026));
      final later = answer('invalid', checkedAt: DateTime.utc(2026, 2));
      final undated = answer('present');

      expect(
        mergeProofSummary(copy(answer: earlier), copy(answer: later)),
        equals(later),
      );
      expect(
        mergeProofSummary(copy(answer: later), copy(answer: earlier)),
        equals(later),
      );
      expect(
        mergeProofSummary(copy(answer: undated), copy(answer: later)),
        equals(later),
      );
      expect(
        mergeProofSummary(copy(answer: later), copy(answer: undated)),
        equals(later),
      );
    });

    test('carries an answer to another revision of the same file only', () {
      final verified = answer('verified');

      expect(
        mergeProofSummary(
          copy(id: 'edit', sha256: 'file'),
          copy(sha256: 'file', answer: verified),
        ),
        equals(verified),
      );
      expect(
        mergeProofSummary(
          copy(id: 'edit', sha256: 'other-file'),
          copy(sha256: 'file', answer: verified),
        ),
        isNull,
      );
      expect(
        mergeProofSummary(
          copy(id: 'edit', videoUrl: 'https://example.com/a.mp4'),
          copy(videoUrl: 'https://example.com/a.mp4', answer: verified),
        ),
        equals(verified),
      );
      expect(
        mergeProofSummary(copy(id: 'edit'), copy(answer: verified)),
        isNull,
        reason: 'without a digest or URL nothing says the file is the same',
      );
    });

    test("keeps a revision's own answer over that of another one", () {
      final own = answer('invalid', checkedAt: DateTime.utc(2026));

      expect(
        mergeProofSummary(
          copy(id: 'edit', sha256: 'file', answer: own),
          copy(
            sha256: 'file',
            answer: answer('verified', checkedAt: DateTime.utc(2026, 2)),
          ),
        ),
        equals(own),
      );
    });
  });

  group('laterProofSummary', () {
    ProofVerificationSummary answer(String status, {DateTime? checkedAt}) =>
        ProofVerificationSummary(
          status: status,
          version: 1,
          checkedAt: checkedAt,
        );
    final earlier = DateTime.utc(2026, 12);
    final later = DateTime.utc(2026, 12, 2);

    /// [expected] whichever order the two answers are met in.
    void expectEitherOrder(
      ProofVerificationSummary a,
      ProofVerificationSummary b,
      ProofVerificationSummary expected,
    ) {
      expect(laterProofSummary(a, b), same(expected));
      expect(laterProofSummary(b, a), same(expected));
    }

    test('keeps either answer alone', () {
      final verified = answer('verified');

      expect(laterProofSummary(verified, null), same(verified));
      expect(laterProofSummary(null, verified), same(verified));
      expect(laterProofSummary(null, null), isNull);
    });

    test('prefers a verdict to none, however old', () {
      final verified = answer('verified', checkedAt: earlier);

      expectEitherOrder(
        verified,
        answer('present', checkedAt: later),
        verified,
      );
    });

    test('prefers the later check between two verdicts', () {
      final rejected = answer('invalid', checkedAt: later);

      expectEitherOrder(
        answer('verified', checkedAt: earlier),
        rejected,
        rejected,
      );
    });

    test('prefers a rejection to an acceptance checked at the same time', () {
      final rejected = answer('invalid', checkedAt: earlier);

      expectEitherOrder(
        answer('verified', checkedAt: earlier),
        rejected,
        rejected,
      );
    });

    test('prefers a rejection to an acceptance when either is undated', () {
      final rejected = answer('invalid');

      expectEitherOrder(
        answer('verified', checkedAt: later),
        rejected,
        rejected,
      );
    });

    test('keeps the undated rejection of two', () {
      final undated = answer('invalid');

      expectEitherOrder(answer('invalid', checkedAt: later), undated, undated);
    });

    test('keeps the dated acceptance of two', () {
      final dated = answer('verified', checkedAt: earlier);

      expectEitherOrder(answer('verified'), dated, dated);
    });
  });

  group('mergeArchiveAnswer', () {
    VideoEvent copy({
      String id = 'event',
      bool isMatched = false,
      bool isUnchecked = false,
      bool canReuseSound = false,
    }) => VideoEvent(
      id: id,
      pubkey: 'author',
      createdAt: 1757385263,
      content: '',
      timestamp: DateTime.utc(2025, 9, 9),
      isVerifiedArchive: isMatched,
      isArchiveVerificationUnknown: isUnchecked,
      archiveAudioReuseEnabled: canReuseSound,
    );

    test('takes a match from another copy of the same event only', () {
      final matched = copy(isMatched: true);

      expect(mergeArchiveAnswer(copy(), matched).isVerifiedArchive, isTrue);
      expect(mergeArchiveAnswer(matched, copy()).isVerifiedArchive, isTrue);
      expect(
        mergeArchiveAnswer(copy(id: 'edit'), matched).isVerifiedArchive,
        isFalse,
      );
    });

    test('allows reusing the sound when either matched copy does', () {
      final matched = copy(isMatched: true);
      final reusable = copy(isMatched: true, canReuseSound: true);

      expect(
        mergeArchiveAnswer(matched, reusable).archiveAudioReuseEnabled,
        isTrue,
      );
      expect(
        mergeArchiveAnswer(reusable, matched).archiveAudioReuseEnabled,
        isTrue,
      );
    });

    test('keeps "could not check" on its own copy until one is matched', () {
      bool isUnchecked(VideoEvent primary, VideoEvent secondary) =>
          mergeArchiveAnswer(primary, secondary).isArchiveVerificationUnknown;
      final unchecked = copy(isUnchecked: true);

      expect(isUnchecked(unchecked, copy()), isTrue);
      expect(isUnchecked(copy(), unchecked), isFalse);
      expect(isUnchecked(unchecked, copy(isMatched: true)), isFalse);
    });

    test('takes nothing else from the other copy', () {
      final matched = copy(
        isMatched: true,
      ).copyWith(contentWarningLabels: ['nudity']);

      expect(
        mergeArchiveAnswer(copy(), matched).contentWarningLabels,
        isEmpty,
      );
    });
  });

  group('hasSameMedia', () {
    VideoEvent video({String? sha256, String? videoUrl}) => VideoEvent(
      id: 'event',
      pubkey: 'author',
      createdAt: 1757385263,
      content: '',
      timestamp: DateTime.utc(2025, 9, 9),
      sha256: sha256,
      videoUrl: videoUrl,
    );

    test('goes by the digest when the video has one', () {
      final edit = video(sha256: 'file', videoUrl: 'https://a.example/1.mp4');

      expect(
        hasSameMedia(
          edit,
          video(sha256: 'file', videoUrl: 'https://b.example/2.mp4'),
        ),
        isTrue,
      );
      expect(
        hasSameMedia(
          edit,
          video(sha256: 'other', videoUrl: 'https://a.example/1.mp4'),
        ),
        isFalse,
      );
    });

    test('goes by the URL when the video has no digest', () {
      final legacy = video(videoUrl: 'https://a.example/1.mp4');

      expect(
        hasSameMedia(
          legacy,
          video(sha256: 'file', videoUrl: 'https://a.example/1.mp4'),
        ),
        isTrue,
      );
      expect(
        hasSameMedia(legacy, video(videoUrl: 'https://a.example/2.mp4')),
        isFalse,
      );
    });

    test('does not match two videos that name no file', () {
      expect(hasSameMedia(video(), video()), isFalse);
    });
  });

  group('mergeRepublishedVideo', () {
    VideoEvent video({
      required String id,
      required int createdAt,
      String? publishedAt,
      int? nostrLikeCount,
    }) => VideoEvent(
      id: id,
      pubkey: 'a' * 64,
      createdAt: createdAt,
      content: id,
      timestamp: DateTime.fromMillisecondsSinceEpoch(createdAt * 1000),
      publishedAt: publishedAt,
      nostrLikeCount: nostrLikeCount,
    );

    test('keeps the original date when neither revision has published_at', () {
      final merged = mergeRepublishedVideo(
        video(id: 'old', createdAt: 1000),
        video(id: 'new', createdAt: 2000),
      );

      expect(merged.id, equals('new'));
      expect(merged.createdAt, equals(1000));
      expect(
        merged.timestamp,
        equals(DateTime.fromMillisecondsSinceEpoch(1000 * 1000)),
      );
    });

    test('takes the republished date when it carries published_at', () {
      final merged = mergeRepublishedVideo(
        video(id: 'old', createdAt: 1000),
        video(id: 'new', createdAt: 2000, publishedAt: '1500'),
      );

      expect(merged.createdAt, equals(2000));
    });

    test('keeps the higher live loops of the two revisions', () {
      final merged = mergeRepublishedVideo(
        video(id: 'old', createdAt: 1000).copyWith(liveLoops: 400),
        video(id: 'new', createdAt: 2000).copyWith(liveLoops: 2),
      );

      expect(merged.id, equals('new'));
      expect(merged.liveLoops, equals(400));
    });

    test('carries the like count the republished copy has not loaded', () {
      final merged = mergeRepublishedVideo(
        video(id: 'old', createdAt: 1000, nostrLikeCount: 7),
        video(id: 'new', createdAt: 2000),
      );

      expect(merged.nostrLikeCount, equals(7));
    });

    test('retains archive verification for the same media digest', () {
      final existing = video(id: 'old', createdAt: 1000).copyWith(
        sha256: 'a' * 64,
        isVerifiedArchive: true,
        archiveAudioReuseEnabled: true,
      );
      final republished = video(id: 'new', createdAt: 2000).copyWith(
        sha256: existing.sha256,
      );

      final merged = mergeRepublishedVideo(existing, republished);

      expect(merged.countsAsArchiveVine, isTrue);
      expect(merged.archiveAudioReuseEnabled, isTrue);
    });

    test('retains archive verification for the same legacy media URL', () {
      const videoUrl = 'https://example.com/archive.mp4';
      final existing = video(id: 'old', createdAt: 1000).copyWith(
        videoUrl: videoUrl,
        isVerifiedArchive: true,
      );
      final republished = video(id: 'new', createdAt: 2000).copyWith(
        videoUrl: videoUrl,
      );

      final merged = mergeRepublishedVideo(existing, republished);

      expect(merged.countsAsArchiveVine, isTrue);
    });

    test('keeps "could not check" with the event it was said of', () {
      final existing = video(
        id: 'old',
        createdAt: 1000,
      ).copyWith(sha256: 'a' * 64, isArchiveVerificationUnknown: true);

      expect(
        mergeRepublishedVideo(
          existing,
          video(id: 'new', createdAt: 2000).copyWith(sha256: existing.sha256),
        ).isArchiveVerificationUnknown,
        isFalse,
      );
      expect(
        mergeRepublishedVideo(
          existing,
          existing.copyWith(isArchiveVerificationUnknown: false),
        ).isArchiveVerificationUnknown,
        isTrue,
      );
    });

    test('does not carry archive verification to a different digest', () {
      final existing = video(id: 'old', createdAt: 1000).copyWith(
        sha256: 'a' * 64,
        isVerifiedArchive: true,
        archiveAudioReuseEnabled: true,
      );
      final republished = video(id: 'new', createdAt: 2000).copyWith(
        sha256: 'b' * 64,
      );

      final merged = mergeRepublishedVideo(existing, republished);

      expect(merged.countsAsArchiveVine, isFalse);
      expect(merged.archiveAudioReuseEnabled, isFalse);
    });

    group('embedded captions', () {
      final primary = 'https://media.divine.video/${'a' * 64}.vtt';
      const oldCues = 'WEBVTT\n\n00:00.000 --> 00:01.000\nExisting captions';

      test(
        'keeps the indexed cues when the edited video uses the same file',
        () {
          final existing = video(id: 'old', createdAt: 1000).copyWith(
            textTrackRef: primary,
            textTrackContent: oldCues,
          );
          final republished = video(id: 'new', createdAt: 2000).copyWith(
            textTrackRef: primary,
          );

          expect(
            mergeRepublishedVideo(existing, republished).textTrackContent,
            oldCues,
          );
        },
      );

      test('drops the indexed cues when the caption file changes', () {
        final existing = video(id: 'old', createdAt: 1000).copyWith(
          textTrackRef: primary,
          textTrackContent: oldCues,
        );
        final republished = video(id: 'new', createdAt: 2000).copyWith(
          textTrackRef: 'https://media.divine.video/${'b' * 64}.vtt',
        );

        expect(
          mergeRepublishedVideo(existing, republished).textTrackContent,
          isNull,
        );
      });

      test('does not carry indexed cues across a mutable caption URL', () {
        const ref = 'https://cdn.example.com/captions/video.vtt';
        final existing = video(id: 'old', createdAt: 1000).copyWith(
          textTrackRef: ref,
          textTrackContent: oldCues,
        );
        final republished = video(id: 'new', createdAt: 2000).copyWith(
          textTrackRef: ref,
        );

        expect(
          mergeRepublishedVideo(existing, republished).textTrackContent,
          isNull,
        );
      });

      test('does not carry indexed cues across a mutable relay reference', () {
        const ref = '39307:author:subtitles:video';
        final existing = video(id: 'old', createdAt: 1000).copyWith(
          textTrackRef: ref,
          textTrackContent: oldCues,
        );
        final republished = video(id: 'new', createdAt: 2000).copyWith(
          textTrackRef: ref,
        );

        expect(
          mergeRepublishedVideo(existing, republished).textTrackContent,
          isNull,
        );
      });
    });

    test('newestRevisionAfter finds the newest that is newer, or none', () {
      final shown = video(id: 'shown', createdAt: 2000);
      final older = video(id: 'older', createdAt: 1000);
      final edit = video(id: 'edit', createdAt: 3000);
      final latest = video(id: 'latest', createdAt: 4000);

      expect(newestRevisionAfter(shown, [older, shown]), isNull);
      expect(newestRevisionAfter(shown, [edit, latest, older]), latest);
      expect(newestRevisionAfter(shown, [older, latest, edit]), latest);
    });

    test('keeps a like count the republished copy already has', () {
      final merged = mergeRepublishedVideo(
        video(id: 'old', createdAt: 1000, nostrLikeCount: 7),
        video(id: 'new', createdAt: 2000, nostrLikeCount: 9),
      );

      expect(merged.nostrLikeCount, equals(9));
    });
  });
}
