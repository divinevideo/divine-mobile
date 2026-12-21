// ABOUTME: Widget tests for SubtitleEditorView — rendering cues, status
// ABOUTME: states, and editing interactions using a mocked cubit.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/subtitle_editor/subtitle_editor_cubit.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/subtitle_editor/timeline_frame.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/providers/subtitle_repository_provider.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/repositories/subtitle_repository.dart';
import 'package:openvine/screens/subtitle_editor/subtitle_editor_screen.dart';
import 'package:openvine/services/subtitle_fetcher.dart';
import 'package:openvine/services/subtitle_service.dart';
import 'package:openvine/services/video_event_resolver.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/captions/caption_cue_row.dart';
import 'package:openvine/widgets/subtitle_editor/subtitle_editor_stage.dart';
import 'package:unified_logger/unified_logger.dart';

import '../../helpers/go_router.dart';
import '../../helpers/scroll.dart';
import '../../helpers/test_helpers.dart';
import '../../helpers/text_lines.dart';

class _MockCubit extends MockCubit<SubtitleEditorState>
    implements SubtitleEditorCubit {}

class _MockSubtitleRepository extends Mock implements SubtitleRepository {}

class _FakeVideoEventResolver implements VideoEventResolver {
  _FakeVideoEventResolver(this.video, {this.error});

  final VideoEvent? video;
  final Object? error;
  final resolvedIds = <String>[];
  final allowOwnContentBypassValues = <bool>[];
  final requireRawTagsValues = <bool>[];

  @override
  Future<VideoEvent?> resolveById(
    String eventId, {
    bool allowOwnContentBypass = false,
    bool requireRawTags = false,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    resolvedIds.add(eventId);
    allowOwnContentBypassValues.add(allowOwnContentBypass);
    requireRawTagsValues.add(requireRawTags);
    final failure = error;
    if (failure != null) throw failure;
    return video;
  }
}

/// The caption-text field of a cue row.
Finder cueTextFields(AppLocalizations l10n) => find.byWidgetPredicate(
  (widget) =>
      widget is TextField &&
      widget.decoration?.labelText == l10n.subtitleEditorCueHint,
);

/// [text] as it appears in the editable cue list.
///
/// Scoped, because the same cue can also appear in the preview's caption pill.
Finder cueTextInList(String text) =>
    find.descendant(of: find.byType(ListView), matching: find.text(text));

/// Scrolls the cue list until [target] is on screen.
///
/// Rows past the first can start below the fold, whether the list fills the
/// screen or rides on the sheet over the video.
Future<void> revealInList(WidgetTester tester, Finder target) async {
  await tester.dragUntilVisible(
    target,
    find.byType(ListView),
    const Offset(0, -80),
  );
  await tester.pumpAndSettle();
}

/// A video with no playable URL unless one is asked for, so a test opts into
/// the stage — and its native player — deliberately.
VideoEvent _video({String? videoUrl}) => VideoEvent(
  id: 'v',
  pubkey: 'pk',
  createdAt: 1,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(0),
  vineId: 'd1',
  videoUrl: videoUrl,
);

/// A loader that never reaches the network or the frame extractor.
Stream<List<TimelineFrame>> noFrames({
  required String videoUrl,
  required String videoId,
  required Duration duration,
  required double devicePixelRatio,
}) => const Stream.empty();

/// Screen-reader announcements sent while the test runs, in order.
List<Object?> captureAnnouncements(WidgetTester tester) {
  final announced = <Object?>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
    SystemChannels.accessibility,
    (message) async {
      if (message is Map && message['type'] == 'announce') {
        announced.add((message['data'] as Map?)?['message']);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(
          SystemChannels.accessibility,
          null,
        ),
  );
  return announced;
}

void main() {
  late _MockCubit cubit;

  setUpAll(() {
    registerFallbackValue(TestHelpers.createVideoEvent(id: 'fallback'));
  });

  setUp(() => cubit = _MockCubit());

  /// Pumps the view for a video with no playable URL, so the tests below
  /// exercise the cue list without standing up a native player. The stage's
  /// own behaviour is covered by its widget test.
  Widget pump({String? videoUrl, Locale? locale}) => MaterialApp(
    locale: locale,
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: BlocProvider<SubtitleEditorCubit>.value(
      value: cubit,
      child: SubtitleEditorView(
        video: _video(videoUrl: videoUrl),
        loadFrames: noFrames,
      ),
    ),
  );

  group('renders status', () {
    testWidgets('renders a text field per cue when ready', (tester) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          cues: [
            EditableCue(start: 0, end: 1000, text: 'one'),
            EditableCue(start: 1000, end: 2000, text: 'two'),
          ],
        ),
      );
      await tester.pumpWidget(pump());
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(cueTextFields(l10n), findsNWidgets(2));
      expect(cueTextInList('one'), findsOneWidget);
    });

    testWidgets('shows processing message when status is processing', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(status: SubtitleEditorStatus.processing),
      );
      await tester.pumpWidget(pump());
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.subtitleEditorProcessing), findsOneWidget);
    });

    testWidgets('shows the no-speech message when status is empty', (
      tester,
    ) async {
      when(
        () => cubit.state,
      ).thenReturn(
        const SubtitleEditorState(status: SubtitleEditorStatus.empty),
      );
      await tester.pumpWidget(pump());

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.subtitleEditorNoSpeech), findsOneWidget);
      expect(find.text(l10n.subtitleEditorProcessing), findsNothing);
    });

    testWidgets('shows the load error when status is unavailable', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(status: SubtitleEditorStatus.unavailable),
      );
      await tester.pumpWidget(pump());

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.subtitleEditorLoadError), findsOneWidget);
      expect(find.text(l10n.subtitleEditorWriteOwn), findsOneWidget);
      expect(find.text(l10n.subtitleEditorWriteOwnReplaces), findsNothing);
      expect(find.text(l10n.subtitleEditorProcessing), findsNothing);
      expect(find.text(l10n.subtitleEditorSave), findsNothing);
      expect(cueTextFields(l10n), findsNothing);
    });

    testWidgets(
      'shows load error without cues or save when an edited video track '
      'only resolved to the automatic transcript (#9003)',
      (tester) async {
        final repo = _MockSubtitleRepository();
        final editedVideo = _video().copyWith(
          textTrackRef: 'https://media.divine.video/edited.vtt',
          textTrackRefs: const [
            'https://media.divine.video/edited.vtt',
            '39307:pk:subtitles:d1',
          ],
          nostrEventTags: const [
            ['d', 'd1'],
            ['text-track', 'https://media.divine.video/edited.vtt'],
          ],
        );
        when(() => repo.loadCues(any())).thenAnswer(
          (_) async => const SubtitleFetchResult(
            SubtitleFetchStatus.available,
            cues: [SubtitleCue(start: 0, end: 1000, text: 'auto transcript')],
            source: SubtitleFetchSource.autoTranscript,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [subtitleRepositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: SubtitleEditorScreen(
                videoId: editedVideo.id,
                prefetched: editedVideo,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.subtitleEditorLoadError), findsOneWidget);
        expect(find.text(l10n.subtitleEditorRetry), findsOneWidget);
        expect(find.text(l10n.subtitleEditorWriteOwn), findsOneWidget);
        expect(find.text(l10n.subtitleEditorWriteOwnReplaces), findsOneWidget);
        expect(find.text(l10n.subtitleEditorSave), findsNothing);
        expect(cueTextFields(l10n), findsNothing);
        expect(find.text('auto transcript'), findsNothing);

        await tester.tap(find.text(l10n.subtitleEditorRetry));
        await tester.pumpAndSettle();

        verify(() => repo.loadCues(editedVideo)).called(2);
      },
    );

    testWidgets('a failed load keeps its reason on screen', (tester) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(status: SubtitleEditorStatus.failure),
      );
      await tester.pumpWidget(pump());

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.subtitleEditorLoadError), findsOneWidget);
      expect(find.text(l10n.subtitleEditorWriteOwn), findsOneWidget);
    });

    testWidgets('a failed save keeps the cues the creator wrote', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.failure,
          isDirty: true,
          cues: [EditableCue(start: 0, end: 1000, text: 'written')],
        ),
      );
      await tester.pumpWidget(pump());

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(cueTextInList('written'), findsOneWidget);
      expect(find.text(l10n.subtitleEditorLoadError), findsNothing);
    });
  });

  group('interactions retry', () {
    testWidgets('retry from a no-cue state reloads', (tester) async {
      when(
        () => cubit.state,
      ).thenReturn(
        const SubtitleEditorState(status: SubtitleEditorStatus.empty),
      );
      when(cubit.load).thenAnswer((_) async {});
      await tester.pumpWidget(pump());

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.subtitleEditorRetry));
      verify(cubit.load).called(1);
    });
  });

  group('renders cue authoring', () {
    testWidgets('offers writing your own captions when the track is empty', (
      tester,
    ) async {
      when(
        () => cubit.state,
      ).thenReturn(
        const SubtitleEditorState(status: SubtitleEditorStatus.empty),
      );
      when(cubit.addCue).thenReturn(null);
      await tester.pumpWidget(pump());

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.subtitleEditorWriteOwn));
      verify(cubit.addCue).called(1);
    });

    for (final locale in const [Locale('en'), Locale('de')]) {
      testWidgets('keeps the no-speech actions whole and reachable on a small '
          'phone at the largest text size in ${locale.languageCode}', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(375, 667)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 3.12;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        when(
          () => cubit.state,
        ).thenReturn(
          const SubtitleEditorState(status: SubtitleEditorStatus.empty),
        );
        when(cubit.load).thenAnswer((_) async {});
        await tester.pumpWidget(pump(locale: locale));

        // The column overflowed and pushed Retry off the screen, and the
        // labels were cut short.
        expect(tester.takeException(), isNull);
        final l10n = lookupAppLocalizations(locale);
        for (final label in [
          l10n.subtitleEditorWriteOwn,
          l10n.subtitleEditorRetry,
        ]) {
          final text = find.text(label);
          expect(
            tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
            isFalse,
          );
          expect(wordsSplitAcrossLines(tester, text), isEmpty);
        }
        await scrollUntilTappable(
          tester,
          find.text(l10n.subtitleEditorRetry),
          100,
        );
        await tester.tap(find.text(l10n.subtitleEditorRetry));
        verify(cubit.load).called(1);
      });
    }

    testWidgets('does not offer authoring while transcription runs', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(status: SubtitleEditorStatus.processing),
      );
      await tester.pumpWidget(pump());

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.subtitleEditorWriteOwn), findsNothing);
    });
  });

  group('interactions cue authoring', () {
    testWidgets('add-a-line is reachable from the cue list', (tester) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          cues: [EditableCue(start: 0, end: 1000, text: 'one')],
        ),
      );
      when(cubit.addCue).thenReturn(null);
      await tester.pumpWidget(pump());

      final l10n = lookupAppLocalizations(const Locale('en'));
      await revealInList(tester, find.text(l10n.subtitleEditorAddCue));
      await tester.tap(find.text(l10n.subtitleEditorAddCue));
      verify(cubit.addCue).called(1);
    });

    testWidgets('add-a-line keeps its words whole on a small phone at a '
        'large text size', (tester) async {
      tester.view
        ..physicalSize = const Size(360, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const german = Locale('de');
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          cues: [EditableCue(start: 0, end: 1000, text: 'one')],
        ),
      );
      await tester.pumpWidget(pump(locale: german));

      // "Zeile hinzufügen" was cut to "Zeile hinzufü…".
      final label = find.text(
        lookupAppLocalizations(german).subtitleEditorAddCue,
      );
      await revealInList(tester, label);
      expect(
        tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
        isFalse,
      );
      expect(wordsSplitAcrossLines(tester, label), isEmpty);
    });

    testWidgets('add-a-line is disabled once the cues fill the video', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          videoDurationMs: 2000,
          cues: [EditableCue(start: 0, end: 2000, text: 'one')],
        ),
      );
      when(cubit.addCue).thenReturn(null);
      await tester.pumpWidget(pump());

      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(
        find.text(l10n.subtitleEditorAddCue),
        warnIfMissed: false,
      );
      verifyNever(cubit.addCue);
    });

    testWidgets('the trash action removes that row', (tester) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          cues: [
            EditableCue(start: 0, end: 1000, text: 'one'),
            EditableCue(start: 1000, end: 2000, text: 'two'),
          ],
        ),
      );
      when(() => cubit.removeCue(any())).thenReturn(null);
      await tester.pumpWidget(pump());

      final l10n = lookupAppLocalizations(const Locale('en'));
      await revealInList(
        tester,
        find.bySemanticsLabel(l10n.subtitleEditorRemoveCue).last,
      );
      await tester.tap(
        find.bySemanticsLabel(l10n.subtitleEditorRemoveCue).last,
      );
      verify(() => cubit.removeCue(1)).called(1);
    });
  });

  group('renders cue timing', () {
    testWidgets('a row reads its timing back from the cue', (tester) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          cues: [EditableCue(start: 1500, end: 2000, text: 'one')],
        ),
      );
      await tester.pumpWidget(pump());

      expect(find.text('1.5s'), findsOneWidget);
      expect(find.text('2.0s'), findsOneWidget);
    });
  });

  group('interactions cue timing', () {
    testWidgets('a row retimes its cue from the range slider', (tester) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          videoDurationMs: 4000,
          cues: [EditableCue(start: 0, end: 2000, text: 'one')],
        ),
      );
      when(
        () => cubit.updateCueTiming(
          any(),
          start: any(named: 'start'),
          end: any(named: 'end'),
        ),
      ).thenReturn(null);
      await tester.pumpWidget(pump());

      // The end thumb sits at 2s of a 4s track, i.e. mid-slider. Dragging it a
      // quarter of the track to the left has to shorten the cue.
      final slider = tester.getRect(find.byType(RangeSlider));
      await tester.dragFrom(slider.center, Offset(-slider.width / 4, 0));
      await tester.pump();

      final captured = verify(
        () => cubit.updateCueTiming(
          0,
          start: captureAny(named: 'start'),
          end: captureAny(named: 'end'),
        ),
      ).captured;
      expect(captured.last as int, lessThan(2000));
    });
  });

  group('video stage', () {
    testWidgets('the video stage is skipped when there is nothing to play', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          cues: [EditableCue(start: 0, end: 1000, text: 'one')],
        ),
      );
      await tester.pumpWidget(pump());

      expect(find.byType(SubtitleEditorStage), findsNothing);
      expect(cueTextInList('one'), findsOneWidget);
    });

    testWidgets('the rows fill the screen when there is nothing to play', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          cues: [EditableCue(start: 0, end: 1000, text: 'one')],
        ),
      );
      await tester.pumpWidget(pump());

      // Without a picture the sheet has nothing to sit on: parked halfway up it
      // would leave the top of the screen empty above the rows.
      expect(find.byType(DraggableScrollableSheet), findsNothing);
      final list = tester.getRect(find.byType(ListView));
      final body = tester.getRect(find.byType(Scaffold));
      expect(list.top - body.top, lessThan(body.height / 4));
    });

    testWidgets('no-stage rows clear the keyboard inset', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 600);
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.reset);
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          cues: [EditableCue(start: 0, end: 1000, text: 'one')],
        ),
      );
      await tester.pumpWidget(pump());

      final saveButton = find.text(
        lookupAppLocalizations(const Locale('en')).subtitleEditorSave,
      );
      expect(tester.getBottomLeft(saveButton).dy, lessThan(600 - 260));
    });

    testWidgets(
      'the cue sheet rests on the stage and cannot collapse past it',
      (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(
          const SubtitleEditorState(
            status: SubtitleEditorStatus.ready,
            videoDurationMs: 6000,
            cues: [
              EditableCue(start: 0, end: 1000, text: 'one'),
              EditableCue(start: 1000, end: 2000, text: 'two'),
            ],
          ),
        );
        await tester.pumpWidget(
          pump(videoUrl: 'https://example.com/video.mp4'),
        );
        await tester.pump();

        double sheetTop() => tester
            .getRect(
              find
                  .descendant(
                    of: find.byType(DraggableScrollableSheet),
                    matching: find.byType(DecoratedBox),
                  )
                  .first,
            )
            .top;

        // A one-pixel divider closes the stage, so the sheet's edge meets it.
        final stageBottom = tester
            .getRect(find.byType(SubtitleEditorStage))
            .bottom;
        expect(sheetTop() - stageBottom, closeTo(1, 0.5));

        await tester.drag(find.byType(ListView), const Offset(0, 80));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(
          sheetTop() - stageBottom,
          closeTo(1, 0.5),
          reason:
              'the picture is a fixed height, so a lower sheet would only '
              'open a band of empty background under it',
        );
      },
    );

    testWidgets('the keyboard opens the cue sheet to its full height, and '
        'closing it settles the sheet back on the stage', (tester) async {
      tester.view
        ..physicalSize = const Size(375, 667)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.65;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          videoDurationMs: 6000,
          isDirty: true,
          cues: [
            EditableCue(start: 0, end: 1000, text: 'one'),
            EditableCue(start: 1000, end: 2000, text: ''),
          ],
        ),
      );
      when(() => cubit.selectCue(any())).thenReturn(null);
      await tester.pumpWidget(pump(videoUrl: 'https://example.com/video.mp4'));
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      final save = find.text(l10n.subtitleEditorSave);
      double sheetTop() => tester
          .getRect(
            find
                .descendant(
                  of: find.byType(DraggableScrollableSheet),
                  matching: find.byType(DecoratedBox),
                )
                .first,
          )
          .top;
      final restingTop = sheetTop();

      // Focus first, then the inset arrives, the way a phone opens it.
      await tester.tap(cueTextFields(l10n).first);
      await tester.pump();
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // A quarter of the field showed above the save button.
      final field = tester.getRect(
        find.byWidgetPredicate(
          (widget) => widget is EditableText && widget.focusNode.hasFocus,
        ),
      );
      final list = tester.getRect(find.byType(ListView));
      expect(field.top, greaterThanOrEqualTo(list.top));
      expect(field.bottom, lessThanOrEqualTo(list.bottom));
      expect(save, findsNothing);

      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();

      expect(sheetTop(), closeTo(restingTop, 0.5));
      expect(save, findsOneWidget);
    });

    testWidgets('the stage plays the renditions the feed would pick', (
      tester,
    ) async {
      const hash =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          cues: [EditableCue(start: 0, end: 1000, text: 'one')],
        ),
      );
      await tester.pumpWidget(
        pump(videoUrl: 'https://media.divine.video/$hash'),
      );
      await tester.pump();

      final stage = tester.widget<SubtitleEditorStage>(
        find.byType(SubtitleEditorStage),
      );

      // The editor must not carry its own ladder: #7550 is what happens when it
      // does. The shared ladder tries renditions first and preserves the bare
      // blob as its last-resort fallback.
      expect(
        stage.playbackUrls,
        equals(
          resolvePlaybackSources(
            _video(videoUrl: 'https://media.divine.video/$hash'),
            urlResolver: (video) => video.getOptimalVideoUrlForPlatform(),
          ),
        ),
      );
      expect(
        stage.playbackUrls,
        equals([
          'https://media.divine.video/$hash/720p.mp4',
          'https://media.divine.video/$hash/hls/master.m3u8',
          'https://media.divine.video/$hash',
        ]),
      );
    });
  });

  group('interactions cue selection', () {
    testWidgets('focusing a row selects its cue on the timeline', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          videoDurationMs: 4000,
          cues: [
            EditableCue(start: 0, end: 1000, text: 'one'),
            EditableCue(start: 1000, end: 2000, text: 'two'),
          ],
        ),
      );
      when(() => cubit.selectCue(any())).thenReturn(null);
      await tester.pumpWidget(pump());

      final l10n = lookupAppLocalizations(const Locale('en'));
      await revealInList(tester, cueTextFields(l10n).last);
      await tester.tap(cueTextFields(l10n).last);
      await tester.pump();

      verify(() => cubit.selectCue(1)).called(1);
    });

    testWidgets('tapping a row selects its cue without targeting the field', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          videoDurationMs: 4000,
          cues: [
            EditableCue(start: 0, end: 1000, text: 'one'),
            EditableCue(start: 1000, end: 2000, text: 'two'),
          ],
        ),
      );
      when(() => cubit.selectCue(any())).thenReturn(null);
      await tester.pumpWidget(pump());

      final row = find.byType(CaptionCueRow).last;
      await revealInList(tester, row);
      final topLeft = tester.getTopLeft(row);
      await tester.tapAt(topLeft + const Offset(8, 8));
      await tester.pump();

      verify(() => cubit.selectCue(1)).called(1);
    });
  });

  group('renders cue list', () {
    testWidgets('rows follow the cue that moved into their position', (
      tester,
    ) async {
      whenListen(
        cubit,
        Stream<SubtitleEditorState>.fromIterable(const [
          SubtitleEditorState(
            status: SubtitleEditorStatus.ready,
            cues: [EditableCue(start: 1000, end: 2000, text: 'two')],
          ),
        ]),
        initialState: const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          cues: [
            EditableCue(start: 0, end: 1000, text: 'one'),
            EditableCue(start: 1000, end: 2000, text: 'two'),
          ],
        ),
      );

      await tester.pumpWidget(pump());
      expect(cueTextInList('one'), findsOneWidget);

      // 'one' was deleted; the surviving cue slides into row 0 and its text
      // field has to follow rather than keep showing the removed line.
      await tester.pump();

      expect(cueTextInList('one'), findsNothing);
      expect(cueTextInList('two'), findsOneWidget);
    });

    testWidgets('save stays disabled while a cue is incomplete', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          isDirty: true,
          cues: [EditableCue(start: 0, end: 2000, text: '  ')],
        ),
      );
      await tester.pumpWidget(pump());

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.subtitleEditorInvalidHint), findsOneWidget);

      await tester.tap(find.text(l10n.subtitleEditorSave));
      verifyNever(cubit.save);
    });
  });

  group('interactions cue text', () {
    testWidgets('editing a field dispatches updateCueText', (tester) async {
      when(() => cubit.state).thenReturn(
        const SubtitleEditorState(
          status: SubtitleEditorStatus.ready,
          cues: [EditableCue(start: 0, end: 1000, text: 'one')],
        ),
      );
      await tester.pumpWidget(pump());
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.enterText(cueTextFields(l10n).first, 'edited');
      verify(() => cubit.updateCueText(0, 'edited')).called(1);
    });
  });

  group('renders load failure', () {
    testWidgets('load failure shows the load error copy', (tester) async {
      whenListen(
        cubit,
        Stream<SubtitleEditorState>.fromIterable(const [
          SubtitleEditorState(status: SubtitleEditorStatus.failure),
        ]),
        initialState: const SubtitleEditorState(),
      );

      await tester.pumpWidget(pump());
      await tester.pump();

      // Scoped to the snackbar: the body now carries the same copy, since a
      // snackbar fades and the reason has to outlive it.
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text(l10n.subtitleEditorLoadError),
        ),
        findsOneWidget,
      );
      expect(find.text(l10n.subtitleEditorSaveError), findsNothing);
    });
  });

  group('save success', () {
    testWidgets('announces and confirms the save, then returns the video', (
      tester,
    ) async {
      final goRouter = MockGoRouter();
      final announced = captureAnnouncements(tester);
      final updatedVideo = _video();
      whenListen(
        cubit,
        Stream<SubtitleEditorState>.fromIterable([
          SubtitleEditorState(
            status: SubtitleEditorStatus.success,
            updatedVideo: updatedVideo,
          ),
        ]),
        initialState: const SubtitleEditorState(),
      );

      await tester.pumpWidget(
        MockGoRouterProvider(goRouter: goRouter, child: pump()),
      );
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(announced, [l10n.subtitleEditorSaveSuccess]);
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text(l10n.subtitleEditorSaveSuccess),
        ),
        findsOneWidget,
      );
      verify(() => goRouter.pop<VideoEvent>(updatedVideo)).called(1);
    });
  });

  group(SubtitleEditorScreen, () {
    testWidgets('resolves video by id when no prefetched route extra exists', (
      tester,
    ) async {
      final video = TestHelpers.createVideoEvent(
        id: '0000000000000000000000000000000000000000000000000000000000000000',
      );
      final resolver = _FakeVideoEventResolver(video);
      final repository = _MockSubtitleRepository();
      when(() => repository.loadCues(any())).thenAnswer(
        (_) async => const SubtitleFetchResult(
          SubtitleFetchStatus.available,
          cues: [SubtitleCue(start: 0, end: 1000, text: 'hello')],
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoEventResolverProvider.overrideWithValue(resolver),
            subtitleRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SubtitleEditorScreen(videoId: video.id),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(resolver.resolvedIds, [video.id]);
      expect(resolver.allowOwnContentBypassValues, [isTrue]);
      expect(resolver.requireRawTagsValues, [isTrue]);
      expect(cueTextInList('hello'), findsOneWidget);
      verify(() => repository.loadCues(video)).called(1);
    });

    testWidgets('shows route error when the video id cannot be resolved', (
      tester,
    ) async {
      const videoId =
          'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';
      final resolver = _FakeVideoEventResolver(null);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [videoEventResolverProvider.overrideWithValue(resolver)],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SubtitleEditorScreen(videoId: videoId),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(resolver.resolvedIds, [videoId]);
      expect(find.text(l10n.routeInvalidVideoId), findsOneWidget);
    });

    testWidgets('shows route error and observes resolver failures', (
      tester,
    ) async {
      const videoId =
          'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';
      final resolver = _FakeVideoEventResolver(
        null,
        error: StateError('resolver failed'),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [videoEventResolverProvider.overrideWithValue(resolver)],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SubtitleEditorScreen(videoId: videoId),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(resolver.resolvedIds, [videoId]);
      expect(find.text(l10n.routeInvalidVideoId), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('logs a failed lookup with the full video id', (tester) async {
      const videoId =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      final logCapture = LogCaptureService();
      await logCapture.clearAllLogs();
      addTearDown(logCapture.clearAllLogs);
      final resolver = _FakeVideoEventResolver(
        null,
        error: StateError('resolver failed'),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [videoEventResolverProvider.overrideWithValue(resolver)],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SubtitleEditorScreen(videoId: videoId),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final errorLogs = logCapture.getRecentLogs(minLevel: LogLevel.error);
      expect(errorLogs.map((log) => log.message), contains(contains(videoId)));
    });

    group('crash reporting', () {
      late CrashReporter originalReporter;
      late _RecordingCrashReporter reporter;

      setUp(() {
        originalReporter = detachedFailureReporter;
        reporter = _RecordingCrashReporter();
        detachedFailureReporter = reporter;
      });

      tearDown(() {
        detachedFailureReporter = originalReporter;
      });

      testWidgets('reports a programming error thrown by the lookup', (
        tester,
      ) async {
        const videoId =
            'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';
        final resolver = _FakeVideoEventResolver(
          null,
          error: StateError('resolver invariant'),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [videoEventResolverProvider.overrideWithValue(resolver)],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: SubtitleEditorScreen(videoId: videoId),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(reporter.recordedErrors, hasLength(1));
        expect(
          reporter.recordedErrors.single,
          isA<Reportable<Object>>().having(
            (r) => r.unwrap(),
            'unwrap',
            isA<StateError>(),
          ),
        );
      });
    });
  });
}

class _RecordingCrashReporter implements CrashReporter {
  final recordedErrors = <Object>[];

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  void log(String message) {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async {
    recordedErrors.add(error);
  }
}
