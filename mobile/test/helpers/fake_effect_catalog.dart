import 'dart:async';
import 'dart:typed_data';

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/remote_shader.dart';
import 'package:openvine/services/video_editor/shader_effect_check.dart';

/// An effect catalog that reads and downloads nothing for real. Without
/// arguments it is empty, as in a build that trusts no key.
class FakeEffectCatalog extends Fake implements EffectCatalogRepository {
  FakeEffectCatalog({
    this.stored,
    this.published,
    Map<String, String> tables = const {},
    Map<String, String> files = const {},
  }) : tables = {...tables},
       files = {...files};

  /// The catalog on the device.
  EffectCatalog? stored;

  /// The catalog a refresh brings.
  EffectCatalog? published;

  /// The path each color table ends up at, by hash. Any other one does not
  /// download.
  final Map<String, String> tables;

  /// The path each shader text ends up at, by hash. Any other one does not
  /// download.
  final Map<String, String> files;

  /// The hashes of the color tables asked for, in order.
  final requestedTables = <String>[];

  /// The shader texts asked for, in order.
  final requestedFiles = <(CatalogFile, String)>[];

  final _kept = <String>{};
  final _newCatalogs = StreamController<EffectCatalog>.broadcast();

  @override
  Stream<EffectCatalog> get newCatalogs => _newCatalogs.stream;

  @override
  EffectCatalog? get newestCatalog => stored;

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

  @override
  Future<String?> storedFile(CatalogFile file, String hash) async =>
      _kept.contains(hash) ? files[hash] : null;

  @override
  Future<String> keepFile(CatalogFile file, String hash) async {
    requestedFiles.add((file, hash));
    final path = files[hash];
    if (path == null) throw const EffectCatalogDownloadException('offline');
    _kept.add(hash);
    return path;
  }
}

/// A device that draws every shader effect but the [unusable] ones.
class FakeShaderCheck extends Fake implements ShaderEffectCheck {
  FakeShaderCheck({
    this.unusable = const {},
    this.tile,
    this.error,
    this.onTry,
  });

  final Set<RemoteShader> unusable;

  /// Why no effect can be tried out now, or `null` when they can.
  Exception? error;

  /// What happens while an effect is tried out.
  final Future<void> Function()? onTry;

  /// What every tile looks like, or `null` while none can be drawn.
  Uint8List? tile;

  /// The effects tried out, in order.
  final checked = <RemoteShader>[];

  /// The effects a tile was drawn for, with the paths of its text and of the
  /// picture under it, in order.
  final drawn = <(RemoteShader, String, String)>[];

  @override
  Future<bool> passes(RemoteShader shader, {required String path}) async {
    checked.add(shader);
    await onTry?.call();
    if (error case final error?) throw error;
    return !unusable.contains(shader);
  }

  @override
  Future<Uint8List?> drawTile(
    RemoteShader shader, {
    required String path,
    required String picturePath,
  }) async {
    drawn.add((shader, path, picturePath));
    return tile;
  }
}

/// Provides the editor with an empty effect catalog.
BlocProvider<EffectCatalogCubit> emptyEffectCatalogProvider() => BlocProvider(
  create: (_) => EffectCatalogCubit(
    repository: FakeEffectCatalog(),
    shaderCheck: FakeShaderCheck(),
  ),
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

/// The id [catalogShader] has unless told otherwise.
const honeycombId = 'divine.remoteShader.honeycomb';

/// What the catalog says about a shader effect with a size and a tint, among
/// the art effects unless [category] says otherwise.
ShaderSpec shaderSpec({
  int version = 1,
  String category = 'art',
  bool flashes = false,
  String? glslHash,
  List<ShaderSetting> settings = const [
    ShaderSetting(
      type: ShaderSettingType.slider,
      key: 'size',
      label: 'size',
      group: 'look',
      defaultValue: 0.5,
    ),
    ShaderSetting(
      type: ShaderSettingType.color,
      key: 'tint',
      label: 'color',
      group: 'look',
      defaultValue: 0xffff0000,
    ),
  ],
}) => ShaderSpec(
  version: version,
  category: category,
  flashes: flashes,
  glslHash: glslHash ?? 'c' * 64,
  metalHash: 'd' * 64,
  settings: settings,
);

/// A shader effect of the catalog, called Honeycomb.
CatalogShader catalogShader({
  String id = honeycombId,
  CatalogEntryState state = CatalogEntryState.listed,
  ShaderSpec? spec,
}) => CatalogShader(
  id: id,
  state: state,
  names: const {'en': 'Honeycomb', 'de': 'Bienenwabe'},
  spec: spec ?? shaderSpec(),
);

/// An effect on the timeline that shows [spec].
EditorVideoEffect shaderEffect({
  String id = 'honeycomb-1',
  String shaderId = honeycombId,
  ShaderSpec? spec,
  double intensity = 1,
  EffectSettingValues settings = const {},
}) => EditorVideoEffect.of(
  id: id,
  type: EditorEffectType.shader(
    shaderId,
    RemoteShader.of(spec ?? shaderSpec())!,
  ),
  intensity: intensity,
  settings: settings,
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
