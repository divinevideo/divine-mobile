import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_recorder/ghost_frame_mode.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_ghost_frame_menu.dart';

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

void main() {
  group('showVideoRecorderGhostFrameMenu', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late _MockVideoRecorderBloc recorderBloc;

    setUp(() {
      recorderBloc = _MockVideoRecorderBloc();
      when(() => recorderBloc.isClosed).thenReturn(false);
    });

    Future<void> openMenu(
      WidgetTester tester, {
      GhostFrameMode current = GhostFrameMode.off,
    }) async {
      when(
        () => recorderBloc.state,
      ).thenReturn(VideoRecorderBlocState(ghostFrameMode: current));
      await tester.pumpWidget(
        BlocProvider<VideoRecorderBloc>.value(
          value: recorderBloc,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showVideoRecorderGhostFrameMenu(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    group('renders', () {
      testWidgets('lists each frame with what it is for', (tester) async {
        await openMenu(tester);

        expect(find.text(l10n.videoRecorderRailGhostFrameLabel), findsOne);
        expect(find.text(l10n.videoRecorderGhostFrameOff), findsOne);
        expect(find.text(l10n.videoRecorderGhostFrameLastTake), findsOne);
        expect(
          find.text(l10n.videoRecorderGhostFrameLastTakeDescription),
          findsOne,
        );
        expect(find.text(l10n.videoRecorderGhostFrameLoopStart), findsOne);
        expect(
          find.text(l10n.videoRecorderGhostFrameLoopStartDescription),
          findsOne,
        );
      });

      testWidgets('leads each frame with its icon, off struck through', (
        tester,
      ) async {
        await openMenu(tester);

        Finder iconIn(String label, DivineIconName icon) => find.descendant(
          of: find.ancestor(
            of: find.text(label),
            matching: find.byType(InkWell),
          ),
          matching: find.byWidgetPredicate(
            (w) => w is DivineIcon && w.icon == icon,
          ),
        );

        expect(
          iconIn(l10n.videoRecorderGhostFrameOff, DivineIconName.ghost),
          findsOne,
        );
        expect(
          tester
              .widget<DivineIconSlash>(
                find.ancestor(
                  of: iconIn(
                    l10n.videoRecorderGhostFrameOff,
                    DivineIconName.ghost,
                  ),
                  matching: find.byType(DivineIconSlash),
                ),
              )
              .slashed,
          isTrue,
        );
        expect(
          iconIn(l10n.videoRecorderGhostFrameLastTake, DivineIconName.clipEnd),
          findsOne,
        );
        expect(
          iconIn(l10n.videoRecorderGhostFrameLoopStart, DivineIconName.repeat),
          findsOne,
        );
        expect(find.byType(DivineIconSlash), findsOne);
      });

      testWidgets('marks the frame the ghost shows now', (tester) async {
        final handle = tester.ensureSemantics();
        await openMenu(tester, current: GhostFrameMode.loopStart);

        expect(
          tester.getSemantics(
            find.bySemanticsLabel(
              '${l10n.videoRecorderGhostFrameLoopStart}\n'
              '${l10n.videoRecorderGhostFrameLoopStartDescription}',
            ),
          ),
          isSemantics(isSelected: true, isButton: true, hasTapAction: true),
        );
        expect(
          tester.getSemantics(
            find.bySemanticsLabel(l10n.videoRecorderGhostFrameOff),
          ),
          isSemantics(isButton: true, hasTapAction: true),
        );

        handle.dispose();
      });
    });

    // The Maestro ghost flow (e2e/maestro/utils/driveGhostFrameControl.yaml)
    // picks the options by id, and that lane is not part of CI.
    testWidgets('exposes an E2E identifier on every option', (tester) async {
      final handle = tester.ensureSemantics();
      await openMenu(tester);

      for (final id in [
        SemanticIds.cameraGhostFrameOff,
        SemanticIds.cameraGhostFrameLastTake,
        SemanticIds.cameraGhostFrameLoopStart,
      ]) {
        expect(find.bySemanticsIdentifier(id), findsOne, reason: id);
      }

      handle.dispose();
    });

    group('interactions', () {
      for (final (mode, label) in [
        (GhostFrameMode.lastTake, l10n.videoRecorderGhostFrameLastTake),
        (GhostFrameMode.loopStart, l10n.videoRecorderGhostFrameLoopStart),
      ]) {
        testWidgets('sets the ghost to ${mode.name} when picked', (
          tester,
        ) async {
          await openMenu(tester);

          await tester.tap(find.text(label));
          await tester.pumpAndSettle();

          verify(
            () => recorderBloc.add(VideoRecorderGhostFrameModeSet(mode)),
          ).called(1);
          expect(find.text(label), findsNothing);
        });
      }

      testWidgets('turns the ghost off when off is picked', (tester) async {
        await openMenu(tester, current: GhostFrameMode.lastTake);

        await tester.tap(find.text(l10n.videoRecorderGhostFrameOff));
        await tester.pumpAndSettle();

        verify(
          () => recorderBloc.add(
            const VideoRecorderGhostFrameModeSet(GhostFrameMode.off),
          ),
        ).called(1);
      });

      testWidgets('holds remote record while the menu is open', (
        tester,
      ) async {
        await openMenu(tester);

        verify(
          () => recorderBloc.add(const VideoRecorderRemoteRecordPaused()),
        ).called(1);
        verifyNever(
          () => recorderBloc.add(const VideoRecorderRemoteRecordResumed()),
        );

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        verify(
          () => recorderBloc.add(const VideoRecorderRemoteRecordResumed()),
        ).called(1);
      });

      testWidgets('changes nothing when dismissed', (tester) async {
        await openMenu(tester);

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        for (final mode in GhostFrameMode.values) {
          verifyNever(
            () => recorderBloc.add(VideoRecorderGhostFrameModeSet(mode)),
          );
        }
      });
    });
  });
}
