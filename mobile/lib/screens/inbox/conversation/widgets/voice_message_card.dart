// ABOUTME: Body of a voice message's bubble: play or pause, a bar that shows
// ABOUTME: and moves the position, and a caption or why it cannot be played.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show SliderInteraction;
import 'package:openvine/blocs/dm/voice_playback/dm_voice_playback_cubit.dart';
import 'package:openvine/l10n/l10n.dart';

/// What a voice message shows in place of its message text, which on the
/// wire is the address of its encrypted file.
///
/// It draws only from [playback]: nothing here downloads or decodes audio,
/// and a message nobody played shows a flat bar.
class VoiceMessageCard extends StatelessWidget {
  /// Creates a [VoiceMessageCard].
  const VoiceMessageCard({
    required this.playback,
    required this.isOnSentFill,
    this.onToggle,
    this.onSeek,
    super.key,
  });

  /// Playback of this message: an idle state unless it is the one loaded.
  final DmVoicePlaybackState playback;

  /// Whether the card sits on a sent bubble's fixed fill, whose ink is fixed
  /// too, rather than on a themed one.
  final bool isOnSentFill;

  /// Plays, pauses or resumes the message; null when it cannot be played.
  final VoidCallback? onToggle;

  /// Moves playback to a position in the message.
  final ValueChanged<Duration>? onSeek;

  /// Width of the card: room for the button, a bar worth dragging and the
  /// caption, within a text bubble's cap on the narrowest phones.
  static const double width = 232;

  /// Height the bar is given above the caption.
  static const double _barHeight = 32;

  /// Height of the box the seek bar takes touches in. It is centred on the
  /// bar, so it reaches down over the caption: the part of it inside the
  /// card is 48 high, while the bar stays where it is drawn.
  static const double _seekReach = 64;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    // A sent bubble keeps its fixed green in both appearance modes, so what
    // is drawn on it takes the fixed ink; a received one follows the palette.
    final ink = isOnSentFill ? VineTheme.onPrimary : colors.onSurface;
    final mutedInk = isOnSentFill ? VineTheme.onPrimary : colors.onSurfaceMuted;
    final length = playback.duration;
    final seek = onSeek;
    final canSeek = playback.isLoaded && length != null && seek != null;
    return SizedBox(
      width: width,
      child: Row(
        spacing: 8,
        children: [
          _Control(
            status: playback.status,
            isOnSentFill: isOnSentFill,
            onToggle: onToggle,
          ),
          Expanded(
            child: Stack(
              // The seek bar reaches past the top of this, and its thumb
              // past both ends of the bar: neither is cut off.
              clipBehavior: Clip.none,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: _barHeight,
                      // The seek bar is drawn over this space once there is
                      // audio to move through.
                      child: canSeek ? null : _RestingBar(ink: ink),
                    ),
                    _Caption(playback: playback, color: mutedInk),
                  ],
                ),
                if (canSeek) ...[
                  Positioned(
                    left: 0,
                    right: 0,
                    top: (_barHeight - _seekReach) / 2,
                    height: _seekReach,
                    child: _SeekBar(
                      progress: playback.progress,
                      length: length,
                      ink: ink,
                      isOnSentFill: isOnSentFill,
                      onSeek: seek,
                    ),
                  ),
                  // After the bar, so that a tap is this one's to take.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: (_barHeight - _seekReach) / 2,
                    height: _seekReach,
                    child: _TapToSeek(length: length, onSeek: seek),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A position or a length as minutes and seconds, such as `0:07`.
///
/// Minutes are not wrapped at an hour, as `TimeFormatter.formatMinutesSeconds`
/// wraps them: a voice message can run longer than one.
String _clock(Duration time) {
  final seconds = (time.inSeconds % 60).toString().padLeft(2, '0');
  return '${time.inMinutes}:$seconds';
}

/// The play or pause button, or a spinner while the message loads.
class _Control extends StatelessWidget {
  const _Control({
    required this.status,
    required this.isOnSentFill,
    required this.onToggle,
  });

  final DmVoicePlaybackStatus status;
  final bool isOnSentFill;
  final VoidCallback? onToggle;

  static const double _size = 48;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (status == DmVoicePlaybackStatus.loading) {
      return SizedBox.square(
        dimension: _size,
        child: Center(
          child: SizedBox.square(
            dimension: 24,
            child: DivineCircularProgressIndicator(
              strokeWidth: 2.5,
              color: isOnSentFill
                  ? VineTheme.onPrimary
                  : context.vineColors.onSurface,
              semanticsLabel: l10n.inboxVoiceMessageLoading,
            ),
          ),
        ),
      );
    }
    final isPlaying = status == DmVoicePlaybackStatus.playing;
    final cannotPlay =
        status == DmVoicePlaybackStatus.gone ||
        status == DmVoicePlaybackStatus.unplayable;
    return DivineIconButton(
      icon: isPlaying ? DivineIconName.pauseFill : DivineIconName.playFill,
      // The primary button is the sent bubble's own green, so there it is
      // drawn in the bubble's ink instead.
      backgroundColor: isOnSentFill ? VineTheme.onPrimary : null,
      foregroundColor: isOnSentFill ? VineTheme.primaryAccessible : null,
      showShadow: false,
      semanticLabel: isPlaying
          ? l10n.inboxVoiceMessagePause
          : l10n.inboxVoiceMessagePlay,
      onPressed: cannotPlay ? null : onToggle,
    );
  }
}

/// How faint the part of the bar not yet played is, against its ink.
const double _restAlpha = 0.3;

const double _trackHeight = 4;

/// The bar of a message with no audio loaded: flat, with nothing to move
/// and nothing for a screen reader.
class _RestingBar extends StatelessWidget {
  const _RestingBar({required this.ink});

  final Color ink;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ink.withValues(alpha: _restAlpha),
            borderRadius: BorderRadius.circular(_trackHeight / 2),
          ),
          child: const SizedBox(height: _trackHeight, width: .infinity),
        ),
      ),
    );
  }
}

/// The bar of the loaded message: shows how far playback is, and moves it
/// as a finger slides along it or a screen reader asks.
///
/// A touch alone moves nothing. The bar sits in a bubble that takes a long
/// press and in a list that scrolls, and a slider that moved playback to
/// wherever a finger came down would do so before either was known to be
/// what the finger began. A tap is [_TapToSeek]'s.
class _SeekBar extends StatelessWidget {
  const _SeekBar({
    required this.progress,
    required this.length,
    required this.ink,
    required this.isOnSentFill,
    required this.onSeek,
  });

  final double progress;
  final Duration length;
  final Color ink;
  final bool isOnSentFill;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Duration at(double share) => length * share;
    return DivineSlider(
      value: progress,
      trackHeight: _trackHeight,
      thumbHeight: 16,
      activeColor: isOnSentFill ? ink : VineTheme.primary,
      inactiveColor: ink.withValues(alpha: _restAlpha),
      thumbColor: ink,
      semanticLabel: l10n.inboxVoiceMessagePosition,
      semanticValue: (share) => l10n.inboxVoiceMessagePositionValue(
        _clock(at(share)),
        _clock(length),
      ),
      allowedInteraction: SliderInteraction.slideOnly,
      onChanged: (share) => onSeek(at(share)),
    );
  }
}

/// Moves playback to where a tap on the bar's strip was lifted.
///
/// It takes nothing else: a long press stays the bubble's, a scroll the
/// list's and a slide the bar's. A screen reader moves the position through
/// the bar itself, so this is kept out of what it reads.
class _TapToSeek extends StatelessWidget {
  const _TapToSeek({required this.length, required this.onSeek});

  final Duration length;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) {
    final leftToRight = Directionality.of(context) == TextDirection.ltr;
    return LayoutBuilder(
      builder: (context, constraints) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        excludeFromSemantics: true,
        onTapUp: (details) {
          final along = (details.localPosition.dx / constraints.maxWidth).clamp(
            0.0,
            1.0,
          );
          onSeek(length * (leftToRight ? along : 1 - along));
        },
      ),
    );
  }
}

/// The line under the bar: how far playback is, the message's caption, or
/// why it cannot be played.
class _Caption extends StatelessWidget {
  const _Caption({required this.playback, required this.color});

  final DmVoicePlaybackState playback;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final length = playback.duration;
    final style = VineTheme.bodySmallFont(color: color);
    if (playback.isLoaded) {
      final played = _clock(playback.position);
      // The bar already tells a screen reader the same, in words.
      return ExcludeSemantics(
        child: Text(
          length == null ? played : '$played / ${_clock(length)}',
          style: style,
        ),
      );
    }
    final problem = switch (playback.status) {
      DmVoicePlaybackStatus.failed => l10n.inboxVoiceMessageFailed,
      DmVoicePlaybackStatus.gone => l10n.inboxVoiceMessageGone,
      DmVoicePlaybackStatus.unplayable => l10n.inboxVoiceMessageUnplayable,
      _ => null,
    };
    if (problem != null) {
      // Said aloud as it appears: nothing else tells a screen reader that
      // the tap played nothing.
      return Semantics(
        liveRegion: true,
        child: Text(problem, style: style),
      );
    }
    return Text(
      length == null ? l10n.inboxVoiceMessageLabel : _clock(length),
      style: style,
    );
  }
}
