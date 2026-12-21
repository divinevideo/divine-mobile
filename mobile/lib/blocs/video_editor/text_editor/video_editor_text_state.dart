part of 'video_editor_text_bloc.dart';

/// The tabs of the text style panel.
enum VideoEditorTextStyleTab {
  /// Bold, italic, underline, strikethrough, capitals, line height, letter
  /// spacing and curve.
  format,

  /// The look of the text: neon, glow, glitch, ...
  look,

  /// The outline around the letters.
  outline,

  /// The shadow behind the letters.
  shadow,
}

/// State for the video editor text overlay screen.
class VideoEditorTextState extends Equatable {
  const VideoEditorTextState({
    this.text = '',
    this.selectedFontIndex = 0,
    this.alignment = .center,
    this.color = defaultColor,
    this.backgroundStyle = .backgroundAndColor,
    this.showFontSelector = false,
    this.showColorPicker = false,
    this.effects = TextEffects.none,
    this.formatting = TextFormatting.none,
    this.showEffectsPanel = false,
    this.styleTab = VideoEditorTextStyleTab.format,
    this.isLookSettingsOpen = false,
    this.gradient,
    this.lastGradient,
    this.styleBeforeLook,
  });

  /// The color new text starts in, dark letters on a light background.
  static const Color defaultColor = VineTheme.backgroundColor;

  /// The current text content.
  final String text;

  /// The index of the selected font in [VideoEditorConstants.textFonts].
  final int selectedFontIndex;

  /// Returns the selected font getter.
  TextFont get selectedFont =>
      VideoEditorConstants.textFonts[selectedFontIndex];

  /// Returns the display name of the selected font.
  String get selectedFontName => selectedFont.displayName;

  /// The text alignment.
  final TextAlign alignment;

  /// The primary color.
  final Color color;

  /// The background style.
  final LayerBackgroundMode backgroundStyle;

  /// Whether the font selector is currently shown (replaces keyboard).
  final bool showFontSelector;

  /// Whether the color picker is currently shown (replaces keyboard).
  final bool showColorPicker;

  /// The outline and shadow drawn around the text.
  final TextEffects effects;

  /// The line height, letter spacing, weight, slant, decoration and capitals
  /// of the text.
  final TextFormatting formatting;

  /// Whether the text style panel — outline, shadow and formatting — is
  /// currently shown (replaces keyboard).
  final bool showEffectsPanel;

  /// The tab the text style panel shows. It stays picked while the panel is
  /// closed, so reopening the panel comes back to it.
  final VideoEditorTextStyleTab styleTab;

  /// Whether the selected effect's color settings replace the effect grid.
  final bool isLookSettingsOpen;

  /// Whether the effect tab is visible with a recognized effect selected.
  bool get showsLookControls =>
      showEffectsPanel && styleTab == .look && effects.lookType != null;

  /// The color gradient that fills the letters in place of [color], or
  /// `null` when they are filled with a single color.
  final TextGradient? gradient;

  /// The gradient the letters had last, kept while they are filled with a
  /// single color so switching back to a gradient brings it back; `null`
  /// before they had one.
  final TextGradient? lastGradient;

  /// The background the text had before a look took it away, and the color it
  /// gets back along with it, or `null` when none did; see [withLook].
  final ({LayerBackgroundMode backgroundStyle, Color color})? styleBeforeLook;

  /// This state with the look of [effects] picked.
  ///
  /// A look goes on the letters alone: a background would hide what it draws
  /// around and behind them, so picking one takes it away. Black letters, the
  /// color new text starts in, turn white, as the look's tile shows them; any
  /// other color stays. Going back to no look while the text is still open
  /// brings back the background and the color the look changed.
  VideoEditorTextState withLook(TextEffects effects) {
    final hasLook = effects.lookType != null;
    if (hasLook && backgroundStyle != .onlyColor) {
      return copyWith(
        effects: effects,
        backgroundStyle: .onlyColor,
        color: color == defaultColor ? VineTheme.whiteText : null,
        styleBeforeLook: (backgroundStyle: backgroundStyle, color: color),
      );
    }
    if (hasLook) return copyWith(effects: effects);
    return copyWith(
      effects: effects,
      backgroundStyle: styleBeforeLook?.backgroundStyle,
      color: styleBeforeLook?.color,
      clearStyleBeforeLook: true,
    );
  }

  /// The gradient the letters get when the user switches from a single color
  /// to a gradient.
  TextGradient get gradientToRestore =>
      lastGradient ?? TextGradientPreset.initial;

  /// Whether the text uses what [tab] sets: any formatting, a look this
  /// version offers, an outline or a shadow.
  bool isStyleTabInUse(VideoEditorTextStyleTab tab) => switch (tab) {
    VideoEditorTextStyleTab.format => formatting != TextFormatting.none,
    VideoEditorTextStyleTab.look => effects.lookType != null,
    VideoEditorTextStyleTab.outline => effects.hasOutline,
    VideoEditorTextStyleTab.shadow => effects.hasShadow,
  };

  /// Whether any panel replaces the keyboard.
  bool get showsPanel =>
      showFontSelector || showColorPicker || showEffectsPanel;

  /// Creates a copy with the given fields replaced.
  VideoEditorTextState copyWith({
    String? text,
    int? selectedFontIndex,
    TextAlign? alignment,
    Color? color,
    LayerBackgroundMode? backgroundStyle,
    bool? showFontSelector,
    bool? showColorPicker,
    TextEffects? effects,
    TextFormatting? formatting,
    bool? showEffectsPanel,
    VideoEditorTextStyleTab? styleTab,
    bool? isLookSettingsOpen,
    TextGradient? gradient,
    bool clearGradient = false,
    TextGradient? lastGradient,
    ({LayerBackgroundMode backgroundStyle, Color color})? styleBeforeLook,
    bool clearStyleBeforeLook = false,
  }) {
    return VideoEditorTextState(
      text: text ?? this.text,
      selectedFontIndex: selectedFontIndex ?? this.selectedFontIndex,
      alignment: alignment ?? this.alignment,
      color: color ?? this.color,
      backgroundStyle: backgroundStyle ?? this.backgroundStyle,
      showFontSelector: showFontSelector ?? this.showFontSelector,
      showColorPicker: showColorPicker ?? this.showColorPicker,
      effects: effects ?? this.effects,
      formatting: formatting ?? this.formatting,
      showEffectsPanel: showEffectsPanel ?? this.showEffectsPanel,
      styleTab: styleTab ?? this.styleTab,
      isLookSettingsOpen: isLookSettingsOpen ?? this.isLookSettingsOpen,
      gradient: clearGradient ? null : gradient ?? this.gradient,
      lastGradient: lastGradient ?? this.lastGradient,
      styleBeforeLook: clearStyleBeforeLook
          ? null
          : styleBeforeLook ?? this.styleBeforeLook,
    );
  }

  @override
  List<Object?> get props => [
    text,
    selectedFontIndex,
    alignment,
    color,
    backgroundStyle,
    showFontSelector,
    showColorPicker,
    effects,
    formatting,
    showEffectsPanel,
    styleTab,
    isLookSettingsOpen,
    gradient,
    lastGradient,
    styleBeforeLook,
  ];
}
