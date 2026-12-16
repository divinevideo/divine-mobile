// ABOUTME: Color panel of the text editor, shown in place of the keyboard: a
// ABOUTME: single color from the palette, or a color gradient across the
// ABOUTME: letters (#10398); keeps the bloc and the live TextEditor in step.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/text_editor/video_editor_text_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/text_editor/text_gradient_controls.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_editor_text_panel_tabs.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_text_editor_scope.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_picker_sheet.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show TextGradient;

/// The color controls of the text editor: a Solid | Gradient toggle over the
/// palette or the gradient controls.
///
/// Every change is written to the [TextEditorState] behind
/// [VideoTextEditorScope], so the text being typed shows it at once and the
/// layer the editor returns carries it, and to [VideoEditorTextBloc], which
/// the controls read.
class VideoEditorTextColorPanel extends StatelessWidget {
  /// Creates the panel.
  const VideoEditorTextColorPanel({super.key});

  void _setColor(BuildContext context, Color color) {
    VideoTextEditorScope.of(context).editor.primaryColor = color;
    context.read<VideoEditorTextBloc>().add(
      VideoEditorTextColorSelected(color),
    );
  }

  void _setGradient(BuildContext context, TextGradient? gradient) {
    VideoTextEditorScope.of(context).editor.setGradient(gradient);
    context.read<VideoEditorTextBloc>().add(
      VideoEditorTextGradientChanged(gradient),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (color, gradient) = context.select(
      (VideoEditorTextBloc bloc) => (bloc.state.color, bloc.state.gradient),
    );
    // Scrolls as a whole, toggle included, once the editor caps its height
    // so it does not grow over the text being edited at a large text size.
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: .min,
        children: [
          Padding(
            padding: const .fromLTRB(16, 24, 16, 0),
            child: VideoEditorTextPanelTabs<bool>(
              tabs: [
                VideoEditorTextPanelTab(
                  value: false,
                  label: context.l10n.videoEditorTextFillSolid,
                ),
                VideoEditorTextPanelTab(
                  value: true,
                  label: context.l10n.videoEditorTextFillGradient,
                ),
              ],
              selected: gradient != null,
              onSelected: (useGradient) => _setGradient(
                context,
                useGradient
                    ? context
                          .read<VideoEditorTextBloc>()
                          .state
                          .gradientToRestore
                    : null,
              ),
            ),
          ),
          if (gradient != null)
            Padding(
              // No horizontal padding: the rows scroll out to the screen edge.
              padding: .only(
                top: 24,
                bottom: 24 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              child: TextGradientControls(
                horizontalPadding: 16,
                gradient: gradient,
                onChanged: (gradient) => _setGradient(context, gradient),
              ),
            )
          else
            VideoEditorColorPickerSheet(
              selectedColor: color,
              onColorSelected: (color) => _setColor(context, color),
            ),
        ],
      ),
    );
  }
}
