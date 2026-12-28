// ABOUTME: Tests for VideoTextEditorScreen.
// ABOUTME: Validates screen rendering, BLoC interactions, and panel behavior.
// ABOUTME: Note: Some async GoogleFonts errors may appear but tests pass.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/text_editor/video_editor_text_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/text_effects.dart';
import 'package:openvine/models/video_editor/text_formatting.dart';
import 'package:openvine/models/video_editor/text_gradient_presets.dart';
import 'package:openvine/models/video_editor/text_look_type.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/screens/video_editor/video_text_editor_screen.dart';
import 'package:openvine/widgets/video_editor/text_editor/text_formatting_controls.dart';
import 'package:openvine/widgets/video_editor/text_editor/text_gradient_controls.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_editor_text_effects_panel.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_editor_text_font_selector.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_editor_text_overlay_controls.dart';
import 'package:openvine/widgets/video_editor/text_editor/video_editor_text_panel_tabs.dart';
import 'package:openvine/widgets/video_editor/text_effects_controls.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_picker_sheet.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_row.dart';
import 'package:openvine/widgets/video_editor/video_editor_settings_panel.dart';
import 'package:openvine/widgets/video_editor/video_editor_slider_row.dart';
import 'package:openvine/widgets/video_editor/video_editor_vertical_slider.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/scroll.dart';

class MockVideoEditorTextBloc
    extends MockBloc<VideoEditorTextEvent, VideoEditorTextState>
    implements VideoEditorTextBloc {}

class MockGoRouter extends Mock implements GoRouter {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Store original error handler
  void Function(FlutterErrorDetails)? originalOnError;

  setUpAll(() {
    // Disable GoogleFonts network fetching in tests
    GoogleFonts.config.allowRuntimeFetching = false;

    // Store original handler to restore later
    originalOnError = FlutterError.onError;

    // Ignore GoogleFonts errors that occur asynchronously after test completion
    // These happen because the font selector widget triggers async font loading
    FlutterError.onError = (details) {
      final message = details.exception.toString();
      if (message.contains('GoogleFonts') || message.contains('font')) {
        // Ignore GoogleFonts-related errors in tests
        return;
      }
      // Forward other errors to the original handler
      originalOnError?.call(details);
    };

    registerFallbackValue(
      const VideoEditorTextInitFromLayer(
        text: '',
        alignment: TextAlign.center,
        color: Colors.white,
        backgroundStyle: LayerBackgroundMode.backgroundAndColor,
        selectedFontIndex: 0,
      ),
    );
    registerFallbackValue(const VideoEditorTextColorSelected(Colors.white));
    registerFallbackValue(
      const VideoEditorTextBackgroundStyleChanged(
        LayerBackgroundMode.backgroundAndColor,
      ),
    );
    registerFallbackValue(
      const VideoEditorTextAlignmentChanged(TextAlign.center),
    );
    registerFallbackValue(const VideoEditorTextGradientChanged(null));
  });

  tearDownAll(() {
    // Restore original error handler
    if (originalOnError != null) {
      FlutterError.onError = originalOnError;
    }
  });

  group('VideoTextEditorScreen', () {
    late MockVideoEditorTextBloc mockBloc;
    late MockGoRouter mockGoRouter;
    late SharedPreferences sharedPreferences;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      sharedPreferences = await SharedPreferences.getInstance();
      mockBloc = MockVideoEditorTextBloc();
      mockGoRouter = MockGoRouter();

      when(() => mockBloc.state).thenReturn(const VideoEditorTextState());
      when(() => mockBloc.stream).thenAnswer((_) => const Stream.empty());
      when(() => mockGoRouter.canPop()).thenReturn(true);
      when(() => mockGoRouter.pop<void>()).thenAnswer((_) async {});
    });

    Widget buildWidget({
      TextLayer? layer,
      VideoEditorTextState? state,
      Locale? locale,
      VideoEditorTextBloc? bloc,
      double topInset = 0,
    }) {
      if (state != null) {
        when(() => mockBloc.state).thenReturn(state);
      }

      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: InheritedGoRouter(
            goRouter: mockGoRouter,
            child: BlocProvider<VideoEditorTextBloc>.value(
              value: bloc ?? mockBloc,
              child: Scaffold(
                body: VideoTextEditorScreen(
                  layer: layer,
                  layerId: layer?.id,
                  topInset: topInset,
                ),
              ),
            ),
          ),
        ),
      );
    }

    group('Rendering', () {
      testWidgets('renders without layer', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(find.byType(VideoTextEditorScreen), findsOneWidget);
      });

      testWidgets('disables autocorrect for overlay text input', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        final textField = tester.widget<TextField>(find.byType(TextField));

        expect(textField.autocorrect, isFalse);
      });

      testWidgets('renders TextEditor widget', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(find.byType(TextEditor), findsOneWidget);
      });

      testWidgets('starts its controls and the text below the top inset', (
        tester,
      ) async {
        final done = find.descendant(
          of: find.byType(VideoEditorTextOverlayControls),
          matching: find.byWidgetPredicate(
            (widget) => widget is DivineIconButton && widget.icon == .check,
          ),
        );
        await tester.pumpWidget(buildWidget());
        await tester.pump();
        final doneRect = tester.getRect(done);
        final field = tester.getRect(find.byType(TextField));

        await tester.pumpWidget(buildWidget(topInset: 40));
        await tester.pump();

        expect(tester.getRect(done), equals(doneRect.translate(0, 40)));
        // Centered in what is left below the inset.
        expect(tester.getRect(find.byType(TextField)), field.translate(0, 20));
      });

      testWidgets('flies the text without the space around it', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            layer: TextLayer(id: 'text-1', text: 'Hello'),
          ),
        );
        await tester.pump();

        final flying = tester.getRect(
          find.byWidgetPredicate((w) => w is Hero && w.tag == 'text-1'),
        );
        final field = tester.getRect(find.byType(TextField));
        expect(flying.center, offsetMoreOrLessEquals(field.center, epsilon: 2));
        expect(flying.height, lessThan(field.height + 16));
      });

      testWidgets('renders VideoEditorTextOverlayControls', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(find.byType(VideoEditorTextOverlayControls), findsOneWidget);
      });
    });

    group('Layer initialization', () {
      testWidgets('does not dispatch InitFromLayer when layer is null', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        verifyNever(
          () => mockBloc.add(any(that: isA<VideoEditorTextInitFromLayer>())),
        );
      });

      testWidgets(
        'dispatches InitFromLayer when layer is provided',
        (tester) async {
          final layer = TextLayer(
            text: 'Test Text',
            color: Colors.red,
            background: Colors.blue,
            colorMode: LayerBackgroundMode.onlyColor,
            fontScale: 1.5,
            textStyle: const TextStyle(fontFamily: 'Test'),
          );

          await tester.pumpWidget(buildWidget(layer: layer));
          await tester.pump();

          verify(
            () => mockBloc.add(any(that: isA<VideoEditorTextInitFromLayer>())),
          ).called(1);
        },
      );

      testWidgets('selects the catalogue index of a serialized layer font', (
        tester,
      ) async {
        final layer = TextLayer(
          text: 'Test Text',
          color: Colors.red,
          background: Colors.blue,
          colorMode: LayerBackgroundMode.onlyColor,
          fontScale: 1.5,
          textStyle: const TextStyle(fontFamily: 'BebasNeue_regular'),
        );

        await tester.pumpWidget(buildWidget(layer: layer));
        await tester.pump();

        final captured = verify(
          () => mockBloc.add(
            captureAny(that: isA<VideoEditorTextInitFromLayer>()),
          ),
        ).captured;

        final event = captured.first as VideoEditorTextInitFromLayer;
        expect(
          event.selectedFontIndex,
          VideoEditorConstants.textFonts.indexOf(GoogleFonts.bebasNeue),
        );
      });

      testWidgets(
        'uses color from layer when colorMode is onlyColor',
        (tester) async {
          final layer = TextLayer(
            text: 'Test',
            color: Colors.red,
            background: Colors.blue,
            colorMode: LayerBackgroundMode.onlyColor,
            align: TextAlign.center,
            textStyle: const TextStyle(),
          );

          await tester.pumpWidget(buildWidget(layer: layer));
          await tester.pump();

          final captured = verify(
            () => mockBloc.add(
              captureAny(that: isA<VideoEditorTextInitFromLayer>()),
            ),
          ).captured;

          expect(captured, isNotEmpty);
          final event = captured.first as VideoEditorTextInitFromLayer;
          expect(event.color, Colors.red);
        },
      );

      testWidgets(
        'uses background from layer when colorMode is background',
        (tester) async {
          final layer = TextLayer(
            text: 'Test',
            color: Colors.red,
            background: Colors.blue,
            colorMode: LayerBackgroundMode.background,
            align: TextAlign.center,
            textStyle: const TextStyle(),
          );

          await tester.pumpWidget(buildWidget(layer: layer));
          await tester.pump();

          final captured = verify(
            () => mockBloc.add(
              captureAny(that: isA<VideoEditorTextInitFromLayer>()),
            ),
          ).captured;

          expect(captured, isNotEmpty);
          final event = captured.first as VideoEditorTextInitFromLayer;
          expect(event.color, Colors.blue);
        },
      );
    });

    group('Outline and shadow', () {
      const effects = TextEffects(
        outlineThickness: 0.5,
        outlineColor: Color(0xFFFF7FAF),
        shadowStrength: 0.5,
      );
      final l10n = lookupAppLocalizations(const Locale('en'));

      Finder slider(String label) => find.byWidgetPredicate(
        (widget) => widget is Slider && widget.label == label,
      );

      TextEditorState editor(WidgetTester tester) =>
          tester.state<TextEditorState>(find.byType(TextEditor));

      Future<void> tapSlider(WidgetTester tester, String label) async {
        await tester.tap(slider(label));
        await tester.pump();
      }

      testWidgets('dispatches the outline and shadow of the edited layer', (
        tester,
      ) async {
        final layer = effects.applyTo(
          TextLayer(text: 'Test', textStyle: const TextStyle()),
        );

        await tester.pumpWidget(buildWidget(layer: layer));
        await tester.pump();

        final captured = verify(
          () => mockBloc.add(
            captureAny(that: isA<VideoEditorTextInitFromLayer>()),
          ),
        ).captured;
        final event = captured.first as VideoEditorTextInitFromLayer;
        expect(event.effects, equals(effects));
      });

      testWidgets('previews the shadow of the edited layer while typing', (
        tester,
      ) async {
        // Without an outline the typed glyphs cast the shadow themselves.
        final layer = const TextEffects(shadowStrength: 0.5).applyTo(
          TextLayer(text: 'Test', textStyle: const TextStyle()),
        );

        await tester.pumpWidget(buildWidget(layer: layer));
        await tester.pump();

        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.style?.shadows, isNotEmpty);
      });

      testWidgets('shows the panel when showEffectsPanel is true', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorTextState(showEffectsPanel: true),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoEditorTextEffectsPanel), findsOneWidget);
        expect(find.byType(TextFormattingControls), findsOneWidget);
        expect(find.byType(VideoEditorColorPickerSheet), findsNothing);
      });

      testWidgets('keeps the panel low enough to show the text above it', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorTextState(showEffectsPanel: true),
          ),
        );
        await tester.pumpAndSettle();

        // No keyboard has shown in the test, so a share of the screen stands
        // in for its height.
        final screenHeight =
            tester.view.physicalSize.height / tester.view.devicePixelRatio;
        expect(
          tester.getSize(find.byType(VideoEditorTextEffectsPanel)).height,
          lessThanOrEqualTo(screenHeight * 0.4),
        );
      });

      testWidgets('writes an outline from the panel to the live editor', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorTextState(
              showEffectsPanel: true,
              styleTab: VideoEditorTextStyleTab.outline,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tapSlider(tester, l10n.videoEditorTextOutlineThickness);

        expect(editor(tester).outlineWidth, greaterThan(0));
        verify(
          () => mockBloc.add(any(that: isA<VideoEditorTextEffectsChanged>())),
        ).called(1);
      });

      testWidgets('writes a shadow from the panel to the live editor', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorTextState(
              showEffectsPanel: true,
              styleTab: VideoEditorTextStyleTab.shadow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tapSlider(tester, l10n.videoEditorTextShadowStrength);

        expect(editor(tester).selectedTextStyle.shadows, isNotEmpty);
      });
    });

    group('Style tabs', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      VideoEditorTextState panelOn(
        VideoEditorTextStyleTab tab, {
        TextEffects effects = TextEffects.none,
      }) => VideoEditorTextState(
        showEffectsPanel: true,
        styleTab: tab,
        effects: effects,
      );

      Finder tabNamed(String label) => find.descendant(
        of: find.byType(VideoEditorTextPanelTabs<VideoEditorTextStyleTab>),
        matching: find.text(label),
      );

      final controlsOfTab = {
        VideoEditorTextStyleTab.format: TextFormattingControls,
        VideoEditorTextStyleTab.look: TextLookControls,
        VideoEditorTextStyleTab.outline: TextOutlineControls,
        VideoEditorTextStyleTab.shadow: TextShadowControls,
      };

      for (final MapEntry(key: tab, value: controls) in controlsOfTab.entries) {
        testWidgets('shows only the ${tab.name} controls on its tab', (
          tester,
        ) async {
          await tester.pumpWidget(buildWidget(state: panelOn(tab)));
          await tester.pumpAndSettle();

          for (final other in controlsOfTab.values) {
            expect(
              find.byType(other),
              other == controls ? findsOneWidget : findsNothing,
              reason: '$other',
            );
          }
        });
      }

      testWidgets('picking a tab dispatches it', (tester) async {
        await tester.pumpWidget(
          buildWidget(state: panelOn(VideoEditorTextStyleTab.format)),
        );
        await tester.pumpAndSettle();

        await tester.tap(tabNamed(l10n.videoEditorTextShadow));
        await tester.pump();

        verify(
          () => mockBloc.add(
            const VideoEditorTextStyleTabSelected(
              VideoEditorTextStyleTab.shadow,
            ),
          ),
        ).called(1);
      });

      testWidgets('picking the shown tab dispatches nothing', (tester) async {
        await tester.pumpWidget(
          buildWidget(state: panelOn(VideoEditorTextStyleTab.format)),
        );
        await tester.pumpAndSettle();

        await tester.tap(tabNamed(l10n.videoEditorTextStyleFormat));
        await tester.pump();

        verifyNever(
          () => mockBloc.add(any(that: isA<VideoEditorTextStyleTabSelected>())),
        );
      });

      testWidgets('tells screen readers which tabs the text uses', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          buildWidget(
            state: panelOn(
              VideoEditorTextStyleTab.format,
              effects: const TextEffects(shadowStrength: 0.5),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getSemantics(
            find.bySemanticsLabel(l10n.videoEditorTextShadow),
          ),
          isSemantics(
            label: l10n.videoEditorTextShadow,
            value: l10n.videoEditorTextStyleInUse,
            isButton: true,
            hasSelectedState: true,
            hasTapAction: true,
          ),
        );
        expect(
          tester
              .getSemantics(find.bySemanticsLabel(l10n.videoEditorTextOutline))
              .value,
          isEmpty,
        );
        handle.dispose();
      });

      testWidgets('keeps its height on every tab, so the text stays put', (
        tester,
      ) async {
        final heights = <double>{};
        for (final tab in VideoEditorTextStyleTab.values) {
          await tester.pumpWidget(buildWidget(state: panelOn(tab)));
          await tester.pumpAndSettle();
          heights.add(
            tester.getSize(find.byType(VideoEditorTextEffectsPanel)).height,
          );
        }

        expect(heights, hasLength(1));
        expect(heights.single, greaterThan(0));
      });

      testWidgets('keeps the text above the tabs on a small phone at the '
          'largest text size', (tester) async {
        tester.view
          ..physicalSize = const Size(375, 667)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 3.12;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await tester.pumpWidget(
          buildWidget(
            layer: TextLayer(text: 'Sommer'),
            state: const VideoEditorTextState(
              text: 'Sommer',
              showEffectsPanel: true,
              styleTab: VideoEditorTextStyleTab.shadow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final editorArea = tester.getRect(find.byType(TextEditor));
        final text = tester.getRect(find.byType(EditableText));
        expect(text.bottom, lessThanOrEqualTo(editorArea.bottom));
        expect(tester.takeException(), isNull);
      });

      testWidgets('scrolls the tabs away so a control fits at the largest '
          'text size', (tester) async {
        tester.view
          ..physicalSize = const Size(375, 667)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 3.12;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        // Indonesian has the longest tab names, which wrap the most.
        await tester.pumpWidget(
          buildWidget(
            locale: const Locale('id'),
            state: panelOn(VideoEditorTextStyleTab.shadow),
          ),
        );
        await tester.pumpAndSettle();

        final scrollable = find
            .descendant(
              of: find.byType(VideoEditorTextEffectsPanel),
              matching: find.byType(Scrollable),
            )
            .first;
        final row = find.byType(VideoEditorSliderRow);
        await scrollUntilTappable(tester, row, 40, scrollable: scrollable);

        final viewport = tester.getRect(scrollable);
        final control = tester.getRect(row);
        expect(control.top, greaterThanOrEqualTo(viewport.top));
        expect(control.bottom, lessThanOrEqualTo(viewport.bottom));
      });
    });

    group('Look', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final neon = TextEffects.none.withLookType(TextLookType.neon);

      TextEditorState editor(WidgetTester tester) =>
          tester.state<TextEditorState>(find.byType(TextEditor));

      Finder iconButton(String label) => find.byWidgetPredicate(
        (widget) => widget is DivineIconButton && widget.semanticLabel == label,
      );

      final slider = find.byType(VideoEditorVerticalSlider);
      final settings = iconButton(l10n.videoEditorEffectSettingsOpen);

      testWidgets('dispatches the look of the edited layer', (tester) async {
        final layer = neon.applyTo(
          TextLayer(text: 'Test', textStyle: const TextStyle()),
        );

        await tester.pumpWidget(buildWidget(layer: layer));
        await tester.pump();

        final captured = verify(
          () => mockBloc.add(
            captureAny(that: isA<VideoEditorTextInitFromLayer>()),
          ),
        ).captured;
        final event = captured.first as VideoEditorTextInitFromLayer;
        expect(event.effects.look, neon.look);
        expect(editor(tester).effect, neon.look);
      });

      testWidgets('writes a look from the panel to the live editor', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorTextState(
              showEffectsPanel: true,
              styleTab: VideoEditorTextStyleTab.look,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final tile = find.text(l10n.videoEditorCaptionsPresetNeon);
        await tester.tap(tile);
        await tester.pump();

        expect(editor(tester).effect, neon.look);
        verify(() => mockBloc.add(VideoEditorTextLookPicked(neon))).called(1);
      });

      testWidgets('shows a picked look without the default background', (
        tester,
      ) async {
        final bloc = VideoEditorTextBloc(
          initialState: const VideoEditorTextState(
            text: 'Sommer',
            showEffectsPanel: true,
            styleTab: VideoEditorTextStyleTab.look,
          ),
        );
        addTearDown(bloc.close);
        await tester.pumpWidget(buildWidget(bloc: bloc));
        // The editor resets the text of a new layer as it opens.
        await tester.pump();
        bloc.add(const VideoEditorTextEffectsPanelToggled());
        bloc.add(const VideoEditorTextStyleTabSelected(.look));
        await tester.pumpAndSettle();
        (LayerBackgroundMode, Color) style() =>
            (editor(tester).backgroundColorMode, editor(tester).primaryColor);
        final before = style();
        expect(before.$1, LayerBackgroundMode.backgroundAndColor);

        await tester.tap(find.text(l10n.videoEditorCaptionsPresetNeon));
        await tester.pump();
        expect(style(), (LayerBackgroundMode.onlyColor, VineTheme.whiteText));

        await tester.tap(find.text(l10n.videoEditorEffectNone));
        await tester.pump();
        expect(style(), before);
      });

      testWidgets('starts new text afresh after a text with a look', (
        tester,
      ) async {
        // The state the text before it left behind; one bloc serves them all.
        final bloc = VideoEditorTextBloc(
          initialState: VideoEditorTextState(
            text: 'Sommer',
            selectedFontIndex: 3,
            alignment: TextAlign.left,
            color: VineTheme.whiteText,
            backgroundStyle: LayerBackgroundMode.onlyColor,
            effects: neon,
          ),
        );
        addTearDown(bloc.close);

        await tester.pumpWidget(buildWidget(bloc: bloc));
        await tester.pumpAndSettle();

        const fresh = VideoEditorTextState();
        expect(bloc.state, fresh);
        expect(editor(tester).backgroundColorMode, fresh.backgroundStyle);
        expect(editor(tester).primaryColor, fresh.color);
        expect(editor(tester).align, fresh.alignment);
        expect(
          editor(tester).selectedTextStyle.fontFamily,
          fresh.selectedFont().fontFamily,
        );
      });

      testWidgets('adjusts a picked effect and opens its color settings', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(375, 667)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final bloc = VideoEditorTextBloc();
        addTearDown(bloc.close);
        await tester.pumpWidget(
          buildWidget(
            layer: TextLayer(text: 'Sommer'),
            bloc: bloc,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(iconButton(l10n.videoEditorTextEffectsSemanticLabel));
        await tester.pumpAndSettle();
        final effectTab = find.descendant(
          of: find.byType(VideoEditorTextPanelTabs<VideoEditorTextStyleTab>),
          matching: find.text(l10n.videoEditorTextLook),
        );
        await tester.tap(effectTab);
        await tester.pumpAndSettle();

        expect(slider, findsNothing);
        expect(settings, findsNothing);

        final grid = find.byType(TextLookControls);
        final scrollable = find
            .descendant(
              of: find.byType(VideoEditorTextEffectsPanel),
              matching: find.byType(Scrollable),
            )
            .first;
        final echo = find.text(l10n.videoEditorEffectEcho);
        await scrollUntilTappable(tester, echo, 65, scrollable: scrollable);
        await tester.tap(echo);
        await tester.pumpAndSettle();

        expect(bloc.state.effects.lookType, TextLookType.echo);
        expect(
          tester.getRect(settings).bottom,
          // The grid itself reaches past its scroll view once it is scrolled.
          lessThanOrEqualTo(tester.getTopLeft(scrollable).dy),
        );
        await tester.drag(slider, const Offset(0, -55));
        await tester.pump();
        final intensity = editor(tester).effect!.intensity;
        expect(intensity, greaterThan(TextEffects.defaultAmount));

        await tester.tap(settings);
        await tester.pumpAndSettle();
        expect(grid, findsNothing);
        expect(slider, findsOneWidget);
        expect(
          find.text(
            l10n.videoEditorEffectSettingsTitle(l10n.videoEditorEffectEcho),
          ),
          findsOneWidget,
        );
        DivineButton reset() => tester.widget<DivineButton>(
          find.widgetWithText(DivineButton, l10n.videoEditorEffectLookReset),
        );
        expect(reset().onPressed, isNull);

        const yellow = Color(0xFFFFF140);
        final swatch = find.byWidgetPredicate(
          (widget) =>
              widget is VideoEditorColorTile &&
              !widget.isCustom &&
              widget.color == yellow,
        );
        await tester.tap(swatch);
        await tester.pump();
        expect(editor(tester).effect!.color, yellow);
        expect(editor(tester).effect!.intensity, intensity);

        await tester.tap(find.text(l10n.videoEditorEffectLookReset));
        await tester.pump();
        expect(editor(tester).effect!.color, TextLookType.echo.defaultColor);
        expect(editor(tester).effect!.intensity, intensity);
        expect(reset().onPressed, isNull);

        await tester.tap(iconButton(l10n.commonBack));
        await tester.pumpAndSettle();
        expect(grid, findsOneWidget);
        expect(find.byType(VideoEditorSettingsPanel), findsNothing);
        // The grid is where it was left.
        expect(echo.hitTestable(), findsOneWidget);
      });

      testWidgets('switches to the settings as the video effects do', (
        tester,
      ) async {
        final bloc = VideoEditorTextBloc();
        addTearDown(bloc.close);
        await tester.pumpWidget(buildWidget(bloc: bloc));
        await tester.pump();
        bloc
          ..add(const VideoEditorTextEffectsPanelToggled())
          ..add(const VideoEditorTextStyleTabSelected(.look))
          ..add(VideoEditorTextLookPicked(neon));
        await tester.pumpAndSettle();

        final grid = find.byType(TextLookControls);
        final panel = find.byType(VideoEditorSettingsPanel);
        await tester.tap(settings);
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));

        // Halfway, both are there: the grid leaves as the settings come in.
        expect(grid, findsOneWidget);
        expect(panel, findsOneWidget);
        expect(tester.hasRunningAnimations, isTrue);

        await tester.pumpAndSettle();
        expect(grid, findsNothing);
        expect(panel.hitTestable(), findsOneWidget);
      });

      testWidgets('shows only strength for a fixed-color effect', (
        tester,
      ) async {
        final effects = TextEffects.none.withLookType(TextLookType.glitch);
        await tester.pumpWidget(
          buildWidget(
            state: VideoEditorTextState(
              showEffectsPanel: true,
              styleTab: VideoEditorTextStyleTab.look,
              effects: effects,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(settings, findsNothing);
        expect(
          find.bySemanticsLabel(l10n.videoEditorTextLookStrength),
          findsOneWidget,
        );
        expect(
          tester.widget<VideoEditorVerticalSlider>(slider).value,
          effects.lookIntensity,
        );
        expect(find.byType(VideoEditorSettingsPanel), findsNothing);
      });
    });

    group('Formatting', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      Finder toggle(String label) => find.byWidgetPredicate(
        (widget) => widget is DivineIconButton && widget.semanticLabel == label,
      );

      TextEditorState editor(WidgetTester tester) =>
          tester.state<TextEditorState>(find.byType(TextEditor));

      Future<void> tapToggle(WidgetTester tester, String label) async {
        await tester.tap(toggle(label));
        await tester.pump();
      }

      testWidgets('dispatches the formatting of the edited layer', (
        tester,
      ) async {
        const formatting = TextFormatting(lineHeight: 1.5, underline: true);
        final layer = formatting.applyTo(
          TextLayer(text: 'Test', textStyle: const TextStyle()),
        );

        await tester.pumpWidget(buildWidget(layer: layer));
        await tester.pump();

        final captured = verify(
          () => mockBloc.add(
            captureAny(that: isA<VideoEditorTextInitFromLayer>()),
          ),
        ).captured;
        final event = captured.first as VideoEditorTextInitFromLayer;
        expect(event.formatting, equals(formatting));
      });

      testWidgets('keeps the formatting when another font is picked', (
        tester,
      ) async {
        // A font's own style carries no formatting, so the editor puts the
        // text's formatting back on the newly picked font. The selector
        // builds every font in its own face, which google_fonts cannot fetch
        // in a test; those expected load failures are dropped.
        final unexpected = <Object>[];
        await runZonedGuarded(
          () async {
            await tester.pumpWidget(
              buildWidget(
                state: const VideoEditorTextState(
                  showFontSelector: true,
                  formatting: TextFormatting(
                    bold: true,
                    underline: true,
                    letterSpacing: 6,
                  ),
                ),
              ),
            );
            await tester.pump();

            tester
                .widget<VideoEditorTextFontSelector>(
                  find.byType(VideoEditorTextFontSelector),
                )
                .onFontSelected!(VideoEditorConstants.textFonts[1]());
            await tester.pump();
          },
          (error, stackTrace) {
            if (!'$error'.contains('allowRuntimeFetching is false')) {
              unexpected.add(error);
            }
          },
        );
        await tester.runAsync(pumpEventQueue);
        expect(unexpected, isEmpty);

        final style = editor(tester).selectedTextStyle;
        expect(style.fontWeight, FontWeight.w700);
        expect(style.decoration, TextDecoration.underline);
        expect(style.letterSpacing, 6);
      });

      testWidgets('writes bold from the panel to the live editor', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorTextState(showEffectsPanel: true),
          ),
        );
        await tester.pumpAndSettle();

        await tapToggle(tester, l10n.videoEditorTextBold);

        expect(editor(tester).selectedTextStyle.fontWeight, FontWeight.w700);
        verify(
          () => mockBloc.add(
            any(that: isA<VideoEditorTextFormattingChanged>()),
          ),
        ).called(1);
      });

      testWidgets('writes capitals from the panel to the live editor', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorTextState(showEffectsPanel: true),
          ),
        );
        await tester.pumpAndSettle();

        await tapToggle(tester, l10n.videoEditorTextUppercase);

        expect(editor(tester).uppercase, isTrue);
      });

      testWidgets('bends the text from the panel in the live editor', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            state: const VideoEditorTextState(showEffectsPanel: true),
          ),
        );
        await tester.pumpAndSettle();
        final slider = find.byWidgetPredicate(
          (widget) =>
              widget is DivineSlider &&
              widget.semanticLabel == l10n.videoEditorTextCurve,
        );
        await scrollUntilTappable(
          tester,
          slider,
          100,
          scrollable: find
              .descendant(
                of: find.byType(VideoEditorTextEffectsPanel),
                matching: find.byType(Scrollable),
              )
              .first,
        );

        // Right of the middle bends the text into an arch.
        await tester.tapAt(
          tester.getCenter(slider) +
              Offset(tester.getSize(slider).width / 4, 0),
        );
        await tester.pump();

        expect(editor(tester).curvature, greaterThan(0));
      });
    });

    group('Gradient', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final sunset = TextGradientPreset.sunset.withAngle(0);

      TextEditorState editor(WidgetTester tester) =>
          tester.state<TextEditorState>(find.byType(TextEditor));

      List<TextGradient?> dispatchedGradients() =>
          verify(
                () => mockBloc.add(
                  captureAny(that: isA<VideoEditorTextGradientChanged>()),
                ),
              ).captured
              .cast<VideoEditorTextGradientChanged>()
              .map((e) => e.gradient)
              .toList();

      testWidgets('dispatches the gradient of the edited layer', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            layer: TextLayer(
              text: 'Test',
              textStyle: const TextStyle(),
              gradient: sunset,
            ),
          ),
        );
        await tester.pump();

        final event =
            verify(
                  () => mockBloc.add(
                    captureAny(that: isA<VideoEditorTextInitFromLayer>()),
                  ),
                ).captured.first
                as VideoEditorTextInitFromLayer;
        expect(event.gradient, sunset);
      });

      testWidgets('shows the palette while the letters have one color', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(state: const VideoEditorTextState(showColorPicker: true)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoEditorColorPickerSheet), findsOneWidget);
        expect(find.byType(TextGradientControls), findsNothing);
      });

      testWidgets('switches the letters to the gradient they had last', (
        tester,
      ) async {
        final ocean = TextGradientPreset.ocean.withAngle(1);
        await tester.pumpWidget(
          buildWidget(
            state: VideoEditorTextState(
              showColorPicker: true,
              lastGradient: ocean,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorTextFillGradient),
        );
        await tester.pump();

        expect(editor(tester).gradient, ocean);
        expect(dispatchedGradients(), [ocean]);
      });

      testWidgets('switches the letters back to one color', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            state: VideoEditorTextState(
              showColorPicker: true,
              gradient: sunset,
            ),
          ),
        );
        await tester.pumpAndSettle();
        editor(tester).setGradient(sunset);

        await tester.tap(find.bySemanticsLabel(l10n.videoEditorTextFillSolid));
        await tester.pump();

        expect(editor(tester).gradient, isNull);
        expect(dispatchedGradients(), [null]);
      });

      testWidgets('writes a ready-made gradient to the live editor', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            state: VideoEditorTextState(
              showColorPicker: true,
              gradient: sunset,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorTextGradientMint),
        );
        await tester.pump();

        final mint = TextGradientPreset.mint.withAngle(0);
        expect(editor(tester).gradient, mint);
        expect(dispatchedGradients(), [mint]);
      });
    });

    group('Editing an existing overlay', () {
      testWidgets('keeps its time window and animations', (tester) async {
        final layer = TextLayer(
          text: 'Hello',
          startTime: const Duration(seconds: 1),
          endTime: const Duration(seconds: 3),
          animations: const [
            LayerAnimation(
              type: LayerAnimationType.fade,
              phase: AnimationPhase.animateIn,
              duration: Duration(milliseconds: 300),
            ),
          ],
        );
        TextLayer? edited;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    edited = await Navigator.of(context).push<TextLayer>(
                      MaterialPageRoute(
                        builder: (_) => InheritedGoRouter(
                          goRouter: mockGoRouter,
                          child: BlocProvider<VideoEditorTextBloc>.value(
                            value: mockBloc,
                            child: Scaffold(
                              body: VideoTextEditorScreen(layer: layer),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        tester.state<TextEditorState>(find.byType(TextEditor)).done();
        await tester.pumpAndSettle();

        // pro_image_editor before 14.6.0 returned the edited text without
        // them, which turned the overlay full length with no animation.
        expect(edited, isNotNull);
        expect(edited!.startTime, const Duration(seconds: 1));
        expect(edited!.endTime, const Duration(seconds: 3));
        expect(edited!.animations, layer.animations);
      });
    });

    group('Panel visibility', () {
      testWidgets('does not show font selector by default', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        // Font selector should not be visible
        expect(find.byType(VideoEditorTextFontSelector), findsNothing);
      });

      testWidgets('does not show color picker by default', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(find.byType(VideoEditorColorPickerSheet), findsNothing);
      });

      testWidgets('shows color picker when showColorPicker is true', (
        tester,
      ) async {
        final controller = StreamController<VideoEditorTextState>.broadcast();

        when(
          () => mockBloc.state,
        ).thenReturn(const VideoEditorTextState(showColorPicker: true));
        when(() => mockBloc.stream).thenAnswer((_) => controller.stream);

        await tester.pumpWidget(
          buildWidget(state: const VideoEditorTextState(showColorPicker: true)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoEditorColorPickerSheet), findsOneWidget);

        await controller.close();
      });
    });

    group('Font scale', () {
      testWidgets('starts new text unscaled', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        // At the base font size; pinching on the canvas resizes it later.
        expect(
          tester.state<TextEditorState>(find.byType(TextEditor)).fontScale,
          1,
        );
      });

      testWidgets('keeps the font scale of an edited layer', (tester) async {
        final layer = TextLayer(text: 'Hello', fontScale: 3.1);

        await tester.pumpWidget(buildWidget(layer: layer));
        await tester.pump();

        expect(
          tester.state<TextEditorState>(find.byType(TextEditor)).fontScale,
          3.1,
        );
      });
    });

    group('TextEditor configuration', () {
      testWidgets('TextEditor uses base font size', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        final textEditor = tester.widget<TextEditor>(find.byType(TextEditor));
        expect(
          textEditor.configs.textEditor.initFontSize,
          VideoEditorConstants.baseFontSize,
        );
      });
    });

    group('Large text', () {
      testWidgets('keeps the text being edited above the gradient controls '
          'on a small phone at the largest text size', (tester) async {
        tester.view
          ..physicalSize = const Size(375, 667)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 3.12;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await tester.pumpWidget(
          buildWidget(
            layer: TextLayer(text: 'Sommer'),
            state: VideoEditorTextState(
              text: 'Sommer',
              showColorPicker: true,
              gradient: TextGradientPreset.sunset.withAngle(0),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // The panel grew over the whole editor and hid the text.
        final editorArea = tester.getRect(find.byType(TextEditor));
        final text = tester.getRect(find.byType(EditableText));
        expect(text.bottom, lessThanOrEqualTo(editorArea.bottom));
        expect(tester.takeException(), isNull);
      });
    });
  });

  group('Input alignment', () {
    final alignmentTestCases = [
      (TextAlign.left, Alignment.centerLeft),
      (TextAlign.right, Alignment.centerRight),
      (TextAlign.center, Alignment.center),
    ];

    for (final (textAlign, expectedAlignment) in alignmentTestCases) {
      testWidgets('$textAlign uses $expectedAlignment', (tester) async {
        final mockBloc = MockVideoEditorTextBloc();
        when(
          () => mockBloc.state,
        ).thenReturn(VideoEditorTextState(alignment: textAlign));
        when(() => mockBloc.stream).thenAnswer((_) => const Stream.empty());

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: BlocProvider<VideoEditorTextBloc>.value(
              value: mockBloc,
              child: const Scaffold(body: VideoTextEditorScreen()),
            ),
          ),
        );
        await tester.pump();

        final textEditor = tester.widget<TextEditor>(find.byType(TextEditor));
        expect(
          textEditor.configs.textEditor.inputTextFieldAlign,
          expectedAlignment,
        );
      });
    }
  });

  group('TextEditor callbacks', () {
    testWidgets('onBackgroundModeChanged dispatches event to BLoC', (
      tester,
    ) async {
      final mockBloc = MockVideoEditorTextBloc();
      when(() => mockBloc.state).thenReturn(const VideoEditorTextState());
      when(() => mockBloc.stream).thenAnswer((_) => const Stream.empty());

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BlocProvider<VideoEditorTextBloc>.value(
            value: mockBloc,
            child: const Scaffold(body: VideoTextEditorScreen()),
          ),
        ),
      );
      await tester.pump();

      final textEditor = tester.widget<TextEditor>(find.byType(TextEditor));
      final callbacks = textEditor.callbacks.textEditorCallbacks;

      // Simulate callback
      callbacks?.onBackgroundModeChanged?.call(LayerBackgroundMode.onlyColor);

      verify(
        () => mockBloc.add(
          const VideoEditorTextBackgroundStyleChanged(
            LayerBackgroundMode.onlyColor,
          ),
        ),
      ).called(1);
    });

    testWidgets('onTextAlignChanged dispatches event to BLoC', (tester) async {
      final mockBloc = MockVideoEditorTextBloc();
      when(() => mockBloc.state).thenReturn(const VideoEditorTextState());
      when(() => mockBloc.stream).thenAnswer((_) => const Stream.empty());

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BlocProvider<VideoEditorTextBloc>.value(
            value: mockBloc,
            child: const Scaffold(body: VideoTextEditorScreen()),
          ),
        ),
      );
      await tester.pump();

      final textEditor = tester.widget<TextEditor>(find.byType(TextEditor));
      final callbacks = textEditor.callbacks.textEditorCallbacks;

      // Simulate callback
      callbacks?.onTextAlignChanged?.call(TextAlign.right);

      verify(
        () => mockBloc.add(
          const VideoEditorTextAlignmentChanged(TextAlign.right),
        ),
      ).called(1);
    });
  });
}
