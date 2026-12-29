// ABOUTME: Shared hero section widget for authentication screens
// ABOUTME: Large tagline text with decorative stickers and Divine logo

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/config/app_config.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/widest_word_width.dart';

/// Hero section with large tagline text and decorative stickers.
///
/// Displays "Authentic moments." in green and "Human creativity." in white,
/// with the Divine wordmark and, when space allows, a row of stickers.
///
/// The tagline follows the system text size until its widest word fills the
/// line, and shrinks where that word is too wide even at the normal size, so
/// no word is split across two lines.
class AuthHeroSection extends StatelessWidget {
  const AuthHeroSection({required this.width, this.height, super.key});

  /// Available width before the parent scales the hero to fit.
  final double width;

  /// The height the parent scales the hero down to, when it does.
  ///
  /// Enlarging the tagline past it would only add line breaks before it is
  /// shrunk again, and leave it smaller on screen than at the normal size.
  final double? height;

  static const double _maxWidth = 400;

  /// Allow growth once the full header and four lines fit with breathing room.
  static const double _normalHeight = 324;

  // At the compact size the 120-wide wordmark occupies 32 logical pixels,
  // followed by a 12-pixel gap. Allow two lines per tagline half.
  static const double _compactHeader = 44;
  static const double _lineHeight = 1.1;
  static const double _headlineSize = 48;
  static const double _fourLines = 4 * _lineHeight;

  bool get _compact => height != null && height! < 280;

  /// The height claimed before the welcome page needs to scroll.
  /// Grow the headline with body text, keeping the wordmark at its own size.
  static double minimumHeight(BuildContext context) {
    final bodySize = MediaQuery.textScalerOf(context).scale(14);
    return _compactHeader + _fourLines * (bodySize + 1).clamp(18, 32);
  }

  static const _taglineStyle = TextStyle(
    fontFamily: VineTheme.fontFamilyBricolage,
    fontSize: _headlineSize,
    fontWeight: FontWeight.w800, // ExtraBold
    height: _lineHeight,
  );

  /// One scaler for both halves of the tagline, so they stay the same size.
  TextScaler _taglineScaler(BuildContext context) {
    final l10n = context.l10n;
    final tagline =
        '${l10n.authHeroTaglineAuthentic}\n${l10n.authHeroTaglineHuman}';
    final style = DefaultTextStyle.of(context).style.merge(_taglineStyle);
    final letters = widestWordWidth(
      context,
      tagline,
      style.copyWith(letterSpacing: 0),
    );
    // Letter spacing does not scale with the text, so it is taken off the
    // line instead. The pixel of slack keeps rounding from splitting the word.
    final spacing = widestWordWidth(context, tagline, style) - letters;
    final line = math.max(0, math.min(width, _maxWidth) - spacing - 1);

    final height = this.height;
    final roomToGrow = switch (height) {
      null => double.infinity,
      _ when _compact =>
        ((height - _compactHeader) / _fourLines).clamp(24, _headlineSize) /
            _headlineSize,
      _ => math.max(1, height / _normalHeight),
    };
    return MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: math.min(line / letters, roomToGrow).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    final taglineScaler = _taglineScaler(context);
    // When the actions leave little height, spend it on legible text.
    // Keep the artwork in its own row so it cannot cover translated words
    // or paint above the scroll view's clip.
    final compact = _compact;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _BrandHeader(compact: compact),
          SizedBox(height: compact ? 12 : 24),
          Text(
            context.l10n.authHeroTaglineAuthentic,
            textAlign: TextAlign.center,
            textScaler: taglineScaler,
            style: _taglineStyle.copyWith(color: VineTheme.vineGreen),
          ),
          Text(
            context.l10n.authHeroTaglineHuman,
            textAlign: TextAlign.center,
            textScaler: taglineScaler,
            style: _taglineStyle.copyWith(
              color: context.vineColors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final logo = Semantics(
      label: AppConfig.appName,
      image: true,
      child: ExcludeSemantics(
        child: SvgPicture.asset(DivineIconName.logo.assetPath, width: 120),
      ),
    );
    if (compact) return logo;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 24),
            child: _StickerImage(
              sticker: DivineStickerName.videoCamera,
              size: 52,
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(bottom: 28),
            child: _StickerImage(
              sticker: DivineStickerName.balloonDog,
              size: 48,
            ),
          ),
          logo,
          const Padding(
            padding: EdgeInsets.only(top: 28),
            child: _StickerImage(sticker: DivineStickerName.teeth, size: 48),
          ),
          const Padding(
            padding: EdgeInsets.only(bottom: 24),
            child: _StickerImage(
              sticker: DivineStickerName.discoBall,
              size: 52,
            ),
          ),
        ],
      ),
    );
  }
}

/// Decorative sticker, kept out of the semantics tree: the tagline carries
/// the message.
class _StickerImage extends StatelessWidget {
  const _StickerImage({required this.sticker, required this.size});

  final DivineStickerName sticker;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: DivineSticker(sticker: sticker, size: size),
    );
  }
}
