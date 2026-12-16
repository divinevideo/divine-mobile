// ABOUTME: A tutorial card in the tips sheet that opens in place into the
// ABOUTME: tutorial's player, its thumbnail growing into the video.

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/camera_tips/camera_tips_context.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_tutorial_credit.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_video_player.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Builds the player inside an open tutorial card. Tests replace it so they
/// need no native player channels.
typedef CameraTipsPlayerBuilder = Widget Function(
  BuildContext context, {
  required VideoEvent video,
});

/// One tutorial in the tips sheet.
///
/// Closed, it shows the thumbnail, title and summary, and a tap opens it.
/// Open, it plays the tutorial above its title and description, with a close
/// button in its corner. The thumbnail grows into the player as the card
/// opens, and shrinks back as it closes.
class CameraTipsTutorialCard extends StatefulWidget {
  const CameraTipsTutorialCard({
    required this.video,
    required this.isOpen,
    required this.onOpen,
    required this.onClose,
    this.playerBuilder,
    super.key,
  });

  final VideoEvent video;

  /// Whether the card is open and playing [video].
  final bool isOpen;
  final VoidCallback onOpen;
  final VoidCallback onClose;
  final CameraTipsPlayerBuilder? playerBuilder;

  @override
  State<CameraTipsTutorialCard> createState() => _CameraTipsTutorialCardState();
}

class _CameraTipsTutorialCardState extends State<CameraTipsTutorialCard>
    with SingleTickerProviderStateMixin {
  static const Duration _duration = Duration(milliseconds: 420);
  static const Curve _curve = Curves.easeInOutCubic;
  static const double _fallbackAspectRatio = 9 / 16;

  /// Space kept between an opened card and the edges of the list.
  static const _revealMargin = 12.0;

  late final AnimationController _openness = AnimationController(
    vsync: this,
    duration: _duration,
    value: widget.isOpen ? 1 : 0,
  );
  late final CurvedAnimation _curvedOpenness = CurvedAnimation(
    parent: _openness,
    curve: _curve,
  );

  /// The ratio the player decoded, or `null` until it reports one.
  double? _decodedAspectRatio;

  /// Keeps the player, and the controller a full-screen page may be showing,
  /// when reduced motion toggles and the height animation around it comes
  /// or goes.
  final GlobalKey _playerKey = GlobalKey();

  double get _aspectRatio {
    if (_decodedAspectRatio case final ratio?) return ratio;
    final width = widget.video.width;
    final height = widget.video.height;
    if (width != null && height != null && width > 0 && height > 0) {
      return width / height;
    }
    return _fallbackAspectRatio;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _openness.duration = _duration.autoReduceMotion(context);
  }

  @override
  void didUpdateWidget(CameraTipsTutorialCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isOpen == widget.isOpen) return;
    if (widget.isOpen) {
      _openness.forward();
      // Without motion nothing animates the height, so nothing ends.
      if (context.reduceMotion) _revealAfterLayout();
    } else {
      _openness.reverse();
    }
  }

  @override
  void dispose() {
    _curvedOpenness.dispose();
    _openness.dispose();
    super.dispose();
  }

  /// Reveals the card once its final height is laid out, which is after the
  /// frame its height animation ends in.
  void _revealAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.isOpen) _revealSelf();
    });
  }

  /// Scrolls the list as little as it takes to show the whole opened card,
  /// or its top when it is taller than the list.
  void _revealSelf() {
    final card = context.findRenderObject();
    final position = Scrollable.maybeOf(context)?.position;
    if (card == null || position == null) return;
    final viewport = RenderAbstractViewport.maybeOf(card);
    if (viewport == null) return;
    final showTop = viewport.getOffsetToReveal(card, 0).offset - _revealMargin;
    final showBottom =
        viewport.getOffsetToReveal(card, 1).offset + _revealMargin;
    final target =
        (showBottom > showTop
                ? showTop
                : position.pixels.clamp(showBottom, showTop))
            .clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < 1) return;
    if (context.reduceMotion) {
      position.jumpTo(target);
    } else {
      position.animateTo(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final video = widget.video;

    return AnimatedBuilder(
      animation: _curvedOpenness,
      builder: (context, _) {
        final progress = _curvedOpenness.value;
        final isSettledOpen = widget.isOpen && _openness.isCompleted;
        final layers = _CardLayers(
          video: video,
          isOpen: widget.isOpen,
          progress: progress,
          fade: _openness.value,
          aspectRatio: _aspectRatio,
          onOpen: widget.onOpen,
          onClose: widget.onClose,
          player: widget.isOpen
              ? widget.playerBuilder?.call(context, video: video) ??
                    CameraTipsVideoPlayer(
                      key: _playerKey,
                      videoUrl: video.videoUrl ?? '',
                      thumbnailUrl: video.thumbnailUrl,
                      showOverlays: isSettledOpen,
                      fallbackAspectRatio: _aspectRatio,
                      onAspectRatioChanged: (ratio) =>
                          setState(() => _decodedAspectRatio = ratio),
                    )
              : null,
        );
        return Material(
          color: colors.surfaceContainer,
          shape: RoundedRectangleBorder(
            borderRadius: .circular(lerpDouble(16, 20, progress)!),
            side: BorderSide.lerp(
              BorderSide(color: colors.outline),
              BorderSide(color: colors.accentBrand.withValues(alpha: 0.4)),
              progress,
            ),
          ),
          clipBehavior: .antiAlias,
          // AnimatedSize asserts in layout with a zero duration.
          child: context.reduceMotion
              ? layers
              : AnimatedSize(
                  duration: _duration,
                  curve: _curve,
                  alignment: .topCenter,
                  onEnd: _revealAfterLayout,
                  child: layers,
                ),
        );
      },
    );
  }
}

/// The card's closed and open content, cross-fading as it opens, and the
/// media flying between the thumbnail's place and the player's.
///
/// Whichever content the card is heading for sizes it, and the other one
/// overhangs until it fades out: the [AnimatedSize] around it animates the
/// height between the two.
class _CardLayers extends StatelessWidget {
  const _CardLayers({
    required this.video,
    required this.isOpen,
    required this.progress,
    required this.fade,
    required this.aspectRatio,
    required this.onOpen,
    required this.onClose,
    required this.player,
  });

  static const _closedPadding = 10.0;
  static const _thumbnailSize = Size(56, 76);
  static const _openPadding = 12.0;
  static const _playerMaxWidth = 260.0;
  static const _playerMaxHeight = 360.0;

  /// Room left beside the player for the close button in the corner.
  static const _closeButtonRoom = 52.0;

  final VideoEvent video;
  final bool isOpen;

  /// How far open the card is, eased, for positions and sizes.
  final double progress;

  /// How far open the card is, linear, for the cross-fades.
  final double fade;

  /// The video's width over height.
  final double aspectRatio;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  /// The tutorial's player, while the card is open.
  final Widget? player;

  static Size _playerSize(double cardWidth, double aspectRatio) {
    final maxWidth = math
        .min(_playerMaxWidth, cardWidth - 2 * _closeButtonRoom)
        .clamp(0.0, _playerMaxWidth);
    final width = math.min(maxWidth, _playerMaxHeight * aspectRatio);
    return Size(width, width / aspectRatio);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final playerSize = _playerSize(width, aspectRatio);
        final playerRect = Rect.fromLTWH(
          (width - playerSize.width) / 2,
          _openPadding,
          playerSize.width,
          playerSize.height,
        );
        // Where the closed content's row leaves room for it: its start.
        final thumbnailLeft = switch (Directionality.of(context)) {
          TextDirection.ltr => _closedPadding,
          TextDirection.rtl => width - _closedPadding - _thumbnailSize.width,
        };
        final thumbnailRect =
            Offset(thumbnailLeft, _closedPadding) & _thumbnailSize;
        final openOpacity = const Interval(0.45, 1).transform(fade);

        final closed = Opacity(
          key: const ValueKey('closed'),
          opacity: 1 - const Interval(0, 0.35).transform(fade),
          child: IgnorePointer(
            ignoring: isOpen,
            child: ExcludeSemantics(
              excluding: isOpen,
              child: _ClosedContent(
                video: video,
                padding: _closedPadding,
                thumbnailSize: _thumbnailSize,
                onOpen: onOpen,
              ),
            ),
          ),
        );
        final open = Opacity(
          key: const ValueKey('open'),
          opacity: openOpacity,
          child: IgnorePointer(
            ignoring: !isOpen,
            child: ExcludeSemantics(
              excluding: !isOpen,
              child: _OpenContent(
                video: video,
                padding: _openPadding,
                playerHeight: playerSize.height,
              ),
            ),
          ),
        );

        return Stack(
          children: [
            if (!isOpen)
              closed
            else if (fade < 1)
              Positioned(
                key: const ValueKey('closed'),
                top: 0,
                left: 0,
                right: 0,
                child: closed,
              ),
            if (isOpen)
              open
            else if (fade > 0)
              Positioned(
                key: const ValueKey('open'),
                top: 0,
                left: 0,
                right: 0,
                child: open,
              ),
            Positioned.fromRect(
              key: const ValueKey('media'),
              rect: Rect.lerp(thumbnailRect, playerRect, progress)!,
              child: IgnorePointer(
                ignoring: !isOpen,
                child: ExcludeSemantics(
                  excluding: !isOpen,
                  child: _CardMedia(
                    thumbnailUrl: video.thumbnailUrl,
                    progress: progress,
                    player: player,
                  ),
                ),
              ),
            ),
            if (isOpen || fade > 0)
              PositionedDirectional(
                key: const ValueKey('close'),
                top: 4,
                end: 4,
                child: Opacity(
                  opacity: openOpacity,
                  child: IgnorePointer(
                    ignoring: !isOpen,
                    child: ExcludeSemantics(
                      excluding: !isOpen,
                      child: DivineIconButton(
                        icon: .x,
                        semanticLabel: l10n.cameraTipsClosePlayerLabel,
                        size: .small,
                        type: .ghost,
                        onPressed: onClose,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The thumbnail, or the player once the card opens, with the closed card's
/// play symbol fading out as it grows.
class _CardMedia extends StatelessWidget {
  const _CardMedia({
    required this.thumbnailUrl,
    required this.progress,
    required this.player,
  });

  final String? thumbnailUrl;
  final double progress;
  final Widget? player;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: .circular(lerpDouble(10, 16, progress)!),
      child: Stack(
        fit: .expand,
        children: [
          CameraTipsThumbnail(url: thumbnailUrl),
          ?player,
          if (progress < 1)
            Opacity(
              opacity: 1 - progress,
              child: const ColoredBox(
                color: VineTheme.scrim35,
                child: Center(
                  child: DivineIcon(
                    icon: DivineIconName.playFill,
                    color: VineTheme.whiteText,
                    size: 20,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A closed tutorial card's shape as bones, while the tutorials load.
///
/// Paints its thumbnail and text as bones under an enclosing [Skeletonizer]
/// with `ignoreContainers` on, so the card itself keeps its fill and border.
class CameraTipsTutorialCardSkeleton extends StatelessWidget {
  const CameraTipsTutorialCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    const thumbnailSize = _CardLayers._thumbnailSize;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: .circular(16),
        border: Border.all(color: colors.outline),
      ),
      child: Padding(
        padding: const .all(_CardLayers._closedPadding),
        child: Row(
          spacing: 12,
          children: [
            Bone(
              width: thumbnailSize.width,
              height: thumbnailSize.height,
              borderRadius: .circular(10),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 8,
                children: [
                  Bone.text(
                    words: 4,
                    style: VineTheme.titleSmallFont(color: colors.primaryText),
                  ),
                  Bone.multiText(
                    style: VineTheme.bodySmallFont(
                      color: colors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClosedContent extends StatelessWidget {
  const _ClosedContent({
    required this.video,
    required this.padding,
    required this.thumbnailSize,
    required this.onOpen,
  });

  final VideoEvent video;
  final double padding;
  final Size thumbnailSize;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final title = tutorialDisplayTitle(video);
    final summary = tutorialSummaryCaption(video);

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: .all(padding),
            child: Row(
              crossAxisAlignment: .start,
              spacing: 12,
              children: [
                // The card's media layer draws the thumbnail here.
                SizedBox.fromSize(size: thumbnailSize),
                Expanded(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: thumbnailSize.height,
                    ),
                    child: Column(
                      mainAxisAlignment: .center,
                      crossAxisAlignment: .start,
                      spacing: 4,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: VineTheme.titleSmallFont(
                            color: colors.primaryText,
                          ),
                        ),
                        if (summary.isNotEmpty)
                          Text(
                            summary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: VineTheme.bodySmallFont(
                              color: colors.secondaryText,
                            ),
                          ),
                      ],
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

class _OpenContent extends StatelessWidget {
  const _OpenContent({
    required this.video,
    required this.padding,
    required this.playerHeight,
  });

  final VideoEvent video;
  final double padding;
  final double playerHeight;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final title = tutorialDisplayTitle(video);
    final blocks = tutorialDescriptionBlocks(video);

    return Padding(
      padding: .all(padding),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          // The card's media layer draws the player here.
          SizedBox(height: playerHeight),
          if (title.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              title,
              style: VineTheme.titleMediumFont(color: colors.primaryText),
            ),
          ],
          if (blocks.isNotEmpty) ...[
            const SizedBox(height: 10),
            _TutorialDescription(blocks: blocks),
          ],
        ],
      ),
    );
  }
}

/// A tutorial's description: paragraphs, numbered or bulleted steps, and a
/// muted credit line.
class _TutorialDescription extends StatelessWidget {
  const _TutorialDescription({required this.blocks});

  final List<TutorialTextBlock> blocks;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Column(
      crossAxisAlignment: .start,
      spacing: 12,
      children: [
        for (final block in blocks)
          switch (block) {
            TutorialParagraph(:final text) => Text(
              text,
              style: VineTheme.bodyMediumFont(color: colors.secondaryText),
            ),
            TutorialList(:final items) => Column(
              crossAxisAlignment: .start,
              spacing: 6,
              children: [
                for (final item in items)
                  _TutorialListItem(marker: item.marker, text: item.text),
              ],
            ),
            final TutorialCredit credit => CameraTipsTutorialCredit(
              credit: credit,
            ),
          },
      ],
    );
  }
}

class _TutorialListItem extends StatelessWidget {
  const _TutorialListItem({required this.marker, required this.text});

  final String marker;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Row(
      crossAxisAlignment: .baseline,
      textBaseline: .alphabetic,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 24),
          child: Text(
            marker,
            style: VineTheme.labelLargeFont(color: colors.accentBrand),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            style: VineTheme.bodyMediumFont(color: colors.primaryText),
          ),
        ),
      ],
    );
  }
}
