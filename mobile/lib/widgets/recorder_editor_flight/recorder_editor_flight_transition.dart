// ABOUTME: Route transition that opens the video editor out of the recorder's
// ABOUTME: clip button, and closes it into that button.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/utils/when_widgets_unlocked.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_flying_picture.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_landing.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_opening.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_player.dart';

/// Opens [child], the video editor, out of the recorder's clip button, and
/// closes it into that button.
///
/// The picture of the clip the video starts with grows from the button to
/// where the editor shows its video. The editor draws it itself (see
/// [RecorderEditorFlyingPicture]), below its controls, while its background
/// fades in under the picture and the top buttons and the dock slide in over
/// it. Landed, the picture fades out over the editor's own.
///
/// Closed, the editor's video shrinks back to the button the same way, while
/// the rest of the editor makes room for the recorder.
///
/// Without a button to open out of, the editor only fades in and out.
class RecorderEditorFlightTransition extends StatefulWidget {
  const RecorderEditorFlightTransition({
    required this.animation,
    required this.opening,
    required this.child,
    super.key,
  });

  /// The route's primary animation.
  final Animation<double> animation;

  final RecorderEditorOpening opening;

  /// The editor.
  final Widget child;

  /// How long the picture takes from the button to the editor.
  static const openDuration = Duration(milliseconds: 300);

  /// How long the video takes back to the button.
  static const closeDuration = Duration(milliseconds: 260);

  /// How long the landed picture waits for the editor to have its own.
  static const handOverLimit = Duration(milliseconds: 600);

  @override
  State<RecorderEditorFlightTransition> createState() =>
      _RecorderEditorFlightTransitionState();
}

class _RecorderEditorFlightTransitionState
    extends State<RecorderEditorFlightTransition>
    with SingleTickerProviderStateMixin {
  /// Starts gently: the eye has to find the picture on the small button
  /// before it takes off.
  late final _motion = CurvedAnimation(
    parent: widget.animation,
    curve: Curves.fastOutSlowIn,
    reverseCurve: Curves.fastOutSlowIn.flipped,
  );

  /// The editor covers the recorder early, so the picture mostly flies over
  /// the editor's calm background.
  late final _pageOpacity = CurvedAnimation(
    parent: widget.animation,
    curve: const Interval(0, 0.55, curve: Curves.easeOut),
    reverseCurve: Curves.easeInOut,
  );

  /// How much of the editor around its video is still there on the way back.
  /// Gone early, so the video lands on the recorder.
  late final _remainder = CurvedAnimation(
    parent: widget.animation,
    curve: const Interval(0.35, 1, curve: Curves.easeInOut),
  );

  /// Fades the picture coming back into the button's own, which can show
  /// another take.
  late final _touchdown = CurvedAnimation(
    parent: widget.animation,
    curve: const Interval(0, 0.2),
  );

  late final _handOver = AnimationController(
    vsync: this,
    duration: RecorderEditorFlight.handOverDuration,
  )..addStatusListener(_onHandOverStatus);

  // During the flight the parts of the editor arrive on their own; otherwise
  // it fades as a whole.
  late final _arrival = ProxyAnimation(_pageOpacity);
  final _editorOpacity = ProxyAnimation(kAlwaysCompleteAnimation);
  late final _pictureOpacity = ProxyAnimation(ReverseAnimation(_handOver));

  late final _flight = RecorderEditorFlight(
    opening: widget.opening,
    motion: _motion,
    pictureOpacity: _pictureOpacity,
    arrival: _arrival,
  );

  /// Bounds how long the landed picture waits for the editor's.
  Timer? _handOverLimit;

  /// Whether the route has started opening. Its first frame is built
  /// offstage, for hero measurement, with the animation standing in as
  /// complete, so a completed status alone does not mean it has opened.
  bool _hasOpened = false;

  @override
  void initState() {
    super.initState();
    _hasOpened = widget.animation.status == AnimationStatus.forward;
    widget.animation.addStatusListener(_onStatus);
    if (widget.opening.origin == null) _endFlight();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A route the navigator adds already open never runs forward.
    if (!_hasOpened &&
        widget.animation.status == AnimationStatus.completed &&
        ModalRoute.of(context)?.offstage == false) {
      _hasOpened = true;
      _endFlight();
    }
  }

  void _onStatus(AnimationStatus status) {
    switch (status) {
      case AnimationStatus.forward:
        _hasOpened = true;
      case AnimationStatus.completed
          when _hasOpened && !_flight.hasLanded.value:
        _flight.land();
        _handOverLimit = Timer(
          RecorderEditorFlightTransition.handOverLimit,
          _handOver.forward,
        );
        unawaited(_handOverWhenReady());
      case AnimationStatus.reverse when _flight.hasLanded.value:
        whenWidgetsUnlocked(_leave);
      case AnimationStatus.completed:
      case AnimationStatus.reverse:
      case AnimationStatus.dismissed:
        break;
    }
  }

  /// Sends the video back to the button, or fades the editor out as a whole
  /// when it can't fly there.
  void _leave() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    final canFly =
        route != null &&
        !MediaQuery.disableAnimationsOf(context) &&
        (widget.opening.origin?.isUncoveredBy(route) ?? false);
    if (!canFly || !_flight.takeOffAgain()) return _endFlight();
    _handOverLimit?.cancel();
    _editorOpacity.parent = kAlwaysCompleteAnimation;
    _arrival.parent = _remainder;
    _pictureOpacity.parent = _touchdown;
  }

  /// Fades the picture out once the editor has its own under it, so the editor
  /// never shows itself changing from no picture to one.
  Future<void> _handOverWhenReady() async {
    final frame = await widget.opening.loadStartFrame();
    if (!mounted) return;
    final landing = _flight.landing;
    if (frame != null && landing != null) {
      await precacheImage(
        ResizeImage(
          MemoryImage(frame),
          height: stopMotionStillCacheHeight(
            context,
            renderHeight: landing.renderSize.height,
          ),
        ),
        context,
        // The editor falls back to the clip's thumbnail.
        onError: (_, _) {},
      );
      if (!mounted) return;
    }
    // Closed meanwhile: the picture is on its way back.
    if (!_flight.hasLanded.value) return;
    _handOverLimit?.cancel();
    if (_flight.isFlying.value) _handOver.forward();
  }

  void _onHandOverStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _flight.hasLanded.value) {
      _endFlight();
    }
  }

  void _endFlight() {
    _handOverLimit?.cancel();
    _flight.end();
    _editorOpacity.parent = _pageOpacity;
    _arrival.parent = kAlwaysCompleteAnimation;
  }

  @override
  void dispose() {
    _handOverLimit?.cancel();
    widget.animation.removeStatusListener(_onStatus);
    _handOver.dispose();
    _motion.dispose();
    _pageOpacity.dispose();
    _remainder.dispose();
    _touchdown.dispose();
    _flight.dispose();
    super.dispose();
  }

  @override
  // Framed as the theme's page routes are, which this page replaces.
  Widget build(BuildContext context) => StatusBarColumnFrame(
    child: FadeTransition(
      opacity: _editorOpacity,
      child: RecorderEditorFlightScope(flight: _flight, child: widget.child),
    ),
  );
}
