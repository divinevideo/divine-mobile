// ABOUTME: Widget tests for TimelineOverlayItemTile.
// ABOUTME: Verifies label rendering and drag visual state.

import 'dart:io';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show LocalizedText, StickerData, StickerPackData;
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/timeline_overlay_item.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/models/video_editor/sticker_group.dart';
import 'package:openvine/widgets/stereo_waveform_painter.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/strips/video_editor_timeline_overlay_item.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        DrawPaintItem,
        PaintLayer,
        PaintMode,
        PaintedModel,
        TextLayer,
        WidgetLayer;
import 'package:pro_video_editor/pro_video_editor.dart'
    show ClipTransition, ClipTransitionType, EditorVideo;

import '../../../../helpers/fake_effect_catalog.dart';

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

void main() {
  group(TimelineOverlayItemTile, () {
    const item = TimelineOverlayItem(
      id: 'item-1',
      type: TimelineOverlayType.layer,
      startTime: Duration.zero,
      endTime: Duration(seconds: 3),
      label: 'Layer Label',
    );

    testWidgets('renders item label', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: TimelineOverlayItemTile(
              item: item,
              width: 120,
              height: 40,
              color: Colors.blue,
            ),
          ),
        ),
      );

      expect(find.text('Layer Label'), findsOneWidget);
    });

    testWidgets('names a loaded effect once the catalog is here', (
      tester,
    ) async {
      final catalogCubit = EffectCatalogCubit(
        repository: FakeEffectCatalog(
          stored: EffectCatalog(
            revision: 1,
            looks: const [],
            shaders: [catalogShader()],
          ),
        ),
        shaderCheck: FakeShaderCheck(),
      );
      addTearDown(catalogCubit.close);
      final item = TimelineOverlayItem(
        id: 'effect-1',
        type: .effect,
        startTime: .zero,
        endTime: const Duration(seconds: 3),
        effectType: shaderEffect().type,
      );
      await tester.pumpWidget(
        BlocProvider.value(
          value: catalogCubit,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: TimelineOverlayItemTile(
                item: item,
                width: 120,
                height: 40,
                color: Colors.blue,
              ),
            ),
          ),
        ),
      );
      expect(find.text('Honeycomb'), findsNothing);

      await catalogCubit.loadStored();
      await tester.pump();

      expect(find.text('Honeycomb'), findsOneWidget);
    });

    testWidgets('applies foreground decoration while dragging', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: TimelineOverlayItemTile(
              item: item,
              width: 120,
              height: 40,
              color: Colors.blue,
              isDragging: true,
            ),
          ),
        ),
      );

      final animated = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      expect(animated.foregroundDecoration, isNotNull);
    });

    group('sound waveform', () {
      StereoWaveformPainter findWaveformPainter(WidgetTester tester) {
        final painter = tester
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((c) => c.painter)
            .whereType<StereoWaveformPainter>()
            .single;
        return painter;
      }

      // The timeline sits below the clip editor, which a sound reads for the
      // video's length and whether the clips are locked to it.
      Widget buildSound(TimelineOverlayItem item, {ClipEditorBloc? clipBloc}) {
        final bloc = clipBloc ?? _MockClipEditorBloc();
        if (clipBloc == null) {
          when(() => bloc.state).thenReturn(const ClipEditorState());
        }
        return BlocProvider<ClipEditorBloc>.value(
          value: bloc,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Center(
                child: TimelineOverlayItemTile(
                  item: item,
                  width: 120,
                  height: 56,
                  color: Colors.blue,
                ),
              ),
            ),
          ),
        );
      }

      testWidgets(
        'windows the waveform to the start offset when left-trimmed',
        (tester) async {
          final soundItem = TimelineOverlayItem(
            id: 'sound-1',
            type: TimelineOverlayType.sound,
            // A left-trim that consumed 2s of the head: the visible span is
            // 4s, starting 2s into an 8s source.
            startTime: const Duration(seconds: 2),
            endTime: const Duration(seconds: 6),
            label: 'Beat',
            sourceDuration: const Duration(seconds: 8),
            startOffset: const Duration(seconds: 2),
            waveformLeftChannel: Float32List.fromList(
              List<double>.generate(64, (i) => (i % 8) / 8),
            ),
          );

          await tester.pumpWidget(buildSound(soundItem));

          final painter = findWaveformPainter(tester);
          // The full source is the mapping basis, the visible span is what's
          // shown, and the head offset scrolls the bars instead of clipping
          // the tail.
          expect(painter.audioDuration, const Duration(seconds: 8));
          expect(painter.maxDuration, const Duration(seconds: 4));
          expect(painter.startOffset, const Duration(seconds: 2));
        },
      );

      testWidgets(
        'shows the stretch of the source a sped-up sound plays',
        (tester) async {
          final soundItem = TimelineOverlayItem(
            id: 'sound-fast',
            type: TimelineOverlayType.sound,
            // 2s on the timeline at 2x plays 4s of the 8s source from 2s on.
            startTime: const Duration(seconds: 2),
            endTime: const Duration(seconds: 4),
            label: 'Beat',
            sourceDuration: const Duration(seconds: 8),
            startOffset: const Duration(seconds: 2),
            playbackSpeed: 2,
            waveformLeftChannel: Float32List.fromList(
              List<double>.generate(64, (i) => (i % 8) / 8),
            ),
          );

          await tester.pumpWidget(buildSound(soundItem));

          final painter = findWaveformPainter(tester);
          expect(painter.audioDuration, const Duration(seconds: 8));
          expect(painter.maxDuration, const Duration(seconds: 4));
          expect(painter.startOffset, const Duration(seconds: 2));
          expect(painter.playbackSpeed, 2);
        },
      );

      testWidgets(
        'falls back to zero offset when the source duration is unknown',
        (tester) async {
          final soundItem = TimelineOverlayItem(
            id: 'sound-2',
            type: TimelineOverlayType.sound,
            startTime: const Duration(seconds: 2),
            endTime: const Duration(seconds: 6),
            label: 'Beat',
            // No sourceDuration: there's no basis to resolve the offset, so
            // the painter must not scroll the head out of view.
            startOffset: const Duration(seconds: 2),
            waveformLeftChannel: Float32List.fromList(
              List<double>.generate(64, (i) => (i % 8) / 8),
            ),
          );

          await tester.pumpWidget(buildSound(soundItem));

          final painter = findWaveformPainter(tester);
          expect(painter.startOffset, Duration.zero);
          expect(painter.audioDuration, const Duration(seconds: 4));
          expect(painter.maxDuration, const Duration(seconds: 4));
        },
      );

      group('lock', () {
        final clips = [
          for (final id in ['a', 'b'])
            DivineVideoClip(
              id: id,
              video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
              duration: const Duration(seconds: 2),
              recordedAt: DateTime(2026),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
        ];
        const sound = TimelineOverlayItem(
          id: 'sound-locked',
          type: TimelineOverlayType.sound,
          startTime: Duration.zero,
          endTime: Duration(seconds: 4),
          label: 'Beat',
        );
        final l10n = lookupAppLocalizations(const Locale('en'));

        Widget buildLocked({required String soundId}) {
          final bloc = _MockClipEditorBloc();
          when(() => bloc.state).thenReturn(
            ClipEditorState(
              clips: clips,
              soundLock: ClipSoundLock(
                soundId: soundId,
                duration: const Duration(seconds: 4),
                soundEnd: const Duration(seconds: 4),
              ),
            ),
          );
          return buildSound(sound, clipBloc: bloc);
        }

        testWidgets('shows a lock on the sound the clips are locked to', (
          tester,
        ) async {
          await tester.pumpWidget(buildLocked(soundId: sound.id));

          expect(
            find.bySemanticsLabel(l10n.videoEditorSoundLockedSemanticLabel),
            findsOneWidget,
          );
        });

        testWidgets('shows no lock on another sound', (tester) async {
          await tester.pumpWidget(buildLocked(soundId: 'other-sound'));

          expect(
            find.bySemanticsLabel(l10n.videoEditorSoundLockedSemanticLabel),
            findsNothing,
          );
        });
      });

      group('fade out', () {
        late _MockClipEditorBloc clipEditorBloc;

        DivineVideoClip clip(String id, {ClipTransition? transition}) =>
            DivineVideoClip(
              id: id,
              video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
              duration: const Duration(seconds: 3),
              recordedAt: DateTime(2026),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
              transition: transition,
            );

        // Two 3 s clips joined by a dissolve (0.5 s by default) render 5.5 s.
        final dissolvedClips = [
          clip(
            'a',
            transition: const ClipTransition(
              type: ClipTransitionType.dissolve,
            ),
          ),
          clip('b'),
        ];

        TimelineOverlayItem fadingSound({required Duration endTime}) =>
            TimelineOverlayItem(
              id: 'sound-fade',
              type: TimelineOverlayType.sound,
              startTime: Duration.zero,
              endTime: endTime,
              label: 'Beat',
              sourceDuration: const Duration(seconds: 8),
              fadeOut: const Duration(seconds: 1),
              waveformLeftChannel: Float32List.fromList(
                List<double>.filled(64, 0.5),
              ),
            );

        setUp(() {
          clipEditorBloc = _MockClipEditorBloc();
          when(
            () => clipEditorBloc.state,
          ).thenReturn(ClipEditorState(clips: dissolvedClips));
        });

        Widget buildFading(TimelineOverlayItem item) =>
            buildSound(item, clipBloc: clipEditorBloc);

        testWidgets(
          'ends the ramp where the rendered video cuts the sound short',
          (tester) async {
            await tester.pumpWidget(
              buildFading(fadingSound(endTime: const Duration(seconds: 6))),
            );

            final painter = findWaveformPainter(tester);
            expect(painter.fadeOut, const Duration(seconds: 1));
            expect(painter.maxDuration, const Duration(seconds: 6));
            expect(
              painter.audibleDuration,
              const Duration(milliseconds: 5500),
            );
          },
        );

        testWidgets('ends the ramp at the sound end inside the video', (
          tester,
        ) async {
          await tester.pumpWidget(
            buildFading(fadingSound(endTime: const Duration(seconds: 5))),
          );

          final painter = findWaveformPainter(tester);
          expect(painter.fadeOut, const Duration(seconds: 1));
          expect(painter.audibleDuration, isNull);
        });
      });
    });

    group('_StickerPreview', () {
      WidgetLayer buildStickerLayer({Map<String, dynamic>? meta}) {
        return WidgetLayer(
          width: 40,
          widget: const SizedBox(width: 40, height: 40),
          meta: meta,
        );
      }

      testWidgets('shows layerName from valid sticker meta', (tester) async {
        const sticker = StickerData.asset(
          'assets/stickers/test.png',
          description: LocalizedText({'en': 'Test sticker'}),
          tags: ['test'],
          packData: StickerPackData.fallback,
        );
        final stickerItem = TimelineOverlayItem(
          id: 'sticker-1',
          type: TimelineOverlayType.layer,
          startTime: Duration.zero,
          endTime: const Duration(seconds: 3),
          label: 'Fallback Label',
          layer: buildStickerLayer(meta: sticker.toJson()),
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: TimelineOverlayItemTile(
                item: stickerItem,
                width: 120,
                height: 40,
                color: Colors.blue,
              ),
            ),
          ),
        );

        final element = tester.element(find.byType(TimelineOverlayItemTile));
        final l10n = AppLocalizations.of(element);
        final locale = Localizations.localeOf(element).languageCode;
        expect(
          find.text(
            sticker.layerName(
              locale,
              packDisplayName: l10n.videoEditorStickersDivineOriginals,
            ),
          ),
          findsOneWidget,
        );
        expect(find.text('Fallback Label'), findsNothing);
      });

      testWidgets('names the pack of a supporter sticker only once', (
        tester,
      ) async {
        const sticker = StickerData.asset(
          'assets/divine_stickers/miso_love.webp',
          description: LocalizedText({'en': 'Miso · Love'}),
          tags: ['miso'],
          packData: StickerPackData(packId: 'miso', packName: 'Miso'),
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: TimelineOverlayItemTile(
                item: TimelineOverlayItem(
                  id: 'sticker-1',
                  type: TimelineOverlayType.layer,
                  startTime: Duration.zero,
                  endTime: const Duration(seconds: 3),
                  label: 'Fallback Label',
                  layer: buildStickerLayer(meta: sticker.toJson()),
                ),
                width: 120,
                height: 40,
                color: Colors.blue,
              ),
            ),
          ),
        );

        expect(find.text('Miso · Love'), findsOneWidget);
      });

      testWidgets('names an audio visualizer with its icon instead of '
          'mounting it', (tester) async {
        final visualizerItem = TimelineOverlayItem(
          id: 'visualizer-1',
          type: TimelineOverlayType.layer,
          startTime: Duration.zero,
          endTime: const Duration(seconds: 3),
          label: 'Visualizer',
          layer: buildStickerLayer(
            meta: const AudioVisualizerLayerData().toMeta(),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: TimelineOverlayItemTile(
                item: visualizerItem,
                width: 120,
                height: 40,
                color: Colors.blue,
              ),
            ),
          ),
        );

        final l10n = AppLocalizations.of(
          tester.element(find.byType(TimelineOverlayItemTile)),
        );
        expect(
          find.text(l10n.videoEditorAudioVisualizerLabel),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (widget) => widget is DivineIcon && widget.icon == .equalizer,
          ),
          findsOneWidget,
        );
        // The layer's own widget repaints with the playhead; the bar shows
        // its name instead.
        expect(
          find.byWidgetPredicate(
            (widget) => widget is SizedBox && widget.width == 40,
          ),
          findsNothing,
        );
      });

      testWidgets('names a combined sticker by how many it holds', (
        tester,
      ) async {
        StickerGroupChild child(String name) => StickerGroupChild(
          sticker: StickerData(
            assetPath: 'assets/stickers/$name.png',
            description: LocalizedText.single(name),
            tags: const [],
            packData: StickerPackData.fallback,
          ),
          center: const Offset(10, 10),
          size: const Size(20, 20),
        );
        final group = StickerGroupData(
          size: const Size(40, 20),
          children: [child('a'), child('b'), child('c')],
        );
        final groupItem = TimelineOverlayItem(
          id: 'group-1',
          type: TimelineOverlayType.layer,
          startTime: Duration.zero,
          endTime: const Duration(seconds: 3),
          label: 'Sticker',
          layer: buildStickerLayer(meta: group.toMeta()),
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: TimelineOverlayItemTile(
                item: groupItem,
                width: 120,
                height: 40,
                color: Colors.blue,
              ),
            ),
          ),
        );

        final l10n = AppLocalizations.of(
          tester.element(find.byType(TimelineOverlayItemTile)),
        );
        expect(find.text(l10n.videoEditorStickerGroupLabel(3)), findsOneWidget);
        expect(find.text('Sticker'), findsNothing);
      });

      testWidgets(
        'falls back to item.label when WidgetLayer meta is malformed',
        (tester) async {
          final stickerItem = TimelineOverlayItem(
            id: 'sticker-2',
            type: TimelineOverlayType.layer,
            startTime: Duration.zero,
            endTime: const Duration(seconds: 3),
            label: 'Fallback Label',
            layer: buildStickerLayer(
              meta: {'not': 'sticker', 'shaped': true},
            ),
          );

          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: TimelineOverlayItemTile(
                  item: stickerItem,
                  width: 120,
                  height: 40,
                  color: Colors.blue,
                ),
              ),
            ),
          );

          expect(find.text('Fallback Label'), findsOneWidget);
        },
      );
    });

    group('_PaintPreview', () {
      PaintLayer buildPaintLayer(int strokeCount) => PaintLayer(
        rawSize: const Size(10, 10),
        opacity: 1,
        items: [
          for (var i = 0; i < strokeCount; i++)
            PaintedModel(
              mode: PaintMode.freeStyle,
              offsets: const [Offset.zero, Offset(10, 10)],
              erasedOffsets: const [],
              color: const Color(0xFFFF0000),
              strokeWidth: 6,
              opacity: 1,
            ),
        ],
      );

      int drawPaintItemCount(WidgetTester tester) => tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .where((paint) => paint.painter is DrawPaintItem)
          .length;

      Widget buildTile(PaintLayer layer) => MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TimelineOverlayItemTile(
            item: TimelineOverlayItem(
              id: 'draw-1',
              type: TimelineOverlayType.layer,
              startTime: Duration.zero,
              endTime: const Duration(seconds: 3),
              layer: layer,
            ),
            width: 120,
            height: 40,
            color: Colors.blue,
          ),
        ),
      );

      testWidgets('renders one painter per stroke for a merged layer', (
        tester,
      ) async {
        await tester.pumpWidget(buildTile(buildPaintLayer(3)));

        expect(drawPaintItemCount(tester), 3);
      });

      testWidgets('renders a single painter for a one-stroke layer', (
        tester,
      ) async {
        await tester.pumpWidget(buildTile(buildPaintLayer(1)));

        expect(drawPaintItemCount(tester), 1);
      });

      for (final mode in [PaintMode.blur, PaintMode.pixelate]) {
        testWidgets('names a ${mode.name} area instead of painting it', (
          tester,
        ) async {
          // The paint preview throws for a censor area, which has no stroke.
          final layer = PaintLayer(
            rawSize: const Size(10, 10),
            opacity: 1,
            item: PaintedModel(
              mode: mode,
              offsets: const [Offset.zero, Offset(10, 10)],
              erasedOffsets: const [],
              color: const Color(0xFFFF0000),
              strokeWidth: 1,
              opacity: 1,
            ),
          );

          await tester.pumpWidget(buildTile(layer));

          expect(tester.takeException(), isNull);
          expect(drawPaintItemCount(tester), 0);
          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(
            find.text(
              mode == PaintMode.blur
                  ? l10n.videoEditorBlurLabel
                  : l10n.videoEditorEffectPixelate,
            ),
            findsOneWidget,
          );
        });
      }
    });

    group('text tile', () {
      Widget buildTile(TextLayer layer, {ThemeData? theme}) => MaterialApp(
        theme: theme,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TimelineOverlayItemTile(
            item: TimelineOverlayItem(
              id: 'text-1',
              type: TimelineOverlayType.layer,
              startTime: Duration.zero,
              endTime: const Duration(seconds: 3),
              label: 'Hello',
              layer: layer,
            ),
            width: 120,
            height: 40,
            color: Colors.blue,
          ),
        ),
      );

      Color? tileBackground(WidgetTester tester) {
        final box = tester.widget<DecoratedBox>(
          find
              .ancestor(
                of: find.text('Hello'),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        return (box.decoration as BoxDecoration).color;
      }

      TextLayer textWithoutBackground(Color color) => TextLayer(
        text: 'Hello',
        color: color,
        background: Colors.transparent,
      );

      testWidgets('puts dark text without a background on a white tile', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildTile(textWithoutBackground(const Color(0xFF212121))),
        );

        expect(tileBackground(tester), equals(VineTheme.whiteText));
      });

      testWidgets('keeps a mid-tone that reads on the dark timeline clear', (
        tester,
      ) async {
        // Brand green reads at 9:1 on the dark timeline but at 2.2:1 on white.
        await tester.pumpWidget(
          buildTile(textWithoutBackground(const Color(0xFF27C58B))),
        );

        expect(tileBackground(tester), equals(VineTheme.transparent));
      });

      testWidgets('puts light text on a dark tile in Light appearance', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildTile(
            textWithoutBackground(const Color(0xFFF9F7F6)),
            theme: VineTheme.lightTheme,
          ),
        );

        expect(tileBackground(tester), equals(VineTheme.onPrimaryButton));
      });

      testWidgets('keeps the background the text was given', (tester) async {
        const yellow = Color(0xFFFFEB3B);
        await tester.pumpWidget(
          buildTile(
            TextLayer(
              text: 'Hello',
              color: const Color(0xFF212121),
              background: yellow,
            ),
          ),
        );

        expect(tileBackground(tester), equals(yellow));
      });
    });

    group('multi-select overlay', () {
      Finder checkBadge() => find.byWidgetPredicate(
        (widget) => widget is DivineIcon && widget.icon == DivineIconName.check,
      );

      Widget buildTile(OverlayMultiSelectState state) => MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TimelineOverlayItemTile(
            item: item,
            width: 120,
            height: 40,
            color: Colors.blue,
            multiSelectState: state,
          ),
        ),
      );

      testWidgets('shows a check badge when selected', (tester) async {
        await tester.pumpWidget(buildTile(OverlayMultiSelectState.selected));

        expect(checkBadge(), findsOneWidget);
      });

      testWidgets('shows no check badge when unselected', (tester) async {
        await tester.pumpWidget(buildTile(OverlayMultiSelectState.unselected));

        expect(checkBadge(), findsNothing);
      });

      testWidgets('shows no check badge when not multi-selecting', (
        tester,
      ) async {
        await tester.pumpWidget(buildTile(OverlayMultiSelectState.none));

        expect(checkBadge(), findsNothing);
      });
    });
  });
}
