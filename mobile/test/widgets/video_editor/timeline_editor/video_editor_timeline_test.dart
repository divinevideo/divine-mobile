// ABOUTME: Widget tests for VideoEditorTimeline.
// ABOUTME: Validates timeline rendering, scroll content, playhead, and empty state.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/filter_editor/video_editor_filter_bloc.dart';
import 'package:openvine/blocs/video_editor/loop_suggestion/loop_suggestion_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/style_clipboard/style_clipboard_cubit.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/constants/video_editor_timeline_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/timeline_overlay_item.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_timeline_controls.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_timeline_layer_multi_select_controls.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/strips/video_editor_timeline_clip_strip.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/strips/video_editor_timeline_overlay_strip.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/video_editor_timeline.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/video_editor_timeline_body.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/video_editor_timeline_geometry.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/video_editor_timeline_header.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/video_editor_timeline_interactive_body.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/video_editor_timeline_playhead.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/video_editor_timeline_rules_indicator.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../../helpers/video_editor/loop_repair.dart';

class _MockProVideoEditor extends ProVideoEditor {
  @override
  Stream<dynamic> initializeStream() => const Stream.empty();

  @override
  Future<List<Uint8List>> getThumbnails(
    ThumbnailConfigs configs, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    return List.filled(configs.timestamps.length, Uint8List(0));
  }

  @override
  Future<VideoMetadata> getMetadata(
    EditorVideo value, {
    bool checkStreamingOptimization = false,
    NativeLogLevel? nativeLogLevel,
  }) async {
    return VideoMetadata(
      duration: const Duration(seconds: 5),
      extension: 'mp4',
      fileSize: 1024000,
      resolution: const Size(1920, 1080),
      rotation: 0,
      bitrate: 3000000,
    );
  }
}

class _MockVideoEditorMainBloc
    extends MockBloc<VideoEditorMainEvent, VideoEditorMainState>
    implements VideoEditorMainBloc {}

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

class _MockTimelineOverlayBloc
    extends MockBloc<TimelineOverlayEvent, TimelineOverlayState>
    implements TimelineOverlayBloc {}

class _MockVideoEditorFilterBloc
    extends MockBloc<VideoEditorFilterEvent, VideoEditorFilterState>
    implements VideoEditorFilterBloc {}

class _MockProImageEditorState extends Mock implements ProImageEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockProImageEditorState';
}

class _MockStateManager extends Mock implements StateManager {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(VideoEditorTimelineScaffold, () {
    late _MockVideoEditorMainBloc mockMainBloc;
    late _MockClipEditorBloc mockClipBloc;
    late _MockTimelineOverlayBloc mockOverlayBloc;
    late _MockVideoEditorFilterBloc mockFilterBloc;
    late ProVideoEditor originalProVideoEditor;

    setUpAll(() {
      registerFallbackValue(const VideoEditorSeekRequested(Duration.zero));
    });

    setUp(() {
      originalProVideoEditor = ProVideoEditor.instance;
      ProVideoEditor.instance = _MockProVideoEditor();

      mockMainBloc = _MockVideoEditorMainBloc();
      mockClipBloc = _MockClipEditorBloc();
      mockOverlayBloc = _MockTimelineOverlayBloc();
      mockFilterBloc = _MockVideoEditorFilterBloc();

      when(() => mockMainBloc.state).thenReturn(const VideoEditorMainState());
      when(
        () => mockMainBloc.stream,
      ).thenAnswer((_) => const Stream<VideoEditorMainState>.empty());
      when(() => mockClipBloc.state).thenReturn(const ClipEditorState());
      when(
        () => mockClipBloc.stream,
      ).thenAnswer((_) => const Stream<ClipEditorState>.empty());
      when(
        () => mockOverlayBloc.state,
      ).thenReturn(const TimelineOverlayState());
      when(
        () => mockOverlayBloc.stream,
      ).thenAnswer((_) => const Stream<TimelineOverlayState>.empty());
      when(
        () => mockFilterBloc.state,
      ).thenReturn(const VideoEditorFilterState());
      when(
        () => mockFilterBloc.stream,
      ).thenAnswer((_) => const Stream<VideoEditorFilterState>.empty());
    });

    tearDown(() {
      ProVideoEditor.instance = originalProVideoEditor;
    });

    Widget buildWidget({
      VideoEditorMainBloc? mainBloc,
      VideoEditorMainState? mainState,
      ClipEditorState? clipState,
      ProImageEditorState? editor,
      LoopSuggestionCubit? loopCubit,
      TimelineOverlayBloc? overlayBloc,
      double textScale = 1,
      double? width,
      double? sideHeight,
    }) {
      if (mainState != null) {
        when(() => mockMainBloc.state).thenReturn(mainState);
      }
      if (clipState != null) {
        when(() => mockClipBloc.state).thenReturn(clipState);
      }

      return ProviderScope(
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: VideoEditorScope(
              editorKey: GlobalKey<ProImageEditorState>(),
              editorOverride: editor,
              removeAreaKey: GlobalKey(),
              originalClipAspectRatio: 9 / 16,
              bodySizeNotifier: ValueNotifier(const Size(400, 600)),
              zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
              playTimeNotifier: ValueNotifier(Duration.zero),
              playheadAdvancingNotifier: ValueNotifier<bool>(false),
              fromLibrary: false,
              onOpenCamera: () {},
              onOpenClipsEditor: () {},
              onAddStickers: () {},
              onOpenMusicLibrary: () {},
              onOpenVoiceOver: () {},
              onOpenCaptions: () {},
              onOpenEffects: () {},
              onAddEditTextLayer: ([layer]) async => null,
              child: MultiBlocProvider(
                providers: [
                  BlocProvider<VideoEditorMainBloc>.value(
                    value: mainBloc ?? mockMainBloc,
                  ),
                  BlocProvider<ClipEditorBloc>.value(value: mockClipBloc),
                  BlocProvider<TimelineOverlayBloc>.value(
                    value: overlayBloc ?? mockOverlayBloc,
                  ),
                  BlocProvider<VideoEditorFilterBloc>.value(
                    value: mockFilterBloc,
                  ),
                  BlocProvider(create: (_) => StyleClipboardCubit()),
                  if (loopCubit == null)
                    BlocProvider(
                      create: (_) => LoopSuggestionCubit(
                        repository: noMatchLoopRepository(),
                      ),
                    )
                  else
                    BlocProvider.value(value: loopCubit),
                ],

                // Beside the preview of a wide window the timeline is
                // narrower than the screen.
                child: width == null
                    ? const VideoEditorTimelineScaffold()
                    : Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: SizedBox(
                          width: width,
                          height: sideHeight,
                          child: VideoEditorTimelineScaffold(
                            fillHeight: sideHeight != null,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      );
    }

    /// The timeline's horizontal scroll view.
    Finder timelineScrollView() => find.ancestor(
      of: find.byType(VideoEditorTimelineBody),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is SingleChildScrollView &&
            widget.scrollDirection == Axis.horizontal,
      ),
    );

    group('empty state', () {
      testWidgets('renders $SizedBox when clips are empty', (tester) async {
        await tester.pumpWidget(
          buildWidget(clipState: const ClipEditorState()),
        );

        // Should shrink — no header, no strip, no playhead
        expect(find.byType(VideoEditorTimelineHeader), findsNothing);
        expect(find.byType(VideoEditorTimelineClipStrip), findsNothing);
      });
    });

    group('renders', () {
      testWidgets('fits a sound track label in its row at the largest text '
          'size', (tester) async {
        final clip = _createTestClip(id: 'a', seconds: 3);
        whenListen(
          mockClipBloc,
          const Stream<ClipEditorState>.empty(),
          initialState: ClipEditorState(clips: [clip]),
        );
        final overlay = TimelineOverlayBloc();
        addTearDown(overlay.close);
        overlay.add(
          TimelineOverlayItemsUpdate(
            layers: const [],
            filters: const [],
            audioTracks: [
              AudioEvent(
                id: 'sound',
                pubkey: 'bundled',
                createdAt: 0,
                title: 'Sound',
                url: 'asset://sounds/loop.mp3',
                duration: 3,
                endTime: const Duration(seconds: 3),
              ),
            ],
            totalVideoDuration: const Duration(seconds: 3),
          ),
        );

        await tester.pumpWidget(
          buildWidget(overlayBloc: overlay, textScale: 3.12),
        );
        await tester.pump();

        expect(find.text('Sound'), findsOneWidget);
        // The row has a fixed height; a label growing past it overflows.
        expect(tester.takeException(), isNull);
      });

      testWidgets(
        'a cancelled loop preview preserves sounds and markers beyond its end',
        (
          tester,
        ) async {
          const s = Duration(seconds: 1);
          final clip = _createTestClip(id: 'a', seconds: 3);
          final states = StreamController<ClipEditorState>.broadcast();
          addTearDown(states.close);
          whenListen(
            mockClipBloc,
            states.stream,
            initialState: ClipEditorState(clips: [clip]),
          );
          final overlay = TimelineOverlayBloc();
          addTearDown(overlay.close);
          final cubit = pendingLoopCubit();
          addTearDown(cubit.close);
          overlay.add(
            TimelineOverlayItemsUpdate(
              layers: const [],
              filters: const [],
              audioTracks: [
                AudioEvent(
                  id: 'sound',
                  pubkey: 'bundled',
                  createdAt: 0,
                  url: 'asset://sounds/loop.mp3',
                  duration: 3,
                  startTime: const Duration(milliseconds: 2700),
                  endTime: s * 3,
                ),
              ],
              totalVideoDuration: s * 3,
              timelineMarkers: const [
                Duration(milliseconds: 2700),
                Duration(milliseconds: 2900),
              ],
            ),
          );
          await tester.pumpWidget(
            buildWidget(loopCubit: cubit, overlayBloc: overlay),
          );
          await tester.pump();
          expect(
            overlay.state.items.where(
              (item) => item.type == TimelineOverlayType.sound,
            ),
            hasLength(1),
          );
          expect(overlay.state.timelineMarkers, const [
            Duration(milliseconds: 2700),
            Duration(milliseconds: 2900),
          ]);

          beginPendingLoop(cubit, [clip]);
          await tester.pump();
          // An in-flight correction never previews an unverified replacement.
          states.add(ClipEditorState(clips: [clip]));
          await tester.pump();
          expect(
            overlay.state.items.where(
              (item) => item.type == TimelineOverlayType.sound,
            ),
            hasLength(1),
          );
          expect(overlay.state.timelineMarkers, const [
            Duration(milliseconds: 2700),
            Duration(milliseconds: 2900),
          ]);

          await cubit.cancel();
          states.add(ClipEditorState(clips: [clip]));
          await tester.pump();
          expect(
            overlay.state.items.where(
              (item) => item.type == TimelineOverlayType.sound,
            ),
            hasLength(1),
          );
          expect(overlay.state.timelineMarkers, const [
            Duration(milliseconds: 2700),
            Duration(milliseconds: 2900),
          ]);
        },
      );

      testWidgets('blocks timeline edits while repairing the loop', (
        tester,
      ) async {
        final clip = _createTestClip(id: 'a', seconds: 5);
        final cubit = pendingLoopCubit();
        addTearDown(cubit.close);
        beginPendingLoop(cubit, [clip]);
        await tester.pumpWidget(
          buildWidget(
            clipState: ClipEditorState(clips: [clip]),
            loopCubit: cubit,
          ),
        );
        await tester.pump();
        final tile = find.byKey(const ValueKey('a'));
        final point = tester.getTopLeft(tile) + const Offset(30, 20);

        await tester.tapAt(point);
        await tester.pump();
        verifyNever(() => mockClipBloc.add(const ClipEditorEditingToggled()));
        expect(find.text('Keep'), findsNothing);

        // The same gesture works once the pending preview is dismissed.
        await cubit.cancel();
        await tester.pumpAndSettle();
        await tester.tapAt(point);
        await tester.pump();
        verify(() => mockClipBloc.add(const ClipEditorEditingToggled()))
            .called(1);
      });

      testWidgets('renders timeline with clips', (tester) async {
        final clips = [
          _createTestClip(id: 'clip1', seconds: 3),
          _createTestClip(id: 'clip2', seconds: 5),
        ];

        await tester.pumpWidget(
          buildWidget(clipState: ClipEditorState(clips: clips)),
        );

        expect(find.byType(VideoEditorTimelineScaffold), findsOneWidget);
      });

      testWidgets('renders $VideoEditorTimelineHeader', (tester) async {
        final clips = [_createTestClip(id: 'a')];

        await tester.pumpWidget(
          buildWidget(clipState: ClipEditorState(clips: clips)),
        );

        expect(find.byType(VideoEditorTimelineHeader), findsOneWidget);
      });

      testWidgets('renders $VideoEditorTimelinePlayhead', (tester) async {
        final clips = [_createTestClip(id: 'a')];

        await tester.pumpWidget(
          buildWidget(clipState: ClipEditorState(clips: clips)),
        );

        expect(find.byType(VideoEditorTimelinePlayhead), findsOneWidget);
      });

      testWidgets('renders $VideoEditorTimelineRulesIndicator', (tester) async {
        final clips = [_createTestClip(id: 'a')];

        await tester.pumpWidget(
          buildWidget(clipState: ClipEditorState(clips: clips)),
        );

        expect(find.byType(VideoEditorTimelineRulesIndicator), findsOneWidget);
      });

      testWidgets(
        'a short side panel keeps Timeline and the original strip reachable',
        (tester) async {
          final main = VideoEditorMainBloc(startWithQuickTools: true);
          addTearDown(main.close);
          await tester.pumpWidget(
            buildWidget(
              mainBloc: main,
              clipState: ClipEditorState(clips: [_createTestClip(id: 'a')]),
              width: 460,
              sideHeight: 250,
              textScale: 2,
            ),
          );
          final strip = find.byType(VideoEditorTimelineClipStrip);
          final original = tester.state(strip);
          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(tester.takeException(), isNull);
          await tester.tap(find.text(l10n.videoEditorTimelineLabel));
          await tester.pumpAndSettle();
          expect(tester.state(strip), same(original));
          expect(find.text(l10n.videoActionEdit), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'Timeline expands the same reorderable strip on a narrow phone',
        (tester) async {
          final main = VideoEditorMainBloc(startWithQuickTools: true);
          addTearDown(main.close);
          final clips = [_createTestClip(id: 'a'), _createTestClip(id: 'b')];
          await tester.pumpWidget(
            buildWidget(
              mainBloc: main,
              clipState: ClipEditorState(clips: clips),
              width: 320,
              textScale: 2,
            ),
          );
          final strip = find.byType(VideoEditorTimelineClipStrip);
          final original = tester.state(strip);
          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(
            tester.widget<VideoEditorTimelineClipStrip>(strip).onReorder,
            isNotNull,
          );
          expect(find.text(l10n.videoActionEdit), findsNothing);
          for (final label in [
            l10n.videoEditorLibraryLabel,
            l10n.videoEditorTextLabel,
            l10n.videoEditorFilterLabel,
            l10n.videoEditorStickers,
            l10n.videoEditorTimelineLabel,
          ]) {
            expect(find.text(label).hitTestable(), findsOneWidget);
            expect(
              tester.getTopLeft(find.text(label)).dy,
              greaterThan(tester.getBottomLeft(strip).dy),
            );
          }
          await tester.tap(find.text(l10n.videoEditorTimelineLabel));
          await tester.pumpAndSettle();
          expect(main.state.isQuickEdit, isFalse);
          expect(tester.state(strip), same(original));
          expect(find.text(l10n.videoEditorTimelineLabel), findsNothing);
          expect(find.text(l10n.videoActionEdit), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'layer multi-select keeps full tracks and controls in quick mode',
        (tester) async {
          final main = VideoEditorMainBloc(startWithQuickTools: true);
          final overlay = TimelineOverlayBloc();
          addTearDown(main.close);
          addTearDown(overlay.close);
          final layerA = TextLayer(text: 'A');
          final layerB = TextLayer(text: 'B');
          overlay.add(
            TimelineOverlayItemsUpdate(
              layers: [layerA, layerB],
              filters: const [],
              audioTracks: const [],
              totalVideoDuration: const Duration(seconds: 5),
            ),
          );
          await tester.pumpWidget(
            buildWidget(
              mainBloc: main,
              overlayBloc: overlay,
              clipState: ClipEditorState(clips: [_createTestClip(id: 'a')]),
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.videoEditorTimelineLabel), findsOneWidget);

          overlay.add(TimelineOverlayLayerMultiSelectStarted(layerA.id));
          await tester.pumpAndSettle();

          expect(find.text(l10n.videoEditorTimelineLabel), findsNothing);
          expect(
            find.byType(TimelineLayerMultiSelectControls),
            findsOneWidget,
          );
          expect(
            tester.getSize(find.byType(AnimatedContainer).first).height,
            TimelineConstants.height,
          );

          overlay.add(const TimelineOverlayLayerMultiSelectCancelled());
          await tester.pumpAndSettle();

          expect(find.text(l10n.videoEditorTimelineLabel), findsOneWidget);
        },
      );

      testWidgets(
        'dragging an overlay strip keeps full timeline height in quick mode',
        (tester) async {
          final main = VideoEditorMainBloc(startWithQuickTools: true);
          final overlay = TimelineOverlayBloc();
          addTearDown(main.close);
          addTearDown(overlay.close);
          final layer = TextLayer(text: 'Drag me');
          overlay.add(
            TimelineOverlayItemsUpdate(
              layers: [layer],
              filters: const [],
              audioTracks: const [],
              totalVideoDuration: const Duration(seconds: 5),
            ),
          );
          await tester.pumpWidget(
            buildWidget(
              mainBloc: main,
              overlayBloc: overlay,
              clipState: ClipEditorState(clips: [_createTestClip(id: 'a')]),
            ),
          );
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));

          overlay
            ..add(TimelineOverlayItemSelected(layer.id))
            ..add(const TimelineOverlayItemSelected(null))
            ..add(TimelineOverlayDragStarted(layer.id));
          await tester.pumpAndSettle();

          expect(find.text(l10n.videoEditorTimelineLabel), findsNothing);
          expect(
            tester.getSize(find.byType(AnimatedContainer).first).height,
            TimelineConstants.height,
          );

          overlay.add(const TimelineOverlayDragEnded());
          await tester.pumpAndSettle();

          expect(find.text(l10n.videoEditorTimelineLabel), findsOneWidget);
        },
      );

      testWidgets('renders $VideoEditorTimelineClipStrip', (tester) async {
        final clips = [_createTestClip(id: 'a')];

        await tester.pumpWidget(
          buildWidget(clipState: ClipEditorState(clips: clips)),
        );

        expect(find.byType(VideoEditorTimelineClipStrip), findsOneWidget);
      });

      testWidgets('does not show controls when not editing', (tester) async {
        final clips = [_createTestClip(id: 'a')];

        await tester.pumpWidget(
          buildWidget(clipState: ClipEditorState(clips: clips)),
        );

        expect(find.text('Done'), findsNothing);
      });
    });

    group('playhead visibility', () {
      testWidgets('playhead is visible when not reordering', (tester) async {
        final clips = [_createTestClip(id: 'a')];

        await tester.pumpWidget(
          buildWidget(
            mainState: const VideoEditorMainState(),
            clipState: ClipEditorState(clips: clips),
          ),
        );

        final opacity = tester.widget<AnimatedOpacity>(
          find.byWidgetPredicate(
            (widget) =>
                widget is AnimatedOpacity && widget.child is IgnorePointer,
          ),
        );
        expect(opacity.opacity, equals(1.0));
      });

      testWidgets('playhead is hidden when reordering', (tester) async {
        final clips = [_createTestClip(id: 'a')];

        await tester.pumpWidget(
          buildWidget(
            mainState: const VideoEditorMainState(isReordering: true),
            clipState: ClipEditorState(clips: clips),
          ),
        );

        final opacity = tester.widget<AnimatedOpacity>(
          find.byWidgetPredicate(
            (widget) =>
                widget is AnimatedOpacity && widget.child is IgnorePointer,
          ),
        );
        expect(opacity.opacity, equals(0.0));
      });
    });

    group('ruler visibility', () {
      testWidgets('ruler fades out when reordering', (tester) async {
        final clips = [
          _createTestClip(id: 'a'),
          _createTestClip(id: 'b', seconds: 3),
        ];

        await tester.pumpWidget(
          buildWidget(
            mainState: const VideoEditorMainState(isReordering: true),
            clipState: ClipEditorState(clips: clips),
          ),
        );

        final opacity = tester.widget<AnimatedOpacity>(
          find.ancestor(
            of: find.byType(VideoEditorTimelineRulesIndicator),
            matching: find.byType(AnimatedOpacity),
          ),
        );
        expect(opacity.opacity, equals(0.0));
      });

      testWidgets('ruler is visible when not reordering', (tester) async {
        final clips = [_createTestClip(id: 'a')];

        await tester.pumpWidget(
          buildWidget(
            mainState: const VideoEditorMainState(),
            clipState: ClipEditorState(clips: clips),
          ),
        );

        final opacity = tester.widget<AnimatedOpacity>(
          find.ancestor(
            of: find.byType(VideoEditorTimelineRulesIndicator),
            matching: find.byType(AnimatedOpacity),
          ),
        );
        expect(opacity.opacity, equals(1.0));
      });
    });

    group('accessibility', () {
      testWidgets('has Video timeline semantics label', (tester) async {
        final clips = [_createTestClip(id: 'a')];

        await tester.pumpWidget(
          buildWidget(clipState: ClipEditorState(clips: clips)),
        );

        expect(find.bySemanticsLabel('Video timeline'), findsOneWidget);
      });
    });

    group('scrollable content', () {
      testWidgets('uses horizontal SingleChildScrollView', (tester) async {
        final clips = [_createTestClip(id: 'a')];

        await tester.pumpWidget(
          buildWidget(clipState: ClipEditorState(clips: clips)),
        );

        expect(find.byType(SingleChildScrollView), findsWidgets);
      });

      testWidgets('centres the playhead on its own width, not the screen', (
        tester,
      ) async {
        final clips = [_createTestClip(id: 'a')];

        await tester.pumpWidget(
          buildWidget(clipState: ClipEditorState(clips: clips), width: 300),
        );

        // Half the timeline's width on each side lets the start and the end
        // of the composition scroll under the playhead in its middle.
        expect(
          tester
              .widget<VideoEditorTimelineBody>(
                find.byType(VideoEditorTimelineBody),
              )
              .scrollPadding,
          equals(150),
        );
      });
    });

    group('playhead follow', () {
      double scrollOffset(WidgetTester tester) => tester
          .widget<SingleChildScrollView>(timelineScrollView())
          .controller!
          .offset;

      /// Mounts the timeline over one clip of [duration] and publishes one
      /// playback position, returning the scroll offset right after the
      /// frame that received it and after the glide would have ended.
      Future<(double, double)> followTo(
        WidgetTester tester, {
        required DivineVideoClip clip,
        required Duration position,
        required bool isShortLoop,
        bool isEditingClipMotion = false,
        bool isEditingCaptions = false,
        bool isPlaying = false,
      }) async {
        final isCovered = isEditingClipMotion || isEditingCaptions;
        final states = StreamController<VideoEditorMainState>.broadcast();
        addTearDown(states.close);
        whenListen(
          mockMainBloc,
          states.stream,
          initialState: const VideoEditorMainState(),
        );
        await tester.pumpWidget(
          buildWidget(clipState: ClipEditorState(clips: [clip])),
        );

        final playTime = VideoEditorScope.of(
          tester.element(find.byType(VideoEditorTimelineScaffold)),
        ).playTimeNotifier;
        if (isCovered) {
          playTime.value = position;
        }

        states.add(
          VideoEditorMainState(
            currentPosition: position,
            isShortLoop: isShortLoop,
            isEditingClipMotion: isEditingClipMotion,
            openSubEditor: isEditingCaptions ? .captions : null,
            isPlaying: isPlaying,
          ),
        );
        await tester.pump();
        final onArrival = scrollOffset(tester);
        await tester.pump(const Duration(milliseconds: 100));
        if (isCovered) {
          expect(playTime.value, position);
        }
        await tester.pump(const Duration(milliseconds: 200));
        if (isCovered) {
          expect(playTime.value, position);
        }
        return (onArrival, scrollOffset(tester));
      }

      testWidgets('glides to the position on a loop long enough to '
          'follow', (tester) async {
        final (onArrival, settled) = await followTo(
          tester,
          clip: _createTestClip(id: 'a', seconds: 6),
          position: const Duration(seconds: 2),
          isShortLoop: false,
        );

        expect(settled, greaterThan(0));
        expect(onArrival, lessThan(settled));
      });

      testWidgets('jumps to the position while playing', (tester) async {
        // Playback moves the position once per frame of the video; a glide
        // between two of them would ask for a frame on every refresh.
        final (onArrival, settled) = await followTo(
          tester,
          clip: _createTestClip(id: 'a', seconds: 6),
          position: const Duration(seconds: 2),
          isShortLoop: false,
          isPlaying: true,
        );

        expect(settled, greaterThan(0));
        expect(onArrival, settled);
      });

      testWidgets('jumps to the position on a short loop', (tester) async {
        // 130ms of clip is over before a 200ms glide is: the next position
        // would arrive with the timeline still heading for the last one.
        final (onArrival, settled) = await followTo(
          tester,
          clip: _createTestClip(id: 'a', seconds: 0, milliseconds: 130),
          position: const Duration(milliseconds: 100),
          isShortLoop: true,
        );

        expect(settled, greaterThan(0));
        expect(onArrival, settled);
      });

      testWidgets('jumps while the clip motion editor hides it', (
        tester,
      ) async {
        // Its scroll drives the paused play time, and the motion editor's
        // own scrubber already put the play time on the position.
        final (onArrival, settled) = await followTo(
          tester,
          clip: _createTestClip(id: 'a', seconds: 6),
          position: const Duration(seconds: 2),
          isShortLoop: false,
          isEditingClipMotion: true,
        );

        expect(settled, greaterThan(0));
        expect(onArrival, settled);
      });

      testWidgets('jumps while the captions editor covers it', (tester) async {
        // Gliding there ran the play time back through every caption between
        // the old position and the new one.
        final (onArrival, settled) = await followTo(
          tester,
          clip: _createTestClip(id: 'a', seconds: 6),
          position: const Duration(seconds: 2),
          isShortLoop: false,
          isEditingCaptions: true,
        );

        expect(settled, greaterThan(0));
        expect(onArrival, settled);
      });

      testWidgets(
        'a hidden wrapped timeline cannot overwrite the tool source time',
        (tester) async {
          await followTo(
            tester,
            clip: _createTestClip(id: 'wrapped', seconds: 4).copyWith(
              transition: const ClipTransition(
                type: ClipTransitionType.dissolve,
              ),
            ),
            position: const Duration(milliseconds: 3800),
            isShortLoop: false,
            isEditingClipMotion: true,
          );
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('jumps when a seam makes the player loop short', (
        tester,
      ) async {
        final (onArrival, settled) = await followTo(
          tester,
          // The timeline can be longer than the composite handed to the
          // player after a rendered seam consumes adjacent clip bodies.
          clip: _createTestClip(id: 'a', seconds: 1),
          position: const Duration(milliseconds: 100),
          isShortLoop: true,
        );

        expect(settled, greaterThan(0));
        expect(onArrival, settled);
      });
    });

    group('scrub pause', () {
      testWidgets('pauses playback when the user drags the timeline', (
        tester,
      ) async {
        final clips = [_createTestClip(id: 'a', seconds: 20)];

        await tester.pumpWidget(
          buildWidget(clipState: ClipEditorState(clips: clips)),
        );

        await tester.drag(
          timelineScrollView(),
          const Offset(-100, 0),
        );
        await tester.pumpAndSettle();

        verify(
          () => mockMainBloc.add(
            const VideoEditorExternalPauseRequested(isPaused: true),
          ),
        ).called(1);

        // The scrub also seeks — the user-visible payload the pause enables.
        // Throttled on real wall-clock, so assert at-least-once.
        verify(
          () => mockMainBloc.add(any(that: isA<VideoEditorSeekRequested>())),
        ).called(isPositive);
      });

      testWidgets(
        'pauses playback when a drag grabs the timeline while a '
        'playback-sync animation restarts mid touch-down',
        (tester) async {
          // Regression: while playing, every position update animates the
          // timeline to follow the playhead. When the finger lands in the
          // idle gap between two follow animations and the next animateTo
          // restarts during the touch-down hold, the drag then begins from
          // an already-scrolling activity, so Flutter emits no
          // ScrollStartNotification — the scrub used to go undetected and
          // the video kept playing, fighting the user's drag.
          final clips = [_createTestClip(id: 'a', seconds: 20)];
          final states = StreamController<VideoEditorMainState>.broadcast();
          addTearDown(states.close);
          whenListen(
            mockMainBloc,
            states.stream,
            initialState: const VideoEditorMainState(),
          );

          await tester.pumpWidget(
            buildWidget(clipState: ClipEditorState(clips: clips)),
          );

          // Playback position update → follow animation runs to completion,
          // leaving the scroll position idle.
          states.add(
            const VideoEditorMainState(
              currentPosition: Duration(seconds: 2),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          await tester.pump(const Duration(milliseconds: 50));

          // The follow animation scrolls via a DrivenScrollActivity
          // (dragDetails == null); it must never be misread as a user scrub.
          // This negative case is the exact discriminator the fix relies on.
          verifyNever(
            () => mockMainBloc.add(
              const VideoEditorExternalPauseRequested(isPaused: true),
            ),
          );

          // Touch down on the clip strip while idle. The clip's tap /
          // long-press recognizers join the gesture arena, so the scroll
          // drag only wins after touch slop — as with a real finger on a
          // clip. (Mid animation the viewport ignores pointers, so the
          // scroll drag would win the arena instantly at touch-down, which
          // sidesteps the race.)
          final strip = find.byType(VideoEditorTimelineClipStrip);
          final touchPoint =
              tester.getTopLeft(strip) +
              Offset(60, tester.getSize(strip).height / 2);
          final gesture = await tester.startGesture(touchPoint);

          // The next position update restarts the follow animation while
          // the finger is down, swallowing the upcoming
          // ScrollStartNotification.
          states.add(
            const VideoEditorMainState(
              currentPosition: Duration(milliseconds: 2200),
            ),
          );
          await tester.pump();

          // First move wins the arena and starts the drag mid animation
          // (no start notification); the second move emits the first
          // drag-driven ScrollUpdateNotification.
          await gesture.moveBy(const Offset(-40, 0));
          await tester.pump();
          await gesture.moveBy(const Offset(-40, 0));
          await tester.pump();

          verify(
            () => mockMainBloc.add(
              const VideoEditorExternalPauseRequested(isPaused: true),
            ),
          ).called(1);

          // The scrub also seeks — the user-visible payload the pause enables.
          // Throttled on real wall-clock, so assert at-least-once.
          verify(
            () => mockMainBloc.add(any(that: isA<VideoEditorSeekRequested>())),
          ).called(isPositive);

          await gesture.up();
          await tester.pumpAndSettle();

          // ScrollEnd cleared _isUserScrolling, re-enabling follow-sync: a new
          // position update now drives a fresh follow animation. The scrub left
          // the timeline scrolled forward, so a jump back near the start scrolls
          // it toward zero — proving the follow ran, not that the flag stayed
          // stuck.
          final scrollView = tester.widget<SingleChildScrollView>(
            timelineScrollView(),
          );
          final offsetBeforeFollow = scrollView.controller!.offset;
          expect(offsetBeforeFollow, greaterThan(0));
          states.add(
            const VideoEditorMainState(
              currentPosition: Duration(milliseconds: 500),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            scrollView.controller!.offset,
            lessThan(offsetBeforeFollow),
          );
        },
      );
    });

    group('loop wrap', () {
      testWidgets('seeks to the end when a scrub wraps back past the start', (
        tester,
      ) async {
        // A wrap moves the playhead across the whole composition in one
        // update. Throttling it away would leave the preview on the start
        // frame while the finger rests at the end.
        final clips = [_createTestClip(id: 'a', seconds: 20)];

        await tester.pumpWidget(
          buildWidget(clipState: ClipEditorState(clips: clips)),
        );
        tester
            .widget<SingleChildScrollView>(timelineScrollView())
            .controller!
            .jumpTo(100);
        await tester.pump();

        final strip = find.byType(VideoEditorTimelineClipStrip);
        final gesture = await tester.startGesture(
          tester.getTopLeft(strip) +
              Offset(60, tester.getSize(strip).height / 2),
        );
        // Win the arena and seek once near the start, then wrap within the
        // same throttle window.
        await gesture.moveBy(const Offset(30, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(5, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(200, 0));
        await tester.pump();

        final seeks = verify(
          () => mockMainBloc.add(
            captureAny(that: isA<VideoEditorSeekRequested>()),
          ),
        ).captured.cast<VideoEditorSeekRequested>();
        expect(seeks.last.position, greaterThan(const Duration(seconds: 10)));

        await gesture.up();
        await tester.pumpAndSettle();
      });

      testWidgets('keeps every reorder slot reachable past the loop point', (
        tester,
      ) async {
        // Reorder lays clips out as fixed-size slots. With many short clips
        // that row runs far past the composition's end, so the loop-point
        // limit on the scroll range must not apply while reordering.
        final clips = [
          for (var i = 0; i < 12; i++)
            _createTestClip(id: 'c$i', seconds: 0, milliseconds: 200),
        ];
        final states = StreamController<VideoEditorMainState>.broadcast();
        addTearDown(states.close);
        whenListen(
          mockMainBloc,
          states.stream,
          initialState: const VideoEditorMainState(),
        );

        await tester.pumpWidget(
          buildWidget(clipState: ClipEditorState(clips: clips)),
        );
        final controller = tester
            .widget<SingleChildScrollView>(timelineScrollView())
            .controller!;
        final loopEnd = timelinePositionToScrollOffset(
          clips,
          const Duration(milliseconds: 2400),
          TimelineConstants.pixelsPerSecond,
        );
        expect(controller.position.maxScrollExtent, closeTo(loopEnd, 0.5));

        final strip = find.byType(VideoEditorTimelineClipStrip);
        final gesture = await tester.startGesture(
          tester.getTopLeft(strip) +
              Offset(5, tester.getSize(strip).height / 2),
        );
        await tester.pump(const Duration(milliseconds: 600));
        states.add(const VideoEditorMainState(isReordering: true));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        const lastSlotLeft =
            11 *
            (TimelineConstants.thumbnailStripHeight +
                TimelineConstants.clipGap);
        expect(
          controller.position.maxScrollExtent,
          greaterThanOrEqualTo(lastSlotLeft),
        );

        await gesture.up();
        await tester.pumpAndSettle();
      });
    });

    group('marker-mode mutual exclusion', () {
      testWidgets(
        'entering marker mode clears volume mode, clip edit, and overlay '
        'selection',
        (tester) async {
          final clips = [_createTestClip(id: 'a')];
          final mainStates = StreamController<VideoEditorMainState>.broadcast();
          addTearDown(mainStates.close);
          // Start already in volume mode with a clip being edited: entering
          // marker mode must clear all of it. Volume mode starts on so the
          // enter-volume listener can't also fire and inflate the counts.
          whenListen(
            mockMainBloc,
            mainStates.stream,
            initialState: const VideoEditorMainState(isVolumeEditMode: true),
          );

          await tester.pumpWidget(
            buildWidget(
              clipState: ClipEditorState(clips: clips, isEditing: true),
            ),
          );

          mainStates.add(
            const VideoEditorMainState(
              isMarkerMode: true,
              isVolumeEditMode: true,
            ),
          );
          await tester.pump();

          verify(
            () => mockClipBloc.add(const ClipEditorEditingToggled()),
          ).called(1);
          verify(
            () => mockOverlayBloc.add(const TimelineOverlayItemSelected(null)),
          ).called(1);
          verify(
            () => mockMainBloc.add(const VideoEditorVolumeEditModeToggled()),
          ).called(1);
        },
      );

      testWidgets('starting clip editing exits marker mode', (tester) async {
        final clips = [_createTestClip(id: 'a')];
        final clipStates = StreamController<ClipEditorState>.broadcast();
        addTearDown(clipStates.close);
        whenListen(
          mockMainBloc,
          const Stream<VideoEditorMainState>.empty(),
          initialState: const VideoEditorMainState(isMarkerMode: true),
        );
        whenListen(
          mockClipBloc,
          clipStates.stream,
          initialState: ClipEditorState(clips: clips),
        );

        await tester.pumpWidget(buildWidget());

        clipStates.add(ClipEditorState(clips: clips, isEditing: true));
        await tester.pump();

        verify(
          () => mockMainBloc.add(
            const VideoEditorMarkerModeChanged(isActive: false),
          ),
        ).called(1);
      });
    });

    group('stop-motion auto-zoom', () {
      late Directory tempDir;

      setUp(() {
        tempDir = Directory.systemTemp.createTempSync('tl_auto_zoom');
      });
      tearDown(() => tempDir.deleteSync(recursive: true));

      // Drives the empty→populated transition through the mock: the state stub
      // is flipped to [populated] before the stream emit, so `context.select`
      // (which reads `bloc.state`) reads the fresh value when the always-mounted
      // BlocListener catches the transition. Mirrors production, where the
      // composition is dispatched after the (empty) first build.
      Future<void> transitionTo(
        WidgetTester tester,
        StreamController<ClipEditorState> clipStates,
        ClipEditorState populated,
      ) async {
        when(() => mockClipBloc.state).thenReturn(populated);
        clipStates.add(populated);
        // Two pumps: the broadcast emit is delivered on a microtask after the
        // first frame, then the second frame builds the rebuilt tree.
        await tester.pump();
        await tester.pump();
      }

      testWidgets('zooms in when the first stop-motion composition loads', (
        tester,
      ) async {
        final clipStates = StreamController<ClipEditorState>.broadcast();
        addTearDown(clipStates.close);
        when(() => mockClipBloc.stream).thenAnswer((_) => clipStates.stream);
        when(() => mockClipBloc.state).thenReturn(const ClipEditorState());

        await tester.pumpWidget(buildWidget());
        await tester.pump();
        // The empty first build renders nothing but keeps the listener mounted.
        expect(find.byType(VideoEditorTimelineInteractiveBody), findsNothing);

        final clip = _stopMotionClip(tempDir);
        await transitionTo(tester, clipStates, ClipEditorState(clips: [clip]));

        final body = tester.widget<VideoEditorTimelineInteractiveBody>(
          find.byType(VideoEditorTimelineInteractiveBody),
        );
        // Zoomed to the computed stop-motion default, above the video default
        // that would render the tens-of-ms stills a couple of pixels wide.
        expect(
          body.pixelsPerSecond,
          stopMotionInitialPixelsPerSecond(clip.stopMotionFrames!),
        );
        expect(
          body.pixelsPerSecond,
          greaterThan(TimelineConstants.pixelsPerSecond),
        );
      });

      testWidgets('leaves the zoom at the video default for a regular '
          'composition', (tester) async {
        final clipStates = StreamController<ClipEditorState>.broadcast();
        addTearDown(clipStates.close);
        when(() => mockClipBloc.stream).thenAnswer((_) => clipStates.stream);
        when(() => mockClipBloc.state).thenReturn(const ClipEditorState());

        await tester.pumpWidget(buildWidget());
        await tester.pump();

        await transitionTo(
          tester,
          clipStates,
          ClipEditorState(clips: [_createTestClip(id: 'a')]),
        );

        final body = tester.widget<VideoEditorTimelineInteractiveBody>(
          find.byType(VideoEditorTimelineInteractiveBody),
        );
        expect(body.pixelsPerSecond, TimelineConstants.pixelsPerSecond);
      });
    });

    // #6401 on the trim path: dragging a trim handle back out lengthens the
    // composition, and a sound clamped to the trimmed end has to follow it.
    group('trim-extension sound growth', () {
      late _MockProImageEditorState editor;
      late _MockStateManager stateManager;

      final coveringSound = AudioEvent(
        id: 'sound-1',
        pubkey: 'bundled',
        createdAt: 0,
        url: 'asset://sounds/loop.mp3',
        duration: 30,
        endTime: const Duration(seconds: 2),
      );

      setUp(() {
        editor = _MockProImageEditorState();
        stateManager = _MockStateManager();
        when(() => stateManager.activeFilters).thenReturn(const []);
        when(() => stateManager.activeTuneAdjustments).thenReturn(const []);

        when(() => editor.stateManager).thenReturn(stateManager);
        when(() => editor.activeLayers).thenReturn(const []);
        when(() => stateManager.activeMeta).thenReturn({
          VideoEditorConstants.audioStateHistoryKey: [coveringSound.toJson()],
        });
        when(
          () => editor.addHistory(
            layers: any(named: 'layers'),
            filters: any(named: 'filters'),
            meta: any(named: 'meta'),
            newLayer: any(named: 'newLayer'),
            transformConfigs: any(named: 'transformConfigs'),
            tuneAdjustments: any(named: 'tuneAdjustments'),
            blur: any(named: 'blur'),
            heroScreenshotRequired: any(named: 'heroScreenshotRequired'),
            blockCaptureScreenshot: any(named: 'blockCaptureScreenshot'),
          ),
        ).thenAnswer((_) {});
        when(() => editor.setState(any())).thenAnswer((invocation) {
          (invocation.positionalArguments.single as VoidCallback)();
        });
      });

      testWidgets('extending a trim grows a sound that covered the trimmed '
          'end onto the restored end', (tester) async {
        // A 3s clip trimmed to 2s; the sound covers the 2s composition.
        final trimmed = _createTestClip(
          id: 'a',
          seconds: 3,
        ).copyWith(trimEnd: const Duration(seconds: 1));
        when(
          () => mockClipBloc.state,
        ).thenReturn(ClipEditorState(clips: [trimmed]));

        await tester.pumpWidget(buildWidget(editor: editor));
        await tester.pump();

        final strip = tester.widget<VideoEditorTimelineClipStrip>(
          find.byType(VideoEditorTimelineClipStrip),
        );

        // Drag start captures the trimmed composition as the previous clips.
        strip.onTrimDragChanged!(true);
        await tester.pump();

        // The user drags the end handle back out to the full 3s; the bloc
        // state now carries the restored clip.
        when(() => mockClipBloc.state).thenReturn(
          ClipEditorState(clips: [_createTestClip(id: 'a', seconds: 3)]),
        );
        strip.onTrimDragChanged!(false);
        await tester.pump();

        final meta =
            verify(
                  () => editor.addHistory(
                    layers: any(named: 'layers'),
                    filters: any(named: 'filters'),
                    meta: captureAny(named: 'meta'),
                    newLayer: any(named: 'newLayer'),
                    transformConfigs: any(named: 'transformConfigs'),
                    tuneAdjustments: any(named: 'tuneAdjustments'),
                    blur: any(named: 'blur'),
                    heroScreenshotRequired: any(
                      named: 'heroScreenshotRequired',
                    ),
                    blockCaptureScreenshot: any(
                      named: 'blockCaptureScreenshot',
                    ),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        final raw =
            meta[VideoEditorConstants.audioStateHistoryKey] as List<dynamic>;
        final audio = raw
            .cast<Map<String, dynamic>>()
            .map(AudioEvent.fromJson)
            .toList();

        expect(audio.single.endTime, const Duration(seconds: 3));
      });
    });

    group('overlay trim', () {
      late _MockProImageEditorState editor;

      const ms = Duration(milliseconds: 1);
      final layer = TextLayer(
        id: 'text',
        text: 'Hello',
        startTime: ms * 1000,
        endTime: ms * 5000,
        keyframes: [
          const LayerKeyframe(time: Duration.zero, offset: Offset.zero),
          LayerKeyframe(time: ms * 2000, offset: const Offset(80, 0)),
        ],
      );
      const item = TimelineOverlayItem(
        id: 'text',
        type: TimelineOverlayType.layer,
        startTime: Duration(seconds: 1),
        endTime: Duration(seconds: 5),
      );

      setUp(() {
        editor = _MockProImageEditorState();
        when(() => editor.activeLayers).thenReturn([layer]);
        when(
          () => editor.setLayerTimeline(
            index: any(named: 'index'),
            startTime: any(named: 'startTime'),
            endTime: any(named: 'endTime'),
            keyframes: any(named: 'keyframes'),
            skipUpdateHistory: any(named: 'skipUpdateHistory'),
          ),
        ).thenAnswer((_) {});
      });

      Future<OverlayTrimCallback> pumpTimeline(WidgetTester tester) async {
        await tester.pumpWidget(
          buildWidget(
            editor: editor,
            clipState: ClipEditorState(
              clips: [_createTestClip(id: 'a', seconds: 6)],
            ),
          ),
        );
        await tester.pump();
        return tester
            .widget<VideoEditorTimelineInteractiveBody>(
              find.byType(VideoEditorTimelineInteractiveBody),
            )
            .onOverlayItemTrimmed;
      }

      List<LayerKeyframe>? writtenKeyframes() =>
          verify(
                () => editor.setLayerTimeline(
                  index: 0,
                  startTime: any(named: 'startTime'),
                  endTime: any(named: 'endTime'),
                  keyframes: captureAny(named: 'keyframes'),
                  skipUpdateHistory: true,
                ),
              ).captured.single
              as List<LayerKeyframe>?;

      testWidgets('keeps the motion on the video when the start is trimmed', (
        tester,
      ) async {
        final onTrimmed = await pumpTimeline(tester);

        onTrimmed(
          item: item,
          startTime: ms * 1500,
          endTime: ms * 5000,
          isStart: true,
        );

        final keyframes = writtenKeyframes()!;
        expect(keyframes.map((k) => k.time), [ms * -500, ms * 1500]);
        final trimmed = layer.copyWith(
          startTime: ms * 1500,
          keyframes: keyframes,
        );
        for (var t = 1500; t <= 3000; t += 250) {
          expect(
            trimmed.keyframePlacementAt(ms * t),
            layer.keyframePlacementAt(ms * t),
          );
        }
      });

      testWidgets('leaves the keyframes alone when the end is trimmed', (
        tester,
      ) async {
        final onTrimmed = await pumpTimeline(tester);

        onTrimmed(
          item: item,
          startTime: ms * 1000,
          endTime: ms * 4000,
          isStart: false,
        );

        expect(writtenKeyframes(), isNull);
      });

      testWidgets('moves a detached clip motion with its trimmed start', (
        tester,
      ) async {
        const meta = <String, dynamic>{
          detachedClipLayerKindKey: detachedClipLayerKind,
          detachedClipLayerIdKey: 'text',
        };
        when(() => editor.activeLayers).thenReturn([
          WidgetLayer(
            id: 'text',
            widget: const SizedBox.shrink(),
            meta: meta,
            exportConfigs: const WidgetLayerExportConfigs(
              id: 'text',
              meta: meta,
            ),
            startTime: layer.startTime,
            endTime: layer.endTime,
            keyframes: layer.keyframes,
          ),
        ]);
        final onTrimmed = await pumpTimeline(tester);

        onTrimmed(
          item: item,
          startTime: ms * 1500,
          endTime: ms * 5000,
          isStart: true,
        );

        // Its footage starts over at the new start, so the keyframes stay
        // measured from it and keep to the frames they were set on.
        expect(writtenKeyframes(), isNull);
      });
    });

    group('layer row move', () {
      testWidgets('reorders the layer through the editor when only its row '
          'changes', (tester) async {
        final editor = _MockProImageEditorState();
        final layers = [
          EmojiLayer(emoji: '🍎', id: 'bottom'),
          EmojiLayer(emoji: '🍌', id: 'middle'),
          EmojiLayer(emoji: '🍒', id: 'top'),
        ];
        when(() => editor.activeLayers).thenReturn(layers);
        when(
          () => mockOverlayBloc.state,
        ).thenReturn(
          TimelineOverlayState(
            items: [
              for (final (row, layer) in layers.indexed)
                TimelineOverlayItem(
                  id: layer.id,
                  type: .layer,
                  startTime: Duration.zero,
                  endTime: const Duration(seconds: 2),
                  row: row,
                ),
            ],
          ),
        );
        when(() => mockClipBloc.state).thenReturn(
          ClipEditorState(clips: [_createTestClip(id: 'a')]),
        );

        await tester.pumpWidget(buildWidget(editor: editor));
        await tester.pump();

        final body = tester.widget<VideoEditorTimelineInteractiveBody>(
          find.byType(VideoEditorTimelineInteractiveBody),
        );
        body.onOverlayItemMoved(
          item: mockOverlayBloc.state.items.last,
          startTime: Duration.zero,
          row: 0,
          insertAbove: true,
        );

        // A row-only move leaves the time unchanged, so only this call tells
        // the canvas to redraw the stacking order.
        verify(
          () => editor.moveLayerListPosition(
            oldIndex: 2,
            newIndex: 0,
            skipUpdateHistory: true,
          ),
        ).called(1);
      });

      testWidgets('keeps a layer dropped below the poll behind it', (
        tester,
      ) async {
        final editor = _MockProImageEditorState();
        final pollMeta = const SocialStickerData(
          kind: SocialStickerKind.poll,
          pollQuestion: 'Which one?',
          pollOptions: ['Red', 'Blue'],
        ).toMeta();
        final layers = <Layer>[
          EmojiLayer(emoji: '🍎', id: 'sticker'),
          WidgetLayer(
            id: 'poll',
            widget: const SizedBox.shrink(),
            meta: pollMeta,
            exportConfigs: WidgetLayerExportConfigs(id: 'poll', meta: pollMeta),
          ),
        ];
        when(() => editor.activeLayers).thenReturn(layers);
        when(() => mockOverlayBloc.state).thenReturn(
          TimelineOverlayState(
            items: [
              for (final (row, layer) in layers.indexed)
                TimelineOverlayItem(
                  id: layer.id,
                  type: .layer,
                  startTime: Duration.zero,
                  endTime: const Duration(seconds: 2),
                  row: row,
                  layer: layer,
                ),
            ],
          ),
        );
        when(() => mockClipBloc.state).thenReturn(
          ClipEditorState(clips: [_createTestClip(id: 'a')]),
        );

        await tester.pumpWidget(buildWidget(editor: editor));
        await tester.pump();

        final body = tester.widget<VideoEditorTimelineInteractiveBody>(
          find.byType(VideoEditorTimelineInteractiveBody),
        );
        // Dropped under the poll's row, the bottom one.
        body.onOverlayItemMoved(
          item: mockOverlayBloc.state.items.first,
          startTime: Duration.zero,
          row: 1,
          insertAbove: false,
        );

        // The sticker stays before the poll in the list, so the poll is still
        // drawn in front and keeps the last row.
        verify(
          () => editor.moveLayerListPosition(
            oldIndex: 0,
            newIndex: 0,
            skipUpdateHistory: true,
          ),
        ).called(1);
        verify(
          () => mockOverlayBloc.add(
            const TimelineOverlayItemMoved(
              itemId: 'sticker',
              startTime: Duration.zero,
              row: 1,
              insertAbove: true,
            ),
          ),
        ).called(1);
      });
    });

    testWidgets(
      'shows a shape mask set in the mask editor on the selected effect',
      (tester) async {
        final editor = _MockProImageEditorState();
        final stateManager = _MockStateManager();
        when(() => editor.stateManager).thenReturn(stateManager);
        const plain = EditorVideoEffect(id: 'fx', effect: VideoEffect.vhs());
        var meta = <String, dynamic>{
          VideoEditorConstants.effectsStateHistoryKey: [plain.toMap()],
        };
        when(() => stateManager.activeMeta).thenAnswer((_) => meta);
        when(() => mockOverlayBloc.state).thenReturn(
          const TimelineOverlayState(
            items: [
              TimelineOverlayItem(
                id: 'fx',
                type: TimelineOverlayType.effect,
                startTime: Duration.zero,
                endTime: Duration(seconds: 2),
              ),
            ],
            selectedItemId: 'fx',
          ),
        );
        final mainStates = StreamController<VideoEditorMainState>.broadcast();
        addTearDown(mainStates.close);
        whenListen(
          mockMainBloc,
          mainStates.stream,
          initialState: const VideoEditorMainState(),
        );

        await tester.pumpWidget(
          buildWidget(
            editor: editor,
            clipState: ClipEditorState(clips: [_createTestClip(id: 'a')]),
          ),
        );
        await tester.pump();
        bool hasShapeMask() => tester
            .widget<VideoEditorTimelineControls>(
              find.byType(VideoEditorTimelineControls),
            )
            .hasShapeMask;
        expect(hasShapeMask(), isFalse);

        // The mask editor opens, a mask without keyframes is confirmed, and
        // the editor closes. The effect's timeline item does not change.
        const editing = VideoEditorMainState(isEditingMask: true);
        when(() => mockMainBloc.state).thenReturn(editing);
        mainStates.add(editing);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        meta = {
          VideoEditorConstants.effectsStateHistoryKey: [
            plain
                .withShapeMask(
                  const LayerShapeMask(shape: LayerShapeMaskShape.ellipse),
                )
                .toMap(),
          ],
        };
        const closed = VideoEditorMainState();
        when(() => mockMainBloc.state).thenReturn(closed);
        mainStates.add(closed);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(hasShapeMask(), isTrue);
      },
    );
  });
}

/// A frames-only stop-motion clip backed by real 1×1 PNG files under [dir] so
/// the timeline frame strip's `Image.file` decode does not raise a load error.
DivineVideoClip _stopMotionClip(Directory dir) {
  final pngBytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk'
    '+M8AAAMBAQDJ/IY1AAAAAElFTkSuQmCC',
  );
  final frames = [
    for (var i = 0; i < 4; i++)
      StopMotionClipFrame(
        path: (File('${dir.path}/f$i.png')..writeAsBytesSync(pngBytes)).path,
        duration: const Duration(milliseconds: 83),
      ),
  ];
  return DivineVideoClip(
    id: 'stop_motion',
    stopMotionFrames: frames,
    duration: const Duration(milliseconds: 332),
    recordedAt: DateTime(2025),
    originalAspectRatio: 9 / 16,
    targetAspectRatio: .vertical,
  );
}

DivineVideoClip _createTestClip({
  required String id,
  int seconds = 2,
  int milliseconds = 0,
}) {
  return DivineVideoClip(
    id: id,
    video: EditorVideo.file('/tmp/test_$id.mp4'),
    duration: Duration(seconds: seconds, milliseconds: milliseconds),
    recordedAt: DateTime(2025),
    originalAspectRatio: 9 / 16,
    targetAspectRatio: .vertical,
  );
}
