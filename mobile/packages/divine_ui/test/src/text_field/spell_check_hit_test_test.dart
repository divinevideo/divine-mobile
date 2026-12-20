import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

class _CompleterSpellCheckService implements SpellCheckService {
  Completer<List<SuggestionSpan>?>? pending;

  @override
  Future<List<SuggestionSpan>?> fetchSpellCheckSuggestions(
    Locale locale,
    String text,
  ) {
    final completer = Completer<List<SuggestionSpan>?>();
    pending = completer;
    return completer.future;
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    if (manifest.listAssets().any((asset) => asset.contains('Inter'))) {
      // Preload bundled app fonts before any testWidgets runs so FontLoader's
      // async fontsChange signal does not land during teardown when this file
      // runs from mobile/ (outside mobile/test/flutter_test_config.dart).
      VineTheme.bodyLargeFont();
      VineTheme.labelSmallFont();
      await GoogleFonts.pendingFonts();
    }
  });

  group('spell-check hit-test layout invariant', () {
    Future<EditableTextState> pumpField(
      WidgetTester tester,
      TextEditingController controller,
      _CompleterSpellCheckService delegate,
    ) async {
      addTearDown(controller.dispose);
      final service = RegionAwareSpellCheckService(
        delegate: delegate,
        deviceLocales: const [Locale('en', 'US')],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DivineTextField(
              controller: controller,
              spellCheckConfiguration: DivineTextField
                  .defaultSpellCheckConfiguration
                  .copyWith(spellCheckService: service),
            ),
          ),
        ),
      );
      await tester.pump();
      return tester.state<EditableTextState>(find.byType(EditableText));
    }

    void expectUnderlinedMisspelling(EditableTextState state) {
      expect(
        (state.renderEditable.text! as TextSpan).children!
            .whereType<TextSpan>()
            .any(
              (span) =>
                  span.text == 'tset' &&
                  span.style?.decoration == TextDecoration.underline,
            ),
        isTrue,
      );
    }

    testWidgets(
      'completing spell check between frames does not break hit testing',
      (tester) async {
        const suggestionSpans = [
          SuggestionSpan(TextRange(start: 0, end: 4), ['test']),
        ];
        final delegate = _CompleterSpellCheckService();
        final controller = TextEditingController();
        final state = await pumpField(tester, controller, delegate);

        state.userUpdateTextEditingValue(
          const TextEditingValue(
            text: 'tset ',
            selection: TextSelection.collapsed(offset: 5),
          ),
          SelectionChangedCause.keyboard,
        );
        await tester.pump();
        expect(delegate.pending, isNotNull);
        expect(state.renderEditable.debugNeedsLayout, isFalse);

        // Platform spell-check replies arrive between frames
        // (SchedulerPhase.idle).
        delegate.pending!.complete(suggestionSpans);
        await tester.idle();

        // A pointer event arriving before the next frame must hit-test cleanly
        // through _RenderDecoration -> RenderEditable -> TextPainter.
        final gesture = await tester.createGesture();
        addTearDown(gesture.removePointer);
        await gesture.down(tester.getCenter(find.byType(DivineTextField)));
        await gesture.up();
        expect(tester.takeException(), isNull);
        expect(state.renderEditable.debugNeedsLayout, isFalse);

        // The next frame applies the suggestions and lays out the underlined
        // text.
        await tester.pump();
        expect(
          state.spellCheckResults,
          const SpellCheckResults('tset ', suggestionSpans),
        );
        expect(state.renderEditable.debugNeedsLayout, isFalse);
        expectUnderlinedMisspelling(state);

        // Subsequent hit testing after layout also succeeds.
        await gesture.down(tester.getCenter(find.byType(DivineTextField)));
        await gesture.up();
        expect(tester.takeException(), isNull);
        await tester.pump();
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );

    testWidgets(
      'completing empty spell check results between frames does not break '
      'hit testing',
      (tester) async {
        const suggestionSpans = [
          SuggestionSpan(TextRange(start: 0, end: 4), ['test']),
        ];
        final delegate = _CompleterSpellCheckService();
        final controller = TextEditingController();
        final state = await pumpField(tester, controller, delegate);

        // First apply a misspelling with the caret past the span.
        // iOS hides the underline when the caret touches either boundary.
        state.userUpdateTextEditingValue(
          const TextEditingValue(
            text: 'tset ',
            selection: TextSelection.collapsed(offset: 5),
          ),
          SelectionChangedCause.keyboard,
        );
        await tester.pump();
        delegate.pending!.complete(suggestionSpans);
        await tester.pump();
        expect(
          state.spellCheckResults,
          const SpellCheckResults('tset ', suggestionSpans),
        );
        expectUnderlinedMisspelling(state);

        // Now complete an empty (no-misspelling) result between frames.
        state.userUpdateTextEditingValue(
          const TextEditingValue(
            text: 'test',
            selection: TextSelection.collapsed(offset: 4),
          ),
          SelectionChangedCause.keyboard,
        );
        await tester.pump();
        delegate.pending!.complete(const []);
        await tester.idle();

        final gesture = await tester.createGesture();
        addTearDown(gesture.removePointer);
        await gesture.down(tester.getCenter(find.byType(DivineTextField)));
        await gesture.up();
        expect(tester.takeException(), isNull);
        expect(state.renderEditable.debugNeedsLayout, isFalse);

        await tester.pump();
        expect(
          state.spellCheckResults,
          const SpellCheckResults('test', []),
        );
        expect(state.renderEditable.debugNeedsLayout, isFalse);
      },
      variant: const TargetPlatformVariant({TargetPlatform.iOS}),
    );

    testWidgets(
      'unmounting the field before the spell-check reply arrives runs cleanly',
      (tester) async {
        final delegate = _CompleterSpellCheckService();
        final controller = TextEditingController();
        final state = await pumpField(tester, controller, delegate);

        state.userUpdateTextEditingValue(
          const TextEditingValue(
            text: 'tset ',
            selection: TextSelection.collapsed(offset: 5),
          ),
          SelectionChangedCause.keyboard,
        );
        await tester.pump();
        expect(delegate.pending, isNotNull);

        await tester.pumpWidget(const SizedBox.shrink());
        delegate.pending!.complete(const [
          SuggestionSpan(TextRange(start: 0, end: 4), ['test']),
        ]);
        await tester.idle();
        // The reply still waits for a frame after the field is gone.
        expect(tester.binding.transientCallbackCount, equals(1));
        await tester.pump();
        expect(tester.binding.transientCallbackCount, equals(0));
        expect(tester.takeException(), isNull);
      },
      variant: const TargetPlatformVariant({TargetPlatform.iOS}),
    );
  });
}
