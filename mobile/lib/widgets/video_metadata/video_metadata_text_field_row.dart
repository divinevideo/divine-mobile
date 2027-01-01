import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_field_icon.dart';

/// A text field of the post details form with its [icon] in front.
///
/// Lines up with the form's selection tiles, whose icon sits at the same
/// place. A tap on the icon starts typing, like a tap on the field.
class VideoMetadataTextFieldRow extends StatelessWidget {
  const VideoMetadataTextFieldRow({
    required this.icon,
    required this.focusNode,
    required this.child,
    super.key,
  });

  final DivineIconName icon;

  /// The focus node of [child].
  final FocusNode focusNode;

  /// The field, which brings its own [VideoMetadataFieldIcon.gap] as padding.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: .opaque,
      excludeFromSemantics: true,
      onTap: focusNode.requestFocus,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 16),
        child: Row(
          children: [
            VideoMetadataFieldIcon(icon),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
