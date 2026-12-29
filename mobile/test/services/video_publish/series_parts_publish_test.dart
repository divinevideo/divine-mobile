import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:caption_generator/caption_generator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show AudioEvent, ClipSourceCredit, InspiredByInfo;
import 'package:nostr_client/nostr_client.dart' show NostrClient;
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/draft_audio_tracks_extensions.dart';
import 'package:openvine/models/audio_share_attribution.dart';
import 'package:openvine/models/caption_mention.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/models/video_editor/series_checkpoint.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_publish/publish_result.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/upload_manager.dart' show PendingUpload;
import 'package:openvine/services/video_editor/video_render_failures.dart';
import 'package:openvine/services/video_publish/draft_caption_track.dart';
import 'package:openvine/services/video_publish/draft_mention_resolution_text.dart';
import 'package:openvine/services/video_publish/publish_error_kind.dart';
import 'package:openvine/services/video_publish/series_part_cutter.dart';
import 'package:openvine/services/video_publish/series_parts_publish.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:openvine/services/video_publish/video_audio_publisher.dart';
import 'package:openvine/services/video_publish/video_event_tags.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show TextLayer;
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockRelayPublisher extends Mock implements SignedEventRelayPublisher {}

class _MockDraftStorageService extends Mock implements DraftStorageService {}

final _series = ExistingVideoSeries('30005:${'a' * 64}:hikes', name: 'Hikes');

DivineVideoClip _clip(String id, Duration duration) => DivineVideoClip(
  id: id,
  video: EditorVideo.file('/tmp/$id.mp4'),
  duration: duration,
  recordedAt: DateTime(2025),
  originalAspectRatio: 9 / 16,
  targetAspectRatio: .vertical,
);

/// A 20 s recording: four parts, the last 2 s long.
DivineVideoDraft _seriesDraft({
  Duration? thumbnailTimestamp,
  Map<int, VideoSeriesPartDetails> seriesParts = const {},
  List<Duration> seriesCuts = const [],
  int seriesPartsPublished = 0,
  String? seriesEpisodeNotAdded,
  Duration? seriesPublishedUntil,
  bool rendered = true,
}) => DivineVideoDraft(
  id: 'publish_1',
  clips: [_clip('clip_1', const Duration(seconds: 20))],
  title: 'Summit day',
  description: 'The whole climb',
  hashtags: const {},
  selectedApproach: 'camera',
  createdAt: DateTime(2025),
  lastModified: DateTime(2025),
  publishStatus: PublishStatus.publishing,
  publishAttempts: 1,
  sourceDraftId: 'draft_1',
  customThumbnailPath: '/tmp/cover.jpg',
  thumbnailTimestamp: thumbnailTimestamp,
  finalRenderedClip: rendered
      ? _clip('render', const Duration(seconds: 20))
      : null,
  seriesSelection: _series,
  maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
  seriesParts: seriesParts,
  seriesCuts: seriesCuts,
  seriesPartsPublished: seriesPartsPublished,
  seriesEpisodeNotAdded: seriesEpisodeNotAdded,
  seriesPublishedUntil: seriesPublishedUntil,
);

const _windows = [
  VideoSeriesPartWindow(start: Duration.zero, end: Duration(seconds: 6)),
  VideoSeriesPartWindow(
    start: Duration(seconds: 6),
    end: Duration(seconds: 12),
  ),
];

SeriesPartVideo _video(String partId, {String? proof}) => (
  clip: _clip(partId, const Duration(seconds: 6)),
  proofManifestJson: proof,
);

void main() {
  group('seriesPartDraftId', () {
    test('numbers the parts from one after the series draft', () {
      expect(seriesPartDraftId('publish_1', 0), 'publish_1_part1');
      expect(seriesPartDraftId('publish_1', 9), 'publish_1_part10');
    });
  });

  group('isSeriesPartDraft', () {
    test('recognizes the draft of a part of its series', () {
      final part = _seriesDraft().copyWith(
        id: seriesPartDraftId('publish_1', 2),
        sourceDraftId: 'publish_1',
      );

      expect(isSeriesPartDraft(part), isTrue);
    });

    test('rejects a post of its own', () {
      expect(isSeriesPartDraft(_seriesDraft()), isFalse);
      expect(
        isSeriesPartDraft(
          _seriesDraft().copyWith(id: 'publish_1_partly', sourceDraftId: 'x'),
        ),
        isFalse,
      );
      expect(
        isSeriesPartDraft(
          _seriesDraft().copyWith(
            id: 'publish_1_part2',
            sourceDraftId: 'publish_9',
          ),
        ),
        isFalse,
      );
    });
  });

  group('seriesPartDraft', () {
    test('posts the first part as the post itself', () {
      final series = _seriesDraft(
        thumbnailTimestamp: const Duration(milliseconds: 2000),
      );

      final part = seriesPartDraft(
        series,
        index: 0,
        window: _windows[0],
        video: _video('publish_1_part1', proof: '{"videoHash":"a"}'),
      );

      expect(part.id, 'publish_1_part1');
      expect(part.title, 'Summit day');
      expect(part.description, 'The whole climb');
      expect(part.thumbnailTimestamp, const Duration(milliseconds: 2000));
      expect(part.customThumbnailPath, '/tmp/cover.jpg');
      expect(part.finalRenderedClip?.id, 'publish_1_part1');
      expect(part.proofManifestJson, '{"videoHash":"a"}');
      expect(part.seriesSelection, _series);
      expect(part.sourceDraftId, 'publish_1');
      expect(part.postsAsSeries, isFalse);
      expect(part.hasStaleFinalRender, isFalse);
    });

    test('gives a later part its own text and a cover in its own video', () {
      final series = _seriesDraft(
        seriesParts: const {
          1: VideoSeriesPartDetails(
            title: 'The ridge',
            description: 'Wind picks up',
            coverTimestamp: Duration(milliseconds: 9000),
          ),
        },
      );

      final part = seriesPartDraft(
        series,
        index: 1,
        window: _windows[1],
        video: _video('publish_1_part2'),
      );

      expect(part.title, 'The ridge');
      expect(part.description, 'Wind picks up');
      // 9 s into the series is 3 s into part 2, which starts at 6 s.
      expect(part.thumbnailTimestamp, const Duration(seconds: 3));
      expect(part.customThumbnailPath, isNull);
      expect(part.proofManifestJson, isNull);
    });

    test('keeps selected caption mentions with the first episode', () {
      final mention = CaptionMention(display: 'Alex', pubkey: 'a' * 64);
      final series = _seriesDraft().copyWith(captionMentions: [mention]);
      final first = seriesPartDraft(
        series,
        index: 0,
        window: _windows[0],
        video: _video('publish_1_part1'),
      );
      final later = seriesPartDraft(
        series,
        index: 1,
        window: _windows[1],
        video: _video('publish_1_part2'),
      );

      expect(first.captionMentions, [mention]);
      expect(later.captionMentions, isEmpty);
    });

    group('episode footage credits', () {
      const six = Duration(seconds: 6);
      final author = testPubkeyFromSeed(2);
      final address = '34236:$author:source';
      final credit = ClipSourceCredit(
        authorPubkey: author,
        addressableId: address,
      );
      final local = _clip('local', six);
      final reused = _clip('reuse', six).copyWith(sourceCredits: [credit]);
      final draft = _seriesDraft().copyWith(
        clips: [local, reused],
        clipSourceCredits: [credit],
      );
      DivineVideoDraft episode(DivineVideoDraft draft, int index) =>
          seriesPartDraft(
            draft,
            index: index,
            window: _windows[index],
            video: _video('part$index'),
          );

      List<List<String>> tagsFor(DivineVideoDraft part) {
        final tags = <List<String>>[];
        addVideoCreditTags(
          tags,
          selfPubkeyHex: 'a' * 64,
          isReply: false,
          inspiredByAddressableId: part.inspiredByVideo?.addressableId,
          clipSourceCredits: part.clipSourceCredits,
        );
        return tags;
      }

      test('a source and its author are tagged only in their episode', () {
        expect(tagsFor(episode(draft, 0)), isEmpty);
        final second = episode(draft, 1);
        expect(second.inspiredByVideo?.addressableId, address);
        final tags = tagsFor(second);
        expect(
          tags.where((t) => t.first == 'a').map((t) => t[1]),
          contains(address),
        );
        expect(tags.where((t) => t.first == 'p').map((t) => t[1]), [author]);
        final reversed = draft.copyWith(clips: [reused, local]);
        expect(tagsFor(episode(reversed, 1)), isEmpty);
      });

      test('an explicit inspiration stays on both episodes', () {
        final explicit = InspiredByInfo(
          addressableId: '34236:${testPubkeyFromSeed(3)}:idea',
        );
        final selected = draft.copyWith(inspiredByVideo: explicit);
        for (final i in [0, 1]) {
          expect(episode(selected, i).inspiredByVideo, explicit);
        }
      });

      test(
        'a dissolve spanning the cut credits both contributors on both sides',
        () {
          final outgoing = ClipSourceCredit(authorPubkey: 'd' * 64);
          final blend = draft.copyWith(
            clips: [
              _clip('out', const Duration(milliseconds: 6200)).copyWith(
                sourceCredits: [outgoing],
                transition: const ClipTransition(
                  type: ClipTransitionType.dissolve,
                  duration: Duration(milliseconds: 400),
                ),
              ),
              reused,
            ],
          );
          for (final i in [0, 1]) {
            expect(episode(blend, i).clipSourceCredits, [outgoing, credit]);
          }
        },
      );
    });

    for (final (fromRecorder, processed) in [
      (false, false),
      (true, false),
      (true, true),
    ]) {
      test(
        'import credit stays on the audible cut (recorder: $fromRecorder, '
        'processed: $processed)',
        () {
          const credit = AudioShareAttribution(
            title: 'Clip',
            creatorName: 'Creator',
            publicTags: [],
            confirmedOwnWork: false,
            sourceUrl: 'https://example.org/source',
            licenseName: 'CC BY',
          );
          final sound = AudioEvent(
            id: 'local_import_sample',
            pubkey: AudioEvent.localImportMarker,
            createdAt: 0,
            url: '/docs/import.m4a',
            duration: 3,
          );
          final seeded = sound.copyWith(
            id: '${sound.id}-1700000000000${processed ? '_fx1700000000000000' : ''}',
            url: processed ? '/docs/processed.wav' : sound.url,
            originalUrl: processed ? sound.url : null,
            noiseReduction: processed,
            startTime: Duration.zero,
            endTime: const Duration(seconds: 3),
          );
          final series = _seriesDraft().copyWith(
            allowAudioReuse: true,
            selectedSound: fromRecorder ? sound : null,
            audioShareAttribution: credit,
            editorEditingParameters: {
              'meta': {
                VideoEditorConstants.audioStateHistoryKey: [seeded.toJson()],
              },
            },
          );
          for (final i in [0, 1]) {
            final part = seriesPartDraft(
              series,
              index: i,
              window: _windows[i],
              video: _video('p$i'),
            );
            expect(part.allowAudioReuse, isTrue);
            expect(part.audioShareAttribution, i == 0 ? credit : null);
            expect(part.selectedSound, fromRecorder && i == 0 ? sound : null);
            expect(part.editorAudioTracks.length, i == 0 ? 1 : 0);
          }
        },
      );
    }

    test('no part credits a camera song deleted in the editor', () {
      final song = AudioEvent(
        id: 'b' * 64,
        pubkey: testPubkeyFromSeed(3),
        createdAt: 0,
        url: 'https://media.example/song',
        duration: 20,
      );
      AudioEvent? firstPartSound(DivineVideoDraft series) => seriesPartDraft(
        series,
        index: 0,
        window: _windows[0],
        video: _video('p0'),
      ).selectedSound;
      final series = _seriesDraft().copyWith(selectedSound: song);

      expect(firstPartSound(series), song);
      expect(
        firstPartSound(
          series.copyWith(
            editorEditingParameters: const {
              'meta': {VideoEditorConstants.audioStateHistoryKey: <Object>[]},
            },
          ),
        ),
        isNull,
      );
    });

    test('a reused sound cannot authorize a later uncredited import', () async {
      final reused = AudioEvent(
        id: 'video_${'b' * 64}',
        pubkey: testPubkeyFromSeed(3),
        createdAt: 0,
        url: 'https://media.example/reused',
        endTime: const Duration(seconds: 6),
        duration: 6,
      );
      final imported = AudioEvent(
        id: 'local_import_second',
        pubkey: AudioEvent.localImportMarker,
        createdAt: 0,
        url: '/docs/second.m4a',
        startTime: const Duration(seconds: 6),
        endTime: const Duration(seconds: 10),
        duration: 4,
      );
      final series = _seriesDraft().copyWith(
        allowAudioReuse: true,
        editorEditingParameters: {
          'meta': {
            VideoEditorConstants.audioStateHistoryKey: [
              reused.toJson(),
              imported.toJson(),
            ],
          },
        },
      );
      DivineVideoDraft episode(int i) => seriesPartDraft(
        series,
        index: i,
        window: _windows[i],
        video: _video('p$i'),
      );
      expect(episode(0).selectedSound?.id, reused.id);
      final second = episode(1);
      expect(second.editorAudioTracks.single.id, imported.id);
      expect(second.allowAudioReuse, isFalse);
      expect(second.audioShareAttribution, isNull);
      final relay = _MockRelayPublisher();
      final result =
          await VideoAudioPublisher(
                nostrClient: _MockNostrClient(),
                relayPublisher: relay,
              ).resolveForPublish(
                upload: PendingUpload.create(
                  localVideoPath: '/docs/part2.mp4',
                  nostrPubkey: 'a' * 64,
                  title: 'Part two',
                ),
                videoDTag: 'part-2',
                allowAudioReuse: second.allowAudioReuse,
                selectedAudio: second.selectedSound,
                selectedAudioEventId: second.selectedSound?.id,
                audioShareAttribution: second.audioShareAttribution,
              )
              as VideoAudioResolved;
      expect(result.tags, [
        ['allow_audio_reuse', 'false'],
      ]);
      verifyZeroInteractions(relay);
    });

    for (final timeline in [true, false]) {
      test(
        'skips credits for audio without a render source (timeline: $timeline)',
        () async {
          final creator = testPubkeyFromSeed(2);
          final skipped = AudioEvent(
            id: 'video_${'c' * 64}',
            pubkey: creator,
            createdAt: 0,
            duration: 6,
            sourceVideoReference: '34236:$creator:silent',
          );
          final event = 'd' * 64;
          final audible = skipped.copyWith(
            id: 'video_$event',
            url: 'https://media.example/track',
            sourceVideoReference: '34236:$creator:audible',
          );
          final part = seriesPartDraft(
            _seriesDraft().copyWith(
              selectedSound: skipped,
              editorEditingParameters: {
                if (timeline)
                  'meta': {
                    VideoEditorConstants.audioStateHistoryKey: [
                      skipped.toJson(),
                      audible.toJson(),
                    ],
                  },
              },
            ),
            index: 0,
            window: _windows.first,
            video: _video('p0'),
          );
          expect(part.editorAudioTracks.map((t) => t.id), [
            if (timeline) audible.id,
          ]);
          expect(part.selectedSound?.id, timeline ? audible.id : null);
          expect(
            part.inspiredByVideo?.addressableId,
            timeline ? audible.sourceVideoReference : null,
          );
          final client = _MockNostrClient();
          when(() => client.connectedRelays).thenReturn(const []);
          final result =
              await VideoAudioPublisher(
                    nostrClient: client,
                    relayPublisher: _MockRelayPublisher(),
                    audioReuseConsentChecker: (_) async => true,
                  ).resolveForPublish(
                    upload: PendingUpload.create(
                      localVideoPath: '',
                      nostrPubkey: 'a' * 64,
                      title: 'Series',
                    ),
                    videoDTag: 'part-0',
                    allowAudioReuse: false,
                    selectedAudio: part.selectedSound,
                    selectedAudioEventId: part.selectedSound?.id,
                  )
                  as VideoAudioResolved;
          expect(
            result.tags
                .where((tag) => tag.first == 'e' && tag.last == 'audio')
                .map((tag) => tag[1]),
            [if (timeline) event],
          );
        },
      );
    }

    for (final (start, offset, speed, recorderOnly, expected) in [
      (5, 0, 1.0, false, [0, 1]),
      (6, 0, 1.0, false, [1]),
      (0, 8, 1.0, false, [0]),
      (0, 8, 1.0, true, [0]),
      (0, 0, 2.0, false, [0]),
      (0, 6, 0.5, false, [0, 1]),
    ]) {
      test(
        'credits only cuts with sound (start $start, offset $offset, '
        'speed $speed, recorder $recorderOnly)',
        () async {
          final creator = testPubkeyFromSeed(2);
          final event = 'd' * 64;
          final address = '34236:$creator:source';
          final track = AudioEvent(
            id: 'video_$event',
            pubkey: creator,
            createdAt: 0,
            url: 'https://media.example/track',
            sourceVideoReference: address,
            startTime: Duration(seconds: start),
            endTime: const Duration(seconds: 10),
            duration: 10,
            startOffset: Duration(seconds: offset),
            playbackSpeed: speed,
          );
          final series = _seriesDraft().copyWith(
            selectedSound: recorderOnly ? track : null,
            editorEditingParameters: recorderOnly
                ? const {}
                : {
                    'meta': {
                      VideoEditorConstants.audioStateHistoryKey: [
                        track.toJson(),
                      ],
                    },
                  },
          );
          final client = _MockNostrClient();
          when(() => client.connectedRelays).thenReturn(const []);
          final publisher = VideoAudioPublisher(
            nostrClient: client,
            relayPublisher: _MockRelayPublisher(),
            audioReuseConsentChecker: (_) async => true,
          );
          for (final i in [0, 1]) {
            final part = seriesPartDraft(
              series,
              index: i,
              window: _windows[i],
              video: _video('p$i'),
            );
            final included = expected.contains(i);
            expect(part.editorAudioTracks.map((t) => t.id), [
              if (included && !recorderOnly) track.id,
            ]);
            expect(
              part.inspiredByVideo?.addressableId,
              included ? address : null,
            );
            final result = await publisher.resolveForPublish(
              upload: PendingUpload.create(
                localVideoPath: '',
                nostrPubkey: 'a' * 64,
                title: 'Series',
              ),
              videoDTag: 'part-$i',
              allowAudioReuse: false,
              selectedAudio: part.selectedSound,
              selectedAudioEventId: part.selectedSound?.id,
            ) as VideoAudioResolved;
            expect(
              result.tags
                  .where((tag) => tag.first == 'e' && tag.last == 'audio')
                  .map((tag) => tag[1]),
              [if (included) event],
            );
            final explicit = InspiredByInfo(
              addressableId: '34236:${testPubkeyFromSeed(3)}:idea',
            );
            final selected = seriesPartDraft(
              series.copyWith(selectedSound: track, inspiredByVideo: explicit),
              index: i,
              window: _windows[i],
              video: _video('p$i'),
            );
            expect(selected.inspiredByVideo, explicit);
            expect(selected.selectedSound?.id, included ? track.id : null);
          }
        },
      );
    }

    test('publishes timed overlay credits only in matching episodes', () {
      final secondOnly = 'a' * 64;
      final acrossCut = testPubkeyFromSeed(2);
      Map<String, Object> sticker(String id, String pubkey, int start) => {
        'id': id,
        'type': 'widget',
        'startTime': start,
        'endTime': 9000,
        'exportConfigs': {
          'meta': SocialStickerData(
            kind: SocialStickerKind.mention,
            name: 'Creator',
            pubkey: pubkey,
          ).toMeta(),
        },
      };
      final draft = _seriesDraft().copyWith(
        editorStateHistory: {
          'version': '6.5.0',
          'position': 1,
          'references': {
            'second': sticker('second', secondOnly, 0),
            'across': sticker('across', acrossCut, 5000),
          },
          'history': [
            {
              'layers': [
                {'id': 'second', 'startTime': 6000},
              ],
            },
            {
              'layers': [
                {'id': 'second'},
                {'id': 'across'},
                {
                  'id': 'first-text',
                  ...TextLayer(
                    text: '@first',
                    endTime: const Duration(seconds: 6),
                  ).toMap(),
                },
              ],
            },
          ],
        },
      );
      final first = seriesPartDraft(
        draft,
        index: 0,
        window: _windows.first,
        video: _video('first'),
      );
      final second = seriesPartDraft(
        draft,
        index: 1,
        window: _windows.last,
        video: _video('second'),
      );

      expect(first.stickerCredits.mentionPubkeys, {acrossCut});
      expect(second.stickerCredits.mentionPubkeys, {acrossCut, secondOnly});
      expect(videoPublishMentionResolutionText(first), contains('@first'));
      expect(
        videoPublishMentionResolutionText(second),
        isNot(contains('@first')),
      );
      expect(draft.stickerCredits.mentionPubkeys, {acrossCut, secondOnly});
    });

    group('closed captions', () {
      const track = CaptionTrack(
        presetId: 'classic',
        languageTag: 'de-CH',
        burnIn: true,
        cues: [
          CaptionCue(
            id: 'first',
            text: 'First.',
            start: Duration(seconds: 1),
            end: Duration(seconds: 2),
          ),
          CaptionCue(
            id: 'crossing',
            text: 'Across the cut.',
            start: Duration(seconds: 5),
            end: Duration(seconds: 7),
            words: [
              CaptionSegment(
                text: 'Across',
                start: Duration(seconds: 5),
                end: Duration(seconds: 6),
              ),
              CaptionSegment(
                text: 'the',
                start: Duration(seconds: 6),
                end: Duration(milliseconds: 6500),
              ),
              CaptionSegment(
                text: 'cut.',
                start: Duration(milliseconds: 6500),
                end: Duration(seconds: 7),
              ),
            ],
          ),
          CaptionCue(
            id: 'second',
            text: 'Second.',
            start: Duration(seconds: 7),
            end: Duration(seconds: 8),
          ),
          CaptionCue(
            id: 'next',
            text: 'Next.',
            start: Duration(seconds: 12),
            end: Duration(seconds: 13),
          ),
        ],
      );

      DivineVideoDraft partWithCaptions(
        int index,
        VideoSeriesPartWindow window,
      ) => seriesPartDraft(
        _seriesDraft().copyWith(
          editorEditingParameters: {
            'blur': 3.0,
            'meta': {
              'unrelated': 'kept',
              VideoEditorConstants.captionsStateHistoryKey: track.toJson(),
            },
          },
        ),
        index: index,
        window: window,
        video: _video('part'),
      );

      for (final parametersPresent in [false, true]) {
        test(
          'rebases canonical history captions with parameters=$parametersPresent',
          () {
            final meta = {
              'unrelated': 'canonical',
              VideoEditorConstants.captionsStateHistoryKey: track.toJson(),
            };
            final history = {
              'position': 1,
              'references': {'preserved': 'credit reference'},
              'history': [
                {
                  'layers': ['previous'],
                  'meta': {'undo': true},
                },
                {
                  'layers': ['credit layer'],
                  'meta': meta,
                },
              ],
            };
            final source = _seriesDraft().copyWith(
              editorStateHistory: history,
              editorEditingParameters: parametersPresent
                  ? {
                      'meta': {'stale': true},
                    }
                  : {},
            );
            final part = seriesPartDraft(
              source,
              index: 1,
              window: _windows[1],
              video: _video('part'),
            );
            final captions = draftCaptionTrack(part)!;
            expect(captions.cues.map((cue) => (cue.id, cue.start, cue.end)), [
              ('crossing', Duration.zero, const Duration(seconds: 1)),
              (
                'second',
                const Duration(seconds: 1),
                const Duration(seconds: 2),
              ),
            ]);
            expect(captions.copyWith(cues: track.cues), track);
            expect(
              captions.cues.first.words.last.end,
              const Duration(seconds: 1),
            );
            expect(
              part.editorStateHistory['references'],
              history['references'],
            );
            final entries = part.editorStateHistory['history'] as List;
            expect(entries.first, (history['history']! as List).first);
            expect((entries.last as Map)['layers'], ['credit layer']);
            expect(
              ((entries.last as Map)['meta'] as Map)['unrelated'],
              'canonical',
            );
            expect(source.editorStateHistory, history);
            expect(draftCaptionTrack(source), track);
            final empty = seriesPartDraft(
              source,
              index: 2,
              window: const VideoSeriesPartWindow(
                start: Duration(seconds: 14),
                end: Duration(seconds: 18),
              ),
              video: _video('empty'),
            );
            expect(draftCaptionTrack(empty), isNull);
          },
        );
      }

      test('keeps only intersecting cues and rebases their word times', () {
        final part = partWithCaptions(1, _windows[1]);
        final captions = draftCaptionTrack(part)!;
        expect(captions.cues.map((cue) => (cue.id, cue.start, cue.end)), [
          ('crossing', Duration.zero, const Duration(seconds: 1)),
          ('second', const Duration(seconds: 1), const Duration(seconds: 2)),
        ]);
        expect(
          captions.cues.first.words.map((word) => (word.start, word.end)),
          [
            (const Duration(seconds: -1), Duration.zero),
            (Duration.zero, const Duration(milliseconds: 500)),
            (const Duration(milliseconds: 500), const Duration(seconds: 1)),
          ],
        );
        expect(captions.copyWith(cues: track.cues), track);
        expect(part.editorEditingParameters['blur'], 3.0);
        expect(
          (part.editorEditingParameters['meta'] as Map)['unrelated'],
          'kept',
        );
      });

      test('clips first-part cues at its end without changing the source', () {
        final captions = draftCaptionTrack(partWithCaptions(0, _windows[0]))!;
        expect(captions.cues.map((cue) => cue.id), ['first', 'crossing']);
        expect(captions.cues.last.end, const Duration(seconds: 6));
        expect(track.cues[1].end, const Duration(seconds: 7));
      });

      test('publishes no track for a window without cues', () {
        final part = partWithCaptions(
          2,
          const VideoSeriesPartWindow(
            start: Duration(seconds: 14),
            end: Duration(seconds: 18),
          ),
        );
        expect(draftCaptionTrack(part), isNull);
      });
    });

    test("leaves a later part's empty text empty, with a default cover", () {
      final series = _seriesDraft(
        seriesParts: const {1: VideoSeriesPartDetails()},
      );

      final part = seriesPartDraft(
        series,
        index: 1,
        window: _windows[1],
        video: _video('publish_1_part2'),
      );

      expect(part.title, isEmpty);
      expect(part.description, isEmpty);
      expect(
        part.thumbnailTimestamp,
        _windows[1].defaultCoverTimestamp - _windows[1].start,
      );
    });

    test('posts a part the user never opened without text', () {
      final part = seriesPartDraft(
        _seriesDraft(),
        index: 1,
        window: _windows[1],
        video: _video('publish_1_part2'),
      );

      expect(part.title, isEmpty);
      expect(part.description, isEmpty);
    });
  });

  group(SeriesPartsPublish, () {
    late _MockDraftStorageService drafts;
    late List<(VideoSeriesPartWindow, String)> cuts;

    setUpAll(() => registerFallbackValue(_seriesDraft()));

    setUp(() {
      drafts = _MockDraftStorageService();
      cuts = [];
      when(
        () => drafts.isDraftOwnedByAnotherAccount(any()),
      ).thenAnswer((_) async => false);
      when(() => drafts.getDraftById(any())).thenAnswer((_) async => null);
      when(() => drafts.saveDraft(any())).thenAnswer((_) async {});
      when(() => drafts.deleteDraft(any())).thenAnswer((_) async {});
      when(() => drafts.draftExists(any())).thenAnswer((_) async => false);
    });

    SeriesPartsPublish publisher({AddSeriesEpisode? addEpisode}) =>
        SeriesPartsPublish(
          drafts: drafts,
          onProgress: ({required draftId, required progress}) {},
          cut: (series, window, partId) async {
            cuts.add((window, partId));
            return _video(partId);
          },
          addEpisode: addEpisode,
        );

    group('publish', () {
      test(
        'aggregates later warnings while keeping the first success address',
        () async {
          const firstWarning = CollaboratorInviteWarning(
            collaboratorPubkey: 'first',
            creatorPubkey: 'creator',
            videoAddress: 'first-video',
          );
          const laterWarning = CollaboratorInviteWarning(
            collaboratorPubkey: 'later',
            creatorPubkey: 'creator',
            videoAddress: 'later-video',
          );
          var count = 0;
          final result = await publisher().publish(
            _seriesDraft(),
            (_) async => ++count == 1
                ? const PublishSuccess(
                    stableId: 'first',
                    eventId: 'first-event',
                    signedEventBody: 'first-body',
                    inviteWarnings: [firstWarning],
                  )
                : PublishSuccess(
                    stableId: 'later-$count',
                    audioReuseDegraded: count == 3,
                    inviteWarnings: count == 2 ? [laterWarning] : [],
                  ),
          );
          final success = result as PublishSuccess;
          expect(
            (success.stableId, success.eventId, success.signedEventBody),
            ('first', 'first-event', 'first-body'),
          );
          expect(success.inviteWarnings, [firstWarning, laterWarning]);
          expect(success.audioReuseDegraded, isTrue);
          expect(success.seriesEpisodeNotAdded, isNull);
        },
      );

      for (final (name, failed, kind) in [
        (
          'fails',
          const PublishError(PublishErrorKind.serverUnreachable),
          PublishErrorKind.serverUnreachable,
        ),
        (
          'misses its series',
          const PublishSuccess(seriesEpisodeNotAdded: 'part-two'),
          PublishErrorKind.seriesEpisodeNotAdded,
        ),
      ]) {
        test(
          'keeps the warnings of the first part when the next $name',
          () async {
            const warning = CollaboratorInviteWarning(
              collaboratorPubkey: 'first',
              creatorPubkey: 'creator',
              videoAddress: 'first-video',
            );
            var count = 0;

            final result = await publisher().publish(
              _seriesDraft(),
              (_) async => ++count == 1
                  ? const PublishSuccess(
                      inviteWarnings: [warning],
                      audioReuseDegraded: true,
                    )
                  : failed,
            );

            expect(
              result,
              PublishError(
                kind,
                inviteWarnings: const [warning],
                audioReuseDegraded: true,
              ),
            );
          },
        );
      }

      test('publishes every part in order, each in its own video', () async {
        final published = <DivineVideoDraft>[];

        final result = await publisher().publish(_seriesDraft(), (part) async {
          published.add(part);
          return PublishSuccess(stableId: part.id);
        });

        expect(published.map((part) => part.id), [
          'publish_1_part1',
          'publish_1_part2',
          'publish_1_part3',
          'publish_1_part4',
        ]);
        expect(cuts.map((cut) => cut.$1), [
          ..._windows,
          const VideoSeriesPartWindow(
            start: Duration(seconds: 12),
            end: Duration(seconds: 18),
          ),
          const VideoSeriesPartWindow(
            start: Duration(seconds: 18),
            end: Duration(seconds: 20),
          ),
        ]);
        expect(
          published.map((part) => part.finalRenderedClip?.id),
          published.map((part) => part.id),
        );
        expect(result, const PublishSuccess(stableId: 'publish_1_part1'));
        for (final part in published) {
          verify(() => drafts.deleteDraft(part.id)).called(1);
        }
      });

      test('cuts the parts where the user cut the series', () async {
        await publisher().publish(
          _seriesDraft(
            seriesCuts: const [Duration(seconds: 4), Duration(seconds: 10)],
          ),
          (part) async => const PublishSuccess(),
        );

        expect(cuts.map((cut) => cut.$1), const [
          VideoSeriesPartWindow(
            start: Duration.zero,
            end: Duration(seconds: 4),
          ),
          VideoSeriesPartWindow(
            start: Duration(seconds: 4),
            end: Duration(seconds: 10),
          ),
          VideoSeriesPartWindow(
            start: Duration(seconds: 10),
            end: Duration(seconds: 16),
          ),
          VideoSeriesPartWindow(
            start: Duration(seconds: 16),
            end: Duration(seconds: 20),
          ),
        ]);
      });

      test('counts each part out as soon as it is published', () async {
        await publisher().publish(
          _seriesDraft(),
          (part) async => const PublishSuccess(),
        );

        final saved = verify(
          () => drafts.saveDraft(captureAny()),
        ).captured.cast<DivineVideoDraft>();
        expect(
          saved.map(
            (draft) => (draft.seriesPartsPublished, draft.seriesPublishedUntil),
          ),
          const [
            (1, Duration(seconds: 6)),
            (2, Duration(seconds: 12)),
            (3, Duration(seconds: 18)),
            (4, Duration(seconds: 20)),
          ],
        );
      });

      for (final missingMembership in [false, true]) {
        test('checkpoints before cleanup when membership is '
            '${missingMembership ? 'pending' : 'saved'}', () async {
          const episode = '34236:example:episode';
          final writes = <DivineVideoDraft>[];
          when(() => drafts.saveDraft(any())).thenAnswer((invocation) async {
            writes.add(
              invocation.positionalArguments.single as DivineVideoDraft,
            );
          });
          when(() => drafts.deleteDraft('publish_1_part1')).thenAnswer((
            _,
          ) async {
            expect(writes, hasLength(1));
            final checkpoint = writes.single;
            expect(checkpoint.seriesPartsPublished, missingMembership ? 0 : 1);
            expect(
              checkpoint.seriesEpisodeNotAdded,
              missingMembership ? episode : null,
            );
            throw const FileSystemException('cleanup unavailable');
          });
          final result = await publisher().publish(_seriesDraft(), (
            part,
          ) async {
            if (part.id != 'publish_1_part1') {
              return const PublishError(PublishErrorKind.serverUnreachable);
            }
            return PublishSuccess(
              seriesEpisodeNotAdded: missingMembership ? episode : null,
            );
          });

          expect(
            result,
            PublishError(
              missingMembership
                  ? PublishErrorKind.seriesEpisodeNotAdded
                  : PublishErrorKind.serverUnreachable,
            ),
          );
        });
      }

      test('stops at a failed part, keeping the parts before it', () async {
        final published = <String>[];

        final result = await publisher().publish(_seriesDraft(), (part) async {
          published.add(part.id);
          return part.id == 'publish_1_part2'
              ? const PublishError(PublishErrorKind.serverUnreachable)
              : const PublishSuccess();
        });

        expect(result, const PublishError(PublishErrorKind.serverUnreachable));
        expect(published, ['publish_1_part1', 'publish_1_part2']);
        final saved = verify(() => drafts.saveDraft(captureAny())).captured;
        expect(saved.map((d) => (d as DivineVideoDraft).seriesPartsPublished), [
          1,
        ]);
        verify(() => drafts.deleteDraft('publish_1_part2')).called(1);
      });

      for (final matchingWindow in [true, false]) {
        test('reuses the saved proof only for the same render and window '
            '(matches: $matchingWindow)', () async {
          final dir = await Directory.systemTemp.createTemp('series_retry');
          addTearDown(() => dir.delete(recursive: true));
          final end = matchingWindow ? 6000 : 5000;
          final cached = File('${dir.path}/publish_1_part1_render_0-$end.mp4')
            ..writeAsStringSync('original episode');
          final series = _seriesDraft();
          final savedClip = _clip(
            'publish_1_part1',
            _windows.first.duration,
          ).copyWith(video: EditorVideo.file(cached.path));
          when(() => drafts.getDraftById('publish_1_part1')).thenAnswer(
            (_) async => seriesPartDraft(
              series,
              index: 0,
              window: _windows.first,
              video: (clip: savedClip, proofManifestJson: 'original proof'),
            ),
          );
          when(() => drafts.draftExists('publish_1_part1')).thenAnswer(
            (_) async => true,
          );

          var attempts = 0;
          final result = await publisher().publish(series, (part) async {
            attempts++;
            expect(part.proofManifestJson, 'original proof');
            expect(part.finalRenderedClip, same(savedClip));
            return const PublishError(PublishErrorKind.serverUnreachable);
          });

          expect(attempts, matchingWindow ? 1 : 0);
          expect(
            result,
            PublishError(
              matchingWindow
                  ? PublishErrorKind.serverUnreachable
                  : PublishErrorKind.interrupted,
            ),
          );
          expect(cuts, isEmpty);
          expect(cached.readAsStringSync(), 'original episode');
        });
      }

      group('a saved cut whose window an update no longer plans', () {
        const cut = Duration(milliseconds: 6300);
        late Directory dir;
        late DivineVideoDraft series;
        late DivineVideoDraft stored;

        /// Saves the second episode as the cut from [startMs] to [endMs], with
        /// a file that lasts [lengthMs].
        void saveSecondEpisode(int startMs, int endMs, {int? lengthMs}) {
          final partId = seriesPartDraftId(series.id, 1);
          final file = File('${dir.path}/${partId}_render_$startMs-$endMs.mp4')
            ..writeAsStringSync('original episode');
          final part = seriesPartDraft(
            series,
            index: 1,
            window: VideoSeriesPartWindow(
              start: Duration(milliseconds: startMs),
              end: Duration(milliseconds: endMs),
            ),
            video: (
              clip: _clip(
                partId,
                Duration(milliseconds: lengthMs ?? endMs - startMs),
              ).copyWith(video: EditorVideo.file(file.path)),
              proofManifestJson: 'original proof',
            ),
          );
          when(() => drafts.getDraftById(partId)).thenAnswer((_) async => part);
        }

        setUp(() async {
          dir = await Directory.systemTemp.createTemp('series_upgrade');
          addTearDown(() => dir.delete(recursive: true));
          final clips = [_clip('clip_1', cut * 2)];
          // Its render ends one padded frame after the timeline.
          series = _seriesDraft(seriesCuts: const [cut]).copyWith(
            clips: clips,
            finalRenderedClip: _clip(
              'render',
              const Duration(milliseconds: 12633),
            ),
            seriesPartsPublished: 1,
            seriesPublishedUntil: cut,
          );
          stored = series;
          when(() => drafts.getDraftById(series.id))
              .thenAnswer((_) async => stored);
          when(() => drafts.saveDraft(any())).thenAnswer((call) async {
            stored = call.positionalArguments.single as DivineVideoDraft;
          });
          when(() => drafts.draftExists(any())).thenAnswer((_) async => true);
        });

        test('goes out as it was cut, and the rest follows it', () async {
          // Earlier versions cut three episodes from this render.
          saveSecondEpisode(6300, 9466);
          final posted = <(String, String?)>[];
          final checkpoints = <Duration?>[];

          final result = await publisher().publish(series, (part) async {
            posted.add((part.id, part.proofManifestJson));
            checkpoints.add(stored.seriesPublishedUntil);
            return const PublishSuccess();
          });

          expect(result, isA<PublishSuccess>());
          expect(posted, [
            ('publish_1_part2', 'original proof'),
            ('publish_1_part3', null),
          ]);
          expect(checkpoints, [cut, const Duration(milliseconds: 9466)]);
          expect(cuts.map((cut) => cut.$1), [
            const VideoSeriesPartWindow(
              start: Duration(milliseconds: 9466),
              end: Duration(milliseconds: 12633),
            ),
          ]);
          expect(stored.seriesPartsPublished, 3);
        });

        test('goes out before a lost render is replaced', () async {
          saveSecondEpisode(6300, 9466);
          final posted = <String>[];

          final resumed = await publisher().resumeBeforeRender(
            series,
            (part) async {
              posted.add(part.id);
              return const PublishSuccess();
            },
            sameOwner: () => true,
          );

          expect(posted, ['publish_1_part2']);
          expect(resumed.result, isNull);
          expect(
            resumed.advanced?.seriesPublishedUntil,
            const Duration(milliseconds: 9466),
          );
        });

        for (final (name, start, end, length) in [
          ('starts somewhere else', 6000, 9166, 3166),
          ('lasts longer than its window', 6300, 9466, 4000),
          ('leaves too little for the next episode', 6300, 12300, 6000),
        ]) {
          test('is not posted when it $name', () async {
            saveSecondEpisode(start, end, lengthMs: length);

            final result = await publisher().publish(
              series,
              (part) async => fail('posted ${part.id}'),
            );

            expect(result, isA<PublishError>());
            expect(cuts, isEmpty);
          });
        }
      });

      for (final slow in [false, true]) {
        test(
          'reuses the last cut after a fractional checkpoint (slow: $slow)',
          () async {
            final dir = await Directory.systemTemp.createTemp('series_retry');
            addTearDown(() => dir.delete(recursive: true));
            final series =
                _seriesDraft(
                  seriesCuts: [
                    const Duration(milliseconds: 500),
                    if (slow) const Duration(seconds: 1),
                  ],
                ).copyWith(
                  clips: [
                    _clip(
                      'clip_1',
                      Duration(milliseconds: slow ? 750 : 1000),
                    ).copyWith(playbackSpeed: slow ? 0.5 : null),
                  ],
                  finalRenderedClip: _clip(
                    'render',
                    Duration(milliseconds: slow ? 1498 : 991),
                  ),
                );
            final windows = series.remainingSeriesPlan.windows;
            final index = windows.length - 1;
            final until = windows.last.start;
            expect(until.inMicroseconds, slow ? 998667 : 495500);
            final parent = series.copyWith(
              seriesPartsPublished: index,
              seriesPublishedUntil: until,
            );
            final partId = seriesPartDraftId(series.id, index);
            final name = seriesPartCacheFilename(
              partId,
              '/tmp/render.mp4',
              windows.last,
            );
            final file = File('${dir.path}/$name')
              ..writeAsStringSync('last cut');
            final clip = _clip(partId, windows.last.duration).copyWith(
              video: EditorVideo.file(file.path),
            );
            final pending = seriesPartDraft(
              parent,
              index: index,
              window: windows.last,
              video: (clip: clip, proofManifestJson: 'saved proof'),
            );
            // Restart after the relay's acknowledgement of the last episode was lost.
            DivineVideoDraft reload(DivineVideoDraft draft) =>
                DivineVideoDraft.fromJson(draft.toJson(), dir.path);
            expect(
              reload(pending).finalRenderedClip?.video?.file?.path,
              file.path,
            );
            when(() => drafts.getDraftById(parent.id))
                .thenAnswer((_) async => reload(parent));
            when(() => drafts.getDraftById(partId))
                .thenAnswer((_) async => reload(pending));
            final posted = <String>[];
            final result = await publisher().publish(reload(parent), (
              part,
            ) async {
              posted.add(part.id);
              expect(part.proofManifestJson, 'saved proof');
              return const PublishSuccess();
            });
            expect(result, isA<PublishSuccess>());
            expect(posted, [partId]);
            expect(cuts, isEmpty);
          },
        );
      }

      test('posting a duplicate keeps the cut the original retries', () async {
        final dir = await Directory.systemTemp.createTemp('series_copy');
        addTearDown(() => dir.delete(recursive: true));
        final saved = <String, DivineVideoDraft>{};
        when(() => drafts.getDraftById(any())).thenAnswer(
          (call) async => saved[call.positionalArguments.single],
        );
        when(() => drafts.draftExists(any())).thenAnswer(
          (call) async => saved.containsKey(call.positionalArguments.single),
        );
        when(() => drafts.deleteDraft(any())).thenAnswer((call) async {
          saved.remove(call.positionalArguments.single);
        });
        var proofs = 0;
        final publish = SeriesPartsPublish(
          drafts: drafts,
          onProgress: ({required draftId, required progress}) {},
          cut: SeriesPartCutter(
            attachCreatorIdentity: ({
              required filePath,
              required proofManifestJson,
            }) async => proofManifestJson,
            render: (outputPath, _) async =>
                File(outputPath).writeAsStringSync('cut'),
            // Signing writes into the file it is given.
            prove:
                ({
                  required clip,
                  required clips,
                  required editorStateHistory,
                }) async {
                  final signed = 'signed ${++proofs}';
                  File(clip.video!.file!.path).writeAsStringSync(signed);
                  return signed;
                },
            outputDirectory: () async => dir,
          ).cut,
        );
        // The relay's answer to the original's first episode got lost.
        final original = _seriesDraft();
        await publish.publish(original, (part) async {
          saved[part.id] = part;
          return const PublishError(PublishErrorKind.serverUnreachable);
        });

        final copy = await publish.publish(
          original.copyWith(id: 'publish_2'),
          (part) async => const PublishSuccess(),
        );
        final retried = <(String?, String)>[];
        await publish.publish(original, (part) async {
          retried.add((
            part.proofManifestJson,
            File(
              part.finalRenderedClip!.video!.file!.path,
            ).readAsStringSync(),
          ));
          return const PublishError(PublishErrorKind.serverUnreachable);
        });

        expect(copy, isA<PublishSuccess>());
        expect(retried, [('signed 1', 'signed 1')]);
      });

      test('posts the saved cut of a shortened part again after a '
          'restart', () async {
        final dir = await Directory.systemTemp.createTemp('series_restart');
        addTearDown(() => dir.delete(recursive: true));
        final rows = <String, String>{};
        when(() => drafts.saveDraft(any())).thenAnswer((call) async {
          final draft = call.positionalArguments.single as DivineVideoDraft;
          rows[draft.id] = jsonEncode(draft.toJson());
        });
        when(() => drafts.getDraftById(any())).thenAnswer((call) async {
          final row = rows[call.positionalArguments.single];
          return row == null
              ? null
              : DivineVideoDraft.fromJson(
                  jsonDecode(row) as Map<String, dynamic>,
                  dir.path,
                );
        });
        when(() => drafts.draftExists(any())).thenAnswer(
          (call) async => rows.containsKey(call.positionalArguments.single),
        );
        when(() => drafts.deleteDraft(any())).thenAnswer((call) async {
          rows.remove(call.positionalArguments.single);
        });
        var proofs = 0;
        SeriesPartsPublish afterStart() => SeriesPartsPublish(
          drafts: drafts,
          onProgress: ({required draftId, required progress}) {},
          cut: SeriesPartCutter(
            attachCreatorIdentity: ({
              required filePath,
              required proofManifestJson,
            }) async => proofManifestJson,
            render: (outputPath, _) async =>
                File(outputPath).writeAsStringSync('cut'),
            prove: ({
              required clip,
              required clips,
              required editorStateHistory,
            }) async => 'proof ${++proofs}',
            outputDirectory: () async => dir,
          ).cut,
        );
        // Its two parts are 495.5 ms long each.
        await drafts.saveDraft(
          _seriesDraft(
            seriesCuts: const [Duration(milliseconds: 500)],
          ).copyWith(
            clips: [_clip('clip_1', const Duration(seconds: 1))],
            finalRenderedClip: _clip(
              'render',
              const Duration(milliseconds: 991),
            ),
          ),
        );
        // The second episode reached a relay, but the reply got lost.
        await afterStart().publish((await drafts.getDraftById('publish_1'))!, (
          part,
        ) async {
          await drafts.saveDraft(part);
          return part.id == 'publish_1_part1'
              ? const PublishSuccess()
              : const PublishError(PublishErrorKind.serverUnreachable);
        });

        final retried = <(String, String?)>[];
        final result = await afterStart().publish(
          (await drafts.getDraftById('publish_1'))!,
          (part) async {
            retried.add((part.id, part.proofManifestJson));
            return const PublishSuccess();
          },
        );

        expect(retried, [('publish_1_part2', 'proof 2')]);
        expect(result, isA<PublishSuccess>());
      });

      test('keeps the cut of a failed part that saved its draft, for the '
          'retry to post again', () async {
        final dir = await Directory.systemTemp.createTemp('series_part');
        addTearDown(() => dir.delete(recursive: true));
        final cutFile = File('${dir.path}/publish_1_part1.mp4')
          ..writeAsStringSync('video');
        when(
          () => drafts.draftExists('publish_1_part1'),
        ).thenAnswer((_) async => true);

        final result =
            await SeriesPartsPublish(
              drafts: drafts,
              onProgress: ({required draftId, required progress}) {},
              cut: (_, _, partId) async => (
                clip: _clip(partId, const Duration(seconds: 6)).copyWith(
                  video: EditorVideo.file(cutFile.path),
                ),
                proofManifestJson: null,
              ),
            ).publish(
              _seriesDraft(),
              (part) async => const PublishError(PublishErrorKind.generic),
            );

        expect(result, const PublishError(PublishErrorKind.generic));
        expect(cutFile.existsSync(), isTrue);
        verifyNever(() => drafts.deleteDraft('publish_1_part1'));
      });

      group('a part that is out but not in its series', () {
        final episode = '34236:${'a' * 64}:part-two';

        test('stops the series and keeps its address for a retry', () async {
          final published = <String>[];

          final result = await publisher().publish(_seriesDraft(), (
            part,
          ) async {
            published.add(part.id);
            return PublishSuccess(
              seriesEpisodeNotAdded: part.id == 'publish_1_part2'
                  ? episode
                  : null,
            );
          });

          expect(
            result,
            const PublishError(PublishErrorKind.seriesEpisodeNotAdded),
          );
          expect(published, ['publish_1_part1', 'publish_1_part2']);
          final saved = verify(
            () => drafts.saveDraft(captureAny()),
          ).captured.cast<DivineVideoDraft>();
          expect(
            saved.map(
              (draft) => (
                draft.seriesPartsPublished,
                draft.seriesEpisodeNotAdded,
                draft.seriesPublishedUntil,
              ),
            ),
            [
              (1, null, const Duration(seconds: 6)),
              (1, episode, const Duration(seconds: 12)),
            ],
          );
        });

        test('is added to its series on retry, without posting it again, '
            'before the parts after it go out', () async {
          when(() => drafts.getDraftById('publish_1')).thenAnswer(
            (_) async => _seriesDraft(
              seriesPartsPublished: 1,
              seriesEpisodeNotAdded: episode,
            ),
          );
          final steps = <String>[];

          final result =
              await publisher(
                addEpisode: (series, added) async {
                  steps.add('add $added to ${series.id}');
                  return true;
                },
              ).publish(_seriesDraft(), (part) async {
                steps.add('publish ${part.id}');
                return const PublishSuccess();
              });

          expect(result, isA<PublishSuccess>());
          expect(steps, [
            'add $episode to publish_1',
            'publish publish_1_part3',
            'publish publish_1_part4',
          ]);
          expect(cuts.map((cut) => cut.$2), [
            'publish_1_part3',
            'publish_1_part4',
          ]);
          final saved = verify(
            () => drafts.saveDraft(captureAny()),
          ).captured.cast<DivineVideoDraft>();
          expect(
            saved.map(
              (draft) =>
                  (draft.seriesPartsPublished, draft.seriesEpisodeNotAdded),
            ),
            [(2, null), (3, null), (4, null)],
          );
        });

        test(
          'stops the retry while its series still does not hold it',
          () async {
            when(() => drafts.getDraftById('publish_1')).thenAnswer(
              (_) async => _seriesDraft(
                seriesPartsPublished: 1,
                seriesEpisodeNotAdded: episode,
              ),
            );
            final published = <String>[];

            final result =
                await publisher(
                  addEpisode: (_, _) async => false,
                ).publish(_seriesDraft(), (part) async {
                  published.add(part.id);
                  return const PublishSuccess();
                });

            expect(
              result,
              const PublishError(PublishErrorKind.seriesEpisodeNotAdded),
            );
            expect(published, isEmpty);
            expect(cuts, isEmpty);
            verifyNever(() => drafts.saveDraft(any()));
          },
        );
      });

      for (final (named, pending) in [
        (true, true),
        (false, true),
        (true, false),
        (false, false),
      ]) {
        test(
          'a late ${pending ? 'append' : 'post'} after parking updates only '
          'the retry copy (${named ? 'named source' : 'autosave'})',
          () async {
            const six = Duration(seconds: 6);
            final copy =
                _seriesDraft(
                  seriesEpisodeNotAdded: pending
                      ? '34236:${'a' * 64}:first'
                      : null,
                  seriesPublishedUntil: pending ? six : null,
                ).copyWith(
                  sourceDraftId: named
                      ? 'named'
                      : VideoEditorConstants.autoSaveId,
                );
            final rows = {
              copy.id: copy,
              if (named)
                'named': _seriesDraft().copyWith(
                  id: 'named',
                  publishStatus: PublishStatus.draft,
                  clearSourceDraftId: true,
                  title: 'Saved title',
                ),
            };
            when(() => drafts.getDraftById(any())).thenAnswer(
              (call) async => rows[call.positionalArguments.single],
            );
            when(() => drafts.draftExists(any())).thenAnswer(
              (call) async => rows.containsKey(call.positionalArguments.single),
            );
            when(() => drafts.deleteDraft(any())).thenAnswer((call) async {
              rows.remove(call.positionalArguments.single);
            });
            when(() => drafts.saveDraft(any())).thenAnswer((call) async {
              final saved = call.positionalArguments.single as DivineVideoDraft;
              rows[saved.id] = saved;
            });
            when(
              () => drafts.updatePublishStatus(
                draftId: copy.id,
                status: PublishStatus.draft,
              ),
            ).thenAnswer((_) async {
              if (!rows.containsKey(copy.id)) return false;
              rows[copy.id] = rows[copy.id]!.copyWith(
                publishStatus: PublishStatus.draft,
              );
              return true;
            });
            final bloc = BackgroundPublishBloc(
              videoPublishServiceFactory: ({required onProgress}) =>
                  throw UnimplementedError(),
              draftStorageService: drafts,
            );
            final inFlight = Completer<void>();
            final finish = Completer<void>();
            final process =
                publisher(
                  addEpisode: (_, _) async {
                    inFlight.complete();
                    await finish.future;
                    return true;
                  },
                ).publish(copy, (_) async {
                  inFlight.complete();
                  await finish.future;
                  return const PublishSuccess();
                }, control: bloc);
            final started = bloc.stream.firstWhere(
              (state) => state.hasUploadInProgress,
            );
            bloc.add(
              BackgroundPublishRequested(
                draft: copy,
                publishmentProcess: process,
              ),
            );
            await started;
            await inFlight.future;
            final vanished = bloc.stream.firstWhere(
              (state) => !state.hasUploadInProgress,
            );
            await bloc.parkInFlight();
            await vanished;
            expect(rows.keys, [copy.id, if (named) 'named']);
            expect(rows[copy.id]!.publishStatus, PublishStatus.draft);
            expect(
              rows[copy.id]!.seriesEpisodeNotAdded,
              copy.seriesEpisodeNotAdded,
            );
            finish.complete();
            final result = await process;
            expect(
              (result as PublishError).kind,
              PublishErrorKind.accountChanged,
            );
            await bloc.close();
            expect(rows.keys, [copy.id, if (named) 'named']);
            final parked = rows[copy.id]!;
            expect(parked.publishStatus, PublishStatus.draft);
            expect(parked.seriesPartsPublished, 1);
            expect(parked.seriesEpisodeNotAdded, isNull);
            expect(parked.seriesPublishedUntil, six);
            if (named) {
              expect(parked.sourceDraftId, 'named');
              expect(rows['named']!.seriesPartsPublished, 0);
            }
            expect(
              cuts,
              pending ? isEmpty : [(_windows.first, 'publish_1_part1')],
            );
          },
        );
      }

      test('goes on after the parts the saved draft counts as out', () async {
        when(
          () => drafts.getDraftById('publish_1'),
        ).thenAnswer((_) async => _seriesDraft(seriesPartsPublished: 2));
        final published = <String>[];

        await publisher().publish(_seriesDraft(), (part) async {
          published.add(part.id);
          return const PublishSuccess();
        });

        expect(published, ['publish_1_part3', 'publish_1_part4']);
      });

      for (final paddingMs in [0, 33]) {
        test('retry after reordering posts only the failed clip '
            '(encoder padding: ${paddingMs}ms)', () async {
          const six = Duration(seconds: 6);
          final a = _clip('a', six);
          final b = _clip('b', six);
          final original = _seriesDraft().copyWith(
            clips: [a, b],
            finalRenderedClip: _clip('original', six * 2),
          );
          DivineVideoDraft? saved;
          when(() => drafts.saveDraft(any())).thenAnswer((call) async {
            saved = call.positionalArguments.first as DivineVideoDraft;
          });
          final result = await publisher().publish(
            original,
            (part) async => part.id == 'publish_1_part1'
                ? const PublishSuccess()
                : const PublishError(PublishErrorKind.generic),
          );
          expect(result, isA<PublishError>());
          expect(saved!.seriesPartsPublished, 1);
          final reopened = DivineVideoDraft.fromJson(saved!.toJson(), '/tmp');
          final edited = reopened.copyWith(
            clips: [b, a],
            finalRenderedClip: _clip(
              'reordered',
              six * 2 + Duration(milliseconds: paddingMs),
            ),
          );
          cuts.clear();
          final retry = await publisher().publish(
            DivineVideoDraft.fromJson(edited.toJson(), '/tmp'),
            (_) async => const PublishSuccess(),
          );
          expect(retry, isA<PublishSuccess>());
          expect(cuts, [(_windows.first, 'publish_1_part2')]);
          expect(saved!.remainingSeriesPlan.windows, isEmpty);
        });
      }

      test(
        'finishes a retry once the footage still to post was deleted',
        () async {
          const six = Duration(seconds: 6);
          final a = _clip('a', six);
          final b = _clip('b', six);
          DivineVideoDraft? saved;
          when(() => drafts.saveDraft(any())).thenAnswer((call) async {
            saved = call.positionalArguments.first as DivineVideoDraft;
          });
          await publisher().publish(
            _seriesDraft().copyWith(
              clips: [a, b],
              finalRenderedClip: _clip('original', six * 2),
            ),
            (part) async => part.id == 'publish_1_part1'
                ? const PublishSuccess()
                : const PublishError(PublishErrorKind.generic),
          );
          expect(saved!.seriesPartsPublished, 1);
          final edited = DivineVideoDraft.fromJson(
            saved!.toJson(),
            '/tmp',
          ).copyWith(clips: [a], finalRenderedClip: _clip('shorter', six));
          cuts.clear();
          final published = <String>[];

          final retry = await publisher().publish(
            DivineVideoDraft.fromJson(edited.toJson(), '/tmp'),
            (part) async {
              published.add(part.id);
              return const PublishSuccess();
            },
          );

          expect(retry, isA<PublishSuccess>());
          expect(published, isEmpty);
          expect(cuts, isEmpty);
        },
      );

      test('posts all of the remaining clip at its original episode index after a deletion', () async {
        final remaining = _clip('remaining', const Duration(seconds: 6));
        final retry = _seriesDraft(
          seriesPartsPublished: 1,
          seriesPublishedUntil: Duration.zero,
          seriesParts: const {
            1: VideoSeriesPartDetails(
              title: 'Second',
              coverTimestamp: Duration(seconds: 2),
            ),
          },
        ).copyWith(clips: [remaining], finalRenderedClip: remaining);
        final restored = DivineVideoDraft.fromJson(retry.toJson(), '/tmp');
        final published = <DivineVideoDraft>[];
        await publisher().publish(restored, (part) async {
          published.add(part);
          return const PublishSuccess();
        });
        expect(cuts, [(_windows.first, 'publish_1_part2')]);
        expect(published.single.title, 'Second');
        expect(published.single.thumbnailTimestamp, const Duration(seconds: 2));
      });

      test(
        'a stale checkpoint cannot report success without publishing',
        () async {
          final retry =
              _seriesDraft(
                seriesPartsPublished: 1,
                seriesPublishedUntil: const Duration(seconds: 6),
              ).copyWith(
                finalRenderedClip: _clip('shorter', const Duration(seconds: 6)),
              );
          final result = await publisher().publish(
            retry,
            (_) async => const PublishSuccess(),
          );
          expect(result, isA<PublishError>());
          expect(cuts, isEmpty);
        },
      );

      test(
        'keeps unrendered footage after a pending append succeeds',
        () async {
          const six = Duration(seconds: 6);
          final retry =
              _seriesDraft(
                seriesEpisodeNotAdded: 'episode',
                seriesPublishedUntil: six,
              ).copyWith(
                clips: [_clip('clip_1', six * 2)],
                finalRenderedClip: _clip('short', six),
              );
          final added = <String>[];
          final result = await publisher(
            addEpisode: (_, episode) async {
              added.add(episode);
              return true;
            },
          ).publish(retry, (_) async => const PublishSuccess());

          expect(added, ['episode']);
          expect(result, isA<PublishError>());
          expect(cuts, isEmpty);
          final saved =
              verify(
                    () => drafts.saveDraft(captureAny()),
                  ).captured.single
                  as DivineVideoDraft;
          expect(saved.seriesEpisodeNotAdded, isNull);
          expect(saved.seriesPartsPublished, 1);
          expect(saved.seriesPublishedUntil, six);
          expect(saved.clips.single.duration, six * 2);
        },
      );

      test(
        'does not post a truncated remainder just because a cut fits',
        () async {
          final retry =
              _seriesDraft(
                seriesPartsPublished: 1,
                seriesPublishedUntil: const Duration(seconds: 6),
              ).copyWith(
                finalRenderedClip: _clip('short', const Duration(seconds: 8)),
              );
          final result = await publisher().publish(
            retry,
            (_) async => const PublishSuccess(),
          );

          expect(result, isA<PublishError>());
          expect(cuts, isEmpty);
          verifyNever(() => drafts.saveDraft(any()));
        },
      );

      test('rejects a short gap before a reordered posted clip', () async {
        const six = Duration(seconds: 6);
        const gap = Duration(milliseconds: 250);
        final retry =
            _seriesDraft(
              seriesPartsPublished: 1,
              seriesPublishedUntil: six,
            ).copyWith(
              clips: [
                _clip('new', gap),
                _clip('clip_1', six),
                _clip('other', six),
              ],
              finalRenderedClip: _clip('edited', six * 2 + gap),
            );
        expect(retry.remainingSeriesPlan.windows.map((w) => w.duration), [
          gap,
          six,
        ]);
        final result = await publisher().publish(
          retry,
          (_) async => const PublishSuccess(),
        );

        expect(result, isA<PublishError>());
        expect(cuts, isEmpty);
        verifyNever(() => drafts.saveDraft(any()));
      });

      for (final length in [250, 500]) {
        test(
          'checks a trimmed ${length}ms remainder against the minimum',
          () async {
            const six = Duration(seconds: 6);
            final duration = six + Duration(milliseconds: length);
            final retry =
                _seriesDraft(
                  seriesPartsPublished: 1,
                  seriesPublishedUntil: six,
                ).copyWith(
                  clips: [_clip('clip_1', duration)],
                  finalRenderedClip: _clip('edited', duration),
                );
            final result = await publisher().publish(
              retry,
              (_) async => const PublishSuccess(),
            );
            if (length == 250) {
              expect(result, isA<PublishError>());
              expect(cuts, isEmpty);
              verifyNever(() => drafts.saveDraft(any()));
            } else {
              expect(result, isA<PublishSuccess>());
              expect(
                cuts.single.$1.duration,
                VideoEditorConstants.seriesMinPartDuration,
              );
              expect(cuts.single.$2, 'publish_1_part2');
            }
          },
        );
      }

      for (final (shortfall, completes) in [
        (0, true),
        (10, true),
        (140, true),
        (499, true),
        (500, false),
      ]) {
        test(
          'retry with a pending final episode and a ${shortfall}ms '
          'shortfall ${completes ? 'completes' : 'keeps the draft'}',
          () async {
            final encodedDuration = Duration(milliseconds: 20000 - shortfall);
            final retry = _seriesDraft(
              seriesPartsPublished: 3,
              seriesEpisodeNotAdded: 'episode',
              seriesPublishedUntil: encodedDuration,
            ).copyWith(finalRenderedClip: _clip('render', encodedDuration));
            final result = await publisher(addEpisode: (_, _) async => true)
                .publish(retry, (_) async => fail('published another episode'));

            expect(
              result,
              completes ? isA<PublishSuccess>() : isA<PublishError>(),
            );
            expect(cuts, isEmpty);
          },
        );
      }

      for (final checkpointed in [false, true]) {
        test(
          'a pending last episode completes past a padded last frame '
          '(checkpointed: $checkpointed)',
          () async {
            const six = Duration(milliseconds: 6300);
            final clips = [_clip('clip_1', six * 2)];
            final retry =
                _seriesDraft(
                  seriesCuts: const [six],
                  seriesPartsPublished: 1,
                  seriesEpisodeNotAdded: 'episode',
                  seriesPublishedUntil: six * 2,
                ).copyWith(
                  clips: clips,
                  finalRenderedClip: _clip(
                    'render',
                    const Duration(milliseconds: 12633),
                  ),
                  seriesPublishedUntil: six * 2,
                  // The checkpoint a draft holds after its first episode.
                  seriesCheckpoint: checkpointed
                      ? const SeriesCheckpoint().withPrefix(clips, six)
                      : const SeriesCheckpoint(),
                );
            final added = <String>[];

            final result = await publisher(
              addEpisode: (_, episode) async {
                added.add(episode);
                return true;
              },
            ).publish(retry, (_) async => fail('published another episode'));

            expect(result, isA<PublishSuccess>());
            expect(added, ['episode']);
            expect(cuts, isEmpty);
          },
        );
      }

      test('posts every part of a render that ends 140ms early', () async {
        const encoded = Duration(milliseconds: 19860);
        final published = <String>[];

        final result = await publisher().publish(
          _seriesDraft().copyWith(
            finalRenderedClip: _clip('render', encoded),
          ),
          (part) async {
            published.add(part.id);
            return const PublishSuccess();
          },
        );

        expect(result, isA<PublishSuccess>());
        expect(published, [
          for (var i = 1; i <= 4; i++) 'publish_1_part$i',
        ]);
        expect(cuts.last.$1.end, encoded);
      });

      test('posts the text of a last part that a shorter render alone would '
          'drop', () async {
        const encoded = Duration(milliseconds: 12300);
        final posted = <(String, String)>[];

        final result = await publisher().publish(
          _seriesDraft(
            seriesParts: const {
              1: VideoSeriesPartDetails(title: 'The ridge'),
              2: VideoSeriesPartDetails(
                title: 'The descent',
                description: 'Knees hurt',
              ),
            },
          ).copyWith(
            clips: [_clip('clip_1', const Duration(milliseconds: 12310))],
            finalRenderedClip: _clip('render', encoded),
          ),
          (part) async {
            posted.add((part.title, part.description));
            return const PublishSuccess();
          },
        );

        expect(result, isA<PublishSuccess>());
        expect(posted, [
          ('Summit day', 'The whole climb'),
          ('The ridge', ''),
          ('The descent', 'Knees hurt'),
        ]);
        expect(cuts.last.$1.end, encoded);
      });

      test('posts the text of a shortest part that the render made shorter '
          'still', () async {
        const encoded = Duration(milliseconds: 990);
        final posted = <String>[];

        final result = await publisher().publish(
          _seriesDraft(
            seriesCuts: const [Duration(milliseconds: 500)],
            seriesParts: const {1: VideoSeriesPartDetails(title: 'The ridge')},
          ).copyWith(
            clips: [_clip('clip_1', const Duration(seconds: 1))],
            finalRenderedClip: _clip('render', encoded),
          ),
          (part) async {
            posted.add(part.title);
            return const PublishSuccess();
          },
        );

        expect(result, isA<PublishSuccess>());
        expect(posted, ['Summit day', 'The ridge']);
        expect(cuts.last.$1.end, encoded);
      });

      test('cuts the rest from where the parts out end when a cut moved '
          'since', () async {
        when(() => drafts.getDraftById('publish_1')).thenAnswer(
          (_) async => _seriesDraft(
            seriesPartsPublished: 1,
            seriesPublishedUntil: const Duration(seconds: 6),
          ),
        );
        final published = <String>[];

        await publisher().publish(
          _seriesDraft(seriesCuts: const [Duration(milliseconds: 6300)]),
          (part) async {
            published.add(part.id);
            return const PublishSuccess();
          },
        );

        expect(published, [
          'publish_1_part2',
          'publish_1_part3',
          'publish_1_part4',
        ]);
        expect(cuts.map((cut) => cut.$1).first, _windows[1]);
      });

      test("reports a part's progress as its share of the series", () async {
        final series = publisher();
        final shown = <({String draftId, double progress})>[];

        await series.publish(_seriesDraft(), (part) async {
          shown.add(series.progressOf(part.id, 0.5));
          return const PublishSuccess();
        });

        expect(shown.map((p) => p.draftId).toSet(), {'publish_1'});
        expect(shown.map((p) => p.progress), [0.125, 0.375, 0.625, 0.875]);
        expect(
          series.progressOf('publish_1_part1', 0.5),
          (draftId: 'publish_1_part1', progress: 0.5),
        );
      });

      test('refuses a series draft of another account', () async {
        when(
          () => drafts.isDraftOwnedByAnotherAccount('publish_1'),
        ).thenAnswer((_) async => true);

        final result = await publisher().publish(
          _seriesDraft(),
          (part) async => fail('published ${part.id}'),
        );

        expect(result, const PublishError(PublishErrorKind.accountChanged));
        expect(cuts, isEmpty);
      });

      test('fails a series without a render or a way to cut it', () async {
        final withoutRender = await publisher().publish(
          _seriesDraft(rendered: false),
          (part) async => fail('published ${part.id}'),
        );
        final withoutCutter =
            await SeriesPartsPublish(
              drafts: drafts,
              onProgress: ({required draftId, required progress}) {},
            ).publish(
              _seriesDraft(),
              (part) async => fail('published ${part.id}'),
            );

        expect(withoutRender, const PublishError(PublishErrorKind.generic));
        expect(withoutCutter, const PublishError(PublishErrorKind.generic));
      });

      test('tells a cut that ran out of storage apart', () async {
        final result =
            await SeriesPartsPublish(
              drafts: drafts,
              onProgress: ({required draftId, required progress}) {},
              cut: (_, _, _) async => throw const VideoRenderFailedException(
                VideoRenderFailureReason.insufficientStorage,
              ),
            ).publish(
              _seriesDraft(),
              (part) async => fail('published ${part.id}'),
            );

        expect(result, const PublishError(PublishErrorKind.lowStorage));
        verifyNever(() => drafts.saveDraft(any()));
      });

      test('deletes the cut file of a part that saved no draft', () async {
        final dir = await Directory.systemTemp.createTemp('series_part');
        addTearDown(() => dir.delete(recursive: true));
        final cutFile = File('${dir.path}/publish_1_part1.mp4')
          ..writeAsStringSync('video');

        await SeriesPartsPublish(
          drafts: drafts,
          onProgress: ({required draftId, required progress}) {},
          cut: (_, _, partId) async => (
            clip: _clip(partId, const Duration(seconds: 6)).copyWith(
              video: EditorVideo.file(cutFile.path),
            ),
            proofManifestJson: null,
          ),
        ).publish(
          _seriesDraft(),
          (part) async => const PublishError(PublishErrorKind.accountChanged),
        );

        expect(cutFile.existsSync(), isFalse);
      });
    });
  });
}
