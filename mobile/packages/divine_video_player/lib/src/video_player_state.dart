import 'package:divine_video_player/src/player_error_code.dart';
import 'package:flutter/widgets.dart';

/// Playback status of the video player.
enum PlaybackStatus {
  /// Player is created but has no media loaded.
  idle,

  /// Media is loaded and ready to play.
  ready,

  /// Actively playing.
  playing,

  /// Paused by user.
  paused,

  /// Temporarily waiting for data.
  ///
  /// On iOS and macOS this includes a streamed clip whose picture fell behind
  /// a clock that kept running, since AVPlayer does not wait for its data.
  buffering,

  /// Reached the end of all clips.
  completed,

  /// An error occurred.
  error;

  /// Whether the player is in the [idle] state.
  bool get isIdle => this == .idle;

  /// Whether the player is in the [ready] state.
  bool get isReady => this == .ready;

  /// Whether the player is in the [playing] state.
  bool get isPlaying => this == .playing;

  /// Whether the player is in the [paused] state.
  bool get isPaused => this == .paused;

  /// Whether the player is in the [buffering] state.
  bool get isBuffering => this == .buffering;

  /// Whether the player is in the [completed] state.
  bool get isCompleted => this == .completed;

  /// Whether the player is in the [error] state.
  bool get hasError => this == .error;
}

/// Immutable snapshot of the video player's current state.
@immutable
class DivineVideoPlayerState {
  /// Creates a player state.
  const DivineVideoPlayerState({
    this.status = PlaybackStatus.idle,
    this.position = Duration.zero,
    Duration? shownPosition,
    this.shownAt,
    this.duration = Duration.zero,
    this.bufferedPosition = Duration.zero,
    this.currentClipIndex = 0,
    this.clipCount = 0,
    Duration? clipPosition,
    Duration? clipDuration,
    this.isLooping = false,
    this.didCompleteLoop = false,
    this.volume = 1.0,
    this.playbackSpeed = 1.0,
    this.isFirstFrameRendered = false,
    bool? isPictureAdvancing,
    this.videoWidth = 0,
    this.videoHeight = 0,
    this.pixelWidthHeightRatio = 1.0,
    this.rotationDegrees = 0,
    this.textureCrop,
    this.errorMessage,
    this.errorCode,
  }) : _isPictureAdvancing = isPictureAdvancing,
       _shownPosition = shownPosition,
       _clipPosition = clipPosition,
       _clipDuration = clipDuration;

  /// Current playback status.
  final PlaybackStatus status;

  /// Current position on the global timeline.
  final Duration position;

  final Duration? _shownPosition;

  /// Where the frame on screen sits on the global timeline: a time a seek
  /// lands on that same frame.
  ///
  /// Android hands frames to the screen up to 50 ms ahead of their time, so
  /// a paused player often shows the frame after [position], and a playing
  /// one runs that far ahead of it; it reports the frame's own time. Paused
  /// on iOS and macOS, the picture holds the frame it last drew while a seek
  /// lands on the nearest one, so they report a millisecond into that frame.
  /// Where the platform does not say, this is [position].
  Duration get shownPosition => _shownPosition ?? position;

  /// When the frame at [shownPosition] went on screen, while playing, or
  /// `null` where the platform does not say.
  ///
  /// The picture has moved on by the time since, at [playbackSpeed].
  final DateTime? shownAt;

  /// Total duration of the combined timeline.
  final Duration duration;

  /// How far ahead the player has buffered on the global timeline.
  ///
  /// Useful for rendering a buffer indicator in a progress bar.
  final Duration bufferedPosition;

  /// Index of the currently playing clip.
  final int currentClipIndex;

  /// Total number of clips.
  final int clipCount;

  final Duration? _clipPosition;

  /// Where playback is within the clip at [currentClipIndex], or `null` where
  /// the platform does not say and more than one clip is loaded.
  ///
  /// Unlike [position], this is known while earlier clips have not loaded yet:
  /// Android places a clip on the global timeline only once it knows the
  /// duration of every clip before it.
  Duration? get clipPosition =>
      _clipPosition ?? (clipCount <= 1 ? position : null);

  final Duration? _clipDuration;

  /// How long the clip at [currentClipIndex] plays, or `null` while that is
  /// unknown, or where the platform does not say and more than one clip is
  /// loaded.
  Duration? get clipDuration =>
      _clipDuration ?? (clipCount <= 1 ? duration : null);

  /// Whether the player loops back to the start after completion.
  final bool isLooping;

  /// Whether this stream update signals the native player completed a lap.
  ///
  /// Set only on the update for the completion. The latest controller
  /// snapshot and copies omit the pulse.
  final bool didCompleteLoop;

  /// Current volume (0.0 to 1.0).
  final double volume;

  /// Current playback speed multiplier.
  final double playbackSpeed;

  /// Whether the first video frame has been rendered to the surface.
  ///
  /// On Android this is triggered by `onRenderedFirstFrame`, on iOS and
  /// macOS by `AVPlayerLayer.isReadyForDisplay` becoming `true`.
  /// Use this (not [PlaybackStatus.ready]) to decide when to hide a
  /// thumbnail placeholder.
  final bool isFirstFrameRendered;

  final bool? _isPictureAdvancing;

  /// Whether frames are moving on screen: [isPlaying], and past the frame the
  /// picture rested on when playback started.
  ///
  /// A player with audio starts its clock only once its audio output runs,
  /// up to ~100 ms after it reports [isPlaying], and its picture holds still
  /// until then. Android reports this from the frames it renders, iOS and
  /// macOS from the frames that reach a texture. Elsewhere it follows
  /// [isPlaying].
  bool get isPictureAdvancing => isPlaying && (_isPictureAdvancing ?? true);

  /// Width of the video in pixels, or 0 if unknown.
  final int videoWidth;

  /// Height of the video in pixels, or 0 if unknown.
  final int videoHeight;

  /// Ratio of a decoded pixel's width to its height.
  ///
  /// Most videos use square pixels (`1.0`). Anamorphic videos use a
  /// different value, which must be applied to the coded dimensions to get
  /// the video's display aspect ratio.
  final double pixelWidthHeightRatio;

  /// Rotation in degrees (0, 90, 180, 270) that the Dart layer must apply
  /// to the [Texture] widget to show the video upright.
  ///
  /// Non-zero only when the `SurfaceProducer` backend does not handle crop
  /// and rotation automatically (i.e. when the SurfaceTexture path is used
  /// instead of Impeller/ImageReader). When the backend handles it, the
  /// native side sends 0 and no [RotatedBox] is needed.
  final int rotationDegrees;

  /// The part of the native texture that holds the picture, as fractions of
  /// the texture's width and height, or `null` when the texture shows the
  /// picture alone.
  ///
  /// Android's `SurfaceProducer` hands Flutter the decoder's whole buffer,
  /// which can be larger than the picture: H.264 codes a 1080-pixel side as
  /// 1088 and crops the rest off. `DivineVideoPlayer` then draws only this
  /// part. It is in the texture's own orientation, before [rotationDegrees].
  final Rect? textureCrop;

  /// The native error message when [status] is [PlaybackStatus.error],
  /// `null` otherwise.
  final String? errorMessage;

  /// Structured error code when [status] is [PlaybackStatus.error],
  /// `null` otherwise.
  ///
  /// Prefer this over string-parsing [errorMessage] for retry/failover logic.
  final NativePlayerErrorCode? errorCode;

  /// The display aspect ratio of the video.
  ///
  /// Returns 0 when dimensions are not yet available.
  double get aspectRatio => videoWidth > 0 && videoHeight > 0
      ? videoWidth * pixelWidthHeightRatio / videoHeight
      : 0;

  /// Whether the player is currently playing.
  bool get isPlaying => status.isPlaying;

  /// Whether the player is currently buffering.
  bool get isBuffering => status.isBuffering;

  /// Whether the player is currently paused.
  bool get isPaused => status.isPaused;

  /// Whether the player is in the error state.
  bool get hasError => status.hasError;

  /// Creates a copy with the given fields replaced.
  ///
  /// [didCompleteLoop] describes the original update and is cleared.
  ///
  /// Pass `clearError: true` to reset [errorMessage] and [errorCode] to
  /// `null` (e.g. when transitioning out of [PlaybackStatus.error] back
  /// to [PlaybackStatus.idle] or [PlaybackStatus.ready]). Without it,
  /// the standard `??` fall-through would keep stale error fields.
  DivineVideoPlayerState copyWith({
    PlaybackStatus? status,
    Duration? position,
    Duration? shownPosition,
    DateTime? shownAt,
    Duration? duration,
    Duration? bufferedPosition,
    int? currentClipIndex,
    int? clipCount,
    Duration? clipPosition,
    Duration? clipDuration,
    bool? isLooping,
    double? volume,
    double? playbackSpeed,
    bool? isFirstFrameRendered,
    bool? isPictureAdvancing,
    int? videoWidth,
    int? videoHeight,
    double? pixelWidthHeightRatio,
    int? rotationDegrees,
    Rect? textureCrop,
    String? errorMessage,
    NativePlayerErrorCode? errorCode,
    bool clearError = false,
  }) {
    return DivineVideoPlayerState(
      status: status ?? this.status,
      position: position ?? this.position,
      shownPosition: shownPosition ?? _shownPosition,
      shownAt: shownAt ?? this.shownAt,
      duration: duration ?? this.duration,
      bufferedPosition: bufferedPosition ?? this.bufferedPosition,
      currentClipIndex: currentClipIndex ?? this.currentClipIndex,
      clipCount: clipCount ?? this.clipCount,
      clipPosition: clipPosition ?? _clipPosition,
      clipDuration: clipDuration ?? _clipDuration,
      isLooping: isLooping ?? this.isLooping,
      volume: volume ?? this.volume,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      isFirstFrameRendered: isFirstFrameRendered ?? this.isFirstFrameRendered,
      isPictureAdvancing: isPictureAdvancing ?? _isPictureAdvancing,
      videoWidth: videoWidth ?? this.videoWidth,
      videoHeight: videoHeight ?? this.videoHeight,
      pixelWidthHeightRatio:
          pixelWidthHeightRatio ?? this.pixelWidthHeightRatio,
      rotationDegrees: rotationDegrees ?? this.rotationDegrees,
      textureCrop: textureCrop ?? this.textureCrop,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
    );
  }

  /// Deserializes a state from a platform channel map.
  // ignore: prefer_constructors_over_static_methods
  static DivineVideoPlayerState fromMap(Map<Object?, Object?> map) {
    final rawErrorCode = map['errorCode'];
    return DivineVideoPlayerState(
      status: _parseStatus(map['status'] as String? ?? 'idle'),
      position: Duration(milliseconds: (map['positionMs'] as int?) ?? 0),
      shownPosition: switch (map['shownPositionMs']) {
        final int ms => Duration(milliseconds: ms),
        _ => null,
      },
      shownAt: switch (map['shownAtEpochMs']) {
        final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
        _ => null,
      },
      duration: Duration(milliseconds: (map['durationMs'] as int?) ?? 0),
      bufferedPosition: Duration(
        milliseconds: (map['bufferedPositionMs'] as int?) ?? 0,
      ),
      currentClipIndex: (map['currentClipIndex'] as int?) ?? 0,
      clipCount: (map['clipCount'] as int?) ?? 0,
      clipPosition: switch (map['clipPositionMs']) {
        final int ms => Duration(milliseconds: ms),
        _ => null,
      },
      clipDuration: switch (map['clipDurationMs']) {
        final int ms => Duration(milliseconds: ms),
        _ => null,
      },
      isLooping: (map['isLooping'] as bool?) ?? false,
      didCompleteLoop: map['didCompleteLoop'] == true,
      volume: (map['volume'] as double?) ?? 1.0,
      playbackSpeed: (map['playbackSpeed'] as double?) ?? 1.0,
      isFirstFrameRendered: (map['isFirstFrameRendered'] as bool?) ?? false,
      isPictureAdvancing: map['isPictureAdvancing'] as bool?,
      videoWidth: (map['videoWidth'] as int?) ?? 0,
      videoHeight: (map['videoHeight'] as int?) ?? 0,
      pixelWidthHeightRatio:
          (map['pixelWidthHeightRatio'] as num?)?.toDouble() ?? 1.0,
      rotationDegrees: (map['rotationDegrees'] as int?) ?? 0,
      textureCrop: _parseTextureCrop(map['textureCrop']),
      errorMessage: map['errorMessage'] as String?,
      errorCode: rawErrorCode is String
          ? NativePlayerErrorCode.fromString(rawErrorCode)
          : null,
    );
  }

  /// Reads the `[left, top, right, bottom]` fractions Android sends.
  static Rect? _parseTextureCrop(Object? value) => switch (value) {
    [final num left, final num top, final num right, final num bottom] =>
      Rect.fromLTRB(
        left.toDouble(),
        top.toDouble(),
        right.toDouble(),
        bottom.toDouble(),
      ),
    _ => null,
  };

  static PlaybackStatus _parseStatus(String value) {
    return switch (value) {
      'idle' => PlaybackStatus.idle,
      'ready' => PlaybackStatus.ready,
      'playing' => PlaybackStatus.playing,
      'paused' => PlaybackStatus.paused,
      'buffering' => PlaybackStatus.buffering,
      'completed' => PlaybackStatus.completed,
      'error' => PlaybackStatus.error,
      _ => PlaybackStatus.idle,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DivineVideoPlayerState &&
          status == other.status &&
          position == other.position &&
          _shownPosition == other._shownPosition &&
          shownAt == other.shownAt &&
          duration == other.duration &&
          bufferedPosition == other.bufferedPosition &&
          currentClipIndex == other.currentClipIndex &&
          clipCount == other.clipCount &&
          _clipPosition == other._clipPosition &&
          _clipDuration == other._clipDuration &&
          isLooping == other.isLooping &&
          didCompleteLoop == other.didCompleteLoop &&
          volume == other.volume &&
          playbackSpeed == other.playbackSpeed &&
          isFirstFrameRendered == other.isFirstFrameRendered &&
          _isPictureAdvancing == other._isPictureAdvancing &&
          videoWidth == other.videoWidth &&
          videoHeight == other.videoHeight &&
          pixelWidthHeightRatio == other.pixelWidthHeightRatio &&
          rotationDegrees == other.rotationDegrees &&
          textureCrop == other.textureCrop &&
          errorMessage == other.errorMessage &&
          errorCode == other.errorCode;

  @override
  int get hashCode => Object.hash(
    status,
    position,
    _shownPosition,
    shownAt,
    duration,
    bufferedPosition,
    currentClipIndex,
    Object.hash(clipCount, _clipPosition, _clipDuration),
    Object.hash(isLooping, didCompleteLoop),
    volume,
    playbackSpeed,
    isFirstFrameRendered,
    _isPictureAdvancing,
    videoWidth,
    videoHeight,
    pixelWidthHeightRatio,
    rotationDegrees,
    textureCrop,
    errorMessage,
    errorCode,
  );

  @override
  String toString() =>
      'DivineVideoPlayerState(status: $status, position: $position, '
      '${_shownPosition != null ? 'shown: $_shownPosition, ' : ''}'
      '${shownAt != null ? 'shownAt: $shownAt, ' : ''}'
      'duration: $duration, buffered: $bufferedPosition, '
      'clipIndex: $currentClipIndex/$clipCount, '
      '${_clipPosition != null ? 'clipPosition: $_clipPosition, ' : ''}'
      '${_clipDuration != null ? 'clipDuration: $_clipDuration, ' : ''}'
      'size: ${videoWidth}x$videoHeight, '
      'pixelRatio: $pixelWidthHeightRatio, '
      'firstFrame: $isFirstFrameRendered, '
      'pictureAdvancing: $isPictureAdvancing, '
      '${textureCrop != null ? 'textureCrop: $textureCrop, ' : ''}'
      '${errorCode != null ? 'errorCode: $errorCode, ' : ''}'
      '${errorMessage != null ? 'error: $errorMessage, ' : ''}'
      'rotation: $rotationDegrees)';
}
