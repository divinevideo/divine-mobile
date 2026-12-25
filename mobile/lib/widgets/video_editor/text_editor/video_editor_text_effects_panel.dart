// ABOUTME: Text style panel of the text editor, shown in place of the
// ABOUTME: keyboard: Format, Effect, Outline and Shadow tabs, and the settings
// ABOUTME: of the picked effect; keeps the bloc and the live TextEditor in
// ABOUTME: step (#9558, #11945).

import 'package:divine_ui/divine_ui.dart' show colorFromArgb32;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/text_editor/video_editor_text_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:openvine/models/video_editor/text_formatting.dart';
import 'package:openvine/widgets/video_editor/text_editor/text_formatting_controls.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_editor_text_panel_tabs.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_text_editor_scope.dart';
import 'package:openvine/widgets/video_editor/text_effects_controls.dart';
import 'package:openvine/widgets/video_editor/video_editor_settings_panel.dart';
import 'package:openvine/widgets/video_editor/video_editor_settings_transition.dart';

/// The formatting, look, outline and shadow controls of the text editor, one
/// tab each under a segmented control that marks the tabs the text uses. The
/// settings of the picked look take their place while they are open.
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
      .look => TextLookControls(
        horizontalPadding: inset,
        effects: effects,
        onChanged: (effects) => VideoTextEditorScope.pickLook(context, effects),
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
      key: PageStorageKey(tab),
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
    return SizedBox.expand(
      child: VideoEditorSettingsTransition(
        showsSettings: settingsOpen,
        picker: SizedBox.expand(child: content),
        settings: const _LookSettings(),
      ),
    );
  }
}

/// The settings of the picked look: its color, with a button that puts it
/// back to the one the look starts in.
class _LookSettings extends StatelessWidget {
  const _LookSettings();

  static void _setColor(BuildContext context, Color color) {
    final effects = context.read<VideoEditorTextBloc>().state.effects;
    VideoTextEditorScope.applyEffects(context, effects.withLookColor(color));
  }

  @override
  Widget build(BuildContext context) {
    final (type, color) = context.select(
      (VideoEditorTextBloc bloc) =>
          (bloc.state.effects.lookType, bloc.state.effects.look?.color),
    );
    // Another look can be picked while the settings are still on their way
    // out.
    if (type == null || color == null || !type.takesColor) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final setting = EffectColorSetting(
      key: EffectSettingKeys.color,
      label: EffectSettingLabel.color,
      defaultColor: type.defaultColor.toARGB32(),
    );
    return VideoEditorSettingsPanel(
      title: l10n.videoEditorEffectSettingsTitle(textLookLabel(context, type)),
      hasHeaderBackground: false,
      onBack: () => context.read<VideoEditorTextBloc>().add(
        const VideoEditorTextLookSettingsToggled(),
      ),
      children: [
        VideoEditorSettingsGroupCard(
          title: l10n.videoEditorEffectLookTitle,
          settings: [setting],
          values: {setting.key: color.toARGB32()},
          onChanged: (_, value) =>
              _setColor(context, colorFromArgb32(value as int)),
          resetLabel: l10n.videoEditorEffectLookReset,
          onReset: color.toARGB32() == setting.defaultColor
              ? null
              : () => _setColor(context, type.defaultColor),
        ),
      ],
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
