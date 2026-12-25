import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/services/video_editor/video_editor_split_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

DivineVideoDraft _draft({
  String title = 'Summit day',
  Duration? maxOutputDuration,
  Map<int, VideoSeriesPartDetails> seriesParts = const {},
}) => DivineVideoDraft(
  id: 'draft_1',
  clips: [
    DivineVideoClip(
      id: 'clip_1',
      video: EditorVideo.file('/tmp/clip_1.mp4'),
      duration: const Duration(seconds: 40),
      recordedAt: DateTime(2025),
      originalAspectRatio: 9 / 16,
      targetAspectRatio: .vertical,
    ),
  ],
  title: title,
  description: '',
  hashtags: const {},
  selectedApproach: 'camera',
  createdAt: DateTime(2025),
  lastModified: DateTime(2025),
  publishStatus: PublishStatus.draft,
  publishAttempts: 0,
  maxOutputDuration: maxOutputDuration,
  seriesParts: seriesParts,
);

void main() {
  group(DivineVideoDraft, () {
    group('postsAsSeries', () {
      test('is true for a draft that renders a minute', () {
        final draft = _draft(
          maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
        );

        expect(draft.postsAsSeries, isTrue);
      });

      test('is false for a single post', () {
        expect(_draft().postsAsSeries, isFalse);
        expect(
          _draft(
            maxOutputDuration: VideoEditorConstants.maxDuration,
          ).postsAsSeries,
          isFalse,
        );
      });
    });

    group('hasBeenEdited', () {
      test("counts a later part's own text as an edit", () {
        expect(_draft(title: '').hasBeenEdited, isFalse);
        expect(
          _draft(
            title: '',
            seriesParts: const {1: VideoSeriesPartDetails(title: 'The climb')},
          ).hasBeenEdited,
          isTrue,
        );
      });
    });

    group('series serialization', () {
      test('round-trips the minute and the parts after the first', () {
        const parts = {
          1: VideoSeriesPartDetails(
            title: 'The climb',
            coverTimestamp: Duration(milliseconds: 9000),
          ),
          4: VideoSeriesPartDetails(description: 'Made it'),
        };
        final draft = _draft(
          maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          seriesParts: parts,
        );

        final restored = DivineVideoDraft.fromJson(draft.toJson(), '/docs');

        expect(
          restored.maxOutputDuration,
          VideoEditorConstants.seriesMaxDuration,
        );
        expect(restored.seriesParts, equals(parts));
      });

      test('writes no series keys for a single post', () {
        final json = _draft().toJson();

        expect(json, isNot(contains('maxOutputDurationMs')));
        expect(json, isNot(contains('seriesParts')));
      });

      test('a duplicate starts outside the partially published series', () {
        final existing = ExistingVideoSeries('30005:${'a' * 64}:travel');
        final original =
            _draft(
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            ).copyWith(
              seriesSelection: existing,
              seriesPartsPublished: 1,
              seriesPublishedUntil: const Duration(seconds: 6),
            );
        final duplicate = original.duplicate();
        expect(duplicate.seriesSelection, isNull);
        expect(duplicate.seriesPartsPublished, 0);
        expect(duplicate.seriesPublishedUntil, isNull);
        expect(duplicate.postsAsSeries, isTrue);
        expect(original.seriesSelection, existing);
        expect(
          _draft()
              .copyWith(seriesSelection: existing)
              .duplicate()
              .seriesSelection,
          existing,
        );
      });

      test('keeps the series when the draft is copied or duplicated', () {
        const parts = {1: VideoSeriesPartDetails(title: 'The climb')};
        final draft = _draft(
          maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          seriesParts: parts,
        );

        for (final copy in [
          draft.copyWith(title: 'Renamed'),
          draft.duplicate(),
        ]) {
          expect(copy.maxOutputDuration, draft.maxOutputDuration);
          expect(copy.seriesParts, equals(parts));
        }
      });

      test('round-trips where the series is cut, kept in copies', () {
        final draft =
            _draft(
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            ).copyWith(
              seriesCuts: const [Duration(seconds: 4), Duration(seconds: 9)],
            );

        final restored = DivineVideoDraft.fromJson(draft.toJson(), '/docs');

        expect(
          restored.seriesCuts,
          equals(const [Duration(seconds: 4), Duration(seconds: 9)]),
        );
        expect(draft.duplicate().seriesCuts, equals(draft.seriesCuts));
        expect(_draft().toJson(), isNot(contains('seriesCutsMs')));
      });

      test('round-trips how many parts are already out', () {
        final draft =
            _draft(
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            ).copyWith(
              seriesPartsPublished: 3,
              seriesPublishedUntil: const Duration(milliseconds: 18300),
            );

        final restored = DivineVideoDraft.fromJson(draft.toJson(), '/docs');

        expect(restored.seriesPartsPublished, 3);
        expect(
          restored.seriesPublishedUntil,
          const Duration(milliseconds: 18300),
        );
        expect(_draft().toJson(), isNot(contains('seriesPartsPublished')));
        expect(_draft().toJson(), isNot(contains('seriesPublishedUntilUs')));
      });

      test('reads where the parts out end from an older draft', () {
        final json = _draft(
          maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
        ).toJson()..['seriesPublishedUntilMs'] = 18300;

        expect(
          DivineVideoDraft.fromJson(json, '/docs').seriesPublishedUntil,
          const Duration(milliseconds: 18300),
        );
      });

      test(
        'follows the source frame inside a clip across trims and speed changes',
        () {
          final draft =
              _draft(
                maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
              ).copyWith(
                seriesPartsPublished: 1,
                seriesPublishedUntil: const Duration(seconds: 6),
              );
          final edited = draft.copyWith(
            clips: [
              draft.clips.single.copyWith(
                trimStart: const Duration(seconds: 2),
                playbackSpeed: 2,
              ),
            ],
          );
          // Seconds 2–6 of the recording now play in two seconds.
          expect(edited.seriesPublishedUntil, const Duration(seconds: 2));
        },
      );

      test('cuts only unpublished spans on either side of a moved split', () {
        const six = Duration(seconds: 6);
        final draft = _draft(
          maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
        );
        final source = draft.clips.single.copyWith(duration: six * 2);
        final posted = draft.copyWith(
          clips: [source],
          seriesPartsPublished: 1,
          seriesPublishedUntil: six,
        );
        final (head, tail) = VideoEditorSplitService.trimSplit(
          sourceClip: source,
          splitPosition: const Duration(seconds: 9),
        );
        // The tail is new. The head starts with the six seconds already out.
        final edited = posted.copyWith(
          clips: [tail, head],
          seriesCuts: const [
            Duration(seconds: 2),
            Duration(seconds: 5),
            Duration(seconds: 10),
          ],
        );
        final reopened = DivineVideoDraft.fromJson(edited.toJson(), '/tmp');
        expect(
          reopened.remainingSeriesPlan.indexed.map(
            (part) => (part.$1, part.$2.start.inSeconds, part.$2.end.inSeconds),
          ),
          [(1, 0, 2), (2, 2, 3), (3, 9, 10), (4, 10, 12)],
        );
        expect(reopened.copyWith(clips: [source]).seriesPublishedUntil, six);
      });

      for (final splitAt in [3, 9]) {
        test('splitting at ${splitAt}s keeps the published six seconds', () {
          const total = Duration(seconds: 12);
          const posted = Duration(seconds: 6);
          final draft = _draft(
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          );
          final source = draft.clips.single.copyWith(duration: total);
          final parked = draft.copyWith(
            clips: [source],
            seriesPartsPublished: 1,
            seriesPublishedUntil: posted,
          );
          final (head, tail) = VideoEditorSplitService.trimSplit(
            sourceClip: source,
            splitPosition: Duration(seconds: splitAt),
          );
          final split = parked.copyWith(clips: [head, tail]);
          final remaining = VideoSeriesPartPlan.remaining(
            total: total,
            cuts: split.seriesCuts,
            published: split.seriesPartsPublished,
            publishedUntil: split.seriesPublishedUntil,
          );
          expect(remaining.indexed, [
            (
              1,
              const VideoSeriesPartWindow(start: posted, end: total),
            ),
          ]);

          // An edit after reopening must find both spans of the same take.
          final reopened = DivineVideoDraft.fromJson(split.toJson(), '/tmp');
          expect(parked.seriesPublishedUntilFor(reopened.clips), posted);
          expect(reopened.seriesPublishedUntilFor([source]), posted);
          expect(
            reopened.seriesPublishedUntilFor([
              reopened.clips.first.copyWith(
                trimStart: const Duration(seconds: 1),
              ),
              reopened.clips.last,
            ]),
            const Duration(seconds: 5),
          );
          final (first, second) = VideoEditorSplitService.trimSplit(
            sourceClip: head,
            splitPosition: const Duration(seconds: 2),
          );
          expect(parked.seriesPublishedUntilFor([first, second, tail]), posted);
          // A separate use of the very same file is new footage.
          expect(
            parked.seriesPublishedUntilFor([
              head.copyWith(id: 'repeat'),
            ]),
            Duration.zero,
          );
        });
      }

      test('a merge keeps what its clips already posted', () {
        final first = _draft().clips.single.copyWith(
          id: 'first',
          duration: const Duration(seconds: 12),
        );
        final second = first.copyWith(id: 'second');
        final merged = first.copyWith(
          id: 'merged',
          duration: const Duration(seconds: 24),
        );
        final draft =
            _draft(
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            ).copyWith(
              clips: [first, second],
              seriesPartsPublished: 1,
              seriesPublishedUntil: const Duration(seconds: 6),
            );

        final edited = draft
            .copyWith(
              seriesCheckpoint: draft.seriesProgress.withMerged(
                merged,
                draft.clips,
              ),
            )
            .copyWith(clips: [merged]);

        expect(
          edited.remainingSeriesPlan.windows.first,
          const VideoSeriesPartWindow(
            start: Duration(seconds: 6),
            end: Duration(seconds: 12),
          ),
        );
      });

      test('pins a count-only checkpoint before the original cuts change', () {
        final draft =
            _draft(
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            ).copyWith(
              seriesPartsPublished: 1,
              seriesCuts: const [Duration(seconds: 4)],
            );
        expect(draft.seriesResumePosition, const Duration(seconds: 4));
        expect(
          draft
              .copyWith(
                clips: [
                  draft.clips.single.copyWith(
                    trimStart: const Duration(seconds: 1),
                  ),
                ],
              )
              .seriesPublishedUntil,
          const Duration(seconds: 3),
        );
      });

      test('starts at the first unpublished frame of an overlapping clip', () {
        final draft = _draft(
          maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
        );
        final first = draft.clips.single.copyWith(
          duration: const Duration(seconds: 6),
        );
        final second = first.copyWith(id: 'second');
        final posted = draft.copyWith(
          clips: [first, second],
          seriesPartsPublished: 1,
          seriesPublishedUntil: const Duration(seconds: 6),
        );
        final edited = posted.copyWith(
          clips: [
            first.copyWith(
              transition: const ClipTransition(
                type: ClipTransitionType.dissolve,
                duration: Duration(milliseconds: 400),
              ),
            ),
            second,
          ],
        );
        expect(edited.seriesPublishedUntil, const Duration(milliseconds: 5600));
      });

      test('keeps the incoming head of a closing dissolve until posted', () {
        const six = Duration(seconds: 6);
        const eleven = Duration(seconds: 11);
        final draft = _draft(
          maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
        );
        final first = draft.clips.single.copyWith(duration: six);
        final second = first.copyWith(id: 'second');
        final posted = draft.copyWith(
          clips: [second, first],
          seriesPartsPublished: 1,
          seriesPublishedUntil: six,
        );
        final edited = posted.copyWith(
          clips: [
            first,
            second.copyWith(
              transition: const ClipTransition(
                type: ClipTransitionType.dissolve,
                duration: Duration(seconds: 1),
              ),
            ),
          ],
        );

        expect(edited.remainingSeriesPlan.windows, const [
          VideoSeriesPartWindow(
            start: Duration.zero,
            end: Duration(seconds: 5),
          ),
          VideoSeriesPartWindow(start: Duration(seconds: 10), end: eleven),
        ]);
        final completed = edited.copyWith(seriesPublishedUntil: eleven);
        expect(completed.seriesProgress.publishedWindows([first]), const [
          VideoSeriesPartWindow(start: Duration.zero, end: six),
        ]);
      });

      test('round-trips a part that is out but not in its series', () {
        final episode = '34236:${'a' * 64}:part-two';
        final draft = _draft(
          maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
        ).copyWith(seriesPartsPublished: 1, seriesEpisodeNotAdded: episode);

        final restored = DivineVideoDraft.fromJson(draft.toJson(), '/docs');

        expect(restored.seriesEpisodeNotAdded, episode);
        expect(
          restored
              .copyWith(clearSeriesEpisodeNotAdded: true)
              .seriesEpisodeNotAdded,
          isNull,
        );
        expect(draft.duplicate().seriesEpisodeNotAdded, isNull);
        expect(_draft().toJson(), isNot(contains('seriesEpisodeNotAdded')));
      });

      test('starts a duplicate with no parts out', () {
        final draft = _draft(
          maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
        ).copyWith(seriesPartsPublished: 3);

        expect(draft.seriesPartsPublished, 3);
        expect(draft.duplicate().seriesPartsPublished, 0);
      });

      test('clears the minute for a copy that posts as one video', () {
        final draft = _draft(
          maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
        );

        final single = draft.copyWith(clearMaxOutputDuration: true);

        expect(draft.postsAsSeries, isTrue);
        expect(single.maxOutputDuration, isNull);
        expect(single.postsAsSeries, isFalse);
      });
    });
  });
}
