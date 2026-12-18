part of 'video_editor_draw_bloc.dart';

/// Available drawing tool types.
enum DrawToolType {
  /// Pencil with thin line.
  pencil,

  /// Marker with medium line and a bit transparent.
  marker,

  /// Glowing tube around a lighter core.
  neon,

  /// Broad pen held at an angle: thick across it, thin along it.
  calligraphy,

  /// Line whose hue runs through the rainbow.
  rainbow,

  /// Eraser tool.
  eraser,

  /// Hides the area dragged over behind a blur.
  blur,

  /// Hides the area dragged over behind large square blocks.
  pixelate;

  /// The tools that draw on the video, in the order the bottom bar shows them.
  static const List<DrawToolType> drawingTools = [
    pencil,
    marker,
    neon,
    calligraphy,
    rainbow,
    eraser,
  ];

  /// Returns the paint configuration (mode, opacity, stroke width) for this tool.
  DrawToolConfig get config => switch (this) {
    .pencil => (mode: .freeStyle, opacity: 1.0, strokeWidth: 6.0),
    .marker => (mode: .freeStyle, opacity: 0.7, strokeWidth: 12.0),
    .neon => (mode: EditorDrawBrushes.neon, opacity: 1.0, strokeWidth: 16.0),
    .rainbow => (
      mode: EditorDrawBrushes.rainbow,
      opacity: 1.0,
      strokeWidth: 10.0,
    ),
    .calligraphy => (
      mode: EditorDrawBrushes.calligraphy,
      opacity: 1.0,
      strokeWidth: 14.0,
    ),
    .eraser => (mode: .eraser, opacity: 1.0, strokeWidth: 12.0),
    // A censor area is a rectangle; it has no stroke.
    .blur => (mode: .blur, opacity: 1.0, strokeWidth: 1.0),
    .pixelate => (mode: .pixelate, opacity: 1.0, strokeWidth: 1.0),
  };

  /// Whether this tool hides an area rather than drawing on the video.
  bool get isCensor => this == .blur || this == .pixelate;
}

/// Paint configuration for a drawing tool.
typedef DrawToolConfig = ({PaintMode mode, double opacity, double strokeWidth});

/// The stroke width, in logical pixels of the editor body, of a brush at
/// [brushSize] on its 0 to 1 slider.
///
/// The slider is quadratic, so the thin end, where a pixel more or less shows
/// most, gets more of its travel.
double drawStrokeWidthOf(double brushSize) {
  const min = VideoEditorConstants.drawMinStrokeWidth;
  const range = VideoEditorConstants.drawMaxStrokeWidth - min;
  final size = brushSize.clamp(0.0, 1.0);
  return min + range * size * size;
}

/// Where [strokeWidth] sits on the 0 to 1 brush size slider; the inverse of
/// [drawStrokeWidthOf].
double drawBrushSizeOf(double strokeWidth) {
  const min = VideoEditorConstants.drawMinStrokeWidth;
  const range = VideoEditorConstants.drawMaxStrokeWidth - min;
  return math.sqrt(((strokeWidth - min) / range).clamp(0.0, 1.0));
}

/// How long each drawing stays on the video while the draw editor draws an
/// animation frame by frame.
enum DrawFrameLength {
  /// One frame of [VideoEditorConstants.editorFps].
  one(1),

  /// Two frames: 15 drawings a second, as hand-drawn animation is usually
  /// drawn.
  two(2),

  /// Three frames.
  three(3),

  /// From the frame it is drawn on to the end of the video, as without
  /// frame-by-frame drawing: for what stays behind the rest of the animation.
  toEnd(null);

  const DrawFrameLength(this.frames);

  /// How many frames a drawing stays, or `null` up to the end of the video.
  final int? frames;
}

/// The frame of the video at [position], counted from 0, at
/// [VideoEditorConstants.editorFps]: the last one that starts at or before
/// it, so a drawing made on it shows at [position].
int drawVideoFrameAt(Duration position) {
  if (position <= Duration.zero) return 0;
  var index =
      position.inMicroseconds *
      VideoEditorConstants.editorFps ~/
      Duration.microsecondsPerSecond;
  // Frame starts are cut down to the microsecond, so the estimate can be one
  // frame off either way.
  while (drawVideoFrameStart(index + 1) <= position) {
    index++;
  }
  while (index > 0 && drawVideoFrameStart(index) > position) {
    index--;
  }
  return index;
}

/// A hundredth of a frame, so a video a few microseconds longer than a whole
/// number of frames does not count an extra one.
const double _frameTolerance = 0.01;

/// How many frames of [VideoEditorConstants.editorFps] a video of
/// [duration] has; at least one.
int drawVideoFrameCount(Duration duration) {
  final frames =
      duration.inMicroseconds *
      VideoEditorConstants.editorFps /
      Duration.microsecondsPerSecond;
  return math.max(1, (frames - _frameTolerance).ceil());
}

/// Where frame [index] of the video starts, cut down to the microsecond.
///
/// Cut down rather than rounded because the export samples frame `n` at
/// `n / fps` seconds cut down to the microsecond; a rounded start would put
/// every third frame's sample in the frame before.
Duration drawVideoFrameStart(int index) => Duration(
  microseconds:
      index * Duration.microsecondsPerSecond ~/ VideoEditorConstants.editorFps,
);

/// The frame of a video of [videoDuration] that the playhead at [position]
/// is on; past the end, the last one.
int drawVideoFrameIndexAt(Duration position, Duration videoDuration) => math
    .min(drawVideoFrameAt(position), drawVideoFrameCount(videoDuration) - 1);

/// Where the playhead goes to show frame [index] of a video of
/// [videoDuration]: just before the next frame starts.
///
/// A player shows the last picture that starts at or before the playhead.
/// The pictures of a clip need not start where the frames of the timeline
/// do, so at the start of a frame it can still show the picture of the frame
/// before; at its end it shows the picture that starts within it.
Duration drawFramePlayhead(int index, Duration videoDuration) {
  final start = drawVideoFrameStart(index);
  var next = drawVideoFrameStart(index + 1);
  if (videoDuration > start && next > videoDuration) next = videoDuration;
  final playhead = next - const Duration(microseconds: 1);
  return playhead > start ? playhead : start;
}

/// When a drawing shows: from [start] up to, but not at, [end], or to the end
/// of the video when [end] is `null`.
typedef DrawFrameWindow = ({Duration start, Duration? end});

/// When a drawing made on frame [index] shows while the draw editor draws
/// frame by frame with [length], on a video of [videoDuration]: for [length]
/// frames from the start of that frame, or, for [DrawFrameLength.toEnd], up
/// to the end of the video.
DrawFrameWindow drawFrameWindowOf(
  int index,
  DrawFrameLength length,
  Duration videoDuration,
) {
  final start = drawVideoFrameStart(index);
  final frames = length.frames;
  if (frames == null) return (start: start, end: null);
  final end = drawVideoFrameStart(index + frames);
  return (start: start, end: end > videoDuration ? videoDuration : end);
}

/// The frame the arrows of the frame bar move to from frame [index]: the
/// next one, or with [forward] false the one before, stopping at the first
/// and the last frame of a video of [videoDuration].
///
/// `null` when [index] is already that frame.
int? drawFrameStep({
  required int index,
  required Duration videoDuration,
  required bool forward,
}) {
  final last = drawVideoFrameCount(videoDuration) - 1;
  final current = math.min(index, last);
  final target = (current + (forward ? 1 : -1)).clamp(0, last);
  return target == current ? null : target;
}

/// How far back from the start of the frame drawn on the onion skin reaches
/// for [onionSkinFrames] frames: to the drawings still on screen in one of
/// the [onionSkinFrames] frames before it, however long each one stays.
///
/// Half a frame short of the frame before those, so a drawing that left the
/// screen as it began stays hidden whichever way the frame starts round.
Duration drawOnionSkinReach(int onionSkinFrames) => onionSkinFrames <= 0
    ? Duration.zero
    : Duration(
        microseconds:
            ((onionSkinFrames - 0.5) *
                    Duration.microsecondsPerSecond /
                    VideoEditorConstants.editorFps)
                .round(),
      );

/// Where the frames of the exported video fall on the editor timeline, which
/// frame-by-frame drawing counts.
///
/// The editor lays the clips out at full length, while an overlap transition
/// plays two clips at once in the export: inside one, the editor timeline runs
/// at twice the export's speed, and a frame of the export spans two of the
/// editor's. Frame indices count the frames of the export, at
/// [VideoEditorConstants.editorFps] up to where it starts over, so each
/// drawing lands on the frames it is meant for; the frame helpers above work
/// on the export's timeline, and this maps them onto the editor's, where
/// drawings and the playhead live.
class DrawFrameTimeline extends Equatable {
  /// The frames of the export that [map] lays out.
  const DrawFrameTimeline(this.map);

  /// The frames of the export of [clips], which stops at [maxOutputDuration]:
  /// a minute for a 60s recording.
  factory DrawFrameTimeline.fromClips(
    List<DivineVideoClip> clips, {
    Duration maxOutputDuration = VideoEditorConstants.maxDuration,
  }) => DrawFrameTimeline(
    TransitionTimelineMap.fromClips(
      clips,
      maxOutputDuration: maxOutputDuration,
    ),
  );

  /// How the editor timeline maps onto the export's.
  final TransitionTimelineMap map;

  /// How long the export runs before it starts over.
  Duration get duration => map.loopPoint;

  /// How many frames the export has; at least one.
  int get frameCount => drawVideoFrameCount(duration);

  /// The frame of the export the playhead at [playhead] on the editor
  /// timeline is on; past the end, the last one.
  int frameIndexAt(Duration playhead) =>
      drawVideoFrameIndexAt(map.editorToOutput(playhead), duration);

  /// Where the playhead goes on the editor timeline to show frame [index].
  Duration playheadOf(int index) =>
      map.outputToEditor(drawFramePlayhead(index, duration));

  /// When a drawing made on frame [index] shows on the editor timeline, for
  /// [length]; see [drawFrameWindowOf].
  DrawFrameWindow windowOf(int index, DrawFrameLength length) {
    final window = drawFrameWindowOf(index, length, duration);
    final end = window.end;
    return (
      start: map.outputToEditor(window.start),
      end: end == null ? null : map.outputToEditor(end),
    );
  }

  /// The frame the arrows move to from frame [index]; see [drawFrameStep].
  int? step(int index, {required bool forward}) =>
      drawFrameStep(index: index, videoDuration: duration, forward: forward);

  /// How far back on the editor timeline, from the start of frame [index],
  /// the onion skin reaches for [onionSkinFrames] frames of the export; see
  /// [drawOnionSkinReach].
  Duration onionSkinReachOf(int index, int onionSkinFrames) {
    if (onionSkinFrames <= 0) return Duration.zero;
    final start = drawVideoFrameStart(index);
    final reached = start - drawOnionSkinReach(onionSkinFrames);
    return map.outputToEditor(start) -
        map.outputToEditor(reached.isNegative ? Duration.zero : reached);
  }

  @override
  List<Object?> get props => [map];
}

/// How the draw editor draws an animation frame by frame: whether it does,
/// how long each drawing stays, and how many frames before the current one
/// show faintly.
typedef DrawFrameSettings = ({
  bool enabled,
  DrawFrameLength frameLength,
  int onionSkinFrames,
});

/// State for the video editor draw/paint screen.
class VideoEditorDrawState extends Equatable {
  const VideoEditorDrawState({
    this.canUndo = false,
    this.canRedo = false,
    this.strokeWidths = const {},
    this.opacity = 1.0,
    this.selectedColor = VideoEditorConstants.drawDefaultColor,
    this.selectedTool = .pencil,
    this.mode = .freeStyle,
    this.blurIntensity = VideoEditorConstants.censorDefaultIntensity,
    this.pixelateIntensity = VideoEditorConstants.censorDefaultIntensity,
    this.frameMode = false,
    this.frameLength = .two,
    this.onionSkinFrames = VideoEditorConstants.drawDefaultOnionSkinFrames,
    this.frameIndex = 0,
    this.openCount = 0,
  });

  /// Whether the undo action is available.
  final bool canUndo;

  /// Whether the redo action is available.
  final bool canRedo;

  /// The currently selected drawing tool.
  final DrawToolType selectedTool;

  /// The stroke widths the creator set per drawing tool. A tool missing here
  /// draws at the width of its [DrawToolType.config].
  final Map<DrawToolType, double> strokeWidths;

  /// The opacity for drawing.
  final double opacity;

  /// The currently selected drawing color.
  final Color selectedColor;

  /// The current paint mode.
  final PaintMode mode;

  /// How strongly the blur tool hides an area, from 0 to 1.
  final double blurIntensity;

  /// How strongly the pixelate tool hides an area, from 0 to 1.
  final double pixelateIntensity;

  /// Whether the draw editor draws an animation frame by frame: each stroke
  /// shows for [frameLength] from the frame it was drawn on.
  final bool frameMode;

  /// How long each drawing stays on the video while [frameMode] is on.
  final DrawFrameLength frameLength;

  /// How many frames before the current one show faintly; 0 shows none.
  final int onionSkinFrames;

  /// Which frame of the exported video, at
  /// [VideoEditorConstants.editorFps], the creator draws on while [frameMode]
  /// is on; see [DrawFrameTimeline].
  final int frameIndex;

  /// How often the draw editor opened, so what sets up its paint editor can
  /// tell a new one from the last.
  final int openCount;

  /// The animation settings, as the settings sheet shows them.
  DrawFrameSettings get frameSettings => (
    enabled: frameMode,
    frameLength: frameLength,
    onionSkinFrames: onionSkinFrames,
  );

  /// The stroke width the selected tool draws with.
  double get strokeWidth => strokeWidthOf(selectedTool);

  /// The stroke width [tool] draws with.
  double strokeWidthOf(DrawToolType tool) =>
      strokeWidths[tool] ?? tool.config.strokeWidth;

  /// Where the selected tool's stroke width sits on its 0 to 1 slider.
  double get brushSize => drawBrushSizeOf(strokeWidth);

  /// How strongly the selected censor tool hides an area, from 0 to 1.
  double get censorIntensity => censorIntensityOf(selectedTool);

  /// How strongly [tool] hides an area, from 0 to 1.
  double censorIntensityOf(DrawToolType tool) =>
      tool == .pixelate ? pixelateIntensity : blurIntensity;

  /// Whether the editor hides areas (blur, pixelate) instead of drawing.
  bool get isCensorMode => selectedTool.isCensor;

  /// Creates a copy with the given fields replaced.
  VideoEditorDrawState copyWith({
    bool? canUndo,
    bool? canRedo,
    DrawToolType? selectedTool,
    Map<DrawToolType, double>? strokeWidths,
    double? opacity,
    Color? selectedColor,
    PaintMode? mode,
    double? blurIntensity,
    double? pixelateIntensity,
    bool? frameMode,
    DrawFrameLength? frameLength,
    int? onionSkinFrames,
    int? frameIndex,
    int? openCount,
  }) {
    return VideoEditorDrawState(
      canUndo: canUndo ?? this.canUndo,
      canRedo: canRedo ?? this.canRedo,
      selectedTool: selectedTool ?? this.selectedTool,
      strokeWidths: strokeWidths ?? this.strokeWidths,
      opacity: opacity ?? this.opacity,
      selectedColor: selectedColor ?? this.selectedColor,
      mode: mode ?? this.mode,
      blurIntensity: blurIntensity ?? this.blurIntensity,
      pixelateIntensity: pixelateIntensity ?? this.pixelateIntensity,
      frameMode: frameMode ?? this.frameMode,
      frameLength: frameLength ?? this.frameLength,
      onionSkinFrames: onionSkinFrames ?? this.onionSkinFrames,
      frameIndex: frameIndex ?? this.frameIndex,
      openCount: openCount ?? this.openCount,
    );
  }

  @override
  List<Object?> get props => [
    canUndo,
    canRedo,
    selectedTool,
    strokeWidths,
    opacity,
    selectedColor,
    mode,
    blurIntensity,
    pixelateIntensity,
    frameMode,
    frameLength,
    onionSkinFrames,
    frameIndex,
    openCount,
  ];
}
