import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_field_icon.dart';

class VideoMetadataSelectionTile extends StatefulWidget {
  const VideoMetadataSelectionTile({
    required this.icon,
    required this.semanticsLabel,
    required this.labelText,
    required this.value,
    this.onTap,
    super.key,
  });

  /// Shows at a glance what the field holds.
  final DivineIconName icon;
  final String semanticsLabel;
  final String labelText;
  final String value;

  /// Opens what the field picks from; without it the field only shows
  /// [value].
  final VoidCallback? onTap;

  @override
  State<VideoMetadataSelectionTile> createState() =>
      _VideoMetadataSelectionTileState();
}

class _VideoMetadataSelectionTileState
    extends State<VideoMetadataSelectionTile> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(VideoMetadataSelectionTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: widget.onTap != null,
      label: widget.semanticsLabel,
      value: widget.value,
      child: GestureDetector(
        behavior: .translucent,
        onTap: widget.onTap,
        child: ExcludeSemantics(
          child: Padding(
            padding: const .all(16),
            child: Row(
              children: [
                VideoMetadataFieldIcon(widget.icon),
                const SizedBox(width: VideoMetadataFieldIcon.gap),
                Expanded(
                  child: IgnorePointer(
                    child: DivineTextField(
                      labelText: widget.labelText,
                      contentPadding: .zero,
                      canRequestFocus: false,
                      primaryWhenFilled: true,
                      controller: _controller,
                    ),
                  ),
                ),
                if (widget.onTap != null) ...[
                  const SizedBox(width: 12),
                  DivineIcon(
                    icon: .caretDown,
                    color: context.vineColors.accentPositive,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
