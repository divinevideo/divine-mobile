// ABOUTME: Gets the files of the looks (#12572) and shader effects (#12856) an
// ABOUTME: export draws that are not in the app, or leaves the effects out.

import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/complete_parameters_extensions.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/looks_missing_choice.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/models/video_editor/remote_shader.dart';
import 'package:openvine/services/video_editor/render_cancellation_registry.dart';
import 'package:openvine/services/video_editor/video_render_failures.dart';
import 'package:openvine/utils/disk_full_error.dart';
import 'package:openvine/utils/effect_catalog.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show CompleteParameters;
import 'package:pro_video_editor/pro_video_editor.dart'
    show CustomVideoEffect, RenderCanceledException;
import 'package:unified_logger/unified_logger.dart';

const _logName = 'LookTables';

/// [parameters] without the withdrawn effects, once the files the other loaded
/// looks and shader effects need are on the device, so a missing one costs no
/// waiting for the render that follows. Honors [token].
///
/// Asks for a new catalog first, briefly, so an effect that was withdrawn since
/// the effects picker was last open is left out.
///
/// Throws as [withLoadedLooks] does.
Future<CompleteParameters?> prepareLooksForRender(
  CompleteParameters? parameters,
  RenderCancellationToken token,
) async {
  if (loadedEffectsOf(parameters).isEmpty) return parameters;
  try {
    await token.waitFor(openVineEffectCatalog.currentCatalog());
    final blocked = withdrawnEffectsOf(parameters);
    final drawn = blocked.isEmpty
        ? parameters
        : _withoutEffects(
            parameters,
            (effect) => blocked.contains(effect.type.customId),
          );
    await token.waitFor(
      withLoadedLooks(
        drawn?.customVideoEffectsFromCompleteMeta ?? const [],
        blocked: const {},
      ),
    );
    return drawn;
  } on RenderCanceledException catch (error) {
    throw VideoRenderFailedException(.canceled, cause: error);
  }
}

/// The looks and shader effects of [parameters] that are not in the app.
List<CustomVideoEffect> loadedEffectsOf(CompleteParameters? parameters) => [
  ...?parameters?.customVideoEffectsFromCompleteMeta.where(_isLoaded),
];

/// The ids of the effects of [parameters] Divine has withdrawn, as the newest
/// catalog read since the app started says; see [blockedEffectsAmong].
Set<String> withdrawnEffectsOf(CompleteParameters? parameters) =>
    blockedEffectsAmong(
      loadedEffectsOf(parameters),
      openVineEffectCatalog.newestCatalog,
    );

bool _isLoaded(CustomVideoEffect effect) =>
    isRemoteLookId(effect.id) || isRemoteShaderId(effect.id);

/// [effects] as the native renderer draws them, each look that is not in the
/// app with the file of its color table and each loaded shader effect with the
/// one of its shader; see [withLookTables] and [withShaderFiles]. Downloads the
/// files that are not on the device yet.
///
/// An effect in [blocked] — or, when [blocked] is omitted, one the catalog on
/// the device blocks — is left out, and so is a shader effect this device
/// cannot draw, which would cost the whole export.
///
/// Throws a [LooksUnavailableException] naming the files that did not
/// download and the shaders that could not be tried out, or a
/// [VideoRenderFailedException] for
/// [VideoRenderFailureReason.insufficientStorage] on a full disk.
Future<List<CustomVideoEffect>> withLoadedLooks(
  List<CustomVideoEffect> given, {
  Set<String>? blocked,
}) async {
  final effects = withoutRendererShaders(given);
  if (!effects.any(_isLoaded)) return effects;

  final effectiveBlocked =
      blocked ??
      blockedEffectsAmong(
        effects,
        await openVineEffectCatalog.storedCatalog(),
      );
  final drawn = [
    for (final effect in effects)
      if (!effectiveBlocked.contains(effect.id)) effect,
  ];
  final paths = <String, String>{};
  final missing = <String, Object>{};
  Future<void> load(String hash, Future<String> file) => file.then<void>(
    (path) => paths[hash] = path,
    onError: (Object error, StackTrace stackTrace) {
      missing[hash] = error;
      Log.error(
        'Failed to load the effect file $hash for a render',
        name: _logName,
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
    },
  );
  final shaders = remoteShadersOf(drawn);
  await Future.wait([
    for (final hash in lookTableHashesOf(drawn))
      load(hash, openVineEffectCatalog.keepTable(hash)),
    for (final hash in {for (final shader in shaders) shader.textHash})
      load(hash, openVineEffectCatalog.keepFile(platformShaderFile, hash)),
  ]);
  if (missing.isNotEmpty) throw _unavailable(missing);

  final shaderPaths = <RemoteShader, String>{};
  for (final shader in shaders) {
    final path = paths[shader.textHash]!;
    try {
      if (await openVineShaderCheck.passes(shader, path: path)) {
        shaderPaths[shader] = path;
      } else {
        Log.warning(
          'A render leaves out the shader effect ${shader.textHash}, which '
          'this device cannot draw',
          name: _logName,
          category: LogCategory.video,
        );
      }
    } on Exception catch (error, stackTrace) {
      missing[shader.textHash] = error;
      Log.error(
        'Failed to try out the shader effect ${shader.textHash} for a render',
        name: _logName,
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
  if (missing.isNotEmpty) throw _unavailable(missing);
  return withShaderFiles(
    withLookTables(effects, tablePaths: paths, blocked: effectiveBlocked),
    paths: shaderPaths,
    blocked: effectiveBlocked,
  );
}

/// What the render fails with when the files in [missing] failed to load,
/// each with its error. Neither trying again nor leaving out an effect makes
/// room on a full disk.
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

/// [parameters] without the effects whose color table or shader is among
/// [tableHashes], because the user chose that over waiting for files that do
/// not download.
CompleteParameters? withoutLooks(
  CompleteParameters? parameters,
  Set<String> tableHashes,
) => tableHashes.isEmpty
    ? parameters
    : _withoutEffects(
        parameters,
        (effect) => tableHashes.contains(
          effect.remoteLook?.tableHash ?? effect.type.remoteShader?.textHash,
        ),
      );

/// [parameters] without the effects [isLeftOut] picks. Everything else stays
/// as it is, entries this build cannot read included.
CompleteParameters? _withoutEffects(
  CompleteParameters? parameters,
  bool Function(EditorVideoEffect effect) isLeftOut,
) {
  if (parameters == null) return null;
  const key = VideoEditorConstants.effectsStateHistoryKey;
  final stored = parameters.meta[key];
  return parameters.copyWith(
    meta: {
      ...parameters.meta,
      key: videoEffectEntriesToMeta([
        for (final entry in videoEffectEntriesFromMeta(stored))
          if (!isLeftOut(entry)) entry,
      ], previous: stored),
    },
  );
}

/// Runs [render] again, or without the effects that did not download, as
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
