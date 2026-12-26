// ABOUTME: Switches a sub-editor's bottom bar between its picker and the
// ABOUTME: picked item's settings on a spring, with depth, blur and a cascade.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/extensions/media_query_extensions.dart';

/// Switches between the [picker] and the [settings] of the item picked in
/// it, as [showsSettings] says.
///
/// The picker draws back first: it slides a little to the left, shrinks,
/// blurs and fades. The settings then come in from the right, the way the back
/// button in their header points, out of a blur, and the parts of them marked
/// with [VideoEditorSettingsEntrance] follow one another in. Going back plays
/// the same motion the other way round.
///
/// A [spring] drives the switch, so toggling again halfway turns it round
/// from where it is, keeping its speed, instead of jumping.
///
/// The picker stays built while the settings show, with its tickers paused,
/// so on the way back it is where it was left and has no previews to build
/// again. Under reduced motion, the switch is instant.
class VideoEditorSettingsTransition extends StatefulWidget {
  const VideoEditorSettingsTransition({
    required this.showsSettings,
    required this.picker,
    required this.settings,
    super.key,
  });

  /// Critically damped, so it settles without a bounce: nine tenths of the
  /// way there in about 300 ms, like iOS's smooth spring.
  static final SpringDescription spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 180,
  );

  /// Whether the [settings] show, rather than the [picker].
  final bool showsSettings;

  final Widget picker;
  final Widget settings;

  @override
  State<VideoEditorSettingsTransition> createState() =>
      _VideoEditorSettingsTransitionState();
}

class _VideoEditorSettingsTransitionState
    extends State<VideoEditorSettingsTransition>
    with SingleTickerProviderStateMixin {
  /// How far the switch is: 0 shows the picker, 1 the settings.
  late final AnimationController _progress = AnimationController(
    vsync: this,
    value: widget.showsSettings ? 1 : 0,
  );

  @override
  void didUpdateWidget(VideoEditorSettingsTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    final showsSettings = widget.showsSettings;
    if (showsSettings == oldWidget.showsSettings) return;
    if (context.reduceMotion) {
      _progress.value = showsSettings ? 1 : 0;
      return;
    }
    if (showsSettings && _progress.isDismissed) {
      // The settings are first built in this frame, which can take a while.
      // Starting once the frame is out keeps that time from skipping the
      // start of the motion.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.showsSettings) _springTo(showsSettings: true);
      });
      return;
    }
    _springTo(showsSettings: showsSettings);
  }

  void _springTo({required bool showsSettings}) {
    final simulation = SpringSimulation(
      VideoEditorSettingsTransition.spring,
      _progress.value,
      showsSettings ? 1 : 0,
      _progress.velocity,
      snapToEnd: true,
    );
    if (showsSettings) {
      _progress.animateWith(simulation);
    } else {
      _progress.animateBackWith(simulation);
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final picker = widget.picker;
    final settings = widget.settings;
    final showsSettings = widget.showsSettings;
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) {
        final t = _progress.value;
        return ClipRect(
          // The layers slide and blur past the bar's edges only on the way.
          clipBehavior: _progress.isAnimating ? .hardEdge : .none,
          child: Stack(
            alignment: .center,
            children: [
              _Layer(
                key: const ValueKey(#picker),
                hidden: _progress.isCompleted,
                interactive: !showsSettings,
                slide: -0.15 * t,
                scale: 1 - 0.06 * t,
                opacity: 1 - _pickerFade.transform(t),
                blur: 8 * t,
                child: picker,
              ),
              if (showsSettings || !_progress.isDismissed)
                _Layer(
                  key: const ValueKey(#settings),
                  hidden: false,
                  interactive: showsSettings,
                  slide: 0.25 * (1 - t),
                  scale: 1,
                  opacity: _settingsFade.transform(t),
                  blur: 6 * (1 - t),
                  child: _SettingsProgress(
                    progress: _progress,
                    child: settings,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// The picker stays in sight while it draws back, and is gone by the time
  /// the settings are halfway in.
  static const Curve _pickerFade = Interval(0, 0.5, curve: Curves.easeIn);

  /// The settings show as the picker goes, so the two barely overlap.
  static const Curve _settingsFade = Interval(
    0.25,
    0.85,
    curve: Curves.easeOut,
  );
}

/// One side of the switch: the [child] moved across by [slide] of its width,
/// scaled by [scale], at [opacity] and blurred by [blur].
///
/// While [hidden], the [child] stays built, but neither paints, takes part in
/// semantics nor runs its tickers. While not [interactive], it takes no
/// touches and no focus and is left out of semantics, so a keyboard or a
/// screen reader only finds the side the switch is heading to.
///
/// The widgets around the [child] stay the same whatever the values, so the
/// [child] keeps its state all the way.
class _Layer extends StatelessWidget {
  const _Layer({
    required this.hidden,
    required this.interactive,
    required this.slide,
    required this.scale,
    required this.opacity,
    required this.blur,
    required this.child,
    super.key,
  });

  final bool hidden;
  final bool interactive;
  final double slide;
  final double scale;
  final double opacity;
  final double blur;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Offstage(
      offstage: hidden,
      child: TickerMode(
        enabled: !hidden,
        child: IgnorePointer(
          ignoring: !interactive,
          // A hidden side could still take the keyboard focus otherwise.
          child: ExcludeFocus(
            excluding: !interactive,
            child: ExcludeSemantics(
              excluding: !interactive,
              child: FractionalTranslation(
                translation: Offset(slide, 0),
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: opacity,
                    child: ImageFiltered(
                      enabled: blur > 0.05,
                      imageFilter: ui.ImageFilter.blur(
                        sigmaX: blur,
                        sigmaY: blur,
                        tileMode: .decal,
                      ),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hands how far the switch of a [VideoEditorSettingsTransition] is down to
/// the [VideoEditorSettingsEntrance]s of its settings.
class _SettingsProgress extends InheritedWidget {
  const _SettingsProgress({required this.progress, required super.child});

  final Animation<double> progress;

  @override
  bool updateShouldNotify(_SettingsProgress oldWidget) =>
      progress != oldWidget.progress;
}

/// Brings the [child], a part of a settings panel, in after the parts above
/// it as the settings come in through a [VideoEditorSettingsTransition]: it
/// trails the part before it, its [order] one higher, by a beat, sliding in
/// from the right as it fades in. On the way out, it leaves in turn too.
///
/// Outside such a transition, it shows the [child] as it is.
class VideoEditorSettingsEntrance extends StatelessWidget {
  const VideoEditorSettingsEntrance({
    required this.order,
    required this.child,
    super.key,
  });

  /// The beat each part trails the one before it by, as a share of the
  /// switch.
  static const double _stagger = 0.06;

  /// From this part on, the parts come in together, so a long panel does not
  /// keep the last of them waiting.
  static const int _lastStaggered = 5;

  /// How far a part has yet to come when it starts, in logical pixels.
  static const double _slide = 40;

  /// Where in the switch the part comes in: the first part as the settings
  /// start to show, each one after a beat after the one before it.
  final int order;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final progress = context
        .dependOnInheritedWidgetOfExactType<_SettingsProgress>()
        ?.progress;
    if (progress == null) return child;
    final start = 0.3 + _stagger * math.min(order, _lastStaggered);
    final entrance = Interval(
      start,
      math.min(1, start + 0.45),
      curve: Curves.easeOutCubic,
    );
    return AnimatedBuilder(
      animation: progress,
      child: child,
      builder: (context, child) {
        final shown = entrance.transform(progress.value);
        return Opacity(
          opacity: shown,
          child: Transform.translate(
            offset: Offset(_slide * (1 - shown), 0),
            child: child,
          ),
        );
      },
    );
  }
}
