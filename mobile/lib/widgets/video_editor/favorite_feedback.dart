// ABOUTME: Starring in the pickers of the video editor: the tile and the star
// ABOUTME: button that do it, and the feedback both share: a haptic tap, a
// ABOUTME: snack bar, and a pop of the star.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/favorite_toggle_result.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/video_editor/video_editor_category_picker.dart';
import 'package:unified_logger/unified_logger.dart';

/// Where the star and the settings button sit over the preview: this far
/// above the picker, [_buttonSize] high and [_buttonInset] in from the sides.
const double _buttonGap = 12;
const double _buttonSize = 48;
const double _buttonInset = 16;

/// A confirmation, quicker to read than a snack bar's usual four seconds.
const Duration _snackBarDuration = Duration(seconds: 3);

/// Stars an effect or a filter, or unstars it, and completes with what that
/// did once it is saved.
typedef ToggleFavorite = Future<FavoriteToggleResult> Function();

/// Runs [toggle] on the effect or filter named [label] to the user, from a
/// tile of its picker or the star over the preview.
///
/// A haptic tap answers the finger at once. Once the change is saved, a snack
/// bar says what it did, or that it failed, between the star and the settings
/// button above the picker, so it covers neither the picker nor the buttons.
/// Screen readers read the snack bar out. A new toggle replaces the snack bar
/// of the one before.
void _toggleWithFeedback(
  BuildContext context, {
  required String label,
  required ToggleFavorite toggle,
}) {
  unawaited(HapticFeedback.mediumImpact());
  runDetached(
    _toggleAndReport(context, label: label, toggle: toggle),
    'toggle a video editor favourite',
    logName: 'FavoriteFeedback',
    category: LogCategory.video,
  );
}

Future<void> _toggleAndReport(
  BuildContext context, {
  required String label,
  required ToggleFavorite toggle,
}) async {
  final result = await toggle();
  if (!context.mounted) return;
  final l10n = context.l10n;
  ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(
      DivineSnackbarContainer.snackBar(
        switch (result) {
          .added => l10n.videoEditorEffectAddedToFavorites(label),
          .removed => l10n.videoEditorEffectRemovedFromFavorites(label),
          .failed => l10n.videoEditorEffectFavoriteFailed,
        },
        error: result == .failed,
        duration: _snackBarDuration,
        margin: EdgeInsets.fromLTRB(
          _buttonInset + _buttonSize + 8,
          0,
          _buttonInset + _buttonSize + 8,
          VideoEditorCategoryPicker.heightOf(context) + _buttonGap,
        ),
      ),
    );
}

/// What toggling the item named [label] does, for tooltips and screen
/// readers.
String _toggleLabel(
  BuildContext context, {
  required String label,
  required bool isFavorite,
}) => isFavorite
    ? context.l10n.videoEditorEffectRemoveFromFavorites(label)
    : context.l10n.videoEditorEffectAddToFavorites(label);

/// The star over the preview, at the left edge just above the picker: stars
/// the picked effect or filter, so its picker shows it under Favorites, or
/// takes it out of the favourites.
///
/// A haptic tap answers at once, a snack bar says what was saved, and the
/// star pops when it turns on; see [FavoritePop].
class FavoriteButton extends StatelessWidget {
  /// Creates the star of the item named [label].
  const FavoriteButton({
    required this.label,
    required this.isFavorite,
    required this.toggle,
    super.key,
  });

  /// The item's name, as its tile shows it.
  final String label;

  /// Whether the item is a favourite.
  final bool isFavorite;

  /// Stars the item, or unstars it.
  final ToggleFavorite toggle;

  @override
  Widget build(BuildContext context) {
    final action = _toggleLabel(context, label: label, isFavorite: isFavorite);
    return FavoritePop(
      isFavorite: isFavorite,
      child: DivineIconButton(
        icon: isFavorite ? .starFill : .star,
        type: isFavorite ? .primary : .secondary,
        size: .small,
        tooltip: action,
        semanticLabel: action,
        onPressed: () =>
            _toggleWithFeedback(context, label: label, toggle: toggle),
      ),
    );
  }
}

/// A [VideoEditorCategoryPickerTile] that stars its item, or unstars it, when
/// it is pressed and held, with the feedback of [FavoriteButton].
///
/// A favourite's tile wears a small star, which pops when it is starred.
class FavoritePickerTile extends StatelessWidget {
  /// Creates the tile of the item named [label].
  const FavoritePickerTile({
    required this.label,
    required this.isSelected,
    required this.isFavorite,
    required this.onTap,
    required this.toggle,
    required this.preview,
    super.key,
  });

  /// The item's name, shown under the frame and read by screen readers.
  final String label;

  /// Whether this is the picked item.
  final bool isSelected;

  /// Whether the item is a favourite.
  final bool isFavorite;

  /// Picks the item.
  final VoidCallback onTap;

  /// Stars the item, or unstars it.
  final ToggleFavorite toggle;

  /// Fills the frame, inside its border.
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    // The badge stays in the tree, so it can pop when the item is starred.
    return Stack(
      fit: .expand,
      clipBehavior: .none,
      children: [
        VideoEditorCategoryPickerTile(
          label: label,
          isSelected: isSelected,
          onTap: onTap,
          onLongPress: () =>
              _toggleWithFeedback(context, label: label, toggle: toggle),
          longPressHint: _toggleLabel(
            context,
            label: label,
            isFavorite: isFavorite,
          ),
          preview: preview,
        ),
        _FavoriteBadge(isFavorite: isFavorite),
      ],
    );
  }
}

/// The small star in the top corner of a favourite's tile. It pops in
/// when the item is starred on this tile; see [FavoritePop].
class _FavoriteBadge extends StatelessWidget {
  const _FavoriteBadge({required this.isFavorite});

  final bool isFavorite;

  @override
  Widget build(BuildContext context) {
    // The tile tells screen readers what a press and hold does instead.
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Align(
          alignment: .topCenter,
          child: SizedBox.square(
            dimension: VideoEditorCategoryPickerTile.previewSize,
            child: Align(
              alignment: AlignmentDirectional.topEnd,
              child: Padding(
                padding: const .all(5),
                child: FavoritePop(
                  isFavorite: isFavorite,
                  appear: true,
                  child: isFavorite
                      ? const DecoratedBox(
                          decoration: BoxDecoration(
                            color: VineTheme.scrim50,
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: .all(2),
                            child: DivineIcon(
                              icon: .starFill,
                              size: 12,
                              color: VineTheme.accentYellow,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pops [child] when [isFavorite] turns true: it grows past its size and
/// settles back while a ring in the favourite yellow spreads from it and
/// fades, so starring something shows where it happened.
///
/// Only on turning true: built already a favourite, as a tile scrolled into
/// view or a new favourites section, it stays still. With [appear] the pop
/// starts from nothing, for a star that was not shown before. Nothing moves
/// when the system asks for reduced motion.
class FavoritePop extends StatefulWidget {
  /// Creates the pop around [child].
  const FavoritePop({
    required this.isFavorite,
    required this.child,
    this.appear = false,
    super.key,
  });

  /// Whether the item is a favourite.
  final bool isFavorite;

  /// Whether [child] grows from nothing rather than from its size.
  final bool appear;

  /// What pops.
  final Widget child;

  @override
  State<FavoritePop> createState() => _FavoritePopState();
}

class _FavoritePopState extends State<FavoritePop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    value: 1,
  );

  late final Animation<double> _grow = TweenSequence([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: widget.appear ? 0 : 1,
        end: 1.45,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1.45,
        end: 1,
      ).chain(CurveTween(curve: Curves.easeInOutBack)),
      weight: 60,
    ),
  ]).animate(_controller);

  late final Animation<double> _ring = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void didUpdateWidget(FavoritePop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isFavorite && !oldWidget.isFavorite && !context.reduceMotion) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) => Stack(
        alignment: .center,
        clipBehavior: .none,
        children: [
          if (_controller.isAnimating)
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: 1 - _ring.value,
                  child: Transform.scale(
                    scale: 1 + 1.4 * _ring.value,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.fromBorderSide(
                          BorderSide(color: VineTheme.accentYellow, width: 2),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Transform.scale(scale: _grow.value, child: child),
        ],
      ),
    );
  }
}
