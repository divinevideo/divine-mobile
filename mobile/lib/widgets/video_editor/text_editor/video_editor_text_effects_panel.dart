// ABOUTME: Text style panel of the text editor, shown in place of the
// ABOUTME: keyboard: Format, Effect, Outline and Shadow tabs; keeps the bloc
// ABOUTME: and the live TextEditor in step (#9558, #11945).

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/text_editor/video_editor_text_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/text_formatting.dart';
import 'package:openvine/widgets/video_editor/text_editor/text_formatting_controls.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_editor_text_panel_tabs.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_text_editor_scope.dart';
import 'package:openvine/widgets/video_editor/text_effects_controls.dart';

/// The formatting, look, outline and shadow controls of the text editor, one
/// tab each under a segmented control that marks the tabs the text uses.
///
/// Every change is written to the [TextEditorState] behind
/// [VideoTextEditorScope], so the text being typed shows it at once and the
/// layer the editor returns carries it, and to [VideoEditorTextBloc], which
/// the controls read.
class VideoEditorTextEffectsPanel extends StatelessWidget {
  /// Creates the panel.
  const VideoEditorTextEffectsPanel({super.key});

  void _applyFormatting(BuildContext context, TextFormatting formatting) {
    final editor = VideoTextEditorScope.of(context).editor;
    editor
      ..setUppercase(formatting.uppercase)
      ..setCurvature(formatting.curvature)
      ..setTextStyle(formatting.applyToStyle(editor.selectedTextStyle));
    context.read<VideoEditorTextBloc>().add(
      VideoEditorTextFormattingChanged(formatting),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (tab, effects, formatting, font, settingsOpen) = context.select(
      (VideoEditorTextBloc bloc) => (
        bloc.state.styleTab,
        bloc.state.effects,
        bloc.state.formatting,
        bloc.state.selectedFont,
        bloc.state.isLookSettingsOpen,
      ),
    );
    // No horizontal padding on the scroll view: the color rows scroll out to
    // the screen edge, and each tab insets the rest by [inset].
    const inset = 16.0;
    final controls = switch (tab) {
      .format => TextFormattingControls(
        horizontalPadding: inset,
        formatting: formatting,
        fontLineHeight: _fontLineHeight(font()),
        onChanged: (formatting) => _applyFormatting(context, formatting),
      ),
      .look when settingsOpen && effects.lookTakesColor =>
        TextLookColorControls(
          horizontalPadding: inset,
          color: effects.look!.color,
          onChanged: (color) {
            final current = context.read<VideoEditorTextBloc>().state.effects;
            VideoTextEditorScope.applyEffects(
              context,
              current.withLookColor(color),
            );
          },
        ),
      .look => TextLookControls(
        horizontalPadding: inset,
        effects: effects,
        onChanged: (effects) =>
            VideoTextEditorScope.applyEffects(context, effects),
      ),
      .outline => TextOutlineControls(
        horizontalPadding: inset,
        effects: effects,
        onChanged: (effects) =>
            VideoTextEditorScope.applyEffects(context, effects),
      ),
      .shadow => TextShadowControls(
        horizontalPadding: inset,
        effects: effects,
        onChanged: (effects) =>
            VideoTextEditorScope.applyEffects(context, effects),
      ),
    };
    // The tabs scroll with the controls, as in the color panel: at a large
    // text size they can take most of the panel, and pinned they would leave
    // the controls no room.
    final content = SingleChildScrollView(
      key: PageStorageKey((tab, settingsOpen)),
      padding: .only(
        top: 16,
        bottom: 24 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          const Padding(
            padding: .symmetric(horizontal: inset),
            child: _StyleTabs(),
          ),
          controls,
        ],
      ),
    );
    // Takes all the room it is given, the keyboard's, so the text above stays
    // where it is whichever tab is shown.
    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        height: constraints.hasBoundedHeight ? constraints.maxHeight : null,
        child: content,
      ),
    );
  }
}

/// The Format | Effect | Outline | Shadow control, with a dot on each tab the
/// text uses.
class _StyleTabs extends StatelessWidget {
  const _StyleTabs();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (selected, (format, look, outline, shadow)) = context.select((
      VideoEditorTextBloc bloc,
    ) {
      final state = bloc.state;
      return (
        state.styleTab,
        (
          state.isStyleTabInUse(.format),
          state.isStyleTabInUse(.look),
          state.isStyleTabInUse(.outline),
          state.isStyleTabInUse(.shadow),
        ),
      );
    });
    VideoEditorTextPanelTab<VideoEditorTextStyleTab> tab(
      VideoEditorTextStyleTab value,
      String label, {
      required bool inUse,
    }) => VideoEditorTextPanelTab(
      value: value,
      label: label,
      marked: inUse,
      semanticValue: inUse ? l10n.videoEditorTextStyleInUse : null,
    );
    return VideoEditorTextPanelTabs<VideoEditorTextStyleTab>(
      semanticLabel: l10n.videoEditorTextEffectsSemanticLabel,
      tabs: [
        tab(.format, l10n.videoEditorTextStyleFormat, inUse: format),
        tab(.look, l10n.videoEditorTextLook, inUse: look),
        tab(.outline, l10n.videoEditorTextOutline, inUse: outline),
        tab(.shadow, l10n.videoEditorTextShadow, inUse: shadow),
      ],
      selected: selected,
      onSelected: (picked) => context.read<VideoEditorTextBloc>().add(
        VideoEditorTextStyleTabSelected(picked),
      ),
    );
  }
}

/// The line height [font] sets itself, as a multiple of its size.
double _fontLineHeight(TextStyle font) {
  const size = 100.0;
  final painter = TextPainter(
    text: TextSpan(
      text: 'Ag',
      style: font.copyWith(fontSize: size),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final height = painter.preferredLineHeight / size;
  painter.dispose();
  return height;
}
