// ABOUTME: Where the editor's Done leads for a published series edited as one
// ABOUTME: video: renders it, then saves it to the gallery or shares it.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/rendered_video_save/rendered_video_save_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/permissions_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/router/route_error_screen.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/video_editor/video_editor_screen.dart';
import 'package:openvine/screens/video_metadata/video_metadata_preview_screen.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/share_sheet.dart';
import 'package:openvine/widgets/retry_after_settings_on_resume.dart';
import 'package:openvine/widgets/series/series_video_parts.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:openvine/widgets/video_editor/missing_files_render_prompt.dart';
import 'package:openvine/widgets/video_editor/video_editor_processing_overlay.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_render_failure_banner.dart';
import 'package:unified_logger/unified_logger.dart';

const _logName = 'SeriesVideoSaveScreen';

/// Shows the editor's render of a published series and lets the creator keep
/// it. Nothing here posts: the episodes are out already.
class SeriesVideoSaveScreen extends ConsumerStatefulWidget {
  /// Creates a [SeriesVideoSaveScreen].
  const SeriesVideoSaveScreen({super.key});

  /// Route name for this screen.
  static const routeName = 'series-video-save';

  /// Path for this route.
  static const String path = RoutePaths.seriesVideoSave;

  @override
  ConsumerState<SeriesVideoSaveScreen> createState() =>
      _SeriesVideoSaveScreenState();
}

class _SeriesVideoSaveScreenState extends ConsumerState<SeriesVideoSaveScreen> {
  /// Read once: closing the editor below ends the session while this screen
  /// still slides away.
  late final bool _hasSession = ref.read(clipManagerProvider).savesOnly;

  /// The render last shown, for the way out.
  DivineVideoClip? _shownClip;

  /// The episode the video starts with, whose picture stands in for the render
  /// until that is done.
  DivineVideoClip? _firstEpisode;

  void _startRender() => runDetached(
    ref.read(videoEditorProvider.notifier).startRenderVideo(),
    'render the series video again',
    logName: _logName,
    category: LogCategory.video,
  );

  @override
  Widget build(BuildContext context) {
    if (!_hasSession) {
      return RouteErrorScreen(message: context.l10n.seriesSaveVideoFailed);
    }
    final (:clip, :renderFailed) = ref.watch(
      videoEditorProvider.select(
        (s) => (clip: s.finalRenderedClip, renderFailed: s.renderFailed),
      ),
    );
    _shownClip = clip ?? _shownClip;
    _firstEpisode =
        ref.watch(clipManagerProvider.select((s) => s.firstClipOrNull)) ??
        _firstEpisode;
    final gallerySaveService = ref.watch(gallerySaveServiceProvider);
    return BlocProvider(
      key: ValueKey(gallerySaveService),
      create: (_) =>
          RenderedVideoSaveCubit(gallerySaveService: gallerySaveService),
      // Back to the editor stops the render, as the post screen does: the
      // next Done renders the edits made meanwhile.
      child: PopScope(
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) return;
          runDetached(
            ref.read(videoEditorProvider.notifier).cancelRenderVideo(),
            'stop rendering the series video',
            logName: _logName,
            category: LogCategory.video,
          );
        },
        child: MissingFilesRenderPrompt(
          child: SeriesVideoSaveBody(
            firstEpisode: _firstEpisode,
            renderedClip: _shownClip,
            renderFailed: renderFailed,
            onRetryRender: _startRender,
          ),
        ),
      ),
    );
  }
}

/// The screen's content for the state the render is in.
class SeriesVideoSaveBody extends StatelessWidget {
  /// Creates a [SeriesVideoSaveBody].
  @visibleForTesting
  const SeriesVideoSaveBody({
    required this.firstEpisode,
    required this.renderedClip,
    required this.renderFailed,
    required this.onRetryRender,
    super.key,
  });

  /// The episode the video starts with, shown until [renderedClip] is there.
  final DivineVideoClip? firstEpisode;

  /// The finished video, once rendered.
  final DivineVideoClip? renderedClip;

  /// Whether the render failed.
  final bool renderFailed;

  /// Starts the render again.
  final VoidCallback onRetryRender;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rendered = renderedClip;
    final shown = rendered ?? firstEpisode;
    return Scaffold(
      backgroundColor: context.vineColors.background,
      appBar: DiVineAppBar(
        title: l10n.seriesSaveVideoAction,
        showBackButton: true,
        backButtonSemanticLabel: l10n.commonBack,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 24,
            children: [
              Expanded(
                child: Center(
                  child: shown == null
                      ? null
                      : _Preview(
                          clip: shown,
                          isRendered: rendered != null,
                          renderFailed: renderFailed,
                        ),
                ),
              ),
              if (rendered == null && renderFailed)
                _RenderFailure(onRetry: onRetryRender)
              else
                // The buttons keep their place while the video renders, so the
                // preview does not change its size when they appear.
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Visibility(
                      visible: rendered != null,
                      maintainState: true,
                      maintainAnimation: true,
                      maintainSize: true,
                      child: _SaveActions(
                        filePath: rendered?.video?.file?.path,
                      ),
                    ),
                    if (rendered == null)
                      SeriesVideoMessage(
                        title: l10n.seriesSaveVideoJoining,
                        description: l10n.seriesSaveVideoKeepOpen,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RenderFailure extends StatelessWidget {
  const _RenderFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        const VideoMetadataRenderFailureBanner(padding: EdgeInsets.zero),
        DivineButton(
          label: context.l10n.commonRetry,
          expanded: true,
          onPressed: onRetry,
        ),
      ],
    );
  }
}

/// The video's cover, with the progress on it while it renders. Once it is
/// done, a tap plays it on the whole screen.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.clip,
    required this.isRendered,
    required this.renderFailed,
  });

  /// The finished video, or the episode it starts with.
  final DivineVideoClip clip;

  /// Whether [clip] is the finished video.
  final bool isRendered;

  /// Whether the render failed.
  final bool renderFailed;

  void _play(BuildContext context) => runDetached(
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) =>
            VideoMetadataPreviewScreen(clip: clip, previewOnly: true),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    ),
    'play the series video',
    logName: _logName,
    category: LogCategory.ui,
  );

  @override
  Widget build(BuildContext context) {
    final thumbnail = clip.thumbnailPath;
    final onTap = isRendered ? () => _play(context) : null;
    return Semantics(
      button: isRendered,
      label: isRendered
          ? context.l10n.videoMetadataPlayPreviewSemanticLabel
          : null,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AspectRatio(
          aspectRatio: clip.targetAspectRatio.value,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (thumbnail == null)
                  ColoredBox(color: context.vineColors.surfaceContainer)
                else
                  ClipThumbnailImage(
                    path: thumbnail,
                    fit: BoxFit.cover,
                    // The episode's picture stays until the render's is there.
                    gaplessPlayback: true,
                  ),
                VideoEditorProcessingOverlay(
                  clip: clip,
                  isProcessing: !isRendered,
                  hasFailed: !isRendered && renderFailed,
                  inactivePlaceholder: const _PlayBadge(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayBadge extends StatelessWidget {
  const _PlayBadge();

  @override
  Widget build(BuildContext context) => const Center(
    child: DecoratedBox(
      // Fixed media chrome over the video.
      decoration: BoxDecoration(
        color: VineTheme.scrim65,
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: DivineIcon(icon: DivineIconName.playFill, size: 32),
      ),
    ),
  );
}

/// Saves the finished video at [filePath] or hands it to another app, and
/// says how saving went.
class _SaveActions extends ConsumerStatefulWidget {
  const _SaveActions({required this.filePath});

  final String? filePath;

  @override
  ConsumerState<_SaveActions> createState() => _SaveActionsState();
}

class _SaveActionsState extends ConsumerState<_SaveActions>
    with RetryAfterSettingsOnResume {
  Future<void> _save(String filePath) =>
      context.read<RenderedVideoSaveCubit>().save(filePath);

  void _startSave(String filePath) => runDetached(
    _save(filePath),
    'save the series video to the gallery',
    logName: _logName,
    category: LogCategory.ui,
  );

  void _openSettings(String filePath) => runDetached(
    openSettingsAndRetryOnResume(
      openSettings: ref.read(permissionsServiceProvider).openAppSettings,
      retry: () => _save(filePath),
    ),
    'open settings for gallery access',
    logName: _logName,
    category: LogCategory.ui,
  );

  /// Closes this screen and the editor below it.
  void _finish() => Navigator.of(context).popUntil(
    (route) =>
        route.isFirst ||
        !const {
          SeriesVideoSaveScreen.routeName,
          VideoEditorScreen.draftRouteName,
        }.contains(route.settings.name),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final filePath = widget.filePath;
    final status = context.watch<RenderedVideoSaveCubit>().state;
    final needsAccess = status == RenderedVideoSaveStatus.permissionDenied;
    final isSaved = status == RenderedVideoSaveStatus.saved;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        switch (status) {
          RenderedVideoSaveStatus.idle ||
          RenderedVideoSaveStatus.saving => const SizedBox.shrink(),
          RenderedVideoSaveStatus.saved => SeriesVideoMessage(
            title: l10n.saveOriginalSavedToCameraRoll,
          ),
          RenderedVideoSaveStatus.permissionDenied => SeriesVideoMessage(
            title: l10n.saveOriginalPhotosAccessNeeded,
            description: l10n.saveOriginalPhotosAccessMessage,
          ),
          RenderedVideoSaveStatus.failed => SeriesVideoMessage(
            title: l10n.seriesSaveVideoFailed,
          ),
        },
        if (isSaved)
          DivineButton(
            label: l10n.saveOriginalDone,
            expanded: true,
            onPressed: _finish,
          )
        else
          DivineButton(
            label: needsAccess
                ? l10n.saveOriginalOpenSettings
                : l10n.shareSheetSaveToGallery,
            leadingIcon: needsAccess ? null : DivineIconName.downloadSimple,
            expanded: true,
            isLoading: status == RenderedVideoSaveStatus.saving,
            onPressed:
                filePath == null || status == RenderedVideoSaveStatus.saving
                ? null
                : () => needsAccess
                      ? _openSettings(filePath)
                      : _startSave(filePath),
          ),
        DivineButton(
          label: l10n.saveOriginalShare,
          type: DivineButtonType.secondary,
          leadingIcon: DivineIconName.share,
          expanded: true,
          onPressed: filePath == null
              ? null
              : () => runDetached(
                  showShareSheet(
                    context,
                    ShareParams(files: [XFile(filePath)]),
                  ),
                  'share the series video',
                  logName: _logName,
                  category: LogCategory.ui,
                ),
        ),
      ],
    );
  }
}
