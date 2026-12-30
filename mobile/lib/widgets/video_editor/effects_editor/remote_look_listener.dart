// ABOUTME: Loads the color tables of the looks on the video that are not in the
// ABOUTME: app (#12572), and tells the creator which ones the preview leaves out.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Asks for a new catalog when the effects picker opens, keeps the color table
/// of every look the preview shows on the device, and shows a snackbar when one
/// does not download or the look was withdrawn.
///
/// A table only a tile of the picker asked for fails without a word: the tile
/// shows the plain picture.
class RemoteLookListener extends StatelessWidget {
  const RemoteLookListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        // The picker is about to offer the looks.
        BlocListener<VideoEditorEffectsCubit, VideoEditorEffectsState>(
          listenWhen: (previous, current) =>
              !previous.isEditing && current.isEditing,
          listener: (context, state) => runDetached(
            context.read<EffectCatalogCubit>().refresh(),
            'refresh the effect catalog',
            logName: 'RemoteLookListener',
            category: LogCategory.video,
          ),
        ),
        BlocListener<VideoEditorEffectsCubit, VideoEditorEffectsState>(
          listenWhen: (previous, current) {
            final looks = context.read<EffectCatalogCubit>().state;
            return !setEquals(
              _tablesOf(previous, looks),
              _tablesOf(current, looks),
            );
          },
          listener: (context, state) {
            final cubit = context.read<EffectCatalogCubit>();
            _keepTables(cubit, _tablesOf(state, cubit.state));
          },
        ),
        // A newer catalog lists a withdrawn look on the video again.
        BlocListener<EffectCatalogCubit, EffectCatalogState>(
          listenWhen: (previous, current) =>
              previous.blockedLooks.difference(current.blockedLooks).isNotEmpty,
          listener: (context, state) => _keepTables(
            context.read<EffectCatalogCubit>(),
            _tablesOf(context.read<VideoEditorEffectsCubit>().state, state),
          ),
        ),
        BlocListener<EffectCatalogCubit, EffectCatalogState>(
          listenWhen: (previous, current) => current.failedTables
              .difference(previous.failedTables)
              .intersection(
                _tablesOf(
                  context.read<VideoEditorEffectsCubit>().state,
                  current,
                ),
              )
              .isNotEmpty,
          listener: (context, state) => _showDownloadFailed(context),
        ),
        BlocListener<VideoEditorEffectsCubit, VideoEditorEffectsState>(
          listenWhen: (previous, current) {
            final blocked = context
                .read<EffectCatalogCubit>()
                .state
                .blockedLooks;
            return !_looksOf(previous)
                .intersection(blocked)
                .containsAll(_looksOf(current).intersection(blocked));
          },
          listener: (context, state) => _showBlocked(context),
        ),
        BlocListener<EffectCatalogCubit, EffectCatalogState>(
          listenWhen: (previous, current) => current.blockedLooks
              .difference(previous.blockedLooks)
              .intersection(
                _looksOf(context.read<VideoEditorEffectsCubit>().state),
              )
              .isNotEmpty,
          listener: (context, state) => _showBlocked(context),
        ),
      ],
      child: child,
    );
  }

  /// The tables of the looks on the video, apart from the withdrawn ones,
  /// which nothing draws, so their tables are neither loaded nor missed.
  static Set<String> _tablesOf(
    VideoEditorEffectsState state,
    EffectCatalogState looks,
  ) => lookTableHashesOf([
    for (final effect in state.previewCustomEffects)
      if (!looks.blockedLooks.contains(effect.id)) effect,
  ]);

  static Set<String> _looksOf(VideoEditorEffectsState state) => {
    for (final effect in state.previewCustomEffects)
      if (isRemoteLookId(effect.id)) effect.id,
  };

  static void _keepTables(EffectCatalogCubit cubit, Set<String> tableHashes) {
    for (final tableHash in tableHashes) {
      runDetached(
        cubit.keepTable(tableHash),
        'load the color table of a look on the video',
        logName: 'RemoteLookListener',
        category: LogCategory.video,
      );
    }
  }

  static void _showDownloadFailed(BuildContext context) {
    final cubit = context.read<EffectCatalogCubit>();
    final effects = context.read<VideoEditorEffectsCubit>();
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
            _keepTables(cubit, _tablesOf(effects.state, cubit.state));
          },
        ),
      );
  }

  static void _showBlocked(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        DivineSnackbarContainer.snackBar(
          context.l10n.videoEditorLookBlocked,
          error: true,
        ),
      );
  }
}
