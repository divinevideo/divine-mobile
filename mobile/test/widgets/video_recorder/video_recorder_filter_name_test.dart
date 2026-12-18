// ABOUTME: Tests that the viewfinder names a changed filter for a moment and
// ABOUTME: announces it, and stays quiet when there is nothing to name.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_filter_name.dart';

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

const _displayDuration = Duration(seconds: 1);

void main() {
  group(VideoRecorderFilterName, () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    late _MockVideoRecorderBloc recorderBloc;
    late StreamController<VideoRecorderBlocState> states;

    setUp(() {
      recorderBloc = _MockVideoRecorderBloc();
      states = StreamController<VideoRecorderBlocState>();
      whenListen(
        recorderBloc,
        states.stream,
        initialState: const VideoRecorderBlocState(),
      );
    });

    tearDown(() => states.close());

    Future<void> pumpSubject(WidgetTester tester) => tester.pumpWidget(
      BlocProvider<VideoRecorderBloc>.value(
        value: recorderBloc,
        child: const MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoRecorderFilterName(displayDuration: _displayDuration),
          ),
        ),
      ),
    );

    Future<void> emit(WidgetTester tester, VideoRecorderBlocState state) async {
      states.add(state);
      await tester.pump();
    }

    double opacity(WidgetTester tester) =>
        tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;

    group('renders', () {
      testWidgets('nothing until the filter changes', (tester) async {
        await pumpSubject(tester);

        expect(opacity(tester), 0);
      });

      testWidgets('the new filter for a moment and announces it', (
        tester,
      ) async {
        await pumpSubject(tester);

        await emit(
          tester,
          const VideoRecorderBlocState(
            captureLook: CaptureLook(filter: 'Clarendon'),
          ),
        );

        expect(find.text('Clarendon'), findsOneWidget);
        expect(opacity(tester), 1);
        expect(
          tester.takeAnnouncements().map((a) => a.message),
          [l10n.videoRecorderFilterChangedAnnouncement('Clarendon')],
        );

        await tester.pump(_displayDuration);
        expect(opacity(tester), 0);
      });

      testWidgets('the original picture by name once the filter is off', (
        tester,
      ) async {
        await pumpSubject(tester);
        await emit(
          tester,
          const VideoRecorderBlocState(
            captureLook: CaptureLook(filter: 'Clarendon'),
          ),
        );

        await emit(tester, const VideoRecorderBlocState());

        expect(find.text(l10n.videoRecorderFilterOriginal), findsOneWidget);
        expect(opacity(tester), 1);
      });

      testWidgets('nothing for a filter change while settings are open', (
        tester,
      ) async {
        await pumpSubject(tester);

        await emit(
          tester,
          const VideoRecorderBlocState(
            isCameraSettingsOpen: true,
            captureLook: CaptureLook(filter: 'Clarendon'),
          ),
        );

        expect(opacity(tester), 0);
        expect(tester.takeAnnouncements(), isEmpty);
      });

      testWidgets('nothing in a mode without filters', (tester) async {
        await pumpSubject(tester);

        await emit(
          tester,
          const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.classic,
            captureLook: CaptureLook(filter: 'Clarendon'),
          ),
        );

        expect(opacity(tester), 0);
      });

      testWidgets('nothing when only an Adjust value changes', (tester) async {
        await pumpSubject(tester);

        await emit(
          tester,
          const VideoRecorderBlocState(captureLook: CaptureLook(contrast: 0.2)),
        );

        expect(opacity(tester), 0);
      });
    });
  });
}
