// ABOUTME: Grid for picking the caption style: CC only, Custom (opens the
// ABOUTME: style editor), Saved (the user's styles) and the built-in presets.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/caption_preview_cues.dart';
import 'package:openvine/models/video_editor/caption_style.dart';
import 'package:openvine/models/video_editor/caption_style_preset.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/caption_style_preview.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_caption_custom_style_sheet.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_saved_caption_styles_sheet.dart';

/// How many tiles lead the presets: CC only, Custom and Saved.
const _leadingTiles = 3;

/// The preset a grid tile shows, or null for the leading tiles.
///
/// CC only, Custom and Saved come first, so a preset sits that many places
/// after its own index. Exposed so that offset has a test: drawing a tile
/// needs real Google Fonts, which unit tests do not have.
@visibleForTesting
CaptionStylePreset? presetAtGridIndex(int index) => index < _leadingTiles
    ? null
    : CaptionStylePreset.presets[index - _leadingTiles];

/// The chosen look of the captions: none, a built-in preset or a user-defined
/// custom style.
sealed class CaptionStyleSelection {
  const CaptionStyleSelection();
}

/// No style was chosen: the captions stay out of the video.
class CaptionCcOnlySelection extends CaptionStyleSelection {
  /// Creates the selection.
  const CaptionCcOnlySelection();
}

/// A built-in preset was chosen.
class CaptionPresetSelection extends CaptionStyleSelection {
  /// Creates a preset selection.
  const CaptionPresetSelection(this.presetId);

  /// The chosen preset id.
  final String presetId;
}

/// A user-defined custom style was chosen.
class CaptionCustomSelection extends CaptionStyleSelection {
  /// Creates a custom selection.
  const CaptionCustomSelection(this.style);

  /// The chosen custom style.
  final CaptionCustomStyle style;
}

/// Resolves the localized display name of the preset with [presetId].
String captionPresetDisplayName(AppLocalizations l10n, String presetId) =>
    switch (presetId) {
      'karaoke' => l10n.videoEditorCaptionsPresetKaraoke,
      'outline' => l10n.videoEditorCaptionsPresetOutline,
      'spotlight' => l10n.videoEditorCaptionsPresetSpotlight,
      'hype' => l10n.videoEditorCaptionsPresetHype,
      'wordBox' => l10n.videoEditorCaptionsPresetWordBox,
      'wordPop' => l10n.videoEditorCaptionsPresetWordPop,
      'underline' => l10n.videoEditorTextUnderline,
      'singAlong' => l10n.videoEditorCaptionsPresetSingAlong,
      'teleprompter' => l10n.videoEditorCaptionsPresetTeleprompter,
      'wordByWord' => l10n.videoEditorLayerAnimationWordByWord,
      'oneWord' => l10n.videoEditorCaptionsPresetOneWord,
      'typing' => l10n.videoEditorCaptionsPresetTyping,
      'minimal' => l10n.videoEditorCaptionsPresetMinimal,
      'highlighter' => l10n.videoEditorCaptionsPresetHighlighter,
      'glow' => l10n.videoEditorCaptionsPresetGlow,
      'comic' => l10n.videoEditorCaptionsPresetComic,
      'candy' => l10n.videoEditorCaptionsPresetCandy,
      'arcade' => l10n.videoEditorCaptionsPresetArcade,
      'cinema' => l10n.videoEditorCaptionsPresetCinema,
      'cinemaYellow' => l10n.videoEditorCaptionsPresetCinemaYellow,
      'terminal' => l10n.videoEditorCaptionsPresetTerminal,
      'eightBit' => l10n.videoEditorEffectEightBit,
      'pop' => l10n.videoEditorCaptionsPresetPop,
      'zoom' => l10n.videoEditorCaptionsPresetZoom,
      'spring' => l10n.videoEditorCaptionsPresetSpring,
      'mono' => l10n.videoEditorCaptionsPresetMono,
      'headline' => l10n.videoEditorCaptionsPresetHeadline,
      'typewriter' => l10n.videoEditorCaptionsPresetTypewriter,
      'marker' => l10n.videoEditorCaptionsPresetMarker,
      'script' => l10n.videoEditorCaptionsPresetScript,
      'retro' => l10n.videoEditorCaptionsPresetRetro,
      'elegant' => l10n.videoEditorCaptionsPresetElegant,
      'bubble' => l10n.videoEditorCaptionsPresetBubble,
      'neon' => l10n.videoEditorCaptionsPresetNeon,
      'bold' => l10n.videoEditorCaptionsPresetBold,
      'dreamy' => l10n.videoEditorCaptionsPresetDreamy,
      'ocean' => l10n.videoEditorCaptionsPresetOcean,
      'sunny' => l10n.videoEditorCaptionsPresetSunny,
      'handwritten' => l10n.videoEditorCaptionsPresetHandwritten,
      'serif' => l10n.videoEditorCaptionsPresetSerif,
      'stamp' => l10n.videoEditorCaptionsPresetStamp,
      _ => l10n.videoEditorCaptionsPresetClassic,
    };

/// Vertically scrolling style grid: CC only, a Custom tile, a Saved tile, and
/// the built-in presets.
class CaptionStylePicker extends StatefulWidget {
  /// Creates the picker with the chosen style highlighted.
  const CaptionStylePicker({
    required this.burnIn,
    required this.presetId,
    required this.onSelected,
    this.customStyle,
    this.previewCues = CaptionPreviewCues.fallback,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  /// Whether a style is chosen at all. The captions are CC only otherwise.
  final bool burnIn;

  /// The chosen preset id (ignored when a custom style is active).
  final String presetId;

  /// The active custom style, when one is set.
  final CaptionCustomStyle? customStyle;

  /// The cues every style preview loops through, in the grid and in the
  /// sheets it opens.
  final CaptionPreviewCues previewCues;

  /// The space around the tiles.
  final EdgeInsetsGeometry padding;

  /// Called with each choice.
  final ValueChanged<CaptionStyleSelection> onSelected;

  @override
  State<CaptionStylePicker> createState() => _CaptionStylePickerState();
}

class _CaptionStylePickerState extends State<CaptionStylePicker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  /// One preview loop: cue A enters/holds/leaves, then cue B, then repeat.
  static const _loopMs = 3200;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _loopMs),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  void _syncAnimation() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      // Late in the first cue its text has typed out and not yet begun to
      // leave. At 0.5 the second cue has only just started and fade-in
      // presets are blank.
      _controller.value = 0.36;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openCustomEditor() async {
    final style = await showCaptionCustomStyleSheet(
      context,
      initial: widget.customStyle ?? CaptionCustomStyle.initial(),
      previewCues: widget.previewCues,
    );
    if (style != null && mounted) {
      widget.onSelected(CaptionCustomSelection(style));
    }
  }

  /// Opens the saved styles; a picked one is applied as a custom style,
  /// since that is what it was when it was saved.
  Future<void> _openSavedStyles() async {
    final style = await showSavedCaptionStylesSheet(
      context,
      currentCustomStyle: widget.customStyle,
      previewCues: widget.previewCues,
    );
    if (style != null && mounted) {
      widget.onSelected(CaptionCustomSelection(style));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasCustom = widget.burnIn && widget.customStyle != null;
    return GridView.builder(
      padding: widget.padding,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 160,
        mainAxisSpacing: 16,
        crossAxisSpacing: 12,
        childAspectRatio: 1.05,
      ),
      itemCount: CaptionStylePreset.presets.length + _leadingTiles,
      itemBuilder: (context, index) => switch (index) {
        0 => _IconStyleTile(
          label: l10n.videoEditorCaptionsCcOnly,
          selected: !widget.burnIn,
          onTap: () => widget.onSelected(const CaptionCcOnlySelection()),
          icon: .closedCaptioning,
        ),
        1 => _IconStyleTile(
          label: l10n.videoEditorCaptionsPresetCustom,
          selected: hasCustom,
          onTap: _openCustomEditor,
          icon: .pencilSimple,
        ),
        // An entry point rather than a style of its own, so it is never shown
        // selected: a saved style applied to the track is a custom style, and
        // the Custom tile carries that state.
        2 => _IconStyleTile(
          label: l10n.videoEditorCaptionsPresetSaved,
          selected: false,
          onTap: _openSavedStyles,
          icon: .bookmarkSimple,
        ),
        _ => _PresetStyleTile(
          preset: presetAtGridIndex(index)!,
          cues: widget.previewCues,
          selected:
              widget.burnIn &&
              !hasCustom &&
              presetAtGridIndex(index)!.id == widget.presetId,
          controller: _controller,
          loopMs: _loopMs,
          onSelected: widget.onSelected,
        ),
      },
    );
  }
}

/// Shared tile frame: a bordered, selectable preview area over a caption
/// label. [preview] fills the framed area.
class _CaptionTileFrame extends StatelessWidget {
  const _CaptionTileFrame({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.preview,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    // Same semantics shape as the layer-animation picker tiles: one button
    // node, preview and caption excluded so the label isn't announced twice.
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Column(
            spacing: 6,
            children: [
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected
                          ? context.vineColors.accentPositive
                          : VineTheme.transparent,
                      width: 2,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: ExcludeSemantics(child: preview),
                    ),
                  ),
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: VineTheme.labelSmallFont(
                    color: selected
                        ? context.vineColors.accentPositive
                        : context.vineColors.mutedText,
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

class _PresetStyleTile extends StatelessWidget {
  const _PresetStyleTile({
    required this.preset,
    required this.cues,
    required this.selected,
    required this.controller,
    required this.loopMs,
    required this.onSelected,
  });

  final CaptionStylePreset preset;
  final CaptionPreviewCues cues;
  final bool selected;
  final AnimationController controller;
  final int loopMs;
  final ValueChanged<CaptionStyleSelection> onSelected;

  @override
  Widget build(BuildContext context) {
    return _CaptionTileFrame(
      label: captionPresetDisplayName(context.l10n, preset.id),
      selected: selected,
      onTap: () => onSelected(CaptionPresetSelection(preset.id)),
      preview: LayoutBuilder(
        builder: (context, constraints) => AnimatedBuilder(
          animation: controller,
          builder: (context, _) => CaptionStylePreview(
            style: preset.style,
            cues: cues,
            loopValue: controller.value,
            loopMs: loopMs,
            width: constraints.maxWidth,
            height: constraints.maxHeight,
          ),
        ),
      ),
    );
  }
}

/// The CC only, Custom and Saved tiles: a static affordance (no animated
/// preview) carrying [icon].
class _IconStyleTile extends StatelessWidget {
  const _IconStyleTile({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final DivineIconName icon;

  @override
  Widget build(BuildContext context) {
    return _CaptionTileFrame(
      label: label,
      selected: selected,
      onTap: onTap,
      // Fixed colors in both appearance modes: this tile stands in for a
      // preset preview, so it repeats the dark stage `CaptionStylePreview`
      // paints its own previews on rather than following the palette.
      preview: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [VineTheme.primaryDarkGreen, VineTheme.surfaceBackground],
          ),
        ),
        child: Center(
          child: DivineIcon(icon: icon, color: VineTheme.lightText, size: 32),
        ),
      ),
    );
  }
}
