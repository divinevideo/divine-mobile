// ABOUTME: Tests for the list of drafts the DM composer can send: loading,
// ABOUTME: picking a draft, the empty library and retrying a failed load.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/drafts_library/drafts_library_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/screens/inbox/conversation/dm_draft_picker.dart';
import 'package:openvine/widgets/library/drafts_tab.dart';
import 'package:openvine/widgets/library/empty_library_state.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

class _MockDraftsLibraryBloc
    extends MockBloc<DraftsLibraryEvent, DraftsLibraryState>
    implements DraftsLibraryBloc {}

DraftSummary _draft(String id, String title) => DraftSummary.fromDraft(
  DivineVideoDraft(
    id: id,
    clips: [
      DivineVideoClip(
        id: '$id-clip',
        video: EditorVideo.file('/tmp/$id.mp4'),
        duration: const Duration(seconds: 6),
        recordedAt: DateTime(2026),
        originalAspectRatio: 9 / 16,
        targetAspectRatio: .vertical,
      ),
    ],
    title: title,
    description: '',
    hashtags: const {},
    selectedApproach: 'default',
    createdAt: DateTime(2026),
    lastModified: DateTime(2026),
    publishStatus: PublishStatus.draft,
    publishAttempts: 0,
  ),
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(DmDraftPickerList, () {
    late _MockDraftsLibraryBloc bloc;
    late List<DraftSummary> picked;

    setUpAll(() {
      registerFallbackValue(const DraftsLibraryLoadRequested());
    });

    setUp(() {
      bloc = _MockDraftsLibraryBloc();
      picked = [];
    });

    /// Pumps the list, on a painted background such as the sheet's when
    /// [onSheetBackground] is set.
    Future<void> pumpList(
      WidgetTester tester, {
      bool onSheetBackground = false,
    }) async {
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);
      final Widget list = DmDraftPickerList(
        scrollController: scrollController,
        onSelected: (_, draft) async => picked.add(draft),
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          home: Scaffold(
            body: BlocProvider<DraftsLibraryBloc>.value(
              value: bloc,
              child: onSheetBackground
                  ? ColoredBox(color: VineTheme.surfaceBackground, child: list)
                  : list,
            ),
          ),
        ),
      );
    }

    group('renders', () {
      testWidgets('a spinner while the drafts load', (tester) async {
        when(() => bloc.state).thenReturn(const DraftsLibraryLoading());

        await pumpList(tester);

        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
        expect(find.byType(DraftListTile), findsNothing);
      });

      testWidgets('one tile per draft', (tester) async {
        when(() => bloc.state).thenReturn(
          DraftsLibraryLoaded(
            drafts: [_draft('a', 'Beach day'), _draft('b', 'Cat loop')],
          ),
        );

        await pumpList(tester);

        expect(find.byType(DraftListTile), findsNWidgets(2));
        expect(find.text('Beach day'), findsOneWidget);
        expect(find.text('Cat loop'), findsOneWidget);
      });

      testWidgets('its tiles on the sheet background without an error', (
        tester,
      ) async {
        when(() => bloc.state).thenReturn(
          DraftsLibraryLoaded(drafts: [_draft('a', 'Beach day')]),
        );

        await pumpList(tester, onSheetBackground: true);

        expect(find.byType(DraftListTile), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('the empty library without a record button', (tester) async {
        when(
          () => bloc.state,
        ).thenReturn(const DraftsLibraryLoaded(drafts: []));

        await pumpList(tester);

        expect(find.byType(EmptyLibraryState), findsOneWidget);
        expect(find.text(l10n.libraryNoDraftsYetTitle), findsOneWidget);
        expect(find.byType(DivineButton), findsNothing);
      });
    });

    group('interactions', () {
      testWidgets('tapping a draft picks that draft', (tester) async {
        final second = _draft('b', 'Cat loop');
        when(() => bloc.state).thenReturn(
          DraftsLibraryLoaded(drafts: [_draft('a', 'Beach day'), second]),
        );

        await pumpList(tester);
        await tester.tap(find.text('Cat loop'));
        await tester.pump();

        expect(picked, equals([second]));
      });

      testWidgets('try again reloads the drafts after a failed load', (
        tester,
      ) async {
        when(() => bloc.state).thenReturn(const DraftsLibraryError());

        await pumpList(tester);
        expect(find.text(l10n.libraryCouldNotLoadDrafts), findsOneWidget);
        await tester.tap(find.text(l10n.searchTryAgain));
        await tester.pump();

        verify(
          () => bloc.add(any(that: isA<DraftsLibraryLoadRequested>())),
        ).called(1);
      });
    });
  });
}
