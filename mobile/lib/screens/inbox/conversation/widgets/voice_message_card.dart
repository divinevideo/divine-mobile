// ABOUTME: Body of a voice message's bubble: play or pause, a bar that shows
// ABOUTME: and moves the position, and a caption or why it cannot be played.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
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

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    // A sent bubble keeps its fixed green in both appearance modes, so what
    // is drawn on it takes the fixed ink; a received one follows the palette.
    final ink = isOnSentFill ? VineTheme.onPrimary : colors.onSurface;
    final mutedInk = isOnSentFill ? VineTheme.onPrimary : colors.onSurfaceMuted;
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _PositionBar(
                  playback: playback,
                  ink: ink,
                  isOnSentFill: isOnSentFill,
                  onSeek: onSeek,
                ),
                _Caption(playback: playback, color: mutedInk),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A position or a length as minutes and seconds, such as `0:07`.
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

/// The bar that shows the position and, once the audio is loaded, moves it.
class _PositionBar extends StatelessWidget {
  const _PositionBar({
    required this.playback,
    required this.ink,
    required this.isOnSentFill,
    required this.onSeek,
  });

  final DmVoicePlaybackState playback;
  final Color ink;
  final bool isOnSentFill;
  final ValueChanged<Duration>? onSeek;

  static const double _trackHeight = 4;

  /// Tall enough to drag and to tap, whatever the track's own height.
  static const double _height = 32;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final restColor = ink.withValues(alpha: 0.3);
    final length = playback.duration;
    final seek = onSeek;
    if (!playback.isLoaded || length == null || seek == null) {
      // Nothing to move yet: a flat bar, with nothing for a screen reader.
      return ExcludeSemantics(
        child: SizedBox(
          height: _height,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: restColor,
                borderRadius: BorderRadius.circular(_trackHeight / 2),
              ),
              child: const SizedBox(height: _trackHeight, width: .infinity),
            ),
          ),
        ),
      );
    }
    Duration at(double share) => length * share;
    return SizedBox(
      height: _height,
      child: DivineSlider(
        value: playback.progress,
        trackHeight: _trackHeight,
        thumbHeight: 16,
        activeColor: isOnSentFill ? ink : VineTheme.primary,
        inactiveColor: restColor,
        thumbColor: ink,
        semanticLabel: l10n.inboxVoiceMessagePosition,
        semanticValue: (share) => l10n.inboxVoiceMessagePositionValue(
          _clock(at(share)),
          _clock(length),
        ),
        onChanged: (share) => seek(at(share)),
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
    return Text(switch (playback.status) {
      DmVoicePlaybackStatus.failed => l10n.inboxVoiceMessageFailed,
      DmVoicePlaybackStatus.gone => l10n.inboxVoiceMessageGone,
      DmVoicePlaybackStatus.unplayable => l10n.inboxVoiceMessageUnplayable,
      _ => length == null ? l10n.inboxVoiceMessageLabel : _clock(length),
    }, style: style);
  }
}
