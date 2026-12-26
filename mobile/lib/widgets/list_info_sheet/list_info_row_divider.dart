// ABOUTME: The line between two rows of the list info sheet.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Separates two rows of the list info sheet.
class ListInfoRowDivider extends StatelessWidget {
  /// Creates the divider.
  const ListInfoRowDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      color: context.vineColors.outlineDisabled,
    );
  }
}
