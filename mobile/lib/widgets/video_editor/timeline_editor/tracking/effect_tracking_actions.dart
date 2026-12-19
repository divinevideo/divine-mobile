// ABOUTME: Pins a video effect's centre to a moving object: frames the object,
// ABOUTME: tracks it, and moves the centre along its path (#11691).

import 'package:collection/collection.dart' show IterableExtension;
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/layer_tracking/layer_tracking_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/extensions/layer_tracking.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/timeline_overlay_item.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/layer_track_target.dart';
import 'package:openvine/models/video_editor/track_frame_mapping.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/tracking/layer_track_region_picker.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show VideoObjectTrack;

/// Whether the centre of an effect of [type] can follow a tracked object:
/// every effect whose centre can be moved both ways (see
/// [EditorEffectType.canFollowObject]).
bool canTrackEffect(EditorEffectType? type) => type?.canFollowObject ?? false;

/// Lets the creator frame the object the centre of the effect [effectId],
/// selected in the timeline as [item], should follow, then tracks it.
///
/// As for a layer (see `trackLayerObject`), the object is marked on the
/// frame at the playhead, moved onto the effect's start first when it lies
/// outside the effect, and followed through the clip under it as far as
/// that clip goes. The box starts on the effect's centre at that moment.
/// [LayerTrackingResultListener] moves the centre along the path once the
/// cubit has it.
Future<void> trackEffectCenter(
  BuildContext context,
  String effectId, {
  required TimelineOverlayItem item,
}) async {
  final cubit = context.read<LayerTrackingCubit>();
  if (cubit.state.isTracking) return;
  final scope = VideoEditorScope.of(context);
  final effect = scope.editor?.stateManager.videoEffectEntries.firstWhereOrNull(
    (e) => e.id == effectId,
  );
  if (effect == null || !canTrackEffect(effect.type)) return;
  final mainBloc = context.read<VideoEditorMainBloc>();

  var time = scope.playTimeNotifier.value;
  if (!item.showsAt(time)) {
    time = item.startTime;
    mainBloc.add(VideoEditorSeekRequested(time));
  }
  final target = layerTrackTargetFor(
    clips: context.read<ClipEditorBloc>().state.clips,
    anchor: time,
    layerStart: item.startTime,
    layerEnd: item.endTime,
  );
  if (target == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(
        context.l10n.videoEditorTrackUnavailable,
      ),
    );
    return;
  }

  final center = effect.centerAt(
    target.anchor - (effect.startTime ?? Duration.zero),
  );
  final region = await pickLayerTrackRegion(
    context,
    // Read live: the canvas resizes as the timeline collapses.
    layerCenter: () => TrackFrameMapping(
      canvasSize: scope.canvasGeometry.renderSize,
      videoAspectRatio: target.videoAspectRatio,
      targetAspectRatio: target.targetAspectRatio,
    ).layerOffsetOf(center),
    videoAspectRatio: target.videoAspectRatio,
    targetAspectRatio: target.targetAspectRatio,
  );
  if (region == null || cubit.isClosed) return;
  await cubit.track(
    itemId: effectId,
    target: target,
    region: region,
    subject: LayerTrackingSubject.effectCenter,
  );
}

/// [effect] with its centre pinned to the object [track] followed through
/// [target], or `null` when the track covers too little of the effect's
/// stretch to move it.
///
/// Its centre follows the path (see [EditorVideoEffect.centerPath]), which
/// keeps the places of an earlier one outside the tracked stretch (see
/// [trackedEffectCenterPath]), and its `centerX` and `centerY` settings move
/// to where the object was on the marked frame, which is where the centre
/// stays should it stop following. [mapping] lays the frame out on the
/// canvas as it is now, which the path is simplified on.
EditorVideoEffect? effectPinnedToTrack(
  EditorVideoEffect effect, {
  required VideoObjectTrack track,
  required LayerTrackTarget target,
  required TrackFrameMapping mapping,
}) {
  if (!canTrackEffect(effect.type)) return null;
  final pinned = trackedEffectCenterPath(
    track: track,
    target: target,
    mapping: mapping,
    effectStart: effect.startTime ?? Duration.zero,
    earlier: effect.centerPath,
  );
  if (pinned == null) return null;
  return effect.withCenter(pinned.marked).withCenterPath(pinned.path);
}
