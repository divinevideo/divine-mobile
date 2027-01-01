import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' show AspectRatio, AudioEvent;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show ChromaKey, EditorVideo;

const _key = ClipChromaKey(key: ChromaKey.greenScreen());
const String _clipsKey = VideoEditorConstants.clipsStateHistoryKey;
const String _audioKey = VideoEditorConstants.audioStateHistoryKey;

DivineVideoClip _clip(String id) => DivineVideoClip(
  id: id,
  video: EditorVideo.file('/documents/$id.mp4'),
  duration: const Duration(seconds: 3),
  recordedAt: DateTime(2026),
  targetAspectRatio: .vertical,
  originalAspectRatio: 9 / 16,
  thumbnailPath: '/documents/${id}_raw.jpg',
);

List<DivineVideoClip> _clipsIn(EditorStateHistory entry) => [
  for (final json
      in (entry.meta[_clipsKey] as List).cast<Map<String, dynamic>>())
    DivineVideoClip.fromJson(json, '/documents'),
];

void main() {
  group('VideoEditorHistoryExtensions', () {
    group('compositionAspectRatio', () {
      StateManager managerWith(Map<String, dynamic> meta) =>
          StateManager(onStateHistoryChange: null, activeBackgroundImage: null)
            ..stateHistory = [EditorStateHistory(meta: meta)];

      test("reads the first clip's shape in the current entry", () {
        final manager = managerWith({
          _clipsKey: [
            _clip('a').copyWith(targetAspectRatio: .square).toJson(),
            _clip('b').toJson(),
          ],
        });

        expect(manager.compositionAspectRatio, AspectRatio.square);
      });

      test('is null for an entry without clips', () {
        expect(managerWith(const {}).compositionAspectRatio, isNull);
        expect(
          managerWith(const {_clipsKey: <Object>[]}).compositionAspectRatio,
          isNull,
        );
      });
    });

    group('addStartingAudioTrack', () {
      final song = AudioEvent(
        id: 'song',
        pubkey: 'a' * 64,
        createdAt: 0,
        url: 'https://example.com/song.mp3',
      );
      final edited = song.copyWith(id: 'edited');

      test('fills only the entries that store no sounds', () {
        final manager =
            StateManager(
                onStateHistoryChange: null,
                activeBackgroundImage: null,
              )
              ..stateHistory = [
                EditorStateHistory(),
                EditorStateHistory(
                  meta: {
                    _audioKey: [edited.toJson()],
                  },
                ),
                // Its sounds were deleted.
                EditorStateHistory(meta: const {_audioKey: <Object>[]}),
              ]
              ..addStartingAudioTrack(song);

        final tracks = [
          for (var i = 0; i < manager.stateHistory.length; i++)
            (manager
                  ..historyPointer = i
                  ..updateActiveItems())
                .audioTracks,
        ];
        expect(tracks, [
          [song],
          [edited],
          isEmpty,
        ]);
      });

      test('shows on the current entry without reporting a change', () {
        var changes = 0;
        final manager = StateManager(
          onStateHistoryChange: () => changes++,
          activeBackgroundImage: null,
        )..stateHistory = [EditorStateHistory()];
        changes = 0;

        manager.addStartingAudioTrack(song);

        expect(manager.audioTracks, [song]);
        expect(changes, isZero);
      });
    });

    group('seriesCuts', () {
      StateManager managerWith(Map<String, dynamic> meta) =>
          StateManager(onStateHistoryChange: null, activeBackgroundImage: null)
            ..stateHistory = [EditorStateHistory(meta: meta)];

      test('reads the cuts of the current entry in order', () {
        final manager = managerWith(const {
          VideoEditorConstants.seriesCutsStateHistoryKey: [9000, 4000],
        });

        expect(manager.seriesCuts, const [
          Duration(seconds: 4),
          Duration(seconds: 9),
        ]);
      });

      test('is null for an entry from before the first cut edit', () {
        expect(managerWith(const {}).seriesCuts, isNull);
      });

      test('is empty for an entry where every cut was removed', () {
        expect(
          managerWith(const {
            VideoEditorConstants.seriesCutsStateHistoryKey: <int>[],
          }).seriesCuts,
          isEmpty,
        );
      });
    });

    group('adoptCapturedChromaKeyBakes', () {
      test('keys the raw take in every entry without adding one', () {
        final take = _clip('take').copyWith(captureChromaKey: _key);
        final other = _clip('other');
        final keyed = take.copyWith(
          video: EditorVideo.file('/documents/take_keyed.mp4'),
          chromaKey: _key,
          chromaKeySourcePath: '/documents/take.mp4',
          clearCaptureChromaKey: true,
          thumbnailPath: '/documents/take_keyed.jpg',
        );
        final manager =
            StateManager(
                onStateHistoryChange: null,
                activeBackgroundImage: null,
              )
              ..stateHistory = [
                EditorStateHistory(
                  meta: {
                    _clipsKey: [take.toJson()],
                  },
                ),
                EditorStateHistory(
                  meta: {
                    _clipsKey: [
                      take
                          .copyWith(
                            trimStart: const Duration(milliseconds: 400),
                          )
                          .toJson(),
                      other.toJson(),
                    ],
                  },
                ),
              ]
              ..historyPointer = 1;

        final changed = manager.adoptCapturedChromaKeyBakes([
          keyed,
        ], '/documents');

        expect(changed, isTrue);
        expect(manager.stateHistory, hasLength(2));
        expect(manager.historyPointer, 1);
        for (final entry in manager.stateHistory) {
          final held = _clipsIn(entry).firstWhere((c) => c.id == 'take');
          // Undo can no longer reach the raw take.
          expect(held.video?.file?.path, '/documents/take_keyed.mp4');
          expect(held.chromaKey, _key);
          expect(held.hasPendingCaptureChromaKey, isFalse);
        }
        final latest = _clipsIn(manager.stateHistory.last);
        // The entry's own edits stay, and so do the other clips.
        expect(latest.first.trimStart, const Duration(milliseconds: 400));
        expect(latest.last.video?.file?.path, '/documents/other.mp4');
        expect(
          manager.clipSnapshots('/documents').first.chromaKey,
          _key,
          reason: 'the active entry is refreshed too',
        );
      });
    });

    group('adoptStartingLayers', () {
      test('puts the layers into every entry without adding one or touching '
          "the entry's own metadata", () {
        final manager =
            StateManager(
                onStateHistoryChange: null,
                activeBackgroundImage: null,
              )
              ..stateHistory = [
                EditorStateHistory(),
                EditorStateHistory(meta: const {'edit': 'kept'}),
              ]
              ..historyPointer = 1;

        manager.adoptStartingLayers([
          WidgetLayer(id: 'watermark', widget: const SizedBox.shrink()),
        ]);

        expect(manager.stateHistory, hasLength(2));
        // Undo cannot take the layer away.
        for (final entry in manager.stateHistory) {
          expect(entry.layers.single.id, 'watermark');
        }
        expect(manager.stateHistory.last.meta, {'edit': 'kept'});
      });
    });

    group('adoptSecondaryCameraLayers', () {
      const placedKey =
          VideoEditorConstants.placedSecondaryCameraTakesStateHistoryKey;

      WidgetLayer pip(String id) =>
          WidgetLayer(id: id, widget: const SizedBox.shrink());

      StateManager managerWith(List<EditorStateHistory> entries) =>
          StateManager(onStateHistoryChange: null, activeBackgroundImage: null)
            ..stateHistory = entries
            ..historyPointer = entries.length - 1;

      test('puts the layers into every entry without adding one', () {
        final drawing = WidgetLayer(
          id: 'drawing',
          widget: const SizedBox.shrink(),
        );
        final manager = managerWith([
          EditorStateHistory(),
          EditorStateHistory(
            layers: [drawing],
            meta: {
              _clipsKey: [_clip('a').toJson()],
            },
          ),
        ]);

        manager.adoptSecondaryCameraLayers([pip('pip')], ['a_second']);

        expect(manager.stateHistory, hasLength(2));
        expect(manager.historyPointer, 1);
        // Undo can no longer take the second camera away.
        for (final entry in manager.stateHistory) {
          expect(entry.layers.map((layer) => layer.id), contains('pip'));
        }
        expect(manager.activeLayers.map((layer) => layer.id), [
          'drawing',
          'pip',
        ]);
        // The entry's own metadata stays.
        expect(_clipsIn(manager.stateHistory.last).single.id, 'a');
      });

      test('gives every entry a copy of its own', () {
        final manager = managerWith([
          EditorStateHistory(),
          EditorStateHistory(),
        ]);

        manager.adoptSecondaryCameraLayers([pip('pip')], ['a_second']);

        expect(
          identical(
            manager.stateHistory.first.layers.single,
            manager.stateHistory.last.layers.single,
          ),
          isFalse,
          reason: 'moving the active layer must not move it in older entries',
        );
      });

      test('records the takes as placed in every entry', () {
        final manager = managerWith([
          EditorStateHistory(),
          EditorStateHistory(
            meta: const {
              placedKey: ['a_second'],
            },
          ),
        ]);

        manager.adoptSecondaryCameraLayers([pip('pip')], ['b_second']);

        expect(manager.placedSecondaryCameraTakeIds, {'a_second', 'b_second'});
        expect(manager.stateHistory.first.meta[placedKey], ['b_second']);
        expect(
          manager.stateHistory.last.meta[placedKey],
          unorderedEquals(['a_second', 'b_second']),
        );
      });
    });

    group('placedSecondaryCameraTakeIds', () {
      test('is empty for a history without placed takes', () {
        final manager = StateManager(
          onStateHistoryChange: null,
          activeBackgroundImage: null,
        )..stateHistory = [EditorStateHistory()];

        expect(manager.placedSecondaryCameraTakeIds, isEmpty);
      });

      test('reads the record from any entry and skips values not ids', () {
        final manager =
            StateManager(
                onStateHistoryChange: null,
                activeBackgroundImage: null,
              )
              ..stateHistory = [
                EditorStateHistory(),
                EditorStateHistory(
                  meta: const {
                    VideoEditorConstants
                        .placedSecondaryCameraTakesStateHistoryKey: [
                      'a_second',
                      42,
                    ],
                  },
                ),
              ];

        expect(manager.placedSecondaryCameraTakeIds, {'a_second'});
      });
    });

    group('placeCaptureLooks', () {
      const placedKey = VideoEditorConstants.placedCaptureLooksStateHistoryKey;
      final looked = _clip('a').copyWith(
        captureLook: const CaptureLook(contrast: 0.2),
      );

      Map<String, dynamic> holding(List<DivineVideoClip> clips) => {
        _clipsKey: [for (final clip in clips) clip.toJson()],
      };

      StateManager managerWith(List<EditorStateHistory> entries) =>
          StateManager(onStateHistoryChange: null, activeBackgroundImage: null)
            ..stateHistory = entries
            ..historyPointer = entries.length - 1;

      Set<String> place(StateManager manager) => manager.placeCaptureLooks(
        documentsPath: '/documents',
        newSetId: () => 'look',
      );

      test('puts the set into the entry that holds the take', () {
        final brightness = TuneAdjustmentMatrix(
          id: 'brightness',
          value: 0.1,
          matrix: const [],
        );
        final manager = managerWith([
          EditorStateHistory(
            tuneAdjustments: [brightness],
            meta: holding([_clip('x'), looked]),
          ),
        ]);

        expect(place(manager), {'a'});

        expect(manager.stateHistory, hasLength(1));
        final tunes = manager.activeTuneAdjustments;
        expect(tunes.first.id, 'brightness');
        expect(tunes.last.startTime, const Duration(seconds: 3));
        expect(tunes.last.endTime, const Duration(seconds: 6));
        expect(manager.activeMeta[placedKey], ['a']);
      });

      test('puts the filter of a take into the entry as a filter', () {
        final filtered = _clip('a').copyWith(
          captureLook: const CaptureLook(filter: 'Clarendon'),
        );
        final manager = managerWith([
          EditorStateHistory(meta: holding([_clip('x'), filtered])),
        ]);

        expect(place(manager), {'a'});

        final filter = manager.activeFilters.single;
        expect(filter.name, 'Clarendon');
        expect(filter.matrices, isNotEmpty);
        expect(filter.startTime, const Duration(seconds: 3));
        expect(filter.endTime, const Duration(seconds: 6));
        expect(manager.activeTuneAdjustments, isEmpty);
        expect(manager.activeMeta[placedKey], ['a']);
      });

      test('leaves out the entries from before the take joined', () {
        final manager = managerWith([
          EditorStateHistory(meta: holding([_clip('x')])),
          EditorStateHistory(meta: holding([_clip('x'), looked])),
        ]);

        place(manager);

        // Undo takes the take away, and its look with it.
        expect(manager.stateHistory.first.tuneAdjustments, isEmpty);
        expect(manager.stateHistory.first.meta[placedKey], isNull);
        expect(manager.stateHistory.last.tuneAdjustments, isNotEmpty);
      });

      group('an entry without a clip list', () {
        // An imported history starts with one, ahead of the saved entries.
        test('holds the clips of the next entry', () {
          final manager = managerWith([
            EditorStateHistory(),
            EditorStateHistory(
              meta: {
                ...holding([_clip('x'), looked]),
                placedKey: ['a'],
              },
            ),
          ]);

          place(manager);

          // Undo back to the start keeps the look.
          final first = manager.stateHistory.first;
          expect(
            first.tuneAdjustments.single.startTime,
            const Duration(seconds: 3),
          );
          expect(first.meta[placedKey], ['a']);
          expect(manager.stateHistory.last.tuneAdjustments, isEmpty);
        });

        test('holds the clips on the timeline when it is the only one', () {
          final manager = managerWith([EditorStateHistory()]);

          final placed = manager.placeCaptureLooks(
            documentsPath: '/documents',
            newSetId: () => 'look',
            liveClips: [looked],
          );

          expect(placed, {'a'});
          expect(manager.activeTuneAdjustments, isNotEmpty);
        });
      });

      test('leaves a take alone whose look the entry placed already', () {
        // The creator deleted the set this entry placed.
        final manager = managerWith([
          EditorStateHistory(
            meta: {
              ...holding([looked]),
              placedKey: ['a'],
            },
          ),
        ]);

        expect(place(manager), isEmpty);
        expect(manager.activeTuneAdjustments, isEmpty);
      });
    });

    group('editorHistoryHasEntries', () {
      test('is false for a history a session without edits exports', () {
        expect(
          editorHistoryHasEntries({'version': '1', 'position': -1}),
          isFalse,
        );
        expect(editorHistoryHasEntries(const {}), isFalse);
      });

      test('is true once the history holds an entry', () {
        expect(
          editorHistoryHasEntries({
            'history': [<String, dynamic>{}],
          }),
          isTrue,
        );
      });
    });
  });
}
