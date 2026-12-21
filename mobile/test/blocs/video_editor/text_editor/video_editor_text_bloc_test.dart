// ABOUTME: Tests for VideoEditorTextBloc - text editing, font selection, color, alignment.
// ABOUTME: Covers initial state, text events, panel toggling, and state transitions.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart' show VineTheme;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/text_editor/video_editor_text_bloc.dart';
import 'package:openvine/models/video_editor/text_effects.dart';
import 'package:openvine/models/video_editor/text_formatting.dart';
import 'package:openvine/models/video_editor/text_look_type.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('VideoEditorTextBloc', () {
    VideoEditorTextBloc buildBloc({VideoEditorTextState? initialState}) {
      return VideoEditorTextBloc(initialState: initialState);
    }

    test('initial state has correct default values', () async {
      final bloc = buildBloc();
      expect(bloc.state.text, isEmpty);
      expect(bloc.state.selectedFontIndex, 0);
      expect(bloc.state.alignment, TextAlign.center);
      expect(bloc.state.color, Colors.black);
      expect(
        bloc.state.backgroundStyle,
        LayerBackgroundMode.backgroundAndColor,
      );
      expect(bloc.state.showFontSelector, isFalse);
      expect(bloc.state.showColorPicker, isFalse);
      await bloc.close();
    });

    test('can be created with initial state', () async {
      final bloc = buildBloc(
        initialState: const VideoEditorTextState(
          text: 'Hello',
          selectedFontIndex: 2,
          alignment: TextAlign.left,
          color: Colors.red,
          backgroundStyle: LayerBackgroundMode.onlyColor,
        ),
      );
      expect(bloc.state.text, 'Hello');
      expect(bloc.state.selectedFontIndex, 2);
      expect(bloc.state.alignment, TextAlign.left);
      expect(bloc.state.color, Colors.red);
      expect(bloc.state.backgroundStyle, LayerBackgroundMode.onlyColor);
      await bloc.close();
    });

    group('VideoEditorTextContentChanged', () {
      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'emits state with updated text content',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoEditorTextContentChanged('Hello World')),
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.text,
            'text',
            'Hello World',
          ),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'preserves other state values when text changes',
        build: buildBloc,
        seed: () => const VideoEditorTextState(
          selectedFontIndex: 3,
          alignment: TextAlign.right,
          color: Colors.blue,
        ),
        act: (bloc) => bloc.add(const VideoEditorTextContentChanged('Test')),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.text, 'text', 'Test')
              .having((s) => s.selectedFontIndex, 'selectedFontIndex', 3)
              .having((s) => s.alignment, 'alignment', TextAlign.right)
              .having((s) => s.color, 'color', Colors.blue),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'handles empty text',
        build: buildBloc,
        seed: () => const VideoEditorTextState(text: 'Some text'),
        act: (bloc) => bloc.add(const VideoEditorTextContentChanged('')),
        expect: () => [
          isA<VideoEditorTextState>().having((s) => s.text, 'text', isEmpty),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'handles multiline text',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoEditorTextContentChanged('Line 1\nLine 2')),
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.text,
            'text',
            'Line 1\nLine 2',
          ),
        ],
      );
    });

    group('VideoEditorTextFontSelected', () {
      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'emits state with new font index',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorTextFontSelected(5)),
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.selectedFontIndex,
            'selectedFontIndex',
            5,
          ),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'preserves other state values when font changes',
        build: buildBloc,
        seed: () => const VideoEditorTextState(
          text: 'Hello',
          color: Colors.green,
        ),
        act: (bloc) => bloc.add(const VideoEditorTextFontSelected(3)),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.selectedFontIndex, 'selectedFontIndex', 3)
              .having((s) => s.text, 'text', 'Hello')
              .having((s) => s.color, 'color', Colors.green),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'can select multiple fonts in sequence',
        build: buildBloc,
        act: (bloc) {
          bloc
            ..add(const VideoEditorTextFontSelected(1))
            ..add(const VideoEditorTextFontSelected(4))
            ..add(const VideoEditorTextFontSelected(2));
        },
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.selectedFontIndex,
            'selectedFontIndex',
            1,
          ),
          isA<VideoEditorTextState>().having(
            (s) => s.selectedFontIndex,
            'selectedFontIndex',
            4,
          ),
          isA<VideoEditorTextState>().having(
            (s) => s.selectedFontIndex,
            'selectedFontIndex',
            2,
          ),
        ],
      );
    });

    group('VideoEditorTextAlignmentChanged', () {
      for (final align in [TextAlign.left, TextAlign.center, TextAlign.right]) {
        blocTest<VideoEditorTextBloc, VideoEditorTextState>(
          'emits state with ${align.name} alignment',
          build: buildBloc,
          act: (bloc) => bloc.add(VideoEditorTextAlignmentChanged(align)),
          expect: () => [
            isA<VideoEditorTextState>().having(
              (s) => s.alignment,
              'alignment',
              align,
            ),
          ],
        );
      }

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'cycles through alignments',
        build: buildBloc,
        act: (bloc) {
          bloc
            ..add(const VideoEditorTextAlignmentChanged(TextAlign.left))
            ..add(const VideoEditorTextAlignmentChanged(TextAlign.center))
            ..add(const VideoEditorTextAlignmentChanged(TextAlign.right));
        },
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.alignment,
            'alignment',
            TextAlign.left,
          ),
          isA<VideoEditorTextState>().having(
            (s) => s.alignment,
            'alignment',
            TextAlign.center,
          ),
          isA<VideoEditorTextState>().having(
            (s) => s.alignment,
            'alignment',
            TextAlign.right,
          ),
        ],
      );
    });

    group('VideoEditorTextColorSelected', () {
      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'emits state with new color',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorTextColorSelected(Colors.red)),
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.color,
            'color',
            Colors.red,
          ),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'preserves other state values when color changes',
        build: buildBloc,
        seed: () => const VideoEditorTextState(
          text: 'Test',
          selectedFontIndex: 2,
          alignment: TextAlign.left,
        ),
        act: (bloc) =>
            bloc.add(const VideoEditorTextColorSelected(Colors.purple)),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.color, 'color', Colors.purple)
              .having((s) => s.text, 'text', 'Test')
              .having((s) => s.selectedFontIndex, 'selectedFontIndex', 2)
              .having((s) => s.alignment, 'alignment', TextAlign.left),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'can select multiple colors in sequence',
        build: buildBloc,
        act: (bloc) {
          bloc
            ..add(const VideoEditorTextColorSelected(Colors.red))
            ..add(const VideoEditorTextColorSelected(Colors.green))
            ..add(const VideoEditorTextColorSelected(Colors.blue));
        },
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.color,
            'color',
            Colors.red,
          ),
          isA<VideoEditorTextState>().having(
            (s) => s.color,
            'color',
            Colors.green,
          ),
          isA<VideoEditorTextState>().having(
            (s) => s.color,
            'color',
            Colors.blue,
          ),
        ],
      );
    });

    group('VideoEditorTextBackgroundStyleChanged', () {
      for (final mode in LayerBackgroundMode.values) {
        blocTest<VideoEditorTextBloc, VideoEditorTextState>(
          'emits state with ${mode.name} background style',
          build: buildBloc,
          act: (bloc) => bloc.add(VideoEditorTextBackgroundStyleChanged(mode)),
          expect: () => [
            isA<VideoEditorTextState>().having(
              (s) => s.backgroundStyle,
              'backgroundStyle',
              mode,
            ),
          ],
        );
      }

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'cycles through background styles',
        build: buildBloc,
        act: (bloc) {
          bloc
            ..add(const VideoEditorTextBackgroundStyleChanged(.onlyColor))
            ..add(const VideoEditorTextBackgroundStyleChanged(.background))
            ..add(
              const VideoEditorTextBackgroundStyleChanged(.backgroundAndColor),
            );
        },
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.backgroundStyle,
            'backgroundStyle',
            LayerBackgroundMode.onlyColor,
          ),
          isA<VideoEditorTextState>().having(
            (s) => s.backgroundStyle,
            'backgroundStyle',
            LayerBackgroundMode.background,
          ),
          isA<VideoEditorTextState>().having(
            (s) => s.backgroundStyle,
            'backgroundStyle',
            LayerBackgroundMode.backgroundAndColor,
          ),
        ],
      );
    });

    group('VideoEditorTextReset', () {
      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'resets state to default values',
        build: buildBloc,
        seed: () => const VideoEditorTextState(
          text: 'Some text',
          selectedFontIndex: 5,
          alignment: TextAlign.right,
          color: Colors.purple,
          backgroundStyle: LayerBackgroundMode.onlyColor,
          showFontSelector: true,
          showColorPicker: true,
        ),
        act: (bloc) => bloc.add(const VideoEditorTextReset()),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.text, 'text', isEmpty)
              .having((s) => s.selectedFontIndex, 'selectedFontIndex', 0)
              .having((s) => s.alignment, 'alignment', TextAlign.center)
              .having((s) => s.color, 'color', Colors.black)
              .having(
                (s) => s.backgroundStyle,
                'backgroundStyle',
                LayerBackgroundMode.backgroundAndColor,
              )
              .having((s) => s.showFontSelector, 'showFontSelector', isFalse)
              .having((s) => s.showColorPicker, 'showColorPicker', isFalse),
        ],
      );
    });

    group('VideoEditorTextFontSelectorToggled', () {
      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'opens font selector when closed',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorTextFontSelectorToggled()),
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.showFontSelector,
            'showFontSelector',
            isTrue,
          ),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'closes font selector when open',
        build: buildBloc,
        seed: () => const VideoEditorTextState(showFontSelector: true),
        act: (bloc) => bloc.add(const VideoEditorTextFontSelectorToggled()),
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.showFontSelector,
            'showFontSelector',
            isFalse,
          ),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'closes color picker when opening font selector',
        build: buildBloc,
        seed: () => const VideoEditorTextState(showColorPicker: true),
        act: (bloc) => bloc.add(const VideoEditorTextFontSelectorToggled()),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.showFontSelector, 'showFontSelector', isTrue)
              .having((s) => s.showColorPicker, 'showColorPicker', isFalse),
        ],
      );
    });

    group('VideoEditorTextColorPickerToggled', () {
      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'opens color picker when closed',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorTextColorPickerToggled()),
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.showColorPicker,
            'showColorPicker',
            isTrue,
          ),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'closes color picker when open',
        build: buildBloc,
        seed: () => const VideoEditorTextState(showColorPicker: true),
        act: (bloc) => bloc.add(const VideoEditorTextColorPickerToggled()),
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.showColorPicker,
            'showColorPicker',
            isFalse,
          ),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'closes font selector when opening color picker',
        build: buildBloc,
        seed: () => const VideoEditorTextState(showFontSelector: true),
        act: (bloc) => bloc.add(const VideoEditorTextColorPickerToggled()),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.showColorPicker, 'showColorPicker', isTrue)
              .having((s) => s.showFontSelector, 'showFontSelector', isFalse),
        ],
      );
    });

    group('VideoEditorTextEffectsChanged', () {
      const effects = TextEffects(outlineThickness: 0.5, shadowStrength: 0.2);

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'stores the outline and shadow',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorTextEffectsChanged(effects)),
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.effects,
            'effects',
            effects,
          ),
        ],
      );
    });

    group('VideoEditorTextLookPicked', () {
      final neon = TextEffects.none.withLookType(TextLookType.neon);
      final glass = TextEffects.none.withLookType(TextLookType.glass);

      /// The background and color after [events], from a text of [seed].
      Future<(LayerBackgroundMode, Color)> styleAfter(
        List<VideoEditorTextEvent> events, {
        VideoEditorTextState seed = const VideoEditorTextState(),
      }) async {
        final bloc = VideoEditorTextBloc(initialState: seed);
        events.forEach(bloc.add);
        await pumpEventQueue();
        final state = bloc.state;
        await bloc.close();
        return (state.backgroundStyle, state.color);
      }

      const start = (
        LayerBackgroundMode.backgroundAndColor,
        VideoEditorTextState.defaultColor,
      );
      const bare = (LayerBackgroundMode.onlyColor, VineTheme.whiteText);

      test(
        'takes the default background away and turns dark text white',
        () async {
          expect(await styleAfter([VideoEditorTextLookPicked(neon)]), bare);
        },
      );

      test('keeps a color the user picked', () async {
        expect(
          await styleAfter(
            [VideoEditorTextLookPicked(neon)],
            seed: const VideoEditorTextState(color: Colors.red),
          ),
          (LayerBackgroundMode.onlyColor, Colors.red),
        );
      });

      test('takes a background the user picked away as well', () async {
        for (final style in [
          LayerBackgroundMode.background,
          LayerBackgroundMode.backgroundAndColorWithOpacity,
        ]) {
          final seed = VideoEditorTextState(
            backgroundStyle: style,
            color: Colors.red,
          );
          final picked = VideoEditorTextLookPicked(neon);
          const none = VideoEditorTextLookPicked(TextEffects.none);

          expect(await styleAfter([picked], seed: seed), (
            LayerBackgroundMode.onlyColor,
            Colors.red,
          ));
          expect(await styleAfter([picked, none], seed: seed), (
            style,
            Colors.red,
          ));
        }
      });

      test('takes the background of a text away that has a look', () async {
        expect(
          await styleAfter([
            VideoEditorTextLookPicked(neon),
          ], seed: VideoEditorTextState(effects: neon)),
          bare,
        );
      });

      test('keeps the background away when another look is picked', () async {
        expect(
          await styleAfter([
            VideoEditorTextLookPicked(neon),
            VideoEditorTextLookPicked(glass),
          ]),
          bare,
        );
      });

      test('brings both back once no look is left', () async {
        expect(
          await styleAfter([
            VideoEditorTextLookPicked(neon),
            VideoEditorTextLookPicked(glass),
            const VideoEditorTextLookPicked(TextEffects.none),
          ]),
          start,
        );
      });

      test('brings the background back under a color picked since', () async {
        expect(
          await styleAfter([
            VideoEditorTextLookPicked(neon),
            const VideoEditorTextColorSelected(Colors.red),
            const VideoEditorTextLookPicked(TextEffects.none),
          ]),
          (LayerBackgroundMode.backgroundAndColor, Colors.red),
        );
      });

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'closes the settings of the look before it',
        build: buildBloc,
        seed: () => VideoEditorTextState(
          effects: neon,
          showEffectsPanel: true,
          styleTab: VideoEditorTextStyleTab.look,
          isLookSettingsOpen: true,
        ),
        act: (bloc) => bloc.add(VideoEditorTextLookPicked(glass)),
        verify: (bloc) {
          expect(bloc.state.effects, glass);
          expect(bloc.state.isLookSettingsOpen, isFalse);
        },
      );
    });

    group('VideoEditorTextFormattingChanged', () {
      const formatting = TextFormatting(lineHeight: 1.2, bold: true);

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'stores the formatting',
        build: buildBloc,
        act: (bloc) =>
            bloc.add(const VideoEditorTextFormattingChanged(formatting)),
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.formatting,
            'formatting',
            formatting,
          ),
        ],
      );
    });

    group('VideoEditorTextGradientChanged', () {
      const gradient = TextGradient(
        colors: [Color(0xFF34BBF1), Color(0xFF8568FF)],
        angle: 1,
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'fills the letters with the gradient and remembers it',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorTextGradientChanged(gradient)),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.gradient, 'gradient', gradient)
              .having((s) => s.gradientToRestore, 'restore', gradient),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'keeps the gradient to restore when the letters go back to one color',
        build: () => buildBloc(
          initialState: const VideoEditorTextState(
            gradient: gradient,
            lastGradient: gradient,
          ),
        ),
        act: (bloc) => bloc.add(const VideoEditorTextGradientChanged(null)),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.gradient, 'gradient', isNull)
              .having((s) => s.gradientToRestore, 'restore', gradient),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'takes the gradient of the layer it edits',
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoEditorTextInitFromLayer(
            text: 'Hi',
            alignment: TextAlign.center,
            color: Colors.white,
            backgroundStyle: LayerBackgroundMode.onlyColor,
            selectedFontIndex: 0,
            gradient: gradient,
          ),
        ),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.gradient, 'gradient', gradient)
              .having((s) => s.gradientToRestore, 'restore', gradient),
        ],
      );
    });

    group('VideoEditorTextEffectsPanelToggled', () {
      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'opens the outline and shadow panel when closed',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorTextEffectsPanelToggled()),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.showEffectsPanel, 'showEffectsPanel', isTrue)
              .having((s) => s.showsPanel, 'showsPanel', isTrue),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'closes the outline and shadow panel when open',
        build: buildBloc,
        seed: () => const VideoEditorTextState(showEffectsPanel: true),
        act: (bloc) => bloc.add(const VideoEditorTextEffectsPanelToggled()),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.showEffectsPanel, 'showEffectsPanel', isFalse)
              .having((s) => s.showsPanel, 'showsPanel', isFalse),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'closes the font selector and color picker when opening',
        build: buildBloc,
        seed: () => const VideoEditorTextState(
          showFontSelector: true,
          showColorPicker: true,
        ),
        act: (bloc) => bloc.add(const VideoEditorTextEffectsPanelToggled()),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.showEffectsPanel, 'showEffectsPanel', isTrue)
              .having((s) => s.showFontSelector, 'showFontSelector', isFalse)
              .having((s) => s.showColorPicker, 'showColorPicker', isFalse),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'is closed by opening the font selector',
        build: buildBloc,
        seed: () => const VideoEditorTextState(showEffectsPanel: true),
        act: (bloc) => bloc.add(const VideoEditorTextFontSelectorToggled()),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.showFontSelector, 'showFontSelector', isTrue)
              .having((s) => s.showEffectsPanel, 'showEffectsPanel', isFalse),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'is closed by opening the color picker',
        build: buildBloc,
        seed: () => const VideoEditorTextState(showEffectsPanel: true),
        act: (bloc) => bloc.add(const VideoEditorTextColorPickerToggled()),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.showColorPicker, 'showColorPicker', isTrue)
              .having((s) => s.showEffectsPanel, 'showEffectsPanel', isFalse),
        ],
      );
    });

    group('VideoEditorTextStyleTabSelected', () {
      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'shows the picked tab',
        build: buildBloc,
        seed: () => const VideoEditorTextState(showEffectsPanel: true),
        act: (bloc) => bloc.add(
          const VideoEditorTextStyleTabSelected(VideoEditorTextStyleTab.shadow),
        ),
        expect: () => const [
          VideoEditorTextState(
            showEffectsPanel: true,
            styleTab: VideoEditorTextStyleTab.shadow,
          ),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'keeps the picked tab while the panels close',
        build: buildBloc,
        seed: () => const VideoEditorTextState(
          showEffectsPanel: true,
          styleTab: VideoEditorTextStyleTab.look,
        ),
        act: (bloc) => bloc.add(const VideoEditorTextClosePanels()),
        expect: () => const [
          VideoEditorTextState(styleTab: VideoEditorTextStyleTab.look),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'starts the next text on the first tab',
        build: buildBloc,
        seed: () => const VideoEditorTextState(
          styleTab: VideoEditorTextStyleTab.outline,
        ),
        act: (bloc) => bloc.add(
          const VideoEditorTextInitFromLayer(
            text: 'Next',
            alignment: TextAlign.center,
            color: Colors.white,
            backgroundStyle: LayerBackgroundMode.onlyColor,
            selectedFontIndex: 0,
          ),
        ),
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.styleTab,
            'styleTab',
            VideoEditorTextStyleTab.format,
          ),
        ],
      );
    });

    group('VideoEditorTextClosePanels', () {
      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'closes the outline and shadow panel',
        build: buildBloc,
        seed: () => const VideoEditorTextState(showEffectsPanel: true),
        act: (bloc) => bloc.add(const VideoEditorTextClosePanels()),
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.showEffectsPanel,
            'showEffectsPanel',
            isFalse,
          ),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'closes font selector',
        build: buildBloc,
        seed: () => const VideoEditorTextState(showFontSelector: true),
        act: (bloc) => bloc.add(const VideoEditorTextClosePanels()),
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.showFontSelector,
            'showFontSelector',
            isFalse,
          ),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'closes color picker',
        build: buildBloc,
        seed: () => const VideoEditorTextState(showColorPicker: true),
        act: (bloc) => bloc.add(const VideoEditorTextClosePanels()),
        expect: () => [
          isA<VideoEditorTextState>().having(
            (s) => s.showColorPicker,
            'showColorPicker',
            isFalse,
          ),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'closes both panels when both are open',
        build: buildBloc,
        seed: () => const VideoEditorTextState(
          showFontSelector: true,
          showColorPicker: true,
        ),
        act: (bloc) => bloc.add(const VideoEditorTextClosePanels()),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.showFontSelector, 'showFontSelector', isFalse)
              .having((s) => s.showColorPicker, 'showColorPicker', isFalse),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'emits unchanged state when both panels already closed',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorTextClosePanels()),
        expect: () => [
          // Emits state with both panels false (unchanged from default)
          isA<VideoEditorTextState>()
              .having((s) => s.showFontSelector, 'showFontSelector', isFalse)
              .having((s) => s.showColorPicker, 'showColorPicker', isFalse),
        ],
      );
    });

    group('VideoEditorTextInitFromLayer', () {
      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'initializes state from layer data',
        build: buildBloc,
        act: (bloc) => bloc.add(
          const VideoEditorTextInitFromLayer(
            text: 'Existing Text',
            alignment: TextAlign.left,
            color: Colors.blue,
            backgroundStyle: LayerBackgroundMode.onlyColor,
            selectedFontIndex: 3,
            effects: TextEffects(outlineThickness: 0.25),
            formatting: TextFormatting(italic: true),
          ),
        ),
        expect: () => [
          isA<VideoEditorTextState>()
              .having(
                (s) => s.effects,
                'effects',
                const TextEffects(outlineThickness: 0.25),
              )
              .having(
                (s) => s.formatting,
                'formatting',
                const TextFormatting(italic: true),
              )
              .having((s) => s.text, 'text', 'Existing Text')
              .having((s) => s.alignment, 'alignment', TextAlign.left)
              .having((s) => s.color, 'color', Colors.blue)
              .having(
                (s) => s.backgroundStyle,
                'backgroundStyle',
                LayerBackgroundMode.onlyColor,
              )
              .having((s) => s.selectedFontIndex, 'selectedFontIndex', 3),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'resets panel visibility when initializing from layer',
        build: buildBloc,
        seed: () => const VideoEditorTextState(
          showFontSelector: true,
          showColorPicker: true,
        ),
        act: (bloc) => bloc.add(
          const VideoEditorTextInitFromLayer(
            text: 'Layer Text',
            alignment: TextAlign.center,
            color: Colors.white,
            backgroundStyle: LayerBackgroundMode.backgroundAndColor,
            selectedFontIndex: 0,
          ),
        ),
        expect: () => [
          isA<VideoEditorTextState>()
              .having((s) => s.showFontSelector, 'showFontSelector', isFalse)
              .having((s) => s.showColorPicker, 'showColorPicker', isFalse),
        ],
      );
    });

    group('complex interactions', () {
      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'handles multiple events in sequence',
        build: buildBloc,
        act: (bloc) {
          bloc
            ..add(const VideoEditorTextContentChanged('Hello'))
            ..add(const VideoEditorTextFontSelected(2))
            ..add(const VideoEditorTextColorSelected(Colors.red))
            ..add(const VideoEditorTextAlignmentChanged(TextAlign.right));
        },
        expect: () => [
          isA<VideoEditorTextState>().having((s) => s.text, 'text', 'Hello'),
          isA<VideoEditorTextState>()
              .having((s) => s.text, 'text', 'Hello')
              .having((s) => s.selectedFontIndex, 'selectedFontIndex', 2),
          isA<VideoEditorTextState>()
              .having((s) => s.text, 'text', 'Hello')
              .having((s) => s.selectedFontIndex, 'selectedFontIndex', 2)
              .having((s) => s.color, 'color', Colors.red),
          isA<VideoEditorTextState>()
              .having((s) => s.text, 'text', 'Hello')
              .having((s) => s.selectedFontIndex, 'selectedFontIndex', 2)
              .having((s) => s.color, 'color', Colors.red)
              .having((s) => s.alignment, 'alignment', TextAlign.right),
        ],
      );

      blocTest<VideoEditorTextBloc, VideoEditorTextState>(
        'panel toggling is mutually exclusive',
        build: buildBloc,
        act: (bloc) {
          bloc
            ..add(const VideoEditorTextFontSelectorToggled())
            ..add(const VideoEditorTextColorPickerToggled())
            ..add(const VideoEditorTextFontSelectorToggled());
        },
        expect: () => [
          // First: open font selector
          isA<VideoEditorTextState>()
              .having((s) => s.showFontSelector, 'showFontSelector', isTrue)
              .having((s) => s.showColorPicker, 'showColorPicker', isFalse),
          // Second: close font selector, open color picker
          isA<VideoEditorTextState>()
              .having((s) => s.showFontSelector, 'showFontSelector', isFalse)
              .having((s) => s.showColorPicker, 'showColorPicker', isTrue),
          // Third: close color picker, open font selector
          isA<VideoEditorTextState>()
              .having((s) => s.showFontSelector, 'showFontSelector', isTrue)
              .having((s) => s.showColorPicker, 'showColorPicker', isFalse),
        ],
      );
    });
  });

  group('VideoEditorTextState', () {
    test('supports value equality', () {
      const state1 = VideoEditorTextState();
      const state2 = VideoEditorTextState();
      expect(state1, equals(state2));
    });

    test('different text values are not equal', () {
      const state1 = VideoEditorTextState(text: 'Hello');
      const state2 = VideoEditorTextState(text: 'World');
      expect(state1, isNot(equals(state2)));
    });

    test('different font index values are not equal', () {
      const state1 = VideoEditorTextState();
      const state2 = VideoEditorTextState(selectedFontIndex: 1);
      expect(state1, isNot(equals(state2)));
    });

    test('different alignment values are not equal', () {
      const state1 = VideoEditorTextState(alignment: TextAlign.left);
      const state2 = VideoEditorTextState(alignment: TextAlign.right);
      expect(state1, isNot(equals(state2)));
    });

    test('different color values are not equal', () {
      const state1 = VideoEditorTextState(color: Colors.red);
      const state2 = VideoEditorTextState(color: Colors.blue);
      expect(state1, isNot(equals(state2)));
    });

    test('different background style values are not equal', () {
      const state1 = VideoEditorTextState(
        backgroundStyle: LayerBackgroundMode.onlyColor,
      );
      const state2 = VideoEditorTextState(
        backgroundStyle: LayerBackgroundMode.background,
      );
      expect(state1, isNot(equals(state2)));
    });

    test('different showFontSelector values are not equal', () {
      const state1 = VideoEditorTextState(showFontSelector: true);
      const state2 = VideoEditorTextState();
      expect(state1, isNot(equals(state2)));
    });

    test('different showColorPicker values are not equal', () {
      const state1 = VideoEditorTextState(showColorPicker: true);
      const state2 = VideoEditorTextState();
      expect(state1, isNot(equals(state2)));
    });

    test('different styleTab values are not equal', () {
      const state1 = VideoEditorTextState(
        styleTab: VideoEditorTextStyleTab.shadow,
      );
      const state2 = VideoEditorTextState();
      expect(state1, isNot(equals(state2)));
    });

    group('isStyleTabInUse', () {
      test('is false for every tab of plain text', () {
        const state = VideoEditorTextState();
        for (final tab in VideoEditorTextStyleTab.values) {
          expect(state.isStyleTabInUse(tab), isFalse, reason: '$tab');
        }
      });

      test('marks Format for any formatting', () {
        const bold = VideoEditorTextState(
          formatting: TextFormatting(bold: true),
        );
        const curved = VideoEditorTextState(
          formatting: TextFormatting(curvature: -0.5),
        );

        expect(bold.isStyleTabInUse(VideoEditorTextStyleTab.format), isTrue);
        expect(curved.isStyleTabInUse(VideoEditorTextStyleTab.format), isTrue);
        expect(bold.isStyleTabInUse(VideoEditorTextStyleTab.look), isFalse);
      });

      test('marks Effect for a look', () {
        final state = VideoEditorTextState(
          effects: TextEffects.none.withLookType(TextLookType.glow),
        );

        expect(state.isStyleTabInUse(VideoEditorTextStyleTab.look), isTrue);
        expect(state.isStyleTabInUse(VideoEditorTextStyleTab.shadow), isFalse);
      });

      test('does not mark Effect for a look this version lacks', () {
        // Such as one a newer version added, in a restored draft: the Effect
        // tab shows None for it.
        const state = VideoEditorTextState(
          effects: TextEffects(
            look: TextLayerEffect.custom('divine.not-offered'),
          ),
        );

        expect(state.isStyleTabInUse(VideoEditorTextStyleTab.look), isFalse);
      });

      test('marks Outline and Shadow for their effect alone', () {
        const outline = VideoEditorTextState(
          effects: TextEffects(outlineThickness: 0.3),
        );
        const shadow = VideoEditorTextState(
          effects: TextEffects(shadowStrength: 0.3),
        );

        expect(
          outline.isStyleTabInUse(VideoEditorTextStyleTab.outline),
          isTrue,
        );
        expect(
          outline.isStyleTabInUse(VideoEditorTextStyleTab.shadow),
          isFalse,
        );
        expect(shadow.isStyleTabInUse(VideoEditorTextStyleTab.shadow), isTrue);
        expect(
          shadow.isStyleTabInUse(VideoEditorTextStyleTab.outline),
          isFalse,
        );
      });
    });

    test('copyWith creates a copy with updated values', () {
      const original = VideoEditorTextState(text: 'Original');
      final copied = original.copyWith(text: 'Copied');

      expect(copied.text, 'Copied');
      expect(original.text, 'Original');
    });

    test('copyWith preserves values when not specified', () {
      const original = VideoEditorTextState(
        text: 'Test',
        selectedFontIndex: 3,
        alignment: TextAlign.left,
        color: Colors.red,
        backgroundStyle: LayerBackgroundMode.onlyColor,
        showFontSelector: true,
        showColorPicker: true,
      );

      final copied = original.copyWith();

      expect(copied.text, original.text);
      expect(copied.selectedFontIndex, original.selectedFontIndex);
      expect(copied.alignment, original.alignment);
      expect(copied.color, original.color);
      expect(copied.backgroundStyle, original.backgroundStyle);
      expect(copied.showFontSelector, original.showFontSelector);
      expect(copied.showColorPicker, original.showColorPicker);
    });
  });

  group('VideoEditorTextEvent', () {
    test('VideoEditorTextContentChanged supports value equality', () {
      const event1 = VideoEditorTextContentChanged('Hello');
      const event2 = VideoEditorTextContentChanged('Hello');
      const event3 = VideoEditorTextContentChanged('World');

      expect(event1, equals(event2));
      expect(event1, isNot(equals(event3)));
    });

    test('VideoEditorTextFontSelected supports value equality', () {
      const event1 = VideoEditorTextFontSelected(1);
      const event2 = VideoEditorTextFontSelected(1);
      const event3 = VideoEditorTextFontSelected(2);

      expect(event1, equals(event2));
      expect(event1, isNot(equals(event3)));
    });

    test('VideoEditorTextAlignmentChanged supports value equality', () {
      const event1 = VideoEditorTextAlignmentChanged(TextAlign.left);
      const event2 = VideoEditorTextAlignmentChanged(TextAlign.left);
      const event3 = VideoEditorTextAlignmentChanged(TextAlign.right);

      expect(event1, equals(event2));
      expect(event1, isNot(equals(event3)));
    });

    test('VideoEditorTextColorSelected supports value equality', () {
      const event1 = VideoEditorTextColorSelected(Colors.red);
      const event2 = VideoEditorTextColorSelected(Colors.red);
      const event3 = VideoEditorTextColorSelected(Colors.blue);

      expect(event1, equals(event2));
      expect(event1, isNot(equals(event3)));
    });

    test('VideoEditorTextBackgroundStyleChanged supports value equality', () {
      const event1 = VideoEditorTextBackgroundStyleChanged(
        LayerBackgroundMode.onlyColor,
      );
      const event2 = VideoEditorTextBackgroundStyleChanged(
        LayerBackgroundMode.onlyColor,
      );
      const event3 = VideoEditorTextBackgroundStyleChanged(
        LayerBackgroundMode.background,
      );

      expect(event1, equals(event2));
      expect(event1, isNot(equals(event3)));
    });

    test('VideoEditorTextInitFromLayer supports value equality', () {
      const event1 = VideoEditorTextInitFromLayer(
        text: 'Test',
        alignment: TextAlign.center,
        color: Colors.black,
        backgroundStyle: LayerBackgroundMode.backgroundAndColor,
        selectedFontIndex: 0,
      );
      const event2 = VideoEditorTextInitFromLayer(
        text: 'Test',
        alignment: TextAlign.center,
        color: Colors.black,
        backgroundStyle: LayerBackgroundMode.backgroundAndColor,
        selectedFontIndex: 0,
      );
      const event3 = VideoEditorTextInitFromLayer(
        text: 'Different',
        alignment: TextAlign.center,
        color: Colors.black,
        backgroundStyle: LayerBackgroundMode.backgroundAndColor,
        selectedFontIndex: 0,
      );

      expect(event1, equals(event2));
      expect(event1, isNot(equals(event3)));
    });
  });
}
