// ABOUTME: Dock with the common tools, floating over the video when the editor
// ABOUTME: opens. Timeline brings up all tracks and the advanced editing tools.

import 'dart:ui';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/loop_suggestion/loop_suggestion_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';

/// Whether the editor shows only the video and [VideoEditorMainBottomBar].
extension VideoEditorQuickView on BuildContext {
  /// Watches the start view, which gives way to the timeline while that is open.
  ///
  /// Whatever needs the timeline, such as a selected text, brings it up for as
  /// long as it is active. Beside the preview of a wide window the timeline
  /// takes nothing away from the video, so it is there from the start.
  bool get isEditorQuickView {
    final isQuickEdit = select(
      (VideoEditorMainBloc b) =>
          b.state.isQuickEdit &&
          !b.state.isVolumeEditMode &&
          !b.state.isMarkerMode,
    );
    final isEditingClips = select(
      (ClipEditorBloc b) => b.state.isEditing || b.state.isMultiSelectMode,
    );
    final isEditingOverlay = select(
      (TimelineOverlayBloc b) =>
          b.state.selectedItemId != null ||
          b.state.isLayerMultiSelectMode ||
          b.state.draggingItemId != null ||
          b.state.trimmingItemId != null,
    );
    final hasLoopSuggestion = select(
      (LoopSuggestionCubit cubit) =>
          cubit.state.status == LoopSuggestionStatus.searching,
    );
    return isQuickEdit &&
        !isEditingClips &&
        !isEditingOverlay &&
        !hasLoopSuggestion &&
        !adaptiveLayout.isWideLandscape;
  }

  /// Watches whether the timeline took the start view's place, and closing it
  /// leads back there.
  bool get isEditorTimelineOpen {
    final isQuickView = isEditorQuickView;
    return !isQuickView && !adaptiveLayout.isWideLandscape;
  }
}

/// Primary tools in the editor's start view, floating over the video: the ones
/// that add something to it, and next to them the way into the timeline.
class VideoEditorMainBottomBar extends StatelessWidget {
  const VideoEditorMainBottomBar({super.key});

  /// Height of the dock.
  static const height = 64.0;

  /// Space around the dock.
  static const margin = 12.0;

  static const _maxWidth = 420.0;
  static const _timelineWidth = 78.0;

  @override
  Widget build(BuildContext context) {
    final scope = VideoEditorScope.of(context);
    final l10n = context.l10n;
    return Padding(
      padding: const .all(margin),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: _maxWidth,
            maxHeight: height,
          ),
          child: Row(
            spacing: 8,
            crossAxisAlignment: .stretch,
            children: [
              Expanded(
                child: _Glass(
                  child: Padding(
                    padding: const .symmetric(horizontal: 8),
                    child: Row(
                      crossAxisAlignment: .stretch,
                      children: [
                        Expanded(
                          child: _DockButton(
                            label: l10n.videoEditorLibraryLabel,
                            icon: .images,
                            onTap: scope.onOpenClipsEditor,
                          ),
                        ),
                        Expanded(
                          child: _DockButton(
                            label: l10n.videoEditorTextLabel,
                            icon: .textAa,
                            onTap: () => scope.editor?.openTextEditor(),
                          ),
                        ),
                        Expanded(
                          child: _DockButton(
                            label: l10n.videoEditorEffectsLabel,
                            icon: .television,
                            onTap: scope.onOpenEffects,
                          ),
                        ),
                        Expanded(
                          child: _DockButton(
                            label: l10n.videoEditorStickers,
                            icon: .sticker,
                            onTap: scope.onAddStickers,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: _timelineWidth,
                child: Material(
                  color: VineTheme.inverseSurface,
                  shape: const StadiumBorder(),
                  clipBehavior: .antiAlias,
                  child: _DockButton(
                    label: l10n.videoEditorTimelineLabel,
                    icon: .timeline,
                    color: VineTheme.onPrimary,
                    onTap: () => context.read<VideoEditorMainBloc>().add(
                      const VideoEditorTimelineOpened(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The frosted surface that keeps the tools readable over any video.
class _Glass extends StatelessWidget {
  const _Glass({required this.child});

  static const _blurSigma = 20.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shape = StadiumBorder(
      side: BorderSide(color: VineTheme.whiteText.withValues(alpha: 0.2)),
    );
    return ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: _blurSigma, sigmaY: _blurSigma),
        child: Material(
          color: VineTheme.scrim56,
          shape: shape,
          child: child,
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.color = VineTheme.whiteText,
  });

  final String label;
  final DivineIconName icon;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Column(
          mainAxisAlignment: .center,
          spacing: 4,
          children: [
            DivineIcon(icon: icon, color: color),
            // Long translations shrink instead of breaking inside a word.
            Padding(
              padding: const .symmetric(horizontal: 6),
              child: FittedBox(
                fit: .scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: VineTheme.labelSmallFont(color: color),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
