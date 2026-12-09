// ABOUTME: Stars an effect or unstars it, with the feedback both ways of doing
// ABOUTME: so share: a haptic tap, a snack bar, and a pop of the star.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/effect_shortcuts/effect_shortcuts_cubit.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/video_editor/video_editor_category_picker.dart';
import 'package:unified_logger/unified_logger.dart';

/// Where the star and the settings button sit over the preview: this far
/// above the effects picker, [_buttonSize] high and [_buttonInset] in from the
/// sides.
const double _buttonGap = 12;
const double _buttonSize = 48;
const double _buttonInset = 16;

/// A confirmation, quicker to read than a snack bar's usual four seconds.
const Duration _snackBarDuration = Duration(seconds: 3);

/// Stars [type], or unstars it, from a tile of the effects picker or the star
/// over the preview, named [label] to the user.
///
/// A haptic tap answers the finger at once. Once the change is saved, a snack
/// bar says what it did, or that it failed, between the star and the settings
/// button above the picker, so it covers neither the picker nor the buttons.
/// Screen readers read the snack bar out. A new toggle replaces the snack bar
/// of the one before.
void toggleFavoriteEffect(
  BuildContext context,
  EditorEffectType type, {
  required String label,
}) {
  unawaited(HapticFeedback.mediumImpact());
  runDetached(
    _toggleAndReport(context, type, label: label),
    'toggle a favourite effect',
    logName: 'FavoriteEffectFeedback',
    category: LogCategory.video,
  );
}

Future<void> _toggleAndReport(
  BuildContext context,
  EditorEffectType type, {
  required String label,
}) async {
  final result = await context.read<EffectShortcutsCubit>().toggleFavorite(
    type,
  );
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

/// Pops [child] when [isFavorite] turns true: it grows past its size and
/// settles back while a ring in the favourite yellow spreads from it and
/// fades, so starring an effect shows where it happened.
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

  /// Whether the effect is a favourite.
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
