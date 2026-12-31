import 'package:effect_catalog_repository/src/catalog_entry.dart';
import 'package:equatable/equatable.dart';

/// A mix of the catalog: several effects that go on a video in one tap.
///
/// A draft stores the effects, not the mix, so for a mix only
/// [CatalogEntryState.listed] matters: in any other state it is not offered.
class CatalogMix extends CatalogEntry {
  /// Creates a mix, whose [id] starts with [idPrefix].
  const CatalogMix({
    required super.id,
    required super.state,
    required super.names,
    required this.effects,
  });

  /// What every [id] starts with.
  static const idPrefix = 'divine.mix.';

  /// Its effects, in the order they are combined; never empty.
  final List<CatalogMixEffect> effects;

  @override
  List<Object?> get props => [...super.props, effects];
}

/// One effect of a [CatalogMix].
class CatalogMixEffect extends Equatable {
  /// Creates the effect [name] at [strength].
  const CatalogMixEffect({required this.name, required this.strength});

  /// The name of an effect of the app, or the id of a look of the same
  /// catalog. This build may not know it.
  final String name;

  /// How strong it is, from 0 to 1.
  final double strength;

  @override
  List<Object?> get props => [name, strength];
}
