// ABOUTME: Plays a video whose file only the signed-in account may open.
// ABOUTME: Signs the request before loading, since others get a 404.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/utils/blossom_blob_hash.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/manual_video_player.dart';
import 'package:openvine/widgets/owner_media_thumbnail.dart';
import 'package:unified_logger/unified_logger.dart';

/// Loops [video] for the account that owns it. A tap pauses and resumes it.
class OwnerMediaPlayer extends ConsumerStatefulWidget {
  const OwnerMediaPlayer({required this.video, super.key});

  final VideoEvent video;

  @override
  ConsumerState<OwnerMediaPlayer> createState() => _OwnerMediaPlayerState();
}

class _OwnerMediaPlayerState extends ConsumerState<OwnerMediaPlayer>
    with WidgetsBindingObserver {
  DivineVideoPlayerController? _controller;
  StreamSubscription<DivineVideoPlayerState>? _stateSubscription;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _runDetached(_load(), 'load owner video');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _release();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller != null && !playbackEligibleForLifecycleState(state)) {
      _runDetached(controller.pause(), 'pause owner video in background');
    }
  }

  void _release() {
    final cancelled = _stateSubscription?.cancel();
    final controller = _controller;
    _stateSubscription = null;
    _controller = null;
    if (cancelled != null) {
      _runDetached(cancelled, 'stop watching owner video');
    }
    if (controller != null) {
      _runDetached(controller.dispose(), 'dispose owner video player');
    }
  }

  void _fail(Object? error) {
    Log.warning(
      'Could not play the hidden video ${widget.video.id}: $error',
      name: 'OwnerMediaPlayer',
      category: LogCategory.video,
    );
    _release();
    if (!mounted) return;
    setState(() {
      _ready = false;
      _failed = true;
    });
  }

  void _runDetached(Future<void> operation, String description) => runDetached(
    operation,
    description,
    logName: 'OwnerMediaPlayer',
    category: LogCategory.video,
  );

  Future<void> _load() async {
    final url = widget.video.videoUrl;
    if (url == null || url.isEmpty) {
      setState(() => _failed = true);
      return;
    }
    final result = await ref
        .read(mediaViewerAuthServiceProvider)
        .createAuthHeaders(
          sha256Hash: extractSha256FromBlossomUrl(url),
          serverUrl: extractMediaServerUrl(url),
        );
    if (!mounted) return;
    final controller = DivineVideoPlayerController(
      useTexture: true,
      debugLabel: 'private-video',
    );
    _controller = controller;
    // A refused or unreachable file arrives as a state, not as an exception.
    _stateSubscription = controller.stateStream.listen((state) {
      if (state.hasError) _fail(state.errorMessage);
    });
    try {
      await controller.initialize();
      if (!mounted || _controller != controller) return;
      await controller.setLooping(looping: true);
      if (!mounted || _controller != controller) return;
      await controller.setSource(
        VideoClip.network(
          url,
          trimToCommonTrackEnd: true,
          httpHeaders: result.headersOrNull ?? const {},
        ),
      );
      // Left or failed while it was loading, and released there.
      if (!mounted || _controller != controller) return;
      setState(() => _ready = true);
      if (playbackEligibleForLifecycleState(
        WidgetsBinding.instance.lifecycleState,
      )) {
        await controller.play();
      }
    } on Object catch (error) {
      if (_controller == controller) _fail(error);
    }
  }

  void _retry() {
    setState(() => _failed = false);
    _runDetached(_load(), 'load owner video again');
  }

  Future<void> _togglePlay() async {
    final controller = _controller;
    if (controller == null) return;
    if (controller.state.isPlaying || controller.state.isBuffering) {
      await controller.pause();
    } else {
      await controller.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final placeholder = OwnerMediaThumbnail(
      video: widget.video,
      fit: BoxFit.contain,
    );
    if (_failed) {
      return Stack(
        fit: StackFit.expand,
        children: [
          placeholder,
          Center(
            child: DivineButton(
              label: l10n.commonRetry,
              type: DivineButtonType.secondary,
              onPressed: _retry,
            ),
          ),
        ],
      );
    }
    return Semantics(
      button: true,
      label: l10n.videoPlayerPlayVideo,
      child: GestureDetector(
        onTap: () => _runDetached(_togglePlay(), 'toggle owner video'),
        child: ManualVideoPlayer(
          controller: _ready ? _controller : null,
          placeholder: placeholder,
        ),
      ),
    );
  }
}
