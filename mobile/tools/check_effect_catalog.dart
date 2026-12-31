// ABOUTME: Checks an effect catalog before it is signed and published: every
// ABOUTME: entry has to be readable, and no mix may flash or miss an effect.
//
// Run from mobile/:
//
//   dart run tools/check_effect_catalog.dart <content.json>
//
// <content.json> is the JSON that becomes the content of the catalog's event;
// docs/plans/2026-12-26-remote-video-effects.md describes it. The effects a mix
// can name are in catalog_effects.json next to this file, which
// test/tools/check_effect_catalog_test.dart keeps equal to the ones in the app.
//
// Exits with 1 and one line for each problem when the catalog must not go out.
// A warning does not hold it back.

import 'dart:convert';
import 'dart:io';

import 'package:effect_catalog_repository/effect_catalog_check.dart';

void main(List<String> arguments) {
  if (arguments.length != 1) {
    stderr.writeln('Usage: dart run tools/check_effect_catalog.dart <file>');
    exitCode = 64;
    return;
  }
  final catalog = File(arguments.single);
  final problems = checkEffectCatalogFile(
    catalog,
    appEffects: File.fromUri(Platform.script.resolve('catalog_effects.json')),
  );
  problems.forEach(stdout.writeln);
  for (final warning in effectCatalogWarnings(catalog.readAsStringSync())) {
    stdout.writeln('Warning: $warning');
  }
  if (problems.isNotEmpty) {
    exitCode = 1;
  } else {
    stdout.writeln('The catalog can be published.');
  }
}

/// What keeps the [catalog] from being published, one line for each problem.
/// [appEffects] lists the effects of the app.
List<String> checkEffectCatalogFile(File catalog, {required File appEffects}) =>
    effectCatalogProblems(
      catalog.readAsStringSync(),
      appEffects: AppEffects.fromJson(
        jsonDecode(appEffects.readAsStringSync()) as Map<String, dynamic>,
      ),
    );
