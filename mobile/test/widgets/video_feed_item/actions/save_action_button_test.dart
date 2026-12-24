// ABOUTME: Tests for SaveActionButton: the saved tint and labels, the toggle
// ABOUTME: it dispatches, the snackbar for each outcome, and the preview.

import 'package:bloc_test/bloc_test.dart';
import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_content_actions/video_content_actions_bloc.dart'
    show VideoContentSaveResult;
import 'package:openvine/blocs/video_save/video_save_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_feed_item/actions/save_action_button.dart';
import 'package:openvine/widgets/video_feed_item/actions/video_action_button.dart';

class _MockVideoSaveCubit extends MockCubit<VideoSaveState>
    implements VideoSaveCubit {}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(SaveActionButton, () {
    late _MockVideoSaveCubit cubit;

    setUp(() {
      cubit = _MockVideoSaveCubit();
      when(() => cubit.setSaved(any())).thenAnswer((_) async {});
    });

    Widget buildView({VoidCallback? onInteracted}) {
      return MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<VideoSaveCubit>.value(
            value: cubit,
            child: SaveActionView(onInteracted: onInteracted),
          ),
        ),
      );
    }

    VideoActionButton actionButton(WidgetTester tester) =>
        tester.widget<VideoActionButton>(find.byType(VideoActionButton));

    group('renders', () {
      testWidgets('a white bookmark with no text when not saved', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(
          const VideoSaveState(status: VideoSaveStatus.notSaved),
        );
        await tester.pumpWidget(buildView());

        final button = actionButton(tester);
        expect(button.icon, equals(DivineIconName.bookmarkSimple));
        expect(button.iconColor, equals(VineTheme.whiteText));
        expect(button.semanticLabel, equals(l10n.videoActionSave));
        expect(
          find.descendant(
            of: find.byType(VideoActionButton),
            matching: find.byType(Text),
          ),
          findsNothing,
        );
      });

      testWidgets('a tinted bookmark offering removal when saved', (
        tester,
      ) async {
        when(
          () => cubit.state,
        ).thenReturn(const VideoSaveState(status: VideoSaveStatus.saved));
        await tester.pumpWidget(buildView());

        final button = actionButton(tester);
        expect(button.iconColor, equals(VineTheme.vineGreen));
        expect(button.semanticLabel, equals(l10n.shareSheetRemoveFromSaved));
      });

      testWidgets('a spinner while a toggle runs', (tester) async {
        when(() => cubit.state).thenReturn(
          const VideoSaveState(
            status: VideoSaveStatus.notSaved,
            isSaving: true,
          ),
        );
        await tester.pumpWidget(buildView());

        expect(actionButton(tester).isLoading, isTrue);
      });
    });

    group('interactions', () {
      testWidgets(
        'tapping an unsaved video requests Save and reports the interaction',
        (
          tester,
        ) async {
          when(() => cubit.state).thenReturn(const VideoSaveState());
          var interactions = 0;
          await tester.pumpWidget(
            buildView(onInteracted: () => interactions++),
          );

          await tester.tap(find.byType(VideoActionButton));
          await tester.pump();

          verify(() => cubit.setSaved(true)).called(1);
          expect(interactions, equals(1));
        },
      );

      testWidgets('tapping a saved video requests removal', (tester) async {
        when(() => cubit.state).thenReturn(
          const VideoSaveState(status: VideoSaveStatus.saved),
        );
        await tester.pumpWidget(buildView());

        await tester.tap(find.byType(VideoActionButton));
        await tester.pump();

        verify(() => cubit.setSaved(false)).called(1);
      });

      testWidgets('shows a snackbar when the video is saved', (tester) async {
        whenListen(
          cubit,
          Stream.value(
            VideoSaveState(
              status: VideoSaveStatus.saved,
              result: VideoContentSaveResult(succeeded: true),
            ),
          ),
          initialState: const VideoSaveState(
            status: VideoSaveStatus.notSaved,
          ),
        );
        await tester.pumpWidget(buildView());
        await tester.pump();

        expect(find.text(l10n.shareAddedToBookmarks), findsOneWidget);
      });

      testWidgets('shows an error snackbar when the save fails', (
        tester,
      ) async {
        whenListen(
          cubit,
          Stream.value(
            VideoSaveState(
              status: VideoSaveStatus.notSaved,
              result: VideoContentSaveResult(
                succeeded: false,
                failure: BookmarkToggleFailure.timedOut,
              ),
            ),
          ),
          initialState: const VideoSaveState(
            status: VideoSaveStatus.notSaved,
          ),
        );
        await tester.pumpWidget(buildView());
        await tester.pump();

        expect(find.text(l10n.profileSetupNoRelaysConnected), findsOneWidget);
      });
    });

    group('preview', () {
      testWidgets('reports the tap without a cubit', (tester) async {
        var interactions = 0;
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SaveActionButton.preview(
                  onInteracted: () => interactions++,
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byType(VideoActionButton));
        await tester.pump();

        expect(interactions, equals(1));
        expect(actionButton(tester).isLoading, isFalse);
      });
    });
  });
}
