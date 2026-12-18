// ABOUTME: Names the viewfinder's filter for a moment after a swipe changes
// ABOUTME: it, and reads the new filter out to screen readers.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/semantics_announcement.dart';

/// Shows the name of the look's filter over the viewfinder for
/// [displayDuration] whenever it changes there, and announces it.
///
/// Stays quiet for a change made on the camera settings page, which names
/// the picked filter itself and covers the viewfinder meanwhile, and for a
/// mode that offers no look.
class VideoRecorderFilterName extends StatefulWidget {
  const VideoRecorderFilterName({
    this.displayDuration = const Duration(milliseconds: 1200),
    super.key,
  });

  final Duration displayDuration;

  @override
  State<VideoRecorderFilterName> createState() =>
      _VideoRecorderFilterNameState();
}

class _VideoRecorderFilterNameState extends State<VideoRecorderFilterName> {
  static const _fadeDuration = Duration(milliseconds: 200);

  /// Keeps the name readable over a bright scene.
  static const _shadows = [Shadow(color: VineTheme.scrim70, blurRadius: 16)];

  Timer? _hideTimer;
  bool _visible = false;

  /// The name shown, kept while it fades out.
  String _name = '';

  static String? _filterOf(VideoRecorderBlocState state) =>
      state.captureLook.filterModel?.name;

  void _onFilterChanged(BuildContext context, VideoRecorderBlocState state) {
    final l10n = context.l10n;
    final name = _filterOf(state) ?? l10n.videoRecorderFilterOriginal;
    _hideTimer?.cancel();
    setState(() {
      _name = name;
      _visible = true;
    });
    _hideTimer = Timer(widget.displayDuration, () {
      if (mounted) setState(() => _visible = false);
    });
    announceDetached(
      context,
      l10n.videoRecorderFilterChangedAnnouncement(name),
      description: 'announce the viewfinder filter',
      logName: 'VideoRecorderFilterName',
    );
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<VideoRecorderBloc, VideoRecorderBlocState>(
      listenWhen: (previous, current) =>
          _filterOf(previous) != _filterOf(current) &&
          current.offersCaptureLook &&
          !current.isCameraSettingsOpen,
      listener: _onFilterChanged,
      // The announcement speaks for it.
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: AnimatedOpacity(
            opacity: _visible ? 1 : 0,
            duration: _fadeDuration.autoReduceMotion(context),
            child: Align(
              alignment: const Alignment(0, -0.4),
              child: Padding(
                padding: const .symmetric(horizontal: 24),
                child: Text(
                  _name,
                  textAlign: .center,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: VineTheme.headlineSmallFont(
                    color: VineTheme.whiteText,
                  ).copyWith(shadows: _shadows),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
