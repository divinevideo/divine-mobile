// ABOUTME: Renders the frames a sticker that moves with the video exports as
// ABOUTME: (a REC timer, an animated sound credit): one image per video frame,
// ABOUTME: or the frames of one loop for an animated sticker.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:models/models.dart' show StickerData;
import 'package:openvine/models/video_editor/animated_stickers_missing_choice.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_editor/sticker_group.dart'
    show isAnimatedStickerMeta;
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/services/video_editor/render_cancellation_registry.dart';
import 'package:openvine/services/video_editor/video_render_failures.dart';
import 'package:openvine/utils/animated_sticker.dart';
import 'package:openvine/utils/disk_full_error.dart';
import 'package:openvine/utils/rec_timer_paint.dart';
import 'package:openvine/utils/sound_credit_paint.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show RenderCanceledException;
import 'package:unified_logger/unified_logger.dart';

/// How often an exported moving sticker changes, per second: every frame of
/// a 30 fps video, so a REC timer's hundredths run on the way a stopwatch's
/// do when it is filmed, and a record turns smoothly. Any slower and the
/// hundredths visibly stutter.
const double stickerFramesPerSecond = 30;

/// The pixels all frames of one exported moving sticker may hold together.
///
/// The renderer keeps every frame decoded for the whole export, at four
/// bytes a pixel, the way it keeps every step of a typewriter text. A timer
/// as wide as the video still changes 25 times a second within this; only
/// one scaled up past the frame changes less often, instead of holding
/// gigabytes.
const int stickerFramePixelBudget = 48 * 1000 * 1000;

/// How many frames are painted at once: enough to keep the raster thread
/// busy, few enough that their images do not pile up in memory.
const _paintBatch = 24;

/// The frames every moving sticker among [layers] exports as, keyed by layer
/// id: every REC timer, and every sound credit whose record or reels turn,
/// whose player runs, or whose equalizer follows [audioEnergies], the band
/// energies of the exported video's sound.
///
/// The layer capture holds one still of the sticker at rest, but the sticker
/// moves with the video, so it is painted again for every frame it shows, at
/// the size, mask, turn, flip and opacity the capture baked into that still.
/// The renderer shows the frames one after the other, the way it shows a
/// typewriter text, so a timer reads 00:00, 00:03, 00:06 and so on wherever
/// it sits on the timeline.
///
/// A sticker without an end moves until [timelineMap]'s editor timeline
/// ends. An equalizer without [audioEnergies] has nothing to follow and
/// stays the still the capture took.
Future<Map<String, List<ExportedLayerFrame>>> stickerLayerFrames(
  List<ExportedLayer> layers,
  TransitionTimelineMap timelineMap, [
  Float32List? audioEnergies,
]) async {
  final editorDuration = timelineMap.editorDuration;
  final frames = <String, List<ExportedLayerFrame>>{};
  Float32List? soundLevels;
  for (final item in layers) {
    final _StickerPaint? paint;
    final info = InfoStickerData.of(item.layer);
    final social = SocialStickerData.of(item.layer);
    if (info != null && info.kind == InfoStickerKind.recTimer) {
      paint = _StickerPaint(
        aspectRatio: recTimerDesignSize.aspectRatio,
        paint: (canvas, size, shown) =>
            paintRecTimer(canvas, size, style: info.style, elapsed: shown),
      );
    } else if (social != null &&
        social.isAnimated &&
        (!social.listensToSound || audioEnergies != null)) {
      if (social.listensToSound) {
        soundLevels ??= soundCreditLevels(audioEnergies!);
      }
      final levels = social.listensToSound ? soundLevels : null;
      final length = timelineMap.outputDuration;
      paint = _StickerPaint(
        aspectRatio: soundCreditSize(social).aspectRatio,
        paint: (canvas, size, shown) {
          final time = timelineMap.editorToOutput(shown);
          paintSoundCredit(
            canvas,
            size,
            data: social,
            motion: SoundCreditMotion(
              time: time,
              progress: length > Duration.zero
                  ? time.inMicroseconds / length.inMicroseconds
                  : 0,
              levels: soundCreditLevelsAt(levels, time),
            ),
          );
        },
      );
    } else {
      paint = null;
    }
    if (paint == null) continue;
    final stopwatch = clock.stopwatch()..start();
    frames[item.layer.id] = await _framesOf(item, paint, editorDuration);
    Log.debug(
      'Painted ${frames[item.layer.id]!.length} frames of a moving sticker '
      'of ${item.logicalSize} logical px for layer ${item.layer.id} in '
      '${stopwatch.elapsedMilliseconds} ms',
      name: 'StickerFrames',
      category: LogCategory.video,
    );
  }
  return frames;
}

/// How a moving sticker is painted: [paint] draws it at an editor time into
/// a box of [aspectRatio], the sticker's own, before any turn.
class _StickerPaint {
  const _StickerPaint({required this.aspectRatio, required this.paint});

  final double aspectRatio;
  final void Function(ui.Canvas canvas, Size size, Duration shown) paint;
}

/// [layers] with every moving sticker among them swapped for one that brings
/// the images it exports as: a [StickerFramesExportedLayer], see
/// [stickerLayerFrames], or for an animated sticker a
/// [StickerLoopExportedLayer]. A sticker without an end moves until
/// [timelineMap]'s editor timeline ends.
///
/// Throws a [StickersUnavailableException] when an animated sticker cannot be
/// loaded.
Future<List<ExportedLayer>> withStickerFrames(
  List<ExportedLayer> layers,
  TransitionTimelineMap timelineMap, [
  Float32List? audioEnergies,
]) async {
  final frames = await stickerLayerFrames(layers, timelineMap, audioEnergies);
  return [
    for (final item in layers)
      if (frames[item.layer.id] case final stickerFrames?)
        StickerFramesExportedLayer(item, stickerFrames)
      else if (_movingStickerOf(item) case final sticker?)
        await _animatedStickerLoop(item, sticker)
      else
        item,
  ];
}

/// Gets the sticker files needed for the render, honoring [token] while
/// leaving downloads available to the editor canvas.
Future<void> prepareAnimatedStickersForRender(
  CompleteParameters? parameters,
  RenderCancellationToken token,
) async {
  final layers = parameters?.capturedLayers;
  if (layers == null || layers.isEmpty) return;

  try {
    await token.waitFor(keepAnimatedStickersOf(layers));
  } on RenderCanceledException catch (error) {
    throw VideoRenderFailedException(
      VideoRenderFailureReason.canceled,
      cause: error,
    );
  }
}

/// Keeps the file of every animated sticker among [layers], so the render
/// that follows does not need the network. Called before anything renders, so
/// a missing one costs no waiting.
///
/// Throws a [StickersUnavailableException] naming all that could not be
/// downloaded, or a [VideoRenderFailedException] for
/// [VideoRenderFailureReason.insufficientStorage] on a full disk.
Future<void> keepAnimatedStickersOf(Iterable<ExportedLayer> layers) async {
  final stickers = {for (final item in layers) ?_movingStickerOf(item)};
  final missing = <StickerData, Object>{};
  await Future.wait([
    for (final sticker in stickers)
      keepAnimatedSticker(sticker).then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          missing[sticker] = error;
          _logUnavailable(error, stackTrace);
        },
      ),
  ]);
  if (missing.isEmpty) return;
  throw _unavailable(missing);
}

/// [layers] with the animated stickers whose asset is among [assetPaths]
/// painted as their still image, because the user chose that over waiting for
/// files that do not download.
Future<List<ExportedLayer>> withStillStickers(
  List<ExportedLayer> layers,
  Set<String> assetPaths,
) async => [
  for (final item in layers)
    if (_movingStickerOf(item) case final sticker?
        when assetPaths.contains(sticker.assetPath))
      await _stillSticker(item, sticker)
    else
      item,
];

/// [parameters] with its captured layers as [withStillStickers] makes them.
Future<CompleteParameters?> withStillStickerParameters(
  CompleteParameters? parameters,
  Set<String> assetPaths,
) async {
  if (parameters == null || assetPaths.isEmpty) return parameters;
  return parameters.copyWith(
    capturedLayers: await withStillStickers(
      parameters.capturedLayers,
      assetPaths,
    ),
  );
}

/// Retries a render or substitutes still images based on [choose]. Dismissing
/// the choice preserves the original render failure.
Future<T> renderWithStickerFallback<T>({
  required CompleteParameters? parameters,
  required Future<T> Function(CompleteParameters? parameters) render,
  required Future<AnimatedStickersMissingChoice?> Function(
    List<StickerData> missing,
  )
  choose,
}) async {
  final stillStickers = <String>{};
  while (true) {
    try {
      return await render(
        await withStillStickerParameters(parameters, stillStickers),
      );
    } on StickersUnavailableException catch (error) {
      switch (await choose(error.stickers)) {
        case AnimatedStickersMissingChoice.retry:
          continue;
        case AnimatedStickersMissingChoice.useStill:
          stillStickers.addAll([
            for (final sticker in error.stickers) ?sticker.assetPath,
          ]);
        case null:
          rethrow;
      }
    }
  }
}

/// The animated sticker [item] still has to bring the frames of, or `null`
/// for any other layer, and where the canvas shows the sticker's still image
/// too because this build cannot load the moving one.
StickerData? _movingStickerOf(ExportedLayer item) {
  final layer = item.layer;
  if (item is StillStickerExportedLayer || layer is! WidgetLayer) return null;
  final meta = layer.exportConfigs.meta ?? layer.meta;
  if (meta == null || !isAnimatedStickerMeta(meta)) return null;
  final sticker = StickerData.fromJson(meta);
  return animatedStickerUrl(sticker) == null ? null : sticker;
}

/// [item] with the frames of [sticker], each finished the way the capture
/// finished its still.
Future<StickerLoopExportedLayer> _animatedStickerLoop(
  ExportedLayer item,
  StickerData sticker,
) async {
  final stopwatch = clock.stopwatch()..start();
  final frames = await _animatedStickerFrames(sticker);
  final loop = <({Uint8List bytes, Duration duration})>[];
  try {
    final artwork = _sizeOf(frames.first.image);
    final box = await _loopFrameBox(item, artwork, frames.length);
    for (final ui.FrameInfo(:image, :duration) in frames) {
      loop.add((
        bytes: await _paintArtwork(item.layer, image, artwork, box),
        duration: duration,
      ));
    }
  } finally {
    for (final frame in frames) {
      frame.image.dispose();
    }
  }
  Log.debug(
    'Painted the ${loop.length} frames of an animated sticker of '
    '${item.logicalSize} logical px for layer ${item.layer.id} in '
    '${stopwatch.elapsedMilliseconds} ms',
    name: 'StickerFrames',
    category: LogCategory.video,
  );
  return StickerLoopExportedLayer(item, loop);
}

/// [item] as the still image of [sticker], where the canvas shows it while
/// the moving one loads: whole, in the middle of the animation's own box.
///
/// Painted rather than taken from the capture, which holds whatever the
/// canvas showed at that moment, such as a frame of the light version.
Future<StillStickerExportedLayer> _stillSticker(
  ExportedLayer item,
  StickerData sticker,
) async {
  final asset = await rootBundle.load(sticker.assetPath!);
  final codec = await ui.instantiateImageCodec(asset.buffer.asUint8List());
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  try {
    final animation = sticker.animation!;
    final artwork = Size(
      animation.width.toDouble(),
      animation.height.toDouble(),
    );
    final box = await _loopFrameBox(item, artwork, 1);
    return StillStickerExportedLayer(
      item,
      await _paintArtwork(item.layer, image, artwork, box),
    );
  } finally {
    image.dispose();
  }
}

Size _sizeOf(ui.Image image) =>
    Size(image.width.toDouble(), image.height.toDouble());

/// [image] whole, in the middle of a box shaped like [artwork], painted at
/// [box] pixels for [layer].
Future<Uint8List> _paintArtwork(
  Layer layer,
  ui.Image image,
  Size artwork,
  Size box,
) => _paintFrame(
  layer,
  _StickerPaint(
    aspectRatio: artwork.aspectRatio,
    paint: (canvas, size, _) {
      final source = _sizeOf(image);
      final fitted = applyBoxFit(BoxFit.contain, source, size).destination;
      canvas.drawImageRect(
        image,
        ui.Offset.zero & source,
        Alignment.center.inscribe(fitted, ui.Offset.zero & size),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
    },
  ),
  box,
  Duration.zero,
);

/// The frames of the animated [sticker].
///
/// Throws a [StickersUnavailableException] when they cannot be loaded.
Future<List<ui.FrameInfo>> _animatedStickerFrames(StickerData sticker) async {
  try {
    return await loadAnimatedStickerFrames(sticker);
  } catch (error, stackTrace) {
    _logUnavailable(error, stackTrace);
    throw _unavailable({sticker: error});
  }
}

void _logUnavailable(Object error, StackTrace stackTrace) => Log.error(
  'Failed to load an animated sticker for render — the export stops '
  'rather than shipping it standing still',
  name: 'StickerFrames',
  category: LogCategory.video,
  error: error,
  stackTrace: stackTrace,
);

/// What the render fails with when [missing] stickers failed to load, each
/// with the error it failed with. A full disk stops every one of them, and
/// neither trying again nor a still sticker makes room.
VideoRenderFailedException _unavailable(Map<StickerData, Object> missing) {
  for (final error in missing.values) {
    if (isDiskFullFileSystemError(error)) {
      return VideoRenderFailedException.native(error);
    }
  }
  return StickersUnavailableException(
    missing.keys.toList(),
    cause: missing.values.first,
  );
}

/// The pixels each of [frameCount] frames like [artwork] is painted at: as
/// captured, but not past the artwork's own size, which only costs the
/// renderer memory, unless a mask has to keep its edge sharp, and within
/// [stickerFramePixelBudget] for all of them.
Future<Size> _loopFrameBox(
  ExportedLayer item,
  Size artwork,
  int frameCount,
) async {
  final captured =
      _unturnedSize(
        item.logicalSize,
        item.layer.rotation,
        artwork.aspectRatio,
      ) *
      await _capturedPixelRatio(item);
  final box = item.layer.mask == null && captured.width > artwork.width
      ? artwork
      : captured;
  final pixels = box.width * box.height * frameCount;
  return pixels <= stickerFramePixelBudget
      ? box
      : box * math.sqrt(stickerFramePixelBudget / pixels);
}

/// A captured animated sticker that exports as [loop], the images it plays
/// one after the other, again and again, instead of the one still the capture
/// took.
class StickerLoopExportedLayer extends ExportedLayer {
  /// [captured] exporting as [loop].
  StickerLoopExportedLayer(ExportedLayer captured, this.loop)
    : super(
        layer: captured.layer,
        bytes: captured.bytes,
        logicalSize: captured.logicalSize,
        boxSize: captured.boxSize,
      );

  /// The images of one round of the loop, each with how long it shows.
  final List<({Uint8List bytes, Duration duration})> loop;
}

/// A captured animated sticker the user chose to export as its still image.
class StillStickerExportedLayer extends ExportedLayer {
  /// [captured] exporting as the image [bytes] instead of its capture.
  StillStickerExportedLayer(ExportedLayer captured, Uint8List bytes)
    : super(
        layer: captured.layer,
        bytes: bytes,
        logicalSize: captured.logicalSize,
        boxSize: captured.boxSize,
      );
}

/// A captured moving sticker that exports as [stickerFrames], painted for every
/// frame it shows, instead of the one still the capture took.
class StickerFramesExportedLayer extends ExportedLayer {
  /// [captured] exporting as [stickerFrames].
  StickerFramesExportedLayer(ExportedLayer captured, this.stickerFrames)
    : super(
        layer: captured.layer,
        bytes: captured.bytes,
        logicalSize: captured.logicalSize,
        boxSize: captured.boxSize,
        highlightBytes: captured.highlightBytes,
        revealBytes: captured.revealBytes,
      );

  /// The frames the sticker exports as, one after the other.
  final List<ExportedLayerFrame> stickerFrames;

  @override
  List<ExportedLayerFrame> get frames => stickerFrames;
}

/// The time windows of a moving sticker from [start] until [end], or until
/// the video ends when [end] is `null`: one for each of [framesPerSecond]
/// frames a second of the video, each with the time it shows, cut at the
/// sticker's own start and end.
List<({Duration shown, Duration? start, Duration? end})> stickerFrameWindows({
  required Duration? start,
  required Duration? end,
  required Duration editorDuration,
  double framesPerSecond = stickerFramesPerSecond,
}) {
  final from = start ?? Duration.zero;
  final to = end ?? editorDuration;
  // Each frame's own time, rounded to the microsecond. Adding up a rounded
  // step instead falls behind: thirty steps of 33333 µs end short of a
  // second, and the timer read 00:99 on the frame at one second.
  Duration frameTime(int index) => Duration(
    microseconds: (index * Duration.microsecondsPerSecond / framesPerSecond)
        .round(),
  );
  var index =
      (from.inMicroseconds * framesPerSecond / Duration.microsecondsPerSecond)
          .floor();
  while (index > 0 && frameTime(index) > from) {
    index--;
  }
  final windows = <({Duration shown, Duration? start, Duration? end})>[];
  for (; frameTime(index) < to; index++) {
    final shown = frameTime(index);
    final windowEnd = frameTime(index + 1);
    windows.add((
      shown: shown,
      start: shown < from ? start : shown,
      // The last window keeps the layer's own end, which may be "the end of
      // the video".
      end: windowEnd >= to ? end : windowEnd,
    ));
  }
  return windows;
}

/// How many frames a second a moving sticker painted [frame] pixels large
/// that runs for [span] changes: [stickerFramesPerSecond], or fewer when that
/// many frames would hold more than [stickerFramePixelBudget] pixels.
double stickerFramesPerSecondFor({
  required Size frame,
  required Duration span,
}) {
  final pixels = frame.width * frame.height;
  final seconds = span.inMicroseconds / Duration.microsecondsPerSecond;
  if (pixels <= 0 || seconds <= 0) return stickerFramesPerSecond;
  return math.min(
    stickerFramesPerSecond,
    stickerFramePixelBudget / pixels / seconds,
  );
}

Future<List<ExportedLayerFrame>> _framesOf(
  ExportedLayer item,
  _StickerPaint paint,
  Duration editorDuration,
) async {
  final layer = item.layer;
  final pixelRatio = await _capturedPixelRatio(item);
  final box =
      _unturnedSize(item.logicalSize, layer.rotation, paint.aspectRatio) *
      pixelRatio;
  final span =
      (layer.endTime ?? editorDuration) - (layer.startTime ?? Duration.zero);
  final windows = stickerFrameWindows(
    start: layer.startTime,
    end: layer.endTime,
    editorDuration: editorDuration,
    framesPerSecond: stickerFramesPerSecondFor(frame: box, span: span),
  );
  final frames = <ExportedLayerFrame>[];
  for (var i = 0; i < windows.length; i += _paintBatch) {
    frames.addAll(
      await Future.wait([
        for (final window in windows.skip(i).take(_paintBatch))
          _paintFrame(layer, paint, box, window.shown).then(
            (bytes) => ExportedLayerFrame(
              bytes: bytes,
              startTime: window.start,
              endTime: window.end,
            ),
          ),
      ]),
    );
  }
  return frames;
}

/// The sticker's own box, before the layer turned it into [turned].
///
/// The capture reports the box around the turned layer; the sticker's own
/// [aspect] ratio pins down the box it was turned from.
Size _unturnedSize(Size turned, double rotation, double aspect) {
  final cos = math.cos(rotation).abs();
  final sin = math.sin(rotation).abs();
  final width = turned.width / (cos + sin / aspect);
  return Size(width, width / aspect);
}

/// The pixel ratio the layer was captured at, read from its still.
Future<double> _capturedPixelRatio(ExportedLayer item) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(item.bytes);
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  final width = descriptor.width;
  descriptor.dispose();
  buffer.dispose();
  return item.logicalSize.width > 0 ? width / item.logicalSize.width : 1;
}

/// The sticker at the editor time [shown], painted at [box] pixels and
/// finished the way the layer capture finishes a still: masked by a mask
/// that does not change, then turned, flipped and faded.
Future<Uint8List> _paintFrame(
  Layer layer,
  _StickerPaint paint,
  Size box,
  Duration shown,
) async {
  final width = box.width.ceil();
  final height = box.height.ceil();
  final recorder = ui.PictureRecorder();
  paint.paint(
    ui.Canvas(recorder),
    Size(width.toDouble(), height.toDouble()),
    shown,
  );
  final picture = recorder.endRecording();
  var image = await picture.toImage(width, height);
  picture.dispose();

  // A mask that changes over time is drawn by the renderer on every frame
  // (`ExportedLayer.divineShapeMaskForExport`); baked in, its first shape
  // would cut away what a later one shows.
  if (layer.mask case final mask? when !mask.hasKeyframes) {
    final masked = await mask.applyTo(image);
    image.dispose();
    image = masked;
  }

  final turned = layer.rotation != 0 || layer.flipX || layer.flipY;
  final opacity = layer.hasKeyframes ? 1.0 : layer.opacity.clamp(0.0, 1.0);
  if (turned || opacity < 1) {
    final finished = await _turned(image, layer, opacity);
    image.dispose();
    image = finished;
  }

  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return bytes!.buffer.asUint8List();
}

/// [image] turned and flipped like [layer], into the box around the turned
/// image, and drawn at [opacity].
Future<ui.Image> _turned(ui.Image image, Layer layer, double opacity) async {
  final w = image.width.toDouble();
  final h = image.height.toDouble();
  final cos = math.cos(layer.rotation).abs();
  final sin = math.sin(layer.rotation).abs();
  final turnedWidth = w * cos + h * sin;
  final turnedHeight = w * sin + h * cos;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(
    recorder,
    ui.Rect.fromLTWH(0, 0, turnedWidth, turnedHeight),
  )..translate(turnedWidth / 2, turnedHeight / 2);
  if (layer.flipX) canvas.scale(-1, 1);
  if (layer.flipY) canvas.scale(1, -1);
  canvas
    ..rotate(layer.rotation)
    ..translate(-w / 2, -h / 2)
    ..drawImage(
      image,
      ui.Offset.zero,
      ui.Paint()
        ..filterQuality = ui.FilterQuality.high
        // Only the alpha counts when an image is drawn.
        ..color = VineTheme.whiteText.withValues(alpha: opacity),
    );
  final picture = recorder.endRecording();
  final turned = await picture.toImage(
    turnedWidth.ceil(),
    turnedHeight.ceil(),
  );
  picture.dispose();
  return turned;
}
