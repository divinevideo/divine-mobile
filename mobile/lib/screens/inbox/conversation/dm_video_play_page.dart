// ABOUTME: Full-screen playback page for a received encrypted (kind 15) video
// ABOUTME: DM. Decrypts through DmVideoPlaybackCubit, plays, and saves on demand.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show DmMessage;
import 'package:openvine/blocs/dm/video_playback/dm_video_playback_cubit.dart';
import 'package:openvine/config/bug_report_config.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/permissions_providers.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_clip_save_scope.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/recap_share_cache.dart';
import 'package:openvine/utils/share_position_origin.dart';
import 'package:openvine/utils/share_sheet.dart';
import 'package:openvine/widgets/manual_video_player.dart';
import 'package:unified_logger/unified_logger.dart';

/// Plays a received encrypted video DM.
///
/// The page wires [DmVideoPlaybackCubit], which plays the video the account
/// keeps on this device, downloading and decrypting it the first time. The key
/// and nonce never leave the message metadata.
class DmVideoPlayPage extends ConsumerWidget {
  /// Creates a play page for [message], a kind 15 video DM.
  const DmVideoPlayPage({
    required this.message,
    this.canAddToClips = false,
    super.key,
  });

  /// The received kind 15 message whose [DmMessage.fileMetadata] is a video.
  final DmMessage message;

  /// Whether the save action also offers adding the video to the viewer's
  /// clips, behind the C2PA check. Only for a video someone else sent.
  final bool canAddToClips;

  /// Opens the page for [message] on the enclosing navigator, and records
  /// the video as played, so its card stops blurring its preview.
  static Future<void> open(
    BuildContext context,
    DmMessage message, {
    bool canAddToClips = false,
  }) {
    ProviderScope.containerOf(
      context,
      listen: false,
    ).read(dmVideoPreviewMemoryProvider)?.markWatched(message.id);
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            DmVideoPlayPage(message: message, canAddToClips: canAddToClips),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The store is the signed-in account's, so a switch rebuilds the cubit.
    final store = ref.watch(dmVideoStoreProvider);
    final gallerySaveService = ref.watch(gallerySaveServiceProvider);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          key: ValueKey((store, gallerySaveService)),
          create: (_) {
            final cubit = DmVideoPlaybackCubit(
              message: message,
              store: store,
              gallerySaveService: gallerySaveService,
            );
            unawaited(cubit.load());
            return cubit;
          },
        ),
        const DmClipSaveProvider(),
      ],
      child: DmVideoPlayView(canAddToClips: canAddToClips),
    );
  }
}

/// UI for [DmVideoPlayPage]. Reads [DmVideoPlaybackCubit] from context.
class DmVideoPlayView extends StatelessWidget {
  /// Creates a [DmVideoPlayView].
  @visibleForTesting
  const DmVideoPlayView({this.canAddToClips = false, super.key});

  /// See [DmVideoPlayPage.canAddToClips].
  final bool canAddToClips;

  @override
  Widget build(BuildContext context) {
    final status = context.select(
      (DmVideoPlaybackCubit cubit) => cubit.state.status,
    );
    // The Linux share sheet cannot accept files.
    final canShareRecap =
        defaultTargetPlatform != TargetPlatform.linux &&
        context.read<DmVideoPlaybackCubit>().isCreatorRecap;
    return BlocListener<DmVideoPlaybackCubit, DmVideoPlaybackState>(
      listenWhen: (previous, current) =>
          previous.saveStatus != current.saveStatus,
      listener: _onSaveStatus,
      child: Scaffold(
        backgroundColor: VineTheme.backgroundColor,
        // The video runs up under the bar, whose buttons float over it as in
        // the fullscreen feed.
        extendBodyBehindAppBar: true,
        appBar: DiVineAppBar(
          title: '',
          showBackButton: true,
          backgroundMode: DiVineAppBarBackgroundMode.transparent,
          forceMaterialTransparency: true,
          systemOverlayStyle: VineTheme.statusBarStyle,
          expandLeadingHitArea: true,
          style: DiVineAppBarStyle.overMediaStyle.copyWith(
            horizontalPadding: 12,
            leadingWidth: 72,
          ),
          customActions: [
            if (status == DmVideoPlaybackStatus.ready && canShareRecap)
              const _ShareRecapButton(),
            if (status == DmVideoPlaybackStatus.ready)
              _SaveButton(canAddToClips: canAddToClips),
          ],
        ),
        // Ends above the system navigation bar, which would otherwise cover
        // the bottom of the clip.
        body: SafeArea(
          top: false,
          child: Center(
            child: switch (status) {
              DmVideoPlaybackStatus.loading => const _Loading(),
              DmVideoPlaybackStatus.failed => const _Unavailable(),
              DmVideoPlaybackStatus.ready => const _Player(),
            },
          ),
        ),
      ),
    );
  }

  void _onSaveStatus(BuildContext context, DmVideoPlaybackState state) {
    final l10n = context.l10n;
    final destination = context
        .read<DmVideoPlaybackCubit>()
        .galleryDestinationName;
    final (message, isError) = switch (state.saveStatus) {
      DmVideoSaveStatus.idle || DmVideoSaveStatus.saving => (null, false),
      DmVideoSaveStatus.saved => (
        l10n.libraryClipsSavedToDestination(1, destination),
        false,
      ),
      DmVideoSaveStatus.permissionDenied => (
        l10n.libraryGalleryPermissionDenied(destination),
        true,
      ),
      DmVideoSaveStatus.failed => (l10n.videoClipSaveFailed, true),
    };
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(DivineSnackbarContainer.snackBar(message, error: isError));
  }
}

class _ShareRecapButton extends StatefulWidget {
  const _ShareRecapButton();

  @override
  State<_ShareRecapButton> createState() => _ShareRecapButtonState();
}

class _ShareRecapButtonState extends State<_ShareRecapButton> {
  bool _sharing = false;

  @override
  Widget build(BuildContext context) => DivineIconButton(
    icon: DivineIconName.shareFat,
    type: DivineIconButtonType.ghostOverMedia,
    size: DivineIconButtonSize.small,
    onPressed: _sharing ? null : () => unawaited(_share()),
    semanticLabel: context.l10n.shareVideoLabel,
  );

  Future<void> _share() async {
    final playback = context.read<DmVideoPlaybackCubit>();
    final anchor = shareAnchorForContext(context);
    setState(() => _sharing = true);
    try {
      await playback.withRecapFile((video) async {
        final file = await createRecapShareFile();
        var handedOff = false;
        try {
          await video.copy(file.path);
          if (!mounted || playback.isClosed) return;

          // A platform can return when the destination is chosen, before it
          // reads the file. Leave the export in the cache for that handoff.
          final result = await showShareSheetAtOrigin(
            ShareParams(files: [XFile(file.path, mimeType: 'video/mp4')]),
            sharePositionOrigin: anchor,
          );
          handedOff = result.status != ShareResultStatus.dismissed;
        } finally {
          if (!handedOff) await discardRecapShareFile(file);
        }
      });
    } on Object catch (error) {
      Log.warning(
        'Recap share failed',
        name: 'DmVideoPlayPage',
        category: LogCategory.video,
        error: error.runtimeType,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        DivineSnackbarContainer.snackBar(
          context.l10n.shareActionFailed,
          error: true,
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }
}

/// Where the save action puts the video.
enum _SaveDestination { clips, gallery }

class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.canAddToClips});

  final bool canAddToClips;

  @override
  Widget build(BuildContext context) {
    final saving = context.select(
      (DmVideoPlaybackCubit cubit) =>
          cubit.state.saveStatus == DmVideoSaveStatus.saving,
    );
    return DivineIconButton(
      icon: DivineIconName.downloadSimple,
      type: DivineIconButtonType.ghostOverMedia,
      size: DivineIconButtonSize.small,
      onPressed: saving ? null : () => unawaited(_onPressed(context)),
      semanticLabel: context.l10n.shareSheetSaveVideo,
    );
  }

  /// Saves to the gallery, or first asks whether the video goes to the
  /// gallery or into the viewer's clips.
  Future<void> _onPressed(BuildContext context) async {
    final playback = context.read<DmVideoPlaybackCubit>();
    if (!canAddToClips) {
      await playback.saveToGallery();
      return;
    }

    final l10n = context.l10n;
    _SaveDestination? destination;
    await VineBottomSheetActionMenu.show(
      context: context,
      options: [
        VineBottomSheetActionData(
          iconPath: DivineIconName.filmSlate.assetPath,
          label: l10n.shareSheetAddToClips,
          onTap: () => destination = _SaveDestination.clips,
        ),
        VineBottomSheetActionData(
          iconPath: DivineIconName.downloadSimple.assetPath,
          label: l10n.shareSheetSaveToGallery,
          onTap: () => destination = _SaveDestination.gallery,
        ),
      ],
    );
    if (!context.mounted) return;

    switch (destination) {
      case _SaveDestination.clips:
        await addReceivedClipToLibrary(context, playback.message);
      case _SaveDestination.gallery:
        await playback.saveToGallery();
      case null:
        return;
    }
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        const DivineCircularProgressIndicator(color: VineTheme.whiteText),
        Text(
          context.l10n.commonLoading,
          style: VineTheme.bodyLargeFont(color: VineTheme.whiteText),
        ),
      ],
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        const DivineIcon(
          icon: DivineIconName.warningCircle,
          color: VineTheme.whiteText,
          size: 48,
        ),
        Text(
          context.l10n.dmVideoUnavailable,
          style: VineTheme.bodyLargeFont(color: VineTheme.whiteText),
        ),
      ],
    );
  }
}

/// Plays the decrypted clip on a loop, in its own shape. Owns the native
/// player controller; a player failure, at start or later, is reported to the
/// cubit, which shows the clip as unavailable and keeps the kept video.
class _Player extends StatefulWidget {
  const _Player();

  @override
  State<_Player> createState() => _PlayerState();
}

class _PlayerState extends State<_Player> {
  /// How long the player may stay in error before the page gives up. Android
  /// re-prepares after a decoder error, up to twice 350 ms apart, and reports
  /// the error meanwhile; a player that recovers must keep playing.
  static const _errorGrace = Duration(seconds: 3);

  DivineVideoPlayerController? _controller;
  String? _path;
  StreamSubscription<DivineVideoPlayerState>? _stateSubscription;
  Timer? _errorGraceTimer;

  /// Width over height as the clip displays; null until the player knows.
  double? _aspectRatio;

  @override
  void initState() {
    super.initState();
    final path = context.read<DmVideoPlaybackCubit>().state.clipPath;
    if (path != null) unawaited(_start(path));
  }

  Future<void> _start(String path) async {
    _path = path;
    final controller = DivineVideoPlayerController(
      useTexture: true,
      debugLabel: 'dm_video_play',
    );
    try {
      await controller.initialize();
      await controller.setSource(VideoClip.file(path));
      await controller.setLooping(looping: true);
      await controller.playAutomatically(
        isForeground: playbackEligibleForLifecycleState(
          WidgetsBinding.instance.lifecycleState,
        ),
      );
    } catch (error, stackTrace) {
      // Torn down after the failure is told: a teardown that fails too must
      // not leave the page loading.
      runDetached(
        controller.dispose(),
        'dispose a DM video player that failed to start',
        logName: 'DmVideoPlayPage',
        category: LogCategory.video,
      );
      if (mounted) {
        context.read<DmVideoPlaybackCubit>().playbackFailed(
          _PlayerFailure(
            error is PlatformException
                ? '${error.code}: ${error.message}'
                : '${error.runtimeType}: $error',
            path,
          ),
          stackTrace,
          cause: error,
        );
      }
      return;
    }
    if (!mounted) {
      await controller.dispose();
      return;
    }
    setState(() => _controller = controller);
    _stateSubscription = controller.stateStream.listen(_onPlayerState);
    _onPlayerState(controller.state);
  }

  /// A failure after start would otherwise leave the texture black forever.
  void _onPlayerState(DivineVideoPlayerState state) {
    if (!mounted) return;
    if (state.status == PlaybackStatus.error) {
      _errorGraceTimer ??= Timer(_errorGrace, _failIfStillInError);
      return;
    }
    _errorGraceTimer?.cancel();
    _errorGraceTimer = null;
    // Already the displayed shape: the player reports the size after rotation
    // and pixel aspect, and rotates the texture itself.
    final aspectRatio = state.aspectRatio;
    if (aspectRatio > 0 && aspectRatio != _aspectRatio) {
      setState(() => _aspectRatio = aspectRatio);
    }
  }

  /// Reports the failure once and stops listening, so a player that sends
  /// the error again does not report it twice.
  void _failIfStillInError() {
    _errorGraceTimer = null;
    final state = _controller?.state;
    if (!mounted || state == null || state.status != PlaybackStatus.error) {
      return;
    }
    unawaited(_stateSubscription?.cancel());
    _stateSubscription = null;
    context.read<DmVideoPlaybackCubit>().playbackFailed(
      _PlayerFailure(state.errorMessage, _path),
      StackTrace.current,
    );
  }

  @override
  void dispose() {
    _errorGraceTimer?.cancel();
    unawaited(_stateSubscription?.cancel());
    final controller = _controller;
    if (controller != null) unawaited(controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) {
      return const DivineCircularProgressIndicator(color: VineTheme.whiteText);
    }
    final player = ManualVideoPlayer(controller: controller);
    final aspectRatio = _aspectRatio;
    if (aspectRatio == null) return player;
    return AspectRatio(aspectRatio: aspectRatio, child: player);
  }
}

/// The player could not start the kept video, or failed while playing it.
class _PlayerFailure implements Exception {
  /// Keeps [path] and the file's name out of [text]: they name the account
  /// and the message, and a native player can quote either.
  _PlayerFailure(String? text, String? path)
    : message = text == null ? null : redactFilesAndPaths(text, [path]);

  /// The player's diagnostic text, when it gave one.
  final String? message;

  @override
  String toString() => 'Video player failed: ${message ?? 'unknown error'}';
}
