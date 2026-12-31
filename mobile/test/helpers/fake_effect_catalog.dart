import 'dart:async';

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';

/// An effect catalog that reads and downloads nothing for real. Without
/// arguments it is empty, as in a build that trusts no key.
class FakeEffectCatalog extends Fake implements EffectCatalogRepository {
  FakeEffectCatalog({
    this.stored,
    this.published,
    Map<String, String> tables = const {},
  }) : tables = {...tables};

  /// The catalog on the device.
  EffectCatalog? stored;

  /// The catalog a refresh brings.
  EffectCatalog? published;

  /// The path each color table ends up at, by hash. Any other one does not
  /// download.
  final Map<String, String> tables;

  /// The hashes asked for, in order.
  final requestedTables = <String>[];

  final _kept = <String>{};
  final _newCatalogs = StreamController<EffectCatalog>.broadcast();

  @override
  Stream<EffectCatalog> get newCatalogs => _newCatalogs.stream;

  @override
  Set<String> get blockedLooks => stored?.blockedLooks ?? const {};

  @override
  Future<EffectCatalog?> storedCatalog() async => stored;

  @override
  Stream<EffectCatalog> watchCatalog() =>
      Stream.fromIterable([?stored, ?published]);

  @override
  Future<EffectCatalog?> currentCatalog({
    Duration patience = const Duration(seconds: 3),
  }) async {
    if (published case final catalog?) _newCatalogs.add(stored = catalog);
    return stored;
  }

  @override
  Future<String?> storedTable(String tableHash) async =>
      _kept.contains(tableHash) ? tables[tableHash] : null;

  @override
  Future<String> keepTable(String tableHash) async {
    requestedTables.add(tableHash);
    final path = tables[tableHash];
    if (path == null) throw const EffectCatalogDownloadException('offline');
    _kept.add(tableHash);
    return path;
  }
}

/// Provides the editor with an empty effect catalog.
BlocProvider<EffectCatalogCubit> emptyEffectCatalogProvider() => BlocProvider(
  create: (_) => EffectCatalogCubit(repository: FakeEffectCatalog()),
);

/// A look of the catalog, called Sunset unless [names] says otherwise.
CatalogLook catalogLook({
  String id = 'divine.remoteLook.sunset',
  int version = 1,
  CatalogEntryState state = CatalogEntryState.listed,
  Map<String, String> names = const {'en': 'Sunset', 'de': 'Sonnenuntergang'},
  String? tableHash,
}) => CatalogLook(
  id: id,
  version: version,
  state: state,
  names: names,
  tableHash: tableHash ?? 'a' * 64,
);

/// A mix of the catalog, called New Year unless [names] says otherwise, of
/// [effects] by their name in the catalog and how strong each is.
CatalogMix catalogMix({
  String id = 'divine.mix.newYear',
  CatalogEntryState state = CatalogEntryState.listed,
  Map<String, String> names = const {'en': 'New Year', 'de': 'Neujahr'},
  List<(String, double)> effects = const [
    ('glow', 0.6),
    ('divine.fireworks', 0.8),
  ],
}) => CatalogMix(
  id: id,
  state: state,
  names: names,
  effects: [
    for (final (name, strength) in effects)
      CatalogMixEffect(name: name, strength: strength),
  ],
);
