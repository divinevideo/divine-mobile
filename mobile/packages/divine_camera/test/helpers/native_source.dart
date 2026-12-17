// ABOUTME: Shared source readers for native implementation contract tests.
// ABOUTME: Keeps declaration-scoped assertions consistent across platforms.

import 'dart:io';

/// Reads a Swift source shared by the iOS and macOS implementations.
String readDarwinNativeSource(String fileName) {
  final file = [
    File('darwin/divine_camera/Sources/divine_camera/$fileName'),
    File(
      'packages/divine_camera/darwin/divine_camera/Sources/divine_camera/$fileName',
    ),
  ].firstWhere((file) => file.existsSync());

  return file.readAsStringSync();
}

/// Reads every Swift source shared by the iOS and macOS implementations,
/// keyed by file name.
Map<String, String> readAllDarwinNativeSources() {
  const sourcePath = 'darwin/divine_camera/Sources/divine_camera';
  final directory = [
    Directory(sourcePath),
    Directory('packages/divine_camera/$sourcePath'),
  ].firstWhere((directory) => directory.existsSync());

  return {
    for (final file in directory.listSync().whereType<File>())
      if (file.path.endsWith('.swift'))
        file.uri.pathSegments.last: file.readAsStringSync(),
  };
}

String readAndroidNativeSource(String fileName) {
  const packagePath = 'android/src/main/kotlin/co/openvine/divine_camera';
  final file = [
    File('$packagePath/$fileName'),
    File('packages/divine_camera/$packagePath/$fileName'),
  ].firstWhere((file) => file.existsSync());

  return file.readAsStringSync();
}

/// Returns the declaration or block starting at [signature] up to its closing
/// brace, so assertions cannot match identical text outside the intended scope.
String declarationAt(String source, String signature) {
  final start = source.indexOf(signature);
  if (start < 0) {
    throw StateError('No declaration starting with "$signature".');
  }

  var depth = 0;
  for (var i = source.indexOf('{', start); i < source.length; i++) {
    if (source[i] == '{') depth++;
    if (source[i] == '}') {
      depth--;
      if (depth == 0) return source.substring(start, i + 1);
    }
  }
  throw StateError('Unbalanced braces after "$signature".');
}

/// The part of a shared Swift [source] that compiles on macOS.
String macOnly(String source) => _compiledFor(source, 'macOS');

/// The part of a shared Swift [source] that compiles on iOS.
String iosOnly(String source) => _compiledFor(source, 'iOS');

/// Keeps the lines of [source] whose `#if os(...)` branches hold for [os].
/// Any other condition, such as `#if targetEnvironment(simulator)` or
/// `#elseif DEBUG`, may or may not hold, so the branches after it are kept too.
String _compiledFor(String source, String os) {
  final platform = RegExp(r'^#(?:if|elseif) os\((\w+)\)$');
  // Per open `#if`: whether the branch being read can compile for [os],
  // whether a platform condition up to it holds, which rules out the branches
  // after it, and whether the chain began with a platform.
  final open = <({bool compiles, bool taken, bool isPlatform})>[];
  final kept = StringBuffer();
  for (final line in source.split('\n')) {
    final directive = line.trim();
    if (directive == '#endif') {
      open.removeLast();
    } else if (directive.startsWith('#if')) {
      final match = platform.firstMatch(directive);
      open.add((
        compiles: match == null || match.group(1) == os,
        taken: match != null && match.group(1) == os,
        isPlatform: match != null,
      ));
    } else if (directive.startsWith('#else')) {
      final before = open.removeLast();
      final match = platform.firstMatch(directive);
      final holds = match != null && match.group(1) == os;
      open.add((
        compiles:
            !before.isPlatform || (!before.taken && (match == null || holds)),
        taken: before.taken || holds,
        isPlatform: before.isPlatform,
      ));
    } else if (open.every((branch) => branch.compiles)) {
      kept.writeln(line);
    }
  }
  return kept.toString();
}
