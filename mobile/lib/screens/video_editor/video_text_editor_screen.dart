import 'dart:math';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/text_editor/video_editor_text_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/text_effects.dart';
import 'package:openvine/models/video_editor/text_formatting.dart';
import 'package:openvine/utils/editor_text_fonts.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_editor_text_color_panel.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_editor_text_effects_panel.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_editor_text_font_selector.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_editor_text_overlay_controls.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_editor_text_style_bar.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_text_editor_scope.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:unified_logger/unified_logger.dart';

class VideoTextEditorScreen extends StatefulWidget {
  const VideoTextEditorScreen({
    super.key,
    this.layer,
    this.layerId,
    this.topInset = 0,
  });

  /// The text to change, or `null` to write a new one.
  final TextLayer? layer;

  /// The id the text has on the video, which it flies from and to.
  final String? layerId;

  /// How far below the status bar the controls start.
  final double topInset;

  @override
  State<VideoTextEditorScreen> createState() => _VideoTextEditorScreenState();
}

class _VideoTextEditorScreenState extends State<VideoTextEditorScreen> {
  final _textEditorKey = GlobalKey<TextEditorState>();

  @override
  void initState() {
    super.initState();
    Log.info(
      '✏️ Initialized (editing: ${widget.layer != null})',
      name: 'VideoTextEditorScreen',
      category: LogCategory.video,
    );
    _initFromLayer();
  }

  /// Initialize the bloc from layer if editing an existing text layer.
  void _initFromLayer() {
    final layer = widget.layer;
    final bloc = context.read<VideoEditorTextBloc>();

    if (layer == null) {
      Log.debug(
        '✏️ Creating new text layer',
        name: 'VideoTextEditorScreen',
        category: LogCategory.video,
      );
      bloc.add(const VideoEditorTextReset());
      return;
    }

    Log.debug(
      '✏️ Initializing from existing layer: "${layer.text}"',
      name: 'VideoTextEditorScreen',
      category: LogCategory.video,
    );

    // Get the primary color based on the layer's color mode.
    final primaryColor = layer.colorMode == .background
        ? layer.background
        : layer.color;

    final fontIndex = editorTextFontIndexFor(layer.textStyle?.fontFamily);

    bloc.add(
      VideoEditorTextInitFromLayer(
        text: layer.text,
        alignment: layer.align,
        color: primaryColor,
        backgroundStyle: layer.colorMode,
        selectedFontIndex: max(0, fontIndex),
        effects: TextEffects.of(layer),
        formatting: TextFormatting.of(layer),
        gradient: layer.hasGradient ? layer.gradient : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final inset = EdgeInsets.only(top: widget.topInset);

    return MediaQuery(
      data: mediaQuery.copyWith(
        padding: mediaQuery.padding + inset,
        viewPadding: mediaQuery.viewPadding + inset,
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: ColoredBox(color: VideoEditorConstants.textEditorBackground),
          ),
          Positioned.fill(
            child: VideoTextEditorScope(
              editorKey: _textEditorKey,
              child: LayoutBuilder(
                builder: (context, constraints) => Column(
                  children: [
                    Expanded(
                      child: _TextEditor(
                        editorKey: _textEditorKey,
                        layer: widget.layer,
                        layerId: widget.layerId,
                        topInset: widget.topInset,
                      ),
                    ),
                    _DismissibleBottomSheet(
                      onDismissed: () {
                        if (mounted) context.pop();
                      },
                      child: _BottomPanel(
                        editorKey: _textEditorKey,
                        screenHeight: constraints.maxHeight,
                        onKeyboardClosedWithoutPanel: () {
                          if (mounted) context.pop();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomPanel extends StatelessWidget {
  const _BottomPanel({
    required this.editorKey,
    required this.screenHeight,
    this.onKeyboardClosedWithoutPanel,
  });

  /// The height a panel in place of the keyboard leaves above it: the close
  /// and done buttons, and the first line of the text being edited below
  /// them.
  static const double _minTextAreaHeight = 136;

  final GlobalKey<TextEditorState> editorKey;

  /// The height of the editor, panel included.
  final double screenHeight;

  final VoidCallback? onKeyboardClosedWithoutPanel;

  @override
  Widget build(BuildContext context) {
    final (
      showFontSelector,
      showEffectsPanel,
      showBottomPanel,
      styleTab,
    ) = context.select(
      (VideoEditorTextBloc bloc) => (
        bloc.state.showFontSelector,
        bloc.state.showEffectsPanel,
        bloc.state.showsPanel,
        bloc.state.styleTab,
      ),
    );

    // A panel shown in place of the keyboard scrolls rather than growing over
    // the text at a large text size. The keyboard spacer keeps its height:
    // the keyboard under it does not shrink.
    final minTextAreaHeight = showEffectsPanel && styleTab == .look
        ? max(
            _minTextAreaHeight,
            VideoEditorTextOverlayControls.minHeightWithLookControls(context),
          )
        : _minTextAreaHeight;
    final maxHeight = showBottomPanel
        ? max(0.0, screenHeight - minTextAreaHeight)
        : screenHeight;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        decoration: BoxDecoration(
          color: context.vineColors.surface,
          borderRadius: const .vertical(
            top: .circular(VineTheme.bottomSheetBorderRadius),
          ),
        ),
        child: Column(
          mainAxisSize: .min,
          children: [
            const VineBottomSheetHeader(),
            const Padding(
              padding: .symmetric(vertical: 16),
              child: VideoEditorTextStyleBar(),
            ),
            Divider(height: 2, color: context.vineColors.surfaceContainer),
            Flexible(
              child: _KeyboardHeightPanel(
                showBottomPanel: showBottomPanel,
                backgroundColor: context.vineColors.surface,
                onKeyboardClosedWithoutPanel: onKeyboardClosedWithoutPanel,
                child: showFontSelector
                    ? VideoEditorTextFontSelector(
                        onFontSelected: (textStyle) {
                          // The font's style carries no shadows or
                          // formatting; keep the ones the text already has.
                          final state = context
                              .read<VideoEditorTextBloc>()
                              .state;
                          editorKey.currentState?.setTextStyle(
                            state.effects.applyToStyle(
                              state.formatting.applyToStyle(textStyle),
                            ),
                          );
                        },
                      )
                    : showEffectsPanel
                    ? const VideoEditorTextEffectsPanel()
                    : const VideoEditorTextColorPanel(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TextEditor extends StatelessWidget {
  const _TextEditor({
    required this.editorKey,
    required this.topInset,
    this.layer,
    this.layerId,
  });

  /// The space around the text: the close and done buttons sit above it.
  static const _textMargin = EdgeInsets.fromLTRB(
    16,
    96,
    16,
    kBottomNavigationBarHeight,
  );

  final GlobalKey<TextEditorState> editorKey;
  final double topInset;
  final TextLayer? layer;
  final String? layerId;

  /// What new text starts with; an edited [layer] brings its own.
  ///
  /// The editor reads its start values once, in its first build, when the
  /// bloc still holds the text edited before this one.
  static const _newText = VideoEditorTextState();

  /// Maps [TextAlign] to [Alignment] for the input text field position.
  static Alignment _getInputAlignment(TextAlign textAlign) {
    return switch (textAlign) {
      .left || .start => .centerLeft,
      .right || .end => .centerRight,
      _ => .center,
    };
  }

  @override
  Widget build(BuildContext context) {
    final alignment = context.select(
      (VideoEditorTextBloc bloc) => bloc.state.alignment,
    );

    return MediaQuery.removeViewPadding(
      context: context,
      removeBottom: true,
      child: TextEditor(
        key: editorKey,
        layer: layer,
        theme: Theme.of(context),
        heroTag: layerId,
        callbacks: ProImageEditorCallbacks(
          textEditorCallbacks: TextEditorCallbacks(
            onChanged: (value) {
              context.read<VideoEditorTextBloc>().add(
                VideoEditorTextContentChanged(value),
              );
            },
            onBackgroundModeChanged: (value) {
              context.read<VideoEditorTextBloc>().add(
                VideoEditorTextBackgroundStyleChanged(value),
              );
            },
            onTextAlignChanged: (value) {
              context.read<VideoEditorTextBloc>().add(
                VideoEditorTextAlignmentChanged(value),
              );
            },
          ),
        ),
        configs: ProImageEditorConfigs(
          i18n: const I18n(textEditor: I18nTextEditor(inputHintText: '')),
          textEditor: TextEditorConfigs(
            style: TextEditorStyle(
              background: Colors.transparent,
              inputCursorColor: VineTheme.whiteText,
              // Around the field rather than in it: the field flies as a whole,
              // and space of its own would put the text beside its place.
              textFieldMargin: _textMargin + .only(top: topInset),
              // Preview the text's own shadow while typing.
              inputShadows: null,
            ),
            safeArea: const EditorSafeArea.none(),
            enableAutocorrect: false,
            resizeToAvoidBottomInset: false,
            initialBackgroundColorMode: _newText.backgroundStyle,
            initialTextAlign: _newText.alignment,
            initialPrimaryColor: _newText.color,
            defaultTextStyle: _newText.selectedFont(),
            inputTextFieldAlign: _getInputAlignment(alignment),
            enableAutoOverflow: false,
            widgets: TextEditorWidgets(
              appBar: (_, _) => null,
              bottomBar: (_, _) => null,
              colorPicker: (_, _, _, _) => null,
              bodyItemsOverlay: (editor, rebuildStream) => [
                ReactiveWidget(
                  stream: rebuildStream,
                  builder: (_) => const VideoEditorTextOverlayControls(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KeyboardHeightPanel extends StatefulWidget {
  const _KeyboardHeightPanel({
    required this.showBottomPanel,
    required this.backgroundColor,
    required this.child,
    this.onKeyboardClosedWithoutPanel,
  });

  final bool showBottomPanel;
  final Color backgroundColor;
  final Widget child;
  final VoidCallback? onKeyboardClosedWithoutPanel;

  @override
  State<_KeyboardHeightPanel> createState() => _KeyboardHeightPanelState();
}

class _KeyboardHeightPanelState extends State<_KeyboardHeightPanel>
    with WidgetsBindingObserver {
  /// Threshold to consider keyboard as "open".
  static const double _keyboardThreshold = 100.0;

  /// The share of the screen height a panel may take before the keyboard's
  /// height is known.
  static const double _panelScreenShare = 0.4;

  /// Stores the last known keyboard height for smooth transitions.
  double _lastKeyboardHeight = 0.0;

  /// Previous bottom inset to detect keyboard state changes.
  double _lastInset = 0.0;

  /// Tracks if we already triggered the pop callback.
  bool _hasPopped = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    final bottomInset = WidgetsBinding
        .instance
        .platformDispatcher
        .views
        .first
        .viewInsets
        .bottom;

    // Keyboard opened → close font selector / color picker panels
    if (_lastInset < _keyboardThreshold && bottomInset > _keyboardThreshold) {
      context.read<VideoEditorTextBloc>().add(
        const VideoEditorTextClosePanels(),
      );
    }

    if (_lastInset > _keyboardThreshold &&
        bottomInset < _keyboardThreshold &&
        !widget.showBottomPanel) {
      _schedulePopIfNeeded();
    }

    _lastInset = bottomInset;
  }

  /// Calls `widget.onKeyboardClosedWithoutPanel` once, if this route is still
  /// the current one.
  void _schedulePopIfNeeded() {
    if (_hasPopped) return;
    _hasPopped = true;
    // Only pop if this screen is still the current route (prevents double-pop
    // when pop() was already called elsewhere, e.g., by a button)
    final route = ModalRoute.of(context);
    if (route?.isCurrent == true) {
      widget.onKeyboardClosedWithoutPanel?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    final isKeyboardVisible = keyboardHeight > _keyboardThreshold;

    if (isKeyboardVisible && keyboardHeight > _lastKeyboardHeight) {
      _lastKeyboardHeight = keyboardHeight;
    }

    final effectiveHeight = max(_lastKeyboardHeight, bottomPadding);

    Widget content;
    if (widget.showBottomPanel) {
      // A panel takes at most the keyboard's room and scrolls beyond it, so
      // the text stays in view where it was while typing. Before the keyboard
      // has shown, a share of the screen stands in for it.
      final maxHeight = _lastKeyboardHeight > _keyboardThreshold
          ? effectiveHeight
          : MediaQuery.sizeOf(context).height * _panelScreenShare;
      content = ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: widget.child,
      );
    } else {
      content = SizedBox(height: effectiveHeight, width: double.infinity);
    }

    return ColoredBox(
      color: widget.backgroundColor,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        curve: Curves.easeInOut,
        child: Material(type: .transparency, child: content),
      ),
    );
  }
}

/// Wraps a child in a vertical drag gesture that slides the sheet down
/// and calls [onDismissed] when the user drags past the threshold or
/// flings downward.
class _DismissibleBottomSheet extends StatefulWidget {
  const _DismissibleBottomSheet({
    required this.child,
    required this.onDismissed,
  });

  final Widget child;
  final VoidCallback onDismissed;

  @override
  State<_DismissibleBottomSheet> createState() =>
      _DismissibleBottomSheetState();
}

class _DismissibleBottomSheetState extends State<_DismissibleBottomSheet> {
  /// Distance the user must drag down to dismiss.
  static const double _dismissThreshold = 80.0;

  /// Fling velocity (px/s) that triggers instant dismiss.
  static const double _flingVelocity = 700.0;

  double _dragOffset = 0.0;
  bool _dismissed = false;

  void _onDragUpdate(DragUpdateDetails details) {
    if (_dismissed) return;
    setState(() {
      _dragOffset = (_dragOffset + details.delta.dy).clamp(
        0.0,
        double.infinity,
      );
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (_dismissed) return;

    if (_dragOffset > _dismissThreshold ||
        (details.primaryVelocity != null &&
            details.primaryVelocity! > _flingVelocity)) {
      _dismissed = true;
      widget.onDismissed();
    } else {
      setState(() => _dragOffset = 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragUpdate: _onDragUpdate,
      onVerticalDragEnd: _onDragEnd,
      child: AnimatedContainer(
        duration: _dragOffset == 0.0
            ? const Duration(milliseconds: 200)
            : Duration.zero,
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _dragOffset, 0),
        child: widget.child,
      ),
    );
  }
}
