// ABOUTME: Folds iOS's Reduce Motion into MediaQuery.disableAnimations, so
// ABOUTME: every reduced-motion gate honors it, not only Android's setting

import 'package:flutter/widgets.dart';

/// Sets [MediaQueryData.disableAnimations] below it when the platform asks
/// for reduced motion.
///
/// Flutter sets that flag only from Android's Remove animations. iOS reports
/// Reduce Motion separately, as `AccessibilityFeatures.reduceMotion`, which no
/// [MediaQueryData] field carries (#11667). Every reduced-motion gate in the
/// app and in `divine_ui` reads [MediaQuery.disableAnimationsOf], directly or
/// through `context.reduceMotion`, so adding the iOS flag here, above every
/// route, covers all of them.
///
/// The view's [MediaQuery] does not rebuild when only Reduce Motion changes,
/// since its data stays equal, so this widget listens for the change itself.
///
/// Framework animations driven by an `AnimationController` read the engine
/// flag directly and are not affected.
class PlatformReduceMotion extends StatefulWidget {
  /// Creates a [PlatformReduceMotion].
  const PlatformReduceMotion({required this.child, super.key});

  /// The subtree whose [MediaQuery] reports reduced motion.
  final Widget child;

  @override
  State<PlatformReduceMotion> createState() => _PlatformReduceMotionState();
}

class _PlatformReduceMotionState extends State<PlatformReduceMotion>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAccessibilityFeatures() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final data = MediaQuery.of(context);
    final reduceMotion = View.of(
      context,
    ).platformDispatcher.accessibilityFeatures.reduceMotion;

    // Always wrap, even when nothing changes: inserting the MediaQuery only
    // when the setting flips would rebuild the whole app and lose its state.
    return MediaQuery(
      data: data.copyWith(
        disableAnimations: data.disableAnimations || reduceMotion,
      ),
      child: widget.child,
    );
  }
}
