// ABOUTME: The looks, mixes and shader effects Divine publishes without an app
// ABOUTME: release (#12572, #12855, #12856), and which files are on the device.

import 'dart:async';
import 'dart:typed_data';

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/remote_shader.dart';
import 'package:openvine/services/video_editor/shader_effect_check.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show CustomVideoEffect;
import 'package:unified_logger/unified_logger.dart';

/// The effect catalog, and the files of its effects on the device.
class EffectCatalogState extends Equatable {
  const EffectCatalogState({
    this.catalog,
    this.tablePaths = const {},
    this.failedTables = const {},
    this.shaderPaths = const {},
    this.unusableShaders = const {},
    this.shaderTiles = const {},
  });

  /// The catalog on the device, or `null` while there is none.
  final EffectCatalog? catalog;

  /// Where the color tables are that a tile or an effect asked for, by hash.
  final Map<String, String> tablePaths;

  /// The hashes of the color tables and shader texts whose last download
  /// failed, and of the shader texts that could not be tried out.
  final Set<String> failedTables;

  /// Where the texts are of the shader effects this device can draw, as far as
  /// they were tried out.
  final Map<RemoteShader, String> shaderPaths;

  /// The shader effects this device cannot draw, or not fast enough.
  final Set<RemoteShader> unusableShaders;

  /// The pictures of the shader effect tiles, as JPEGs: each effect on the
  /// picture at a path.
  final Map<(RemoteShader, String), Uint8List> shaderTiles;

  /// The ids of the looks nothing draws any more.
  Set<String> get blockedLooks => catalog?.blockedLooks ?? const {};

  /// The shader effects the effects picker offers, in its order: the listed
  /// ones this build knows and this device can draw.
  List<EditorEffectType> get offeredShaders => [
    for (final (id, shader) in _listedShaders)
      if (shaderPaths.containsKey(shader)) EditorEffectType.shader(id, shader),
  ];

  /// The listed shader effects this build knows, with their ids.
  List<(String, RemoteShader)> get _listedShaders => [
    for (final listed in catalog?.listedShaders ?? const <CatalogShader>[])
      if (RemoteShader.of(listed.spec) case final shader?) (listed.id, shader),
  ];

  /// The ids of the [effects] nothing draws any more; see
  /// [blockedEffectsAmong].
  Set<String> blockedAmong(Iterable<CustomVideoEffect> effects) =>
      blockedEffectsAmong(effects, catalog);

  EffectCatalogState copyWith({
    EffectCatalog? catalog,
    Map<String, String>? tablePaths,
    Set<String>? failedTables,
    Map<RemoteShader, String>? shaderPaths,
    Set<RemoteShader>? unusableShaders,
    Map<(RemoteShader, String), Uint8List>? shaderTiles,
  }) => EffectCatalogState(
    catalog: catalog ?? this.catalog,
    tablePaths: tablePaths ?? this.tablePaths,
    failedTables: failedTables ?? this.failedTables,
    shaderPaths: shaderPaths ?? this.shaderPaths,
    unusableShaders: unusableShaders ?? this.unusableShaders,
    shaderTiles: shaderTiles ?? this.shaderTiles,
  );

  @override
  List<Object?> get props => [
    catalog,
    tablePaths,
    failedTables,
    shaderPaths,
    unusableShaders,
    shaderTiles,
  ];
}

/// Shows the catalog on the device right away and a newer one once it is
/// here, loads the files of the effects the editor shows, and tries shader
/// effects out before it offers them.
class EffectCatalogCubit extends Cubit<EffectCatalogState>
    with CloseGuardedEmit<EffectCatalogState> {
  EffectCatalogCubit({
    required EffectCatalogRepository repository,
    required ShaderEffectCheck shaderCheck,
  }) : _repository = repository,
       _shaderCheck = shaderCheck,
       super(const EffectCatalogState()) {
    // An export asks for a new catalog too, and leaves out what it blocks.
    _newCatalogs = _repository.newCatalogs.listen(_show);
  }

  static const _logName = 'EffectCatalogCubit';

  final EffectCatalogRepository _repository;
  final ShaderEffectCheck _shaderCheck;
  late final StreamSubscription<EffectCatalog> _newCatalogs;

  /// Reads the catalog on the device, which names the looks of a draft and
  /// says which are blocked. Never uses the network.
  Future<void> loadStored() async {
    final catalog = await _repository.storedCatalog();
    if (catalog != null) _show(catalog);
  }

  /// Shows [catalog], unless it is older than the one shown already: the cache
  /// can hold one from before an effect was blocked, and would offer it again.
  void _show(EffectCatalog catalog) {
    final current = state.catalog;
    if (current != null && catalog.revision < current.revision) return;
    emitIfOpen(state.copyWith(catalog: catalog));
  }

  /// Asks for a new catalog, unless the one on the device is recent enough.
  ///
  /// Without a network, or when the new one is not accepted, the one on the
  /// device stays.
  Future<void> refresh() async {
    try {
      await for (final catalog in _repository.watchCatalog()) {
        if (isClosed) return;
        _show(catalog);
      }
    } on EffectCatalogRejectedException catch (error, stackTrace) {
      Log.error(
        'The effect catalog was not accepted',
        name: _logName,
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
    } on EffectCatalogDownloadException catch (error) {
      Log.warning(
        'The effect catalog did not download: $error',
        name: _logName,
        category: LogCategory.video,
      );
    }
  }

  /// Makes sure the color table with the hash [tableHash] is on the device.
  ///
  /// Trying again after a failure takes it out of
  /// [EffectCatalogState.failedTables] first, so failing again shows.
  Future<void> keepTable(String tableHash) async {
    if (state.tablePaths.containsKey(tableHash)) return;
    final path = await _keep(
      tableHash,
      stored: _repository.storedTable,
      keep: _repository.keepTable,
    );
    if (path == null) return;
    emitIfOpen(
      state.copyWith(tablePaths: {...state.tablePaths, tableHash: path}),
    );
  }

  /// Makes sure the text of [shader] is on the device, and finds out whether
  /// this device can draw it. A failed download shows as in [keepTable], and
  /// so does an effect that could not be tried out.
  Future<void> keepShader(RemoteShader shader) async {
    if (state.shaderPaths.containsKey(shader) ||
        state.unusableShaders.contains(shader)) {
      return;
    }
    final path = await _keep(
      shader.textHash,
      stored: (hash) => _repository.storedFile(platformShaderFile, hash),
      keep: (hash) => _repository.keepFile(platformShaderFile, hash),
    );
    if (path == null || isClosed) return;
    final bool isUsable;
    try {
      isUsable = await _shaderCheck.passes(shader, path: path);
    } on Exception catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      _setFailed(shader.textHash, hasFailed: true);
      return;
    }
    emitIfOpen(
      isUsable
          ? state.copyWith(shaderPaths: {...state.shaderPaths, shader: path})
          : state.copyWith(unusableShaders: {...state.unusableShaders, shader}),
    );
  }

  /// Tries every shader effect out that the catalog lists, one after another,
  /// so the effects picker can offer the ones this device can draw (see
  /// [EffectCatalogState.offeredShaders]).
  Future<void> prepareShaders() async {
    for (final listed in state._listedShaders) {
      if (isClosed) return;
      // A newer catalog may have withdrawn it during the tries before it.
      if (state._listedShaders.contains(listed)) await keepShader(listed.$2);
    }
  }

  /// Draws the tile of [shader] over the picture at [picturePath], once this
  /// device was found able to draw it.
  Future<void> drawTile(
    RemoteShader shader, {
    required String picturePath,
  }) async {
    final tile = (shader, picturePath);
    if (state.shaderTiles.containsKey(tile)) return;
    await keepShader(shader);
    final path = state.shaderPaths[shader];
    if (path == null || isClosed) return;
    final picture = await _shaderCheck.drawTile(
      shader,
      path: path,
      picturePath: picturePath,
    );
    if (picture == null) return;
    emitIfOpen(
      state.copyWith(shaderTiles: {...state.shaderTiles, tile: picture}),
    );
  }

  /// The path of the file with the hash [hash], or `null` when it does not
  /// download, which [EffectCatalogState.failedTables] then says.
  Future<String?> _keep(
    String hash, {
    required Future<String?> Function(String hash) stored,
    required Future<String> Function(String hash) keep,
  }) async {
    try {
      if (state.failedTables.contains(hash) && await stored(hash) == null) {
        _setFailed(hash, hasFailed: false);
      }
      final path = await keep(hash);
      _setFailed(hash, hasFailed: false);
      return path;
    } on Exception catch (error, stackTrace) {
      if (isClosed) return null;
      addError(error, stackTrace);
      _setFailed(hash, hasFailed: true);
      return null;
    }
  }

  void _setFailed(String hash, {required bool hasFailed}) {
    if (state.failedTables.contains(hash) == hasFailed) return;
    emitIfOpen(
      state.copyWith(
        failedTables: hasFailed
            ? {...state.failedTables, hash}
            : state.failedTables.difference({hash}),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _newCatalogs.cancel();
    return super.close();
  }
}
