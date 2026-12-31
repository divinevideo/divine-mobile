import 'dart:convert';

import 'package:effect_catalog_repository/src/catalog_entry.dart';
import 'package:effect_catalog_repository/src/catalog_mix.dart';
import 'package:effect_catalog_repository/src/effect_catalog.dart';
import 'package:effect_catalog_repository/src/effect_catalog_exceptions.dart';

/// The effects of the app a mix can name, as `mobile/tools/catalog_effects.json`
/// lists them.
class AppEffects {
  /// Creates the list of [names], of which some are [flashing] and some
  /// [readEarlierFrames].
  const AppEffects({
    required this.names,
    this.flashing = const {},
    this.readEarlierFrames = const {},
  });

  /// Reads the list from the [json] of the file.
  factory AppEffects.fromJson(Map<String, dynamic> json) {
    Set<String> read(String key) => {
      for (final name in json[key] as List<dynamic>) name as String,
    };
    return AppEffects(
      names: read('names'),
      flashing: read('flashing'),
      readEarlierFrames: read('readEarlierFrames'),
    );
  }

  /// The names of all of them.
  final Set<String> names;

  /// The names of the ones that flash.
  final Set<String> flashing;

  /// The names of the ones that read earlier frames. Only one of them can
  /// play at a time.
  final Set<String> readEarlierFrames;
}

/// Why the catalog [content], the content of its event, must not be published:
/// one line for each problem, and none when it can go out.
///
/// The app leaves out what it cannot read or draw without a word, so a mistake
/// shows only here.
List<String> effectCatalogProblems(
  String content, {
  required AppEffects appEffects,
}) {
  final catalog = _catalogOf(content);
  if (catalog == null) return const ['This is no catalog.'];
  final json = jsonDecode(content) as Map<String, dynamic>;
  return [
    for (final (index, entry) in (json['effects'] as List<dynamic>).indexed)
      if (catalogEntryFrom(entry) == null && blockedIdFrom(entry) == null)
        '${_labelOf(entry, index)}: the app cannot read it.',
    for (final mix in catalog.listedMixes)
      for (final problem in _problemsOf(mix, catalog, appEffects))
        '${mix.id}: $problem',
  ];
}

/// What to look at in the catalog [content] although it can go out: one line
/// for each listed mix with a blocked look. The app hides such a mix, and an
/// urgent block must not wait until someone has edited the mixes.
///
/// Empty for what is no catalog, which [effectCatalogProblems] reports.
List<String> effectCatalogWarnings(String content) {
  final catalog = _catalogOf(content);
  if (catalog == null) return const [];
  final blocked = catalog.blockedLooks;
  return [
    for (final mix in catalog.listedMixes)
      for (final name in {for (final effect in mix.effects) effect.name})
        if (blocked.contains(name))
          '${mix.id}: $name is blocked, so the app hides the mix.',
  ];
}

EffectCatalog? _catalogOf(String content) {
  try {
    return EffectCatalog.fromContent(content);
  } on EffectCatalogRejectedException {
    return null;
  }
}

String _labelOf(Object? entry, int index) => switch (entry) {
  {'id': final String id} => id,
  _ => 'Entry ${index + 1}',
};

List<String> _problemsOf(
  CatalogMix mix,
  EffectCatalog catalog,
  AppEffects appEffects,
) {
  final names = [for (final effect in mix.effects) effect.name];
  final unique = names.toSet();
  final earlierFrames = unique.intersection(appEffects.readEarlierFrames);
  return [
    for (final name in unique)
      if (catalog.lookById(name) case final look?) ...[
        if (look.state == CatalogEntryState.retired)
          '$name is retired, so the app hides the mix.',
      ] else if (!appEffects.names.contains(name) &&
          !catalog.otherBlockedIds.contains(name))
        'the app has no effect $name.',
    for (final name in unique.intersection(appEffects.flashing))
      '$name flashes.',
    if (unique.length != names.length) 'it names an effect twice.',
    if (earlierFrames.length > 1)
      'only one of ${earlierFrames.join(', ')} can play at a time.',
  ];
}
