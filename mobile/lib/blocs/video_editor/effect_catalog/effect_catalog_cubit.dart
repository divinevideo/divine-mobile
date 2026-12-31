// ABOUTME: The looks and mixes Divine publishes without an app release (#12572,
// ABOUTME: #12855): the catalog, and which color tables are on the device.

import 'dart:async';

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:unified_logger/unified_logger.dart';

/// The effect catalog, and the color tables of its looks on the device.
class EffectCatalogState extends Equatable {
  const EffectCatalogState({
    this.catalog,
    this.tablePaths = const {},
    this.failedTables = const {},
  });

  /// The catalog on the device, or `null` while there is none.
  final EffectCatalog? catalog;

  /// Where the color tables are that a tile or an effect asked for, by hash.
  final Map<String, String> tablePaths;

  /// The hashes of the color tables whose last download failed.
  final Set<String> failedTables;

  /// The ids of the looks nothing draws any more.
  Set<String> get blockedLooks => catalog?.blockedLooks ?? const {};

  EffectCatalogState copyWith({
    EffectCatalog? catalog,
    Map<String, String>? tablePaths,
    Set<String>? failedTables,
  }) => EffectCatalogState(
    catalog: catalog ?? this.catalog,
    tablePaths: tablePaths ?? this.tablePaths,
    failedTables: failedTables ?? this.failedTables,
  );

  @override
  List<Object?> get props => [catalog, tablePaths, failedTables];
}

/// Shows the catalog on the device right away and a newer one once it is
/// here, and loads the color tables the editor shows.
class EffectCatalogCubit extends Cubit<EffectCatalogState>
    with CloseGuardedEmit<EffectCatalogState> {
  EffectCatalogCubit({required EffectCatalogRepository repository})
    : _repository = repository,
      super(const EffectCatalogState()) {
    // An export asks for a new catalog too, and leaves out what it blocks.
    _newCatalogs = _repository.newCatalogs.listen(_show);
  }

  static const _logName = 'EffectCatalogCubit';

  final EffectCatalogRepository _repository;
  late final StreamSubscription<EffectCatalog> _newCatalogs;

  /// Reads the catalog on the device, which names the looks of a draft and
  /// says which are blocked. Never uses the network.
  Future<void> loadStored() async {
    final catalog = await _repository.storedCatalog();
    if (catalog != null) _show(catalog);
  }

  /// Shows [catalog], unless it is older than the one shown already: the cache
  /// can hold one from before a look was blocked, and would offer it again.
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
    try {
      if (await _repository.storedTable(tableHash) == null &&
          state.failedTables.contains(tableHash)) {
        emitIfOpen(
          state.copyWith(
            failedTables: state.failedTables.difference({tableHash}),
          ),
        );
      }
      final path = await _repository.keepTable(tableHash);
      emitIfOpen(
        state.copyWith(
          tablePaths: {...state.tablePaths, tableHash: path},
          failedTables: state.failedTables.difference({tableHash}),
        ),
      );
    } on Exception catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      emitIfOpen(
        state.copyWith(failedTables: {...state.failedTables, tableHash}),
      );
    }
  }

  @override
  Future<void> close() async {
    await _newCatalogs.cancel();
    return super.close();
  }
}
