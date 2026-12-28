// ABOUTME: Common actions below the clip strip when the editor opens.
// ABOUTME: Timeline reveals the full tracks and advanced editing tools.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/filter_editor/video_editor_filter_bloc.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/filter_editor/open_filter_editor.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';

/// Primary tools in the editor's initial clip view.
class VideoEditorMainBottomBar extends StatelessWidget {
  const VideoEditorMainBottomBar({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = VideoEditorScope.of(context);
    final l10n = context.l10n;
    return SafeArea(
      top: false,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.25,
        child: SizedBox(
          height: VideoEditorConstants.bottomBarHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Keep all five actions in view on phones. Only scroll if even
              // five minimum tap targets cannot fit in a split window.
              final width = constraints.maxWidth.clamp(5 * 48.0, 500.0);
              return Center(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: width,
                    child: Row(
                      children: [
                        _ActionButton(
                          label: l10n.videoEditorLibraryLabel,
                          icon: .images,
                          onTap: scope.onOpenClipsEditor,
                        ),
                        _ActionButton(
                          label: l10n.videoEditorTextLabel,
                          icon: .textAa,
                          onTap: () => scope.editor?.openTextEditor(),
                        ),
                        _ActionButton(
                          label: l10n.videoEditorFilterLabel,
                          icon: .circlesThree,
                          onTap: () => openFilterEditor(
                            context.read<VideoEditorFilterBloc>(),
                            scope,
                          ),
                        ),
                        _ActionButton(
                          label: l10n.videoEditorStickers,
                          icon: .sticker,
                          onTap: scope.onAddStickers,
                        ),
                        _ActionButton(
                          label: l10n.videoEditorTimelineLabel,
                          icon: .stackSimple,
                          onTap: () => context.read<VideoEditorMainBloc>().add(
                            const VideoEditorTimelineOpened(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final DivineIconName icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        label: label,
        button: true,
        onTap: onTap,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: .circular(16),
          child: Column(
            mainAxisAlignment: .center,
            crossAxisAlignment: .stretch,
            spacing: 6,
            children: [
              Center(
                child: DivineIcon(
                  icon: icon,
                  color: context.vineColors.accentPositive,
                ),
              ),
              Text(
                label,
                maxLines: 2,
                overflow: .ellipsis,
                style: VineTheme.bodySmallFont(
                  color: context.vineColors.primaryText,
                ),
                textAlign: .center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
