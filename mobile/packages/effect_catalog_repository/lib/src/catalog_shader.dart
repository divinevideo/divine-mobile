import 'package:effect_catalog_repository/src/catalog_look.dart';
import 'package:effect_catalog_repository/src/shader_spec.dart';
import 'package:equatable/equatable.dart';

/// A shader effect of the catalog: a shader text per platform that draws over
/// the current frame.
class CatalogShader extends Equatable {
  /// Creates a shader effect.
  const CatalogShader({
    required this.id,
    required this.state,
    required this.names,
    required this.spec,
  });

  /// Its id, which starts with [idPrefix] and never changes.
  final String id;

  /// What every [id] starts with, so the app can tell a shader effect without
  /// the catalog.
  static const idPrefix = 'divine.remoteShader.';

  /// Whether the picker offers it, only drafts keep it, or nothing draws it.
  final CatalogLookState state;

  /// Its name by language code, always with an English one.
  final Map<String, String> names;

  /// The version the catalog offers.
  final ShaderSpec spec;

  /// Its name in [languageCode], or in English.
  String nameIn(String languageCode) =>
      names[languageCode] ?? names[CatalogLook.englishCode]!;

  @override
  List<Object?> get props => [id, state, names, spec];
}
