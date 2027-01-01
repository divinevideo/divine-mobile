import 'dart:typed_data';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';
import 'package:openvine/constants/video_editor_timeline_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/timeline_overlay_item.dart';
import 'package:openvine/models/video_editor/audio_fade.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/editor_censor_area.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_editor/sticker_card_layer.dart';
import 'package:openvine/models/video_editor/sticker_group.dart';
import 'package:openvine/models/video_editor/watermark_layer.dart';
import 'package:openvine/utils/editor_draw_brushes.dart';
import 'package:openvine/widgets/stereo_waveform_painter.dart';
import 'package:openvine/widgets/video_editor/detached_clip/detached_clip_strip_thumbnails.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_censor_tools.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effects_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/info_sticker/info_sticker_labels.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_labels.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show VideoSpeedRamp;

/// Multi-select visual state for an overlay tile while the timeline is in
/// draw-layer multi-select mode.
enum OverlayMultiSelectState {
  /// Not in multi-select mode — render the tile normally.
  none,

  /// In multi-select mode; this item cannot be combined (dimmed, not tappable).
  disabled,

  /// In multi-select mode; combinable but not currently selected.
  unselected,

  /// In multi-select mode; selected for combining.
  selected,
}

/// The name [item] is shown and announced by: an effect, and whether it
/// fires on the beat, and a hidden area in the user's language, every other
/// item by its own label.
///
/// Only for a build method: the catalog that names a loaded effect can arrive
/// after the timeline shows.
String timelineOverlayItemLabel(
  BuildContext context,
  TimelineOverlayItem item,
) {
  final layer = item.layer;
  if (item.type == .effect) {
    final type = item.effectType;
    if (type != null && (type.isRemoteLook || type.isRemoteShader)) {
      context.select((EffectCatalogCubit cubit) => cubit.state.catalog);
    }
    final name = videoEffectLabel(context, item.effectType);
    return item.effectOnBeat
        ? context.l10n.videoEditorEffectOnBeatLabel(name)
        : name;
  }
  if (layer is PaintLayer && layer.isCensor) {
    return censorToolLabel(
      context,
      isPixelateCensorLayer(layer) ? .pixelate : .blur,
    );
  }
  if (_stickerGroupOf(layer) case final group?) {
    return context.l10n.videoEditorStickerGroupLabel(group.stickerCount);
  }
  if (_isAudioVisualizer(layer)) {
    return context.l10n.videoEditorAudioVisualizerLabel;
  }
  final info = layer == null ? null : InfoStickerData.of(layer);
  if (info != null) {
    return context.l10n.infoStickerKindLabel(info.kind);
  }
  final social = layer == null ? null : SocialStickerData.of(layer);
  if (social != null) {
    return context.l10n.socialStickerKindLabel(social.kind);
  }
  if (layer != null && WatermarkLayerData.of(layer) != null) {
    return context.l10n.videoEditorWatermarkLabel;
  }
  return item.label;
}

/// The contrast a text label needs against what is behind it (WCAG AA).
const double _minTextContrast = 4.5;

/// The tile behind a text that has no background of its own.
///
/// The timeline sits on [ground], which is dark in Dark appearance and
/// off-white in Light, so the tile stays clear while [text] reads on it and
/// otherwise turns white or dark green, whichever [text] reads better on.
Color _textTileBackground(Color text, {required Color ground}) {
  if (_contrastRatio(text, ground) >= _minTextContrast) {
    return VineTheme.transparent;
  }
  return _contrastRatio(text, VineTheme.whiteText) >=
          _contrastRatio(text, VineTheme.onPrimaryButton)
      ? VineTheme.whiteText
      : VineTheme.onPrimaryButton;
}

/// The WCAG contrast ratio between [a] and [b], from 1 to 21.
double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (lighter, darker) = la > lb ? (la, lb) : (lb, la);
  return (lighter + 0.05) / (darker + 0.05);
}

/// The combined stickers [layer] shows, or `null` for any other layer.
StickerGroupData? _stickerGroupOf(Layer? layer) => layer is WidgetLayer
    ? StickerGroupData.fromMeta(layer.exportConfigs.meta ?? layer.meta)
    : null;

/// Visual representation of a single overlay item.
class TimelineOverlayItemTile extends StatelessWidget {
  const TimelineOverlayItemTile({
    required this.item,
    required this.width,
    required this.height,
    required this.color,
    super.key,
    this.isDragging = false,
    this.isSelected = false,
    this.multiSelectState = OverlayMultiSelectState.none,
  });

  final TimelineOverlayItem item;
  final double width;
  final double height;
  final Color color;
  final bool isDragging;
  final bool isSelected;

  /// Selection state while the timeline is in draw-layer multi-select mode.
  final OverlayMultiSelectState multiSelectState;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final radius = BorderRadius.circular(TimelineConstants.thumbnailRadius);
    final animDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 150);

    final Color backgroundColor;
    final Color foregroundColor;
    String? fontFamily;
    final layer = item.layer;
    final censorLayer = layer is PaintLayer && layer.isCensor ? layer : null;

    switch (item.layer) {
      case PaintLayer(isCensor: true):
        // A hidden area has no color of its own.
        foregroundColor = VineTheme.whiteText;
        backgroundColor = color;

      case final TextLayer layer:
        foregroundColor = layer.color;
        backgroundColor = layer.background.a == 0
            ? _textTileBackground(
                layer.color,
                ground: context.vineColors.surfaceContainerHigh,
              )
            : layer.background;
        fontFamily = layer.textStyle?.fontFamily;

      case final PaintLayer layer:
        foregroundColor = layer.item.color;
        // Pick a contrasting background so paint strokes stay visible.
        backgroundColor = layer.item.color.computeLuminance() > 0.5
            ? VineTheme.onPrimaryButton
            : VineTheme.whiteText;

      default:
        // Sound items use the violet palette from the Figma spec;
        // other overlay types fall back to the strip color.
        if (item.type == .sound) {
          foregroundColor = VineTheme.accentVioletVariant;
        } else {
          foregroundColor = VineTheme.whiteText;
        }
        backgroundColor = color;
    }

    final tile = SizedBox(
      width: width,
      height: height - TimelineConstants.overlayRowGap,
      child: AnimatedContainer(
        duration: animDuration,
        decoration: BoxDecoration(
          boxShadow: isDragging
              ? const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        foregroundDecoration: isDragging
            ? BoxDecoration(
                borderRadius: radius,
                border: .all(color: VineTheme.whiteText, width: 1.5),
              )
            : null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: isSelected ? .circular(0) : radius,
          ),
          child: ClipRRect(
            borderRadius: isSelected ? .zero : radius,
            child: item.type == .sound && item.fadeOut > Duration.zero
                ? _FadingOutSoundContent(item: item, color: foregroundColor)
                : item.type == .sound
                ? _SoundContent(
                    soundId: item.id,
                    label: item.label,
                    color: foregroundColor,
                    currentDuration: item.duration,
                    sourceDuration: item.sourceDuration,
                    startOffset: item.startOffset,
                    leftChannel: item.waveformLeftChannel,
                    rightChannel: item.waveformRightChannel,
                    fadeIn: item.fadeIn,
                    playbackSpeed: item.playbackSpeed,
                    speedRamp: item.speedRamp,
                  )
                : _isDetachedClip(item.layer)
                ? _DetachedClipContent(item: item)
                : Align(
                    alignment: .centerLeft,
                    child: Padding(
                      padding: const .symmetric(horizontal: 6),
                      child: censorLayer != null
                          ? _CensorAreaContent(
                              layer: censorLayer,
                              label: timelineOverlayItemLabel(context, item),
                              color: foregroundColor,
                            )
                          : item.layer is PaintLayer
                          ? _PaintPreview(layer: item.layer! as PaintLayer)
                          : _isAudioVisualizer(item.layer)
                          ? _AudioVisualizerContent(
                              label: timelineOverlayItemLabel(context, item),
                              color: foregroundColor,
                            )
                          : item.layer is WidgetLayer
                          ? _StickerPreview(item: item)
                          : Text(
                              timelineOverlayItemLabel(context, item),
                              style: VineTheme.labelMediumFont(
                                color: foregroundColor,
                              ).copyWith(fontFamily: fontFamily),
                              maxLines: 1,
                              overflow: .ellipsis,
                            ),
                    ),
                  ),
          ),
        ),
      ),
    );

    if (multiSelectState == OverlayMultiSelectState.none) return tile;

    return Stack(
      fit: StackFit.passthrough,
      children: [
        tile,
        Positioned.fill(
          child: _OverlaySelectionOverlay(
            state: multiSelectState,
            radius: radius,
          ),
        ),
      ],
    );
  }
}

/// Foreground overlay drawn on an overlay tile while multi-selecting draw
/// layers: a primary border + check badge for the selected tile, a translucent
/// dim scrim for combinable-but-unselected tiles, and a heavier scrim for tiles
/// that cannot be combined.
class _OverlaySelectionOverlay extends StatelessWidget {
  const _OverlaySelectionOverlay({required this.state, required this.radius});

  final OverlayMultiSelectState state;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case OverlayMultiSelectState.none:
        return const SizedBox.shrink();
      case OverlayMultiSelectState.disabled:
        return DecoratedBox(
          decoration: BoxDecoration(
            color: context.vineColors.surfaceContainerHigh.withValues(
              alpha: 0.6,
            ),
            borderRadius: radius,
          ),
        );
      case OverlayMultiSelectState.unselected:
        return DecoratedBox(
          decoration: BoxDecoration(
            color: context.vineColors.surfaceContainerHigh.withValues(
              alpha: 0.35,
            ),
            borderRadius: radius,
          ),
        );
      case OverlayMultiSelectState.selected:
        return Stack(
          fit: StackFit.passthrough,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: VineTheme.primary, width: 2),
                borderRadius: radius,
              ),
            ),
            const Positioned(
              top: 4,
              right: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: VineTheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: EdgeInsets.all(2),
                  child: DivineIcon(
                    icon: .check,
                    size: 12,
                    color: VineTheme.onPrimary,
                  ),
                ),
              ),
            ),
          ],
        );
    }
  }
}

/// Renders a live preview of paint strokes inside the timeline tile.
class _PaintPreview extends StatelessWidget {
  const _PaintPreview({required this.layer});

  final PaintLayer layer;

  @override
  Widget build(BuildContext context) {
    // A merged draw layer holds several strokes; stack every item so the
    // preview matches the canvas instead of showing only the first stroke.
    return FittedBox(
      child: Stack(
        children: [
          for (final item in layer.items)
            CustomPaint(
              size: layer.size,
              painter: DrawPaintItem(
                item: item,
                scale: layer.scale,
                paintEditorConfigs: EditorDrawBrushes.paintEditorConfigs,
              ),
            ),
        ],
      ),
    );
  }
}

/// An area hidden behind a blur or pixelation: its icon and name. Its stroke
/// is a rectangle with nothing to draw, which [_PaintPreview] cannot show.
class _CensorAreaContent extends StatelessWidget {
  const _CensorAreaContent({
    required this.layer,
    required this.label,
    required this.color,
  });

  final PaintLayer layer;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      spacing: 4,
      children: [
        DivineIcon(
          icon: isPixelateCensorLayer(layer) ? .gridNine : .dropHalf,
          size: 16,
          color: color,
        ),
        Flexible(
          child: Text(
            label,
            style: VineTheme.labelMediumFont(color: color),
            maxLines: 1,
            overflow: .ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Whether [layer] is an audio visualizer.
bool _isAudioVisualizer(Layer? layer) =>
    layer != null && AudioVisualizerLayerData.isAudioVisualizerLayer(layer);

/// An audio visualizer's row: its icon and name.
///
/// The layer's widget repaints with every frame of the playhead, so it is not
/// mounted in a bar a few pixels tall.
class _AudioVisualizerContent extends StatelessWidget {
  const _AudioVisualizerContent({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      spacing: 4,
      children: [
        DivineIcon(icon: .equalizer, size: 16, color: color),
        Flexible(
          child: Text(
            label,
            style: VineTheme.labelMediumFont(color: color),
            maxLines: 1,
            overflow: .ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Whether [layer] is a clip detached onto the canvas.
bool _isDetachedClip(Layer? layer) =>
    layer != null && DetachedClipLayerData.isDetachedClipLayer(layer);

/// A detached clip's row: nothing but its own frames.
///
/// The layer's widget is a live video player, so it is deliberately *not*
/// mounted here — that would open a second decoder for a bar a few pixels tall.
/// The frames come from a strip of their own instead.
///
/// No caption over them: the frames say what the clip is, and a label would
/// only cover the thing it describes. Every other row type is announced by its
/// visible text though, so the name lives on as a semantic label — without it
/// this row would be the one a screen reader passes over in silence.
class _DetachedClipContent extends StatelessWidget {
  const _DetachedClipContent({required this.item});

  final TimelineOverlayItem item;

  @override
  Widget build(BuildContext context) {
    final meta = DetachedClipLayerData.metaOf(item.layer!);
    return Semantics(
      label: context.l10n.videoEditorDetachedClipLabel,
      child: meta == null
          ? const SizedBox.expand()
          : DetachedClipStripThumbnails(meta: meta),
    );
  }
}

class _StickerPreview extends StatelessWidget {
  const _StickerPreview({required this.item});

  final TimelineOverlayItem item;

  @override
  Widget build(BuildContext context) {
    final layer = item.layer as WidgetLayer?;

    StickerData? sticker;
    if (layer?.meta != null && _stickerGroupOf(layer) == null) {
      try {
        sticker = StickerData.fromJson(layer!.meta!);
      } catch (_) {
        // Non-sticker WidgetLayer — fall back to item.label below.
      }
    }

    final label = sticker != null
        ? sticker.layerName(
            Localizations.localeOf(context).languageCode,
            packDisplayName: _packDisplayName(context, sticker),
          )
        : timelineOverlayItemLabel(context, item);

    return OverflowBox(
      maxWidth: double.infinity,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: .min,
        children: [
          // A sticker card lays out at its own size; the bar is far smaller
          // than that, so it is scaled down with room around it. A long one
          // is held to a sample's width, so its name stays in view.
          if (layer != null && isStickerCardLayer(layer))
            Padding(
              padding: const .fromLTRB(2, 4, 8, 4),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: FittedBox(child: layer.widget),
              ),
            )
          else if (layer != null)
            layer.widget,
          Text(
            label,
            style: VineTheme.labelMediumFont(
              color: VineTheme.accentVioletVariant,
            ),
            maxLines: 1,
          ),
        ],
      ),
    );
  }

  /// Resolves the localized pack name shown after the description.
  ///
  /// The bundled "Divine Originals" pack is translated through app
  /// localizations — the same key the picker header uses — so the strip
  /// label matches it across locales. It is empty for the supporter packs,
  /// whose sticker names already start with the pack.
  String _packDisplayName(BuildContext context, StickerData sticker) {
    if (sticker.packData.packId == StickerPackData.fallback.packId) {
      return context.l10n.videoEditorStickersDivineOriginals;
    }
    return '';
  }
}

/// A sound that fades out, whose ramp ends where the preview and export stop
/// it: the end of the rendered video when that cuts the sound short.
class _FadingOutSoundContent extends StatelessWidget {
  const _FadingOutSoundContent({required this.item, required this.color});

  final TimelineOverlayItem item;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final outputEnd = context.select(
      (ClipEditorBloc bloc) => renderedAudioEnd(
        bloc.state.clips,
        maxOutputDuration: bloc.state.maxOutputDuration,
      ),
    );
    final end = fadedSoundEnd(
      startTime: item.startTime,
      endTime: item.endTime,
      fadeOut: item.fadeOut,
      outputEnd: outputEnd,
    );
    return _SoundContent(
      soundId: item.id,
      label: item.label,
      color: color,
      currentDuration: item.duration,
      sourceDuration: item.sourceDuration,
      startOffset: item.startOffset,
      leftChannel: item.waveformLeftChannel,
      rightChannel: item.waveformRightChannel,
      fadeIn: item.fadeIn,
      fadeOut: item.fadeOut,
      audibleDuration: end < item.endTime ? end - item.startTime : null,
      playbackSpeed: item.playbackSpeed,
      speedRamp: item.speedRamp,
    );
  }
}

/// Sound-item content: label text at top, waveform bars at bottom.
///
/// The waveform shows the source samples windowed to
/// `[startOffset, startOffset + currentDuration * playbackSpeed]`, the stretch
/// of the sound the item plays, spread along [speedRamp] when it has one. Left-trimming advances
/// [startOffset], scrolling the trimmed-away head out of view instead of
/// clipping the tail — so the visible waveform matches what actually plays.
class _SoundContent extends StatelessWidget {
  const _SoundContent({
    required this.soundId,
    required this.label,
    required this.color,
    required this.currentDuration,
    this.sourceDuration,
    this.startOffset = Duration.zero,
    this.leftChannel,
    this.rightChannel,
    this.fadeIn = Duration.zero,
    this.fadeOut = Duration.zero,
    this.audibleDuration,
    this.playbackSpeed = 1,
    this.speedRamp,
  });

  /// Id of the sound, which the lock badge checks the clips against.
  final String soundId;

  final String label;
  final Color color;

  /// Visible span of the item on the timeline (`endTime - startTime`).
  final Duration currentDuration;

  /// Full duration of the underlying audio source, or `null` if unknown.
  final Duration? sourceDuration;

  /// Offset into the audio source where the visible segment begins.
  final Duration startOffset;

  final Float32List? leftChannel;
  final Float32List? rightChannel;

  /// The sound's fade in and out, drawn as a ramp on the waveform.
  final Duration fadeIn;
  final Duration fadeOut;

  /// How long the sound sounds when the rendered video cuts it short.
  final Duration? audibleDuration;

  /// How many seconds of the source play per second of [currentDuration].
  final double playbackSpeed;

  /// The curve the item plays along over its whole window, instead of
  /// [playbackSpeed]; `null` at a constant speed.
  final VideoSpeedRamp? speedRamp;

  @override
  Widget build(BuildContext context) {
    // The painter maps samples against the full-source duration, then windows
    // them to the stretch of the source the item plays. When the source
    // duration is unknown there's no basis to resolve the offset against, so
    // fall back to treating that stretch as the whole source.
    final playedSource =
        currentDuration * (speedRamp?.averageSpeed ?? playbackSpeed);
    final hasSourceDuration =
        sourceDuration != null && sourceDuration! > Duration.zero;
    final audioDuration = hasSourceDuration ? sourceDuration! : playedSource;
    final effectiveOffset = hasSourceDuration ? startOffset : Duration.zero;

    return Padding(
      padding: const .fromLTRB(0, 8, 0, 4),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 4,
        children: [
          Padding(
            padding: const .symmetric(horizontal: 8),
            child: Row(
              spacing: 4,
              children: [
                _SoundLockBadge(soundId: soundId, color: color),
                Expanded(
                  child: Text(
                    label,
                    style: VineTheme.labelMediumFont(color: color),
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size.infinite,
                painter: StereoWaveformPainter(
                  leftChannel: leftChannel ?? Float32List(0),
                  rightChannel: rightChannel,
                  progress: 1,
                  activeColor: VineTheme.accentPurple,
                  inactiveColor: VineTheme.accentPurple,
                  audioDuration: audioDuration,
                  maxDuration: playedSource,
                  startOffset: effectiveOffset,
                  barWidth: TimelineConstants.soundWaveformBarWidth,
                  fadeIn: fadeIn,
                  fadeOut: fadeOut,
                  audibleDuration: audibleDuration,
                  playbackSpeed: playbackSpeed,
                  speedRamp: speedRamp,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A lock before a sound's label while the clips are locked to its length,
/// so trimming a clip and seeing the others move has a visible cause.
class _SoundLockBadge extends StatelessWidget {
  const _SoundLockBadge({required this.soundId, required this.color});

  final String soundId;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isLocked = context.select(
      (ClipEditorBloc bloc) =>
          bloc.state.soundLock?.soundId == soundId &&
          bloc.state.isLockedToSound,
    );
    if (!isLocked) return const SizedBox.shrink();
    return Semantics(
      label: context.l10n.videoEditorSoundLockedSemanticLabel,
      child: DivineIcon(icon: .lockSimple, size: 14, color: color),
    );
  }
}
