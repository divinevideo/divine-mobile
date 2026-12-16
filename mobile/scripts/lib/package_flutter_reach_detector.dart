// ABOUTME: Classifies how each package under mobile/packages reaches the
// ABOUTME: Flutter SDK, from the resolved graph. Powers the #3338 guard.

import 'dart:convert';
import 'dart:io';

/// How a package reaches the Flutter SDK, strongest first.
enum FlutterReach {
  /// The package declares the Flutter SDK itself.
  sdk,

  /// A direct dependency from outside the workspace pulls in Flutter, usually
  /// a Flutter plugin such as `shared_preferences` or `path_provider`.
  plugin,

  /// The package reaches Flutter only through other workspace packages.
  via,
}

/// A package whose runtime dependencies reach the Flutter SDK.
class FlutterReachEntry {
  /// Creates an entry for [name], reached through [carriers].
  const FlutterReachEntry({
    required this.name,
    required this.reach,
    required this.carriers,
  });

  /// The package name. [detectFlutterReach] uses the package's directory
  /// under `packages/`, which is where the guard looks for its pubspec.
  final String name;

  /// The strongest way the package reaches Flutter.
  final FlutterReach reach;

  /// The package's direct runtime dependencies that reach Flutter, sorted.
  final List<String> carriers;

  /// The baseline key, `name:kind`.
  String get key => '$name:${reach.name}';
}

/// Thrown when the resolved graph is missing, unreadable, or out of step with
/// the pubspecs, so the guard fails closed instead of reading a stale graph.
class FlutterGraphException implements Exception {
  /// Creates an exception explaining what to fix.
  const FlutterGraphException(this.message);

  /// What went wrong and how to fix it.
  final String message;

  @override
  String toString() => 'FlutterGraphException: $message';
}

/// SDK packages whose runtime declaration is a declaration of Flutter itself.
const _flutterSdkPackages = {'flutter', 'flutter_web_plugins'};

const _refreshGraph = 'Run `flutter pub get` in mobile/ to refresh it.';

/// Classifies each of [workspacePackages] that reaches the Flutter SDK
/// through [runtimeDependencies], sorted by name.
///
/// A package declaring Flutter is [FlutterReach.sdk]; otherwise one with a
/// Flutter-bound dependency outside [workspacePackages] is
/// [FlutterReach.plugin]; otherwise it is [FlutterReach.via].
List<FlutterReachEntry> classifyFlutterReach({
  required Map<String, List<String>> runtimeDependencies,
  required Set<String> workspacePackages,
}) {
  final dependents = <String, List<String>>{};
  runtimeDependencies.forEach((package, dependencies) {
    for (final dependency in dependencies) {
      (dependents[dependency] ??= []).add(package);
    }
  });

  final reachesFlutter = {'flutter'};
  final pending = ['flutter'];
  while (pending.isNotEmpty) {
    for (final dependent
        in dependents[pending.removeLast()] ?? const <String>[]) {
      if (reachesFlutter.add(dependent)) pending.add(dependent);
    }
  }

  FlutterReach reachThrough(String carrier) =>
      _flutterSdkPackages.contains(carrier)
      ? FlutterReach.sdk
      : workspacePackages.contains(carrier)
      ? FlutterReach.via
      : FlutterReach.plugin;

  return [
    for (final package in workspacePackages)
      if ([
            ...?runtimeDependencies[package]?.where(reachesFlutter.contains),
          ]..sort()
          case final carriers when carriers.isNotEmpty)
        FlutterReachEntry(
          name: package,
          reach: carriers
              .map(reachThrough)
              .reduce((a, b) => a.index <= b.index ? a : b),
          carriers: carriers,
        ),
  ]..sort((a, b) => a.name.compareTo(b.name));
}

/// The keys of [pubspec]'s top-level `dependencies:` block.
///
/// A line reader rather than a YAML parser, so the guard needs no package
/// resolution. [detectFlutterReach] checks the result against pub's own
/// graph, so a form it misreads fails loudly instead of passing.
Set<String> declaredRuntimeDependencies(String pubspec) {
  final keyLine = RegExp(r'^(\s+)([A-Za-z_]\w*)\s*:');
  final names = <String>{};
  var inDependencies = false;
  String? keyIndent;
  for (final line in const LineSplitter().convert(pubspec)) {
    if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
    if (!line.startsWith(RegExp(r'\s'))) {
      inDependencies = RegExp(r'^dependencies:\s*(#.*)?$').hasMatch(line);
      keyIndent = null;
      continue;
    }
    final match = inDependencies ? keyLine.firstMatch(line) : null;
    if (match == null) continue;
    keyIndent ??= match[1];
    if (match[1] == keyIndent) names.add(match[2]!);
  }
  return names;
}

/// Classifies every package under `mobile/packages/` from
/// `.dart_tool/package_graph.json`, keyed by package directory.
///
/// Throws a [FlutterGraphException] when the graph is missing or unreadable,
/// lacks a package, or resolved a package with dependencies its pubspec no
/// longer declares.
List<FlutterReachEntry> detectFlutterReach(Directory mobile) {
  final graphFile = File('${mobile.path}/.dart_tool/package_graph.json');
  final graph = _readGraph(graphFile);

  final directoryOf = <String, String>{};
  for (final pubspec in _packagePubspecs(mobile)) {
    final directory = _basename(pubspec.parent);
    final text = pubspec.readAsStringSync();
    final name =
        RegExp(r'^name:\s*(\w+)', multiLine: true).firstMatch(text)?[1] ??
        directory;
    final resolved = graph.dependencies[name];
    if (resolved == null) {
      throw FlutterGraphException(
        '$name (packages/$directory/pubspec.yaml) is not in ${graphFile.path}. '
        '$_refreshGraph If it stays missing, list packages/$directory under '
        '`workspace:` in mobile/pubspec.yaml.',
      );
    }
    final declared = declaredRuntimeDependencies(text);
    if (declared.length != resolved.length || !declared.containsAll(resolved)) {
      throw FlutterGraphException(
        'packages/$directory/pubspec.yaml declares [${_sorted(declared)}] but '
        '${graphFile.path} resolved $name with [${_sorted(resolved)}]. '
        '$_refreshGraph If they still differ, the pubspec uses a form '
        'scripts/lib/package_flutter_reach_detector.dart does not read.',
      );
    }
    directoryOf[name] = directory;
  }

  final entries = classifyFlutterReach(
    runtimeDependencies: graph.dependencies,
    workspacePackages: {...graph.roots, ...directoryOf.keys},
  );
  return [
    for (final entry in entries)
      if (directoryOf[entry.name] case final directory?)
        FlutterReachEntry(
          name: directory,
          reach: entry.reach,
          carriers: entry.carriers,
        ),
  ]..sort((a, b) => a.name.compareTo(b.name));
}

String _sorted(Iterable<String> names) => (names.toList()..sort()).join(', ');

List<File> _packagePubspecs(Directory mobile) {
  final packages = Directory('${mobile.path}/packages');
  if (!packages.existsSync()) return const [];
  return packages
      .listSync()
      .whereType<Directory>()
      .map((directory) => File('${directory.path}/pubspec.yaml'))
      .where((pubspec) => pubspec.existsSync())
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
}

String _basename(Directory directory) =>
    directory.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty);

({Map<String, List<String>> dependencies, Set<String> roots}) _readGraph(
  File graphFile,
) {
  if (!graphFile.existsSync()) {
    throw FlutterGraphException(
      '${graphFile.path} is missing, and this guard reads the resolved '
      'dependency graph. $_refreshGraph',
    );
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(graphFile.readAsStringSync());
  } on FormatException catch (error) {
    throw FlutterGraphException(
      '${graphFile.path} is not valid JSON (${error.message}). $_refreshGraph',
    );
  }
  if (decoded case {'packages': final List<Object?> packages}) {
    final dependencies = <String, List<String>>{};
    for (final package in packages) {
      if (package case {
        'name': final String name,
        'dependencies': final List<Object?> runtime,
      }) {
        dependencies[name] = runtime.whereType<String>().toList();
      }
    }
    final roots = switch (decoded['roots']) {
      final List<Object?> roots => roots.whereType<String>().toSet(),
      _ => <String>{},
    };
    return (dependencies: dependencies, roots: roots);
  }
  throw FlutterGraphException(
    '${graphFile.path} has no "packages" list. $_refreshGraph',
  );
}

/// Prints `name:kind` for each Flutter-bound package under `<mobile>/packages`
/// (default: the current directory). `--detail` adds the carriers.
///
/// Exits 2 when the graph cannot be trusted, and 64 on an unknown option.
void main(List<String> arguments) {
  final options = arguments.where((argument) => argument.startsWith('--'));
  final unknown = options.where((option) => option != '--detail');
  if (unknown.isNotEmpty) {
    stderr.writeln(
      'Unknown option ${unknown.first}. Usage: dart '
      'scripts/lib/package_flutter_reach_detector.dart [mobile_dir] [--detail]',
    );
    exitCode = 64;
    return;
  }
  final positional = arguments.where((argument) => !argument.startsWith('--'));
  final mobile = Directory(positional.isEmpty ? '.' : positional.first);
  try {
    for (final entry in detectFlutterReach(mobile)) {
      stdout.writeln(
        options.isEmpty
            ? entry.key
            : '${entry.key}\t${entry.carriers.join(', ')}',
      );
    }
  } on FlutterGraphException catch (error) {
    stderr.writeln('package_flutter_reach_detector: ${error.message}');
    exitCode = 2;
  }
}
