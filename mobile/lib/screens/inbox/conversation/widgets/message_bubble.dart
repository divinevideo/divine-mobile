// ABOUTME: Chat message bubble widget for sent and received messages.
// ABOUTME: Supports message grouping with variable border radius,
// ABOUTME: conditional timestamp display, clickable URLs, long-press actions,
// ABOUTME: and inline video preview cards for divine.video links.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' hide AspectRatio;
import 'package:openvine/blocs/dm/conversation/conversation_bloc.dart';
import 'package:openvine/blocs/dm/voice_playback/dm_voice_playback_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/nav_extensions.dart';
import 'package:openvine/router/navigation/hashtag_feed_navigation.dart';
import 'package:openvine/router/routes/search_routes.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/feed/dm_reply_context.dart';
import 'package:openvine/screens/inbox/conversation/dm_video_target.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_send_flight.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_sticker_image.dart';
import 'package:openvine/screens/inbox/conversation/widgets/encrypted_video_card.dart';
import 'package:openvine/screens/inbox/conversation/widgets/file_message_card.dart';
import 'package:openvine/screens/inbox/conversation/widgets/video_link_preview_cubit.dart';
import 'package:openvine/screens/inbox/conversation/widgets/voice_message_card.dart';
import 'package:openvine/screens/inbox/dm_display_text.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/external_link_launcher.dart';
import 'package:openvine/utils/string_utils.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_support.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_widgets.dart';
import 'package:openvine/widgets/markdown/markdown.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';

class _DmBubbleContent {
  const _DmBubbleContent({
    required this.videoTarget,
    required this.personalMessage,
    required this.textAfterUrl,
    required this.quotedReplyText,
  });

  factory _DmBubbleContent.parse(
    String boundedMessage, {
    required DmSharedVideoRef? sharedVideoRef,
    required DmSharedVideoRef? quotedVideoRef,
    required bool isFileMessage,
    required bool isTruncated,
  }) {
    // The prefix is deliberately bounded before this full-copy sanitizer and
    // every regex/split below. Sanitizing here also repairs malformed UTF-16
    // from JSON escapes before the string reaches Flutter's paragraph builder.
    final safeMessage = StringUtils.sanitizeUtf16(boundedMessage);
    // A URL the bound cut through is text until Show more reveals the rest,
    // and one in the caption of a file always is: the card is the file's.
    final videoMatch = isFileMessage
        ? null
        : firstCompleteDivineVideoUrlMatch(
            safeMessage,
            contentIsTruncated: isTruncated,
          );
    final videoTarget = isFileMessage
        ? null
        : resolveDmVideoTarget(
            content: safeMessage,
            sharedVideoRef: sharedVideoRef,
            contentIsTruncated: isTruncated,
          );

    final String? personalMessage;
    final String? textAfterUrl;
    if (videoMatch != null) {
      // The first-party share template is:
      //   [optional personal note]
      //   <blank line>
      //   "<video title>"
      //   <blank line>
      //   <URL>
      //   [optional trailing text]
      //
      // The quoted title duplicates the card footer, so it is stripped.
      // Everything else around the URL remains the sender's message.
      final afterLines = safeMessage
          .substring(videoMatch.end)
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .where((line) => !dmVideoCitationLine.hasMatch(line))
          .toList();
      textAfterUrl = afterLines.isEmpty ? null : afterLines.join('\n');

      final beforeLines = safeMessage
          .substring(0, videoMatch.start)
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .where((line) => !dmVideoQuotedTitleLine.hasMatch(line))
          .where((line) => !dmVideoCitationLine.hasMatch(line))
          .toList();
      personalMessage = beforeLines.isEmpty ? null : beforeLines.join('\n');
    } else if (videoTarget != null) {
      // Identity came from a structured citation rather than a body URL, so
      // this is not the share template: the body is only what the sender
      // typed. Strip the machine-readable citation, but keep quoted lines so
      // a sender's quoted comment is never mistaken for a template title.
      final lines = safeMessage
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .where((line) => !dmVideoCitationLine.hasMatch(line))
          .toList();
      personalMessage = lines.isEmpty ? null : lines.join('\n');
      textAfterUrl = null;
    } else {
      personalMessage = null;
      textAfterUrl = null;
    }

    final hasQuotedVideo =
        quotedVideoRef != null && videoTarget?.stableId == null;
    final quotedReplyText = hasQuotedVideo
        ? safeMessage
              .split('\n')
              .where((line) => !dmVideoCitationLine.hasMatch(line.trim()))
              .join('\n')
              .trim()
        : safeMessage;

    return _DmBubbleContent(
      videoTarget: videoTarget,
      personalMessage: personalMessage,
      textAfterUrl: textAfterUrl,
      quotedReplyText: quotedReplyText,
    );
  }

  final DmVideoTarget? videoTarget;
  final String? personalMessage;
  final String? textAfterUrl;
  final String quotedReplyText;
}

/// Width of the video share card thumbnail (also used to cap the
/// surrounding bubble's max width so the bubble doesn't grow wider
/// than the card when a personal note wraps below it).
const double _videoCardWidth = 248;

/// The size a sticker message is drawn at, the size of a cell in the sticker
/// sheet it was picked from.
const double _stickerSize = 140;

/// Height of the video share card thumbnail.
const double _videoCardHeight = 350;

/// Corner radius of the video share card thumbnail across all states
/// (resolved, loading, unavailable). Matches the Figma
/// `part/video thumbnail` component's radius/16.
const double _videoCardRadius = 16;

/// Text on a sent bubble's fixed [VineTheme.primaryBubble] fill, as Figma
/// draws it: 4.54:1 in both appearances. Anything laid over that fill darkens
/// it rather than lightens it, so the text keeps the 4.5:1 bar there too.
const Color _sentBubbleInk = VineTheme.whiteText;

/// The time on a sent bubble: Figma's `fg/on-surface-muted`, white at 55%.
final Color _sentBubbleTimeInk = _sentBubbleInk.withValues(alpha: 0x8C / 0xFF);

/// A wash over the sent fill for a chip or quote, darker so white text on it
/// stays readable.
final Color _sentFillWash = VineTheme.onPrimary.withValues(alpha: 0.25);

/// A single chat message bubble.
///
/// Sent bubbles (right-aligned), media included: primaryBubble background.
/// Received text bubbles (left-aligned): surfaceContainer background.
/// Received media bubbles use a neutral themed frame (mediaCard) so the
/// thumbnail reads as a media card, matching the Figma
/// `part/video thumbnail` share bubble.
///
/// Grouping behaviour:
/// - Only the first message in a group shows a timestamp (inside the bubble,
///   above the message text).
/// - The last message in a group gets a small (4px) "tail" corner on the
///   sender's side (bottom-right for sent, bottom-left for received).
/// - Non-last messages have all 16px rounded corners.
///
/// URLs in message text are rendered as tappable links that open in an
/// external browser. Long-pressing the bubble triggers [onLongPress].
class MessageBubble extends StatefulWidget {
  const MessageBubble({
    required this.message,
    required this.timestamp,
    required this.isSent,
    this.isFirstInGroup = true,
    this.isLastInGroup = true,
    this.onLongPress,
    this.onDoubleTap,
    this.onTap,
    this.onOpenEncryptedVideo,
    this.voicePlayback,
    this.onToggleVoiceMessage,
    this.onSeekVoiceMessage,
    this.deliveryStatus = DmDeliveryStatus.delivered,
    this.retractionStatus = DmRetractionStatus.none,
    this.dmReplyContext,
    this.sharedVideoRef,
    this.quotedVideoRef,
    this.fileMetadata,
    this.isFileMessage = false,
    this.draftAttachment,
    this.sticker,
    this.encryptedVideoFramePath,
    this.encryptedVideoHold,
    this.encryptedVideoFrameBlurhash,
    this.senderName,
    this.isSenderNameResolving = false,
    super.key,
  });

  final String message;
  final String timestamp;
  final bool isSent;

  /// Whether this is the first (topmost) message in a consecutive group
  /// from the same sender.  When true the timestamp is displayed.
  final bool isFirstInGroup;

  /// Whether this is the last (bottommost) message in a consecutive group
  /// from the same sender.  When true the tail corner is rendered.
  final bool isLastInGroup;

  /// Called when the user long-presses the bubble.
  final VoidCallback? onLongPress;

  /// Called when the user double-taps the bubble. Wired to double-tap-to-like,
  /// which adds a ❤️ reaction to the message. Null disables double-tap on the
  /// bubble (e.g. failed own sends). It is also suppressed internally on
  /// bubbles whose dominant content is itself a tap target (shared-video card,
  /// quoted-video reply) so the ancestor double-tap recognizer can't delay
  /// tap-to-open, and on truncated bubbles so their Show more / Show less
  /// links open on the first tap — see the wiring below. Screen readers
  /// never reach this — double-tap is the AT activation gesture — so the
  /// long-press picker stays the a11y path.
  final VoidCallback? onDoubleTap;

  /// Called when the user taps the bubble. Wired only for failed own sends
  /// (opens the resend/delete snackbar); null for every other bubble so a
  /// normal message keeps its default tap behaviour.
  final VoidCallback? onTap;

  /// Called when the user taps an [EncryptedVideoCard] to play the received
  /// encrypted video DM. Null when no play page is wired; a failed own send
  /// keeps the outer resend affordance and ignores this.
  final VoidCallback? onOpenEncryptedVideo;

  /// Playback of this bubble's voice message: null, like an idle state,
  /// unless it is the one loaded. Read only when [fileMetadata] is audio.
  final DmVoicePlaybackState? voicePlayback;

  /// Called when the user plays, pauses or resumes this bubble's voice
  /// message. Null when no player is wired; a failed own send keeps the
  /// outer resend affordance and ignores this.
  final VoidCallback? onToggleVoiceMessage;

  /// Called when the user moves playback of this bubble's voice message.
  final ValueChanged<Duration>? onSeekVoiceMessage;

  /// Per-bubble delivery state. Only rendered for sent messages; received
  /// bubbles ignore it. Defaults to [DmDeliveryStatus.delivered] so test
  /// fixtures and call sites that don't track outgoing-queue state work
  /// without churn.
  final DmDeliveryStatus deliveryStatus;

  /// State of this own message's delete-for-everyone delivery. Only a failed
  /// one shows: the conversation collapses the message while its deletion is
  /// pending.
  final DmRetractionStatus retractionStatus;

  /// Context for the in-player reply/reaction bar, used when this bubble's
  /// shared reel is tapped open. Null in non-DM call sites / tests.
  final DmReplyContext? dmReplyContext;

  /// Structured q-tag video reference parsed from the DM rumor, when present.
  /// Drives the message's OWN full share card. Mutually exclusive with
  /// [quotedVideoRef] — the call site passes one or the other.
  final DmSharedVideoRef? sharedVideoRef;

  /// Structured reference to the video this message *replies to*, when the
  /// message is a reply to a shared-reel DM. Renders a compact WhatsApp-style
  /// quoted preview above the reply text (distinct from the full [sharedVideoRef]
  /// card). Null for non-reply messages.
  final DmSharedVideoRef? quotedVideoRef;

  /// File metadata for a received kind 15 message. When
  /// [DmFileMetadata.isVideo] is true the bubble renders an
  /// [EncryptedVideoCard] instead of text, and when
  /// [DmFileMetadata.isAudio] is true a [VoiceMessageCard]. Null for text
  /// messages, and for a file whose tags are incomplete.
  final DmFileMetadata? fileMetadata;

  /// Whether this is a file message, whose [message] is then the caption its
  /// sender gave it, empty for none.
  final bool isFileMessage;

  /// The card for an encrypted editing project.
  final Widget? draftAttachment;

  /// The Divine sticker this message is, drawn large without a bubble; null
  /// for any other message.
  final DmStickerContent? sticker;

  /// Path of the frame this device read from the encrypted video it keeps,
  /// shown on the [EncryptedVideoCard]. Null until there is one.
  final String? encryptedVideoFramePath;

  /// Why the [EncryptedVideoCard] holds back its preview, null when it does
  /// not.
  final DmVideoHold? encryptedVideoHold;

  /// A blurhash read from the kept frame, for a blurred [EncryptedVideoCard]
  /// whose sender sent none.
  final String? encryptedVideoFrameBlurhash;

  /// Who wrote this message, for a thread where the title does not say: a
  /// group, whose title names the room. Null for a bubble that needs no
  /// attribution (a 1:1 thread, or the viewer's own message).
  ///
  /// Drawn above the first bubble of a run and read by screen readers on every
  /// bubble, so a listener moving bubble by bubble never loses the speaker.
  final String? senderName;

  /// Whether [senderName] is still being resolved. The name then shimmers and
  /// is left out of the screen-reader label, because it is a stand-in rather
  /// than the sender's real name.
  final bool isSenderNameResolving;

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble> {
  late int _visibleCodeUnitLimit;
  late DmDisplayTextSlice _displaySlice;
  late _DmBubbleContent _content;

  String get timestamp => widget.timestamp;
  bool get isSent => widget.isSent;
  bool get isFirstInGroup => widget.isFirstInGroup;
  bool get isLastInGroup => widget.isLastInGroup;
  VoidCallback? get onLongPress => widget.onLongPress;
  VoidCallback? get onDoubleTap => widget.onDoubleTap;
  VoidCallback? get onTap => widget.onTap;
  VoidCallback? get onOpenEncryptedVideo => widget.onOpenEncryptedVideo;
  DmDeliveryStatus get deliveryStatus => widget.deliveryStatus;
  DmRetractionStatus get retractionStatus => widget.retractionStatus;
  DmReplyContext? get dmReplyContext => widget.dmReplyContext;
  DmSharedVideoRef? get sharedVideoRef => widget.sharedVideoRef;
  DmSharedVideoRef? get quotedVideoRef => widget.quotedVideoRef;
  DmFileMetadata? get fileMetadata => widget.fileMetadata;

  @override
  void initState() {
    super.initState();
    _visibleCodeUnitLimit = dmInitialDisplayCodeUnits;
    _refreshContent();
  }

  @override
  void didUpdateWidget(MessageBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.message != widget.message ||
        oldWidget.isFileMessage != widget.isFileMessage ||
        oldWidget.sharedVideoRef != widget.sharedVideoRef ||
        oldWidget.quotedVideoRef != widget.quotedVideoRef) {
      _visibleCodeUnitLimit = dmInitialDisplayCodeUnits;
      _refreshContent();
    }
  }

  void _refreshContent() {
    _displaySlice = sliceDmDisplayText(
      widget.message,
      _visibleCodeUnitLimit,
    );
    _content = _DmBubbleContent.parse(
      _displaySlice.text,
      sharedVideoRef: widget.sharedVideoRef,
      quotedVideoRef: widget.quotedVideoRef,
      isFileMessage: widget.isFileMessage,
      isTruncated: _displaySlice.hasMore,
    );
  }

  void _showMore() {
    setState(() {
      _visibleCodeUnitLimit =
          (_visibleCodeUnitLimit + dmDisplayIncrementCodeUnits).clamp(
            0,
            dmMaxDisplayCodeUnits,
          );
      _refreshContent();
    });
  }

  void _showLess() {
    setState(() {
      _visibleCodeUnitLimit = dmInitialDisplayCodeUnits;
      _refreshContent();
    });
  }

  @override
  Widget build(BuildContext context) {
    final videoTarget = _content.videoTarget;
    final personalMessage = _content.personalMessage;
    final textAfterUrl = _content.textAfterUrl;
    final senderName = widget.senderName;

    // Video shares are always rendered as standalone blocks: the
    // thumbnail is too prominent to share a tail with an adjacent text
    // bubble from the same sender. Force first-and-last-in-group so
    // they get their own timestamp header, the tail corner on the
    // sender's side, and the full 8 px outer padding above and below.
    final hasVideo = videoTarget != null;
    // A received (or own) kind 15 video DM renders an encrypted card.
    final hasEncryptedVideo = fileMetadata?.isVideo == true;
    // A voice message's card sits in the text bubble's own frame rather than
    // the media one.
    final hasVoiceMessage = fileMetadata?.isAudio == true;
    // Both media cards share the neutral frame, the card-width cap, and the
    // standalone grouping.
    final hasMediaCard =
        hasVideo || hasEncryptedVideo || widget.draftAttachment != null;
    // A sticker stands on its own, on the page rather than in a bubble.
    final sticker = hasMediaCard ? null : widget.sticker;
    final hasSticker = sticker != null;
    // Every message of your own sits on the sent fill, media included; only a
    // received media card keeps the neutral frame.
    final isOnSentFill = isSent && !hasSticker;
    final effectiveIsFirstInGroup =
        hasMediaCard || hasSticker || isFirstInGroup;
    final effectiveIsLastInGroup = hasMediaCard || hasSticker || isLastInGroup;
    // Shared by the bubble itself and the failed/blocked status line below
    // it, so both stay capped to the same width instead of the status line
    // duplicating this expression and drifting from it.
    final bubbleMaxWidth = hasMediaCard
        ? _videoCardWidth + 32
        : MediaQuery.sizeOf(context).width * 0.75;

    // A reply that references a video (but doesn't itself render a full card)
    // shows a compact quoted preview above its text. Strip the trailing
    // machine-readable `nostr:` citation line the reply carries on the wire so
    // only the user's comment renders below the quote.
    final hasQuotedVideo = quotedVideoRef != null && !hasMediaCard;
    final quotedReplyText = _content.quotedReplyText;
    // An encrypted video card and a voice message show no caption, so they
    // suppress the text expansion controls that a long one would otherwise
    // grow.
    final hasExpansionControls =
        !hasEncryptedVideo &&
        !hasVoiceMessage &&
        (_displaySlice.hasMore ||
            _visibleCodeUnitLimit > dmInitialDisplayCodeUnits);

    // A hard-failed own send routes every tap to the outer resend/delete
    // affordance (long-press deliberately offers no resend — see
    // conversation_view.dart). The shared-video card and quoted-video frame
    // each own an unconditional tap-to-open recognizer that would otherwise
    // win the gesture arena over the card's dominant surface and swallow that
    // sole resend affordance, so their taps are disabled on a failed own send.
    final isFailedOwnSend = isSent && deliveryStatus == DmDeliveryStatus.failed;
    final isBlockedOwnSend =
        isSent && deliveryStatus == DmDeliveryStatus.blocked;
    final isNotSentToEveryone =
        isSent && deliveryStatus == DmDeliveryStatus.notSentToEveryone;
    final isNotSent = isSent && deliveryStatus == DmDeliveryStatus.notSent;
    final hasFailedRetraction =
        isSent && retractionStatus == DmRetractionStatus.failed;

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: effectiveIsFirstInGroup ? 8 : 2,
        bottom: effectiveIsLastInGroup ? 8 : 2,
      ),
      child: Align(
        alignment: isSent
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: Semantics(
          // Merged ahead of the bubble's own text, so the sender is read first.
          label: widget.isSenderNameResolving ? null : senderName,
          hint: isSent
              ? context.l10n.dmMessageBubbleSentHint
              : context.l10n.dmMessageBubbleReceivedHint,
          // The tap affordance is otherwise invisible to assistive tech, so
          // key the button semantics off it. Two different sheets hang off
          // this one callback: a failed retraction opens the retraction
          // sheet, whose action is Try again, while every other wired case
          // opens resend/delete. The hint has to say which.
          button: onTap != null,
          onTapHint: onTap == null
              ? null
              : retractionStatus == DmRetractionStatus.failed
              ? context.l10n.authTryAgain
              : context.l10n.dmMessageBubbleFailedTapHint,
          onLongPressHint: onLongPress != null
              ? context.l10n.dmMessageBubbleLongPressHint
              : null,
          child: GestureDetector(
            onTap: onTap,
            onLongPress: onLongPress,
            // Suppress double-tap-to-like on bubbles whose dominant content is
            // itself a tap target — the shared-video card and the quoted-video
            // reply both open the reel on tap. An ancestor onDoubleTap makes
            // its DoubleTapGestureRecognizer hold the gesture arena for
            // ~kDoubleTapTimeout after the first tap, so the inner onTap only
            // fires once that window elapses (~300 ms delay to tap-to-open).
            // A truncated bubble gives it up for the same reason: its Show
            // more / Show less links must open on the first tap, and so does
            // a voice message, whose play button must not wait either. Plain
            // text bubbles keep double-tap-to-like.
            onDoubleTap:
                hasMediaCard ||
                    hasVoiceMessage ||
                    hasQuotedVideo ||
                    hasExpansionControls
                ? null
                : onDoubleTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  // Deliberately NOT dimmed for a failed retraction.
                  // `Opacity` here composites the text and its own fill toward
                  // the page together, so the ratio between them collapses:
                  // the sent ink on its fill reads at full opacity and fails
                  // far below the bar at 0.55 over the light message list.
                  // Dimming that far fails the bar, so the state is carried by
                  // [_RetractionWarning] and its semantics instead of by
                  // contrast.
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    // Hangs from the sender's side, so a caption wider than a
                    // short received bubble does not push the bubble away
                    // from the start edge.
                    crossAxisAlignment: isSent
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      if (senderName != null && effectiveIsFirstInGroup)
                        _SenderName(
                          name: senderName,
                          isResolving: widget.isSenderNameResolving,
                          maxWidth: bubbleMaxWidth,
                        ),
                      Container(
                        // Video bubbles cap their max width at the thumbnail's
                        // own width (248) plus the symmetric 16 px padding so
                        // the bubble doesn't grow wider than the card when a
                        // personal message wraps below it. Text-only bubbles
                        // stay at the chat-typical 75 % of screen width.
                        constraints: BoxConstraints(maxWidth: bubbleMaxWidth),
                        // Both text and video bubbles use 16 px horizontal /
                        // 12 px vertical padding (Figma spacing/16 +
                        // spacing/12) so the thumbnail and text sit in the
                        // same frame rhythm.
                        // A sent media card leaves 16 below the card, as much
                        // as there is below the buttons of one still sending.
                        padding: hasSticker
                            ? EdgeInsets.zero
                            : EdgeInsets.fromLTRB(
                                16,
                                12,
                                16,
                                hasMediaCard && isSent ? 16 : 12,
                              ),
                        decoration: hasSticker
                            ? null
                            : BoxDecoration(
                                // A received media card sits on a neutral frame
                                // so the thumbnail reads as a media card rather
                                // than a bright accent pill, matching the Figma
                                // `part/video thumbnail` share bubble. Your own
                                // messages are all on the sent fill.
                                color: isSent
                                    ? VineTheme.primaryBubble
                                    : hasMediaCard
                                    ? context.vineColors.mediaCard
                                    : context.vineColors.surfaceContainer,
                                borderRadius: _borderRadiusFor(
                                  effectiveIsLastInGroup,
                                ),
                              ),
                        child: Column(
                          crossAxisAlignment: isSent
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            if (effectiveIsFirstInGroup)
                              Padding(
                                // Video messages need a bigger breath between
                                // the date header and the thumbnail; text
                                // messages keep the tighter 4 px rhythm.
                                padding: EdgeInsets.only(
                                  bottom: hasMediaCard ? 12 : 4,
                                ),
                                child: Text(
                                  timestamp,
                                  style: VineTheme.labelSmallFont(
                                    color: isOnSentFill
                                        ? _sentBubbleTimeInk
                                        : hasMediaCard || hasSticker
                                        ? context.vineColors.secondaryText
                                        : context.vineColors.onSurfaceMuted,
                                  ),
                                ),
                              ),
                            if (widget.draftAttachment case final attachment?)
                              attachment
                            else if (hasEncryptedVideo) ...[
                              // Tap opens the decrypt-and-play page; a failed
                              // own send keeps the outer resend affordance as
                              // the only tap target.
                              EncryptedVideoCard(
                                fileMetadata: fileMetadata!,
                                isSent: isSent,
                                framePath: widget.encryptedVideoFramePath,
                                hold: widget.encryptedVideoHold,
                                frameBlurhash:
                                    widget.encryptedVideoFrameBlurhash,
                                onTap: isFailedOwnSend
                                    ? null
                                    : onOpenEncryptedVideo,
                              ),
                            ] else if (hasVoiceMessage) ...[
                              // A failed own send keeps the outer resend
                              // affordance as the only tap target.
                              VoiceMessageCard(
                                playback:
                                    widget.voicePlayback ??
                                    const DmVoicePlaybackState(),
                                isOnSentFill: isOnSentFill,
                                onToggle: isFailedOwnSend
                                    ? null
                                    : widget.onToggleVoiceMessage,
                                onSeek: widget.onSeekVoiceMessage,
                              ),
                            ] else if (sticker != null)
                              Semantics(
                                image: true,
                                label: context.l10n.dmSticker,
                                child: ExcludeSemantics(
                                  // Your own sticker is where the one sent
                                  // from the field lands.
                                  child: isSent
                                      ? DmSendFlightTarget(
                                          flightKey: DmSendFlightKeys.sticker(
                                            sticker.name.fileName,
                                          ),
                                          child: DmStickerImage(
                                            sticker: sticker,
                                            size: _stickerSize,
                                          ),
                                        )
                                      : DmStickerImage(
                                          sticker: sticker,
                                          size: _stickerSize,
                                        ),
                                ),
                              )
                            else if (videoTarget != null) ...[
                              _VideoLinkPreview(
                                target: videoTarget,
                                isSent: isSent,
                                enableTap: !isFailedOwnSend,
                                dmReplyContext: dmReplyContext,
                              ),
                              // Optional personal note (text before the URL
                              // minus the quoted title) sits directly under
                              // the thumbnail, inside the same bubble pill.
                              if (personalMessage != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: _MessageText(
                                    message: personalMessage,
                                    isOnSentFill: isOnSentFill,
                                    dmReplyContext: dmReplyContext,
                                  ),
                                ),
                              if (textAfterUrl != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: _MessageText(
                                    message: textAfterUrl,
                                    isOnSentFill: isOnSentFill,
                                    dmReplyContext: dmReplyContext,
                                  ),
                                ),
                            ] else ...[
                              if (hasQuotedVideo)
                                Padding(
                                  padding: EdgeInsets.only(
                                    bottom: widget.isFileMessage
                                        ? 8
                                        : quotedReplyText.isEmpty
                                        ? 0
                                        : 6,
                                  ),
                                  child: _QuotedVideoPreview(
                                    quotedVideoRef: quotedVideoRef!,
                                    isSent: isSent,
                                    enableTap: !isFailedOwnSend,
                                    dmReplyContext: dmReplyContext,
                                  ),
                                ),
                              if (widget.isFileMessage)
                                FileMessageCard(
                                  isPhoto: fileMetadata?.isImage == true,
                                  isOnSentFill: isOnSentFill,
                                ),
                              if (quotedReplyText.isNotEmpty)
                                Padding(
                                  padding: EdgeInsets.only(
                                    top: widget.isFileMessage ? 8 : 0,
                                  ),
                                  child: _MessageText(
                                    message: quotedReplyText,
                                    isOnSentFill: isOnSentFill,
                                    dmReplyContext: dmReplyContext,
                                  ),
                                ),
                            ],
                            if (hasExpansionControls)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: _MessageExpansionControls(
                                  isOnSentFill: isOnSentFill,
                                  canShowMore:
                                      _displaySlice.hasMore &&
                                      _visibleCodeUnitLimit <
                                          dmMaxDisplayCodeUnits,
                                  canShowLess:
                                      _visibleCodeUnitLimit >
                                      dmInitialDisplayCodeUnits,
                                  reachedHardLimit:
                                      _displaySlice.hasMore &&
                                      _visibleCodeUnitLimit >=
                                          dmMaxDisplayCodeUnits,
                                  onShowMore: _showMore,
                                  onShowLess: _showLess,
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Sends are optimistic: pending / delivered / self-wrap
                      // states show nothing — the message just looks sent.
                      // Only a hard failure surfaces, as a "Not delivered"
                      // row under the bubble rather than inside it — red
                      // text on the sent bubble's fixed green fill measured
                      // 1.16:1, far under the 4.5:1 floor (the whole bubble
                      // stays tappable to resend or delete).
                      if (isFailedOwnSend)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: _DeliveryStatusLine(
                            label: context.l10n.dmStatusFailed,
                            maxWidth: bubbleMaxWidth,
                          ),
                        ),
                      // A terminal send retained on a closed thread: not
                      // retryable, so it gets its own explanation.
                      if (isBlockedOwnSend)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: _DeliveryStatusLine(
                            label: context.l10n.dmSendBlockedRetiredMessage,
                            maxWidth: bubbleMaxWidth,
                          ),
                        ),
                      // A group message some members never got, after the
                      // sender stopped trying to reach them. There is nothing
                      // to retry, so unlike the failed line it adds no tap.
                      if (isNotSentToEveryone)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: _DeliveryStatusLine(
                            label: context.l10n.dmStatusNotSentToEveryone,
                            maxWidth: bubbleMaxWidth,
                          ),
                        ),
                      // A 1:1 message to someone the sender then blocked or
                      // muted: it never reaches them, and there is nothing to
                      // retry (#8353).
                      if (isNotSent)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: _DeliveryStatusLine(
                            label: context.l10n.dmStatusNotSent,
                            maxWidth: bubbleMaxWidth,
                          ),
                        ),
                    ],
                  ),
                ),
                if (hasFailedRetraction)
                  const Padding(
                    padding: EdgeInsetsDirectional.only(start: 6, bottom: 8),
                    child: _RetractionWarning(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  BorderRadius _borderRadiusFor(bool lastInGroup) {
    if (!lastInGroup) {
      return BorderRadius.circular(16);
    }
    return BorderRadius.only(
      topLeft: const Radius.circular(16),
      topRight: const Radius.circular(16),
      bottomLeft: Radius.circular(isSent ? 16 : 4),
      bottomRight: Radius.circular(isSent ? 4 : 16),
    );
  }
}

/// The author's name above the bubble that opens a run in a group thread.
///
/// Excluded from semantics because [MessageBubble] puts the same name in the
/// bubble's own label, which covers every bubble of the run.
class _SenderName extends StatelessWidget {
  const _SenderName({
    required this.name,
    required this.isResolving,
    required this.maxWidth,
  });

  final String name;
  final bool isResolving;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 12, bottom: 4),
          child: IdentitySkeletonizer(
            isLoading: isResolving,
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: VineTheme.labelMediumFont(
                color: context.vineColors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageExpansionControls extends StatelessWidget {
  const _MessageExpansionControls({
    required this.isOnSentFill,
    required this.canShowMore,
    required this.canShowLess,
    required this.reachedHardLimit,
    required this.onShowMore,
    required this.onShowLess,
  });

  final bool isOnSentFill;
  final bool canShowMore;
  final bool canShowLess;
  final bool reachedHardLimit;
  final VoidCallback onShowMore;
  final VoidCallback onShowLess;

  @override
  Widget build(BuildContext context) {
    // The sent bubble keeps the fixed primaryBubble green, where the accent
    // green is all but invisible. Mirror [_MessageText]'s link
    // rule: the fixed ink on sent bubbles, the palette accent elsewhere.
    final actionStyle = VineTheme.bodySmallFont(
      color: isOnSentFill ? _sentBubbleInk : context.vineColors.accentPositive,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          children: [
            if (canShowMore)
              _MessageExpansionAction(
                label: context.l10n.profileShowMore,
                style: actionStyle,
                onTap: onShowMore,
              ),
            if (canShowLess)
              _MessageExpansionAction(
                label: context.l10n.profileShowLess,
                style: actionStyle,
                onTap: onShowLess,
              ),
          ],
        ),
        if (reachedHardLimit)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              context.l10n.dmMessageDisplayLimitReached,
              style: VineTheme.bodySmallFont(
                color: isOnSentFill
                    ? _sentBubbleInk
                    : context.vineColors.secondaryText,
              ),
            ),
          ),
      ],
    );
  }
}

class _MessageExpansionAction extends StatelessWidget {
  const _MessageExpansionAction({
    required this.label,
    required this.style,
    required this.onTap,
  });

  final String label;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          // 48 dp on both axes: the label alone is about 24 px tall, and a
          // two-character locale (ko, zh) draws it about 24 px wide.
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            child: Text(label, style: style),
          ),
        ),
      ),
    );
  }
}

/// Warning beside an own bubble whose retraction did not reach everyone.
class _RetractionWarning extends StatelessWidget {
  const _RetractionWarning();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.dmDeleteRefusedMessage,
      child: const DivineIcon(
        icon: DivineIconName.warningCircle,
        size: 18,
        color: VineTheme.error,
      ),
    );
  }
}

/// Renders message text with inline markdown (bold / italic / strike /
/// inline code / `[label](url)`) plus clickable URLs and Nostr
/// references.
///
/// Markdown parsing produces an AST; plain leaves are delegated to
/// [LinkifiedTextSpanBuilder] so URLs / @mentions / #hashtags / nostr
/// references inside, e.g., a `**bold**` run remain tappable.
class _MessageText extends ConsumerStatefulWidget {
  const _MessageText({
    required this.message,
    required this.isOnSentFill,
    this.dmReplyContext,
  });

  final String message;
  final bool isOnSentFill;
  final DmReplyContext? dmReplyContext;

  @override
  ConsumerState<_MessageText> createState() => _MessageTextState();
}

class _MessageTextState extends ConsumerState<_MessageText> {
  final _markdownParser = MemoizedInlineMarkdownParser();
  List<InlineSpan> _currentSpans = const [];

  @override
  Widget build(BuildContext context) {
    // Sent bubbles keep the fixed primaryBubble green in both appearance
    // modes, so their text takes the fixed ink; received bubbles and media
    // cards sit on themed fills and follow the palette.
    final defaultStyle = VineTheme.bodyMediumFont(
      color: widget.isOnSentFill
          ? _sentBubbleInk
          : context.vineColors.onSurface,
    );
    // The primary green reads cleanly on themed fills; on the sent
    // bubble it would sit green-on-green, so links there take the fixed ink.
    final linkColor = widget.isOnSentFill
        ? _sentBubbleInk
        : context.vineColors.link;
    final referenceStyle = defaultStyle.copyWith(
      color: linkColor,
      decoration: TextDecoration.underline,
      decorationColor: linkColor,
    );
    // The sent bubble keeps the fixed green, so a dark wash marks the chip
    // there; themed fills follow the palette and take an on-surface wash so
    // the code chip stays visible in both modes.
    final codeBackground = widget.isOnSentFill
        ? _sentFillWash
        : context.vineColors.onSurface.withValues(alpha: 0.10);
    final codeStyle = VineTheme.codeFont(color: defaultStyle.color);

    final ast = _markdownParser.parse(widget.message);
    // The heart budget spans the whole message: each markdown leaf below
    // builds its own linkifier, so a per-leaf cap would reset on every
    // emphasis boundary (`**x**<heart>` x N would paint N SVG widgets).
    var heartBudget = kDivineHeartMaxPainted;
    final builder = MarkdownTextSpanBuilder(
      defaultStyle: defaultStyle,
      codeStyle: codeStyle,
      codeBackgroundColor: codeBackground,
      linkStyle: referenceStyle,
      buildPlainSpans: (text, effectiveStyle) {
        final run = _buildLinkifiedPlain(
          text,
          effectiveStyle,
          referenceStyle,
          heartBudget,
        );
        heartBudget -= run.whereType<WidgetSpan>().length;
        return run;
      },
      onLinkTap: (rawUrl) => _openLink(context, rawUrl),
    );
    final spans = builder.build(ast);
    _replaceCurrentSpans(spans);

    if (spans.isEmpty) {
      return Text(widget.message, style: defaultStyle);
    }
    return Text.rich(TextSpan(children: spans));
  }

  /// Delegates plain markdown leaves to [LinkifiedTextSpanBuilder] so
  /// the linkifier's URL / @mention / #hashtag / nostr-ref pipeline
  /// runs inside markdown wrappers.
  ///
  /// [heartBudget] is the message-wide cap on painted brand hearts, shared
  /// across leaves by the caller.
  List<InlineSpan> _buildLinkifiedPlain(
    String text,
    TextStyle plainStyle,
    TextStyle linkStyle,
    int heartBudget,
  ) {
    if (text.isEmpty) return const [];
    // Apply the surrounding emphasis to linked / mentioned tokens too
    // so `**check @alice**` renders the mention in bold + reference
    // color.
    final emphasizedLink = linkStyle.copyWith(
      fontWeight: plainStyle.fontWeight,
      fontStyle: plainStyle.fontStyle,
      decoration:
          plainStyle.decoration == null ||
              plainStyle.decoration == TextDecoration.none
          ? linkStyle.decoration
          : TextDecoration.combine([
              linkStyle.decoration ?? TextDecoration.none,
              plainStyle.decoration!,
            ]),
    );
    return LinkifiedTextSpanBuilder(
      text: text,
      defaultStyle: plainStyle,
      linkStyle: emphasizedLink,
      mentionStyle: emphasizedLink,
      initialHeartBudget: heartBudget,
      videoLabel: Localizations.of<AppLocalizations>(
        context,
        AppLocalizations,
      )?.clickableTextViewVideoLink,
      profileLabelForHex: _profileDisplayText,
      onHashtagTap: _navigateToHashtag,
      onProfileTap: _navigateToProfile,
      onVideoTap: _navigateToVideo,
      onMentionTap: _navigateToSearch,
      onUrlTap: (rawUrl) => _openLink(context, rawUrl),
    ).build();
  }

  String _profileDisplayText(String hexPubkey) {
    return LinkifiedTextSupport.profileDisplayText(ref, hexPubkey);
  }

  void _navigateToHashtag(String hashtag) {
    openHashtagFeed(
      context,
      hashtag,
      logName: 'MessageBubble',
      description: 'open hashtag from DM',
    );
  }

  void _navigateToProfile(String hexPubkey) {
    context.pushOtherProfile(hexPubkey);
  }

  void _navigateToVideo(String routeReference) {
    final dmReplyContext = widget.dmReplyContext;
    runDetached(
      VideoDetailRouteData(
        id: routeReference,
        $extra: VideoDetailRouteExtra(
          dmReplyContext: dmReplyContext,
          fromMessage: true,
        ),
      ).push<void>(context),
      'open video from DM',
      logName: 'MessageBubble',
      category: LogCategory.ui,
    );
  }

  void _navigateToSearch(String username) {
    runDetached(
      SearchQueryRouteData(query: username).push<void>(context),
      'open search from DM mention',
      logName: 'MessageBubble',
      category: LogCategory.ui,
    );
  }

  void _replaceCurrentSpans(List<InlineSpan> spans) {
    final previousSpans = _currentSpans;
    _currentSpans = spans;
    LinkifiedTextSupport.disposeSpans(previousSpans);
  }

  @override
  void dispose() {
    LinkifiedTextSupport.disposeSpans(_currentSpans);
    super.dispose();
  }

  Future<void> _openLink(BuildContext context, String link) =>
      openExternalLink(context, link);
}

/// Inline video preview card for `divine.video/video/{stableId}` links.
///
/// Creates a [VideoLinkPreviewCubit] via [BlocProvider] to resolve the video;
/// [_VideoLinkPreviewBody] renders its state and opens the clip.
class _VideoLinkPreview extends ConsumerWidget {
  const _VideoLinkPreview({
    required this.target,
    required this.isSent,
    required this.enableTap,
    this.dmReplyContext,
  });

  final DmVideoTarget target;
  final bool isSent;

  /// Whether the resolved [_VideoCard] opens the reel on tap. False on a
  /// failed own send so the outer bubble's resend affordance owns the tap.
  final bool enableTap;
  final DmReplyContext? dmReplyContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Re-key on the dependencies' identity: videosRepositoryProvider yields a
    // fresh instance when filter/aspect/host preferences change, and a bare
    // ref.read inside create: would keep the stale one for the cubit's life.
    // The blocklist and deletion versions rebuild the card so a newly hidden
    // or deleted video updates in place.
    ref.watch(blocklistVersionProvider);
    ref.watch(videoDeletionVersionProvider);
    final authService = ref.watch(authServiceProvider);
    final videosRepository = ref.watch(videosRepositoryProvider);
    return BlocProvider(
      key: ValueKey((videosRepository, authService, target)),
      create: (_) => VideoLinkPreviewCubit(
        target: target,
        videosRepository: videosRepository,
        isHidden: (video) =>
            videosRepository.isBlockedOrSourceHidden(video) ||
            videosRepository.isVideoKnownDeleted(video),
        currentAccount: () => authService.currentPublicKeyHex,
      ),
      child: _VideoLinkPreviewBody(
        enableTap: enableTap,
        dmReplyContext: dmReplyContext,
      ),
    );
  }
}

class _VideoLinkPreviewBody extends StatefulWidget {
  const _VideoLinkPreviewBody({required this.enableTap, this.dmReplyContext});

  final bool enableTap;
  final DmReplyContext? dmReplyContext;

  @override
  State<_VideoLinkPreviewBody> createState() => _VideoLinkPreviewBodyState();
}

class _VideoLinkPreviewBodyState extends State<_VideoLinkPreviewBody> {
  // Held for the whole push, so a second tap during the lookup or the route
  // transition cannot open the clip twice.
  bool _opening = false;

  Future<void> _open() async {
    if (_opening) return;
    _opening = true;
    try {
      final route = ModalRoute.of(context);
      final video = await context.read<VideoLinkPreviewCubit>().videoToOpen();
      if (video == null || !mounted || route?.isCurrent != true) return;
      await VideoDetailRouteData(
        id: video.id,
        $extra: VideoDetailRouteExtra(
          initialVideo: video,
          fromMessage: true,
          dmReplyContext: widget.dmReplyContext,
        ),
      ).push<void>(context);
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final onTap = widget.enableTap ? _open : null;
    return BlocBuilder<VideoLinkPreviewCubit, VideoLinkPreviewState>(
      builder: (context, state) => switch (state) {
        VideoLinkPreviewLoading() => _VideoLinkLoadingCard(onTap: onTap),
        VideoLinkPreviewNotFound() => const _VideoUnavailableCard(),
        VideoLinkPreviewResolved(:final video)
            when context.read<VideoLinkPreviewCubit>().hides(video) =>
          const _VideoUnavailableCard(),
        VideoLinkPreviewResolved(:final video) => _VideoCard(
          video: video,
          onTap: onTap,
        ),
      },
    );
  }
}

/// The card a shared video shows while it resolves. It already offers Play,
/// which waits for the lookup, when [onTap] is set.
class _VideoLinkLoadingCard extends StatelessWidget {
  const _VideoLinkLoadingCard({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enableTap = onTap != null;
    return Semantics(
      label: enableTap ? context.l10n.videoPlayerPlayVideo : null,
      button: enableTap,
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_videoCardRadius),
          child: Container(
            width: _videoCardWidth,
            height: _videoCardHeight,
            color: context.vineColors.card,
            alignment: Alignment.center,
            child: enableTap ? const _VideoPlayBadge() : null,
          ),
        ),
      ),
    );
  }
}

/// Thumbnail width of the compact quoted-reply preview.
const double _quotedThumbWidth = 40;

/// Thumbnail height of the compact quoted-reply preview.
const double _quotedThumbHeight = 56;

/// Corner radius of the compact quoted-reply thumbnail.
const double _quotedThumbRadius = 6;

/// Fixed overall width of the compact quoted-reply preview. Pinning it keeps
/// the bubble from reflowing when the cited video resolves out of its loading
/// skeleton — the loading, resolved, and unavailable states all render at this
/// width, so there is no horizontal jump as the reel loads.
const double _quotedPreviewWidth = 200;

/// Diameter of the compact quoted-thumbnail play badge. Smaller than the shared
/// [VideoThumbnailWidget] default so it reads as a neat chip with margin on the
/// 40-wide thumb.
const double _quotedPlayBadgeSize = 22;

/// Play-glyph diameter inside the badge, inset from the badge edge so the
/// triangle keeps visible padding within the chip.
const double _quotedPlayGlyphSize = 11;

/// Diameter of the Play badge centred on a full shared-video card.
const double _cardPlayBadgeSize = 48;

/// Play-glyph diameter inside the full card's badge.
const double _cardPlayGlyphSize = 24;

/// Compact WhatsApp-style quoted preview of the video a reply references.
///
/// Reuses the [VideoLinkPreviewCubit] resolve harness so it can render even
/// when the cited video was never seen locally, and swaps
/// the full [_VideoCard] for a small thumbnail + label strip rendered above the
/// reply text.
class _QuotedVideoPreview extends ConsumerWidget {
  const _QuotedVideoPreview({
    required this.quotedVideoRef,
    required this.isSent,
    required this.enableTap,
    this.dmReplyContext,
  });

  final DmSharedVideoRef quotedVideoRef;
  final bool isSent;

  /// Whether the resolved [_QuotedVideoCard] opens the cited reel on tap.
  /// False on a failed own send so the outer bubble's resend tap wins.
  final bool enableTap;
  final DmReplyContext? dmReplyContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = resolveDmVideoTarget(
      content: '',
      sharedVideoRef: quotedVideoRef,
    );
    if (target == null) return const SizedBox.shrink();
    ref.watch(blocklistVersionProvider);
    ref.watch(videoDeletionVersionProvider);
    final videosRepository = ref.watch(videosRepositoryProvider);
    return BlocProvider(
      key: ValueKey((videosRepository, target)),
      create: (_) => VideoLinkPreviewCubit(
        target: target,
        videosRepository: videosRepository,
        isHidden: (video) =>
            videosRepository.isBlockedOrSourceHidden(video) ||
            videosRepository.isVideoKnownDeleted(video),
      ),
      child: BlocBuilder<VideoLinkPreviewCubit, VideoLinkPreviewState>(
        builder: (context, state) => switch (state) {
          VideoLinkPreviewLoading() => _QuotedVideoLoading(isSent: isSent),
          VideoLinkPreviewNotFound() => _QuotedVideoUnavailable(isSent: isSent),
          VideoLinkPreviewResolved(:final video)
              when context.read<VideoLinkPreviewCubit>().hides(video) =>
            _QuotedVideoUnavailable(isSent: isSent),
          VideoLinkPreviewResolved(:final video) => _QuotedVideoCard(
            video: video,
            isSent: isSent,
            enableTap: enableTap,
            dmReplyContext: dmReplyContext,
          ),
        },
      ),
    );
  }
}

/// Accent-bar framed container that gives the quoted preview its WhatsApp-style
/// "reply" affordance, readable on both sent and received bubble colors.
class _QuotedVideoFrame extends StatelessWidget {
  const _QuotedVideoFrame({
    required this.isSent,
    required this.child,
    this.onTap,
    this.semanticLabel,
  });

  final bool isSent;
  final Widget child;
  final VoidCallback? onTap;

  /// Screen-reader label for the tappable affordance. Only used when [onTap]
  /// is non-null (the resolved, openable card).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final accent = isSent ? _sentBubbleInk : context.vineColors.accentPositive;
    final frame = SizedBox(
      width: _quotedPreviewWidth,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isSent
              ? _sentFillWash
              : context.vineColors.onSurface.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(8),
          border: Border(left: BorderSide(color: accent, width: 3)),
        ),
        child: Padding(padding: const EdgeInsets.all(6), child: child),
      ),
    );
    if (onTap == null) return frame;
    // Co-locate the button semantics with the tap target so every tappable
    // frame is announced as a button — callers can't forget to wrap it.
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(onTap: onTap, child: frame),
    );
  }
}

/// Loading skeleton for the compact quoted preview. Mirrors the resolved
/// card's thumbnail + two-line label layout so the fixed-width frame reads as
/// content rather than an empty box while the cited reel resolves.
class _QuotedVideoLoading extends StatelessWidget {
  const _QuotedVideoLoading({required this.isSent});

  final bool isSent;

  @override
  Widget build(BuildContext context) {
    return _QuotedVideoFrame(
      isSent: isSent,
      child: Row(
        spacing: 8,
        children: [
          const _QuotedThumbPlaceholder(),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _QuotedSkeletonBar(widthFactor: 0.85, isSent: isSent),
                const SizedBox(height: 6),
                _QuotedSkeletonBar(widthFactor: 0.5, isSent: isSent),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Loading placeholder sized to the compact thumbnail.
class _QuotedThumbPlaceholder extends StatelessWidget {
  const _QuotedThumbPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _quotedThumbWidth,
      height: _quotedThumbHeight,
      decoration: BoxDecoration(
        color: context.vineColors.card,
        borderRadius: BorderRadius.circular(_quotedThumbRadius),
      ),
    );
  }
}

/// A single rounded skeleton bar for the quoted-preview loading state.
///
/// Sent bubbles keep the fixed green, so a translucent white fill reads
/// there; received bubbles follow the palette and take an on-surface wash.
class _QuotedSkeletonBar extends StatelessWidget {
  const _QuotedSkeletonBar({required this.widthFactor, required this.isSent});

  final double widthFactor;
  final bool isSent;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: isSent
              ? VineTheme.whiteText.withValues(alpha: 0.12)
              : context.vineColors.onSurface.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}

/// Resolved compact quoted preview: thumbnail + title/author, tappable to open
/// the referenced video.
class _QuotedVideoCard extends ConsumerWidget {
  const _QuotedVideoCard({
    required this.video,
    required this.isSent,
    required this.enableTap,
    this.dmReplyContext,
  });

  final VideoEvent video;
  final bool isSent;

  /// When false (a failed own send) the frame is rendered with no tap
  /// recognizer and no button semantics, so the outer bubble's resend tap
  /// wins and assistive tech stops announcing a dead "open video" action.
  final bool enableTap;
  final DmReplyContext? dmReplyContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = video.title;
    final hasTitle = title != null && title.isNotEmpty;
    final profileAsync = ref.watch(userProfileReactiveProvider(video.pubkey));
    final authorName = switch (profileAsync) {
      AsyncData(:final value) when value != null => value.bestDisplayName,
      AsyncData() ||
      AsyncError() => UserProfile.defaultDisplayNameFor(video.pubkey),
      AsyncLoading() => null,
    };
    final primaryColor = isSent ? _sentBubbleInk : context.vineColors.onSurface;
    final secondaryColor = isSent
        ? _sentBubbleInk
        : context.vineColors.secondaryText;
    final primaryLabel = hasTitle ? title : (authorName ?? '');
    final showSecondary =
        hasTitle && authorName != null && authorName.isNotEmpty;

    return _QuotedVideoFrame(
      isSent: isSent,
      semanticLabel: enableTap
          ? context.l10n.dmMessageBubbleVideoReplyHint
          : null,
      onTap: enableTap
          ? () => VideoDetailRouteData(
              id: video.id,
              $extra: VideoDetailRouteExtra(
                initialVideo: video,
                fromMessage: true,
                dmReplyContext: dmReplyContext,
              ),
            ).push<void>(context)
          : null,
      child: Row(
        spacing: 8,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(_quotedThumbRadius),
            // VideoThumbnailWidget renders an AspectRatio internally, so it
            // must be externally bounded (like the full _VideoCard's SizedBox)
            // — its own width/height params only size the inner image. The
            // compact play badge is overlaid here (rather than via
            // showPlayIcon) so it stays visible on dark thumbnails.
            child: SizedBox(
              width: _quotedThumbWidth,
              height: _quotedThumbHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  VideoThumbnailWidget(video: video),
                  const Center(child: _VideoPlayBadge(compact: true)),
                ],
              ),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  primaryLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: VineTheme.labelSmallFont(color: primaryColor),
                ),
                if (showSecondary)
                  Text(
                    authorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VineTheme.bodySmallFont(color: secondaryColor),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact play badge centered on the quoted-reply thumbnail. The translucent
/// dark disc reads on light thumbnails; the hairline light ring keeps the chip
/// visible on dark thumbnails, where a translucent-black disc would otherwise
/// vanish into the content.
class _VideoPlayBadge extends StatelessWidget {
  const _VideoPlayBadge({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? _quotedPlayBadgeSize : _cardPlayBadgeSize,
      height: compact ? _quotedPlayBadgeSize : _cardPlayBadgeSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: VineTheme.backgroundColor.withValues(alpha: 0.6),
        shape: BoxShape.circle,
        border: Border.all(
          color: VineTheme.whiteText.withValues(alpha: 0.9),
          width: 1.5,
        ),
      ),
      child: ExcludeSemantics(
        child: DivineIcon(
          icon: DivineIconName.play,
          color: VineTheme.primaryText,
          size: compact ? _quotedPlayGlyphSize : _cardPlayGlyphSize,
        ),
      ),
    );
  }
}

/// Compact non-tappable chip shown when the referenced video can't be resolved.
class _QuotedVideoUnavailable extends StatelessWidget {
  const _QuotedVideoUnavailable({required this.isSent});

  final bool isSent;

  @override
  Widget build(BuildContext context) {
    final color = isSent ? _sentBubbleInk : context.vineColors.secondaryText;
    return _QuotedVideoFrame(
      isSent: isSent,
      child: Row(
        spacing: 8,
        children: [
          DivineIcon(
            icon: DivineIconName.warningCircle,
            color: color,
            size: 16,
          ),
          Expanded(
            child: Text(
              context.l10n.notificationsVideoUnavailable,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: VineTheme.bodySmallFont(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Non-tappable placeholder shown when a shared video can't be resolved
/// (deleted, blocked, or unreachable). Deliberately has no tap target so a
/// dead reel can never open the player or a reply bar.
class _VideoUnavailableCard extends StatelessWidget {
  const _VideoUnavailableCard();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(_videoCardRadius),
      child: Container(
        width: _videoCardWidth,
        height: _videoCardHeight,
        color: context.vineColors.card,
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DivineIcon(
              icon: DivineIconName.warningCircle,
              color: context.vineColors.onSurfaceMuted,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.notificationsVideoUnavailable,
              style: VineTheme.bodyMediumFont(
                color: context.vineColors.onSurfaceMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tappable 248×350 card showing a video thumbnail with the title and loop
/// count rendered inside a gradient overlay footer. Mirrors the
/// `part/video thumbnail` Figma component used elsewhere in the app.
class _VideoCard extends ConsumerWidget {
  const _VideoCard({
    required this.video,
    required this.onTap,
  });

  final VideoEvent video;

  /// When false (a failed own send) the card registers no tap recognizer and
  /// no button semantics, so the outer bubble's resend/delete tap wins the
  /// gesture arena and assistive tech stops announcing a dead "open video"
  /// action.
  final VoidCallback? onTap;
  bool get enableTap => onTap != null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = video.title;
    final loops = video.totalLoops;
    final hasTitle = title != null && title.isNotEmpty;
    // Keep loop context on a video someone chose to share in a DM. The
    // browsing preference applies to feed and metadata surfaces; hiding the
    // count in a direct share would strip context from the conversation.
    final hasLoops = loops > 0;
    final profileAsync = ref.watch(userProfileReactiveProvider(video.pubkey));
    final authorName = switch (profileAsync) {
      AsyncData(:final value) when value != null => value.bestDisplayName,
      AsyncData() ||
      AsyncError() => UserProfile.defaultDisplayNameFor(video.pubkey),
      AsyncLoading() => null,
    };
    final hasAuthor = authorName != null && authorName.isNotEmpty;
    return Semantics(
      button: enableTap,
      label: enableTap ? context.l10n.videoPlayerPlayVideo : null,
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_videoCardRadius),
          child: SizedBox(
            width: _videoCardWidth,
            height: _videoCardHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Unlabeled, so it would only turn the button into an image
                // for assistive tech (#9621).
                ExcludeSemantics(child: VideoThumbnailWidget(video: video)),
                if (enableTap) const Center(child: _VideoPlayBadge()),
                if (hasAuthor || hasTitle || hasLoops)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: DecoratedBox(
                      // Soft bottom-of-thumbnail fade matching the home
                      // feed video overlay: transparent → 50 %
                      // VineTheme.backgroundColor. Top padding is
                      // intentionally large so the gradient has room to
                      // ease in over the thumbnail before reaching the
                      // text — without it the fade would only span the
                      // single line of label height and look abrupt.
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            VineTheme.backgroundColor.withValues(alpha: 0),
                            VineTheme.backgroundColor.withValues(alpha: 0.5),
                          ],
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 48, 12, 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (hasAuthor)
                              Text(
                                authorName,
                                // Mirrors the Explore > New grid creator
                                // style: titleTinyFont (Bricolage Grotesque
                                // 12 px / w800) with a subtle legibility
                                // shadow, no underline.
                                style:
                                    VineTheme.titleTinyFont(
                                      color: VineTheme.whiteText,
                                    ).copyWith(
                                      decoration: TextDecoration.none,
                                      shadows: const [
                                        Shadow(
                                          offset: Offset(0, 1),
                                          blurRadius: 2,
                                          color: VineTheme.scrim15,
                                        ),
                                      ],
                                    ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            if (hasTitle) ...[
                              if (hasAuthor) const SizedBox(height: 4),
                              Text(
                                title,
                                style: VineTheme.labelMediumFont(
                                  color: VineTheme.whiteText,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            if (hasLoops) ...[
                              if (hasAuthor || hasTitle)
                                const SizedBox(height: 4),
                              Text(
                                context.l10n.videoFeedLoopCountLine(
                                  StringUtils.formatCompactNumber(loops),
                                  loops,
                                ),
                                style: VineTheme.bodySmallFont(
                                  color: VineTheme.whiteText,
                                ),
                              ),
                            ],
                          ],
                        ),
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

/// The status line under an own send that hard-failed, was terminally
/// blocked, or was stopped before it reached every member.
///
/// Sits under the bubble rather than inside it: red text on the sent
/// bubble's fixed green fill measured 1.16:1, far under the 4.5:1 floor.
///
/// Sends are optimistic, so ordinary pending, delivered, and self-wrap-failed
/// states render as a plain sent message and never reach this widget. A
/// failed bubble stays tappable to resend or delete; a blocked one carries
/// the longer retired-thread explanation instead; a stopped one has nothing
/// left to retry and is not tappable.
class _DeliveryStatusLine extends StatelessWidget {
  const _DeliveryStatusLine({required this.label, required this.maxWidth});

  final String label;

  /// Caps this status line to the same width as the bubble above it (see
  /// [_MessageBubbleState.build]'s `bubbleMaxWidth`), so a long or
  /// translated caption wraps within the bubble's own width instead of
  /// spanning the whole message row.
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final color = context.vineColors.onErrorContainer;
    // No `Semantics(label:)` wrapper here: the `Text` below already
    // contributes this label to the merged bubble semantics on its own, so
    // wrapping it too announced the caption twice.
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        // The icon sits beside the first line, not centered on the whole
        // wrapped caption block.
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          // Decorative: the text carries the meaning, so the icon's own
          // image semantics must not reach the bubble's merged node.
          ExcludeSemantics(
            child: DivineIcon(
              icon: DivineIconName.warningCircle,
              size: 14,
              color: color,
            ),
          ),
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.end,
              // Shrink to the longest line, so a wrapped caption's first line
              // stays beside the icon instead of right-aligning away from it.
              textWidthBasis: TextWidthBasis.longestLine,
              style: VineTheme.labelSmallFont(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
