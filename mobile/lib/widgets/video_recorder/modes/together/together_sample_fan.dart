// ABOUTME: Three finished split-screen videos fanned out like cards, which
// ABOUTME: show at a glance what the Together mode makes

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/models/video_editor/split_screen_layout.dart';
import 'package:openvine/widgets/video_recorder/modes/together/together_split_frame.dart';

/// One cell of a sample video: a sticker in front of a plain colour.
typedef _Clip = ({
  DivineStickerName sticker,
  Color background,

  /// The sticker's side, as a multiple of the cell's shorter one.
  double scale,

  /// Where the sticker sits, or which part of it shows once it is larger
  /// than the cell.
  Alignment alignment,
});

const List<_Clip> _middleClips = [
  (
    sticker: .dogCorgi,
    background: VineTheme.primary,
    scale: 1.45,
    alignment: Alignment(-0.95, -0.2),
  ),
  (
    sticker: .horse,
    background: VineTheme.vineGreenLight,
    scale: 1.05,
    alignment: .center,
  ),
  (
    sticker: .cat,
    background: VineTheme.primaryDarkGreen,
    scale: 1.15,
    alignment: .center,
  ),
  (
    sticker: .knightInArmor,
    background: VineTheme.primaryBubble,
    scale: 1.7,
    alignment: .center,
  ),
];

const List<_Clip> _leftClips = [
  (
    sticker: .inflatableFlamingo,
    background: VineTheme.primaryBubble,
    scale: 0.95,
    alignment: Alignment(-0.6, 0),
  ),
  (
    sticker: .dogInHoodie,
    background: VineTheme.vineGreenLight,
    scale: 1.05,
    alignment: .centerLeft,
  ),
];

const List<_Clip> _rightClips = [
  (
    sticker: .discoHelmet,
    background: VineTheme.vineGreenLight,
    scale: 0.95,
    alignment: Alignment(1, -0.45),
  ),
  (
    sticker: .samoyedDog,
    background: VineTheme.primary,
    scale: 1.2,
    alignment: .topCenter,
  ),
];

/// Three sample videos: one upright in front, two tilted behind it.
///
/// Decorative: the headline under it says the same in words.
class TogetherSampleFan extends StatelessWidget {
  /// Creates a fan whose front card is [height] tall.
  const TogetherSampleFan({required this.height, super.key});

  /// How wide the fan is, as a multiple of its height.
  static const double widthFactor = 1.28;

  static const double _sideScale = 0.8;
  static const double _sideOffset = 0.36;
  static const double _tilt = 0.14;

  /// Height of the front card, and of the fan.
  final double height;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: height * widthFactor,
        height: height,
        child: Stack(
          alignment: .center,
          clipBehavior: .none,
          children: [
            Transform.translate(
              offset: Offset(-height * _sideOffset, 0),
              child: Transform.rotate(
                angle: -_tilt,
                child: _SampleVideo(
                  height: height * _sideScale,
                  preset: .stacked,
                  clips: _leftClips,
                ),
              ),
            ),
            Transform.translate(
              offset: Offset(height * _sideOffset, 0),
              child: Transform.rotate(
                angle: _tilt,
                child: _SampleVideo(
                  height: height * _sideScale,
                  preset: .circleBottomRight,
                  clips: _rightClips,
                ),
              ),
            ),
            _SampleVideo(height: height, preset: .grid, clips: _middleClips),
          ],
        ),
      ),
    );
  }
}

class _SampleVideo extends StatelessWidget {
  const _SampleVideo({
    required this.height,
    required this.preset,
    required this.clips,
  });

  static const double _aspectRatio = 9 / 16;

  final double height;
  final SplitScreenLayoutPreset preset;
  final List<_Clip> clips;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height * 0.07);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: VineTheme.scrim50,
            offset: Offset(0, 8),
            blurRadius: 24,
          ),
        ],
      ),
      child: DecoratedBox(
        position: .foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: .all(color: VineTheme.borderWhite25),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: SizedBox(
            width: height * _aspectRatio,
            height: height,
            child: TogetherSplitFrame(
              preset: preset,
              gap: 0.016,
              cellBuilder: (index) => _SampleClip(clip: clips[index]),
            ),
          ),
        ),
      ),
    );
  }
}

class _SampleClip extends StatelessWidget {
  const _SampleClip({required this.clip});

  final _Clip clip;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: clip.background,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide * clip.scale;
          return OverflowBox(
            minWidth: 0,
            minHeight: 0,
            maxWidth: side,
            maxHeight: side,
            alignment: clip.alignment,
            child: DivineSticker(sticker: clip.sticker, size: side),
          );
        },
      ),
    );
  }
}
