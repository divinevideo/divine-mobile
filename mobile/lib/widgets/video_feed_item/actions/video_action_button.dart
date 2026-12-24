// ABOUTME: Shared base widget for video overlay action buttons.
// ABOUTME: 48x48 tap target containing a 24 icon over its interaction count.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/utils/string_utils.dart';

/// Base widget for video overlay action buttons (like, comment, repost, share).
///
/// A 48x48 fully tappable container with a 24 icon. Once the video has at
/// least one interaction, the formatted [count] sits beneath the icon; there
/// is no text label. A button showing a count also keeps extra space above
/// it in the column. 48x48 is a *minimum* — the button may grow past it so
/// the count never clips.
///
/// Example usage:
/// ```dart
/// VideoActionButton(
///   icon: DivineIconName.heart,
///   semanticIdentifier: 'like_button',
///   semanticLabel: 'Like video',
///   onPressed: () => handleLike(),
///   iconColor: isLiked ? Colors.red : VineTheme.whiteText,
///   count: totalLikes,
/// )
/// ```
class VideoActionButton extends StatefulWidget {
  const VideoActionButton({
    required this.icon,
    required this.semanticIdentifier,
    required this.semanticLabel,
    this.onPressed,
    this.onLongPress,
    this.iconColor = VineTheme.whiteText,
    this.count = 0,
    this.isLoading = false,
    super.key,
  });

  /// The icon to display from the Divine design system.
  final DivineIconName icon;

  /// Semantics identifier for testing (e.g. 'like_button').
  final String semanticIdentifier;

  /// Accessibility label (e.g. 'Like video').
  final String semanticLabel;

  /// Called when the button is tapped. Null disables the button.
  final VoidCallback? onPressed;

  /// Called when the button is long-pressed. Optional secondary affordance —
  /// e.g. opens the list of users who reacted/reposted.
  final VoidCallback? onLongPress;

  /// Color applied to the SVG icon. Defaults to white.
  final Color iconColor;

  /// Count to display beneath the icon. Nothing is shown when 0.
  final int count;

  /// When true, shows a loading spinner instead of the icon.
  final bool isLoading;

  @override
  State<VideoActionButton> createState() => _VideoActionButtonState();
}

class _VideoActionButtonState extends State<VideoActionButton> {
  /// Cached icon subtree. The [ShadowedDivineIcon] depends only on
  /// [VideoActionButton.icon] and [VideoActionButton.iconColor], never on the
  /// [VideoActionButton.count]. Reusing the same widget instance across
  /// rebuilds lets Flutter skip re-running the icon when only the interaction
  /// count changes, which happens once per incoming like/comment/repost event
  /// during the cold-start flood.
  Widget? _icon;

  @override
  void didUpdateWidget(VideoActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.icon != widget.icon ||
        oldWidget.iconColor != widget.iconColor) {
      _icon = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final showsCount = !widget.isLoading && widget.count > 0;
    final icon = _icon ??= ShadowedDivineIcon(
      icon: widget.icon,
      color: widget.iconColor,
    );
    // A button with a count keeps extra space above it, on top of the
    // column's gap.
    return Padding(
      padding: EdgeInsets.only(top: showsCount ? _countButtonExtraGap : 0),
      child: Semantics(
        identifier: widget.semanticIdentifier,
        // Without text under the icon nothing else names the button, so the
        // tap and long-press actions merge into this labelled node.
        container: true,
        button: true,
        label: widget.semanticLabel,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.isLoading ? null : widget.onPressed,
          onLongPress: widget.isLoading ? null : widget.onLongPress,
          child: SizedBox(
            width: 48,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: showsCount ? _countGapThird : 0,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.isLoading)
                      const SizedBox.square(
                        dimension: 24,
                        child: DivineCircularProgressIndicator(
                          strokeWidth: 2,
                          color: VineTheme.whiteText,
                        ),
                      )
                    else
                      icon,
                    if (showsCount) _VideoActionCount(count: widget.count),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The space the action column leaves between every two buttons.
const double actionColumnGap = 5;

/// The extra space a button with a count keeps above it.
const double _countButtonExtraGap = 8;

/// A third of the 8 px that used to separate the icon from its count: one
/// third stays between them, the other two pad the button above and below.
const double _countGapThird = 8 / 3;

/// Formatted interaction count beneath a [VideoActionButton] icon.
class _VideoActionCount extends StatelessWidget {
  const _VideoActionCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: _countGapThird),
      child: Text(
        StringUtils.formatCompactNumber(count),
        style: VineTheme.labelSmallFont(color: VineTheme.whiteText).copyWith(
          shadows: VineTheme.buttonShadows,
        ),
        textAlign: TextAlign.center,
        // `softWrap: false` keeps a long count on one line so the width
        // genuinely overflows; with the default the text wraps, is cut at
        // one line, and ellipsizes off the wrap instead of the width.
        softWrap: false,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
