// ABOUTME: Hands the profile card over to the full profile it opens into:
// ABOUTME: where the card was and how it looked.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The state one opening of a profile card shares with the full profile.
///
/// Passed to the route as its `extra`. Without it, as on a deep link, the
/// profile opens like any other page.
class ProfileCardExpansion {
  /// Creates the hand-over of one card.
  ProfileCardExpansion({this.displayNameHint, this.avatarUrlHint});

  /// Name the card showed until the profile loaded.
  final String? displayNameHint;

  /// Avatar the card showed until the profile loaded.
  final String? avatarUrlHint;

  /// Marks the card's [RepaintBoundary], which [capture] takes a picture of.
  final GlobalKey cardKey = GlobalKey();

  /// Called once the profile covers the screen, to remove the card under it.
  VoidCallback? onCovered;

  /// Called when the profile closed before that, leaving the card in view.
  VoidCallback? onReturned;

  Size _screenSize = Size.zero;
  Size _cardSize = Size.zero;
  Rect? _cardRect;
  ui.Image? _cardPicture;
  bool _hasCovered = false;

  /// What the card covered of its navigator, down to the bottom edge, or null
  /// before [capture].
  Rect? get cardRect => _cardRect;

  /// Size of the navigator the card and the profile are on.
  Size get screenSize => _screenSize;

  /// How the card looked, or null before [capture].
  ui.Image? get cardPicture => _cardPicture;

  /// Size of [cardPicture]. A card dragged up is shorter than [cardRect].
  Size get cardSize => _cardSize;

  /// Whether the profile already covers the screen.
  bool get hasCovered => _hasCovered;

  /// Takes a picture of the card where it is now.
  ///
  /// Returns false when the card is not on screen, and the profile then has
  /// nothing to open from. Call it right after a frame: a card waiting to be
  /// painted has no picture.
  bool capture() {
    final context = cardKey.currentContext;
    final card = context?.findRenderObject();
    if (context == null || card is! RenderRepaintBoundary || !card.hasSize) {
      return false;
    }
    final screen = Navigator.of(context).overlay?.context.findRenderObject();
    if (screen is! RenderBox) return false;
    _disposePicture();
    final rect = card.localToGlobal(Offset.zero, ancestor: screen) & card.size;
    _screenSize = screen.size;
    _cardSize = card.size;
    _cardRect = Rect.fromLTRB(
      rect.left,
      rect.top,
      rect.right,
      math.max(rect.bottom, screen.size.height),
    );
    _cardPicture = card.toImageSync(
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
    return true;
  }

  /// The profile covers the screen, and the card under it can go.
  void cover() {
    if (_hasCovered) return;
    _hasCovered = true;
    onCovered?.call();
    _disposePicture();
  }

  /// The profile closed before it covered the screen: back to the card.
  void reset() {
    _cardRect = null;
    _disposePicture();
    onReturned?.call();
  }

  void _disposePicture() {
    _cardPicture?.dispose();
    _cardPicture = null;
  }
}
