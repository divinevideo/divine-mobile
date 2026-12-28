// ABOUTME: Text effect tiles, plus outline and shadow controls shared by the
// ABOUTME: text editor and the custom caption style.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/text_effects.dart';
import 'package:openvine/models/video_editor/text_look_type.dart';
import 'package:openvine/widgets/video_editor/text_effects_preview_text.dart';
import 'package:openvine/widgets/video_editor/video_editor_category_picker.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_picker_sheet.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_row.dart';
import 'package:openvine/widgets/video_editor/video_editor_slider_row.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show TextLayerEffect;

/// Edits the outline and the shadow of a text, one under the other: each gets
/// a slider for its thickness or strength, where the far left is off, and a
/// color row.
///
/// Place it without horizontal padding around it: the color rows scroll out
/// to the edge of the sheet, and [horizontalPadding] insets everything else.
class TextEffectsControls extends StatelessWidget {
  /// Creates the controls for [effects].
  const TextEffectsControls({
    required this.effects,
    required this.onChanged,
    this.horizontalPadding = 0,
    super.key,
  });

  /// The sheet margin the sliders are inset by, and the color rows' tiles
  /// line up with.
  final double horizontalPadding;

  /// The outline and shadow shown.
  final TextEffects effects;

  /// Called with the edited effects.
  final ValueChanged<TextEffects> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      spacing: 16,
      children: [
        TextOutlineControls(
          horizontalPadding: horizontalPadding,
          label: l10n.videoEditorTextOutline,
          effects: effects,
          onChanged: onChanged,
        ),
        TextShadowControls(
          horizontalPadding: horizontalPadding,
          label: l10n.videoEditorTextShadow,
          effects: effects,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// Edits the outline of a text: a thickness slider, where the far left is
/// off, and a color row.
///
/// Place it without horizontal padding around it, as [TextEffectsControls].
class TextOutlineControls extends StatelessWidget {
  /// Creates the outline controls for [effects].
  const TextOutlineControls({
    required this.effects,
    required this.onChanged,
    this.horizontalPadding = 0,
    this.label,
    super.key,
  });

  /// The sheet margin the slider is inset by, and the color row's tiles line
  /// up with.
  final double horizontalPadding;

  /// The name in front of the slider; "Thickness" by default, for a place
  /// that already says it is the outline.
  final String? label;

  /// The outline shown.
  final TextEffects effects;

  /// Called with the edited effects.
  final ValueChanged<TextEffects> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _AmountAndColor(
      horizontalPadding: horizontalPadding,
      label: label ?? l10n.videoEditorTextThickness,
      amountLabel: l10n.videoEditorTextOutlineThickness,
      colorLabel: l10n.videoEditorTextOutlineColor,
      amount: effects.outlineThickness,
      color: effects.outlineColor,
      onAmountChanged: (value) =>
          onChanged(effects.copyWith(outlineThickness: value)),
      onColorSelected: (color) => onChanged(effects.withOutlineColor(color)),
    );
  }
}

/// Edits the shadow of a text: a strength slider, where the far left is off,
/// and a color row.
///
/// Place it without horizontal padding around it, as [TextEffectsControls].
class TextShadowControls extends StatelessWidget {
  /// Creates the shadow controls for [effects].
  const TextShadowControls({
    required this.effects,
    required this.onChanged,
    this.horizontalPadding = 0,
    this.label,
    super.key,
  });

  /// The sheet margin the slider is inset by, and the color row's tiles line
  /// up with.
  final double horizontalPadding;

  /// The name in front of the slider; "Strength" by default, for a place
  /// that already says it is the shadow.
  final String? label;

  /// The shadow shown.
  final TextEffects effects;

  /// Called with the edited effects.
  final ValueChanged<TextEffects> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _AmountAndColor(
      horizontalPadding: horizontalPadding,
      label: label ?? l10n.videoEditorTextStrength,
      amountLabel: l10n.videoEditorTextShadowStrength,
      colorLabel: l10n.videoEditorTextShadowColor,
      amount: effects.shadowStrength,
      color: effects.shadowColor,
      onAmountChanged: (value) =>
          onChanged(effects.copyWith(shadowStrength: value)),
      onColorSelected: (color) => onChanged(effects.withShadowColor(color)),
    );
  }
}

/// The text effects picker. The enclosing style panel scrolls the grid.
class TextLookControls extends StatelessWidget {
  /// Creates the look controls for [effects].
  const TextLookControls({
    required this.effects,
    required this.onChanged,
    this.horizontalPadding = 0,
    super.key,
  });

  /// The margin around the grid.
  final double horizontalPadding;

  /// The look shown.
  final TextEffects effects;

  /// Called when a tile is picked.
  final ValueChanged<TextEffects> onChanged;

  @override
  Widget build(BuildContext context) {
    const types = <TextLookType?>[null, ...TextLookType.values];
    final selected = effects.lookType;
    return Semantics(
      container: true,
      label: context.l10n.videoEditorTextLook,
      child: LayoutBuilder(
        builder: (context, constraints) => GridView.builder(
          primary: false,
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          padding: .symmetric(horizontal: horizontalPadding),
          gridDelegate: VideoEditorCategoryPickerTile.grid(
            columns: VideoEditorCategoryPickerTile.columnsFor(
              constraints.maxWidth - 2 * horizontalPadding,
            ),
            rowExtent: VideoEditorCategoryPickerTile.rowExtent(
              MediaQuery.textScalerOf(context),
              context.vineColors,
            ),
          ),
          itemCount: types.length,
          itemBuilder: (context, index) {
            final type = types[index];
            return VideoEditorCategoryPickerTile(
              label: textLookLabel(context, type),
              isSelected: selected == type,
              onTap: () => onChanged(effects.withLookType(type)),
              preview: ExcludeSemantics(
                child: ColoredBox(
                  color: VideoEditorConstants.textEditorBackground,
                  child: Center(
                    child: _LookSample(
                      look: type?.effect(
                        color: type.defaultColor,
                        intensity: TextEffects.defaultAmount,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A slider for how much of an effect there is and a row for its color.
class _AmountAndColor extends StatelessWidget {
  const _AmountAndColor({
    required this.horizontalPadding,
    required this.label,
    required this.amountLabel,
    required this.colorLabel,
    required this.amount,
    required this.color,
    required this.onAmountChanged,
    required this.onColorSelected,
  });

  /// Slider steps; also keeps a value read back from a layer on a step.
  static const _divisions = 20;

  final double horizontalPadding;

  /// The name shown in front of the slider.
  final String label;

  /// The slider's full name, for screen readers.
  final String amountLabel;
  final String colorLabel;
  final double amount;

  final Color color;
  final ValueChanged<double> onAmountChanged;
  final ValueChanged<Color> onColorSelected;

  Future<void> _pickCustom(BuildContext context, Color color) async {
    final picked = await showFullColorPicker(context, initialColor: color);
    if (picked != null) onColorSelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    final inset = EdgeInsets.symmetric(horizontal: horizontalPadding);
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      spacing: 8,
      children: [
        Padding(
          padding: inset,
          child: VideoEditorSliderRow(
            label: label,
            semanticLabel: amountLabel,
            value: amount,
            divisions: _divisions,
            valueLabel: (value) => '${(value * 100).round()}',
            onChanged: onAmountChanged,
          ),
        ),
        VideoEditorColorRow(
          padding: inset,
          semanticLabel: colorLabel,
          selected: color,
          onSelected: onColorSelected,
          onCustom: () => _pickCustom(context, color),
        ),
      ],
    );
  }
}

/// The name of the look of [type], or of no look when it is `null`.
String textLookLabel(BuildContext context, TextLookType? type) {
  final l10n = context.l10n;
  return switch (type) {
    null => l10n.videoEditorEffectNone,
    TextLookType.neon => l10n.videoEditorCaptionsPresetNeon,
    TextLookType.glow => l10n.videoEditorEffectGlow,
    TextLookType.block => l10n.videoEditorTextLookBlock,
    TextLookType.rgbSplit => l10n.videoEditorEffectRgbSplit,
    TextLookType.glitch => l10n.videoEditorEffectGlitch,
    TextLookType.shine => l10n.videoEditorTextLookShine,
    TextLookType.hollow => l10n.videoEditorTextLookHollow,
    TextLookType.echo => l10n.videoEditorEffectEcho,
    TextLookType.chrome => l10n.videoEditorTextLookChrome,
    TextLookType.wave => l10n.videoEditorEffectWave,
    TextLookType.rainbow => l10n.videoEditorTextGradientRainbow,
    TextLookType.breathe => l10n.videoEditorTextLookBreathe,
    TextLookType.flicker => l10n.videoEditorEffectSettingFlicker,
    TextLookType.eclipse => l10n.videoEditorTextLookEclipse,
    TextLookType.hologram => l10n.videoEditorEffectHologram,
    TextLookType.fire => l10n.videoEditorTextLookOnFire,
    TextLookType.gold => l10n.videoEditorTextLookGold,
    TextLookType.fillUp => l10n.videoEditorTextLookFillUp,
    TextLookType.drip => l10n.videoEditorTextLookDrip,
    TextLookType.pixel => l10n.videoEditorTextLookPixel,
    TextLookType.comic => l10n.videoEditorEffectComic,
    TextLookType.vhs => l10n.videoEditorEffectVhs,
    TextLookType.jelly => l10n.videoEditorTextLookJelly,
    TextLookType.underwater => l10n.videoEditorVoiceEffectUnderwater,
    TextLookType.zoomTrail => l10n.videoEditorTextLookZoomTrail,
    TextLookType.snowedIn => l10n.videoEditorTextLookSnowedIn,
    TextLookType.dancing => l10n.videoEditorTextLookDancing,
    TextLookType.glass => l10n.videoEditorInfoStickerStyleGlass,
    TextLookType.marker => l10n.videoEditorCaptionsPresetHighlighter,
    TextLookType.scramble => l10n.videoEditorTextLookScramble,
    TextLookType.lava => l10n.videoEditorTextLookLava,
    TextLookType.codeRain => l10n.videoEditorTextLookCodeRain,
    TextLookType.laser => l10n.videoEditorEffectLaser,
    TextLookType.spotlight => l10n.videoEditorEffectSpotlight,
    TextLookType.splitFlap => l10n.videoEditorTextLookSplitFlap,
    TextLookType.earthquake => l10n.videoEditorTextLookEarthquake,
    TextLookType.shatter => l10n.videoEditorTextLookShatter,
    TextLookType.coinFlip => l10n.videoEditorTextLookCoinFlip,
    TextLookType.domino => l10n.videoEditorTextLookDomino,
    TextLookType.onStrings => l10n.videoEditorTextLookOnStrings,
    TextLookType.ransomNote => l10n.videoEditorTextLookRansomNote,
    TextLookType.magnifier => l10n.videoEditorTextLookMagnifier,
    TextLookType.leopard => l10n.videoEditorTextLookLeopard,
    TextLookType.discoBall => l10n.videoEditorTextLookDiscoBall,
    TextLookType.bricks => l10n.videoEditorEffectBricks,
    TextLookType.watercolor => l10n.videoEditorEffectWatercolor,
    TextLookType.sprayPaint => l10n.videoEditorTextLookSprayPaint,
    TextLookType.synthwave => l10n.videoEditorTextLookSynthwave,
    TextLookType.tumble => l10n.videoEditorTextLookTumble,
    TextLookType.blownAway => l10n.videoEditorTextLookBlownAway,
    TextLookType.googlyEyes => l10n.videoEditorTextLookGooglyEyes,
    TextLookType.littleLegs => l10n.videoEditorTextLookLittleLegs,
    TextLookType.redacted => l10n.videoEditorTextLookRedacted,
    TextLookType.clouds => l10n.videoEditorTextLookClouds,
    TextLookType.wordTiles => l10n.videoEditorTextLookWordTiles,
    TextLookType.sparkler => l10n.videoEditorTextLookSparkler,
    TextLookType.contourLines => l10n.videoEditorTextLookContourLines,
    TextLookType.slotMachine => l10n.videoEditorTextLookSlotMachine,
    TextLookType.popcorn => l10n.videoEditorTextLookPopcorn,
    TextLookType.whirlwind => l10n.videoEditorTextLookWhirlwind,
    TextLookType.parachutes => l10n.videoEditorTextLookParachutes,
  };
}

/// "Aa" in white with [look] on it, still: an animated look shows its still
/// frame.
class _LookSample extends StatelessWidget {
  const _LookSample({required this.look});

  final TextLayerEffect? look;

  @override
  Widget build(BuildContext context) {
    // A fixed sample on a fixed tile, so it ignores the system text size.
    return MediaQuery.withNoTextScaling(
      child: TextEffectsPreviewText(
        'Aa',
        style: VineTheme.titleLargeFont(color: VineTheme.whiteText),
        effects: TextEffects(look: look),
      ),
    );
  }
}
