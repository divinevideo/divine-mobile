import 'package:divine_ui/divine_ui.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/text_effects.dart';
import 'package:openvine/models/video_editor/text_formatting.dart';
import 'package:openvine/models/video_editor/text_gradient_presets.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_editor_text_extensions.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:unified_logger/unified_logger.dart';

part 'video_editor_text_event.dart';
part 'video_editor_text_state.dart';

/// BLoC for managing the video editor text overlay state.
class VideoEditorTextBloc
    extends Bloc<VideoEditorTextEvent, VideoEditorTextState> {
  /// Creates a [VideoEditorTextBloc].
  ///
  /// [initialState] can be provided to pre-populate the state when editing
  /// an existing text layer.
  VideoEditorTextBloc({VideoEditorTextState? initialState})
    : super(initialState ?? const VideoEditorTextState()) {
    on<VideoEditorTextContentChanged>(_onContentChanged);
    on<VideoEditorTextFontSelected>(_onFontSelected);
    on<VideoEditorTextAlignmentChanged>(_onAlignmentChanged);
    on<VideoEditorTextColorSelected>(_onColorSelected);
    on<VideoEditorTextBackgroundStyleChanged>(_onBackgroundStyleChanged);
    on<VideoEditorTextReset>(_onReset);
    on<VideoEditorTextFontSelectorToggled>(_onFontSelectorToggled);
    on<VideoEditorTextColorPickerToggled>(_onColorPickerToggled);
    on<VideoEditorTextEffectsChanged>(_onEffectsChanged);
    on<VideoEditorTextLookPicked>(_onLookPicked);
    on<VideoEditorTextFormattingChanged>(_onFormattingChanged);
    on<VideoEditorTextEffectsPanelToggled>(_onEffectsPanelToggled);
    on<VideoEditorTextStyleTabSelected>(_onStyleTabSelected);
    on<VideoEditorTextLookSettingsToggled>(_onLookSettingsToggled);
    on<VideoEditorTextGradientChanged>(_onGradientChanged);
    on<VideoEditorTextClosePanels>(_onClosePanels);
    on<VideoEditorTextInitFromLayer>(_onInitFromLayer);
  }

  /// Updates the text content.
  void _onContentChanged(
    VideoEditorTextContentChanged event,
    Emitter<VideoEditorTextState> emit,
  ) {
    emit(state.copyWith(text: event.text));
  }

  /// Updates the selected font.
  void _onFontSelected(
    VideoEditorTextFontSelected event,
    Emitter<VideoEditorTextState> emit,
  ) {
    Log.debug(
      '✏️ Text font selected: index ${event.fontIndex}',
      name: 'VideoEditorTextBloc',
      category: LogCategory.video,
    );
    emit(state.copyWith(selectedFontIndex: event.fontIndex));
  }

  /// Updates the text alignment.
  void _onAlignmentChanged(
    VideoEditorTextAlignmentChanged event,
    Emitter<VideoEditorTextState> emit,
  ) {
    Log.debug(
      '✏️ Text alignment changed: ${event.alignment}',
      name: 'VideoEditorTextBloc',
      category: LogCategory.video,
    );
    emit(state.copyWith(alignment: event.alignment));
  }

  /// Updates the text color.
  void _onColorSelected(
    VideoEditorTextColorSelected event,
    Emitter<VideoEditorTextState> emit,
  ) {
    Log.debug(
      '🎨 Text color selected: #${event.color.toARGB32().toRadixString(16).padLeft(8, '0')}',
      name: 'VideoEditorTextBloc',
      category: LogCategory.video,
    );
    final before = state.styleBeforeLook;
    emit(
      state.copyWith(
        color: event.color,
        // The background a look took away comes back under the new color.
        styleBeforeLook: before == null
            ? null
            : (backgroundStyle: before.backgroundStyle, color: event.color),
      ),
    );
  }

  /// Updates the background style.
  void _onBackgroundStyleChanged(
    VideoEditorTextBackgroundStyleChanged event,
    Emitter<VideoEditorTextState> emit,
  ) {
    emit(state.copyWith(backgroundStyle: event.backgroundStyle));
  }

  /// Resets the text editor state.
  void _onReset(
    VideoEditorTextReset event,
    Emitter<VideoEditorTextState> emit,
  ) {
    emit(const VideoEditorTextState());
  }

  /// Toggles the font selector visibility.
  void _onFontSelectorToggled(
    VideoEditorTextFontSelectorToggled event,
    Emitter<VideoEditorTextState> emit,
  ) {
    emit(
      state.copyWith(
        showFontSelector: !state.showFontSelector,
        // Close the other panels when opening the font selector
        showColorPicker: false,
        showEffectsPanel: false,
        isLookSettingsOpen: false,
      ),
    );
  }

  /// Toggles the color picker visibility.
  void _onColorPickerToggled(
    VideoEditorTextColorPickerToggled event,
    Emitter<VideoEditorTextState> emit,
  ) {
    emit(
      state.copyWith(
        showColorPicker: !state.showColorPicker,
        // Close the other panels when opening the color picker
        showFontSelector: false,
        showEffectsPanel: false,
        isLookSettingsOpen: false,
      ),
    );
  }

  /// Updates the look's color and strength, the outline and the shadow.
  void _onEffectsChanged(
    VideoEditorTextEffectsChanged event,
    Emitter<VideoEditorTextState> emit,
  ) {
    emit(state.copyWith(effects: event.effects));
  }

  /// Puts another look on the text, or takes it away.
  void _onLookPicked(
    VideoEditorTextLookPicked event,
    Emitter<VideoEditorTextState> emit,
  ) {
    emit(state.withLook(event.effects).copyWith(isLookSettingsOpen: false));
  }

  /// Updates the line height, letter spacing, weight, slant, decoration and
  /// capitals.
  void _onFormattingChanged(
    VideoEditorTextFormattingChanged event,
    Emitter<VideoEditorTextState> emit,
  ) {
    emit(state.copyWith(formatting: event.formatting));
  }

  /// Fills the letters with a gradient, or with a single color again, and
  /// remembers the gradient for switching back to it.
  void _onGradientChanged(
    VideoEditorTextGradientChanged event,
    Emitter<VideoEditorTextState> emit,
  ) {
    final gradient = event.gradient;
    emit(
      state.copyWith(
        gradient: gradient,
        clearGradient: gradient == null,
        lastGradient: gradient,
      ),
    );
  }

  /// Toggles the outline and shadow panel visibility.
  void _onEffectsPanelToggled(
    VideoEditorTextEffectsPanelToggled event,
    Emitter<VideoEditorTextState> emit,
  ) {
    emit(
      state.copyWith(
        showEffectsPanel: !state.showEffectsPanel,
        showFontSelector: false,
        showColorPicker: false,
        isLookSettingsOpen: false,
      ),
    );
  }

  /// Shows another tab of the text style panel.
  void _onStyleTabSelected(
    VideoEditorTextStyleTabSelected event,
    Emitter<VideoEditorTextState> emit,
  ) {
    emit(state.copyWith(styleTab: event.tab, isLookSettingsOpen: false));
  }

  void _onLookSettingsToggled(
    VideoEditorTextLookSettingsToggled event,
    Emitter<VideoEditorTextState> emit,
  ) {
    if (!state.showsLookControls || !state.effects.lookTakesColor) return;
    emit(state.copyWith(isLookSettingsOpen: !state.isLookSettingsOpen));
  }

  /// Closes all open panels: the font selector, the color picker and the
  /// style panel, including an effect's color settings.
  void _onClosePanels(
    VideoEditorTextClosePanels event,
    Emitter<VideoEditorTextState> emit,
  ) {
    emit(
      state.copyWith(
        showFontSelector: false,
        showColorPicker: false,
        showEffectsPanel: false,
        isLookSettingsOpen: false,
      ),
    );
  }

  /// Initializes state from an existing text layer.
  void _onInitFromLayer(
    VideoEditorTextInitFromLayer event,
    Emitter<VideoEditorTextState> emit,
  ) {
    Log.debug(
      '✏️ Text initialized from layer: "${event.text}"',
      name: 'VideoEditorTextBloc',
      category: LogCategory.video,
    );
    emit(
      VideoEditorTextState(
        text: event.text,
        alignment: event.alignment,
        color: event.color,
        backgroundStyle: event.backgroundStyle,
        selectedFontIndex: event.selectedFontIndex,
        effects: event.effects,
        formatting: event.formatting,
        gradient: event.gradient,
        lastGradient: event.gradient,
      ),
    );
  }
}
