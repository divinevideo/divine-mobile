// ABOUTME: The editor's video on its way to the cover of the post details, and
// ABOUTME: back: how far it is, and what of both screens shows meanwhile.

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// What the editor showed as its video when it was left.
class EditorCanvasPicture {
  EditorCanvasPicture({required this.image, required this.source});

  final ui.Image image;

  /// The part of [image] that is the video, in its pixels.
  final Rect source;

  /// The same picture for another owner, which must dispose it.
  EditorCanvasPicture clone() =>
      EditorCanvasPicture(image: image.clone(), source: source);

  void dispose() => image.dispose();
}

/// One trip from the video editor to the post details and back.
///
/// The editor's video shrinks to the cover of the post details, and grows back
/// when they are closed. Both screens have the same background, so the post
/// details open see-through and the editor draws the picture itself, below its
/// dock and its top buttons as the video was: see [isSeeThrough].
class EditorMetadataFlight {
  EditorMetadataFlight({
    required this.picture,
    required RRect? Function() canvasFrame,
  }) : _canvasFrame = canvasFrame {
    _editorSide.addListener(_noteDeparture);
  }

  /// How long the video takes to the cover, and the cover to fade in over it.
  static const openDuration = Duration(milliseconds: 440);

  /// How long the video takes back into the editor.
  static const closeDuration = Duration(milliseconds: 260);

  final EditorCanvasPicture picture;
  final RRect? Function() _canvasFrame;

  // Two views of the same route animation. They part when the post details
  // leave without the video flying: then the editor is there at once, and the
  // post details stay whole.
  final _editorSide = ProxyAnimation(kAlwaysDismissedAnimation);
  final _detailsSide = ProxyAnimation(kAlwaysCompleteAnimation);

  /// How far the video is from the editor's canvas to the cover.
  late final Animation<double> motion = CurvedAnimation(
    parent: _editorSide,
    curve: const Interval(0, 0.7, curve: Curves.fastOutSlowIn),
    reverseCurve: Curves.fastOutSlowIn.flipped,
  );

  /// How much of the editor around its video is gone.
  late final Animation<double> departure = CurvedAnimation(
    parent: _editorSide,
    curve: const Interval(0, 0.4, curve: Curves.easeInOut),
    reverseCurve: const Interval(0, 0.6, curve: Curves.easeIn),
  );

  /// How much of the header of the post details is there. It waits for the
  /// editor's top buttons to leave the same place.
  late final Animation<double> headerArrival = CurvedAnimation(
    parent: _detailsSide,
    curve: const Interval(0.35, 0.75, curve: Curves.easeOut),
    reverseCurve: const Interval(0.6, 1),
  );

  /// How much of the form is there.
  late final Animation<double> formArrival = CurvedAnimation(
    parent: _detailsSide,
    curve: const Interval(0.15, 0.6, curve: Curves.easeOut),
    reverseCurve: const Interval(0.5, 1),
  );

  /// How much of the buttons at the bottom is there. They wait for the
  /// editor's dock to leave the same place.
  late final Animation<double> footerArrival = CurvedAnimation(
    parent: _detailsSide,
    curve: const Interval(0.3, 0.75, curve: Curves.easeOutCubic),
    reverseCurve: const Interval(0.5, 1),
  );

  /// How much of the cover shows over the picture that landed on it.
  late final Animation<double> coverOpacity = CurvedAnimation(
    parent: _detailsSide,
    curve: const Interval(0.7, 1, curve: Curves.easeOut),
    reverseCurve: const Interval(0.65, 1),
  );

  final _isSeeThrough = ValueNotifier<bool>(false);
  final _covered = Completer<void>();
  final _closed = Completer<void>();

  /// Where the cover is and whether it shows, once the post details have one.
  RRect? Function()? _coverFrame;

  bool _hasDeparted = false;

  /// Whether the post details leave out their background, so the editor below
  /// them shows, which draws the picture.
  ValueListenable<bool> get isSeeThrough => _isSeeThrough;

  /// Whether the editor shows [picture] in place of its video. Until the post
  /// details open the two are the same.
  bool get hasDeparted => _hasDeparted;

  /// Completes once the post details cover the editor, or are closed again
  /// before they did.
  Future<void> get covered => Future.any([_covered.future, _closed.future]);

  /// Completes once the post details are gone.
  Future<void> get closed => _closed.future;

  bool get isClosed => _closed.isCompleted;

  /// Where the editor shows its video, in global coordinates.
  RRect? get canvasFrame => _canvasFrame();

  /// Where the cover is, in global coordinates, or `null` while it is not
  /// laid out or scrolled out of view.
  RRect? get coverFrame => _coverFrame?.call();

  /// Where the picture is now, in global coordinates.
  RRect? get frame => switch ((canvasFrame, coverFrame)) {
    (final canvas?, final cover?) => RRect.lerp(canvas, cover, motion.value),
    (final canvas?, null) => canvas,
    _ => null,
  };

  /// Whether the picture has both ends of its way.
  bool get canFly => canvasFrame != null && coverFrame != null;

  /// Tells where the cover is. Returns how to take that back.
  VoidCallback attachCover(RRect? Function() frame) {
    _coverFrame = frame;
    return () {
      if (_coverFrame == frame) _coverFrame = null;
    };
  }

  /// Follows [route], the animation of the post details' route.
  void follow(Animation<double> route) {
    _editorSide.parent = route;
    _detailsSide.parent = route;
    _isSeeThrough.value = !route.isCompleted;
  }

  /// Keeps both screens whole, for the post details to leave another way than
  /// with the picture. The editor shows the picture in its video's place.
  void standBy() {
    _isSeeThrough.value = false;
    _editorSide.parent = kAlwaysDismissedAnimation;
    _detailsSide.parent = kAlwaysCompleteAnimation;
  }

  /// The post details cover the editor.
  void cover() {
    _isSeeThrough.value = false;
    if (!_covered.isCompleted) _covered.complete();
  }

  /// The post details are gone.
  void close() {
    _editorSide.parent = kAlwaysDismissedAnimation;
    if (!_closed.isCompleted) _closed.complete();
  }

  void _noteDeparture() {
    if (_editorSide.value > 0) _hasDeparted = true;
  }

  /// Releases [picture]. The rest stays usable for post details that outlive
  /// the editor.
  void dispose() => picture.dispose();
}
