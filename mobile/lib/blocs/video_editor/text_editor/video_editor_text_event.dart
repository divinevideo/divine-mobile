part of 'video_editor_text_bloc.dart';

/// Base class for all video editor text events.
sealed class VideoEditorTextEvent extends Equatable {
  const VideoEditorTextEvent();

  @override
  List<Object?> get props => [];
}

/// Triggered when the text content changes.
class VideoEditorTextContentChanged extends VideoEditorTextEvent {
  const VideoEditorTextContentChanged(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}

/// Triggered when a font is selected.
class VideoEditorTextFontSelected extends VideoEditorTextEvent {
  const VideoEditorTextFontSelected(this.fontIndex);

  final int fontIndex;

  @override
  List<Object?> get props => [fontIndex];
}

/// Triggered when text alignment changes.
class VideoEditorTextAlignmentChanged extends VideoEditorTextEvent {
  const VideoEditorTextAlignmentChanged(this.alignment);

  final TextAlign alignment;

  @override
  List<Object?> get props => [alignment];
}

/// Triggered when a text color is selected.
class VideoEditorTextColorSelected extends VideoEditorTextEvent {
  const VideoEditorTextColorSelected(this.color);

  final Color color;

  @override
  List<Object?> get props => [color];
}

/// Triggered when background style changes.
class VideoEditorTextBackgroundStyleChanged extends VideoEditorTextEvent {
  const VideoEditorTextBackgroundStyleChanged(this.backgroundStyle);

  final LayerBackgroundMode backgroundStyle;

  @override
  List<Object?> get props => [backgroundStyle];
}

/// Triggered when the text editor opens for a new layer to reset state.
class VideoEditorTextReset extends VideoEditorTextEvent {
  const VideoEditorTextReset();
}

/// Triggered when the font selector visibility is toggled.
class VideoEditorTextFontSelectorToggled extends VideoEditorTextEvent {
  const VideoEditorTextFontSelectorToggled();
}

/// Triggered when the color picker visibility is toggled.
class VideoEditorTextColorPickerToggled extends VideoEditorTextEvent {
  const VideoEditorTextColorPickerToggled();
}

/// Triggered when the look's color or strength, the outline or the shadow
/// changes.
class VideoEditorTextEffectsChanged extends VideoEditorTextEvent {
  const VideoEditorTextEffectsChanged(this.effects);

  /// The effects with the change.
  final TextEffects effects;

  @override
  List<Object?> get props => [effects];
}

/// Triggered when a look is picked, or taken away again; see
/// [VideoEditorTextState.withLook].
class VideoEditorTextLookPicked extends VideoEditorTextEvent {
  const VideoEditorTextLookPicked(this.effects);

  /// The effects with the picked look.
  final TextEffects effects;

  @override
  List<Object?> get props => [effects];
}

/// Triggered when the line height, letter spacing, weight, slant, decoration
/// or capitals change.
class VideoEditorTextFormattingChanged extends VideoEditorTextEvent {
  const VideoEditorTextFormattingChanged(this.formatting);

  /// The new formatting.
  final TextFormatting formatting;

  @override
  List<Object?> get props => [formatting];
}

/// Triggered when the letters get a color gradient, or a single color again
/// when [gradient] is `null`.
class VideoEditorTextGradientChanged extends VideoEditorTextEvent {
  const VideoEditorTextGradientChanged(this.gradient);

  /// The new gradient, or `null` for a single color.
  final TextGradient? gradient;

  @override
  List<Object?> get props => [gradient];
}

/// Triggered when the outline and shadow panel visibility is toggled.
class VideoEditorTextEffectsPanelToggled extends VideoEditorTextEvent {
  const VideoEditorTextEffectsPanelToggled();
}

/// Triggered when a tab of the text style panel is picked.
class VideoEditorTextStyleTabSelected extends VideoEditorTextEvent {
  const VideoEditorTextStyleTabSelected(this.tab);

  /// The tab picked.
  final VideoEditorTextStyleTab tab;

  @override
  List<Object?> get props => [tab];
}

/// Opens or closes the selected text effect's settings.
class VideoEditorTextLookSettingsToggled extends VideoEditorTextEvent {
  const VideoEditorTextLookSettingsToggled();
}

/// Triggered to close all open panels: the font selector, the color picker
/// and the style panel, including an effect's color settings.
class VideoEditorTextClosePanels extends VideoEditorTextEvent {
  const VideoEditorTextClosePanels();
}

/// Triggered to initialize state from an existing text layer.
class VideoEditorTextInitFromLayer extends VideoEditorTextEvent {
  const VideoEditorTextInitFromLayer({
    required this.text,
    required this.alignment,
    required this.color,
    required this.backgroundStyle,
    required this.selectedFontIndex,
    this.effects = TextEffects.none,
    this.formatting = TextFormatting.none,
    this.gradient,
  });

  /// The text content of the layer.
  final String text;

  /// The text alignment.
  final TextAlign alignment;

  /// The primary color (text or background depending on mode).
  final Color color;

  /// The background style mode.
  final LayerBackgroundMode backgroundStyle;

  /// The index of the selected font in [VideoEditorConstants.textFonts].
  final int selectedFontIndex;

  /// The outline and shadow the layer draws.
  final TextEffects effects;

  /// The line height, letter spacing, weight, slant, decoration and capitals
  /// of the layer.
  final TextFormatting formatting;

  /// The color gradient that fills the letters of the layer, if any.
  final TextGradient? gradient;

  @override
  List<Object?> get props => [
    text,
    alignment,
    color,
    backgroundStyle,
    selectedFontIndex,
    effects,
    formatting,
    gradient,
  ];
}
