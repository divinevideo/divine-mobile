// ABOUTME: Outline and shadow controls — a slider and a color row for each —
// ABOUTME: shared by the text editor and the custom caption style (#9558),
// ABOUTME: and the look of a title (neon, glow, glitch, ...) (#11945).

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/text_effects.dart';
import 'package:openvine/models/video_editor/text_look_type.dart';
import 'package:openvine/widgets/video_editor/text_effects_preview_text.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_picker_sheet.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_row.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show TextLayerEffect;

/// Edits the outline and the shadow of a text: each gets a slider for its
/// thickness or strength, where the far left is off, and a color row.
///
/// With [showLook] it starts with the look of the text: a row of looks, each
/// shown on a sample, and a strength slider and a color row for the one in
/// use.
///
/// Place it without horizontal padding around it: the color rows scroll out
/// to the edge of the sheet, and [horizontalPadding] insets everything else.
class TextEffectsControls extends StatelessWidget {
  /// Creates the controls for [effects].
  const TextEffectsControls({
    required this.effects,
    required this.onChanged,
    this.horizontalPadding = 0,
    this.showLook = false,
    super.key,
  });

  /// Whether the look of the text can be picked. Captions have no look.
  final bool showLook;

  /// The sheet margin the labels and sliders are inset by, and the color
  /// rows' tiles line up with.
  final double horizontalPadding;

  /// The outline and shadow shown.
  final TextEffects effects;

  /// Called with the edited effects.
  final ValueChanged<TextEffects> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      spacing: 24,
      children: [
        if (showLook)
          _LookSection(
            horizontalPadding: horizontalPadding,
            effects: effects,
            onChanged: onChanged,
          ),
        _EffectSection(
          horizontalPadding: horizontalPadding,
          title: l10n.videoEditorTextOutline,
          amountLabel: l10n.videoEditorTextOutlineThickness,
          colorLabel: l10n.videoEditorTextOutlineColor,
          amount: effects.outlineThickness,
          color: effects.outlineColor,
          onAmountChanged: (value) =>
              onChanged(effects.copyWith(outlineThickness: value)),
          onColorSelected: (color) =>
              onChanged(effects.withOutlineColor(color)),
        ),
        _EffectSection(
          horizontalPadding: horizontalPadding,
          title: l10n.videoEditorTextShadow,
          amountLabel: l10n.videoEditorTextShadowStrength,
          colorLabel: l10n.videoEditorTextShadowColor,
          amount: effects.shadowStrength,
          color: effects.shadowColor,
          onAmountChanged: (value) =>
              onChanged(effects.copyWith(shadowStrength: value)),
          onColorSelected: (color) => onChanged(effects.withShadowColor(color)),
        ),
      ],
    );
  }
}

class _EffectSection extends StatelessWidget {
  const _EffectSection({
    required this.horizontalPadding,
    required this.title,
    required this.amountLabel,
    required this.colorLabel,
    required this.amount,
    required this.color,
    required this.onAmountChanged,
    required this.onColorSelected,
  });

  /// A section with a slider and no color row.
  const _EffectSection.amountOnly({
    required this.horizontalPadding,
    required this.title,
    required this.amountLabel,
    required this.amount,
    required this.onAmountChanged,
  }) : colorLabel = '',
       color = null,
       onColorSelected = null;

  /// Slider steps; also keeps a value read back from a layer on a step.
  static const _divisions = 20;

  final double horizontalPadding;
  final String title;
  final String amountLabel;
  final String colorLabel;
  final double amount;
  final Color? color;
  final ValueChanged<double> onAmountChanged;
  final ValueChanged<Color>? onColorSelected;

  Future<void> _pickCustom(BuildContext context, Color color) async {
    final picked = await showFullColorPicker(context, initialColor: color);
    if (picked != null) onColorSelected?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    final inset = EdgeInsets.symmetric(horizontal: horizontalPadding);
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Padding(
          padding: inset,
          child: Row(
            children: [
              Expanded(
                // The slider reads its label; a title that only repeats it
                // would be read twice.
                child: ExcludeSemantics(
                  excluding: title == amountLabel,
                  child: Text(
                    title,
                    style: VineTheme.labelMediumFont(
                      color: context.vineColors.secondaryText,
                    ),
                  ),
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  '${(amount * 100).round()}',
                  style: VineTheme.bodyMediumFont(
                    color: context.vineColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: inset,
          child: DivineSlider(
            value: amount,
            divisions: _divisions,
            semanticLabel: amountLabel,
            onChanged: onAmountChanged,
          ),
        ),
        if (color case final color?) ...[
          const SizedBox(height: 12),
          VideoEditorColorRow(
            padding: inset,
            semanticLabel: colorLabel,
            selected: color,
            onSelected: (color) => onColorSelected?.call(color),
            onCustom: () => _pickCustom(context, color),
          ),
        ],
      ],
    );
  }
}

/// The row of looks, and the strength and color of the one in use.
class _LookSection extends StatelessWidget {
  const _LookSection({
    required this.horizontalPadding,
    required this.effects,
    required this.onChanged,
  });

  final double horizontalPadding;
  final TextEffects effects;
  final ValueChanged<TextEffects> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final inset = EdgeInsets.symmetric(horizontal: horizontalPadding);
    final look = effects.look;
    final types = <TextLookType?>[null, ...TextLookType.values];
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Padding(
          padding: inset,
          child: ExcludeSemantics(
            child: Text(
              l10n.videoEditorTextLook,
              style: VineTheme.labelMediumFont(
                color: context.vineColors.secondaryText,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          container: true,
          label: l10n.videoEditorTextLook,
          child: SizedBox(
            height: _LookTile.heightOf(context),
            child: ListView.separated(
              scrollDirection: .horizontal,
              padding: inset,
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
        if (look != null) ...[
          const SizedBox(height: 24),
          if (effects.lookTakesColor)
            _EffectSection(
              horizontalPadding: horizontalPadding,
              title: l10n.videoEditorTextLookStrength,
              amountLabel: l10n.videoEditorTextLookStrength,
              colorLabel: l10n.videoEditorTextLookColor,
              amount: look.intensity,
              color: look.color,
              onAmountChanged: (value) =>
                  onChanged(effects.withLookIntensity(value)),
              onColorSelected: (color) =>
                  onChanged(effects.withLookColor(color)),
            )
          else
            _EffectSection.amountOnly(
              horizontalPadding: horizontalPadding,
              title: l10n.videoEditorTextLookStrength,
              amountLabel: l10n.videoEditorTextLookStrength,
              amount: look.intensity,
              onAmountChanged: (value) =>
                  onChanged(effects.withLookIntensity(value)),
            ),
        ],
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
