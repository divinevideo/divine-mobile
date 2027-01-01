// ABOUTME: Spinner that takes an icon button's place while its action runs.
// ABOUTME: Keeps the button's size, so nothing around it moves.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';

/// Stands in for a small [DivineIconButton], at its size with large text too,
/// while what it started is still running.
class IconButtonSpinner extends StatelessWidget {
  /// Creates the spinner.
  const IconButtonSpinner({super.key});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: DivineIcon.scaleSize(context, 48),
    child: Center(
      child: SizedBox.square(
        dimension: DivineIcon.scaleSize(context, 24),
        child: DivineCircularProgressIndicator(
          color: context.vineColors.accentBrand,
          strokeWidth: 2.5,
          semanticsLabel: context.l10n.commonLoading,
        ),
      ),
    ),
  );
}
