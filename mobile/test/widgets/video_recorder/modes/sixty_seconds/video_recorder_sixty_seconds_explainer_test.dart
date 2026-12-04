// ABOUTME: Widget tests for VideoRecorderSixtySecondsExplainer.
// ABOUTME: Covers the one-time sheet that explains how a 60s take is cut.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_recorder/modes/sixty_seconds/video_recorder_sixty_seconds_explainer.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

void main() {
  group(VideoRecorderSixtySecondsExplainer, () {
    late _MockVideoRecorderBloc bloc;
    late SharedPreferences prefs;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUp(() async {
      bloc = _MockVideoRecorderBloc();
      when(() => bloc.isClosed).thenReturn(false);
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    Future<void> pumpAndShow(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => VideoRecorderSixtySecondsExplainer.maybeShow(
                  context,
                  prefs: prefs,
                  bloc: bloc,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    group('maybeShow', () {
      testWidgets('explains that the take is cut into parts', (tester) async {
        await pumpAndShow(tester);

        expect(find.text(l10n.videoRecorderSixtySecondsTitle), findsOneWidget);
        expect(
          find.text(l10n.videoRecorderSixtySecondsSubtitle),
          findsOneWidget,
        );
        verify(
          () => bloc.add(const VideoRecorderRemoteRecordPaused()),
        ).called(1);
      });

      testWidgets('closes on the button and resumes remote recording', (
        tester,
      ) async {
        await pumpAndShow(tester);

        await tester.tap(find.text(l10n.videoRecorderWhySixSecondsButton));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoRecorderSixtySecondsTitle), findsNothing);
        verify(
          () => bloc.add(const VideoRecorderRemoteRecordResumed()),
        ).called(1);
      });

      testWidgets('explains only once on this device', (tester) async {
        await pumpAndShow(tester);
        await tester.tap(find.text(l10n.videoRecorderWhySixSecondsButton));
        await tester.pumpAndSettle();

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoRecorderSixtySecondsTitle), findsNothing);
        expect(
          prefs.getBool(VideoRecorderSixtySecondsExplainer.shownPrefsKey),
          isTrue,
        );
      });
    });
  });
}
