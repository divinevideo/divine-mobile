// ABOUTME: Finds repositories that depend on another repository (#12167).
// ABOUTME: Powers check_repository_dependencies.sh; run with --detail for sites.

import 'dart:io';

import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:yaml/yaml.dart';

/// One repository's dependency on another.
class RepositoryDependency implements Comparable<RepositoryDependency> {
  const RepositoryDependency({
    required this.owner,
    required this.target,
    required this.site,
  });

  /// The package name, or the file under `lib/` that declares the repository.
  final String owner;

  /// The package or type it depends on.
  final String target;

  /// The first place that shows the dependency, for `--detail`.
  final String site;

  String get key => '$owner:$target';

  @override
  int compareTo(RepositoryDependency other) => key.compareTo(other.key);
}

final _repositoryPackage = RegExp(r'_repository$');
final _repositoryType = RegExp(r'Repository(Impl)?$');
final _typeName = RegExp('^[A-Z]');
final _repositoryClass = RegExp(r'\bclass\s+\w*Repository(Impl)?\b');

/// Every dependency between repositories in the packages and the app of
/// [mobileDirectory], each owner and target pair once, sorted by key.
///
/// A package named `*_repository` depends on another when its pubspec lists it
/// under `dependencies` or its `lib/` imports it. Imports count on their own
/// because an undeclared one still resolves in the pub workspace.
///
/// In the app, a class named `*Repository` depends on another when its body or
/// its primary constructor names the other's type or builds one. Importing a repository library for a
/// value type, a constant or a function signature is allowed.
///
/// Throws a [FormatException] for a pubspec that cannot be read.
List<RepositoryDependency> findRepositoryDependencies(
  Directory mobileDirectory,
) {
  final packages = _readPackages(Directory('${mobileDirectory.path}/packages'));
  final appSources = _readSources(mobileDirectory, 'lib');
  return [
    ..._packageDependencies(packages),
    ..._appDependencies(packages, appSources),
  ]..sort();
}

typedef _Source = ({String path, String text});
typedef _Package = ({String name, YamlMap pubspec, List<_Source> sources});

List<_Package> _readPackages(Directory packagesDirectory) => [
  for (final directory
      in packagesDirectory.listSync().whereType<Directory>().toList()
        ..sort((a, b) => a.path.compareTo(b.path)))
    if (File('${directory.path}/pubspec.yaml') case final pubspec
        when pubspec.existsSync())
      _readPackage(directory, pubspec),
];

_Package _readPackage(Directory directory, File pubspec) {
  Object? document;
  try {
    document = loadYaml(pubspec.readAsStringSync());
  } on YamlException catch (error) {
    throw FormatException('${pubspec.path}: ${error.message}');
  }
  if (document is! YamlMap || document['name'] is! String) {
    throw FormatException('${pubspec.path}: missing a "name:" value');
  }
  return (
    name: document['name'] as String,
    pubspec: document,
    sources: _readSources(directory, 'lib'),
  );
}

/// The hand-written Dart files under [root]'s [folder], paths relative to it.
List<_Source> _readSources(Directory root, String folder) {
  final directory = Directory('${root.path}/$folder');
  if (!directory.existsSync()) return const [];
  final files =
      directory
          .listSync(recursive: true)
          .whereType<File>()
          .where(
            (file) =>
                file.path.endsWith('.dart') && !file.path.endsWith('.g.dart'),
          )
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return [
    for (final file in files)
      (
        path: file.path.substring(root.path.length + 1).replaceAll(r'\', '/'),
        text: file.readAsStringSync(),
      ),
  ];
}

CompilationUnit _parse(String text) => parseString(
  content: text,
  featureSet: FeatureSet.latestLanguageVersion(),
  throwIfDiagnostics: false,
).unit;

Iterable<RepositoryDependency> _packageDependencies(
  List<_Package> packages,
) sync* {
  for (final package in packages) {
    if (!_repositoryPackage.hasMatch(package.name)) continue;
    final sites = <String, String>{};
    if (package.pubspec['dependencies'] case final YamlMap dependencies) {
      for (final name in dependencies.keys.cast<String>()) {
        sites[name] = 'packages/${package.name}/pubspec.yaml';
      }
    }
    for (final source in package.sources) {
      if (!source.text.contains('_repository/')) continue;
      final unit = _parse(source.text);
      for (final directive in unit.directives.whereType<NamespaceDirective>()) {
        for (final literal in [
          directive.uri,
          for (final configuration in directive.configurations)
            configuration.uri,
        ]) {
          final uri = Uri.tryParse(literal.stringValue ?? '');
          if (uri == null || !uri.isScheme('package')) continue;
          final line = unit.lineInfo.getLocation(literal.offset).lineNumber;
          sites.putIfAbsent(
            uri.pathSegments.first,
            () => 'packages/${package.name}/${source.path}:$line',
          );
        }
      }
    }
    for (final MapEntry(key: target, value: site) in sites.entries) {
      if (target == package.name || !_repositoryPackage.hasMatch(target)) {
        continue;
      }
      yield RepositoryDependency(
        owner: package.name,
        target: target,
        site: site,
      );
    }
  }
}

typedef _RepositoryClass = ({
  String path,
  CompilationUnit unit,
  ClassDeclaration declaration,
  Set<String> supertypes,
});

Iterable<_RepositoryClass> _repositoryClasses(List<_Source> sources) sync* {
  for (final source in sources) {
    if (!_repositoryClass.hasMatch(source.text)) continue;
    final unit = _parse(source.text);
    for (final declaration in unit.declarations.whereType<ClassDeclaration>()) {
      if (!_repositoryType.hasMatch(declaration.namePart.typeName.lexeme)) {
        continue;
      }
      yield (
        path: source.path,
        unit: unit,
        declaration: declaration,
        supertypes: {
          ?declaration.extendsClause?.superclass.name.lexeme,
          ...?declaration.withClause?.mixinTypes.map((t) => t.name.lexeme),
          ...?declaration.implementsClause?.interfaces.map(
            (type) => type.name.lexeme,
          ),
        },
      );
    }
  }
}

bool _declares(String text, String type) =>
    RegExp('\\b(class|mixin)\\s+$type\\b').hasMatch(text);

Iterable<RepositoryDependency> _appDependencies(
  List<_Package> packages,
  List<_Source> appSources,
) sync* {
  final supertypes = <String, Set<String>>{};
  // Interfaces a repository declares for itself, such as ProfileReader beside
  // ProfileRepository. One declared elsewhere is a port, which is the fix.
  final ownInterfaces = <String>{};
  for (final package in packages) {
    for (final repository in _repositoryClasses(package.sources)) {
      supertypes[repository.declaration.namePart.typeName.lexeme] =
          repository.supertypes;
      if (!_repositoryPackage.hasMatch(package.name)) continue;
      ownInterfaces.addAll(
        repository.supertypes.where(
          (type) =>
              package.sources.any((source) => _declares(source.text, type)),
        ),
      );
    }
  }
  final appRepositories = _repositoryClasses(appSources).toList();
  final textByPath = {
    for (final source in appSources) source.path: source.text,
  };
  for (final repository in appRepositories) {
    supertypes[repository.declaration.namePart.typeName.lexeme] =
        repository.supertypes;
    ownInterfaces.addAll(
      repository.supertypes.where(
        (type) => _declares(textByPath[repository.path]!, type),
      ),
    );
  }

  final seen = <String>{};
  for (final repository in appRepositories) {
    final self = repository.declaration.namePart.typeName.lexeme;
    final visitor = _TypeUseVisitor();
    // The name part holds the parameters of a primary constructor.
    repository.declaration.namePart.accept(visitor);
    repository.declaration.body.accept(visitor);
    for (final MapEntry(key: target, value: offset) in visitor.uses.entries) {
      if (target == self ||
          !(_repositoryType.hasMatch(target) ||
              ownInterfaces.contains(target))) {
        continue;
      }
      // Its own implementation, or a decorator or a composite of the interface
      // it implements itself.
      final shared = {target, ...?supertypes[target]}
          .intersection({self, ...repository.supertypes})
          .where(_repositoryType.hasMatch);
      if (shared.isNotEmpty) continue;
      final line = repository.unit.lineInfo.getLocation(offset).lineNumber;
      final dependency = RepositoryDependency(
        owner: repository.path,
        target: target,
        site: '${repository.path}:$line',
      );
      if (seen.add(dependency.key)) yield dependency;
    }
  }
}

/// Collects each type a class body names and each class it builds.
class _TypeUseVisitor extends RecursiveAstVisitor<void> {
  final uses = <String, int>{};

  @override
  void visitNamedType(NamedType node) {
    uses.putIfAbsent(node.name.lexeme, () => node.offset);
    super.visitNamedType(node);
  }

  // Unresolved source parses `LikesRepository()` and `likes.LikesRepository()`
  // as method calls; only the capital tells them from `openRepository()`.
  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    if (_typeName.hasMatch(name)) uses.putIfAbsent(name, () => node.offset);
    super.visitMethodInvocation(node);
  }
}

void main(List<String> arguments) {
  final detail = arguments.contains('--detail');
  final paths = arguments.where((argument) => argument != '--detail');
  final mobileDirectory = Directory(paths.isEmpty ? '.' : paths.single);
  if (!Directory('${mobileDirectory.path}/lib').existsSync() ||
      !Directory('${mobileDirectory.path}/packages').existsSync()) {
    stderr.writeln(
      'FAIL [repository_dependencies]: no lib/ and packages/ under '
      '${mobileDirectory.path}',
    );
    exitCode = 2;
    return;
  }
  try {
    for (final dependency in findRepositoryDependencies(mobileDirectory)) {
      stdout.writeln(
        detail ? '${dependency.key}\t${dependency.site}' : dependency.key,
      );
    }
  } on FormatException catch (error) {
    stderr.writeln('FAIL [repository_dependencies]: ${error.message}');
    exitCode = 2;
  }
}
