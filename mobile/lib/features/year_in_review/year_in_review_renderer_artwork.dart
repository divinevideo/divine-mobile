// ABOUTME: Paints the recap's localized title, numbers, and rank into frames.

part of 'year_in_review_renderer.dart';

final class _RecapArtwork {
  const _RecapArtwork(this.request, this.wordmark);

  static Size rankSize(YearInReviewRenderClip clip) =>
      Size(624, clip.stats.isEmpty ? 112 : 216);
  static const List<Color> _statColors = [
    VineTheme.accentLime,
    VineTheme.accentViolet,
    VineTheme.accentPink,
    VineTheme.vineGreenLight,
  ];

  final YearInReviewRenderRequest request;
  final Image wordmark;

  Future<EditorLayerImage> cover(
    String title, {
    String? ranking,
    String? notice,
    String? footer,
  }) => _paint(
    _canvasSize,
    (canvas) {
      canvas.drawColor(VineTheme.primaryDarkGreen, BlendMode.src);
      _wordmark(canvas, center: const Offset(360, 245), width: 264);
      _text(
        canvas,
        title,
        VineTheme.displayLargeFont(color: VineTheme.vineGreenLight)
            .copyWith(fontFamily: VineTheme.fontFamilyBricolage, fontSize: 63),
        width: _canvasSize.width - 128,
        center: const Offset(360, 441),
        maxLines: 3,
      );
      _text(
        canvas,
        request.creatorName,
        VineTheme.displayLargeFont(color: VineTheme.accentLime)
            .copyWith(fontFamily: VineTheme.fontFamilyBricolage, fontSize: 74),
        width: _canvasSize.width - 110,
        center: const Offset(360, 681),
        maxLines: 2,
      );
      _text(
        canvas,
        request.creatorIdentifier,
        VineTheme.bodyLargeFont(color: VineTheme.vineGreenLight)
            .copyWith(fontFamily: VineTheme.fontFamilyInter, fontSize: 23),
        width: _canvasSize.width - 92,
        center: const Offset(360, 825),
        maxLines: 2,
      );
      if (ranking != null) {
        _text(
          canvas,
          ranking,
          VineTheme.headlineLargeFont(
            color: VineTheme.accentLime,
          ).copyWith(fontFamily: VineTheme.fontFamilyBricolage, fontSize: 42),
          width: _canvasSize.width - 128,
          center: const Offset(360, 951),
          maxLines: 2,
        );
      }
      if (notice != null) {
        _text(
          canvas,
          notice,
          VineTheme.bodyLargeFont(color: VineTheme.accentLime)
              .copyWith(fontFamily: VineTheme.fontFamilyInter, fontSize: 30),
          width: _canvasSize.width - 144,
          center: const Offset(360, 951),
          maxLines: 3,
        );
      }
      if (footer != null) {
        _text(
          canvas,
          footer,
          VineTheme.bodyLargeFont(color: VineTheme.vineGreenLight)
              .copyWith(fontFamily: VineTheme.fontFamilyInter, fontSize: 32),
          width: _canvasSize.width - 144,
          center: const Offset(360, 1080),
          maxLines: 2,
        );
      }
    },
  );

  Future<EditorLayerImage> stat(
    YearInReviewRenderStat stat,
    int index,
  ) => _paint(
    _canvasSize,
    (canvas) {
      canvas.drawColor(_statColors[index], BlendMode.src);
      const ink = VineTheme.primaryDarkGreen;
      _wordmark(
        canvas,
        center: const Offset(360, 270),
        width: 180,
        color: ink,
      );
      _text(
        canvas,
        stat.value,
        VineTheme.statNumberFont(color: ink)
            .copyWith(fontFamily: VineTheme.fontFamilyBricolage, fontSize: 120),
        width: _canvasSize.width - 112,
        center: const Offset(360, 568),
        maxLines: 1,
      );
      _text(
        canvas,
        stat.label,
        VineTheme.headlineLargeFont(color: ink)
            .copyWith(fontFamily: VineTheme.fontFamilyBricolage, fontSize: 45),
        width: _canvasSize.width - 144,
        center: const Offset(360, 690),
        maxLines: 2,
      );
      _text(
        canvas,
        request.creatorName,
        VineTheme.titleMediumFont(color: ink)
            .copyWith(fontFamily: VineTheme.fontFamilyBricolage, fontSize: 36),
        width: _canvasSize.width - 144,
        center: const Offset(360, 978),
        maxLines: 2,
      );
    },
  );

  Future<EditorLayerImage> rank(YearInReviewRenderClip clip) => _paint(
    rankSize(clip),
    (canvas) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Offset.zero & rankSize(clip),
          const Radius.circular(20),
        ),
        Paint()..color = VineTheme.primaryDarkGreen,
      );
      _wordmark(canvas, center: const Offset(86, 56), width: 113);
      _text(
        canvas,
        request.creatorName,
        VineTheme.titleMediumFont(color: VineTheme.vineGreenLight)
            .copyWith(fontFamily: VineTheme.fontFamilyBricolage, fontSize: 31),
        width: 299,
        center: const Offset(313, 56),
        maxLines: 2,
      );
      _text(
        canvas,
        clip.title,
        VineTheme.titleMediumFont(color: VineTheme.accentLime)
            .copyWith(fontFamily: VineTheme.fontFamilyBricolage, fontSize: 39),
        width: 118,
        center: const Offset(542, 56),
        maxLines: 1,
      );
      final stats = clip.stats;
      for (final (index, stat) in stats.indexed) {
        final visualIndex = request.textDirection == TextDirection.rtl
            ? stats.length - 1 - index
            : index;
        final width = 624 / stats.length;
        final x = width * (visualIndex + 0.5);
        final primary = index == 0;
        _text(
          canvas,
          stat.value,
          VineTheme.titleMediumFont(
            color: primary ? VineTheme.accentLime : VineTheme.vineGreenLight,
          ).copyWith(
            fontFamily: VineTheme.fontFamilyBricolage,
            fontSize: primary ? 36 : 32,
            height: 1.1,
          ),
          width: width - 20,
          center: Offset(x, 141),
          maxLines: 1,
        );
        _text(
          canvas,
          stat.label,
          VineTheme.bodyMediumFont(color: VineTheme.vineGreenLight).copyWith(
            fontFamily: VineTheme.fontFamilyInter,
            fontSize: primary ? 20 : 18,
            height: 1.1,
          ),
          width: width - 20,
          center: Offset(x, 184),
          maxLines: 2,
        );
      }
    },
  );

  /// Complete credits stay legible at normal lengths and wrap without an
  /// ellipsis. Long blocks fit within the lower quarter of the video.
  Future<({EditorLayerImage image, Size size})> credits(
    List<String> lines,
  ) async {
    var fontSize = 18.0;
    late TextPainter painter;
    while (true) {
      painter = TextPainter(
        text: TextSpan(
          text: lines.join('\n'),
          style: VineTheme.bodySmallFont(color: VineTheme.vineGreenLight)
              .copyWith(
                fontFamily: VineTheme.fontFamilyInter,
                fontSize: fontSize,
                height: 1.25,
              ),
        ),
        textDirection: request.textDirection,
        textAlign: TextAlign.center,
      )..layout(minWidth: 584, maxWidth: 584);
      if (painter.height <= 280) break;
      painter.dispose();
      fontSize *= 0.8;
    }
    final size = Size(624, (painter.height + 32).ceilToDouble());
    try {
      final image = await _paint(size, (canvas) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Offset.zero & size,
            const Radius.circular(16),
          ),
          Paint()..color = VineTheme.primaryDarkGreen,
        );
        painter.paint(canvas, const Offset(20, 16));
      });
      return (image: image, size: size);
    } finally {
      painter.dispose();
    }
  }

  void _wordmark(
    Canvas canvas, {
    required Offset center,
    required double width,
    Color? color,
  }) {
    final imageWidth = wordmark.width.toDouble();
    final imageHeight = wordmark.height.toDouble();
    final paint = Paint();
    if (color != null) {
      paint.colorFilter = ui.ColorFilter.mode(color, BlendMode.srcIn);
    }
    canvas.drawImageRect(
      wordmark,
      Rect.fromLTWH(0, 0, imageWidth, imageHeight),
      Rect.fromCenter(
        center: center,
        width: width,
        height: width * imageHeight / imageWidth,
      ),
      paint,
    );
  }

  void _text(
    Canvas canvas,
    String text,
    TextStyle style, {
    required double width,
    required Offset center,
    required int maxLines,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: request.textDirection,
      textAlign: TextAlign.center,
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(minWidth: width, maxWidth: width);
    try {
      painter.paint(
        canvas,
        center - Offset(width / 2, painter.height / 2),
      );
    } finally {
      painter.dispose();
    }
  }

  static Future<EditorLayerImage> _paint(
    Size size,
    void Function(Canvas) paint,
  ) async {
    final recorder = PictureRecorder();
    paint(Canvas(recorder));
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(
        size.width.toInt(),
        size.height.toInt(),
      );
      try {
        final bytes = await image.toByteData(format: ImageByteFormat.png);
        if (bytes == null) throw const YearInReviewRenderException(.encode);
        return EditorLayerImage.memory(bytes.buffer.asUint8List());
      } finally {
        image.dispose();
      }
    } finally {
      picture.dispose();
    }
  }
}
