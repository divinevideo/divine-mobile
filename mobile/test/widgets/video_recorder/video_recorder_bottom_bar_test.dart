// ABOUTME: Tests for VideoRecorderBottomBar widget
// ABOUTME: Validates bottom bar UI, mode selector, library button, and opacity

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_bottom_bar.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_library_button.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_mode_selector.dart';

class _MockClipLibraryService extends Mock implements ClipLibraryService {}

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

    Widget buildTestWidget({bool dmRestricted = false, bool seriesOn = true}) {
      return ProviderScope(
        overrides: [
          clipLibraryServiceProvider.overrideWithValue(mockClipLibrary),
          isDmRestrictedProvider.overrideWithValue(dmRestricted),
          isFeatureEnabledProvider(
            FeatureFlag.videoSeries,
          ).overrideWithValue(seriesOn),
        ],
        child: BlocProvider<VideoRecorderBloc>.value(
          value: recorderBloc,
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: Stack(children: [VideoRecorderBottomBar()])),
          ),
        ),
      );
    }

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

      testWidgets('is offered while series are on', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        expect(offeredModes(tester), contains(VideoRecorderMode.sixtySeconds));
      });

      testWidgets('is left out while series are off', (tester) async {
        await tester.pumpWidget(buildTestWidget(seriesOn: false));

        expect(
          offeredModes(tester),
          isNot(contains(VideoRecorderMode.sixtySeconds)),
        );
        expect(offeredModes(tester), contains(VideoRecorderMode.together));
      });

      testWidgets('moves the recorder off it to Capture while series are off', (
        tester,
      ) async {
        when(() => recorderBloc.state).thenReturn(
          const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.sixtySeconds,
          ),
        );
        when(() => recorderBloc.isClosed).thenReturn(false);

        await tester.pumpWidget(buildTestWidget(seriesOn: false));
        await tester.pump();

        verify(
          () => recorderBloc.add(
            const VideoRecorderRecorderModeSet(VideoRecorderMode.capture),
          ),
        ).called(1);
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

        expect(
          find.descendant(
            of: find.byType(VideoRecorderBottomBar),
            matching: find.byType(AnimatedOpacity),
          ),
          findsOneWidget,
        );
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

        final opacity = tester.widget<AnimatedOpacity>(
          find.descendant(
            of: find.byType(VideoRecorderBottomBar),
            matching: find.byType(AnimatedOpacity),
          ),
        );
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
