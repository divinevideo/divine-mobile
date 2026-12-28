// ABOUTME: Adds app state to Flutter framework errors before they are
// ABOUTME: reported, for errors whose stack holds nothing but framework code.

import 'package:clock/clock.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

/// Whether [details] is Flutter saying it drew a replacement character for
/// text that is not well-formed UTF-16.
///
/// `TextSpan.build` catches the error, reports it as `silent`, and goes on.
/// The same message without `silent` is not caught and breaks the layout.
bool isReplacedMalformedText(FlutterErrorDetails details) =>
    details.silent &&
    details.library == 'painting library' &&
    details.exception.toString().contains('not well-formed UTF-16');

/// Describes the state of the app around a framework error.
///
/// Some errors are thrown from the framework's own layout, paint or semantics
/// pass, where no frame of the stack belongs to the app. [describe] records
/// what the stack cannot say. It never records text a person typed or read:
/// a text field is described by its widgets and by sizes and positions.
class FrameworkErrorDiagnostics {
  /// How many malformed text fields are described in one session. A field
  /// that cannot be drawn fails again on every layout.
  static const maxFieldReports = 3;

  /// How often the widget tree is searched for one in a session. Malformed
  /// text outside any field starts a search too, so this is the higher limit.
  static const maxTreeSearches = 20;

  /// How many widgets above a text field are named.
  static const maxAncestors = 80;

  /// Reports a failed image under this library name. They are routine, so
  /// they do not count as an earlier error.
  static const _imageLibrary = 'image resource service';

  int _errors = 0;
  int _fieldReports = 0;
  int _treeSearches = 0;
  ({String type, String library, DateTime at})? _previous;

  /// Returns [details] with [stateAt] added to its information, which
  /// Crashlytics logs together with the error.
  FlutterErrorDetails describe(FlutterErrorDetails details) {
    final state = stateAt(details);
    final collect = details.informationCollector;
    return details.copyWith(
      informationCollector: () => [
        ...?collect?.call(),
        ErrorDescription(state),
      ],
    );
  }

  /// The app's state at the moment [details] is reported.
  ///
  /// It holds nothing from [details] but the kind of error, and nothing thrown
  /// while reading the state escapes.
  String stateAt(FlutterErrorDetails details) {
    final facts = [
      _describeSafely(() => _describeHistory(details)),
      _describeSafely(_describeApp),
      if (isReplacedMalformedText(details)) _describeSafely(_describeFields),
    ];
    return 'App state: ${facts.join('; ')}';
  }

  static String _describeSafely(String Function() describe) {
    try {
      return describe();
    } on Object catch (error) {
      return 'not available (${error.runtimeType})';
    }
  }

  /// An earlier error can leave the framework in the state a later one trips
  /// over, so the later report names it.
  String _describeHistory(FlutterErrorDetails details) {
    final library = details.library ?? 'unknown library';
    if (library == _imageLibrary) return 'image error';
    final previous = _previous;
    final now = clock.now();
    _errors++;
    _previous = (
      type: '${details.exception.runtimeType}',
      library: library,
      at: now,
    );
    if (previous == null) return 'first framework error';
    return 'framework error $_errors, after ${previous.type} in '
        '${previous.library} ${now.difference(previous.at).inMilliseconds} ms '
        'earlier';
  }

  static String _describeApp() {
    final scheduler = SchedulerBinding.instance;
    final semantics = SemanticsBinding.instance;
    return 'lifecycle ${scheduler.lifecycleState?.name}, '
        'phase ${scheduler.schedulerPhase.name}, '
        'semantics ${semantics.semanticsEnabled ? 'on' : 'off'}, '
        '${semantics.accessibilityFeatures}';
  }

  String _describeFields() {
    if (_fieldReports >= maxFieldReports || _treeSearches >= maxTreeSearches) {
      return 'text fields not searched';
    }
    _treeSearches++;
    final malformed = <String>[];
    var searched = 0;
    void visit(Element element) {
      if (element is StatefulElement) {
        final state = element.state;
        if (state is EditableTextState) {
          searched++;
          final description = _describeField(element, state);
          if (description != null) malformed.add(description);
        }
      }
      element.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
    if (malformed.isEmpty) {
      return 'no malformed text in $searched text field(s)';
    }
    _fieldReports++;
    return malformed.join('; ');
  }

  /// Describes [field], or returns null when all it draws is well formed.
  static String? _describeField(
    StatefulElement field,
    EditableTextState state,
  ) {
    final spans = <String>[];
    state.renderEditable.text?.visitChildren((span) {
      if (span is TextSpan) spans.add(span.text ?? '');
      return true;
    });
    final broken = [
      for (final (index, text) in spans.indexed)
        if (_loneSurrogate(text) case final position?)
          'span ${index + 1} of ${spans.length} at $position of ${text.length}',
    ];
    if (broken.isEmpty) return null;

    final value = state.textEditingValue;
    final position = _loneSurrogate(value.text);
    // An obscured field holds a password, whose length is not ours to report.
    final contents = state.widget.obscureText
        ? 'obscured'
        : 'value ${position == null ? 'well formed' : 'broken at $position'} '
              'of ${value.text.length}, '
              'composing ${value.composing.start}..${value.composing.end}, '
              'cursor ${value.selection.start}..${value.selection.end}, '
              '${broken.join(', ')}';
    return 'malformed text field: $contents, '
        'controller ${state.widget.controller.runtimeType}, '
        'focused ${state.widget.focusNode.hasFocus}, '
        'read-only ${state.widget.readOnly}, '
        'in ${_ancestorsOf(field).join(' < ')}';
  }

  /// The widgets around [field] up to its navigator, nearest first.
  static List<String> _ancestorsOf(Element field) {
    final names = <String>[];
    field.visitAncestorElements((ancestor) {
      if (ancestor.widget is Navigator) return false;
      if (ancestor is ComponentElement) {
        names.add('${ancestor.widget.runtimeType}');
      }
      return names.length < maxAncestors;
    });
    return names;
  }

  /// The position of the first surrogate in [text] without its other half, or
  /// null when [text] is well formed.
  static int? _loneSurrogate(String text) {
    for (var i = 0; i < text.length; i++) {
      final unit = text.codeUnitAt(i);
      if (unit & 0xF800 != 0xD800) continue;
      final isPair =
          unit < 0xDC00 &&
          i + 1 < text.length &&
          text.codeUnitAt(i + 1) & 0xFC00 == 0xDC00;
      if (!isPair) return i;
      i++;
    }
    return null;
  }
}
