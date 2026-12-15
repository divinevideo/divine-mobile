// ABOUTME: Look, outline and shadow controls of a text, a slider and a color
// ABOUTME: row each: tabs of the text editor's style panel (#11945), and the
// ABOUTME: outline and shadow of the custom caption style (#9558).

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/text_effects.dart';
import 'package:openvine/models/video_editor/text_look_type.dart';
import 'package:openvine/widgets/video_editor/text_effects_preview_text.dart';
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

/// Edits the look of a text: a row of looks — none, neon, glow, ... — each
/// shown on a sample, and the strength of the one in use with, for a look
/// that takes one, its color.
///
/// Place it without horizontal padding around it, as [TextEffectsControls].
class TextLookControls extends StatelessWidget {
  /// Creates the look controls for [effects].
  const TextLookControls({
    required this.effects,
    required this.onChanged,
    this.horizontalPadding = 0,
    super.key,
  });

  /// The sheet margin the slider is inset by, and the rows' tiles line up
  /// with.
  final double horizontalPadding;

  /// The look shown.
  final TextEffects effects;

  /// Called with the edited effects.
  final ValueChanged<TextEffects> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final look = effects.look;
    final types = <TextLookType?>[null, ...TextLookType.values];
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      spacing: 16,
      children: [
        Semantics(
          container: true,
          label: l10n.videoEditorTextLook,
          child: SizedBox(
            height: _LookTile.heightOf(context),
            child: ListView.separated(
              scrollDirection: .horizontal,
              padding: .symmetric(horizontal: horizontalPadding),
              itemCount: types.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final type = types[index];
                return _LookTile(
                  // The sample shows each look as it starts out.
                  look: type?.effect(
                    color: type.defaultColor,
                    intensity: TextEffects.defaultAmount,
                  ),
                  label: _lookName(context, type),
                  selected: effects.lookType == type,
                  onTap: () => onChanged(effects.withLookType(type)),
                );
              },
            ),
          ),
        ),
        // A look this version does not offer, such as one of a newer
        // version's in a restored draft, draws nothing here, so the panel
        // treats it as none.
        if (look != null && effects.lookType != null)
          _AmountAndColor(
            horizontalPadding: horizontalPadding,
            label: l10n.videoEditorTextStrength,
            amountLabel: l10n.videoEditorTextLookStrength,
            colorLabel: l10n.videoEditorTextLookColor,
            amount: look.intensity,
            color: effects.lookTakesColor ? look.color : null,
            onAmountChanged: (value) =>
                onChanged(effects.withLookIntensity(value)),
            onColorSelected: (color) => onChanged(effects.withLookColor(color)),
          ),
      ],
    );
  }
}

/// A slider for how much of an effect there is and, when [color] is set, a
/// color row for its color.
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

  /// The color in use, or `null` for an effect without a color row.
  final Color? color;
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
        if (color case final color?)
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
String _lookName(BuildContext context, TextLookType? type) {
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
  };
}

/// A look shown on a sample, with its name beneath, outlined in the accent
/// color when [selected].
class _LookTile extends StatelessWidget {
  const _LookTile({
    required this.look,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  static const double _sampleSize = 56;
  static const double _width = 64;
  static const double _gap = 4;

  static TextStyle _labelStyle({Color? color}) =>
      VineTheme.labelSmallFont(color: color);

  /// The height of the row of tiles: the sample, and the name beneath it at
  /// the text size the system asks for, so a larger size does not cut the
  /// name off.
  static double heightOf(BuildContext context) {
    final style = _labelStyle();
    final lineHeight =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) *
        (style.height ?? 1);
    return _sampleSize + _gap + lineHeight.ceilToDouble();
  }

  final TextLayerEffect? look;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      onTap: onTap,
      child: GestureDetector(
        excludeFromSemantics: true,
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: _width,
          child: Column(
            mainAxisSize: .min,
            spacing: _gap,
            children: [
              Container(
                width: _sampleSize,
                height: _sampleSize,
                decoration: BoxDecoration(
                  // The sample is text over video, so it sits on the text
                  // editor's own backdrop in either appearance.
                  color: VideoEditorConstants.textEditorBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected
                        ? context.vineColors.accentPositive
                        : context.vineColors.outlineMuted,
                    width: 2,
                  ),
                ),
                // The sample only shows the look; the tile reads its name.
                child: ExcludeSemantics(
                  child: Center(child: _LookSample(look: look)),
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: _labelStyle(
                    color: selected
                        ? context.vineColors.primaryText
                        : context.vineColors.secondaryText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Aa" in white with [look] on it, still: an animated look shows its still
/// frame, and the wave stays straight.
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
