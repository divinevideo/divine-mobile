import 'dart:io';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_clip_origin.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_picture_preload.dart';
import 'package:openvine/widgets/video_clip/capture_look_filtered.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_navigation.dart';
import 'package:unified_logger/unified_logger.dart';

class VideoRecorderLibraryButton extends ConsumerStatefulWidget {
  const VideoRecorderLibraryButton({this.interactive = true, super.key});

  /// Whether tapping opens the library. The editor-hosted recorder shows the
  /// button purely as a capture-count indicator — navigating to the library
  /// mid editor session is not supported there.
  final bool interactive;

  @override
  ConsumerState<VideoRecorderLibraryButton> createState() =>
      _VideoRecorderLibraryButtonState();
}

class _VideoRecorderLibraryButtonState
    extends ConsumerState<VideoRecorderLibraryButton> {
  static const _thumbnailRadius = BorderRadius.all(Radius.circular(14));

  /// Last non-null thumbnail seen, used as fallback while a new clip's
  /// thumbnail is still being generated (~1 s delay).
  _ClipThumbnail? _lastKnownThumbnail;

  /// Newest video-clip thumbnail in the persisted clip library whose file is
  /// on disk.
  ///
  /// Kept separate from [_libraryStopMotionThumbnail] because each recorder
  /// mode opens a type-filtered library — the button must preview the
  /// current mode's type, not the whole library.
  _ClipThumbnail? _libraryVideoThumbnail;

  /// Newest stop-motion-set thumbnail in the persisted clip library whose file
  /// is on disk.
  _ClipThumbnail? _libraryStopMotionThumbnail;

  /// Whether the persisted clip library holds a video clip, whether or not
  /// any of them has a thumbnail on disk.
  bool _libraryHasVideoClips = false;

  /// Whether the persisted clip library holds a stop-motion set.
  bool _libraryHasStopMotionClips = false;

  @override
  void initState() {
    super.initState();
    _loadLibraryThumbnailDetached();
  }

  void _loadLibraryThumbnailDetached() {
    runDetached(
      _loadLibraryThumbnail(),
      'load recorder library thumbnail',
      logName: 'VideoRecorderLibraryButton',
      category: LogCategory.video,
    );
  }

  void _openLibrary() {
    runDetached(
      _openLibraryAndRefreshThumbnail(),
      'open recorder library',
      logName: 'VideoRecorderLibraryButton',
      category: LogCategory.video,
    );
  }

  Future<void> _openLibraryAndRefreshThumbnail() async {
    await openRecorderLibrary(context, ref);
    // `mounted`, not `context.mounted`: reading `context` on a disposed State
    // throws.
    if (!mounted) return;

    // Refresh after returning — the user may have deleted clips or new
    // thumbnails may have been recovered in the library.
    await _loadLibraryThumbnail();
  }

  Future<void> _loadLibraryThumbnail() async {
    final service = ref.read(clipLibraryServiceProvider);
    final libraryClips = await service.getAllClips();
    if (!mounted) return;
    final videoClips = libraryClips.where((clip) => !clip.isStopMotion);
    final stopMotionClips = libraryClips.where((clip) => clip.isStopMotion);
    final videoThumbnail = _firstExisting(
      videoClips.map(
        (clip) => (path: clip.galleryThumbnailPath, look: clip.captureLook),
      ),
    );
    final stopMotionThumbnail = _firstExisting(
      stopMotionClips.map(
        (clip) => (path: clip.thumbnailPath, look: clip.captureLook),
      ),
    );
    setState(() {
      _libraryHasVideoClips = videoClips.isNotEmpty;
      _libraryHasStopMotionClips = stopMotionClips.isNotEmpty;
      _libraryVideoThumbnail = videoThumbnail;
      _libraryStopMotionThumbnail = stopMotionThumbnail;
    });
  }

  /// The first of [thumbnails], newest clip first, whose file is on disk.
  ///
  /// The recorder saves a take to the library before its thumbnail exists and
  /// drops the thumbnail when the session ends first, so the newest clip can
  /// have none until the library screen recovers it. Previewing only the
  /// newest clip left the button blank, and disabled, over a full library.
  static _ClipThumbnail? _firstExisting(
    Iterable<({String? path, CaptureLook? look})> thumbnails,
  ) {
    for (final (:path, :look) in thumbnails) {
      if (path != null && File(path).existsSync()) {
        return (path: path, look: look);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final clips = ref.watch(clipManagerProvider.select((p) => p.clips));

    // Stop-motion captures accumulate frames in the recorder bloc (not the
    // clip manager) until assembled, so mirror the latest still and the
    // captured-frame count directly for a live preview during capture.
    final (capturesStills, stopMotionFrames, sessionLook) = context.select(
      (VideoRecorderBloc b) => (
        b.state.recorderMode.capturesStills,
        b.state.stopMotionFrames,
        b.state.activeCaptureLook,
      ),
    );

    // Re-query library thumbnail whenever session clips change to empty
    // (e.g. user reset or deleted clips).
    // Reload library thumbnail whenever a clip is removed, since
    // scheduleDeleteLastClip soft-deletes from the clip library too.
    ref.listen(clipManagerProvider.select((p) => p.clips.length), (
      previous,
      next,
    ) {
      if (next < (previous ?? next + 1)) _loadLibraryThumbnailDetached();
    });

    final lastClip = clips.lastOrNull;
    final currentPath = lastClip?.galleryThumbnailPath;
    if (currentPath != null) {
      _lastKnownThumbnail = (path: currentPath, look: lastClip?.captureLook);
    } else if (clips.isEmpty) {
      _lastKnownThumbnail = null;
    }

    final _ClipThumbnail? thumbnail;
    final int count;
    final bool hasClips;
    if (capturesStills) {
      // Newest still first, falling back to a prior library stop-motion set
      // so the button still opens the library before the first frame is shot.
      // The session's stills take the look the set will be assembled with.
      thumbnail = switch (stopMotionFrames.lastOrNull) {
        final path? => (path: path, look: sessionLook),
        null => _libraryStopMotionThumbnail,
      };
      count = stopMotionFrames.length;
      hasClips = stopMotionFrames.isNotEmpty || _libraryHasStopMotionClips;
    } else {
      thumbnail = _lastKnownThumbnail ?? _libraryVideoThumbnail;
      count = clips.length;
      hasClips = clips.isNotEmpty || _libraryHasVideoClips;
    }

    return BlocListener<VideoRecorderBloc, VideoRecorderBlocState>(
      // The preview is loaded on init, and the library can change under the
      // button: a stop-motion session ended by a mode switch stays in the
      // library as its newest set, and discarding the autosaved session
      // deletes clips the library listed.
      listenWhen: (previous, current) =>
          (previous.stopMotionFrames.isNotEmpty &&
              previous.recorderMode != current.recorderMode) ||
          previous.libraryRevision != current.libraryRevision,
      listener: (_, _) => _loadLibraryThumbnailDetached(),
      child: Padding(
        padding: const .only(left: 16),
        child: Semantics(
          identifier: SemanticIds.cameraLibraryButton,
          button: widget.interactive,
          // A stop-motion session counts captured stills, not clips — the clip
          // label would announce 12 stills as "12 clips". Its own label also
          // covers the zero case, which is reachable here: the button opens a
          // previous session's library before this one's first still is shot.
          label: hasClips
              ? (capturesStills
                    ? context.l10n.videoRecorderLibraryOpenStopMotionLabel(
                        count,
                      )
                    : context.l10n.videoRecorderLibraryOpenLabel(count))
              : context.l10n.videoRecorderLibraryEmptyLabel,
          enabled: hasClips && widget.interactive,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: hasClips && widget.interactive ? _openLibrary : null,
            child: Container(
              width: 40,
              height: 40,
              decoration: ShapeDecoration(
                color: context.vineColors.surfaceContainer,
                shape: RoundedRectangleBorder(
                  side: BorderSide(
                    width: 2,
                    color: context.vineColors.onSurface,
                  ),
                  borderRadius: .circular(16),
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // The editor opens out of this button with it.
                  if (widget.interactive) const RecorderEditorPicturePreload(),
                  RecorderClipPictureBoundary(
                    borderRadius: _thumbnailRadius,
                    child: ClipRRect(
                      borderRadius: _thumbnailRadius,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (child, animation) =>
                            FadeTransition(opacity: animation, child: child),
                        layoutBuilder: (currentChild, previousChildren) =>
                            Stack(
                              alignment: .center,
                              fit: .expand,
                              children: [...previousChildren, ?currentChild],
                            ),
                        child: thumbnail != null
                            ? CaptureLookFiltered(
                                key: ValueKey(thumbnail),
                                look: thumbnail.look,
                                child: ClipThumbnailImage(
                                  key: ValueKey(thumbnail.path),
                                  path: thumbnail.path,
                                  fit: BoxFit.cover,
                                  // Stop-motion stills are full-resolution
                                  // photos; bound the decode to the 40px button.
                                  cacheHeight:
                                      (40 *
                                              MediaQuery.devicePixelRatioOf(
                                                context,
                                              ))
                                          .round(),
                                  placeholder: const SizedBox.shrink(),
                                ),
                              )
                            // The library holds clips of this type, but none
                            // with a thumbnail on disk. Without the tile the
                            // button would look like an empty library; session
                            // clips need none, their badge shows the count.
                            : hasClips && count == 0
                            ? const MissingClipThumbnail()
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  _SelectionCountBadge(count: count),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionCountBadge extends StatelessWidget {
  const _SelectionCountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: .topRight,
      child: FractionalTranslation(
        translation: const Offset(0.5, -0.5),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: count == 0
              ? const SizedBox.shrink()
              : Container(
                  constraints: const BoxConstraints(
                    minWidth: 20,
                    minHeight: 20,
                  ),
                  padding: const .symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: VineTheme.error,
                    shape: .circle,
                    border: .all(
                      width: 2,
                      color: context.vineColors.surfaceContainerHigh,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: .min,
                    mainAxisAlignment: .center,
                    children: [
                      MediaQuery.withNoTextScaling(
                        child: Text(
                          count.toString(),
                          textAlign: .center,
                          style:
                              VineTheme.labelSmallFont(
                                color: VineTheme.whiteText,
                              ).copyWith(
                                fontFeatures: [const .tabularFigures()],
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

/// A take's thumbnail and the look it shows through, as the take carries the
/// raw camera picture.
typedef _ClipThumbnail = ({String path, CaptureLook? look});
