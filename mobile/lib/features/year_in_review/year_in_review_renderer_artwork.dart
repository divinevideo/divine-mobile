// ABOUTME: Paints the recap's localized title, numbers, and rank into frames.

part of 'year_in_review_renderer.dart';

final class _RecapArtwork {
  const _RecapArtwork(this.request, this.wordmark);

  static Size _rankSize(YearInReviewRenderClip clip) =>
      clip.stats.isEmpty ? const Size(100, 54) : const Size(624, 76);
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
      final identifier = _visibleText(request.creatorIdentifier).trim();
      final detailsOffset = identifier.isEmpty ? -126.0 : 0.0;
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
      if (identifier.isNotEmpty) {
        _text(
          canvas,
          identifier,
          VineTheme.bodyLargeFont(color: VineTheme.vineGreenLight)
              .copyWith(fontFamily: VineTheme.fontFamilyInter, fontSize: 23),
          width: _canvasSize.width - 92,
          center: const Offset(360, 825),
          maxLines: 2,
        );
      }
      if (ranking != null) {
        _text(
          canvas,
          ranking,
          VineTheme.headlineLargeFont(
            color: VineTheme.accentLime,
          ).copyWith(fontFamily: VineTheme.fontFamilyBricolage, fontSize: 42),
          width: _canvasSize.width - 128,
          center: Offset(360, 951 + detailsOffset),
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
          center: Offset(360, 951 + detailsOffset),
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
          center: Offset(360, 1080 + detailsOffset),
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

  /// Only the margins around the uncropped source receive the blur. The
  /// cover-fitted layer underneath plays the same frames, muted.
  Future<EditorLayerImage> backdropMask(Size fitted) => _paint(
    _canvasSize,
    (canvas) {
      final frame = Offset.zero & _canvasSize;
      final source = Alignment.center.inscribe(fitted, frame);
      final margins = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(frame)
        ..addRect(source);
      canvas.drawPath(margins, Paint()..color = VineTheme.primaryDarkGreen);
    },
  );

  Future<List<ImageLayer>> footer(
    YearInReviewRenderClip clip, {
    required Duration start,
    required Duration end,
  }) async {
    final rankSize = _rankSize(clip);
    final creditLines = clip.includeAudio
        ? clip.soundCredits
              .map(soundCreditDisplayLine)
              .map(_visibleText)
              .where((line) => line.isNotEmpty)
              .toList()
        : const <String>[];
    final credits = creditLines.isEmpty ? null : await _credits(creditLines);
    final bottom = _canvasSize.height - 64;
    final creditTop = bottom - (credits?.size.height ?? 0);
    return [
      ImageLayer(
        image: await _rank(clip),
        startTime: start,
        endTime: end,
        offset: Offset(
          request.textDirection == TextDirection.rtl
              ? _canvasSize.width - 48 - rankSize.width
              : 48,
          creditTop - (credits == null ? 0 : 8) - rankSize.height,
        ),
        size: rankSize,
      ),
      if (credits != null)
        ImageLayer(
          image: credits.image,
          startTime: start,
          endTime: end,
          offset: Offset(48, creditTop),
          size: credits.size,
        ),
    ];
  }

  Future<EditorLayerImage> _rank(YearInReviewRenderClip clip) => _paint(
    _rankSize(clip),
    (canvas) {
      final size = _rankSize(clip);
      final rtl = request.textDirection == TextDirection.rtl;
      double fromStart(double x) => rtl ? size.width - x : x;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)),
        Paint()..color = VineTheme.primaryDarkGreen.withValues(alpha: 0.88),
      );
      const rankWidth = 100.0;
      _text(
        canvas,
        clip.title,
        VineTheme.titleMediumFont(color: VineTheme.accentLime)
            .copyWith(fontFamily: VineTheme.fontFamilyBricolage, fontSize: 32),
        width: rankWidth - 8,
        center: Offset(fromStart(rankWidth / 2), size.height / 2),
        maxLines: 1,
      );
      final stats = clip.stats;
      if (stats.isEmpty) return;
      final divider = fromStart(rankWidth);
      canvas.drawLine(
        Offset(divider, 15),
        Offset(divider, size.height - 15),
        Paint()..color = VineTheme.vineGreenLight.withValues(alpha: 0.4),
      );
      final width = (size.width - rankWidth) / stats.length;
      for (final (index, stat) in stats.indexed) {
        final x = fromStart(rankWidth + width * (index + 0.5));
        _text(
          canvas,
          stat.value,
          VineTheme.titleMediumFont(
            color: index == 0 ? VineTheme.accentLime : VineTheme.vineGreenLight,
          ).copyWith(
            fontFamily: VineTheme.fontFamilyBricolage,
            fontSize: 32,
            height: 1,
          ),
          width: width - 8,
          center: Offset(x, 26),
          maxLines: 1,
        );
        _text(
          canvas,
          stat.label,
          VineTheme.bodyMediumFont(color: VineTheme.vineGreenLight).copyWith(
            fontFamily: VineTheme.fontFamilyInter,
            fontSize: 18,
            height: 1,
          ),
          width: width - 8,
          center: Offset(x, 55),
          maxLines: 1,
        );
      }
    },
  );

  // An audio credit can be a bare event reference. Keep sound pointers in
  // the published caption, off the artwork. Cover identifiers are display
  // only. A word wholly made of an identifier goes; an artist or URL that
  // merely contains one is attribution.
  static final _protocolIdentifier = RegExp(
    r'^(?:nostr:\S+|(?:npub|nprofile|note|nevent|naddr|nrelay|nsec|ncryptsec)1[02-9ac-hj-np-z]{58,}|[0-9a-f]{64})$',
    caseSensitive: false,
  );
  static final _trailingPunctuation = RegExp(r'[.,;:!?)\]]+$');

  static bool _isProtocolIdentifier(String word) =>
      _protocolIdentifier.hasMatch(word.replaceFirst(_trailingPunctuation, ''));

  static String _visibleText(String text) {
    final words = text.split(RegExp(r'\s+'));
    if (!words.any(_isProtocolIdentifier)) return text;
    return words
        .where((word) => word.isNotEmpty && !_isProtocolIdentifier(word))
        .join(' ');
  }

  /// Complete credits stay legible at normal lengths and wrap without an
  /// ellipsis. Long blocks fit within the lower quarter of the video.
  Future<({EditorLayerImage image, Size size})> _credits(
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
      text: TextSpan(text: _visibleText(text), style: style),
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
