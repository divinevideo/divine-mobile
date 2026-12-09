// ABOUTME: Checks baked flashing markers across real timeline and detached
// ABOUTME: video inputs, including SDK-decoded active draft history.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/draft_content_warning_extensions.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/utils/baked_flashing_effects.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_image_editor/shared/services/import_export/constants/export_import_version.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show EditorVideo, VideoEffect;

DivineVideoClip _clip({required bool marked}) => DivineVideoClip(
  id: 'source',
  video: EditorVideo.file('/documents/source.mp4'),
  duration: const Duration(seconds: 6),
  recordedAt: DateTime(2026),
  targetAspectRatio: model.AspectRatio.vertical,
  originalAspectRatio: 9 / 16,
  hasBakedFlashingEffects: marked,
);

Map<String, dynamic> _meta({required bool marked}) => DetachedClipLayerData(
  clip: _clip(marked: marked),
  layerId: 'detached',
).toMeta();

WidgetLayer _layer(Map<String, dynamic> meta) => WidgetLayer(
  widget: const SizedBox.shrink(),
  exportConfigs: WidgetLayerExportConfigs(id: 'detached', meta: meta),
);

Map<String, dynamic> _history({
  required int position,
  required List<List<Map<String, dynamic>>> steps,
}) => {
  'version': ExportImportVersion.latest,
  'position': position,
  'references': {
    'detached': {
      'id': 'detached',
      'type': 'widget',
      'exportConfigs': {'id': 'detached', 'meta': _meta(marked: true)},
    },
  },
  'history': [
    for (final layers in steps) {'layers': layers},
  ],
};

void main() {
  group('baked flashing effects', () {
    test('finds a mark on either a timeline clip or a detached video', () {
      expect(hasBakedFlashingEffects(clips: [_clip(marked: true)]), isTrue);
      expect(
        hasBakedFlashingEffects(layers: [_layer(_meta(marked: true))]),
        isTrue,
      );
      expect(
        hasBakedFlashingEffects(
          clips: [_clip(marked: false)],
          layers: [_layer(_meta(marked: false)), _layer(_meta(marked: true))],
        ),
        isTrue,
      );
      expect(
        hasBakedFlashingEffects(
          clips: [_clip(marked: false)],
          layers: [_layer(_meta(marked: false))],
        ),
        isFalse,
      );
    });

    test(
      'ignores unrelated or unreadable layers carrying marker-shaped data',
      () {
        expect(
          hasBakedFlashingEffects(
            layers: [
              TextLayer(text: 'text', meta: _meta(marked: true)),
              _layer({'kind': detachedClipLayerKind, 'clip': 'unreadable'}),
              _layer({
                'kind': detachedClipLayerKind,
                'clip': {'id': 42},
              }),
              _layer({
                'kind': 'divine.other',
                'clip': _clip(marked: true).toJson(),
              }),
            ],
          ),
          isFalse,
        );
      },
    );

    test('resolves active reference patches instead of stale base or redo', () {
      final history = _history(
        position: 1,
        steps: [
          [
            {'id': 'detached'},
          ],
          [
            {
              'id': 'detached',
              'exportConfigs': {
                'id': 'detached',
                'meta': _meta(marked: false),
              },
            },
          ],
          [
            {'id': 'detached'},
          ],
        ],
      );
      expect(
        hasBakedFlashingEffects(layers: activeEditorHistoryLayers(history)),
        isFalse,
      );
      history['position'] = 0;
      expect(
        hasBakedFlashingEffects(layers: activeEditorHistoryLayers(history)),
        isTrue,
      );
    });

    test('a deleted or not-yet-redone layer contributes no warning', () {
      final deleted = _history(
        position: 1,
        steps: [
          [
            {'id': 'detached'},
          ],
          [],
          [
            {'id': 'detached'},
          ],
        ],
      );
      expect(
        hasBakedFlashingEffects(layers: activeEditorHistoryLayers(deleted)),
        isFalse,
      );
      expect(
        activeEditorHistoryLayers({'position': -1, 'history': []}),
        isEmpty,
      );
      expect(activeEditorHistoryLayers({'history': 'unreadable'}), isEmpty);
    });

    test('draft fallback follows the active detached video until measured', () {
      final history = _history(
        position: 0,
        steps: [
          [
            {'id': 'detached'},
          ],
          [],
        ],
      );
      final draft = DivineVideoDraft.create(
        clips: [_clip(marked: false)],
        title: '',
        description: '',
        hashtags: const {},
        selectedApproach: 'video',
        editorStateHistory: history,
        // A stale Next still has a strobe; active history decides both effects
        // and layers, so deleting the layer must not resurrect that old effect.
        editorEditingParameters: {
          'meta': {
            VideoEditorConstants.effectsStateHistoryKey: [
              const VideoEffect.strobe().toMap(),
            ],
          },
        },
      );
      expect(draft.requiredContentWarnings, {ContentLabel.flashingLights});
      final current = _clip(marked: false)
          .copyWith(flashCheck: const ClipFlashCheck());
      expect(
        draft.copyWith(finalRenderedClip: current).requiredContentWarnings,
        isEmpty,
      );
      final outdated = current.copyWith(
        flashCheck: const ClipFlashCheck(version: 0),
      );
      expect(
        draft.copyWith(finalRenderedClip: outdated).requiredContentWarnings,
        {ContentLabel.flashingLights},
      );
      final withoutLayer = draft.copyWith(
        editorStateHistory: _history(
          position: 1,
          steps: [
            [
              {'id': 'detached'},
            ],
            [],
          ],
        ),
      );
      expect(withoutLayer.requiredContentWarnings, isEmpty);
    });
  });
}
