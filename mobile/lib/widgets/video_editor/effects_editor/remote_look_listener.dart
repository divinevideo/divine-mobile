// ABOUTME: Loads the files of the looks (#12572) and shader effects (#12856) on
// ABOUTME: the video, and tells the creator which ones the preview leaves out.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/models/video_editor/remote_shader.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show CustomVideoEffect;
import 'package:unified_logger/unified_logger.dart';

/// Keeps the files of the loaded effects the preview shows on the device: the
/// color table of a look, the shader of a shader effect. Shows a snackbar when
/// one does not download, when an effect was withdrawn, and when this device
/// cannot draw a shader effect.
///
/// Asks for a new catalog when the effects picker opens or the video has such
/// an effect, which may have been withdrawn since, and tries the shader effects
/// out while the picker is open, so it can offer them.
///
/// A file only a tile of the picker asked for fails without a word: the tile
/// shows the plain picture.
///
/// A withdrawn effect also discards a finished video made with it: the editor
/// shows the video without the effect, so that is how it has to be posted.
class RemoteLookListener extends ConsumerWidget {
  const RemoteLookListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MultiBlocListener(
      listeners: [
        BlocListener<VideoEditorEffectsCubit, VideoEditorEffectsState>(
          listenWhen: (previous, current) =>
              (!previous.isEditing && current.isEditing) ||
              (_loadedOn(previous).isEmpty && _loadedOn(current).isNotEmpty),
          listener: (context, state) => _run(
            context.read<EffectCatalogCubit>().refresh(),
            'refresh the effect catalog',
          ),
        ),
        // The picker is about to offer the shader effects.
        BlocListener<VideoEditorEffectsCubit, VideoEditorEffectsState>(
          listenWhen: (previous, current) =>
              !previous.isEditing && current.isEditing,
          listener: (context, state) => _prepareShaders(context),
        ),
        BlocListener<EffectCatalogCubit, EffectCatalogState>(
          listenWhen: (previous, current) =>
              previous.catalog != current.catalog &&
              context.read<VideoEditorEffectsCubit>().state.isEditing,
          listener: (context, state) => _prepareShaders(context),
        ),
        // A newer catalog can list a withdrawn effect on the video again.
        ..._whenAdded(context, _neededOn, _keepFiles),
        BlocListener<EffectCatalogCubit, EffectCatalogState>(
          listenWhen: (previous, current) => current.failedTables
              .difference(previous.failedTables)
              .intersection(
                _filesOn(
                  context.read<VideoEditorEffectsCubit>().state,
                  current,
                ),
              )
              .isNotEmpty,
          listener: (context, state) => _showDownloadFailed(context),
        ),
        ..._whenAdded(
          context,
          (effects, catalog) =>
              catalog.blockedAmong(effects.previewCustomEffects),
          (context) => _onBlocked(context, ref),
        ),
        ..._whenAdded(
          context,
          (effects, catalog) => remoteShadersOf(
            _drawnOn(effects, catalog),
          ).intersection(catalog.unusableShaders),
          (context) =>
              _showLeftOut(context, context.l10n.videoEditorEffectUnsupported),
        ),
      ],
      child: child,
    );
  }

  /// Calls [onAdded] whenever the video or the catalog changes so that
  /// [select] finds something it did not find before.
  static List<BlocListener> _whenAdded<T>(
    BuildContext context,
    Set<T> Function(VideoEditorEffectsState, EffectCatalogState) select,
    void Function(BuildContext context) onAdded,
  ) => [
    BlocListener<VideoEditorEffectsCubit, VideoEditorEffectsState>(
      listenWhen: (previous, current) {
        final catalog = context.read<EffectCatalogCubit>().state;
        return !select(previous, catalog).containsAll(select(current, catalog));
      },
      listener: (context, _) => onAdded(context),
    ),
    BlocListener<EffectCatalogCubit, EffectCatalogState>(
      listenWhen: (previous, current) {
        final effects = context.read<VideoEditorEffectsCubit>().state;
        return !select(effects, previous).containsAll(select(effects, current));
      },
      listener: (context, _) => onAdded(context),
    ),
  ];

  /// The ids of the loaded effects on the video.
  static Set<String> _loadedOn(VideoEditorEffectsState state) => {
    for (final effect in state.previewCustomEffects)
      if (isRemoteLookId(effect.id) || isRemoteShaderId(effect.id)) effect.id,
  };

  /// The effects on the video apart from the withdrawn ones, which nothing
  /// draws, so their files are neither loaded nor missed.
  static List<CustomVideoEffect> _drawnOn(
    VideoEditorEffectsState state,
    EffectCatalogState catalog,
  ) {
    final effects = state.previewCustomEffects;
    final blocked = catalog.blockedAmong(effects);
    return [
      for (final effect in effects)
        if (!blocked.contains(effect.id)) effect,
    ];
  }

  /// What [_keepFiles] gets for the effects on the video: color tables by
  /// their hash, and shader effects as a whole, as two versions of one can
  /// share a text and are still tried out each.
  static Set<Object> _neededOn(
    VideoEditorEffectsState state,
    EffectCatalogState catalog,
  ) {
    final drawn = _drawnOn(state, catalog);
    return {...lookTableHashesOf(drawn), ...remoteShadersOf(drawn)};
  }

  /// The hashes of the files the effects on the video are drawn from.
  static Set<String> _filesOn(
    VideoEditorEffectsState state,
    EffectCatalogState catalog,
  ) {
    final drawn = _drawnOn(state, catalog);
    return {
      ...lookTableHashesOf(drawn),
      for (final shader in remoteShadersOf(drawn)) shader.textHash,
    };
  }

  static void _keepFiles(BuildContext context) {
    final cubit = context.read<EffectCatalogCubit>();
    final drawn = _drawnOn(
      context.read<VideoEditorEffectsCubit>().state,
      cubit.state,
    );
    for (final hash in lookTableHashesOf(drawn)) {
      _run(
        cubit.keepTable(hash),
        'load the color table of a look on the video',
      );
    }
    for (final shader in remoteShadersOf(drawn)) {
      _run(
        cubit.keepShader(shader),
        'load the shader of an effect on the video',
      );
    }
  }

  static void _prepareShaders(BuildContext context) => _run(
    context.read<EffectCatalogCubit>().prepareShaders(),
    'try out the shader effects of the picker',
  );

  static void _run(Future<void> work, String description) => runDetached(
    work,
    description,
    logName: 'RemoteLookListener',
    category: LogCategory.video,
  );

  static void _showDownloadFailed(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        DivineSnackbarContainer.snackBar(
          context.l10n.videoEditorLookDownloadFailed,
          error: true,
          actionLabel: context.l10n.commonRetry,
          onActionPressed: () {
            messenger.hideCurrentSnackBar();
            if (context.mounted) _keepFiles(context);
          },
        ),
      );
  }

  static void _onBlocked(BuildContext context, WidgetRef ref) {
    ref
        .read(videoEditorProvider.notifier)
        .discardVideoWithBlockedEffects(
          context.read<EffectCatalogCubit>().state.blockedAmong(
            context.read<VideoEditorEffectsCubit>().state.previewCustomEffects,
          ),
        );
    _showLeftOut(context, context.l10n.videoEditorLookBlocked);
  }

  static void _showLeftOut(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(DivineSnackbarContainer.snackBar(message, error: true));
  }
}
