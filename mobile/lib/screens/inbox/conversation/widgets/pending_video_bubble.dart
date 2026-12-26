// ABOUTME: Bubble for an outgoing video DM that has not landed yet: its frame
// ABOUTME: with a ring or warning icon, and its status or failure below.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/outgoing_video_dm.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_draft_badge.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_send_flight.dart';
import 'package:openvine/screens/inbox/conversation/widgets/encrypted_video_card.dart';
import 'package:openvine/widgets/blurhash_display.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';

/// The corners of a [PendingVideoBubble]: those of a sent message, with the
/// small corner on the sender's side.
const BorderRadius _bubbleRadius = BorderRadius.only(
  topLeft: Radius.circular(16),
  topRight: Radius.circular(16),
  bottomLeft: Radius.circular(16),
  bottomRight: Radius.circular(4),
);

/// Right-aligned bubble for an outgoing video while it is queued, preparing,
/// uploading, publishing or failed.
///
/// The fixed-size card holds only the frame and a centred overlay: a progress
/// ring, or a warning icon once the send failed. The status line, and for a
/// failure its message and actions, sit below the card so they can grow with
/// the text scale.
///
/// The card and its text are one merged semantics node: while uploading it
/// reads the percent, while failed it says so and why, and in the other
/// in-flight phases it reads the status line. Retry, Send anyway and Remove
/// stay separate buttons.
class PendingVideoBubble extends StatefulWidget {
  const PendingVideoBubble({
    required this.entry,
    required this.onRetry,
    required this.onRemove,
    required this.onSendAnyway,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  /// The outgoing video this bubble shows.
  final OutgoingVideoDm entry;

  /// Retries a send that failed with [OutgoingVideoDm.canRetry].
  final VoidCallback onRetry;

  /// Removes a failed send from the conversation. Called once the bubble has
  /// shrunk away, or at once under reduced motion.
  final VoidCallback onRemove;

  /// Sends a clip that failed its check as a plain video, for an entry with
  /// [OutgoingVideoDm.canSendAnyway].
  final VoidCallback onSendAnyway;

  /// Space around the bubble, which closes with it as it is removed.
  final EdgeInsetsGeometry padding;

  @override
  State<PendingVideoBubble> createState() => _PendingVideoBubbleState();
}

class _PendingVideoBubbleState extends State<PendingVideoBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _presence = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );

  /// Remove was tapped, and the bubble is shrinking away.
  bool _removing = false;

  /// [PendingVideoBubble.onRemove] was called.
  bool _removed = false;

  /// The frame of the sent message's card decoded ahead, so that card shows
  /// it from the moment it takes this bubble's place.
  String? _decodedFrame;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _decodeSentFrame();
  }

  @override
  void didUpdateWidget(PendingVideoBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    _decodeSentFrame();
  }

  void _decodeSentFrame() {
    final path = widget.entry.sentFramePath;
    if (path == null || path == _decodedFrame) return;
    _decodedFrame = path;
    unawaited(precacheImage(encryptedVideoFrameImage(context, path), context));
  }

  void _remove() {
    if (_removing) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _finishRemoving();
      return;
    }
    setState(() => _removing = true);
    unawaited(_presence.reverse().whenComplete(_finishRemoving));
  }

  void _finishRemoving() {
    if (_removed) return;
    _removed = true;
    widget.onRemove();
  }

  @override
  void dispose() {
    // A bubble taken away mid-animation, as when the thread closes, is still
    // removed.
    if (_removing) _finishRemoving();
    _presence.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: _presence,
      curve: Curves.easeInCubic,
    );
    return SizeTransition(
      sizeFactor: curved,
      child: FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          alignment: AlignmentDirectional.centerEnd.resolve(
            Directionality.of(context),
          ),
          scale: Tween<double>(begin: 0.8, end: 1).animate(curved),
          child: IgnorePointer(
            ignoring: _removing,
            child: Padding(
              padding: widget.padding,
              child: _PendingVideoBubbleBody(
                entry: widget.entry,
                onRetry: widget.onRetry,
                onRemove: _remove,
                onSendAnyway: widget.onSendAnyway,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PendingVideoBubbleBody extends StatelessWidget {
  const _PendingVideoBubbleBody({
    required this.entry,
    required this.onRetry,
    required this.onRemove,
    required this.onSendAnyway,
  });

  final OutgoingVideoDm entry;
  final VoidCallback onRetry;
  final VoidCallback onRemove;
  final VoidCallback onSendAnyway;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isFailed = entry.phase == OutgoingVideoDmPhase.failed;
    final isUploading = entry.phase == OutgoingVideoDmPhase.uploading;
    final percent = NumberFormat.percentPattern(
      l10n.localeName,
    ).format((entry.uploadProgress ?? 0).clamp(0.0, 1.0));
    final statusText = switch (entry.phase) {
      OutgoingVideoDmPhase.queued => l10n.dmPendingVideoWaiting,
      OutgoingVideoDmPhase.checking ||
      OutgoingVideoDmPhase.encrypting => l10n.dmPendingVideoPreparing,
      OutgoingVideoDmPhase.uploading => l10n.dmPendingVideoUploading(percent),
      OutgoingVideoDmPhase.publishing => l10n.dmPendingVideoSending,
      OutgoingVideoDmPhase.sent => null,
      OutgoingVideoDmPhase.failed => switch (entry.failure) {
        OutgoingVideoDmFailure.tooLarge when entry.isDraft =>
          l10n.libraryDraftShareTooLarge,
        OutgoingVideoDmFailure.tooLarge => l10n.dmVideoTooLarge(
          '$videoDmMaxMegabytes',
        ),
        OutgoingVideoDmFailure.clipNotVerified => l10n.dmClipNotVerifiedWarning,
        OutgoingVideoDmFailure.connectionLost =>
          entry.isDraft
              ? l10n.dmDraftSendConnectionLost
              : l10n.dmVideoSendConnectionLost,
        OutgoingVideoDmFailure.serverError =>
          entry.isDraft
              ? l10n.dmDraftSendServerError
              : l10n.dmVideoSendServerError,
        OutgoingVideoDmFailure.failed || null =>
          entry.isDraft ? l10n.libraryDraftShareFailed : l10n.dmVideoSendFailed,
      },
    };
    // A draft shows its cover when it has one, as its chat card will.
    final hasCard =
        !entry.isDraft || (entry.draftBlurhash?.isNotEmpty ?? false);
    // The ring on the card already shows a send on its way. The line under
    // it speaks only once the send stopped and waits on the sender, or when
    // there is no card to carry the ring.
    final showsStatusLine =
        statusText != null && (!hasCard || isFailed || entry.stalledAt != null);
    // No line on the bubble says it is a draft, so the label does.
    final semanticsLabel = entry.isDraft
        ? [
            l10n.dmSharedDraft,
            if (!showsStatusLine && statusText != null) statusText,
          ].join('\n')
        : entry.canSendAnyway
        ? l10n.dmPendingClipNotVerifiedSemantics
        : isFailed
        ? l10n.dmPendingVideoFailedSemantics
        : isUploading
        ? l10n.dmPendingVideoSemantics(percent)
        : statusText;

    // Where a picture sent from the field lands: the card, or a whole draft
    // bubble without one.
    final clip = entry.clip;
    final flightKey = clip != null
        ? DmSendFlightKeys.clip(clip.id)
        : entry.isDraft
        ? DmSendFlightKeys.draft
        : DmSendFlightKeys.video;

    // The sent bubble's fill and shape. The buttons of a failed send carry a
    // 4 px halo for their tap target, so the bubble's own bottom padding shrinks
    // by as much while they show and the space below them stays 16.
    final bubble = Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: const BoxDecoration(
        color: VineTheme.primaryBubble,
        borderRadius: _bubbleRadius,
      ),
      child: AnimatedPadding(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : _Reveal.duration,
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.only(bottom: isFailed ? 0 : 4),
        child: SizedBox(
          width: encryptedVideoCardWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Semantics(
                container: true,
                label: semanticsLabel,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      spacing: 8,
                      children: [
                        if (hasCard)
                          ExcludeSemantics(
                            child: DmSendFlightTarget(
                              flightKey: flightKey,
                              radius: encryptedVideoCardRadius,
                              child: _PendingCard(entry: entry),
                            ),
                          ),
                        if (entry.draftTitle case final title?
                            when entry.isDraft && title.trim().isNotEmpty)
                          _DraftTitle(title.trim()),
                      ],
                    ),
                    // A failure's line says why it failed, which the label
                    // does not; in flight the label already reads it.
                    _Reveal(
                      visible: showsStatusLine,
                      child: statusText == null
                          ? null
                          : Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: ExcludeSemantics(
                                excluding: !entry.isDraft && !isFailed,
                                child: _StatusText(statusText),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              _Reveal(
                visible: isFailed,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: _FailedActions(
                    canRetry: entry.canRetry,
                    canSendAnyway: entry.canSendAnyway,
                    onRetry: onRetry,
                    onRemove: onRemove,
                    onSendAnyway: onSendAnyway,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: !hasCard
          ? DmSendFlightTarget(
              flightKey: flightKey,
              radius: _bubbleRadius.topLeft.x,
              child: bubble,
            )
          : bubble,
    );
  }
}

/// The fixed-size card: the frame, and over it a scrim with the ring or the
/// warning icon. A sent video drops the overlay. A draft's badge sits on top,
/// where the field showed it on the picture that flew up.
class _PendingCard extends StatelessWidget {
  const _PendingCard({required this.entry});

  final OutgoingVideoDm entry;

  @override
  Widget build(BuildContext context) {
    final phase = entry.phase;
    return ClipRRect(
      borderRadius: BorderRadius.circular(encryptedVideoCardRadius),
      child: SizedBox(
        width: encryptedVideoCardWidth,
        height: encryptedVideoCardHeight,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _PendingPreview(entry: entry),
            if (phase != OutgoingVideoDmPhase.sent) ...[
              const ColoredBox(color: VineTheme.scrim50),
              Center(
                // The ring gives way to the warning when the send stops.
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : _Reveal.duration,
                  child: phase == OutgoingVideoDmPhase.failed
                      ? const DivineIcon(
                          key: ValueKey('failed'),
                          icon: DivineIconName.warningCircle,
                          size: 40,
                          color: VineTheme.whiteText,
                        )
                      : DivineCircularProgressIndicator(
                          key: const ValueKey('on its way'),
                          value: phase == OutgoingVideoDmPhase.uploading
                              ? (entry.uploadProgress ?? 0).clamp(0.0, 1.0)
                              : null,
                          color: VineTheme.whiteText,
                          backgroundColor: VineTheme.scrim50,
                        ),
                ),
              ),
            ],
            if (entry.isDraft)
              const PositionedDirectional(
                start: DmDraftBadge.inset,
                bottom: DmDraftBadge.inset,
                child: DmDraftBadge(),
              ),
          ],
        ),
      ),
    );
  }
}

/// The clip's thumbnail, else the frame this device read from the video or a
/// draft's cover image, else a draft's cover blurhash, else a neutral card
/// with a play icon: the picture the field showed for it first, so what flew
/// up stays on screen.
class _PendingPreview extends StatelessWidget {
  const _PendingPreview({required this.entry});

  final OutgoingVideoDm entry;

  @override
  Widget build(BuildContext context) {
    final frame = entry.frame;
    final blurhash = entry.draftBlurhash;
    final fallback = frame != null
        ? Image.memory(
            frame,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) =>
                ColoredBox(color: context.vineColors.card),
          )
        : blurhash != null && blurhash.isNotEmpty
        ? BlurhashDisplay(
            blurhash: blurhash,
            width: encryptedVideoCardWidth,
            height: encryptedVideoCardHeight,
          )
        : ColoredBox(
            color: context.vineColors.card,
            child: Center(
              child: DivineIcon(
                icon: DivineIconName.playCircleFill,
                color: context.vineColors.onSurfaceMuted,
                size: 48,
              ),
            ),
          );
    return switch (entry.clip?.thumbnailPath) {
      final path? => ClipThumbnailImage(
        path: path,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        placeholder: fallback,
      ),
      null => fallback,
    };
  }
}

/// Status or failure line under the card.
class _StatusText extends StatelessWidget {
  const _StatusText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.end,
      // White in both appearances: the sent fill stays green in light mode.
      style: VineTheme.labelMediumFont(color: VineTheme.whiteText),
    );
  }
}

/// The title of a draft being sent, as its chat card will show it.
class _DraftTitle extends StatelessWidget {
  const _DraftTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      textAlign: TextAlign.end,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: VineTheme.titleSmallFont(color: VineTheme.whiteText),
    );
  }
}

/// Retry (only when a retry could succeed), Send anyway (only for a clip
/// that failed its check) and Remove.
class _FailedActions extends StatelessWidget {
  const _FailedActions({
    required this.canRetry,
    required this.canSendAnyway,
    required this.onRetry,
    required this.onRemove,
    required this.onSendAnyway,
  });

  final bool canRetry;
  final bool canSendAnyway;
  final VoidCallback onRetry;
  final VoidCallback onRemove;
  final VoidCallback onSendAnyway;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The choices stack, each as wide as the card; a long label wraps to a
    // second line rather than getting cut.
    return Column(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Not the green primary, which would get lost on the green fill.
        if (canRetry)
          DivineButton(
            label: l10n.commonRetry,
            type: DivineButtonType.tertiary,
            size: DivineButtonSize.small,
            maxLines: 2,
            onPressed: onRetry,
          ),
        if (canSendAnyway)
          DivineButton(
            label: l10n.dmClipSendAnyway,
            type: DivineButtonType.tertiary,
            size: DivineButtonSize.small,
            maxLines: 2,
            onPressed: onSendAnyway,
          ),
        DivineButton(
          label: l10n.dmPendingVideoRemove,
          type: DivineButtonType.secondary,
          size: DivineButtonSize.small,
          maxLines: 2,
          onPressed: onRemove,
        ),
      ],
    );
  }
}

/// Opens [child] in under what is above it when [visible] turns true, and
/// folds it away again when it turns false, still showing the last child
/// while it folds. Shown or gone at once under reduced motion.
class _Reveal extends StatefulWidget {
  const _Reveal({required this.visible, required this.child});

  /// How long the child takes to open or fold away.
  static const Duration duration = Duration(milliseconds: 260);

  final bool visible;

  /// What shows while [visible]; not read otherwise.
  final Widget? child;

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _Reveal.duration,
    value: widget.visible ? 1 : 0,
  )..addStatusListener(_onStatus);

  late final Animation<double> _size = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  /// The child last shown, kept while it folds away.
  Widget? _shown;

  void _onStatus(AnimationStatus status) {
    // Folded away: it leaves the tree.
    if (status.isDismissed && !widget.visible && _shown != null) {
      setState(() => _shown = null);
    }
  }

  @override
  void didUpdateWidget(_Reveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible == oldWidget.visible) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = widget.visible ? 1 : 0;
    } else if (widget.visible) {
      _controller.forward();
    } else {
      // Not animateTo(0), which ends as completed rather than dismissed.
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.visible) _shown = widget.child;
    if (!widget.visible && _controller.isDismissed) _shown = null;
    final shown = _shown;
    if (shown == null) return const SizedBox.shrink();
    return IgnorePointer(
      ignoring: !widget.visible,
      child: ExcludeSemantics(
        excluding: !widget.visible,
        child: SizeTransition(
          sizeFactor: _size,
          alignment: AlignmentDirectional.topCenter,
          child: FadeTransition(opacity: _controller, child: shown),
        ),
      ),
    );
  }
}
