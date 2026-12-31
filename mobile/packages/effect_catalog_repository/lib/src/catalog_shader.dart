import 'package:effect_catalog_repository/src/catalog_entry.dart';
import 'package:effect_catalog_repository/src/shader_spec.dart';

/// A shader effect of the catalog: a shader text per platform that draws over
/// the current frame.
class CatalogShader extends CatalogEntry {
  /// Creates a shader effect, whose [id] starts with [idPrefix].
  const CatalogShader({
    required super.id,
    required super.state,
    required super.names,
    required this.spec,
  });

  /// What every [id] starts with, so the app can tell a shader effect without
  /// the catalog.
  static const idPrefix = 'divine.remoteShader.';

  /// The version the catalog offers.
  final ShaderSpec spec;

  @override
  List<Object?> get props => [...super.props, spec];
}
