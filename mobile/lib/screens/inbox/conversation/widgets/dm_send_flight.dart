// ABOUTME: Carries what is sent from the composer's field up to its bubble in
// ABOUTME: the thread, as one picture moving between the two places.

import 'dart:async';

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_unfold.dart';

/// Names a sent attachment the same way on both ends of its flight.
///
/// A clip is named by its id. Other videos, drafts and stickers of one kind
/// are told apart by the order they are sent in.
abstract final class DmSendFlightKeys {
  /// A library or camera clip.
  static String clip(String clipId) => 'clip:$clipId';

  /// A gallery video.
  static const String video = 'video';

  /// A draft.
  static const String draft = 'draft';

  /// A Divine sticker, by its file name.
  static String sticker(String fileName) => 'sticker:$fileName';

  /// A message's row in the thread, by its content.
  static String message(String content) => 'message:$content';
}

/// Shows pictures flying from the composer's field to the bubbles they
/// become, above [child], which holds both.
///
/// The field [DmSendFlightScopeState.launch]es a picture when an attachment
/// leaves it to be sent. A [DmSendFlightTarget] in the thread that shows up
/// for the same key stays hidden while the picture flies to it. Once the
/// picture covers it exactly, the target shows under it and the picture fades
/// away on top. A launch without a picture marks a message's row instead,
/// which opens up from the bottom and fades in as it shows.
/// Every launch also ticks [DmSendFlightScopeState.sends], so the thread can
/// go back to its newest message, where the bubbles show up. A picture whose
/// bubble does not show up in time fades where it waits. Pictures are seen
/// only within the [DmSendFlightBounds] below, when there is one. Nothing
/// flies under reduced motion.
class DmSendFlightScope extends StatefulWidget {
  const DmSendFlightScope({required this.child, super.key});

  final Widget child;

  /// The nearest scope above [context], or null.
  static DmSendFlightScopeState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<DmSendFlightScopeState>();

  @override
  State<DmSendFlightScope> createState() => DmSendFlightScopeState();
}

class DmSendFlightScopeState extends State<DmSendFlightScope>
    with TickerProviderStateMixin {
  /// How long a picture takes from the field to its bubble.
  static const Duration flightDuration = Duration(milliseconds: 420);

  /// How long a picture that reached its bubble takes to fade away on top of
  /// it.
  static const Duration landingDuration = Duration(milliseconds: 120);

  /// How long a picture waits for its bubble before it fades out.
  static const Duration arrivalTimeout = Duration(milliseconds: 1500);

  /// How long a bubble that showed up first waits for its picture.
  static const Duration earlyArrivalWindow = Duration(milliseconds: 500);

  /// The point of a picture's flight at which it covers its bubble.
  ///
  /// Before it the bubble stays hidden, so it never shows beside a picture
  /// still on its way; after it the bubble shows under the picture, which
  /// fades away on top of it rather than blending with it.
  static final double _arrival =
      flightDuration.inMicroseconds /
      (flightDuration + landingDuration).inMicroseconds;

  final List<_Flight> _flights = [];
  final List<_EarlyArrival> _earlyArrivals = [];
  _DmSendFlightBoundsState? _bounds;
  final ValueNotifier<int> _sends = ValueNotifier(0);

  /// Notifies on every [launch], under reduced motion too, as something is
  /// sent.
  Listenable get sends => _sends;

  /// Starts [picture] flying from [from], in global coordinates, to the next
  /// target that shows up for [key]. [fromRadius] is the corner radius the
  /// picture has where it starts. Without a picture, the next target that
  /// shows up for [key] opens up into its place instead.
  void launch({
    required String key,
    Rect from = Rect.zero,
    Widget? picture,
    double fromRadius = 0,
  }) {
    if (!mounted) return;
    _sends.value++;
    if (MediaQuery.disableAnimationsOf(context)) return;
    final flight = _Flight(
      key: key,
      from: from,
      fromRadius: fromRadius,
      picture: picture,
      controller: AnimationController(
        vsync: this,
        duration: picture == null
            ? flightDuration
            : flightDuration + landingDuration,
      ),
    );
    setState(() => _flights.add(flight));
    // A row already on screen does not open up again.
    final early = picture == null
        ? null
        : _earlyArrivals.firstWhereOrNull((a) => a.key == key);
    if (early != null) {
      _earlyArrivals.remove(early);
      early.timer.cancel();
      _land(flight, early.target);
      early.target._hide();
      return;
    }
    flight.timeout = Timer(arrivalTimeout, () => _fade(flight));
  }

  /// Called by [target] when it first shows; returns whether a picture flies
  /// to it, in which case the target hides until [DmSendFlightTargetState.reveal].
  bool _arrive(String key, DmSendFlightTargetState target) {
    final flight = _flights.firstWhereOrNull(
      (f) => f.key == key && f.target == null && !f.fading,
    );
    if (flight != null) {
      flight.timeout?.cancel();
      _land(flight, target);
      return flight.picture != null;
    }
    // The bubble can show before its picture leaves the field: a draft is
    // queued before the field lets it go.
    if (!target.widget.canShowFirst) return false;
    _earlyArrivals.add(
      _EarlyArrival(
        key: key,
        target: target,
        timer: Timer(earlyArrivalWindow, () {
          _earlyArrivals.removeWhere((a) => a.target == target);
        }),
      ),
    );
    return false;
  }

  void _leave(DmSendFlightTargetState target) {
    _earlyArrivals.removeWhere((a) {
      if (a.target != target) return false;
      a.timer.cancel();
      return true;
    });
    // A bubble that goes before its picture lands ends the flight there. The
    // tree is locked while the bubble is disposed, so the picture goes after
    // this frame.
    for (final flight in _flights) {
      if (flight.target != target) continue;
      flight.ended = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _remove(flight);
      });
    }
  }

  /// Flies [flight] to [target], which the caller hides, and fades the
  /// target in as the picture lands; or opens up a target that no picture
  /// flies to.
  void _land(_Flight flight, DmSendFlightTargetState target) {
    flight.target = target;
    if (flight.picture == null) {
      target._entrance = CurvedAnimation(
        parent: flight.controller,
        curve: Curves.easeOutCubic,
      );
    } else {
      target._landing = CurvedAnimation(
        parent: flight.controller,
        curve: Threshold(_arrival),
      );
    }
    unawaited(
      flight.controller.forward().whenComplete(() {
        if (!mounted) return;
        _remove(flight);
      }),
    );
  }

  void _fade(_Flight flight) {
    if (!mounted || flight.target != null) return;
    // Nothing is drawn for a row that did not show.
    if (flight.picture == null) return _remove(flight);
    setState(() => flight.fading = true);
    unawaited(
      flight.controller
          .animateTo(1, duration: const Duration(milliseconds: 200))
          .whenComplete(() {
            if (mounted) _remove(flight);
          }),
    );
  }

  void _remove(_Flight flight) {
    if (!_flights.contains(flight)) return;
    flight.target?.reveal();
    flight.timeout?.cancel();
    setState(() => _flights.remove(flight));
    // The target lets go of the flight's animation in this frame.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => flight.controller.dispose(),
    );
  }

  @override
  void dispose() {
    for (final flight in _flights) {
      flight.dispose();
    }
    for (final early in _earlyArrivals) {
      early.timer.cancel();
    }
    _sends.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        for (final flight in _flights)
          if (flight.picture != null)
            _FlyingPicture(key: ObjectKey(flight), flight: flight, scope: this),
      ],
    );
  }
}

/// Marks where a sent attachment or message lands in the thread, under
/// [flightKey].
///
/// Hidden while a picture flies to it, and opening up from the bottom when
/// it is the row of a message just sent; shown as it is otherwise. Without a
/// [DmSendFlightScope] above, it just shows [child].
class DmSendFlightTarget extends StatefulWidget {
  const DmSendFlightTarget({
    required this.flightKey,
    required this.child,
    this.radius = 0,
    this.canShowFirst = true,
    super.key,
  });

  final String flightKey;

  /// Whether the target can show before its picture leaves the field, and
  /// should wait a moment for it. False for a message's row, which nothing
  /// flies to.
  final bool canShowFirst;

  /// The corner radius of [child], which the picture takes on as it lands.
  final double radius;

  final Widget child;

  @override
  State<DmSendFlightTarget> createState() => DmSendFlightTargetState();
}

class DmSendFlightTargetState extends State<DmSendFlightTarget> {
  DmSendFlightScopeState? _scope;
  bool _hidden = false;

  /// While hidden, whether its picture has reached it: the target shows,
  /// under the picture, from then on.
  Animation<double>? _landing;

  /// How far a message's row has opened up since it was sent.
  Animation<double>? _entrance;

  /// False while the target is being taken out of the tree, when its place
  /// can no longer be read.
  bool _active = true;

  @override
  void initState() {
    super.initState();
    _scope = DmSendFlightScope.maybeOf(context);
    _hidden = _scope?._arrive(widget.flightKey, this) ?? false;
  }

  /// Where the target is on screen, or null once it is gone.
  Rect? get _globalRect {
    if (!mounted || !_active) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// Hides a target that showed up before its picture left the field.
  void _hide() {
    if (mounted && !_hidden) setState(() => _hidden = true);
  }

  /// Shows the target as it is once its picture has landed or it has opened
  /// up.
  void reveal() {
    final opening = _entrance != null;
    _landing = null;
    _entrance = null;
    if (mounted && (_hidden || opening)) setState(() => _hidden = false);
  }

  @override
  void activate() {
    super.activate();
    _active = true;
  }

  @override
  void deactivate() {
    _active = false;
    super.deactivate();
  }

  @override
  void dispose() {
    _scope?._leave(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entrance = _entrance;
    // The same widgets every time, so the child keeps its state when the
    // target is revealed.
    return AnimatedBuilder(
      animation: entrance ?? kAlwaysCompleteAnimation,
      builder: (_, child) => DmUnfold(
        extent: entrance?.value ?? 1,
        child: child,
      ),
      child: FadeTransition(
        opacity: _hidden
            ? _landing ?? kAlwaysDismissedAnimation
            : entrance ?? kAlwaysCompleteAnimation,
        child: widget.child,
      ),
    );
  }
}

/// Where flying pictures can be seen: from this widget's top edge, its
/// corners rounded by [radius], down to the bottom of the [DmSendFlightScope]
/// above. A picture passing over what sits above it, such as an app bar, is
/// hidden there, as the bubbles it flies to are.
class DmSendFlightBounds extends StatefulWidget {
  const DmSendFlightBounds({required this.child, this.radius = 0, super.key});

  /// The corner radius of the top of [child].
  final double radius;

  final Widget child;

  @override
  State<DmSendFlightBounds> createState() => _DmSendFlightBoundsState();
}

class _DmSendFlightBoundsState extends State<DmSendFlightBounds> {
  DmSendFlightScopeState? _scope;
  bool _active = true;

  @override
  void initState() {
    super.initState();
    _scope = DmSendFlightScope.maybeOf(context)?.._bounds = this;
  }

  Rect? get _globalRect {
    if (!mounted || !_active) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  void activate() {
    super.activate();
    _active = true;
  }

  @override
  void deactivate() {
    _active = false;
    super.deactivate();
  }

  @override
  void dispose() {
    if (_scope?._bounds == this) _scope?._bounds = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _Flight {
  _Flight({
    required this.key,
    required this.from,
    required this.fromRadius,
    required this.controller,
    this.picture,
  });

  final String key;
  final Rect from;
  final double fromRadius;

  /// What flies; null for a message's row, which opens up in place.
  final Widget? picture;
  final AnimationController controller;
  DmSendFlightTargetState? target;
  Timer? timeout;
  bool fading = false;

  /// Its target went before it landed.
  bool ended = false;

  /// Where it was last drawn, kept while its target cannot be read.
  Rect? lastRect;

  void dispose() {
    timeout?.cancel();
    controller.dispose();
  }
}

class _EarlyArrival {
  _EarlyArrival({required this.key, required this.target, required this.timer});

  final String key;
  final DmSendFlightTargetState target;
  final Timer timer;
}

/// One picture on its way, following its target if the thread moves.
class _FlyingPicture extends StatelessWidget {
  const _FlyingPicture({required this.flight, required this.scope, super.key});

  final _Flight flight;
  final DmSendFlightScopeState scope;

  static const Curve _curve = Curves.easeInOutCubic;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: flight.controller,
      builder: (context, _) {
        if (flight.ended) return const SizedBox.shrink();
        // The scope's stack, whose coordinates the picture is placed in.
        final scopeBox = context.findAncestorRenderObjectOfType<RenderBox>();
        if (scopeBox == null || !scopeBox.hasSize) {
          return const SizedBox.shrink();
        }
        final origin = scopeBox.localToGlobal(Offset.zero);
        final value = flight.controller.value;
        final t = Interval(
          0,
          DmSendFlightScopeState._arrival,
          curve: _curve,
        ).transform(value);
        final target = flight.target;
        final to = target?._globalRect;
        final rect = switch ((target, to)) {
          (null, _) => flight.from,
          (_, final to?) => Rect.lerp(flight.from, to, t)!,
          (_, null) => flight.lastRect ?? flight.from,
        };
        flight.lastRect = rect;
        final radius = target == null
            ? flight.fromRadius
            : flight.fromRadius +
                  (target.widget.radius - flight.fromRadius) * t;
        final opacity = flight.fading
            ? 1 - value
            : target != null
            ? 1 - Interval(DmSendFlightScopeState._arrival, 1).transform(value)
            : 1.0;
        final bounds = scope._bounds?._globalRect?.shift(-origin);
        return Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              clipper: bounds == null
                  ? null
                  : _BoundsClipper(
                      RRect.fromLTRBAndCorners(
                        bounds.left,
                        bounds.top,
                        bounds.right,
                        scopeBox.size.height,
                        topLeft: Radius.circular(scope._bounds!.widget.radius),
                        topRight: Radius.circular(
                          scope._bounds!.widget.radius,
                        ),
                      ),
                    ),
              clipBehavior: bounds == null ? Clip.none : Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned.fromRect(
                    rect: rect.shift(-origin),
                    child: Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(radius),
                        child: flight.picture,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Clips flying pictures to a [DmSendFlightBounds].
class _BoundsClipper extends CustomClipper<RRect> {
  const _BoundsClipper(this.bounds);

  final RRect bounds;

  @override
  RRect getClip(Size size) => bounds;

  @override
  bool shouldReclip(_BoundsClipper oldClipper) => oldClipper.bounds != bounds;
}
