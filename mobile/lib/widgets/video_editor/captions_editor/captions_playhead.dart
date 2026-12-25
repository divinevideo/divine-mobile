// ABOUTME: Where the captions editor is in the video: under the finger while it
// ABOUTME: moves the playhead, on the picture while the video plays.

import 'package:flutter/foundation.dart';

/// The playhead of the captions editor.
///
/// The player shows a frame a moment after it is asked for, and the frames of
/// a drag arrive one after the other behind the finger. A playhead that waited
/// for them would trail the finger and pass every caption twice. So it goes to
/// a position at once and stays there until the video plays on.
class CaptionsPlayhead extends ValueNotifier<Duration> {
  /// Creates a playhead that follows [_playTime], the frame on screen.
  CaptionsPlayhead(this._playTime) : super(_playTime.value) {
    _playTime.addListener(_onPlayTime);
  }

  final ValueListenable<Duration> _playTime;
  bool _isHeld = false;

  /// Moves to [position] and stays there, whatever frame is on screen.
  void holdAt(Duration position) {
    _isHeld = true;
    value = position;
  }

  /// Follows the frame on screen again, from the next one on.
  void release() => _isHeld = false;

  void _onPlayTime() {
    if (!_isHeld) value = _playTime.value;
  }

  @override
  void dispose() {
    _playTime.removeListener(_onPlayTime);
    super.dispose();
  }
}
