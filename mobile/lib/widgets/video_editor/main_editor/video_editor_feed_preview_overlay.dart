// ABOUTME: Semi-transparent feed UI overlay for the video editor canvas.
// ABOUTME: Shows where action buttons and author info will appear in the feed,
// ABOUTME: so creators can position layers to avoid being hidden.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/timeline_overlay_item.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/screens/feed/feed_mode_switch.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/widgets/caption_pill.dart';
import 'package:openvine/widgets/video_feed_item/blurred_video_backdrop.dart';
import 'package:openvine/widgets/video_feed_item/video_feed_item.dart';
import 'package:openvine/widgets/vine_bottom_nav.dart';

/// Overlay that simulates how the feed UI will look on top of the video.
///
/// This helps creators see where action buttons (like, comment, share) and
/// author info will appear, so they can position layers to avoid being hidden.
///
/// The overlay frames the video like the feed does: the screen minus the
/// bottom nav (or the comment bar, which is as tall) and the bottom inset.
/// The overlay aligns the letterboxed picture with the editor crop, keeping
/// the controls centered for a covering video. Where the editor runs in a window
/// the feed lays out differently, wider than tall or a large screen, the
/// overlay shows the feed of a phone held upright, where most people watch.
///
/// The title, description, sound and captions are only settled when the
/// video is published, and each line of them pushes the author row up. So
/// the overlay shows the tallest form of each: a title line, a full
/// two-line description, a sound row and a caption pill.
///
/// The feed is only built while it shows or fades out. The canvas rebuilds
/// this overlay on every editor change, such as each step of dragging a layer
/// along the timeline, and laying out the whole feed UI each time cost those
/// frames several milliseconds while nothing of it was on screen.
class VideoEditorFeedPreviewOverlay extends StatefulWidget {
  /// Creates a [VideoEditorFeedPreviewOverlay].
  const VideoEditorFeedPreviewOverlay({
    required this.targetAspectRatio,
    required this.isFeedPreviewVisible,
    super.key,
  });

  static const _animationDuration = Duration(milliseconds: 200);

  /// The target aspect ratio of the video being edited.
  final double targetAspectRatio;

  /// Whether the feed preview is currently visible.
  final bool isFeedPreviewVisible;

  @override
  State<VideoEditorFeedPreviewOverlay> createState() =>
      _VideoEditorFeedPreviewOverlayState();
}

class _VideoEditorFeedPreviewOverlayState
    extends State<VideoEditorFeedPreviewOverlay> {
  /// Whether the feed is on screen: visible, or still fading out.
  late bool _isShown = widget.isFeedPreviewVisible;

  @override
  void didUpdateWidget(VideoEditorFeedPreviewOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isFeedPreviewVisible) _isShown = true;
  }

  void _onFadeEnd() {
    if (widget.isFeedPreviewVisible || !_isShown) return;
    setState(() => _isShown = false);
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedOpacity(
        duration: VideoEditorFeedPreviewOverlay._animationDuration,
        opacity: widget.isFeedPreviewVisible ? 0.3 : 0.0,
        curve: Curves.easeInOut,
        onEnd: _onFadeEnd,
        child: _isShown
            ? _FeedPreviewFrame(targetAspectRatio: widget.targetAspectRatio)
            : const SizedBox.shrink(),
      ),
    );
  }
}

/// Positions the phone feed around the fixed picture on the editor canvas.
class _FeedPreviewFrame extends StatelessWidget {
  const _FeedPreviewFrame({required this.targetAspectRatio});

  final double targetAspectRatio;

  @override
  Widget build(BuildContext context) {
    // Invert the phone feed's fit. A square crop shows only the part of the
    // feed UI that overlaps the letterboxed picture, at the same alignment.
    final covers = videoCoversFeedViewport(
      aspectRatio: targetAspectRatio,
      shouldPortraitExpand: true,
    );
    return Center(
      child: covers
          ? const FittedBox(child: _FeedPreview())
          : AspectRatio(
              aspectRatio: targetAspectRatio,
              child: const FittedBox(
                fit: BoxFit.cover,
                alignment: feedLetterboxAlignment,
                clipBehavior: Clip.hardEdge,
                child: _FeedPreview(),
              ),
            ),
    );
  }
}

/// The feed UI at its natural size, independent of the editor canvas.
class _FeedPreview extends ConsumerWidget {
  const _FeedPreview();

  /// The phone the overlay shows the feed of in a wide or large window.
  static const Size _phoneWindow = Size(402, 874);

  /// The home indicator inset of [_phoneWindow].
  static const double _phoneBottomInset = 34;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final publicKey = ref.watch(
      nostrSessionProvider.select((session) => session.signedInPubkey),
    );
    final captionCue = context.select(
      (TimelineOverlayBloc bloc) => _longestCaptionCue(bloc.state),
    );
    final l10n = context.l10n;

    final window = MediaQuery.sizeOf(context);
    final layout = context.adaptiveLayout;
    final showsPhoneFeed =
        layout.enabled &&
        (window.width > window.height || layout.isLargeScreen);
    final screenSize = showsPhoneFeed ? _phoneWindow : window;
    // Read from the window: the editor's own MediaQuery has the bottom inset
    // removed already. The window reports it in physical pixels.
    final view = View.of(context);
    final bottomInset = showsPhoneFeed
        ? _phoneBottomInset
        : view.viewPadding.bottom / view.devicePixelRatio;

    return SizedBox(
      width: screenSize.width,
      height: screenSize.height - vineBottomNavBarHeight - bottomInset,
      // The feed's video ends above the bottom nav, so its overlay
      // sees no bottom inset.
      child: MediaQuery.removeViewPadding(
        context: context,
        removeBottom: true,
        // The feed's overlay sizes parts of itself from the screen.
        child: _FeedScreenSize(
          size: screenSize,
          child: Stack(
            fit: .expand,
            children: [
              const FeedModeSwitch(isPreviewMode: true),

              VideoOverlayActions(
                video: VideoEvent(
                  id: 'preview',
                  pubkey: publicKey ?? '',
                  timestamp: DateTime.now(),
                  createdAt: DateTime.now().millisecondsSinceEpoch,
                  title: l10n.videoMetadataTitleLabel,
                  // The line break keeps the description at its full
                  // two lines, however short each line is.
                  content:
                      '${l10n.videoMetadataDescriptionLabel}\n'
                      '${l10n.videoEditorFeedPreviewContent}',
                ),
                subtitleLayer: Padding(
                  padding: const EdgeInsets.only(
                    bottom: videoOverlaySubtitleGap,
                  ),
                  child: CaptionPill(
                    text: captionCue ?? l10n.videoEditorCaptionsLabel,
                  ),
                ),
                isVisible: true,
                isActive: true,
                isPreviewMode: true,
                isFullscreen: true,
                showBottomGradient: false,
                showSoundRowPlaceholder: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gives [child] the [size] of the screen whose feed the overlay shows.
class _FeedScreenSize extends StatelessWidget {
  const _FeedScreenSize({required this.size, required this.child});

  final Size size;
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(size: size),
    child: child,
  );
}

/// The longest of the edit's own caption cues the feed shows in its caption
/// pill, or `null` when it has none.
///
/// Burned-in captions are part of the video instead. Without cues of its own
/// the feed can still show a transcript of the video's speech.
String? _longestCaptionCue(TimelineOverlayState state) {
  if (state.captionsBurnIn) return null;
  String? longest;
  for (final item in state.items) {
    if (item.type != TimelineOverlayType.captions || item.layer != null) {
      continue;
    }
    final text = item.label.trim();
    if (text.length > (longest?.length ?? 0)) longest = text;
  }
  return longest;
}
