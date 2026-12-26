// ABOUTME: Finds app code that reads NostrClient.publicKey off nostrServiceProvider.
// ABOUTME: That cache is '' until the client's key refresh and notifies nobody.

import 'dart:io';

import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/source/line_info.dart';

/// The provider whose client's `publicKey` cache must not decide ownership.
const clientProviderName = 'nostrServiceProvider';

/// Files the guard never reports, by path relative to `mobile/`, each with
/// the reason a `publicKey` read there is correct.
const exemptFiles = <String, String>{
  'lib/providers/nostr_client_provider.dart':
      'Owns nostrServiceProvider and nostrSessionProvider: its readiness '
      'checks compare the client key with the session pubkey on purpose.',
};

/// Whether [path], as the CLI prints it, names an exempt file.
bool isExemptPath(String path) {
  final normalized = path
      .replaceAll(r'\', '/')
      .replaceFirst(RegExp(r'^\./'), '');
  return exemptFiles.keys.any(
    (key) => normalized == key || normalized.endsWith('/mobile/$key'),
  );
}

class NostrClientPublicKeyReadSite {
  const NostrClientPublicKeyReadSite({
    required this.line,
    required this.snippet,
  });

  final int line;
  final String snippet;
}

/// Every `.publicKey` read on a value obtained from `nostrServiceProvider`.
///
/// The value is reached directly (`ref.watch(nostrServiceProvider).publicKey`,
/// `container.read(...)`), through a `select` or `listen` callback parameter,
/// or through a local, field or getter bound to such a read. [path] exempts
/// the provider's owner.
List<NostrClientPublicKeyReadSite> findNostrClientPublicKeyReadSitesInSource(
  String source, {
  String? path,
}) {
  if (path != null && isExemptPath(path)) return const [];
  if (!source.contains(clientProviderName) || !source.contains('publicKey')) {
    return const [];
  }
  final ParseStringResult parsed = parseString(
    content: source,
    featureSet: FeatureSet.latestLanguageVersion(),
    throwIfDiagnostics: false,
  );
  final bindings = _Bindings();
  parsed.unit
    ..accept(_DeclarationCollector(bindings))
    ..accept(_AssignmentCollector(bindings));
  final visitor = _ReadVisitor(source, parsed.lineInfo, bindings);
  parsed.unit.accept(visitor);
  return visitor.sites;
}

class _ReadVisitor extends RecursiveAstVisitor<void> {
  _ReadVisitor(this._source, this._lineInfo, this._bindings);

  final String _source;
  final LineInfo _lineInfo;
  final _Bindings _bindings;
  final List<NostrClientPublicKeyReadSite> sites = [];

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.identifier.name == 'publicKey' &&
        _bindings.holdsClient(node.prefix.name, node)) {
      _report(node);
    }
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    final target = node.target;
    if (node.propertyName.name == 'publicKey' &&
        target != null &&
        _yieldsClient(_unwrap(target), node)) {
      _report(node);
    }
    super.visitPropertyAccess(node);
  }

  bool _yieldsClient(Expression target, AstNode site) => switch (target) {
    MethodInvocation() => _isClientRead(target),
    SimpleIdentifier(:final name) => _bindings.holdsClient(name, site),
    PropertyAccess(target: ThisExpression(), :final propertyName) =>
      _bindings.holdsClient(propertyName.name, site, membersOnly: true),
    _ => false,
  };

  void _report(AstNode node) {
    final line = _lineInfo.getLocation(node.offset).lineNumber;
    final start = _lineInfo.getOffsetOfLine(line - 1);
    final end = line < _lineInfo.lineCount
        ? _lineInfo.getOffsetOfLine(line)
        : _source.length;
    sites.add(
      NostrClientPublicKeyReadSite(
        line: line,
        snippet: _source.substring(start, end).trim(),
      ),
    );
  }
}

/// A name bound to a value, visible from [scope] down (the whole file when
/// null).
class _Binding {
  _Binding(this.scope, {required this.isMember, required this.holdsClient});

  final AstNode? scope;
  final bool isMember;
  bool holdsClient;
}

class _Bindings {
  final _byName = <String, List<_Binding>>{};

  void add(
    String name,
    AstNode? scope, {
    bool isMember = false,
    bool holdsClient = false,
  }) {
    _byName
        .putIfAbsent(name, () => [])
        .add(_Binding(scope, isMember: isMember, holdsClient: holdsClient));
  }

  /// The bindings [name] resolves to at [site]: those at the deepest scope
  /// that encloses it, so a local or parameter shadows a field of that name.
  ///
  /// Two bindings can share that scope — a name declared in two switch cases,
  /// or a field assigned in two methods — and which one runs depends on
  /// execution order, so every one is returned.
  List<_Binding> resolve(
    String name,
    AstNode site, {
    bool membersOnly = false,
  }) {
    final visible = [
      for (final binding in _byName[name] ?? const <_Binding>[])
        if ((!membersOnly || binding.isMember) &&
            (binding.scope == null || _encloses(binding.scope!, site)))
          binding,
    ];
    if (visible.isEmpty) return const [];
    final deepest = visible
        .map((binding) => _depth(binding.scope))
        .reduce((a, b) => a > b ? a : b);
    return [
      for (final binding in visible)
        if (_depth(binding.scope) == deepest) binding,
    ];
  }

  bool holdsClient(String name, AstNode site, {bool membersOnly = false}) =>
      resolve(
        name,
        site,
        membersOnly: membersOnly,
      ).any((binding) => binding.holdsClient);

  static bool _encloses(AstNode ancestor, AstNode node) {
    for (AstNode? current = node; current != null; current = current.parent) {
      if (identical(current, ancestor)) return true;
    }
    return false;
  }

  static int _depth(AstNode? node) {
    var result = 0;
    for (var current = node; current != null; current = current.parent) {
      result++;
    }
    return result;
  }
}

class _DeclarationCollector extends RecursiveAstVisitor<void> {
  _DeclarationCollector(this._bindings);

  final _Bindings _bindings;

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final list = node.parent;
    final owner = list?.parent;
    final initializer = node.initializer;
    _bindings.add(
      node.name.lexeme,
      switch (owner) {
        VariableDeclarationStatement() => owner.parent,
        FieldDeclaration() => owner.parent,
        TopLevelVariableDeclaration() => null,
        ForPartsWithDeclarations() => owner.parent,
        _ => owner,
      },
      isMember: owner is FieldDeclaration,
      holdsClient: initializer != null && _isClientRead(initializer),
    );
    super.visitVariableDeclaration(node);
  }

  @override
  void visitFormalParameterList(FormalParameterList node) {
    final owner = node.parent;
    for (final (index, parameter) in node.parameters.indexed) {
      final name = parameter.name?.lexeme;
      if (name == null) continue;
      _bindings.add(
        name,
        owner,
        holdsClient:
            owner is FunctionExpression && _receivesClient(owner, index),
      );
    }
    super.visitFormalParameterList(node);
  }

  @override
  void visitDeclaredIdentifier(DeclaredIdentifier node) {
    _bindings.add(node.name.lexeme, node.parent?.parent);
    super.visitDeclaredIdentifier(node);
  }

  @override
  void visitDeclaredVariablePattern(DeclaredVariablePattern node) {
    _bindings.add(node.name.lexeme, _patternScope(node));
    super.visitDeclaredVariablePattern(node);
  }

  @override
  void visitCatchClause(CatchClause node) {
    for (final parameter in [
      node.exceptionParameter,
      node.stackTraceParameter,
    ]) {
      if (parameter != null) _bindings.add(parameter.name.lexeme, node);
    }
    super.visitCatchClause(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (node.isGetter) {
      _bindings.add(
        node.name.lexeme,
        node.parent,
        isMember: true,
        holdsClient: _returnsClientRead(node.body),
      );
    }
    super.visitMethodDeclaration(node);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    if (node.isGetter && node.parent is CompilationUnit) {
      _bindings.add(
        node.name.lexeme,
        null,
        holdsClient: _returnsClientRead(node.functionExpression.body),
      );
    }
    super.visitFunctionDeclaration(node);
  }
}

/// Marks a binding as holding the client when a plain `name = read` or
/// `this.name = read` assigns it one. Runs after every declaration is known,
/// so an assignment in one method marks the field another method reads.
class _AssignmentCollector extends RecursiveAstVisitor<void> {
  _AssignmentCollector(this._bindings);

  final _Bindings _bindings;

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    final operator = node.operator.lexeme;
    if ((operator == '=' || operator == '??=') &&
        _isClientRead(node.rightHandSide)) {
      final target = node.leftHandSide;
      final resolved = switch (target) {
        SimpleIdentifier(:final name) => _bindings.resolve(name, node),
        PropertyAccess(target: ThisExpression(), :final propertyName) =>
          _bindings.resolve(propertyName.name, node, membersOnly: true),
        _ => const <_Binding>[],
      };
      for (final binding in resolved) {
        binding.holdsClient = true;
      }
    }
    super.visitAssignmentExpression(node);
  }
}

/// Where a pattern variable can be named from.
AstNode? _patternScope(AstNode node) {
  for (var current = node.parent; current != null; current = current.parent) {
    switch (current) {
      case PatternVariableDeclarationStatement():
        return current.parent;
      case IfStatement() ||
          IfElement() ||
          SwitchPatternCase() ||
          SwitchExpressionCase() ||
          ForStatement() ||
          ForElement() ||
          Block() ||
          FunctionBody():
        return current;
      default:
        continue;
    }
  }
  return null;
}

/// Whether parameter [index] of [closure] receives the provider's client: the
/// argument of `nostrServiceProvider.select(...)`, or either value handed to a
/// `listen(nostrServiceProvider, ...)` callback.
bool _receivesClient(FunctionExpression closure, int index) {
  final arguments = closure.parent;
  final call = arguments?.parent;
  if (arguments is! ArgumentList || call is! MethodInvocation) return false;
  final positional = arguments.arguments.whereType<Expression>().toList();
  return switch (call.methodName.name) {
    'select' =>
      call.target != null &&
          _isProviderRef(call.target!) &&
          positional.isNotEmpty &&
          identical(positional.first, closure) &&
          index == 0,
    'listen' || 'listenManual' =>
      positional.length >= 2 &&
          _isProviderRef(positional.first) &&
          identical(positional[1], closure) &&
          index <= 1,
    _ => false,
  };
}

/// Whether [expression] is `<receiver>.watch(nostrServiceProvider)` or
/// `<receiver>.read(nostrServiceProvider)` for any receiver: a `Ref`, a
/// `WidgetRef`, a `ProviderContainer` or `ProviderScope.containerOf(...)`.
bool _isClientRead(Expression expression) {
  final unwrapped = _unwrap(expression);
  if (unwrapped is! MethodInvocation) return false;
  final name = unwrapped.methodName.name;
  if (name != 'watch' && name != 'read') return false;
  final positional = unwrapped.argumentList.arguments.whereType<Expression>();
  return positional.isNotEmpty && _isProviderRef(positional.first);
}

bool _returnsClientRead(FunctionBody body) => switch (body) {
  ExpressionFunctionBody(:final expression) => _isClientRead(expression),
  BlockFunctionBody(:final block) =>
    block.statements.length == 1 &&
        block.statements.single is ReturnStatement &&
        (block.statements.single as ReturnStatement).expression != null &&
        _isClientRead((block.statements.single as ReturnStatement).expression!),
  _ => false,
};

/// `nostrServiceProvider`, bare or through an import prefix.
bool _isProviderRef(Expression expression) => switch (_unwrap(expression)) {
  SimpleIdentifier(:final name) => name == clientProviderName,
  PrefixedIdentifier(:final identifier) =>
    identifier.name == clientProviderName,
  _ => false,
};

/// Strips the wrappers that do not change which value is read: parentheses,
/// a null assertion and a cast.
Expression _unwrap(Expression expression) {
  var current = expression;
  while (true) {
    switch (current) {
      case ParenthesizedExpression(:final expression):
        current = expression;
      case PostfixExpression(:final operand, :final operator)
          when operator.lexeme == '!':
        current = operand;
      case AsExpression(:final expression):
        current = expression;
      default:
        return current;
    }
  }
}

bool _isGenerated(String path) =>
    path.endsWith('.g.dart') ||
    path.endsWith('.freezed.dart') ||
    path.endsWith('.gr.dart') ||
    path.endsWith('.mocks.dart') ||
    path.contains('/l10n/generated/');

void main(List<String> args) {
  var detail = false;
  var pathPrefix = '';
  final roots = <String>[];
  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--detail':
        detail = true;
      case '--path-prefix':
        if (++i >= args.length) _usage();
        pathPrefix = args[i];
      default:
        if (args[i].startsWith('--')) _usage();
        roots.add(args[i]);
    }
  }
  if (roots.isEmpty) _usage();

  final counts = <String, int>{};
  final details = <String>[];
  for (final root in roots) {
    final directory = Directory(root);
    if (!directory.existsSync()) _usage('not a directory: $root');
    final files =
        directory
            .listSync(recursive: true, followLinks: false)
            .whereType<File>()
            .where(
              (file) => file.path.endsWith('.dart') && !_isGenerated(file.path),
            )
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      var relative = file.path;
      if (pathPrefix.isNotEmpty && relative.startsWith(pathPrefix)) {
        relative = relative.substring(pathPrefix.length);
      }
      relative = relative.replaceFirst(RegExp('^/'), '');
      final sites = findNostrClientPublicKeyReadSitesInSource(
        file.readAsStringSync(),
        path: relative,
      );
      if (sites.isEmpty) continue;
      counts[relative] = (counts[relative] ?? 0) + sites.length;
      for (final site in sites) {
        details.add('$relative:${site.line}  ${site.snippet}');
      }
    }
  }
  if (detail) {
    (details..sort()).forEach(stdout.writeln);
  } else {
    for (final path in counts.keys.toList()..sort()) {
      stdout.writeln('$path\t${counts[path]}');
    }
  }
}

Never _usage([String? error]) {
  if (error != null) stderr.writeln(error);
  stderr.writeln(
    'usage: nostr_client_public_key_read_detector.dart <scan-dir>... '
    '[--path-prefix <dir>] [--detail]',
  );
  exit(2);
}
