import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';

/// The icon at the start of a post details field, showing what it holds.
///
/// Decorative: every field already announces its label.
class VideoMetadataFieldIcon extends StatelessWidget {
  const VideoMetadataFieldIcon(this.icon, {super.key});

  /// The gap to the field's text, as in the form's switch rows.
  static const double gap = 16;

  final DivineIconName icon;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: DivineIcon(icon: icon, color: context.vineColors.onSurfaceVariant),
    );
  }
}
