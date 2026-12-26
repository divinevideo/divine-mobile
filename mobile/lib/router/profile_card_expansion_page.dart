// ABOUTME: Page that opens the profile card into the full profile: the card's
// ABOUTME: surface grows while its content cross-fades into the profile's.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/widgets/profile/profile_card_expansion.dart';

/// Shows [child], the full profile, by growing the card of [expansion].
///
/// Closing it slides it down, except when swiping back from the edge, which
/// moves it as any other page.
class ProfileCardExpansionPage extends Page<void> {
  /// Creates the page.
  const ProfileCardExpansionPage({
    required this.expansion,
    required this.child,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  /// The card this page grows from.
  final ProfileCardExpansion expansion;

  /// The full profile.
  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) =>
      _ProfileCardExpansionRoute(page: this);
}

class _ProfileCardExpansionRoute extends PageRoute<void> {
  _ProfileCardExpansionRoute({required ProfileCardExpansionPage page})
    : super(settings: page);

  ProfileCardExpansionPage get _page => settings as ProfileCardExpansionPage;

  ProfileCardExpansion get _expansion => _page.expansion;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 360);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 320);

  /// Without a card to grow from, as with reduced motion, the page fades in.
  bool get _grows => _expansion.cardRect != null;

  @override
  void install() {
    super.install();
    animation!.addStatusListener((status) {
      if (status.isCompleted) _expansion.cover();
    });
  }

  @override
  TickerFuture didPush() {
    final pushed = super.didPush();
    if (!_grows) return pushed;
    // The profile's first frame is a heavy one. Started now, the animation
    // would spend it and jump.
    controller!.stop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!isActive || controller!.status == AnimationStatus.reverse) return;
      controller!.forward();
    });
    return pushed;
  }

  @override
  void dispose() {
    // Closed on its way up, it gives the card back.
    if (!_expansion.hasCovered) _expansion.reset();
    super.dispose();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: _page.child,
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final isSwipingBack = popGestureInProgress;
    // The platform's own transition stays in charge of the swipe back and of
    // the pages that open on top. For the rest it is told nothing moves.
    final page = Theme.of(context).pageTransitionsTheme.buildTransitions(
      this,
      context,
      isSwipingBack ? animation : kAlwaysCompleteAnimation,
      secondaryAnimation,
      child,
    );
    if (_expansion.hasCovered) {
      // Stays in the tree while swiping back: the swipe lives below it.
      return _SlideDown(
        progress: isSwipingBack ? 1 : animation.value,
        child: page,
      );
    }
    if (!_grows) return FadeTransition(opacity: animation, child: page);
    return _Growth(
      progress: animation.value,
      expansion: _expansion,
      child: page,
    );
  }
}

class _SlideDown extends StatelessWidget {
  const _SlideDown({required this.progress, required this.child});

  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Opacity(opacity: progress, child: child);
    }
    return FractionalTranslation(
      translation: Offset(0, Curves.easeInOutCubic.transform(1 - progress)),
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(
            progress == 1 ? 0 : VineTheme.bottomSheetBorderRadius,
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Opens the card's surface up to the whole screen. What is on it stays put
/// and cross-fades, so the edge is all that moves.
class _Growth extends StatelessWidget {
  const _Growth({
    required this.progress,
    required this.expansion,
    required this.child,
  });

  /// The card has mostly gone before the profile shows, so their texts do not
  /// tangle.
  static const _cardFade = Interval(0, 0.35, curve: Curves.easeOut);
  static const _pageFade = Interval(0.15, 0.75, curve: Curves.easeInOut);

  /// Sets off at once, as under a finger that just let go, and lands softly.
  static const _motion = Cubic(0.3, 0, 0, 1);

  /// The least that still paints. The profile is painted before anything
  /// moves, rather than in the middle of the animation.
  static const double _leastOpacity = 1 / 255;

  final double progress;
  final ProfileCardExpansion expansion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = _motion.transform(progress);
    final card = expansion.cardRect!;
    final screen = Offset.zero & expansion.screenSize;
    final surface = Rect.lerp(card, screen, t)!;
    return Stack(
      children: [
        Positioned.fromRect(
          rect: surface,
          child: ClipRRect(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(
                ui.lerpDouble(VineTheme.bottomSheetBorderRadius, 0, t)!,
              ),
            ),
            child: ColoredBox(
              color: context.vineColors.surface,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fromRect(
                    rect: screen.shift(-surface.topLeft),
                    child: Opacity(
                      opacity: math.max(
                        _leastOpacity,
                        _pageFade.transform(progress),
                      ),
                      child: child,
                    ),
                  ),
                  Positioned.fromRect(
                    rect: (card.topLeft - surface.topLeft) & expansion.cardSize,
                    child: IgnorePointer(
                      child: RawImage(
                        image: expansion.cardPicture,
                        fit: BoxFit.fill,
                        opacity: AlwaysStoppedAnimation(
                          1 - _cardFade.transform(progress),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
