// ABOUTME: Transient 1-line mode description shown above the recorder mode
// ABOUTME: wheel when switching camera modes, auto-fading after a few seconds.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/config/screenshot_mode.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';

/// Brief 1-line hint describing the newly selected [VideoRecorderMode].
///
/// Stays hidden on initial mount so the camera opens clean, fades in whenever
/// the user switches modes on the wheel, and auto-dismisses after
/// [displayDuration] (or immediately while [isHidden] is true).
class VideoRecorderModeHint extends StatefulWidget {
  const VideoRecorderModeHint({
    required this.selectedMode,
    required this.isHidden,
    this.displayDuration = const Duration(milliseconds: 3500),
    super.key,
  });

  final VideoRecorderMode selectedMode;
  final bool isHidden;
  final Duration displayDuration;

  @override
  State<VideoRecorderModeHint> createState() => _VideoRecorderModeHintState();
}

class _VideoRecorderModeHintState extends State<VideoRecorderModeHint> {
  static const _fadeDuration = Duration(milliseconds: 200);

  Timer? _hideTimer;
  bool _visible = false;

  @override
  void didUpdateWidget(VideoRecorderModeHint oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isHidden) {
      _cancelAndHide();
      return;
    }
    if (oldWidget.selectedMode != widget.selectedMode &&
        !ScreenshotMode.enabled) {
      _showTemporarily();
    }
  }

  void _showTemporarily() {
    _hideTimer?.cancel();
    setState(() => _visible = true);
    _hideTimer = Timer(widget.displayDuration, () {
      if (!mounted) return;
      setState(() => _visible = false);
    });
  }

  void _cancelAndHide() {
    _hideTimer?.cancel();
    _hideTimer = null;
    if (_visible) {
      setState(() => _visible = false);
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final show = _visible && !widget.isHidden && !ScreenshotMode.enabled;
    final colors = context.vineColors;
    final hintText = _modeHintText(context.l10n, widget.selectedMode);

    return IgnorePointer(
      child: AnimatedSize(
        duration: _fadeDuration.autoReduceMotion(context),
        curve: Curves.easeOutCubic,
        child: AnimatedSwitcher(
          duration: _fadeDuration.autoReduceMotion(context),
          child: show
              ? Padding(
                  key: ValueKey(widget.selectedMode),
                  padding: const .fromLTRB(24, 0, 24, 6),
                  child: Text(
                    hintText,
                    textAlign: .center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VineTheme.labelSmallFont(
                      color: colors.secondaryText,
                    ),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('hidden')),
        ),
      ),
    );
  }
}

String _modeHintText(AppLocalizations l10n, VideoRecorderMode mode) =>
    switch (mode) {
      VideoRecorderMode.capture => l10n.videoRecorderModeHintCapture,
      VideoRecorderMode.stopMotion => l10n.videoRecorderModeHintStopMotion,
      VideoRecorderMode.together => l10n.videoRecorderModeHintTogether,
      VideoRecorderMode.classic => l10n.videoRecorderModeHintClassic,
      VideoRecorderMode.upload => l10n.videoRecorderModeHintUpload,
    };
