// ABOUTME: Lets a screen over the editor take the video decoders the canvas'
// ABOUTME: previews hold, for a render of its own, and give them back

import 'dart:async';

/// The video decoders the editor canvas' previews hold.
///
/// A phone has only so many of them, and a split-screen layout needs one per
/// cell at once: with the editor's own players still open, even paused, the
/// render fails to start a decoder, on every try. The canvas answers the calls
/// while it is mounted; without one there is nothing to release.
class EditorPreviewDecoders {
  Future<void> Function()? _onRelease;
  Future<void> Function()? _onReopen;

  void attach({
    required Future<void> Function() onRelease,
    required Future<void> Function() onReopen,
  }) {
    _onRelease = onRelease;
    _onReopen = onReopen;
  }

  void detach() {
    _onRelease = null;
    _onReopen = null;
  }

  /// Closes the previews' players, and completes once their decoders are free
  /// or the wait for that has timed out. Never throws. A second call before
  /// [reopen] only waits for the first.
  Future<void> release() async => _onRelease?.call();

  /// Opens the players again with the clips the timeline has now, where the
  /// playhead stands. Does nothing unless [release] was called.
  Future<void> reopen() async => _onReopen?.call();
}
