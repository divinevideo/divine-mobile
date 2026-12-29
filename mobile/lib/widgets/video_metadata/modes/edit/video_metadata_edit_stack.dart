// ABOUTME: Full-screen scaffold for editing already-published video metadata.
// ABOUTME: Reuses VideoMetadataFormFields from the capture stack.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide AspectRatio;
import 'package:models/models.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/screens/video_metadata/video_metadata_cover_screen.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:openvine/widgets/video_metadata/modes/edit/video_metadata_edit_audience.dart';
import 'package:openvine/widgets/video_metadata/modes/edit/video_metadata_edit_bottom_bar.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_form_fields.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_layout.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

/// Full-screen scaffold for editing an already-published [VideoEvent].
///
/// Wraps an inner [ProviderScope] so that [videoEditorProvider] is isolated
/// from any pre-existing capture flow. The editor state is pre-seeded from
/// [video] via [VideoEditorNotifier.initFromPublishedVideo].
class VideoMetadataEditStack extends StatefulWidget {
  const VideoMetadataEditStack({required this.video, super.key});

  final VideoEvent video;

  @override
  State<VideoMetadataEditStack> createState() => _VideoMetadataEditStackState();
}

class _VideoMetadataEditStackState extends State<VideoMetadataEditStack> {
  late final VideoEvent _editorBaseline;
  late final Set<String> _initialCollaboratorPubkeys;
  late VideoEvent _video;

  @override
  void initState() {
    super.initState();
    _editorBaseline = widget.video;
    _video = _editorBaseline;
    _initialCollaboratorPubkeys = widget.video.collaboratorPubkeys.toSet();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [videoEditorProvider.overrideWith(VideoEditorNotifier.new)],
      child: _VideoMetadataEditStackContent(
        video: _video,
        editorBaseline: _editorBaseline,
        initialCollaboratorPubkeys: _initialCollaboratorPubkeys,
        onVideoUpdated: (video) => setState(() => _video = video),
      ),
    );
  }
}

/// Seeds the isolated [videoEditorProvider] from [editorBaseline] and renders
/// the edit scaffold with the current [video].
class _VideoMetadataEditStackContent extends ConsumerStatefulWidget {
  const _VideoMetadataEditStackContent({
    required this.video,
    required this.editorBaseline,
    required this.initialCollaboratorPubkeys,
    required this.onVideoUpdated,
  });

  final VideoEvent video;
  final VideoEvent editorBaseline;
  final Set<String> initialCollaboratorPubkeys;
  final ValueChanged<VideoEvent> onVideoUpdated;

  @override
  ConsumerState<_VideoMetadataEditStackContent> createState() =>
      _VideoMetadataEditStackContentState();
}

class _VideoMetadataEditStackContentState
    extends ConsumerState<_VideoMetadataEditStackContent> {
  String? _pendingThumbnailPath;
  bool _isHiding = false;

  @override
  void initState() {
    super.initState();
    // IMPORTANT: must use addPostFrameCallback, NOT a direct ref.read() call.
    // This widget is the *direct child* of the overriding ProviderScope (see
    // VideoMetadataEditStack.build). During initState the ProviderScope has
    // not yet mounted its InheritedWidget, so ref.read(videoEditorProvider)
    // resolves to the outer scope and throws a ProviderNotFoundException.
    // Deferring to post-frame ensures the override is in the tree before the
    // notifier is accessed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(videoEditorProvider.notifier)
          .initFromPublishedVideo(widget.editorBaseline);
    });
  }

  Future<void> _openCoverEditor() async {
    final videoUrl = widget.video.videoUrl;
    if (videoUrl == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 300);
    final clip = DivineVideoClip(
      id: widget.video.id,
      video: EditorVideo.network(videoUrl),
      duration: Duration(seconds: widget.video.duration ?? 0),
      recordedAt: DateTime.fromMillisecondsSinceEpoch(
        widget.video.createdAt * 1000,
      ),
      targetAspectRatio: AspectRatio.vertical,
      originalAspectRatio: null,
    );
    final path = await Navigator.push<String?>(
      context,
      PageRouteBuilder<String?>(
        settings: const RouteSettings(name: 'video_metadata_cover'),
        transitionDuration: duration,
        reverseTransitionDuration: duration,
        pageBuilder: (_, _, _) => VideoMetadataCoverScreen(
          clip: clip,
          thumbnailUrl: widget.video.thumbnailUrl,
        ),
        transitionsBuilder: (_, animation, _, child) {
          if (reduceMotion) return child;
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
    if (path != null && mounted) {
      setState(() => _pendingThumbnailPath = path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isHiding,
      child: Scaffold(
        backgroundColor: context.vineColors.surfaceContainerHigh,
        appBar: DiVineAppBar(
          backgroundColor: context.vineColors.surfaceContainerHigh,
          leadingIcon: SvgIconSource(DivineIconName.caretLeft.assetPath),
          leadingActionSemanticLabel: context.l10n.commonBack,
          onLeadingPressed: () {
            if (!_isHiding) context.pop();
          },
          title: context.l10n.shareMenuEditVideo,
        ),
        body: AbsorbPointer(
          absorbing: _isHiding,
          child: VideoMetadataLayout(
            // Thumbnail preview, matching capture stack style.
            preview: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 16),
              child: _EditClipPreview(
                video: widget.video,
                onEditCover: _openCoverEditor,
                pendingThumbnailPath: _pendingThumbnailPath,
              ),
            ),
            sidePreview: (maxSize) => _EditClipPreview(
              video: widget.video,
              onEditCover: _openCoverEditor,
              pendingThumbnailPath: _pendingThumbnailPath,
              maxSize: maxSize,
            ),
            details: [
              VideoMetadataEditAudience(
                video: widget.video,
                onHidingChanged: (hiding) {
                  if (mounted && _isHiding != hiding) {
                    setState(() => _isHiding = hiding);
                  }
                },
              ),
              // Editing is post-publish; expiration cannot be changed
              // and there is no post time left to pick. The audience of a posted
              // video has its own switch above: the form's one keeps a draft on
              // this device.
              const VideoMetadataFormFields(
                enableAudience: false,
                enableExpiration: false,
                enableSchedule: false,
                enableSeries: false,
              ),
            ],
            bottomBar: VideoMetadataEditBottomBar(
              video: widget.video,
              // Read above Scaffold, which consumes the keyboard inset. A third
              // pinned row can leave no room for the form on compact phones.
              showListAction: MediaQuery.viewInsetsOf(context).bottom == 0,
              editorBaseline: widget.editorBaseline,
              initialCollaboratorPubkeys: widget.initialCollaboratorPubkeys,
              pendingThumbnailPath: _pendingThumbnailPath,
              onVideoUpdated: widget.onVideoUpdated,
            ),
          ),
        ),
      ),
    );
  }
}

/// Thumbnail preview for an already-published video, mirroring the visual
/// style of [VideoMetadataCaptureClipPreview] in the capture flow.
class _EditClipPreview extends StatelessWidget {
  const _EditClipPreview({
    required this.video,
    this.onEditCover,
    this.pendingThumbnailPath,
    this.maxSize,
  });

  final VideoEvent video;
  final VoidCallback? onEditCover;
  final String? pendingThumbnailPath;

  /// The size to fit the preview into, as in the preview pane of a wide
  /// window. Without it the preview is 200 tall.
  final Size? maxSize;

  /// Parses "WxH" dimension string into a width/height ratio.
  /// Falls back to 9/16 (vertical) if unavailable or unparseable.
  double _aspectRatio() {
    final dim = video.dimensions;
    if (dim == null) return 9 / 16;
    final parts = dim.split('x');
    if (parts.length != 2) return 9 / 16;
    final w = double.tryParse(parts[0]);
    final h = double.tryParse(parts[1]);
    if (w == null || h == null || h == 0) return 9 / 16;
    return w / h;
  }

  @override
  Widget build(BuildContext context) {
    final thumbnailUrl = video.thumbnailUrl;
    final ratio = _aspectRatio();
    final maxSize = this.maxSize;
    final height = maxSize == null
        ? 200.0
        : math.min(maxSize.height, maxSize.width / ratio);
    return Center(
      // Rounds the thumbnail from outside the Hero: a clip inside the Hero
      // child rides into the flight shuttle and fights the shape the
      // preview's flightShuttleBuilder is morphing towards.
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          VideoEditorConstants.clipPreviewCornerRadius,
        ),
        child: Hero(
          tag: VideoEditorConstants.heroMetaPreviewId,
          child: SizedBox(
            height: height,
            width: height * ratio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (pendingThumbnailPath != null)
                  ClipThumbnailImage(
                    path: pendingThumbnailPath!,
                    fit: BoxFit.cover,
                    placeholder: thumbnailUrl != null
                        ? VineCachedImage(imageUrl: thumbnailUrl)
                        : ColoredBox(color: context.vineColors.onSurfaceMuted),
                  )
                else if (thumbnailUrl != null)
                  VineCachedImage(imageUrl: thumbnailUrl)
                else
                  ColoredBox(
                    color: context.vineColors.onSurfaceMuted,
                    child: const DivineIcon(
                      icon: .playCircle,
                      size: 64,
                      color: VineTheme.whiteText,
                    ),
                  ),
                if (onEditCover != null)
                  Center(
                    child: Semantics(
                      button: true,
                      label: context.l10n.shareMenuChangeCover,
                      excludeSemantics: true,
                      child: DivineIconButton(
                        icon: .pencilSimpleLine,
                        type: .ghostOverMedia,
                        size: .small,
                        onPressed: onEditCover,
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
