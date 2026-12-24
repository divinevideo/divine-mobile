// ABOUTME: Looping illustration of speech turning into captions.
// ABOUTME: Shown in the captions editor while the clips are being transcribed.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/extensions/media_query_extensions.dart';

/// A waveform that is read from start to end, writing one caption word under
/// each spoken word it passes.
///
/// Decorative: the text beside it says what is happening. With reduced motion
/// it stands still on the finished line.
class CaptionsListeningAnimation extends StatefulWidget {
  /// Creates the illustration.
  const CaptionsListeningAnimation({super.key});

  @override
  State<CaptionsListeningAnimation> createState() =>
      _CaptionsListeningAnimationState();
}

class _CaptionsListeningAnimationState extends State<CaptionsListeningAnimation>
    with SingleTickerProviderStateMixin {
  static const Duration _loopDuration = Duration(milliseconds: 3600);

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _loopDuration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _controller
        ..stop()
        ..value = _ListeningPainter.finishedLine;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: _ListeningPainter.canvasSize,
          painter: _ListeningPainter(
            progress: _controller,
            heardColor: VineTheme.vineGreen,
            unheardColor: colors.disabled,
            captionColor: colors.surfaceContainer,
            wordColor: colors.primaryText,
            textDirection: Directionality.of(context),
          ),
        ),
      ),
    );
  }
}

class _ListeningPainter extends CustomPainter {
  _ListeningPainter({
    required this.progress,
    required this.heardColor,
    required this.unheardColor,
    required this.captionColor,
    required this.wordColor,
    required this.textDirection,
  }) : super(repaint: progress);

  /// Position in the loop, 0 to 1.
  final Animation<double> progress;

  /// Bars already read, and the word being written.
  final Color heardColor;

  /// Bars still to be read.
  final Color unheardColor;

  /// Box behind the caption words.
  final Color captionColor;

  /// Words already written.
  final Color wordColor;

  /// The line is written in reading direction.
  final TextDirection textDirection;

  /// Bars per spoken word; [_pauseBars] quiet ones lie between two words.
  static const List<int> _wordBars = [4, 6, 3, 6, 4];
  static const int _pauseBars = 2;

  /// Uneven loudness, so the bars look like a voice rather than an arch.
  static const List<double> _loudness = [0.7, 1, 0.8, 0.95, 0.6, 0.85, 0.75];

  static const double _barWidth = 4;
  static const double _barPitch = 8;
  static const double _maxBarHeight = 64;
  static const double _captionInset = 16;
  static const double _captionHeight = 44;
  static const double _captionGap = 24;
  static const double _wordHeight = 12;

  static final int _barCount =
      _wordBars.reduce((a, b) => a + b) + _pauseBars * (_wordBars.length - 1);
  static final double _lineWidth = _barCount * _barPitch - _barWidth;

  static final Size canvasSize = Size(
    _lineWidth + _captionInset * 2,
    _maxBarHeight + _captionGap + _captionHeight,
  );

  /// The loop reads the line until [_readEnd], holds the result, then clears
  /// it from [_clearStart] on.
  static const double _readEnd = 0.7;
  static const double _clearStart = 0.88;

  /// A moment at which the whole line is written.
  static const double finishedLine = 0.8;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (textDirection == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas.translate(_captionInset, 0);

    final readHead = (t / _readEnd).clamp(0.0, 1.0) * _lineWidth;
    final isReading = t < _readEnd;
    final cleared = Curves.easeOut.transform(
      ((t - _clearStart) / (1 - _clearStart)).clamp(0.0, 1.0),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          -_captionInset,
          _maxBarHeight + _captionGap,
          _lineWidth + _captionInset * 2,
          _captionHeight,
        ),
        const Radius.circular(_captionHeight / 2),
      ),
      Paint()..color = captionColor,
    );

    var bar = 0;
    for (var word = 0; word < _wordBars.length; word++) {
      final length = _wordBars[word];
      _paintWord(
        canvas,
        start: bar * _barPitch,
        end: (bar + length) * _barPitch - _barWidth,
        readHead: readHead,
        isReading: isReading,
        opacity: 1 - cleared,
      );
      for (var i = 0; i < length; i++, bar++) {
        final arch = math.sin(math.pi * (i + 1) / (length + 1));
        final level = arch * _loudness[bar % _loudness.length];
        _paintBar(canvas, bar, level, readHead, isReading, cleared);
      }
      if (word == _wordBars.length - 1) break;
      for (var i = 0; i < _pauseBars; i++, bar++) {
        _paintBar(canvas, bar, 0, readHead, isReading, cleared);
      }
    }
  }

  void _paintBar(
    Canvas canvas,
    int index,
    double level,
    double readHead,
    bool isReading,
    double cleared,
  ) {
    final center = index * _barPitch + _barWidth / 2;
    // Bars swell as they are read; whole cycles keep the loop seamless.
    final distance = (center - readHead) / (_barPitch * 2);
    final swell = isReading ? 0.3 * math.exp(-distance * distance) : 0.0;
    final sway =
        0.06 * math.sin(2 * math.pi * (progress.value * 3 - index / 9));
    final height = math.max(
      _barWidth,
      _maxBarHeight * level * (0.7 + swell + sway),
    );
    final heard = ((readHead - center) / _barPitch + 1).clamp(0.0, 1.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center, _maxBarHeight / 2),
          width: _barWidth,
          height: height,
        ),
        const Radius.circular(_barWidth / 2),
      ),
      Paint()
        ..color = Color.lerp(
          unheardColor,
          heardColor,
          heard * (1 - cleared),
        )!,
    );
  }

  /// Writes the caption word below the bars from [start] to [end], as far as
  /// they have been read.
  void _paintWord(
    Canvas canvas, {
    required double start,
    required double end,
    required double readHead,
    required bool isReading,
    required double opacity,
  }) {
    if (readHead <= start) return;
    // Settles from the reading color to the text color over the next pause.
    final settled = isReading
        ? ((readHead - end) / (_barPitch * (_pauseBars + 1))).clamp(0.0, 1.0)
        : 1.0;
    final color = Color.lerp(heardColor, wordColor, settled)!;
    final width = math.min(readHead, end) - start;
    // A word starts as a growing dot, not as a full-height sliver.
    final height = math.min(width, _wordHeight);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          start,
          _maxBarHeight + _captionGap + (_captionHeight - height) / 2,
          width,
          height,
        ),
        Radius.circular(height / 2),
      ),
      Paint()..color = color.withValues(alpha: color.a * opacity),
    );
  }

  @override
  bool shouldRepaint(_ListeningPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      heardColor != oldDelegate.heardColor ||
      unheardColor != oldDelegate.unheardColor ||
      captionColor != oldDelegate.captionColor ||
      wordColor != oldDelegate.wordColor ||
      textDirection != oldDelegate.textDirection;
}
