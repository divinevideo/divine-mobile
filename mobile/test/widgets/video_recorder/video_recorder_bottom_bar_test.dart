// ABOUTME: Tests for VideoRecorderBottomBar widget
// ABOUTME: Validates bottom bar UI, mode selector, library button, and opacity

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/models/video_reply_context.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/video_reply_context_provider.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_bottom_bar.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_library_button.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_mode_hint.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_mode_selector.dart';
import 'package:pro_video_editor/core/models/video/editor_video_model.dart';

class _MockClipLibraryService extends Mock implements ClipLibraryService {}

class _ClipManagerHolding extends ClipManagerNotifier {
  _ClipManagerHolding(this._state);

  final ClipManagerState _state;

  @override
  ClipManagerState build() {
    super.build();
    return _state;
  }
}

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(VideoRecorderBottomBar, () {
    late _MockClipLibraryService mockClipLibrary;
    late _MockVideoRecorderBloc recorderBloc;

    setUp(() async {
      mockClipLibrary = _MockClipLibraryService();
      when(() => mockClipLibrary.getAllClips()).thenAnswer((_) async => []);
      recorderBloc = _MockVideoRecorderBloc();
      when(() => recorderBloc.state).thenReturn(const VideoRecorderBlocState());
    });

    Widget buildTestWidget({
      bool dmRestricted = false,
      bool seriesOn = true,
      bool seriesPlayerOn = true,
      bool sixtySecondSeriesOn = true,
      bool allowSeries = true,
      bool isReply = false,
      ClipManagerState? clipManagerState,
    }) {
      return ProviderScope(
        overrides: [
          if (clipManagerState != null)
            clipManagerProvider.overrideWith(
              () => _ClipManagerHolding(clipManagerState),
            ),
          if (isReply)
            videoReplyContextProvider.overrideWithBuild(
              (_, _) => const VideoReplyContext(
                rootEventId: 'root',
                rootEventKind: 34236,
                rootAuthorPubkey: 'author',
              ),
            ),
          clipLibraryServiceProvider.overrideWithValue(mockClipLibrary),
          isDmRestrictedProvider.overrideWithValue(dmRestricted),
          isFeatureEnabledProvider(
            FeatureFlag.videoSeries,
          ).overrideWithValue(seriesOn),
          isFeatureEnabledProvider(
            FeatureFlag.seriesPlayer,
          ).overrideWithValue(seriesPlayerOn),
          isFeatureEnabledProvider(
            FeatureFlag.sixtySecondSeries,
          ).overrideWithValue(sixtySecondSeriesOn),
        ],
        child: BlocProvider<VideoRecorderBloc>.value(
          value: recorderBloc,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Stack(
                children: [VideoRecorderBottomBar(allowSeries: allowSeries)],
              ),
            ),
          ),
        ),
      );
    }

    Finder barOpacity() => find
        .descendant(
          of: find.byType(VideoRecorderBottomBar),
          matching: find.byType(AnimatedOpacity),
        )
        .first;

    group('renders', () {
      testWidgets('renders $VideoRecorderBottomBar', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        expect(find.byType(VideoRecorderBottomBar), findsOneWidget);
      });

      testWidgets('renders $VideoRecorderModeSelectorWheel', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        expect(find.byType(VideoRecorderModeSelectorWheel), findsOneWidget);
      });

      testWidgets('renders $VideoRecorderLibraryButton', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        expect(find.byType(VideoRecorderLibraryButton), findsOneWidget);
      });
    });

    group('Together', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      testWidgets('is offered to an account that may send messages', (
        tester,
      ) async {
        await tester.pumpWidget(buildTestWidget());

        expect(find.text(l10n.collabRoomCameraMode), findsOneWidget);
      });

      testWidgets('is left out for an account that may not send messages', (
        tester,
      ) async {
        await tester.pumpWidget(buildTestWidget(dmRestricted: true));

        expect(find.text(l10n.collabRoomCameraMode), findsNothing);
        expect(
          tester
              .widget<VideoRecorderModeSelectorWheel>(
                find.byType(VideoRecorderModeSelectorWheel),
              )
              .modes,
          isNot(contains(VideoRecorderMode.together)),
        );
      });

      testWidgets('moves a restricted account off it to Capture', (
        tester,
      ) async {
        when(() => recorderBloc.state).thenReturn(
          const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.together,
          ),
        );
        when(() => recorderBloc.isClosed).thenReturn(false);

        await tester.pumpWidget(buildTestWidget(dmRestricted: true));
        await tester.pump();

        verify(
          () => recorderBloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.capture),
          ),
        ).called(1);
      });
    });

    group('60s', () {
      List<VideoRecorderMode> offeredModes(WidgetTester tester) => tester
          .widget<VideoRecorderModeSelectorWheel>(
            find.byType(VideoRecorderModeSelectorWheel),
          )
          .modes;

      testWidgets('is offered while series and 60s series are on', (
        tester,
      ) async {
        await tester.pumpWidget(buildTestWidget());

        expect(offeredModes(tester), contains(VideoRecorderMode.sixtySeconds));
      });

      testWidgets('does not offer series recording for a challenge', (
        tester,
      ) async {
        await tester.pumpWidget(buildTestWidget(allowSeries: false));

        expect(
          offeredModes(tester),
          isNot(contains(VideoRecorderMode.sixtySeconds)),
        );
        expect(offeredModes(tester), contains(VideoRecorderMode.capture));
      });

      testWidgets('is left out for a video reply', (tester) async {
        await tester.pumpWidget(buildTestWidget(isReply: true));

        expect(
          offeredModes(tester),
          isNot(contains(VideoRecorderMode.sixtySeconds)),
        );
        expect(offeredModes(tester), contains(VideoRecorderMode.capture));
      });

      testWidgets('is left out while the series player is off', (tester) async {
        await tester.pumpWidget(buildTestWidget(seriesPlayerOn: false));

        expect(
          offeredModes(tester),
          isNot(contains(VideoRecorderMode.sixtySeconds)),
        );
      });

      testWidgets('is left out while series are off', (tester) async {
        await tester.pumpWidget(buildTestWidget(seriesOn: false));

        expect(
          offeredModes(tester),
          isNot(contains(VideoRecorderMode.sixtySeconds)),
        );
        expect(offeredModes(tester), contains(VideoRecorderMode.together));
      });

      testWidgets('is left out while 60s series are off', (tester) async {
        await tester.pumpWidget(buildTestWidget(sixtySecondSeriesOn: false));

        expect(
          offeredModes(tester),
          isNot(contains(VideoRecorderMode.sixtySeconds)),
        );
        expect(offeredModes(tester), contains(VideoRecorderMode.together));
      });

      testWidgets('moves the recorder off it to Capture while 60s series are '
          'off', (tester) async {
        when(() => recorderBloc.state).thenReturn(
          const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.sixtySeconds,
          ),
        );
        when(() => recorderBloc.isClosed).thenReturn(false);

        await tester.pumpWidget(buildTestWidget(sixtySecondSeriesOn: false));
        await tester.pump();

        verify(
          () => recorderBloc.add(
            const VideoRecorderRecorderModeSet(
              VideoRecorderMode.capture,
              keepAutosavedDraft: true,
            ),
          ),
        ).called(1);
      });

      testWidgets('keeps a 60s recording begun before 60s series were turned '
          'off', (tester) async {
        when(() => recorderBloc.state).thenReturn(
          const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.sixtySeconds,
          ),
        );
        when(() => recorderBloc.isClosed).thenReturn(false);

        await tester.pumpWidget(
          buildTestWidget(
            sixtySecondSeriesOn: false,
            clipManagerState: ClipManagerState(
              clips: [
                DivineVideoClip(
                  id: 'take',
                  video: EditorVideo.file('/test/take.mp4'),
                  duration: const Duration(seconds: 20),
                  recordedAt: DateTime(2026),
                  targetAspectRatio: .vertical,
                  originalAspectRatio: 9 / 16,
                ),
              ],
              maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            ),
          ),
        );
        await tester.pump();

        verifyNever(
          () => recorderBloc.add(
            const VideoRecorderRecorderModeSet(
              VideoRecorderMode.capture,
              keepAutosavedDraft: true,
            ),
          ),
        );
        expect(offeredModes(tester), contains(VideoRecorderMode.sixtySeconds));
      });
    });

    group('layout', () {
      testWidgets('uses $SafeArea with top: false', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        final safeArea = tester.widget<SafeArea>(
          find.descendant(
            of: find.byType(VideoRecorderBottomBar),
            matching: find.byType(SafeArea),
          ),
        );
        expect(safeArea.top, isFalse);
      });

      testWidgets('wraps content in $AnimatedOpacity', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        expect(barOpacity(), findsOneWidget);
      });

      testWidgets('floats the mode hint above the wheel without taking room', (
        tester,
      ) async {
        await tester.pumpWidget(buildTestWidget());

        final barRect = tester.getRect(find.byType(VideoRecorderBottomBar));
        final wheelRect = tester.getRect(
          find.byType(VideoRecorderModeSelectorWheel),
        );
        final hintRect = tester.getRect(find.byType(VideoRecorderModeHint));

        expect(hintRect.height, greaterThan(0));
        expect(wheelRect.top, barRect.top);
        expect(hintRect.bottom, barRect.top);
      });

      testWidgets('only shows a hint for a confirmed wheel selection', (
        tester,
      ) async {
        final states = StreamController<VideoRecorderBlocState>();
        addTearDown(states.close);
        whenListen(
          recorderBloc,
          states.stream,
          initialState: const VideoRecorderBlocState(),
        );
        await tester.pumpWidget(buildTestWidget());

        final hintOpacity = find.descendant(
          of: find.byType(VideoRecorderModeHint),
          matching: find.byType(AnimatedOpacity),
        );
        final wheelFinder = find.byType(VideoRecorderModeSelectorWheel);
        final barFinder = find.byType(VideoRecorderBottomBar);
        final height = tester.getSize(barFinder).height;
        expect(height, greaterThan(0));

        states.add(
          const VideoRecorderBlocState(recorderMode: VideoRecorderMode.classic),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<AnimatedOpacity>(hintOpacity).opacity, 0);
        expect(
          tester
              .widget<VideoRecorderModeSelectorWheel>(wheelFinder)
              .selectedMode,
          VideoRecorderMode.classic,
        );

        tester
            .widget<VideoRecorderModeSelectorWheel>(wheelFinder)
            .onModeChanged(
              VideoRecorderMode.stopMotion,
            );
        states.add(
          const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.stopMotion,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<AnimatedOpacity>(hintOpacity).opacity, 1);
        expect(tester.getSize(barFinder).height, height);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(tester.widget<AnimatedOpacity>(hintOpacity).opacity, 0);
        expect(tester.getSize(barFinder).height, height);
      });

      testWidgets('library button is aligned to center-left', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        final aligns = tester.widgetList<Align>(
          find.descendant(
            of: find.byType(VideoRecorderBottomBar),
            matching: find.byType(Align),
          ),
        );

        final leftAlign = aligns.where(
          (a) => a.alignment == Alignment.centerLeft,
        );
        expect(leftAlign, isNotEmpty);
      });
    });

    group('opacity', () {
      testWidgets('is fully opaque when not recording', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        final opacity = tester.widget<AnimatedOpacity>(barOpacity());
        expect(opacity.opacity, equals(1.0));
      });

      // A mode switch mid-loop would discard the session's stills.
      testWidgets('puts the mode wheel away while stop-motion captures on '
          'its interval', (tester) async {
        when(() => recorderBloc.state).thenReturn(
          const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.stopMotion,
            isIntervalCaptureRunning: true,
          ),
        );
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(
          find.byType(VideoRecorderModeSelectorWheel).hitTestable(),
          findsNothing,
        );
      });
    });
  });
}
