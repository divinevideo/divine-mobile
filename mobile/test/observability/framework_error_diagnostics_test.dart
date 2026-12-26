import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/observability/framework_error_diagnostics.dart';

final _halfEmoji = String.fromCharCode(0xD83D);

class _BioEditor extends StatelessWidget {
  const _BioEditor(this.controller);

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => TextField(controller: controller);
}

/// Splits its text after [cut], as a controller that styles part of it does.
class _SplittingController extends TextEditingController {
  _SplittingController({required super.text, required this.cut});

  final int cut;

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    required bool withComposing,
    TextStyle? style,
  }) => TextSpan(
    style: style,
    children: [
      TextSpan(text: text.substring(0, cut)),
      TextSpan(text: text.substring(cut)),
    ],
  );
}

String _informationOf(FlutterErrorDetails details) =>
    details.informationCollector!().join('\n');

FlutterErrorDetails _error(Object exception, {String? library}) =>
    FlutterErrorDetails(
      exception: exception,
      library: library ?? 'rendering library',
    );

void main() {
  group(FrameworkErrorDiagnostics, () {
    /// Pumps [child] and returns what the framework reported meanwhile, each
    /// passed through [diagnostics] at the moment it was reported.
    Future<List<FlutterErrorDetails>> pumpAndDescribe(
      WidgetTester tester,
      Widget child, {
      FrameworkErrorDiagnostics? diagnostics,
    }) async {
      final used = diagnostics ?? FrameworkErrorDiagnostics();
      final described = <FlutterErrorDetails>[];
      final previousOnError = FlutterError.onError;
      FlutterError.onError = (details) => described.add(used.describe(details));
      try {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: child),
          ),
        );
      } finally {
        FlutterError.onError = previousOnError;
      }
      return described;
    }

    group('malformed text in a field', () {
      testWidgets('names the field and where its text is broken', (
        tester,
      ) async {
        final controller = TextEditingController(text: 'secret $_halfEmoji');
        addTearDown(controller.dispose);

        final described = await pumpAndDescribe(tester, _BioEditor(controller));

        expect(isReplacedMalformedText(described.first), isTrue);
        final information = _informationOf(described.first);
        expect(
          information,
          allOf(
            contains('value broken at 7 of 8'),
            contains('span 1 of 1 at 7 of 8'),
            contains('controller TextEditingController'),
            contains('TextField < _BioEditor <'),
            contains('< Scaffold <'),
          ),
        );
        expect(information, isNot(contains('secret')));
      });

      testWidgets('tells a cut made while drawing from broken contents', (
        tester,
      ) async {
        final controller = _SplittingController(text: 'hi 😀', cut: 4);
        addTearDown(controller.dispose);

        final described = await pumpAndDescribe(tester, _BioEditor(controller));

        expect(
          _informationOf(described.first),
          allOf(
            contains('value well formed of 5'),
            contains('span 1 of 2 at 3 of 4, span 2 of 2 at 0 of 1'),
            contains('controller _SplittingController'),
          ),
        );
      });

      testWidgets('gives no sizes for an obscured field', (tester) async {
        final controller = TextEditingController(text: 'pw');
        addTearDown(controller.dispose);

        final described = await pumpAndDescribe(
          tester,
          TextField(
            controller: controller,
            obscureText: true,
            obscuringCharacter: _halfEmoji,
          ),
        );

        final information = _informationOf(described.first);
        expect(information, contains('malformed text field: obscured,'));
        expect(information, isNot(contains(' of 2')));
      });

      testWidgets('says when the text was not in a field', (tester) async {
        final described = await pumpAndDescribe(tester, Text(_halfEmoji));

        expect(
          _informationOf(described.first),
          contains('no malformed text in 0 text field(s)'),
        );
      });

      testWidgets('stops searching for fields after a few errors', (
        tester,
      ) async {
        final controller = TextEditingController(text: _halfEmoji);
        addTearDown(controller.dispose);
        final diagnostics = FrameworkErrorDiagnostics();
        final malformed = (await pumpAndDescribe(
          tester,
          _BioEditor(controller),
        )).first;

        for (var i = 0; i < FrameworkErrorDiagnostics.maxFieldReports; i++) {
          expect(
            _informationOf(diagnostics.describe(malformed)),
            contains('malformed text field:'),
          );
        }
        expect(
          _informationOf(diagnostics.describe(malformed)),
          contains('text fields not searched'),
        );
      });
    });

    testWidgets('still finds a field after malformed text elsewhere', (
      tester,
    ) async {
      final controller = TextEditingController(text: _halfEmoji);
      addTearDown(controller.dispose);
      final diagnostics = FrameworkErrorDiagnostics();
      for (var i = 0; i <= FrameworkErrorDiagnostics.maxFieldReports; i++) {
        await pumpAndDescribe(
          tester,
          Text('$i$_halfEmoji'),
          diagnostics: diagnostics,
        );
      }

      final described = await pumpAndDescribe(
        tester,
        _BioEditor(controller),
        diagnostics: diagnostics,
      );

      expect(
        _informationOf(described.first),
        contains('malformed text field:'),
      );
    });

    group('any framework error', () {
      testWidgets('says whether accessibility is on', (tester) async {
        final diagnostics = FrameworkErrorDiagnostics();
        final semantics = tester.ensureSemantics();
        final on = diagnostics.describe(_error(StateError('a')));
        semantics.dispose();

        expect(_informationOf(on), contains('semantics on'));
        expect(_informationOf(on), contains('AccessibilityFeatures['));
      });

      testWidgets('names the error before it, but not a failed image', (
        tester,
      ) async {
        final diagnostics = FrameworkErrorDiagnostics();
        final start = DateTime(2026);

        final first = withClock(
          Clock.fixed(start),
          () => diagnostics.describe(_error(StateError('private text'))),
        );
        diagnostics.describe(
          _error(ArgumentError(), library: 'image resource service'),
        );
        final second = withClock(
          Clock.fixed(start.add(const Duration(milliseconds: 40))),
          () => diagnostics.describe(_error(TypeError())),
        );

        expect(_informationOf(first), contains('first framework error'));
        expect(
          _informationOf(second),
          allOf(
            contains(
              'framework error 2, after StateError in rendering library '
              '40 ms earlier',
            ),
            isNot(contains('private text')),
          ),
        );
      });

      testWidgets('keeps the error and its own information', (tester) async {
        final original = FlutterErrorDetails(
          exception: StateError('a'),
          stack: StackTrace.current,
          library: 'widgets library',
          context: ErrorDescription('while testing'),
          informationCollector: () => [ErrorDescription('from the framework')],
          silent: true,
        );

        final described = FrameworkErrorDiagnostics().describe(original);

        expect(described.exception, same(original.exception));
        expect(described.stack, same(original.stack));
        expect(described.library, equals(original.library));
        expect(described.context, same(original.context));
        expect(described.silent, isTrue);
        expect(
          _informationOf(described),
          allOf(startsWith('from the framework'), contains('App state: ')),
        );
      });
    });
  });
}
