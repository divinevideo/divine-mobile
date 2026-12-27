// ABOUTME: Tests for DraftsTab widget
// ABOUTME: Verifies drafts list, loading, error, and empty states

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show UserProfile;
import 'package:openvine/blocs/clips_library/clips_library_bloc.dart';
import 'package:openvine/blocs/drafts_library/draft_clip_conversion_cubit.dart';
import 'package:openvine/blocs/drafts_library/drafts_library_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/generated/app_localizations_en.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/models/video_publish/video_publish_provider_state.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/screens/video_editor/video_editor_screen.dart';
import 'package:openvine/services/video_dm_outbox.dart';
import 'package:openvine/widgets/library/drafts_tab.dart';
import 'package:openvine/widgets/library/empty_library_state.dart';
import 'package:openvine/widgets/video_clip/video_clip_hero.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../helpers/test_provider_overrides.dart';

class _MockDraftsLibraryBloc
    extends MockBloc<DraftsLibraryEvent, DraftsLibraryState>
    implements DraftsLibraryBloc {}

class _MockClipsLibraryBloc
    extends MockBloc<ClipsLibraryEvent, ClipsLibraryState>
    implements ClipsLibraryBloc {}

class _MockDraftClipConversionCubit extends MockCubit<DraftClipConversionStatus>
    implements DraftClipConversionCubit {}

class _MockOutbox extends Mock implements VideoDmOutbox {}

class _TestNostrSession extends NostrSession {
  @override
  NostrSessionReadiness build() =>
      const NostrSessionReadiness.identityKnown(pubkey: _senderPubkey);
}

const _senderPubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _recipientPubkey =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

class _RecordingPublisher extends VideoPublishNotifier {
  final published = <DivineVideoDraft>[];
  final clearRequests = <bool>[];
  Completer<void>? pendingClear;

  @override
  Future<void> clearAll({bool keepAutosavedDraft = false}) async {
    clearRequests.add(keepAutosavedDraft);
    await pendingClear?.future;
  }

  @override
  VideoPublishProviderState build() => const VideoPublishProviderState();
  @override
  Future<void> publishVideo(
    BuildContext context,
    DivineVideoDraft draft,
  ) async {
    published.add(draft);
  }
}

DivineVideoClip _createTestClip([String id = 'clip_1']) => DivineVideoClip(
  id: id,
  video: EditorVideo.file('/tmp/test.mp4'),
  duration: const Duration(seconds: 6),
  recordedAt: DateTime(2025),
  originalAspectRatio: 9 / 16,
  targetAspectRatio: .vertical,
);

void main() {
  final en = AppLocalizationsEn();

  group(DraftsTab, () {
    late _MockDraftsLibraryBloc mockBloc;
    late _MockDraftClipConversionCubit conversionCubit;

    DraftSummary createDraft({
      String? id,
      String title = 'Test Draft',
      PublishStatus status = PublishStatus.draft,
      // Defaults to one clip because a draft without any is not a state the
      // library can produce — and post eligibility keys off having something
      // to publish.
      List<DivineVideoClip>? clips,
      DivineVideoClip? finalRenderedClip,
    }) {
      return DraftSummary.fromDraft(
        DivineVideoDraft(
          id: id ?? 'draft-${DateTime.now().millisecondsSinceEpoch}',
          clips: clips ?? [_createTestClip()],
          title: title,
          description: 'Test Description',
          hashtags: const {},
          selectedApproach: 'default',
          createdAt: DateTime(2026),
          lastModified: DateTime(2026),
          publishStatus: status,
          publishAttempts: 0,
          finalRenderedClip: finalRenderedClip,
        ),
      );
    }

    setUp(() {
      mockBloc = _MockDraftsLibraryBloc();
      conversionCubit = _MockDraftClipConversionCubit();
    });

    Widget buildWidget({
      bool isSelectionMode = true,
      _RecordingPublisher? publisher,
    }) {
      return ProviderScope(
        overrides: [
          if (publisher != null)
            videoPublishProvider.overrideWith(() => publisher),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider<DraftsLibraryBloc>.value(value: mockBloc),
                BlocProvider<DraftClipConversionCubit>.value(
                  value: conversionCubit,
                ),
              ],
              child: DraftsTab(showRecordButton: isSelectionMode),
            ),
          ),
        ),
      );
    }

    group('renders', () {
      testWidgets('loading indicator when initial state', (tester) async {
        when(() => mockBloc.state).thenReturn(const DraftsLibraryInitial());

        await tester.pumpWidget(buildWidget());

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      });

      testWidgets('loading indicator when loading state', (tester) async {
        when(() => mockBloc.state).thenReturn(const DraftsLibraryLoading());

        await tester.pumpWidget(buildWidget());

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      });

      testWidgets('friendly error and retry when error state', (tester) async {
        when(() => mockBloc.state).thenReturn(const DraftsLibraryError());

        await tester.pumpWidget(buildWidget());

        expect(find.text(en.libraryCouldNotLoadDrafts), findsOneWidget);
        expect(find.text(en.searchTryAgain), findsOneWidget);
        expect(find.text('Failed to load drafts'), findsNothing);
      });

      testWidgets('$EmptyLibraryState when no drafts', (tester) async {
        when(
          () => mockBloc.state,
        ).thenReturn(const DraftsLibraryLoaded(drafts: []));

        await tester.pumpWidget(buildWidget());

        expect(find.byType(EmptyLibraryState), findsOneWidget);
        expect(find.text(en.libraryNoDraftsYetTitle), findsOneWidget);
      });

      testWidgets('drafts list when drafts are loaded', (tester) async {
        when(() => mockBloc.state).thenReturn(
          DraftsLibraryLoaded(
            drafts: [
              createDraft(id: 'draft1', title: 'Draft 1'),
              createDraft(id: 'draft2', title: 'Draft 2'),
            ],
          ),
        );

        await tester.pumpWidget(buildWidget());

        expect(find.byType(CustomScrollView), findsOneWidget);
        expect(find.byType(DraftListTile), findsNWidgets(2));
      });

      testWidgets('keeps the last draft above the system navigation bar', (
        tester,
      ) async {
        const navigationBarHeight = 48.0;
        final devicePixelRatio = tester.view.devicePixelRatio;
        tester.view.viewPadding = FakeViewPadding(
          bottom: navigationBarHeight * devicePixelRatio,
        );
        tester.view.padding = FakeViewPadding(
          bottom: navigationBarHeight * devicePixelRatio,
        );
        addTearDown(tester.view.resetViewPadding);
        addTearDown(tester.view.resetPadding);
        when(() => mockBloc.state).thenReturn(
          DraftsLibraryLoaded(
            drafts: [
              for (var i = 0; i < 20; i++)
                createDraft(id: 'draft$i', title: 'Draft $i'),
            ],
          ),
        );

        await tester.pumpWidget(buildWidget());
        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -10000),
        );
        await tester.pumpAndSettle();

        final lastTile = find.ancestor(
          of: find.text('Draft 19'),
          matching: find.byType(DraftListTile),
        );
        final screenHeight = tester.view.physicalSize.height / devicePixelRatio;
        expect(
          tester.getRect(lastTile).bottom,
          lessThanOrEqualTo(screenHeight - navigationBarHeight),
        );
      });

      testWidgets('shows autosaved draft with in-progress badge', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          DraftsLibraryLoaded(
            drafts: [
              createDraft(
                id: VideoEditorConstants.autoSaveId,
                title: 'Autosaved',
              ),
              createDraft(id: 'real-draft', title: 'Real Draft'),
            ],
          ),
        );

        await tester.pumpWidget(buildWidget());

        expect(find.byType(DraftListTile), findsNWidgets(2));
        expect(find.text('Autosaved'), findsOneWidget);
        expect(find.text(en.libraryDraftInProgressBadge), findsOneWidget);
      });
    });

    group('opening a draft', () {
      late _MockClipsLibraryBloc clipsBloc;

      setUp(() => clipsBloc = _MockClipsLibraryBloc());

      Future<GoRouter> openEditor(
        WidgetTester tester,
        _RecordingPublisher publisher,
        ValueNotifier<bool> showLibrary,
      ) async {
        when(() => mockBloc.state).thenReturn(
          DraftsLibraryLoaded(drafts: [createDraft(id: 'draft1')]),
        );
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: ValueListenableBuilder<bool>(
                  valueListenable: showLibrary,
                  builder: (context, visible, child) => visible
                      ? MultiBlocProvider(
                          providers: [
                            BlocProvider<DraftsLibraryBloc>.value(
                              value: mockBloc,
                            ),
                            BlocProvider<ClipsLibraryBloc>.value(
                              value: clipsBloc,
                            ),
                          ],
                          child: const DraftsTab(showRecordButton: false),
                        )
                      : const Text('Library closed'),
                ),
              ),
            ),
            GoRoute(
              path: VideoEditorScreen.draftPathWithId,
              builder: (context, state) {
                final draftId = state.pathParameters['draftId'];
                final origin = state
                    .uri
                    .queryParameters[VideoEditorScreen.originQueryParameter];
                return Scaffold(body: Text('Editor $draftId $origin'));
              },
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [videoPublishProvider.overrideWith(() => publisher)],
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
            ),
          ),
        );
        await tester.tap(find.byType(DraftListTile));
        await tester.pumpAndSettle();
        expect(
          find.text('Editor draft1 ${VideoEditorScreen.libraryOrigin}'),
          findsOneWidget,
        );
        expect(publisher.clearRequests, [true]);
        return router;
      }

      testWidgets(
        'cleans up when the library closes before the editor returns',
        (
          tester,
        ) async {
          final publisher = _RecordingPublisher();
          final showLibrary = ValueNotifier(true);
          addTearDown(showLibrary.dispose);
          final router = await openEditor(tester, publisher, showLibrary);

          showLibrary.value = false;
          await tester.pumpAndSettle();
          expect(find.byType(DraftsTab, skipOffstage: false), findsNothing);
          expect(
            find.text('Editor draft1 ${VideoEditorScreen.libraryOrigin}'),
            findsOneWidget,
          );
          router.pop();
          await tester.pumpAndSettle();

          expect(find.text('Library closed'), findsOneWidget);
          expect(publisher.clearRequests, [true, true]);
          verifyNever(() => mockBloc.add(const DraftsLibraryLoadRequested()));
          verifyNever(() => clipsBloc.add(const ClipsLibraryClipsChanged()));
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets('cleans up and reloads on a normal editor return', (
        tester,
      ) async {
        final publisher = _RecordingPublisher();
        final showLibrary = ValueNotifier(true);
        addTearDown(showLibrary.dispose);
        final router = await openEditor(tester, publisher, showLibrary);

        router.pop();
        await tester.pumpAndSettle();

        expect(publisher.clearRequests, [true, true]);
        expect(find.byType(DraftListTile), findsOneWidget);
        verify(() => mockBloc.add(const DraftsLibraryLoadRequested()))
            .called(1);
        // A clip the editor saved to the library shows without reopening it.
        verify(() => clipsBloc.add(const ClipsLibraryClipsChanged())).called(1);
        expect(tester.takeException(), isNull);
      });

      testWidgets('does not reload a library removed during return cleanup', (
        tester,
      ) async {
        final publisher = _RecordingPublisher();
        final showLibrary = ValueNotifier(true);
        addTearDown(showLibrary.dispose);
        final router = await openEditor(tester, publisher, showLibrary);
        final pendingClear = Completer<void>();
        publisher.pendingClear = pendingClear;

        router.pop();
        await tester.pumpAndSettle();
        expect(publisher.clearRequests, [true, true]);
        verifyNever(() => mockBloc.add(const DraftsLibraryLoadRequested()));
        showLibrary.value = false;
        await tester.pumpAndSettle();
        pendingClear.complete();
        await tester.pumpAndSettle();

        expect(find.text('Library closed'), findsOneWidget);
        verifyNever(() => mockBloc.add(const DraftsLibraryLoadRequested()));
        verifyNever(() => clipsBloc.add(const ClipsLibraryClipsChanged()));
        expect(tester.takeException(), isNull);
      });
    });

    group('post action', () {
      // #5203 hid this action for drafts with no cached render, because
      // publishing one shipped the raw recording without its editor layers.
      // Publish now renders on demand with those layers restored, so the
      // action stays available.
      testWidgets(
        'a local draft is labelled and offers edit without delivery shortcuts',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            DraftsLibraryLoaded(
              drafts: [
                createDraft(id: 'local', status: PublishStatus.localOnly),
              ],
            ),
          );
          await tester.pumpWidget(buildWidget());
          expect(find.textContaining(en.videoAudienceOnlyMe), findsOneWidget);
          await tester.tap(find.bySemanticsLabel(en.videoActionMoreOptions));
          await tester.pumpAndSettle();
          expect(find.text(en.libraryDraftActionPost), findsNothing);
          expect(find.text(en.libraryDraftActionShare), findsNothing);
          expect(find.text(en.libraryDraftActionConvertToClip), findsNothing);
          expect(find.text(en.libraryDraftActionEdit), findsOneWidget);
          expect(find.text(en.libraryDraftActionDuplicate), findsOneWidget);
        },
      );

      testWidgets('shows post action when draft has no final render', (
        tester,
      ) async {
        when(
          () => mockBloc.state,
        ).thenReturn(DraftsLibraryLoaded(drafts: [createDraft(id: 'draft1')]));

        await tester.pumpWidget(buildWidget());
        await tester.tap(find.bySemanticsLabel(en.videoActionMoreOptions));
        await tester.pumpAndSettle();

        expect(find.text(en.libraryDraftActionPost), findsOneWidget);
        expect(find.text(en.libraryDraftActionShare), findsOneWidget);
        expect(find.text(en.libraryDraftActionEdit), findsOneWidget);
        expect(find.text(en.libraryDraftActionDelete), findsOneWidget);
      });

      testWidgets('shows post action when draft has a final render', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          DraftsLibraryLoaded(
            drafts: [
              createDraft(id: 'draft1', finalRenderedClip: _createTestClip()),
            ],
          ),
        );

        await tester.pumpWidget(buildWidget());
        await tester.tap(find.bySemanticsLabel(en.videoActionMoreOptions));
        await tester.pumpAndSettle();

        expect(find.text(en.libraryDraftActionPost), findsOneWidget);
      });

      testWidgets(
        'an unresolved episode can be retried without opening an editor',
        (
          tester,
        ) async {
          when(() => mockBloc.state).thenReturn(
            DraftsLibraryLoaded(
              drafts: [
                DraftSummary(
                  id: 'draft_publish_1',
                  title: 'Parked series',
                  lastModified: DateTime(2026),
                  publishStatus: PublishStatus.draft,
                  clipCount: 1,
                  hasUnresolvedSeriesPart: true,
                ),
              ],
            ),
          );
          await tester.pumpWidget(buildWidget());
          await tester.tap(find.byType(DraftListTile));
          await tester.pumpAndSettle();

          expect(find.text(en.libraryDraftActionPost), findsOneWidget);
          expect(find.text(en.libraryDraftActionEdit), findsNothing);
          verifyNever(() => mockBloc.loadDraftForPost(any()));
        },
      );

      testWidgets('loads a full draft only after Post is selected', (
        tester,
      ) async {
        final publisher = _RecordingPublisher();
        final full = DivineVideoDraft.create(
          id: 'draft1',
          clips: [_createTestClip()],
          title: 'Latest saved title',
          description: '',
          hashtags: {},
          selectedApproach: 'video',
          editorStateHistory: {
            'history': ['saved undo state'],
          },
        );
        when(
          () => mockBloc.state,
        ).thenReturn(DraftsLibraryLoaded(drafts: [createDraft(id: 'draft1')]));
        when(() => mockBloc.loadDraftForPost('draft1'))
            .thenAnswer((_) async => full);
        await tester.pumpWidget(buildWidget(publisher: publisher));
        await tester.tap(find.bySemanticsLabel(en.videoActionMoreOptions));
        await tester.pumpAndSettle();
        verifyNever(() => mockBloc.loadDraftForPost(any()));
        await tester.tap(find.text(en.libraryDraftActionPost));
        await tester.pumpAndSettle();
        verify(() => mockBloc.loadDraftForPost('draft1')).called(1);
        expect(publisher.published, [same(full)]);
      });

      testWidgets('reports a draft removed before Post without publishing', (
        tester,
      ) async {
        final publisher = _RecordingPublisher();
        when(
          () => mockBloc.state,
        ).thenReturn(DraftsLibraryLoaded(drafts: [createDraft(id: 'draft1')]));
        when(() => mockBloc.loadDraftForPost('draft1'))
            .thenAnswer((_) async => null);
        await tester.pumpWidget(buildWidget(publisher: publisher));
        await tester.tap(find.bySemanticsLabel(en.videoActionMoreOptions));
        await tester.pumpAndSettle();
        await tester.tap(find.text(en.libraryDraftActionPost));
        await tester.pumpAndSettle();
        expect(publisher.published, isEmpty);
        expect(find.text(en.commonSomethingWentWrong), findsOneWidget);
      });
    });

    testWidgets('choosing a person requires confirmation before sending', (
      tester,
    ) async {
      final outbox = _MockOutbox();
      final profiles = createMockProfileRepository();
      when(
        profiles.watchVanishedPubkeys,
      ).thenAnswer((_) => const Stream<Set<String>>.empty());
      final contact = UserProfile(
        pubkey: _recipientPubkey,
        displayName: 'Casey',
        rawData: const {},
        createdAt: DateTime.utc(2026),
        eventId: _recipientPubkey,
      );
      when(
        () => profiles.getCachedProfile(pubkey: _recipientPubkey),
      ).thenAnswer((_) async => contact);
      when(
        () => mockBloc.state,
      ).thenReturn(DraftsLibraryLoaded(drafts: [createDraft(id: 'draft1')]));

      await tester.pumpWidget(
        testMaterialApp(
          theme: VineTheme.theme,
          mockAuthService: createMockAuthService(
            currentPublicKeyHex: _senderPubkey,
          ),
          mockProfileRepository: profiles,
          mockFollowRepository: createMockFollowRepository(
            followingPubkeys: [_recipientPubkey],
          ),
          additionalOverrides: [
            nostrSessionProvider.overrideWith(_TestNostrSession.new),
            isDmRestrictedProvider.overrideWithValue(false),
            videoDmOutboxProvider.overrideWithValue(outbox),
          ],
          home: Scaffold(
            body: BlocProvider<DraftsLibraryBloc>.value(
              value: mockBloc,
              child: const DraftsTab(showRecordButton: false),
            ),
          ),
        ),
      );

      await tester.tap(find.bySemanticsLabel(en.videoActionMoreOptions));
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.libraryDraftActionShare));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Casey'));
      await tester.pumpAndSettle();

      expect(find.text(en.libraryDraftShareConfirm('Casey')), findsOneWidget);
      expect(find.text(en.libraryDraftShareNotice), findsOneWidget);
      verifyNever(() => mockBloc.loadDraftForShare('draft1'));
      verifyZeroInteractions(outbox);

      await tester.tap(find.text(en.commonCancel));
      await tester.pumpAndSettle();

      expect(find.text('Test Draft'), findsOneWidget);
      verifyNever(() => mockBloc.loadDraftForShare('draft1'));
      verifyZeroInteractions(outbox);
    });

    group('duplicate action', () {
      testWidgets('shows duplicate action in the options menu', (tester) async {
        when(
          () => mockBloc.state,
        ).thenReturn(DraftsLibraryLoaded(drafts: [createDraft(id: 'draft1')]));

        await tester.pumpWidget(buildWidget());
        await tester.tap(find.bySemanticsLabel(en.videoActionMoreOptions));
        await tester.pumpAndSettle();

        expect(find.text(en.libraryDraftActionDuplicate), findsOneWidget);
      });

      testWidgets(
        'dispatches duplicate event with a numbered copy title when tapped',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            DraftsLibraryLoaded(
              drafts: [createDraft(id: 'draft1', title: 'My Project')],
            ),
          );

          await tester.pumpWidget(buildWidget());
          await tester.tap(find.bySemanticsLabel(en.videoActionMoreOptions));
          await tester.pumpAndSettle();
          await tester.tap(find.text(en.libraryDraftActionDuplicate));
          await tester.pumpAndSettle();

          verify(
            () => mockBloc.add(
              DraftsLibraryDuplicateRequested(
                'draft1',
                newTitle: en.libraryDraftCopyTitle('My Project', 1),
              ),
            ),
          ).called(1);
        },
      );

      testWidgets('numbers the next copy instead of stacking suffixes', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          DraftsLibraryLoaded(
            drafts: [
              createDraft(id: 'copy', title: 'My Project (copy 1)'),
              createDraft(id: 'orig', title: 'My Project'),
            ],
          ),
        );

        await tester.pumpWidget(buildWidget());
        // First tile is the existing copy; open its options menu.
        await tester.tap(
          find.bySemanticsLabel(en.videoActionMoreOptions).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(en.libraryDraftActionDuplicate));
        await tester.pumpAndSettle();

        verify(
          () => mockBloc.add(
            DraftsLibraryDuplicateRequested(
              'copy',
              newTitle: en.libraryDraftCopyTitle('My Project', 2),
            ),
          ),
        ).called(1);
      });

      testWidgets('duplicate of an untitled draft keeps a null title', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          DraftsLibraryLoaded(
            drafts: [createDraft(id: 'draft1', title: '')],
          ),
        );

        await tester.pumpWidget(buildWidget());
        await tester.tap(find.bySemanticsLabel(en.videoActionMoreOptions));
        await tester.pumpAndSettle();
        await tester.tap(find.text(en.libraryDraftActionDuplicate));
        await tester.pumpAndSettle();

        verify(
          () => mockBloc.add(const DraftsLibraryDuplicateRequested('draft1')),
        ).called(1);
      });
    });

    group('convert to clip action', () {
      testWidgets('starts converting the draft when tapped', (tester) async {
        when(
          () => mockBloc.state,
        ).thenReturn(DraftsLibraryLoaded(drafts: [createDraft(id: 'draft1')]));
        when(() => conversionCubit.convert(any())).thenAnswer((_) async {});

        await tester.pumpWidget(buildWidget());
        await tester.tap(find.bySemanticsLabel(en.videoActionMoreOptions));
        await tester.pumpAndSettle();
        await tester.tap(find.text(en.libraryDraftActionConvertToClip));
        await tester.pumpAndSettle();

        verify(() => conversionCubit.convert('draft1')).called(1);
      });
    });

    // Any write to the drafts table reloads the list, and a reload that fails
    // replaces the list the options sheet was opened from. The actions must
    // still run once the sheet closes (Crashlytics
    // a8c821212ea690bd4ecf96e4a9d696c9).
    group('when the list reloads behind the options sheet', () {
      Future<StreamController<DraftsLibraryState>> pumpWithOptionsOpen(
        WidgetTester tester,
        DraftSummary draft, {
        _RecordingPublisher? publisher,
      }) async {
        final states = StreamController<DraftsLibraryState>();
        addTearDown(states.close);
        whenListen(
          mockBloc,
          states.stream,
          initialState: DraftsLibraryLoaded(drafts: [draft]),
        );
        await tester.pumpWidget(buildWidget(publisher: publisher));
        await tester.tap(find.bySemanticsLabel(en.videoActionMoreOptions));
        await tester.pumpAndSettle();
        return states;
      }

      Future<void> reloadList(
        WidgetTester tester,
        StreamController<DraftsLibraryState> states,
        DraftSummary draft,
      ) async {
        // One pump delivers each state, the next builds it.
        states.add(const DraftsLibraryError());
        await tester.pump();
        await tester.pump();
        expect(find.byType(CustomScrollView), findsNothing);
        states.add(DraftsLibraryLoaded(drafts: [draft]));
        await tester.pump();
        await tester.pump();
      }

      testWidgets('still converts the draft to a clip', (tester) async {
        final draft = createDraft(id: 'draft1');
        when(() => conversionCubit.convert(any())).thenAnswer((_) async {});
        final states = await pumpWithOptionsOpen(tester, draft);

        await reloadList(tester, states, draft);
        await tester.tap(find.text(en.libraryDraftActionConvertToClip));
        await tester.pumpAndSettle();

        verify(() => conversionCubit.convert('draft1')).called(1);
      });

      testWidgets('still duplicates the draft', (tester) async {
        final draft = createDraft(id: 'draft1', title: 'My Project');
        final states = await pumpWithOptionsOpen(tester, draft);

        await reloadList(tester, states, draft);
        await tester.tap(find.text(en.libraryDraftActionDuplicate));
        await tester.pumpAndSettle();

        verify(
          () => mockBloc.add(
            DraftsLibraryDuplicateRequested(
              'draft1',
              newTitle: en.libraryDraftCopyTitle('My Project', 1),
            ),
          ),
        ).called(1);
      });

      testWidgets('still asks before deleting the draft', (tester) async {
        final draft = createDraft(id: 'draft1');
        final states = await pumpWithOptionsOpen(tester, draft);

        await reloadList(tester, states, draft);
        await tester.tap(find.text(en.libraryDraftActionDelete));
        await tester.pumpAndSettle();

        expect(find.text(en.libraryDeleteDraftTitle), findsOneWidget);
      });

      testWidgets('still publishes a draft whose load outlasts the reload', (
        tester,
      ) async {
        final publisher = _RecordingPublisher();
        final draft = createDraft(id: 'draft1');
        final full = DivineVideoDraft.create(
          id: 'draft1',
          clips: [_createTestClip()],
          title: 'Test Draft',
          description: '',
          hashtags: {},
          selectedApproach: 'video',
        );
        final load = Completer<DivineVideoDraft?>();
        when(
          () => mockBloc.loadDraftForPost('draft1'),
        ).thenAnswer((_) => load.future);
        final states = await pumpWithOptionsOpen(
          tester,
          draft,
          publisher: publisher,
        );

        await tester.tap(find.text(en.libraryDraftActionPost));
        await tester.pumpAndSettle();
        await reloadList(tester, states, draft);
        load.complete(full);
        await tester.pumpAndSettle();

        expect(publisher.published, [same(full)]);
      });
    });

    group('snackbar feedback', () {
      Future<void> pumpWithEmittedState(
        WidgetTester tester,
        DraftsLibraryState emitted,
      ) async {
        final drafts = [createDraft(id: 'draft1')];
        whenListen(
          mockBloc,
          Stream<DraftsLibraryState>.value(emitted),
          initialState: DraftsLibraryLoaded(drafts: drafts),
        );

        await tester.pumpWidget(buildWidget());
        await tester.pump(); // deliver the emitted state
        await tester.pump(); // start the snackbar entrance animation
      }

      testWidgets('shows the duplicated snackbar on '
          '$DraftsLibraryDraftDuplicated', (tester) async {
        await pumpWithEmittedState(
          tester,
          DraftsLibraryDraftDuplicated(drafts: [createDraft(id: 'draft1')]),
        );

        expect(find.text(en.libraryDraftDuplicatedSnackbar), findsOneWidget);
      });

      testWidgets('shows the duplicate-failed snackbar on '
          '$DraftsLibraryDuplicateFailed', (tester) async {
        await pumpWithEmittedState(
          tester,
          DraftsLibraryDuplicateFailed(drafts: [createDraft(id: 'draft1')]),
        );

        expect(
          find.text(en.libraryDraftDuplicateFailedSnackbar),
          findsOneWidget,
        );
      });

      testWidgets('shows the deleted snackbar on $DraftsLibraryDraftDeleted', (
        tester,
      ) async {
        await pumpWithEmittedState(
          tester,
          const DraftsLibraryDraftDeleted(drafts: []),
        );

        expect(find.text(en.libraryDraftDeletedSnackbar), findsOneWidget);
      });

      testWidgets('shows the delete-failed snackbar on '
          '$DraftsLibraryDeleteFailed', (tester) async {
        await pumpWithEmittedState(
          tester,
          DraftsLibraryDeleteFailed(drafts: [createDraft(id: 'draft1')]),
        );

        expect(find.text(en.libraryDraftDeleteFailedSnackbar), findsOneWidget);
      });
    });
  });

  group(DraftListTile, () {
    DraftSummary createDraft({
      String? id,
      String title = 'Test Draft',
      DateTime? lastModified,
    }) {
      return DraftSummary.fromDraft(
        DivineVideoDraft(
          id: id ?? 'draft-${DateTime.now().millisecondsSinceEpoch}',
          clips: const [],
          title: title,
          description: 'Test Description',
          hashtags: const {},
          selectedApproach: 'default',
          createdAt: DateTime(2026),
          lastModified: lastModified ?? DateTime(2026),
          publishStatus: PublishStatus.draft,
          publishAttempts: 0,
        ),
      );
    }

    Widget buildWidget({
      required DraftSummary draft,
      VoidCallback? onTap,
      VoidCallback? onOpenMore,
      bool enableShrink = false,
    }) {
      return MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: VineTheme.theme,
        home: Scaffold(
          body: DraftListTile(
            draft: draft,
            onTap: onTap,
            onOpenMore: onOpenMore,
            enableShrink: enableShrink,
          ),
        ),
      );
    }

    testWidgets('renders draft title', (tester) async {
      await tester.pumpWidget(
        buildWidget(draft: createDraft(title: 'My Video Draft')),
      );

      expect(find.text('My Video Draft'), findsOneWidget);
    });

    testWidgets('shows untitled when title is empty', (tester) async {
      await tester.pumpWidget(buildWidget(draft: createDraft(title: '')));

      expect(find.text(en.draftUntitled), findsOneWidget);
    });

    testWidgets('fills the leading tile with the video placeholder when the '
        'draft has no thumbnail', (tester) async {
      await tester.pumpWidget(buildWidget(draft: createDraft()));

      final placeholder = find.byType(VideoClipThumbnailPlaceholder);
      expect(placeholder, findsOneWidget);
      expect(tester.getSize(placeholder), const Size.square(40));
    });

    testWidgets('shows in-progress badge for autosaved draft', (tester) async {
      await tester.pumpWidget(
        buildWidget(draft: createDraft(id: VideoEditorConstants.autoSaveId)),
      );

      expect(find.text(en.libraryDraftInProgressBadge), findsOneWidget);
    });

    testWidgets('calls onTap when tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        buildWidget(draft: createDraft(), onTap: () => tapped = true),
      );

      await tester.tap(find.byType(InkWell).first);
      expect(tapped, isTrue);
    });

    testWidgets('shows more button when onOpenMore is provided', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildWidget(draft: createDraft(), onOpenMore: () {}),
      );

      expect(find.bySemanticsLabel(en.videoActionMoreOptions), findsOneWidget);
    });
  });
}
