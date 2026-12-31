// ABOUTME: Gets the color tables of the looks an export draws that are not in
// ABOUTME: the app (#12572), and leaves out the ones the user decided to.

import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/complete_parameters_extensions.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/models/video_editor/looks_missing_choice.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/services/video_editor/render_cancellation_registry.dart';
import 'package:openvine/services/video_editor/video_render_failures.dart';
import 'package:openvine/utils/disk_full_error.dart';
import 'package:openvine/utils/effect_catalog.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show CompleteParameters;
import 'package:pro_video_editor/pro_video_editor.dart'
    show CustomVideoEffect, RenderCanceledException;
import 'package:unified_logger/unified_logger.dart';

const _logName = 'LookTables';

/// Gets the color tables the looks of [parameters] need, honoring [token], so
/// a missing one costs no waiting for the render that follows.
///
/// Asks for a new catalog first, briefly, so a look that was withdrawn since
/// the effects picker was last open is left out.
///
/// Throws as [withLoadedLooks] does.
Future<void> prepareLooksForRender(
  CompleteParameters? parameters,
  RenderCancellationToken token,
) async {
  final effects = parameters?.customVideoEffectsFromCompleteMeta ?? const [];
  if (!effects.any((effect) => isRemoteLookId(effect.id))) return;
  try {
    await token.waitFor(openVineEffectCatalog.currentCatalog());
    await token.waitFor(withLoadedLooks(effects));
  } on RenderCanceledException catch (error) {
    throw VideoRenderFailedException(.canceled, cause: error);
  }
}

/// [effects] as the native renderer draws them, each look that is not in the
/// app with the file of its color table; see [withLookTables]. Downloads the
/// tables that are not on the device yet.
///
/// A look the catalog on the device blocks is left out.
///
/// Throws a [LooksUnavailableException] naming the tables that did not
/// download, or a [VideoRenderFailedException] for
/// [VideoRenderFailureReason.insufficientStorage] on a full disk.
Future<List<CustomVideoEffect>> withLoadedLooks(
  List<CustomVideoEffect> effects,
) async {
  if (!effects.any((effect) => isRemoteLookId(effect.id))) return effects;

  final catalog = await openVineEffectCatalog.storedCatalog();
  final blocked = catalog?.blockedLooks ?? const {};
  final tablePaths = <String, String>{};
  final missing = <String, Object>{};
  await Future.wait([
    for (final tableHash in lookTableHashesOf([
      for (final effect in effects)
        if (!blocked.contains(effect.id)) effect,
    ]))
      openVineEffectCatalog
          .keepTable(tableHash)
          .then<void>(
            (path) => tablePaths[tableHash] = path,
            onError: (Object error, StackTrace stackTrace) {
              missing[tableHash] = error;
              Log.error(
                'Failed to load the color table $tableHash for a render',
                name: _logName,
                category: LogCategory.video,
                error: error,
                stackTrace: stackTrace,
              );
            },
          ),
  ]);
  if (missing.isNotEmpty) throw _unavailable(missing);
  return withLookTables(effects, tablePaths: tablePaths, blocked: blocked);
}

/// What the render fails with when the tables in [missing] failed to load,
/// each with its error. Neither trying again nor leaving out a look makes room
/// on a full disk.
VideoRenderFailedException _unavailable(Map<String, Object> missing) {
  for (final error in missing.values) {
    if (isDiskFullFileSystemError(error)) {
      return VideoRenderFailedException.native(error);
    }
  }
  return LooksUnavailableException(
    missing.keys.toSet(),
    cause: missing.values.first,
  );
}

/// [parameters] without the effects whose color table is among [tableHashes],
/// because the user chose that over waiting for files that do not download.
/// Everything else stays as it is, entries this build cannot read included.
CompleteParameters? withoutLooks(
  CompleteParameters? parameters,
  Set<String> tableHashes,
) {
  if (parameters == null || tableHashes.isEmpty) return parameters;
  const key = VideoEditorConstants.effectsStateHistoryKey;
  final stored = parameters.meta[key];
  return parameters.copyWith(
    meta: {
      ...parameters.meta,
      key: videoEffectEntriesToMeta([
        for (final entry in videoEffectEntriesFromMeta(stored))
          if (!tableHashes.contains(entry.remoteLook?.tableHash)) entry,
      ], previous: stored),
    },
  );
}

/// Runs [render] again, or without the looks that did not download, as
/// [choose] says. Dismissing the choice preserves the original failure.
Future<T> renderWithLookFallback<T>({
  required CompleteParameters? parameters,
  required Future<T> Function(CompleteParameters? parameters) render,
  required Future<LooksMissingChoice?> Function() choose,
}) async {
  final leftOut = <String>{};
  while (true) {
    try {
      return await render(withoutLooks(parameters, leftOut));
    } on LooksUnavailableException catch (error) {
      switch (await choose()) {
        case LooksMissingChoice.retry:
          continue;
        case LooksMissingChoice.leaveOut:
          leftOut.addAll(error.tableHashes);
        case null:
          rethrow;
      }
    }
  }
}
