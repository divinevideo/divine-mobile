// ABOUTME: The buttons floating over the tapped cell of the split-screen
// ABOUTME: layout: another clip for it, or none

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_keyboard_target.dart';

/// Replace and remove on a dark pill over the middle of [cell], one above the
/// other where the cell is too narrow for a row. A window has them next to it,
/// because they would cover most of it, and so has a cell they would cover
/// whole.
///
/// Belongs in a [Stack] as big as the [frame], on top of the cells. The pill
/// only takes taps: a pan that starts on it moves the footage underneath.
class SplitScreenCellActions extends StatelessWidget {
  const SplitScreenCellActions({
    required this.cell,
    required this.frame,
    required this.isWindow,
    required this.isHidden,
    required this.onReplace,
    required this.onRemove,
    super.key,
  });

  /// Where the cell sits in the [frame].
  final Rect cell;
  final Size frame;

  /// Whether the cell is a small one lying on top of another.
  final bool isWindow;

  /// Whether the pill steps aside, while the footage under it is moved.
  final bool isHidden;

  final VoidCallback onReplace;
  final VoidCallback onRemove;

  /// Side of a button, and of its tap target.
  static const double _buttonSize = 48;
  static const double _padding = 4;

  /// How far the pill keeps from the frame's edges, and from a cell it is next
  /// to.
  static const double _margin = 8;

  static const double _long = 2 * _buttonSize + 2 * _padding;
  static const double _short = _buttonSize + 2 * _padding;

  /// The size of the pill over the middle of a cell of size [cell].
  static Size sizeOver(Size cell) =>
      cell.width >= _long + 2 * _margin || cell.width >= cell.height
      ? const Size(_long, _short)
      : const Size(_short, _long);

  /// Whether the pill goes next to a cell of size [cell], rather than over it
  /// where it would leave too little to tap.
  static bool isNextTo(Size cell, {required bool isWindow}) {
    final over = sizeOver(cell);
    return isWindow ||
        (cell.width < over.width + 2 * _margin &&
            cell.height < over.height + 2 * _margin);
  }

  @override
  Widget build(BuildContext context) {
    final isBeside = isNextTo(cell.size, isWindow: isWindow);
    final size = isBeside ? const Size(_long, _short) : sizeOver(cell.size);
    final isRow = size.width > size.height;

    final above = cell.top - _margin - size.height / 2;
    final centreY = switch (isBeside) {
      false => cell.center.dy,
      true when above - size.height / 2 >= _margin => above,
      true => cell.bottom + _margin + size.height / 2,
    };

    // Centred as far as the frame leaves room.
    double start(double centre, double extent, double limit) => math.max(
      _margin,
      math.min(centre - extent / 2, limit - _margin - extent),
    );

    return Positioned.fromRect(
      rect:
          Offset(
            start(cell.center.dx, size.width, frame.width),
            start(centreY, size.height, frame.height),
          ) &
          size,
      child: IgnorePointer(
        ignoring: isHidden,
        child: AnimatedOpacity(
          opacity: isHidden ? 0 : 1,
          duration: const Duration(milliseconds: 150).autoReduceMotion(context),
          // A tap beside the round ends belongs to the cell that shows there,
          // which can be another one.
          child: ClipPath.shape(
            shape: const StadiumBorder(),
            // Takes a tap between the buttons, which the cell would answer.
            child: GestureDetector(
              behavior: .translucent,
              excludeFromSemantics: true,
              onTap: () {},
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: ColoredBox(color: VineTheme.scrim80),
                    ),
                  ),
                  Padding(
                    padding: const .all(_padding),
                    child: Flex(
                      direction: isRow ? .horizontal : .vertical,
                      children: [
                        _ActionButton(
                          icon: .arrowsClockwise,
                          label: context.l10n.videoEditorLayoutReplaceClipLabel,
                          onTap: isHidden ? null : onReplace,
                        ),
                        _ActionButton(
                          icon: .trash,
                          label: context.l10n.videoEditorLayoutRemoveClipLabel,
                          onTap: isHidden ? null : onRemove,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final DivineIconName icon;
  final String label;

  /// `null` while the buttons are hidden, which also lets go of a finger that
  /// was already held on this one.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: SplitScreenKeyboardTarget(
        onActivate: onTap,
        builder: (context, {required isFocused}) => GestureDetector(
          behavior: .translucent,
          onTap: onTap,
          child: SizedBox.square(
            dimension: SplitScreenCellActions._buttonSize,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: .circle,
                  border: isFocused
                      ? .all(width: 2, color: VineTheme.whiteText)
                      : null,
                ),
                child: Center(
                  child: DivineIcon(icon: icon, color: VineTheme.whiteText),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
