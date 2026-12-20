// ABOUTME: Observes pending publications only for avatars visible on screen.
// ABOUTME: A brief mint reflection traces the avatar's own rounded outline.

import 'dart:async';
import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/new_profile_videos/new_profile_videos_cubit.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/repositories/new_profile_videos_repository.dart';
import 'package:visibility_detector/visibility_detector.dart';

class AvatarUnwatchedVideos extends StatefulWidget {
  const AvatarUnwatchedVideos({
    required this.repository,
    required this.author,
    required this.size,
    required this.radius,
    required this.child,
    this.playingVideo,
    super.key,
  });

  final NewProfileVideosRepository repository;
  final String author;
  final PlayingVideoIdentity? playingVideo;
  final double size;
  final double radius;
  final Widget child;

  @override
  State<AvatarUnwatchedVideos> createState() => _AvatarUnwatchedVideosState();
}

class _AvatarUnwatchedVideosState extends State<AvatarUnwatchedVideos> {
  final _visibilityKey = UniqueKey();
  // Keep the original image and SVG loader mounted as the visibility,
  // subscription and optional ring wrappers change around the avatar.
  final Key _avatarKey = GlobalKey();
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final active = _visible && TickerMode.valuesOf(context).enabled;
    final avatar = KeyedSubtree(key: _avatarKey, child: widget.child);
    return VisibilityDetector(
      key: _visibilityKey,
      onVisibilityChanged: (info) {
        final visible = info.visibleFraction > 0;
        if (mounted && visible != _visible) setState(() => _visible = visible);
      },
      child: !active
          ? avatar
          : Consumer(
              builder: (context, ref, child) {
                ref.watch(blocklistVersionProvider);
                if (ref
                        .watch(contentBlocklistRepositoryProvider)
                        .canUnblock(widget.author) ||
                    ref.watch(profileVanishedProvider(widget.author))) {
                  return child!;
                }
                return BlocProvider(
                  key: ValueKey((
                    widget.repository,
                    widget.author,
                    widget.playingVideo,
                  )),
                  create: (_) => NewProfileVideosCubit(
                    repository: widget.repository,
                    profilePubkey: widget.author,
                    playingVideo: widget.playingVideo,
                  ),
                  child:
                      BlocSelector<
                        NewProfileVideosCubit,
                        NewProfileVideosState,
                        bool
                      >(
                        selector: (state) => state.videos.isNotEmpty,
                        builder: (context, show) => show
                            ? Semantics(
                                value: context.l10n.profileCardUnwatched,
                                child: AvatarVideoRing(
                                  size: widget.size,
                                  radius: widget.radius,
                                  child: child!,
                                ),
                              )
                            : child!,
                      ),
                );
              },
              child: avatar,
            ),
    );
  }
}

/// Preserves both the layout box and the hit target, even inside a clip.
class AvatarVideoRing extends StatefulWidget {
  const AvatarVideoRing({
    required this.size,
    required this.radius,
    required this.child,
    super.key,
  });

  final double size;
  final double radius;
  final Widget child;

  @override
  State<AvatarVideoRing> createState() => _AvatarVideoRingState();
}

class _AvatarVideoRingState extends State<AvatarVideoRing>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion || !TickerMode.valuesOf(context).enabled) {
      _timer?.cancel();
      _timer = null;
      _sweep.reset();
    } else if (_timer == null) {
      _sweep.forward(from: 0);
      _timer = Timer.periodic(const Duration(seconds: 5), (_) {
        _sweep.forward(from: 0);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = math.min(1.0, widget.size / 44);
    return RepaintBoundary(
      child: CustomPaint(
        foregroundPainter: _RingPainter(
          _sweep,
          widget.radius,
          2.5 * scale,
          context.vineColors.accentPositive,
          context.vineColors.onSurface,
        ),
        child: Transform.scale(
          scale: 1 - 9 * scale / widget.size,
          transformHitTests: false,
          child: widget.child,
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.sweep, this.radius, this.width, this.base, this.glint)
    : super(repaint: sweep);

  final Color base;
  final Color glint;

  final Animation<double> sweep;
  final double radius;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(
      box,
      Radius.circular(radius),
    ).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = base;
    final t = sweep.value;
    if (t > 0 && t < 1) {
      final strength = math.min(1.0, math.min(t, 1 - t) * 8);
      final mint = Color.lerp(base, glint, strength * .65)!;
      final highlight = Color.lerp(base, glint, strength)!;
      paint.shader = SweepGradient(
        colors: [base, mint, highlight, mint, base],
        stops: const [0, .068, .09, .112, .18],
        transform: GradientRotation(
          (Curves.easeInOutSine.transform(t) - .34) * 2 * math.pi,
        ),
      ).createShader(box);
    }
    canvas.drawRRect(shape, paint);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.base != base ||
      oldDelegate.glint != glint ||
      oldDelegate.radius != radius ||
      oldDelegate.width != width ||
      oldDelegate.sweep != sweep;
}
