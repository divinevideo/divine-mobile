import 'dart:convert';
import 'dart:io';

import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show ClipTransitionType, EditorVideo, ProVideoEditor;
import 'package:unified_logger/unified_logger.dart';

/// Service for flattening several timeline clips into a single new clip.
class VideoEditorMergeService {
  /// [clips] with every flash transition turned into a dissolve of the same
  /// duration, for a merge or a library save.
  ///
  /// Both turned flash transitions into dissolves before flashes could crowd,
  /// and still do. Keeping them would mean marking the merged or saved clip
  /// with [DivineVideoClip.hasBakedFlashingEffects], as a final render that
  /// shows one is, so the warning follows it (see `showsFlashTransition`);
  /// that is a change of its own.
  static List<DivineVideoClip> withoutFlashTransitions(
    List<DivineVideoClip> clips,
  ) {
    if (!clips.any((clip) => clip.transition?.type.flashes ?? false)) {
      return clips;
    }
    return [
      for (final clip in clips)
        if (clip.transition case final transition? when transition.type.flashes)
          clip.copyWith(
            transition: transition.copyWith(type: ClipTransitionType.dissolve),
          )
        else
          clip,
    ];
  }

  /// The duration of the video encoded at [path], or `null` when it cannot
  /// be read.
  static Future<Duration?> _encodedDuration(String path) async {
    try {
      final metadata = await ProVideoEditor.instance.getMetadata(
        EditorVideo.file(path),
      );
      if (metadata.duration > Duration.zero) return metadata.duration;
      Log.warning(
        'The merged video reports no duration',
        name: 'VideoEditorMergeService',
        category: LogCategory.video,
      );
      return null;
    } on Object catch (e) {
      Log.warning(
        'Could not read the merged video duration: $e',
        name: 'VideoEditorMergeService',
        category: LogCategory.video,
      );
      return null;
    }
  }

  /// Deletes the video of [merged], which no timeline took.
  static Future<void> discard(DivineVideoClip merged) async {
    final path = merged.video?.file?.path;
    if (path != null) await _deleteQuietly(path);
  }

  /// Deletes the merged file at [path], which no clip will reference.
  static Future<void> _deleteQuietly(String path) async {
    try {
      final file = File(path);
      if (file.existsSync()) await file.delete();
    } on FileSystemException catch (e) {
      Log.warning(
        'Could not delete an unusable merged video: $e',
        name: 'VideoEditorMergeService',
        category: LogCategory.video,
      );
    }
  }

  /// Concatenates [clips] (already in timeline order) into one rendered file
  /// and returns it as a fresh [DivineVideoClip].
  ///
  /// Each clip's trim/speed/volume/equalizer/reverse is baked into the output
  /// by the underlying [VideoEditorRenderService.renderVideo] pipeline, so the
  /// merged clip carries no residual trim, speed or equalizer. Its duration
  /// is read from the encoded file: the overlap transitions shorten it, but
  /// the native renderer can fall back to a hard cut where a blend fails and
  /// keep both clips whole, so the planned length is not reliable.
  /// The render is uncapped (`maxOutputDuration: null`) because this is an
  /// intermediate editor clip the user can still trim, not the final export
  /// (which applies the duration cap on its own).
  ///
  /// Flash transitions become dissolves of the same duration; see
  /// [withoutFlashTransitions].
  ///
  /// Returns `null` when fewer than two clips are supplied, when the render
  /// is cancelled / fails (both already surface as a `null` output path from
  /// [VideoEditorRenderService.renderVideo]), or when the merged file's
  /// length cannot be read.
  static Future<DivineVideoClip?> mergeClips({
    required List<DivineVideoClip> clips,
    required String renderId,
  }) async {
    if (clips.length < 2) return null;

    Log.info(
      '🧬 Merging ${clips.length} clip(s) into one',
      name: 'VideoEditorMergeService',
      category: LogCategory.video,
    );

    // Never bake a flash transition the next edit cannot see; see
    // [withoutFlashTransitions].
    final outputPath = await VideoEditorRenderService.renderVideo(
      clips: withoutFlashTransitions(clips),
      usePersistentStorage: true,
      taskId: renderId,
      maxOutputDuration: null,
      purpose: .mergeClips,
    );

    if (outputPath == null) return null;

    // A guessed length could cut off footage on the next export, so a merge
    // whose length cannot be read fails and leaves the clips as they were.
    final mergedDuration = await _encodedDuration(outputPath);
    if (mergedDuration == null) {
      await _deleteQuietly(outputPath);
      return null;
    }

    // Signed as a composite of the clips, so the merged clip keeps their
    // camera proof (#9893).
    final proof = await VideoEditorRenderService.proofRenderedVideo(
      File(outputPath),
      clips: clips,
    );
    // Left unsigned, for example offline, it stays an editor intermediate:
    // an edit of it is signed against the media it was merged from.
    final mergedFrom = proof?.c2paManifestId == null
        ? NativeProofModeService.editSources(clips: clips)
        : null;

    final first = clips.first;
    return DivineVideoClip(
      id: 'merged_${DateTime.now().microsecondsSinceEpoch}',
      video: EditorVideo.file(outputPath),
      duration: mergedDuration,
      recordedAt: first.recordedAt,
      targetAspectRatio: first.targetAspectRatio,
      originalAspectRatio: first.originalAspectRatio,
      thumbnailPath: first.thumbnailPath,
      lensMetadata: first.lensMetadata,
      sourceCredits: DivineVideoClip.combinedSourceCredits(clips),
      hasBakedFlashingEffects: clips.any(
        (clip) => clip.hasBakedFlashingEffects,
      ),
      proofManifestJson: proof == null ? null : jsonEncode(proof),
      derivedFrom: mergedFrom,
      retainedSourcePaths: {
        for (final clip in clips) ...clip.retainedSourcePaths,
        // A signed merge no longer needs its inputs for provenance, but
        // loop-repair history still restores those rendered clips on Undo.
        for (final clip in clips)
          if (clip.retainedSourcePaths.isNotEmpty)
            ...clip.ownedFilePaths.whereType<String>(),
      }.toList(),
    );
  }
}
