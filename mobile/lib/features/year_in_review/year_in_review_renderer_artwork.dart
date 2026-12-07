// ABOUTME: Paints the recap's localized title, numbers, and rank into frames.

part of 'year_in_review_renderer.dart';

final class _RecapArtwork {
  const _RecapArtwork(this.textDirection);

  static const rankSize = Size(624, 112);
  static const List<Color> _statColors = [
    VineTheme.accentLime,
    VineTheme.accentViolet,
    VineTheme.accentPink,
    VineTheme.vineGreenLight,
  ];

  final TextDirection textDirection;

  Future<EditorLayerImage> title(String title, {String? footer}) => _paint(
    _canvasSize,
    (canvas) {
      canvas.drawColor(VineTheme.primaryDarkGreen, BlendMode.src);
      _text(
        canvas,
        title,
        VineTheme.displayLargeFont(color: VineTheme.accentLime)
            .copyWith(fontFamily: VineTheme.fontFamilyBricolage, fontSize: 88),
        width: _canvasSize.width - 128,
        center: const Offset(360, 620),
        maxLines: 4,
      );
      if (footer != null) {
        _text(
          canvas,
          footer,
          VineTheme.bodyLargeFont(color: VineTheme.vineGreenLight)
              .copyWith(fontFamily: VineTheme.fontFamilyInter, fontSize: 32),
          width: _canvasSize.width - 144,
          center: const Offset(360, 1060),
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
    },
  );

  Future<EditorLayerImage> rank(String label) => _paint(
    rankSize,
    (canvas) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Offset.zero & rankSize,
          const Radius.circular(20),
        ),
        Paint()..color = VineTheme.primaryDarkGreen,
      );
      _text(
        canvas,
        label,
        VineTheme.titleMediumFont(color: VineTheme.vineGreenLight)
            .copyWith(fontFamily: VineTheme.fontFamilyBricolage, fontSize: 32),
        width: rankSize.width - 40,
        center: rankSize.center(Offset.zero),
        maxLines: 2,
      );
    },
  );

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
      textDirection: textDirection,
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
