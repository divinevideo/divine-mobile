import 'dart:ui' show Size;

import 'package:caption_generator/caption_generator.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/edited_audio_tracks.dart';
import 'package:openvine/extensions/layer_animation_storage.dart';
import 'package:openvine/extensions/video_editor_extensions.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/caption_style.dart';
import 'package:openvine/models/video_editor/caption_style_preset.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/models/video_editor/capture_look_filters.dart';
import 'package:openvine/models/video_editor/capture_look_tune_sets.dart';
import 'package:openvine/models/video_editor/composition_duration.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:pro_image_editor/features/main_editor/services/sizes_manager.dart'
    show SizesManager;
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

class _MockProImageEditorState extends Mock implements ProImageEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockProImageEditorState';
}

class _MockStateManager extends Mock implements StateManager {}

class _MockSizesManager extends Mock implements SizesManager {}

DivineVideoClip _clip(
  String id, {
  Duration duration = const Duration(seconds: 3),
}) => DivineVideoClip(
  id: id,
  video: EditorVideo.file('/tmp/$id.mp4'),
  duration: duration,
  recordedAt: DateTime(2026),
  targetAspectRatio: .vertical,
  originalAspectRatio: 9 / 16,
);

void main() {
  late _MockProImageEditorState editor;
  late _MockStateManager stateManager;

  setUp(() {
    editor = _MockProImageEditorState();
    stateManager = _MockStateManager();

    when(() => editor.stateManager).thenReturn(stateManager);
    // No burned-in caption layers by default; setCaptionCueTimeline looks
    // here to keep a matching layer's timing in sync.
    when(() => editor.activeLayers).thenReturn(<Layer>[]);
    // Clip edits move the filters and Adjust sets made from recorded looks
    // along.
    when(() => stateManager.activeFilters).thenReturn(<FilterState>[]);
    when(
      () => stateManager.activeTuneAdjustments,
    ).thenReturn(<TuneAdjustmentMatrix>[]);
    when(
      () => editor.addHistory(
        layers: any(named: 'layers'),
        filters: any(named: 'filters'),
        meta: any(named: 'meta'),
        newLayer: any(named: 'newLayer'),
        transformConfigs: any(named: 'transformConfigs'),
        tuneAdjustments: any(named: 'tuneAdjustments'),
        blur: any(named: 'blur'),
        heroScreenshotRequired: any(named: 'heroScreenshotRequired'),
        blockCaptureScreenshot: any(named: 'blockCaptureScreenshot'),
      ),
    ).thenAnswer((_) {});
    when(() => editor.setState(any())).thenAnswer((invocation) {
      final callback = invocation.positionalArguments.single as VoidCallback;
      callback();
    });
  });

  group('VideoEditorExtensions', () {
    test('setClipState carries current timeline markers by default', () {
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.timelineMarkersStateHistoryKey: [1200, 2400],
      });

      editor.setClipState([_clip('clip-1')]);

      final meta =
          verify(
                () => editor.addHistory(meta: captureAny(named: 'meta')),
              ).captured.single
              as Map<String, dynamic>;

      expect(
        meta[VideoEditorConstants.timelineMarkersStateHistoryKey],
        equals([1200, 2400]),
      );
      expect(
        meta[VideoEditorConstants.clipsStateHistoryKey],
        isA<List<dynamic>>().having((clips) => clips.length, 'length', 1),
      );
    });

    test('setClipAndAudioState carries current markers atomically', () {
      final audio = AudioEvent(id: 'audio-1', pubkey: 'pub', createdAt: 1);
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.timelineMarkersStateHistoryKey: [1500],
      });

      editor.setClipAndAudioState(
        clips: [_clip('clip-1')],
        audioTracks: [audio],
      );

      final meta =
          verify(
                () => editor.addHistory(meta: captureAny(named: 'meta')),
              ).captured.single
              as Map<String, dynamic>;

      expect(
        meta[VideoEditorConstants.timelineMarkersStateHistoryKey],
        equals([1500]),
      );
      expect(
        meta[VideoEditorConstants.audioStateHistoryKey],
        equals([audio.toJson()]),
      );
      expect(
        meta[VideoEditorConstants.clipsStateHistoryKey],
        isA<List<dynamic>>().having((clips) => clips.length, 'length', 1),
      );
    });

    test('setSeriesCuts writes the cuts and keeps the rest of the entry', () {
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.timelineMarkersStateHistoryKey: [1500],
      });

      editor.setSeriesCuts(const [
        Duration(milliseconds: 2628),
        Duration(milliseconds: 5588),
      ]);

      final meta =
          verify(
                () => editor.addHistory(meta: captureAny(named: 'meta')),
              ).captured.single
              as Map<String, dynamic>;

      expect(
        meta[VideoEditorConstants.seriesCutsStateHistoryKey],
        equals([2628, 5588]),
      );
      expect(
        meta[VideoEditorConstants.timelineMarkersStateHistoryKey],
        equals([1500]),
      );
    });

    group('setVolumeState', () {
      final audio = AudioEvent(id: 'audio-1', pubkey: 'pub', createdAt: 1);

      test('writes nothing when the entry already holds these volumes', () {
        // Mute-all writes its own entry, then the clip and sound blocs write
        // the same volumes again; a second entry would undo nothing.
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.clipsStateHistoryKey: [_clip('clip-1').toJson()],
          VideoEditorConstants.audioStateHistoryKey: [audio.toJson()],
        });

        editor.setVolumeState(clips: [_clip('clip-1')], audioTracks: [audio]);

        verifyNever(() => editor.addHistory(meta: any(named: 'meta')));
      });

      test('writes a volume the entry does not hold yet', () {
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.clipsStateHistoryKey: [_clip('clip-1').toJson()],
          VideoEditorConstants.audioStateHistoryKey: [audio.toJson()],
        });

        editor.setVolumeState(
          clips: [_clip('clip-1')],
          audioTracks: [audio.copyWith(volume: 0)],
        );

        verify(() => editor.addHistory(meta: any(named: 'meta'))).called(1);
      });

      test(
        'tells a timeline without sounds from one whose sounds are gone',
        () {
          List<AudioEvent>? storedAfterMuting(Map<String, dynamic> activeMeta) {
            when(() => stateManager.activeMeta).thenReturn(activeMeta);
            editor.setVolumeState(
              clips: [_clip('clip-1').copyWith(volume: 0)],
              audioTracks: const [],
            );
            return storedAudioTracks(
              verify(
                    () => editor.addHistory(meta: captureAny(named: 'meta')),
                  ).captured.single
                  as Map<String, dynamic>,
            );
          }

          expect(storedAfterMuting(const {}), isNull);
          expect(
            storedAfterMuting(const {
              VideoEditorConstants.audioStateHistoryKey: <Object>[],
            }),
            isEmpty,
          );
        },
      );

      test('writes nothing for unchanged clips without sounds', () {
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.clipsStateHistoryKey: [_clip('clip-1').toJson()],
        });

        editor.setVolumeState(
          clips: [_clip('clip-1')],
          audioTracks: const [],
        );

        verifyNever(() => editor.addHistory(meta: any(named: 'meta')));
      });

      test('writes the layers it is given in the same entry', () {
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.clipsStateHistoryKey: [_clip('clip-1').toJson()],
          VideoEditorConstants.audioStateHistoryKey: [audio.toJson()],
        });
        final layers = <Layer>[TextLayer(text: 'title')];

        editor.setVolumeState(
          clips: [_clip('clip-1')],
          audioTracks: [audio],
          layers: layers,
        );

        verify(
          () => editor.addHistory(
            layers: layers,
            meta: any(named: 'meta'),
          ),
        ).called(1);
      });
    });

    group('setLengthenedClipState', () {
      // #6401 on the content-added path: a sound clamped to a 3s composition
      // when it was added, then the user shoots more stills from the editor's
      // camera (or merges a set in from the clips picker) and the composition
      // becomes 6s. Without the grow, publish muxes a 6s video with 3s audio.
      final covering = AudioEvent(
        id: 'sound-1',
        pubkey: 'bundled',
        createdAt: 0,
        url: 'asset://sounds/loop.mp3',
        duration: 30,
        endTime: const Duration(seconds: 3),
      );

      List<AudioEvent> capturedAudio() {
        final meta =
            verify(
                  () => editor.addHistory(meta: captureAny(named: 'meta')),
                ).captured.single
                as Map<String, dynamic>;
        final raw =
            meta[VideoEditorConstants.audioStateHistoryKey] as List<dynamic>;
        return raw
            .cast<Map<String, dynamic>>()
            .map(AudioEvent.fromJson)
            .toList();
      }

      test('grows a sound that covered the old end onto the added clip', () {
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.audioStateHistoryKey: [covering.toJson()],
        });

        editor.setLengthenedClipState(
          previousClips: [_clip('clip-1')],
          clips: [_clip('clip-1'), _clip('clip-2')],
        );

        expect(capturedAudio().single.endTime, const Duration(seconds: 6));
      });

      test('leaves a sound the user trimmed short of the old end', () {
        final trimmed = AudioEvent(
          id: 'sound-1',
          pubkey: 'bundled',
          createdAt: 0,
          url: 'asset://sounds/loop.mp3',
          duration: 30,
          endTime: const Duration(seconds: 1),
        );
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.audioStateHistoryKey: [trimmed.toJson()],
        });

        editor.setLengthenedClipState(
          previousClips: [_clip('clip-1')],
          clips: [_clip('clip-1'), _clip('clip-2')],
        );

        expect(capturedAudio().single.endTime, const Duration(seconds: 1));
      });

      test('grows a sound that covered the end of a reloaded draft', () {
        // Recorded at 30 fps, so none of these lengths falls on a whole
        // millisecond. The sound is added before the draft is saved, against
        // the exact lengths.
        final recorded = [
          for (final (index, micros) in [
            966667,
            1366667,
            1266667,
            566667,
          ].indexed)
            _clip('clip-$index', duration: Duration(microseconds: micros)),
        ];
        final sound = AudioEvent(
          id: 'sound-1',
          pubkey: 'bundled',
          createdAt: 0,
          url: 'asset://sounds/loop.mp3',
          duration: 30,
          endTime: compositionDuration(recorded),
        );
        // Reopening the draft reads the clips back from JSON.
        final reloaded = [
          for (final clip in recorded)
            DivineVideoClip.fromJson(clip.toJson(), '/tmp'),
        ];
        final added = _clip('clip-added', duration: const Duration(seconds: 1));
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.audioStateHistoryKey: [sound.toJson()],
        });

        editor.setLengthenedClipState(
          previousClips: reloaded,
          clips: [...reloaded, added],
        );

        // The history entry holds the window in whole milliseconds.
        expect(
          capturedAudio().single.endTime?.inMilliseconds,
          compositionDuration([...reloaded, added]).inMilliseconds,
        );
      });

      test('writes no audio key when the composition has no sound', () {
        when(() => stateManager.activeMeta).thenReturn({});

        editor.setLengthenedClipState(
          previousClips: [_clip('clip-1')],
          clips: [_clip('clip-1'), _clip('clip-2')],
        );

        final meta =
            verify(
                  () => editor.addHistory(meta: captureAny(named: 'meta')),
                ).captured.single
                as Map<String, dynamic>;
        expect(
          meta.containsKey(VideoEditorConstants.audioStateHistoryKey),
          isFalse,
        );
      });

      test(
        'appends the sounds that arrived with the edit after the grown ones',
        () {
          // A clip sampled into stills brings its own audio; it lands in the
          // same entry as the stills, ungrown, so one undo removes both.
          final arrived = AudioEvent(
            id: 'local_extracted_1',
            pubkey: '',
            createdAt: 0,
            url: '/documents/audio/sampled.m4a',
            duration: 3,
            startTime: const Duration(seconds: 3),
            endTime: const Duration(seconds: 5),
          );
          when(() => stateManager.activeMeta).thenReturn({
            VideoEditorConstants.audioStateHistoryKey: [covering.toJson()],
          });

          editor.setLengthenedClipState(
            previousClips: [_clip('clip-1')],
            clips: [_clip('clip-1'), _clip('clip-2')],
            addedAudioTracks: [arrived],
          );

          final audio = capturedAudio();
          expect(audio.map((a) => a.id), ['sound-1', 'local_extracted_1']);
          expect(audio.first.endTime, const Duration(seconds: 6));
          expect(audio.last.startTime, const Duration(seconds: 3));
          expect(audio.last.endTime, const Duration(seconds: 5));
        },
      );

      test(
        'writes the audio key for an arriving sound over a silent timeline',
        () {
          final arrived = AudioEvent(
            id: 'local_extracted_1',
            pubkey: '',
            createdAt: 0,
            url: '/documents/audio/sampled.m4a',
            duration: 3,
            startTime: const Duration(seconds: 3),
            endTime: const Duration(seconds: 5),
          );
          when(() => stateManager.activeMeta).thenReturn({});

          editor.setLengthenedClipState(
            previousClips: [_clip('clip-1')],
            clips: [_clip('clip-1'), _clip('clip-2')],
            addedAudioTracks: [arrived],
          );

          expect(capturedAudio().single.id, 'local_extracted_1');
        },
      );

      group('with a layer that ran to the old end', () {
        // A sticker over a 3 s video whose bar was moved, which gave it an end
        // of its own; then the user adds a clip. Without the grow it stops
        // halfway through the 6 s video.
        late TextLayer sticker;

        setUp(() {
          sticker = TextLayer(
            id: 'sticker',
            text: '#tag',
            endTime: const Duration(seconds: 3),
          );
          when(() => editor.activeLayers).thenReturn([sticker]);
        });

        List<Object?> capturedEntry() => verify(
          () => editor.addHistory(
            layers: captureAny(named: 'layers'),
            meta: captureAny(named: 'meta'),
          ),
        ).captured;

        test('grows it onto the added clip in the clips entry', () {
          when(() => stateManager.activeMeta).thenReturn({});

          editor.setLengthenedClipState(
            previousClips: [_clip('clip-1')],
            clips: [_clip('clip-1'), _clip('clip-2')],
          );

          final [layers as List<Layer>, meta as Map<String, dynamic>] =
              capturedEntry();
          expect(layers.single.endTime, const Duration(seconds: 6));
          // One undo takes the clip and the longer sticker away together.
          expect(meta[VideoEditorConstants.clipsStateHistoryKey], hasLength(2));
          // The entry before keeps the sticker as it was.
          expect(sticker.endTime, const Duration(seconds: 3));
        });

        test('grows it in the same entry as a growing sound', () {
          when(() => stateManager.activeMeta).thenReturn({
            VideoEditorConstants.audioStateHistoryKey: [covering.toJson()],
          });

          editor.setLengthenedClipState(
            previousClips: [_clip('clip-1')],
            clips: [_clip('clip-1'), _clip('clip-2')],
          );

          final [layers as List<Layer>, meta as Map<String, dynamic>] =
              capturedEntry();
          final audio =
              meta[VideoEditorConstants.audioStateHistoryKey] as List<dynamic>;
          expect(layers.single.endTime, const Duration(seconds: 6));
          expect(
            AudioEvent.fromJson(audio.single as Map<String, dynamic>).endTime,
            const Duration(seconds: 6),
          );
        });
      });
    });

    group('setClipStateRemovingLayer', () {
      // The clip that comes back can make the composition longer, so a sound
      // that covered the old end has to follow it, as after any other edit
      // that lengthens the composition (#6401).
      final covering = AudioEvent(
        id: 'sound-1',
        pubkey: 'bundled',
        createdAt: 0,
        url: 'asset://sounds/loop.mp3',
        duration: 30,
        endTime: const Duration(seconds: 3),
      );

      Map<String, dynamic> capturedMeta() =>
          verify(
                () => editor.addHistory(
                  layers: any(named: 'layers'),
                  meta: captureAny(named: 'meta'),
                ),
              ).captured.single
              as Map<String, dynamic>;

      test('drops the layer in the clips entry', () {
        final kept = TextLayer(id: 'text', text: 'hi');
        final detached = TextLayer(id: 'detached_b', text: 'clip');
        when(() => editor.activeLayers).thenReturn([kept, detached]);
        when(() => stateManager.activeMeta).thenReturn({});

        editor.setClipStateRemovingLayer(
          previousClips: [_clip('a')],
          clips: [_clip('a'), _clip('b')],
          layerId: 'detached_b',
        );

        // One entry, so a single undo lifts the clip back onto the canvas
        // instead of leaving it on the timeline and the canvas at once.
        final captured = verify(
          () => editor.addHistory(
            layers: captureAny(named: 'layers'),
            meta: captureAny(named: 'meta'),
          ),
        ).captured;
        expect((captured[0] as List<Layer>).map((l) => l.id), ['text']);
        expect(
          (captured[1] as Map<String, dynamic>)[VideoEditorConstants
              .clipsStateHistoryKey],
          hasLength(2),
        );
      });

      test('grows a sound that covered the old end onto the clip that came '
          'back', () {
        when(() => editor.activeLayers).thenReturn(<Layer>[]);
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.audioStateHistoryKey: [covering.toJson()],
        });

        editor.setClipStateRemovingLayer(
          previousClips: [_clip('clip-1')],
          clips: [_clip('clip-1'), _clip('clip-2')],
          layerId: 'detached_b',
        );

        final audio =
            capturedMeta()[VideoEditorConstants.audioStateHistoryKey]
                as List<dynamic>;
        expect(
          AudioEvent.fromJson(audio.single as Map<String, dynamic>).endTime,
          const Duration(seconds: 6),
        );
      });

      test('grows a layer that ran to the old end onto the clip that came '
          'back', () {
        final sticker = TextLayer(
          id: 'sticker',
          text: '#tag',
          endTime: const Duration(seconds: 3),
        );
        final detached = TextLayer(id: 'detached_b', text: 'clip');
        when(() => editor.activeLayers).thenReturn([sticker, detached]);
        when(() => stateManager.activeMeta).thenReturn({});

        editor.setClipStateRemovingLayer(
          previousClips: [_clip('clip-1')],
          clips: [_clip('clip-1'), _clip('clip-2')],
          layerId: 'detached_b',
        );

        final layers =
            verify(
                  () => editor.addHistory(
                    layers: captureAny(named: 'layers'),
                    meta: any(named: 'meta'),
                  ),
                ).captured.single
                as List<Layer>;
        expect(layers.single.id, 'sticker');
        expect(layers.single.endTime, const Duration(seconds: 6));
      });

      test('writes no audio key when the composition has no sound', () {
        when(() => editor.activeLayers).thenReturn(<Layer>[]);
        when(() => stateManager.activeMeta).thenReturn({});

        editor.setClipStateRemovingLayer(
          previousClips: [_clip('clip-1')],
          clips: [_clip('clip-1'), _clip('clip-2')],
          layerId: 'detached_b',
        );

        expect(
          capturedMeta().containsKey(VideoEditorConstants.audioStateHistoryKey),
          isFalse,
        );
      });

      test('writes the rebased timeline markers into the entry', () {
        when(() => editor.activeLayers).thenReturn(<Layer>[]);
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.timelineMarkersStateHistoryKey: [900],
        });

        editor.setClipStateRemovingLayer(
          previousClips: [_clip('clip-1')],
          clips: [_clip('clip-1'), _clip('clip-2')],
          layerId: 'detached_b',
          timelineMarkers: const [Duration(seconds: 1), Duration(seconds: 4)],
        );

        // The markers the caller rebased, not the ones the entry started from.
        expect(
          capturedMeta()[VideoEditorConstants.timelineMarkersStateHistoryKey],
          [1000, 4000],
        );
      });
    });

    group('with a filter made from a recorded look', () {
      late FilterState look;

      setUp(() {
        look = captureLookFilters(
          clips: [
            _clip('clip-1').copyWith(
              captureLook: const CaptureLook(filter: 'Clarendon'),
            ),
            _clip('clip-2'),
          ],
        ).single.filter;
        when(() => stateManager.activeFilters).thenReturn([look]);
        when(() => stateManager.activeMeta).thenReturn({});
      });

      List<FilterState>? writtenFilters() =>
          verify(
                () => editor.addHistory(
                  layers: any(named: 'layers'),
                  filters: captureAny(named: 'filters'),
                  tuneAdjustments: any(named: 'tuneAdjustments'),
                  meta: any(named: 'meta'),
                ),
              ).captured.single
              as List<FilterState>?;

      test('setClipState moves the filter along with its take', () {
        editor.setClipState([_clip('clip-2'), _clip('clip-1')]);

        final filter = writtenFilters()!.single;
        expect(filter.id, look.id);
        expect(filter.startTime, const Duration(seconds: 3));
        expect(filter.endTime, const Duration(seconds: 6));
      });

      test('setClipState removes the filter with its last take', () {
        editor.setClipState([_clip('clip-2')], removedClipIds: {'clip-1'});

        expect(writtenFilters(), isEmpty);
      });

      test('setClipState leaves the filters alone when nothing moved', () {
        editor.setClipState([_clip('clip-1'), _clip('clip-2')]);

        expect(writtenFilters(), isNull);
      });
    });

    group('with an Adjust set made from a recorded look', () {
      late List<TuneAdjustmentMatrix> look;

      setUp(() {
        look = captureLookTuneSets(
          clips: [
            _clip('clip-1').copyWith(
              captureLook: const CaptureLook(contrast: 0.2),
            ),
            _clip('clip-2'),
          ],
          newSetId: () => 'look',
        ).single.members;
        when(() => stateManager.activeTuneAdjustments).thenReturn(look);
        when(() => stateManager.activeMeta).thenReturn({});
      });

      List<TuneAdjustmentMatrix>? writtenTunes() =>
          verify(
                () => editor.addHistory(
                  layers: any(named: 'layers'),
                  tuneAdjustments: captureAny(named: 'tuneAdjustments'),
                  meta: any(named: 'meta'),
                ),
              ).captured.single
              as List<TuneAdjustmentMatrix>?;

      test('setClipState moves the set along with its take', () {
        editor.setClipState([_clip('clip-2'), _clip('clip-1')]);

        final tune = writtenTunes()!.single;
        expect(tune.startTime, const Duration(seconds: 3));
        expect(tune.endTime, const Duration(seconds: 6));
      });

      test('setClipState removes the set with its last take', () {
        editor.setClipState([_clip('clip-2')], removedClipIds: {'clip-1'});

        expect(writtenTunes(), isEmpty);
      });

      test('setClipState leaves the Adjust sets alone when nothing moved', () {
        editor.setClipState([_clip('clip-1'), _clip('clip-2')]);

        expect(writtenTunes(), isNull);
      });

      group('setLengthenedClipState covers a copy of its take', () {
        void duplicate() => editor.setLengthenedClipState(
          previousClips: [_clip('clip-1'), _clip('clip-2')],
          clips: [_clip('clip-1'), _clip('copy'), _clip('clip-2')],
          copiedClipIds: {'copy': 'clip-1'},
        );

        test('beside a sound that grows with the copy', () {
          when(() => stateManager.activeMeta).thenReturn({
            VideoEditorConstants.audioStateHistoryKey: [
              AudioEvent(
                id: 'sound-1',
                pubkey: 'bundled',
                createdAt: 0,
                url: 'asset://sounds/loop.mp3',
                duration: 30,
                endTime: const Duration(seconds: 6),
              ).toJson(),
            ],
          });

          duplicate();

          expect(writtenTunes()!.single.endTime, const Duration(seconds: 6));
        });

        test('beside a layer that grows with the copy', () {
          when(() => editor.activeLayers).thenReturn([
            TextLayer(
              id: 'sticker',
              text: '#tag',
              endTime: const Duration(seconds: 6),
            ),
          ]);

          duplicate();

          expect(writtenTunes()!.single.endTime, const Duration(seconds: 6));
        });
      });

      test('a removed take leaves the record of placed looks', () {
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.placedCaptureLooksStateHistoryKey: [
            'clip-1',
            'clip-2',
          ],
        });

        editor.setClipState([_clip('clip-2')], removedClipIds: {'clip-1'});

        // So its look is placed again if the take is put back.
        final meta =
            verify(
                  () => editor.addHistory(
                    layers: any(named: 'layers'),
                    tuneAdjustments: any(named: 'tuneAdjustments'),
                    meta: captureAny(named: 'meta'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        expect(meta[VideoEditorConstants.placedCaptureLooksStateHistoryKey], [
          'clip-2',
        ]);
      });
    });

    test('setClipState updates current markers when skipping history', () {
      final activeMeta = <String, dynamic>{
        VideoEditorConstants.timelineMarkersStateHistoryKey: [900],
      };
      when(() => stateManager.activeMeta).thenReturn(activeMeta);

      editor.setClipState([_clip('clip-1')], skipUpdateHistory: true);

      expect(
        activeMeta[VideoEditorConstants.timelineMarkersStateHistoryKey],
        equals([900]),
      );
      expect(
        activeMeta[VideoEditorConstants.clipsStateHistoryKey],
        isA<List<dynamic>>().having((clips) => clips.length, 'length', 1),
      );
      verifyNever(() => editor.addHistory(meta: any(named: 'meta')));
    });
  });

  group('addSong', () {
    AudioEvent track(String id) =>
        AudioEvent(id: id, pubkey: 'p', createdAt: 1, url: '/$id.mp3');
    final song = track('song');
    final voiceOver = track('${AudioEvent.voiceOverIdPrefix}_1');
    final picked = track('picked');

    setUp(() {
      final layers = <Layer>[];
      when(() => editor.activeLayers).thenReturn(layers);
      when(() => stateManager.historyPointer).thenReturn(0);
      when(
        () => stateManager.stateHistory,
      ).thenReturn([EditorStateHistory(layers: layers)]);
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.audioStateHistoryKey: [
          song.toJson(),
          voiceOver.toJson(),
        ],
      });
    });

    List<Object?> storedIds() {
      final meta =
          verify(
                () => editor.addHistory(meta: captureAny(named: 'meta')),
              ).captured.single
              as Map<String, dynamic>;
      final tracks = meta[VideoEditorConstants.audioStateHistoryKey] as List;
      return [for (final track in tracks) (track as Map)['id']];
    }

    test('keeps the songs that are there', () {
      editor.addSong(picked);

      expect(storedIds(), equals([song.id, voiceOver.id, picked.id]));
    });

    test('takes only the replaced song away, in the same undo step', () {
      editor.addSong(picked, replacing: song);

      expect(storedIds(), equals([voiceOver.id, picked.id]));
    });
  });

  group('appendedSoundEndTime', () {
    AudioEvent sound({Duration? endTime}) => AudioEvent(
      id: 'song',
      pubkey: 'p',
      createdAt: 1,
      endTime: endTime,
    );

    test('ends where a loop the timing screen made shorter ends', () {
      expect(
        appendedSoundEndTime(
          sound: sound(endTime: const Duration(seconds: 3)),
          audioDuration: const Duration(seconds: 30),
          clipDuration: const Duration(seconds: 6),
        ),
        const Duration(seconds: 3),
      );
    });

    test('ends with the clips when the sound and its loop last longer', () {
      expect(
        appendedSoundEndTime(
          sound: sound(endTime: const Duration(seconds: 5)),
          audioDuration: const Duration(seconds: 30),
          clipDuration: const Duration(seconds: 4),
        ),
        const Duration(seconds: 4),
      );
    });
  });

  group('buildAppendedAudioMeta', () {
    final existing = AudioEvent(id: 'existing', pubkey: 'p', createdAt: 1);
    final incoming = AudioEvent(id: 'incoming', pubkey: 'p', createdAt: 2);

    test('appends new tracks after existing ones and carries other meta', () {
      final meta = buildAppendedAudioMeta(
        activeMeta: {
          VideoEditorConstants.timelineMarkersStateHistoryKey: [1200],
        },
        existingTracks: [existing],
        newTracks: [incoming],
      );

      expect(
        meta[VideoEditorConstants.timelineMarkersStateHistoryKey],
        equals([1200]),
      );
      expect(
        meta[VideoEditorConstants.audioStateHistoryKey],
        equals([existing.toJson(), incoming.toJson()]),
      );
    });

    test('overwrites any prior audio key in activeMeta', () {
      final meta = buildAppendedAudioMeta(
        activeMeta: {
          VideoEditorConstants.audioStateHistoryKey: ['stale'],
        },
        existingTracks: [existing],
        newTracks: [incoming],
      );

      expect(
        meta[VideoEditorConstants.audioStateHistoryKey],
        equals([existing.toJson(), incoming.toJson()]),
      );
    });

    test('keeps the existing tracks when no new tracks are appended', () {
      final meta = buildAppendedAudioMeta(
        activeMeta: const {},
        existingTracks: [existing],
        newTracks: const [],
      );

      expect(
        meta[VideoEditorConstants.audioStateHistoryKey],
        equals([existing.toJson()]),
      );
    });
  });

  group('video effects', () {
    const vhs = EditorVideoEffect(
      id: 'vhs',
      effect: VideoEffect.vhs(intensity: 0.4),
    );
    const glitch = EditorVideoEffect(
      id: 'glitch',
      effect: VideoEffect.glitch(
        startTime: Duration(seconds: 1),
        endTime: Duration(seconds: 2),
      ),
    );

    Map<String, dynamic> capturedHistoryMeta() =>
        verify(
              () => editor.addHistory(meta: captureAny(named: 'meta')),
            ).captured.single
            as Map<String, dynamic>;

    test('setVideoEffectEntries writes the effects as one history entry', () {
      when(() => stateManager.activeMeta).thenReturn({'other': 1});

      editor.setVideoEffectEntries(const [vhs]);

      final meta = capturedHistoryMeta();
      expect(meta[VideoEditorConstants.effectsStateHistoryKey], [vhs.toMap()]);
      expect(meta['other'], 1);
    });

    test('setVideoEffectEntries leaves no undo step when nothing changed', () {
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.effectsStateHistoryKey: [vhs.toMap()],
      });

      editor.setVideoEffectEntries(const [vhs]);

      verifyNever(() => editor.addHistory(meta: any(named: 'meta')));
    });

    test('removeVideoEffect removes the key with the last effect', () {
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.effectsStateHistoryKey: [vhs.toMap()],
      });

      editor.removeVideoEffect('vhs');

      expect(
        capturedHistoryMeta().containsKey(
          VideoEditorConstants.effectsStateHistoryKey,
        ),
        isFalse,
      );
    });

    test('setVideoEffectTimeline retimes and reorders as one undo step', () {
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.effectsStateHistoryKey: [
          vhs.toMap(),
          glitch.toMap(),
        ],
      });

      editor.setVideoEffectTimeline(
        id: 'vhs',
        startTime: const Duration(seconds: 3),
        endTime: const Duration(seconds: 5),
        listIndex: 1,
      );

      expect(
        capturedHistoryMeta()[VideoEditorConstants.effectsStateHistoryKey],
        [
          glitch.toMap(),
          vhs
              .retimed(
                startTime: const Duration(seconds: 3),
                endTime: const Duration(seconds: 5),
              )
              .toMap(),
        ],
      );
    });

    test('setVideoEffectTimeline updates the meta in place during a drag', () {
      final activeMeta = <String, dynamic>{
        VideoEditorConstants.effectsStateHistoryKey: [glitch.toMap()],
      };
      when(() => stateManager.activeMeta).thenReturn(activeMeta);

      editor.setVideoEffectTimeline(
        id: 'glitch',
        startTime: Duration.zero,
        endTime: const Duration(seconds: 4),
        skipUpdateHistory: true,
      );

      verifyNever(() => editor.addHistory(meta: any(named: 'meta')));
      expect(
        stateManager.videoEffectEntries.single.endTime,
        const Duration(seconds: 4),
      );
    });

    test('separateExclusiveVideoEffects cuts the other Time effect in '
        'place and reports its group', () {
      final echo = EditorVideoEffect.of(
        id: 'echo',
        type: EditorEffectType.echo,
        intensity: 0.5,
        startTime: Duration.zero,
        endTime: const Duration(seconds: 4),
      );
      final timeWarp = EditorVideoEffect.of(
        id: 'timeWarp',
        type: EditorEffectType.timeWarp,
        intensity: 0.5,
        startTime: const Duration(seconds: 3),
        endTime: const Duration(seconds: 6),
      );
      final activeMeta = <String, dynamic>{
        VideoEditorConstants.effectsStateHistoryKey: [
          echo.toMap(),
          timeWarp.toMap(),
        ],
      };
      when(() => stateManager.activeMeta).thenReturn(activeMeta);

      expect(
        editor.separateExclusiveVideoEffects('timeWarp'),
        EditorEffectExclusiveGroup.earlierFrames,
      );

      verifyNever(() => editor.addHistory(meta: any(named: 'meta')));
      expect(
        stateManager.videoEffectEntries.map(
          (e) => (e.id, e.startTime, e.endTime),
        ),
        [
          ('echo', Duration.zero, const Duration(seconds: 3)),
          ('timeWarp', const Duration(seconds: 3), const Duration(seconds: 6)),
        ],
      );
      expect(editor.separateExclusiveVideoEffects('timeWarp'), isNull);
    });

    test('separateExclusiveVideoEffects leaves overlapping flashing effects '
        'alone', () {
      const strobe = EditorVideoEffect(
        id: 'strobe',
        effect: VideoEffect.strobe(
          startTime: Duration.zero,
          endTime: Duration(seconds: 4),
        ),
      );
      const negative = EditorVideoEffect(
        id: 'negative',
        effect: VideoEffect.negativeFlash(
          startTime: Duration(seconds: 3),
          endTime: Duration(seconds: 6),
        ),
      );
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.effectsStateHistoryKey: [
          strobe.toMap(),
          negative.toMap(),
        ],
      });

      expect(editor.separateExclusiveVideoEffects('negative'), isNull);
      expect(
        stateManager.videoEffectEntries.map(
          (e) => (e.id, e.startTime, e.endTime),
        ),
        [
          ('strobe', Duration.zero, const Duration(seconds: 4)),
          ('negative', const Duration(seconds: 3), const Duration(seconds: 6)),
        ],
      );
    });

    test('videoEffectEntries skips an entry this build cannot read and '
        'names one stored without an id after its position', () {
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.effectsStateHistoryKey: [
          {'type': 'sparkle', 'intensity': 1},
          vhs.effect!.toMap(),
          'not-a-map',
        ],
      });

      expect(stateManager.videoEffectEntries, [
        EditorVideoEffect(id: 'effect_1', effect: vhs.effect!),
      ]);
    });

    group('an effect a newer build added', () {
      const fromNewerBuild = {
        'id': 'effect-new',
        'custom': {
          'id': 'divine.fromTheFuture',
          'params': {'intensity': 0.5, 'sha256': 'abc'},
        },
      };

      void storeEffects(List<Object> entries) => when(
        () => stateManager.activeMeta,
      ).thenReturn({VideoEditorConstants.effectsStateHistoryKey: entries});

      Object? storedInPlace() =>
          stateManager.activeMeta[VideoEditorConstants.effectsStateHistoryKey];

      test('stays in its place when another effect changes', () {
        storeEffects([glitch.toMap(), fromNewerBuild, vhs.toMap()]);
        final stronger = vhs.withFades(
          fadeIn: const Duration(seconds: 1),
          fadeOut: Duration.zero,
        );

        editor.setVideoEffectEntries([glitch, stronger]);

        expect(
          capturedHistoryMeta()[VideoEditorConstants.effectsStateHistoryKey],
          [glitch.toMap(), fromNewerBuild, stronger.toMap()],
        );
      });

      test('stays before the effects after it when the one it followed is '
          'removed', () {
        storeEffects([glitch.toMap(), fromNewerBuild, vhs.toMap()]);

        editor.removeVideoEffect('glitch');

        expect(
          capturedHistoryMeta()[VideoEditorConstants.effectsStateHistoryKey],
          [fromNewerBuild, vhs.toMap()],
        );
      });

      test('stays when the last effect this build knows is removed', () {
        storeEffects([vhs.toMap(), fromNewerBuild]);

        editor.removeVideoEffect('vhs');

        expect(
          capturedHistoryMeta()[VideoEditorConstants.effectsStateHistoryKey],
          [fromNewerBuild],
        );
      });

      test('stays while another effect is dragged', () {
        storeEffects([fromNewerBuild, glitch.toMap()]);

        editor.setVideoEffectTimeline(
          id: 'glitch',
          startTime: Duration.zero,
          endTime: const Duration(seconds: 4),
          skipUpdateHistory: true,
        );

        expect(storedInPlace(), [
          fromNewerBuild,
          glitch
              .retimed(
                startTime: Duration.zero,
                endTime: const Duration(seconds: 4),
              )
              .toMap(),
        ]);
      });

      test('stays when a Time effect is cut out of another', () {
        final echo = EditorVideoEffect.of(
          id: 'echo',
          type: EditorEffectType.echo,
          intensity: 0.5,
          startTime: Duration.zero,
          endTime: const Duration(seconds: 4),
        );
        final timeWarp = EditorVideoEffect.of(
          id: 'timeWarp',
          type: EditorEffectType.timeWarp,
          intensity: 0.5,
          startTime: const Duration(seconds: 3),
          endTime: const Duration(seconds: 6),
        );
        storeEffects([echo.toMap(), timeWarp.toMap(), fromNewerBuild]);

        editor.separateExclusiveVideoEffects('timeWarp');

        expect(storedInPlace(), [
          echo
              .retimed(
                startTime: Duration.zero,
                endTime: const Duration(seconds: 3),
              )
              .toMap(),
          timeWarp.toMap(),
          fromNewerBuild,
        ]);
      });
    });

    group('captureOverlaySnapshot', () {
      const echo = EditorVideoEffect.custom(
        id: 'echo-1',
        custom: CustomVideoEffect(
          id: echoVideoEffectId,
          params: {EditorVideoEffect.intensityParam: 0.6},
          startTime: Duration(seconds: 1),
        ),
      );

      setUp(() {
        final sizesManager = _MockSizesManager();
        when(
          () => editor.captureAllLayersWithMeta(
            basePixelRatio: any(named: 'basePixelRatio'),
          ),
        ).thenAnswer((_) async => <ExportedLayer>[]);
        when(() => editor.configs).thenReturn(const ProImageEditorConfigs());
        when(() => editor.sizesManager).thenReturn(sizesManager);
        when(() => sizesManager.bodySize).thenReturn(const Size(400, 600));
        when(() => stateManager.activeFilters).thenReturn(const []);
        when(() => stateManager.activeTuneAdjustments).thenReturn(const []);
        when(() => stateManager.activeBlur).thenReturn(0);
      });

      test('carries the echo beside the built-in effects, so a clip saved '
          'to the library keeps it', () async {
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.effectsStateHistoryKey: [
            vhs.toMap(),
            echo.toMap(),
          ],
        });

        final snapshot = await editor.captureOverlaySnapshot();

        expect(snapshot.effects, [vhs.effect]);
        expect(snapshot.customEffects, [echo.custom]);
      });

      test('is not empty when the echo is the only effect', () async {
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.effectsStateHistoryKey: [echo.toMap()],
        });

        final snapshot = await editor.captureOverlaySnapshot();

        expect(snapshot.effects, isEmpty);
        expect(snapshot.customEffects, [echo.custom]);
        expect(snapshot.isEmpty, isFalse);
      });

      test('leaves out a zoom blur on the beat, which follows the music of '
          'this video', () async {
        final onBeat = EditorVideoEffect.of(
          id: 'zoom-1',
          type: EditorEffectType.zoomBlur,
          intensity: 0.6,
          onBeat: true,
        );
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.effectsStateHistoryKey: [
            echo.toMap(),
            onBeat.toMap(),
          ],
        });

        final snapshot = await editor.captureOverlaySnapshot();

        expect(snapshot.customEffects, [echo.custom]);
      });
    });
  });

  group('captions', () {
    const cue = CaptionCue(
      id: 'cue-1',
      text: 'Hello.',
      start: Duration(milliseconds: 500),
      end: Duration(milliseconds: 2000),
    );
    const track = CaptionTrack(
      presetId: 'classic',
      languageTag: 'en-US',
      cues: [cue],
    );

    Map<String, dynamic> capturedHistoryMeta() =>
        verify(
              () => editor.addHistory(meta: captureAny(named: 'meta')),
            ).captured.single
            as Map<String, dynamic>;

    test('setCaptionState writes the track as one history entry', () {
      when(() => stateManager.activeMeta).thenReturn({'other': 1});

      editor.setCaptionState(track);

      final meta = capturedHistoryMeta();
      expect(
        meta[VideoEditorConstants.captionsStateHistoryKey],
        equals(track.toJson()),
      );
      expect(meta['other'], equals(1));
    });

    test('setCaptionState with null removes the track', () {
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.captionsStateHistoryKey: track.toJson(),
      });

      editor.setCaptionState(null);

      final meta = capturedHistoryMeta();
      expect(
        meta.containsKey(VideoEditorConstants.captionsStateHistoryKey),
        isFalse,
      );
    });

    test('captionTrack getter restores the track and null on malformed', () {
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.captionsStateHistoryKey: track.toJson(),
      });
      expect(stateManager.captionTrack, equals(track));

      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.captionsStateHistoryKey: {'presetId': 42},
      });
      expect(stateManager.captionTrack, isNull);

      when(() => stateManager.activeMeta).thenReturn({});
      expect(stateManager.captionTrack, isNull);

      // A nested non-map cue throws a TypeError inside fromJson; the getter
      // must normalize any parse failure (not only FormatException) to null.
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.captionsStateHistoryKey: {
          'presetId': 'classic',
          'languageTag': 'en-US',
          'cues': ['not-a-map'],
        },
      });
      expect(stateManager.captionTrack, isNull);
    });

    test('removeCaptionCue drops an overlay cue in one history entry', () {
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.captionsStateHistoryKey: track.toJson(),
      });

      editor.removeCaptionCue('cue-1');

      final captured = verify(
        () => editor.addHistory(
          layers: captureAny(named: 'layers'),
          meta: captureAny(named: 'meta'),
        ),
      ).captured;
      expect(captured.first as List<Layer>, isEmpty);
      final meta = captured.last as Map<String, dynamic>;
      final updated = CaptionTrack.fromJson(
        meta[VideoEditorConstants.captionsStateHistoryKey]
            as Map<Object?, Object?>,
      );
      expect(updated.cues, isEmpty);
    });

    test('removeCaptionCue drops a burn-in cue and its layer together', () {
      final captionLayer = TextLayer(
        text: 'Hello.',
        meta: {
          VideoEditorConstants.captionCueMetaKey: true,
          VideoEditorConstants.captionCueIdMetaKey: 'cue-1',
        },
      );
      final otherLayer = TextLayer(text: 'keep');
      when(() => editor.activeLayers).thenReturn([captionLayer, otherLayer]);
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.captionsStateHistoryKey: track.toJson(),
      });

      editor.removeCaptionCue('cue-1');

      final captured = verify(
        () => editor.addHistory(
          layers: captureAny(named: 'layers'),
          meta: captureAny(named: 'meta'),
        ),
      ).captured;
      // The caption layer is dropped; the unrelated layer is kept.
      expect(captured.first, equals([otherLayer]));
      final meta = captured.last as Map<String, dynamic>;
      final updated = CaptionTrack.fromJson(
        meta[VideoEditorConstants.captionsStateHistoryKey]
            as Map<Object?, Object?>,
      );
      expect(updated.cues, isEmpty);
    });

    test('removeCaptionCue is a no-op when nothing matches', () {
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.captionsStateHistoryKey: track.toJson(),
      });

      editor.removeCaptionCue('missing');

      verifyNever(
        () => editor.addHistory(
          layers: any(named: 'layers'),
          meta: any(named: 'meta'),
        ),
      );
    });

    test('setCaptionCueTimeline retimes the cue as a history entry', () {
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.captionsStateHistoryKey: track.toJson(),
      });

      editor.setCaptionCueTimeline(
        cueId: 'cue-1',
        startTime: const Duration(milliseconds: 800),
      );

      final meta = capturedHistoryMeta();
      final updated = CaptionTrack.fromJson(
        meta[VideoEditorConstants.captionsStateHistoryKey]
            as Map<Object?, Object?>,
      );
      expect(
        updated.cues.single.start,
        equals(const Duration(milliseconds: 800)),
      );
      expect(
        updated.cues.single.end,
        equals(const Duration(milliseconds: 2000)),
      );
    });

    test(
      'setCaptionCueTimeline retimes a burn-in cue layer and meta atomically '
      'without mutating the current history entry',
      () {
        final captionLayer = TextLayer(
          text: 'Hello.',
          meta: {
            VideoEditorConstants.captionCueMetaKey: true,
            VideoEditorConstants.captionCueIdMetaKey: 'cue-1',
          },
          startTime: const Duration(milliseconds: 500),
          endTime: const Duration(milliseconds: 2000),
        );
        final otherLayer = TextLayer(text: 'keep');
        when(
          () => editor.activeLayers,
        ).thenReturn([captionLayer, otherLayer]);
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.captionsStateHistoryKey: track.toJson(),
        });

        editor.setCaptionCueTimeline(
          cueId: 'cue-1',
          startTime: const Duration(milliseconds: 800),
          endTime: const Duration(milliseconds: 2500),
        );

        final captured = verify(
          () => editor.addHistory(
            layers: captureAny(named: 'layers'),
            meta: captureAny(named: 'meta'),
          ),
        ).captured;

        // The new entry carries a retimed COPY of the burn-in layer plus the
        // updated caption meta in one undo step.
        final layers = captured.first as List<Layer>;
        final retimed = layers.firstWhere(
          (l) => l.meta?[VideoEditorConstants.captionCueIdMetaKey] == 'cue-1',
        );
        expect(retimed, isNot(same(captionLayer)));
        expect(retimed.startTime, equals(const Duration(milliseconds: 800)));
        expect(retimed.endTime, equals(const Duration(milliseconds: 2500)));
        expect(layers, contains(otherLayer));

        final meta = captured.last as Map<String, dynamic>;
        final updated = CaptionTrack.fromJson(
          meta[VideoEditorConstants.captionsStateHistoryKey]
              as Map<Object?, Object?>,
        );
        expect(
          updated.cues.single.start,
          equals(const Duration(milliseconds: 800)),
        );
        expect(
          updated.cues.single.end,
          equals(const Duration(milliseconds: 2500)),
        );

        // The previous entry's layer is left untouched, so undo restores the
        // burned-in text and the CC track at the same (old) timing.
        expect(
          captionLayer.startTime,
          equals(const Duration(milliseconds: 500)),
        );
        expect(
          captionLayer.endTime,
          equals(const Duration(milliseconds: 2000)),
        );
      },
    );

    test('setCaptionCueTimeline keeps a karaoke layer lighting up each word '
        'when it is spoken', () {
      const spoken = CaptionCue(
        id: 'cue-1',
        text: 'Hello there',
        start: Duration(milliseconds: 500),
        end: Duration(milliseconds: 2000),
        words: [
          CaptionSegment(
            text: 'Hello',
            start: Duration(milliseconds: 600),
            end: Duration(milliseconds: 900),
          ),
          CaptionSegment(
            text: 'there',
            start: Duration(milliseconds: 1200),
            end: Duration(milliseconds: 1600),
          ),
        ],
      );
      final captionLayer = TextLayer(
        text: 'Hello there',
        meta: {
          VideoEditorConstants.captionCueMetaKey: true,
          VideoEditorConstants.captionCueIdMetaKey: 'cue-1',
        },
        startTime: spoken.start,
        endTime: spoken.end,
        highlights: captionWordHighlights(spoken),
      );
      when(() => editor.activeLayers).thenReturn([captionLayer]);
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.captionsStateHistoryKey: track
            .copyWith(presetId: 'karaoke', cues: [spoken])
            .toJson(),
      });

      // Trim the start past "Hello": the words stay where they are spoken.
      editor.setCaptionCueTimeline(
        cueId: 'cue-1',
        startTime: const Duration(milliseconds: 1000),
      );

      final layers =
          verify(
                () => editor.addHistory(
                  layers: captureAny(named: 'layers'),
                  meta: any(named: 'meta'),
                ),
              ).captured.single
              as List<Layer>;
      final retimed = layers.single as TextLayer;
      expect(
        retimed.highlights.map((h) => (h.start, h.startTime, h.endTime)),
        [
          (0, Duration.zero, const Duration(milliseconds: 200)),
          (
            6,
            const Duration(milliseconds: 200),
            const Duration(milliseconds: 1000),
          ),
        ],
      );
      // The previous history entry keeps its own highlights for undo.
      expect(captionLayer.highlights, captionWordHighlights(spoken));
    });

    group('setCaptionCueTimeline refits', () {
      const spoken = CaptionCue(
        id: 'cue-1',
        text: 'Hello there',
        start: Duration(milliseconds: 500),
        end: Duration(milliseconds: 2500),
        words: [
          CaptionSegment(
            text: 'Hello',
            start: Duration(milliseconds: 600),
            end: Duration(milliseconds: 900),
          ),
          CaptionSegment(
            text: 'there',
            start: Duration(milliseconds: 1200),
            end: Duration(milliseconds: 1600),
          ),
        ],
      );

      /// Trims the end of [spoken] to [end], burned in with [presetId], and
      /// returns its layer: a new history entry, or the current one while the
      /// handle is still [dragging].
      TextLayer trim(
        String presetId, {
        required Duration end,
        required bool dragging,
      }) {
        final preset = CaptionStylePreset.byId(presetId);
        expect(preset.id, presetId);
        final captionLayer = TextLayer(
          text: spoken.text,
          meta: {
            VideoEditorConstants.captionCueMetaKey: true,
            VideoEditorConstants.captionCueIdMetaKey: spoken.id,
          },
          startTime: spoken.start,
          endTime: spoken.end,
          animations: [...preset.enter, ...preset.leave].toLayerAnimations(),
        );
        when(() => editor.activeLayers).thenReturn([captionLayer]);
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.captionsStateHistoryKey: track
              .copyWith(presetId: presetId, cues: [spoken])
              .toJson(),
        });
        editor.setCaptionCueTimeline(
          cueId: spoken.id,
          endTime: end,
          skipUpdateHistory: dragging,
        );
        if (dragging) return captionLayer;
        final layers =
            verify(
                  () => editor.addHistory(
                    layers: captureAny(named: 'layers'),
                    meta: any(named: 'meta'),
                  ),
                ).captured.single
                as List<Layer>;
        return layers.single as TextLayer;
      }

      for (final dragging in [false, true]) {
        test('the words that stay lit (dragging: $dragging)', () {
          final layer = trim(
            'singAlong',
            end: const Duration(milliseconds: 2000),
            dragging: dragging,
          );

          expect(layer.highlights.map((h) => (h.start, h.end)), [
            (0, 5),
            (0, 11),
          ]);
        });

        for (final presetId in ['wordByWord', 'oneWord']) {
          test('the words of $presetId in a cue that ends before the first one '
              'is spoken (dragging: $dragging)', () {
            final end =
                spoken.words.first.start - const Duration(milliseconds: 10);
            final layer = trim(presetId, end: end, dragging: dragging);

            // Without a lit word the canvas and the export show the whole text.
            expect(layer.highlights, hasLength(spoken.words.length));
            for (
              var time = spoken.start;
              time < end;
              time += const Duration(milliseconds: 1)
            ) {
              expect(layer.highlightIndexAt(time), isNotNull, reason: '$time');
            }
          });
        }

        test('the typing to a shorter cue (dragging: $dragging)', () {
          final layer = trim(
            'typing',
            end: const Duration(milliseconds: 900),
            dragging: dragging,
          );

          final typing = layer.animations.firstWhere(
            (a) => a.isTextReveal,
          );
          expect(typing.duration, const Duration(milliseconds: 280));
          // The fade out is left as it is.
          expect(
            layer.animations.last.duration,
            CaptionStylePreset.byId('typing').leave.single.duration,
          );
        });
      }
    });

    test('setCaptionCueTimeline lights the words again after a drag left '
        'none lit', () {
      const spoken = CaptionCue(
        id: 'cue-1',
        text: 'Hello there world',
        start: Duration(seconds: 2),
        end: Duration(milliseconds: 3500),
        words: [
          CaptionSegment(
            text: 'Hello',
            start: Duration(seconds: 2),
            end: Duration(milliseconds: 2400),
          ),
          CaptionSegment(
            text: 'there',
            start: Duration(milliseconds: 2500),
            end: Duration(milliseconds: 2900),
          ),
          CaptionSegment(
            text: 'world',
            start: Duration(seconds: 3),
            end: Duration(milliseconds: 3400),
          ),
        ],
      );
      final captionLayer = TextLayer(
        text: spoken.text,
        meta: {
          VideoEditorConstants.captionCueMetaKey: true,
          VideoEditorConstants.captionCueIdMetaKey: 'cue-1',
        },
        startTime: spoken.start,
        endTime: spoken.end,
        highlights: captionWordHighlights(spoken),
      );
      when(() => editor.activeLayers).thenReturn([captionLayer]);
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.captionsStateHistoryKey: track
            .copyWith(presetId: 'karaoke', cues: [spoken])
            .toJson(),
      });

      void drag({Duration? start, Duration? end}) =>
          editor.setCaptionCueTimeline(
            cueId: 'cue-1',
            startTime: start,
            endTime: end,
            skipUpdateHistory: true,
          );

      // The start handle goes left of every word, then the end handle is
      // pulled back before the first word: the words stay where they are
      // spoken, so no word lights up.
      drag(start: const Duration(milliseconds: 500));
      drag(end: const Duration(milliseconds: 1500));
      expect(captionLayer.highlights, isEmpty);

      // Pulled out again in the same drag, the words light up once more.
      drag(end: const Duration(milliseconds: 3500));

      expect(captionLayer.highlights, hasLength(3));
    });

    test('setCaptionCueTimeline moves the words with a moved cue', () {
      const spoken = CaptionCue(
        id: 'cue-1',
        text: 'Hello there',
        start: Duration(milliseconds: 500),
        end: Duration(milliseconds: 2000),
        words: [
          CaptionSegment(
            text: 'Hello',
            start: Duration(milliseconds: 600),
            end: Duration(milliseconds: 900),
          ),
          CaptionSegment(
            text: 'there',
            start: Duration(milliseconds: 1200),
            end: Duration(milliseconds: 1600),
          ),
        ],
      );
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.captionsStateHistoryKey: track
            .copyWith(cues: [spoken])
            .toJson(),
      });

      // Dragged later and clamped at the video end, so the length changes.
      editor.setCaptionCueTimeline(
        cueId: 'cue-1',
        startTime: const Duration(milliseconds: 1500),
        endTime: const Duration(milliseconds: 2800),
        moved: true,
      );

      final updated = CaptionTrack.fromJson(
        capturedHistoryMeta()[VideoEditorConstants.captionsStateHistoryKey]
            as Map<Object?, Object?>,
      );
      expect(updated.cues.single.words.map((w) => w.start), [
        const Duration(milliseconds: 1600),
        const Duration(milliseconds: 2200),
      ]);
    });

    test('setCaptionCueTimeline mutates meta in-place during drags', () {
      final activeMeta = <String, dynamic>{
        VideoEditorConstants.captionsStateHistoryKey: track.toJson(),
      };
      when(() => stateManager.activeMeta).thenReturn(activeMeta);

      editor.setCaptionCueTimeline(
        cueId: 'cue-1',
        endTime: const Duration(milliseconds: 1500),
        skipUpdateHistory: true,
      );

      verifyNever(() => editor.addHistory(meta: any(named: 'meta')));
      final updated = CaptionTrack.fromJson(
        activeMeta[VideoEditorConstants.captionsStateHistoryKey]
            as Map<Object?, Object?>,
      );
      expect(
        updated.cues.single.end,
        equals(const Duration(milliseconds: 1500)),
      );
    });

    test('setCaptionCueTimeline stores the given range verbatim', () {
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.captionsStateHistoryKey: track.toJson(),
      });

      // Minimum-duration and collision policy live in resolveCaptionTrim at
      // the interaction layer; the store write must not second-guess it by
      // moving the fixed opposite edge.
      editor.setCaptionCueTimeline(
        cueId: 'cue-1',
        endTime: const Duration(milliseconds: 510),
      );

      final meta = capturedHistoryMeta();
      final updated = CaptionTrack.fromJson(
        meta[VideoEditorConstants.captionsStateHistoryKey]
            as Map<Object?, Object?>,
      );
      expect(
        updated.cues.single.end,
        equals(const Duration(milliseconds: 510)),
      );
    });

    test('setCaptionCueTimeline ignores unknown cues and missing tracks', () {
      when(() => stateManager.activeMeta).thenReturn({
        VideoEditorConstants.captionsStateHistoryKey: track.toJson(),
      });
      editor.setCaptionCueTimeline(cueId: 'nope', startTime: Duration.zero);

      when(() => stateManager.activeMeta).thenReturn({});
      editor.setCaptionCueTimeline(cueId: 'cue-1', startTime: Duration.zero);

      verifyNever(() => editor.addHistory(meta: any(named: 'meta')));
    });
  });
}
