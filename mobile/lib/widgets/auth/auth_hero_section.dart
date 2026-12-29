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
/// with positioned sticker images and the Divine wordmark logo.
///
/// The tagline follows the system text size until its widest word fills the
/// line, and shrinks where that word is too wide even at the normal size, so
/// no word is split across two lines.
class AuthHeroSection extends StatelessWidget {
  const AuthHeroSection({required this.width, this.height, super.key});

  /// The width the hero is laid out at. Passed in because the welcome screen
  /// sizes the hero from its intrinsic height, which a [LayoutBuilder] in here
  /// could not report.
  final double width;

  /// The height the parent scales the hero down to, when it does.
  ///
  /// Enlarging the tagline past it would only add line breaks before it is
  /// shrunk again, and leave it smaller on screen than at the normal size.
  final double? height;

  static const double _maxWidth = 400;

  /// The hero's height at the normal text size on a phone, where each half of
  /// the tagline takes two lines.
  static const double _normalHeight = 324;

  static const _taglineStyle = TextStyle(
    fontFamily: VineTheme.fontFamilyBricolage,
    fontSize: 48,
    fontWeight: FontWeight.w800, // ExtraBold
    height: 1.1,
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
    final roomToGrow = height == null
        ? double.infinity
        : math.max(1, height / _normalHeight);
    return MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: math.min(line / letters, roomToGrow).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    final taglineScaler = _taglineScaler(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Hero text with positioned stickers
          Stack(
            clipBehavior: Clip.none,
            children: [
              // Main text
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Column(
                  children: [
                    // "Authentic moments." - green, BricolageGrotesque font
                    Text(
                      context.l10n.authHeroTaglineAuthentic,
                      textAlign: TextAlign.center,
                      textScaler: taglineScaler,
                      style: _taglineStyle.copyWith(color: VineTheme.vineGreen),
                    ),
                    // "Human creativity." - white, BricolageGrotesque font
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
              ),

              // Video camera - top left
              const Positioned(
                top: -30,
                left: 10,
                child: _StickerImage(
                  sticker: DivineStickerName.videoCamera,
                  size: 60,
                ),
              ),

              // Teeth - top right
              const Positioned(
                top: -5,
                right: -20,
                child: _StickerImage(
                  sticker: DivineStickerName.teeth,
                  size: 70,
                ),
              ),

              // Balloon dog - bottom left
              const Positioned(
                bottom: -34,
                left: 15,
                child: _StickerImage(
                  sticker: DivineStickerName.balloonDog,
                  size: 80,
                ),
              ),

              // Disco ball - bottom right
              const Positioned(
                bottom: -10,
                right: -10,
                child: _StickerImage(
                  sticker: DivineStickerName.discoBall,
                  size: 65,
                ),
              ),
            ],
          ),

          const SizedBox(height: 40),

          // Divine wordmark. `logo.svg` is the current geometric heart-V mark;
          // auth_hero_section_test.dart pins it against retired brand assets.
          // The label is the brand name, not copy: it stays out of the ARB
          // catalog so no locale can translate or transliterate it.
          Semantics(
            label: AppConfig.appName,
            image: true,
            child: ExcludeSemantics(
              child: SvgPicture.asset(
                DivineIconName.logo.assetPath,
                width: 120,
              ),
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
