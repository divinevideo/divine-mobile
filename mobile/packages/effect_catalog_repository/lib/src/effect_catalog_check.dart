import 'dart:convert';

import 'package:effect_catalog_repository/src/catalog_entry.dart';
import 'package:effect_catalog_repository/src/catalog_look.dart';
import 'package:effect_catalog_repository/src/catalog_mix.dart';
import 'package:effect_catalog_repository/src/catalog_shader.dart';
import 'package:effect_catalog_repository/src/effect_catalog.dart';
import 'package:effect_catalog_repository/src/effect_catalog_exceptions.dart';

/// The effects of the app a mix can have, as `mobile/tools/catalog_effects.json`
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
  final ids = <String>{};
  return [
    for (final (index, entry) in (json['effects'] as List<dynamic>).indexed)
      for (final problem in _entryProblemsOf(entry, ids))
        '${_labelOf(entry, index)}: $problem',
    for (final platform in json['shadersOffOn'] as List<dynamic>? ?? const [])
      if (!EffectCatalog.shaderPlatforms.contains(platform))
        'shadersOffOn: the app runs on no platform $platform.',
    for (final mix in catalog.listedMixes)
      for (final problem in _problemsOf(mix, catalog, appEffects))
        '${mix.id}: $problem',
  ];
}

/// What to look at in the catalog [content] although it can go out, one line
/// for each:
///
/// * a listed mix with a blocked look: the app hides it, and an urgent block
///   must not wait until someone has edited the mixes;
/// * a block of an id that no look, mix or shader effect can have, which is
///   likely mistyped;
/// * an effect of a listed mix at strength 0, which only an intro or an outro
///   still draws;
/// * a shader effect with the text of a blocked one, which the app does not
///   draw either.
///
/// Empty for what is no catalog, which [effectCatalogProblems] reports.
List<String> effectCatalogWarnings(String content) {
  final catalog = _catalogOf(content);
  if (catalog == null) return const [];
  final blocked = catalog.blockedLooks;
  return [
    for (final id in catalog.otherBlockedIds)
      if (!id.startsWith(CatalogLook.idPrefix) &&
          !id.startsWith(CatalogMix.idPrefix) &&
          !id.startsWith(CatalogShader.idPrefix))
        '$id: no entry the app reads has such an id, so this blocks none.',
    for (final mix in catalog.listedMixes) ...[
      for (final name in {for (final effect in mix.effects) effect.name})
        if (blocked.contains(name))
          '${mix.id}: $name is blocked, so the app hides the mix.',
      for (final effect in mix.effects)
        if (effect.strength == 0)
          '${mix.id}: ${effect.name} has strength 0, so it may draw nothing.',
    ],
    for (final CatalogShader(:id, :state, :spec) in catalog.shaders)
      if (state != CatalogEntryState.blocked &&
          (catalog.isTextBlocked(spec.glslHash) ||
              catalog.isTextBlocked(spec.metalHash)))
        '$id: it has the text of a blocked effect, so nothing draws it.',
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

/// What is wrong with [entry] on its own, or with its id next to the [ids] of
/// the entries before it, which it joins.
List<String> _entryProblemsOf(Object? entry, Set<String> ids) {
  final read = catalogEntryFrom(entry);
  final id = read?.id ?? blockedIdFrom(entry);
  if (id == null) return const ['the app cannot read it.'];
  final json = entry! as Map<dynamic, dynamic>;
  final state = json['state'];
  final names = read == null ? null : json['name'] as Map<dynamic, dynamic>;
  return [
    if (!ids.add(id)) 'it is in the catalog twice.',
    if (!CatalogEntryState.values.asNameMap().containsKey(state))
      'the app does not know the state $state.',
    for (final MapEntry(key: language, value: name)
        in (names ?? const <dynamic, dynamic>{}).entries) ...[
      if (name is! String || name.trim().isEmpty)
        'its name is empty ($language).',
      if (!_languagePattern.hasMatch(language as String))
        'the app looks for no name in $language.',
    ],
  ];
}

/// A language as the app looks a name up: without a region, so never `pt-BR`.
final _languagePattern = RegExp(r'^[a-z]{2,3}$');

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
        'the app has no effect $name for a mix.',
    for (final name in unique.intersection(appEffects.flashing))
      '$name flashes.',
    if (unique.length != names.length) 'it names an effect twice.',
    if (earlierFrames.length > 1)
      'only one of ${earlierFrames.join(', ')} can play at a time.',
  ];
}
