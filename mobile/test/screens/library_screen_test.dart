// ABOUTME: Tests for LibraryScreen - browsing and managing saved clips/drafts
// ABOUTME: Covers tabs, navigation, empty states, and clip selection flows

import 'dart:async';
import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart'
    show ValueListenable, ValueNotifier, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as models;
import 'package:openvine/blocs/clips_library/clips_library_bloc.dart';
import 'package:openvine/blocs/drafts_library/draft_clip_conversion_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/generated/app_localizations_en.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_category.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/models/video_publish/video_publish_provider_state.dart';
import 'package:openvine/models/video_publish/video_publish_state.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/clip_provenance_providers.dart';
import 'package:openvine/providers/draft_clip_conversions_provider.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/video_clip_import_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/clip_gallery_save/clip_gallery_save_warning_page.dart';
import 'package:openvine/screens/gallery_clip_import/gallery_clip_import_page.dart';
import 'package:openvine/screens/library_screen.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:openvine/services/video_clip_import_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/library/clips_tab.dart';
import 'package:openvine/widgets/library/drafts_tab.dart';
import 'package:openvine/widgets/library/empty_library_state.dart';
import 'package:openvine/widgets/library/gallery_clip_import.dart';
import 'package:openvine/widgets/library/pinch_zoom_grid.dart';
import 'package:openvine/widgets/video_clip/video_clip_thumbnail_card.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/go_router.dart';
import '../helpers/large_screen_layout.dart';

class _MockGallerySaveService extends Mock implements GallerySaveService {}

class _FakeEditorVideo extends Fake implements EditorVideo {}

class _MockClipLibraryService extends Mock implements ClipLibraryService {}

class _MockDraftStorageService extends Mock implements DraftStorageService {}

class _MockImagePicker extends Mock implements ImagePicker {}

class _MockClipProvenanceVerifier extends Mock
    implements ClipProvenanceVerifier {}

class _MockVideoClipImportService extends Mock
    implements VideoClipImportService {}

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

DivineVideoDraft _createTestDraft() => DivineVideoDraft(
  id: 'draft-1',
  clips: [
    DivineVideoClip(
      id: 'draft-clip-1',
      video: EditorVideo.file('/test/draft.mp4'),
      duration: const Duration(seconds: 6),
      recordedAt: DateTime(2026),
      targetAspectRatio: models.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
    ),
  ],
  title: 'Test Draft',
  description: '',
  hashtags: const {},
  selectedApproach: 'default',
  createdAt: DateTime(2026),
  lastModified: DateTime(2026),
  publishStatus: PublishStatus.draft,
  publishAttempts: 0,
);

/// Stands in for the recorder session that opened the library, whose clips
/// become the pre-selected set.
class _StubClipManagerNotifier extends ClipManagerNotifier {
  _StubClipManagerNotifier(this._clips);

  final List<DivineVideoClip> _clips;

  @override
  ClipManagerState build() => ClipManagerState(clips: _clips);
}

/// Holds [clearAll] open until [gate] completes, so a test can change the
/// screen while "Create video" is still waiting on it.
class _GatedVideoPublishNotifier extends VideoPublishNotifier {
  _GatedVideoPublishNotifier(this.gate);

  final Completer<void> gate;
  int clearAllCalls = 0;

  @override
  Future<void> clearAll({bool keepAutosavedDraft = false}) {
    clearAllCalls++;
    return gate.future;
  }
}

/// Ends the editor session the way the real [clearAll] does, without the
/// recorder and publish state the library does not render.
class _SessionEndingVideoPublishNotifier extends VideoPublishNotifier {
  int clearAllCalls = 0;

  @override
  Future<void> clearAll({bool keepAutosavedDraft = false}) {
    clearAllCalls++;
    return ref
        .read(videoEditorProvider.notifier)
        .reset(keepAutosavedDraft: true);
  }
}

/// Lets a test move the publish flow into its preparing step, which is what
/// puts the screen's preparing overlay up.
class _PreparableVideoPublishNotifier extends VideoPublishNotifier {
  @override
  VideoPublishProviderState build() => const VideoPublishProviderState();

  void startPreparing() => state = const VideoPublishProviderState(
    publishState: VideoPublishState.preparing,
  );
}

/// Labels a screen reader can reach by swiping through the screen.
///
/// Not `find.bySemanticsLabel`: that reads the node cached on a render object,
/// which outlives the node being dropped from the tree.
List<String> _reachableLabels(WidgetTester tester) => [
  for (final node in tester.semantics.simulatedAccessibilityTraversal())
    node.label,
];

List<Object?> _captureAnnouncements(WidgetTester tester) {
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
  final en = AppLocalizationsEn();

  group(LibraryScreen, () {
    late _MockGallerySaveService mockGallerySaveService;
    late _MockClipLibraryService mockClipLibraryService;
    late _MockDraftStorageService mockDraftStorageService;
    late SharedPreferences sharedPreferences;

    setUpAll(() {
      registerFallbackValue(<DivineVideoClip>[]);
      registerFallbackValue(_FakeEditorVideo());
      registerFallbackValue(File(''));
      registerFallbackValue(_createTestDraft());
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      sharedPreferences = await SharedPreferences.getInstance();
      mockGallerySaveService = _MockGallerySaveService();
      mockClipLibraryService = _MockClipLibraryService();
      mockDraftStorageService = _MockDraftStorageService();

      when(
        () => mockClipLibraryService.getAllClips(),
      ).thenAnswer((_) async => []);
      when(
        () => mockClipLibraryService.getCategories(),
      ).thenAnswer((_) async => []);
      when(
        () => mockDraftStorageService.getDraftSummaries(),
      ).thenAnswer((_) async => []);
      // The screen's providers build the account cleanup, which clears the
      // copies an unfinished gallery save left, at launch.
      when(
        () => mockGallerySaveService.deleteLeftoverCopies(),
      ).thenAnswer((_) async {});
    });

    Widget buildWidget({
      bool selectionMode = false,
      int initialTabIndex = 0,
      LibraryTabsMode tabsMode = LibraryTabsMode.allTabs,
      List<DivineVideoClip> editorClips = const [],
      List<DivineVideoClip> sessionClips = const [],
      ValueListenable<bool>? libraryVisible,
      List<Override> extraOverrides = const [],
      bool routed = false,
      String? underlyingCreationRoute,
      double? cropGuideAspectRatio,
    }) {
      final library = LibraryScreen(
        selectionMode: selectionMode,
        initialTabIndex: initialTabIndex,
        tabsMode: tabsMode,
        editorClips: editorClips,
        cropGuideAspectRatio: cropGuideAspectRatio,
      );
      final GoRouter? router;
      if (routed || underlyingCreationRoute != null) {
        router = GoRouter(
          initialLocation: underlyingCreationRoute ?? RoutePaths.root,
          routes: [
            GoRoute(path: RoutePaths.root, builder: (_, _) => library),
            GoRoute(path: RoutePaths.libraryDrafts, builder: (_, _) => library),
            for (final path in [
              RoutePaths.videoRecorder,
              RoutePaths.videoEditor,
              RoutePaths.videoMetadata,
            ])
              GoRoute(
                path: path,
                builder: (_, _) => const Scaffold(body: SizedBox.shrink()),
              ),
          ],
        );
        addTearDown(router.dispose);
      } else {
        router = null;
      }
      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          gallerySaveServiceProvider.overrideWithValue(mockGallerySaveService),
          clipLibraryServiceProvider.overrideWithValue(mockClipLibraryService),
          draftStorageServiceProvider.overrideWithValue(
            mockDraftStorageService,
          ),
          if (sessionClips.isEmpty)
            clipManagerProvider.overrideWith(ClipManagerNotifier.new)
          else
            clipManagerProvider.overrideWith(
              () => _StubClipManagerNotifier(sessionClips),
            ),
          ...extraOverrides,
        ],
        child: router != null
            ? MaterialApp.router(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: VineTheme.theme,
                routerConfig: router,
              )
            : MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: VineTheme.theme,
                home: libraryVisible == null
                    ? library
                    : Scaffold(
                        body: ValueListenableBuilder<bool>(
                          valueListenable: libraryVisible,
                          builder: (context, visible, _) =>
                              visible ? library : const SizedBox.shrink(),
                        ),
                      ),
              ),
      );
    }

    testWidgets(
      'Create preserves recording made after leaving during draft save',
      (tester) async {
        final clip = DivineVideoClip(
          id: 'selected',
          video: EditorVideo.file('/test/selected.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime(2026),
          targetAspectRatio: models.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          thumbnailPath: '/test/selected.jpg',
          ghostFramePath: '/test/selected_ghost.jpg',
        );
        final resumedRecording = clip.copyWith(id: 'recorded_after_leaving');
        when(() => mockClipLibraryService.getAllClips())
            .thenAnswer((_) async => [clip]);
        when(
          () => mockDraftStorageService.draftExists(
            VideoEditorConstants.autoSaveId,
          ),
        ).thenAnswer((_) async => true);
        when(
          () => mockDraftStorageService.getDraftById(
            VideoEditorConstants.autoSaveId,
          ),
        ).thenAnswer(
          (_) async =>
              _createTestDraft().copyWith(id: VideoEditorConstants.autoSaveId),
        );
        when(() => mockDraftStorageService.deleteDraft(any()))
            .thenAnswer((_) async {});
        final saved = Completer<void>();
        final keptDrafts = <DivineVideoDraft>[];
        when(() => mockDraftStorageService.saveDraft(any()))
            .thenAnswer((invocation) {
              keptDrafts.add(
                invocation.positionalArguments.first as DivineVideoDraft,
              );
              return saved.future;
            });
        final visible = ValueNotifier<bool>(true);
        addTearDown(visible.dispose);
        await tester.pumpWidget(
          buildWidget(
            initialTabIndex: 1,
            tabsMode: LibraryTabsMode.withoutSounds,
            libraryVisible: visible,
          ),
        );
        await tester.pumpAndSettle();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(LibraryScreen)),
        );
        BlocProvider.of<ClipsLibraryBloc>(tester.element(find.byType(ClipsTab)))
          ..add(const ClipsLibraryEnterSelectionMode())
          ..add(ClipsLibraryToggleSelection(clip));
        await tester.pumpAndSettle();
        await tester.tap(find.text(en.libraryCreateVideo(1)));
        await tester.pump();
        expect(keptDrafts, hasLength(1));
        expect(keptDrafts.single.title, 'Test Draft');
        // Back returns to the recorder sharing these providers. Its record and
        // metadata actions update them after the preservation snapshot was taken.
        visible.value = false;
        await tester.pumpAndSettle();
        expect(find.byType(LibraryScreen), findsNothing);
        container
            .read(clipManagerProvider.notifier)
            .insertClip(0, resumedRecording);
        container
            .read(videoEditorProvider.notifier)
            .updateMetadata(title: 'Edited after returning to recorder');
        expect(container.read(clipManagerProvider).clips.map((c) => c.id), [
          'recorded_after_leaving',
        ]);
        expect(
          container.read(videoEditorProvider).title,
          'Edited after returning to recorder',
        );
        saved.complete();
        await tester.pump();
        await tester.pump();
        // These are absent from the copy the stale Create saved.
        expect(
          keptDrafts.single.clips.map((c) => c.id),
          isNot(contains('recorded_after_leaving')),
        );
        expect(
          keptDrafts.single.title,
          isNot('Edited after returning to recorder'),
        );
        expect(
          container.read(clipManagerProvider).clips.map((c) => c.id),
          ['recorded_after_leaving'],
          reason: 'A stale Create must not erase recording made after leaving the library.',
        );
        expect(
          container.read(videoEditorProvider).title,
          'Edited after returning to recorder',
        );
        verify(
          () => mockDraftStorageService.deleteDraft(keptDrafts.single.id),
        ).called(1);
        verifyNever(
          () => mockDraftStorageService.deleteDraft(
            VideoEditorConstants.autoSaveId,
          ),
        );
      },
    );

    group('Record reaction', () {
      for (final creationRoute in [
        RoutePaths.videoRecorder,
        RoutePaths.videoEditor,
        RoutePaths.videoMetadata,
      ]) {
        testWidgets('is not offered when library covers $creationRoute', (
          tester,
        ) async {
          await tester.pumpWidget(
            buildWidget(
              underlyingCreationRoute: creationRoute,
              initialTabIndex: LibraryScreen.clipsTabIndex,
            ),
          );
          await tester.pumpAndSettle();
          final router = GoRouter.of(tester.element(find.byType(Scaffold)));
          final library = router.push<void>(RoutePaths.libraryDrafts);
          await tester.pumpAndSettle();
          final tabs = tester.widgetList<ClipsTab>(find.byType(ClipsTab));
          expect(tabs, isNotEmpty);
          expect(
            tabs.map((tab) => tab.offersRecordReaction),
            everyElement(isFalse),
          );
          router.pop();
          await library;
          await tester.pumpAndSettle();
        });
      }

      testWidgets('is not offered above an imperatively pushed editor', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            routed: true,
            initialTabIndex: LibraryScreen.clipsTabIndex,
          ),
        );
        await tester.pumpAndSettle();
        final router = GoRouter.of(tester.element(find.byType(LibraryScreen)));
        final editor = router.push<void>(RoutePaths.videoEditor);
        await tester.pumpAndSettle();
        final library = router.push<void>(RoutePaths.libraryDrafts);
        await tester.pumpAndSettle();
        final tabs = tester.widgetList<ClipsTab>(find.byType(ClipsTab));
        expect(tabs, isNotEmpty);
        expect(
          tabs.map((tab) => tab.offersRecordReaction),
          everyElement(isFalse),
        );
        router.pop();
        await library;
        router.pop();
        await editor;
        await tester.pumpAndSettle();
      });

      testWidgets('is not offered in the recorder library', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            tabsMode: LibraryTabsMode.withoutSounds,
            initialTabIndex: LibraryScreen.clipsTabIndex,
          ),
        );
        await tester.pump();

        final tabs = tester.widgetList<ClipsTab>(find.byType(ClipsTab));
        expect(tabs, isNotEmpty);
        expect(
          tabs.map((tab) => tab.offersRecordReaction),
          everyElement(isFalse),
        );
      });

      testWidgets('is offered in the standalone library', (tester) async {
        await tester.pumpWidget(
          buildWidget(initialTabIndex: LibraryScreen.clipsTabIndex),
        );
        await tester.pump();

        final tabs = tester.widgetList<ClipsTab>(find.byType(ClipsTab));
        expect(tabs, isNotEmpty);
        expect(
          tabs.map((tab) => tab.offersRecordReaction),
          everyElement(isTrue),
        );
      });
    });

    group('scheduled section (#3538)', () {
      testWidgets('is off in the recorder library', (tester) async {
        await tester.pumpWidget(
          buildWidget(tabsMode: LibraryTabsMode.withoutSounds),
        );
        await tester.pump();

        expect(
          tester.widget<DraftsTab>(find.byType(DraftsTab)).showScheduledSection,
          isFalse,
        );
      });

      testWidgets('is on in the standalone $DraftsTab', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(
          tester.widget<DraftsTab>(find.byType(DraftsTab)).showScheduledSection,
          isTrue,
        );
      });

      testWidgets('adds no tab of its own', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(find.text(en.libraryScheduledSectionTitle), findsNothing);
        expect(find.byType(Tab), findsNWidgets(5));
      });
    });

    group('renders', () {
      testWidgets('screen with tabs and My library title', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        // Should find tab bar with Drafts and Clips
        expect(find.text(en.libraryTabDrafts), findsOneWidget);
        expect(find.text(en.libraryTabClips), findsOneWidget);
      });

      testWidgets('$DraftsTab initially (first tab)', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        // Drafts tab is default selected (first in order)
        expect(find.byType(DraftsTab), findsOneWidget);
      });

      // The library shell paints its own surface behind the tabs. If that
      // surface is not itself a Material, ListTile ink splashes land on the
      // Material below it and are painted over — Flutter reports this as
      // "ListTile background color or ink splashes may be invisible".
      testWidgets('draft rows keep a visible ink surface', (tester) async {
        when(
          () => mockDraftStorageService.getDraftSummaries(),
        ).thenAnswer((_) async => [DraftSummary.fromDraft(_createTestDraft())]);

        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.byType(DraftListTile), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('$ClipsTab initially when initialTabIndex is 1', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(initialTabIndex: 1));
        await tester.pumpAndSettle();

        expect(find.byType(ClipsTab), findsOneWidget);
      });

      // A pinch on the clips grid and a tab swipe compete for the same
      // pointers, and the swipe reads a two-finger spread as a horizontal
      // drag. Without this the tabs slide away instead of the grid zooming.
      testWidgets('suspends the tab swipe while the clips grid is pinched', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(initialTabIndex: 1));
        await tester.pumpAndSettle();

        TabBarView tabBarView() =>
            tester.widget<TabBarView>(find.byType(TabBarView));
        expect(tabBarView().physics, isNull);

        final grid = tester.element(find.byType(ClipsTab));
        const PinchZoomNotification(active: true).dispatch(grid);
        await tester.pump();

        expect(tabBarView().physics, isA<NeverScrollableScrollPhysics>());

        const PinchZoomNotification(active: false).dispatch(grid);
        await tester.pump();

        expect(tabBarView().physics, isNull);
      });

      // Pinching the grid is the primary way to the column count, but it is a
      // gesture assistive technology cannot perform — and the count is a
      // persisted preference, not transient view state. Without the toolbar
      // route to it, a screen-reader user could never set it.
      testWidgets('changes the grid size from the menu without a pinch', (
        tester,
      ) async {
        final announcements = _captureAnnouncements(tester);
        await tester.pumpWidget(buildWidget(initialTabIndex: 1));
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel(en.libraryDisplayOptionsLabel));
        await tester.pumpAndSettle();
        await tester.tap(find.text(en.libraryGridSizeLabel));
        await tester.pumpAndSettle();

        expect(find.text(en.libraryGridSizeColumns(2)), findsOneWidget);
        expect(find.text(en.libraryGridSizeColumns(5)), findsOneWidget);

        await tester.tap(find.text(en.libraryGridSizeColumns(2)));
        await tester.pumpAndSettle();

        expect(sharedPreferences.getInt(ClipGridColumns.prefsKey), equals(2));
        expect(announcements, contains(en.libraryGridSizeColumns(2)));
      });

      testWidgets('reports the grid columns in a wide library panel', (
        tester,
      ) async {
        final announcements = _captureAnnouncements(tester);
        setTestWindowSize(tester, 1400);
        final clip = DivineVideoClip(
          id: 'panel-clip',
          video: EditorVideo.file('/test/panel-clip.mp4'),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime(2026),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        );
        when(
          () => mockClipLibraryService.getAllClips(),
        ).thenAnswer((_) async => [clip]);
        when(
          () => mockClipLibraryService.recoverMissingAssets([clip]),
        ).thenAnswer((_) async => [clip]);
        await tester.pumpWidget(
          largeScreenLayoutApp(
            theme: VineTheme.theme,
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              gallerySaveServiceProvider.overrideWithValue(
                mockGallerySaveService,
              ),
              clipLibraryServiceProvider.overrideWithValue(
                mockClipLibraryService,
              ),
              draftStorageServiceProvider.overrideWithValue(
                mockDraftStorageService,
              ),
              clipManagerProvider.overrideWith(ClipManagerNotifier.new),
            ],
            home: const Center(
              child: SizedBox(
                width: 650,
                child: LibraryScreen(
                  initialTabIndex: LibraryScreen.clipsTabIndex,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final thumbnail = find.byType(VideoClipThumbnailCard);
        expect(tester.getSize(thumbnail).width, closeTo(159.5, 0.5));

        await tester.tap(find.bySemanticsLabel(en.libraryDisplayOptionsLabel));
        await tester.pumpAndSettle();
        await tester.tap(find.text(en.libraryGridSizeLabel));
        await tester.pumpAndSettle();

        expect(find.text(en.libraryGridSizeColumns(2)), findsNothing);
        expect(find.text(en.libraryGridSizeColumns(3)), findsOneWidget);
        expect(
          tester
              .getSemantics(find.bySemanticsLabel(en.libraryGridSizeColumns(4)))
              .getSemanticsData()
              .flagsCollection
              .isSelected,
          Tristate.isTrue,
        );
        await tester.tap(find.text(en.libraryGridSizeColumns(6)));
        await tester.pumpAndSettle();

        expect(tester.getSize(thumbnail).width, closeTo(105, 0.5));
        expect(sharedPreferences.getInt(ClipGridColumns.prefsKey), 5);
        expect(announcements, contains(en.libraryGridSizeColumns(6)));
      });

      testWidgets('$ClipSelectionFooter in selection mode', (tester) async {
        await tester.pumpWidget(buildWidget(selectionMode: true));
        await tester.pump();

        expect(find.byType(ClipSelectionFooter), findsOneWidget);
      });

      testWidgets('no app bar in selection mode', (tester) async {
        await tester.pumpWidget(buildWidget(selectionMode: true));
        await tester.pump();

        // In selection mode, appBar is null
        expect(find.text(en.profileLibraryLabel), findsNothing);
      });

      testWidgets('no FloatingActionButton', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(find.byType(FloatingActionButton), findsNothing);
      });
    });

    group('tab navigation', () {
      testWidgets(
        'shows drafts and clips but no sounds in withoutSounds mode',
        (tester) async {
          await tester.pumpWidget(
            buildWidget(
              initialTabIndex: 1,
              tabsMode: LibraryTabsMode.withoutSounds,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text(en.libraryTabDrafts), findsOneWidget);
          expect(find.text(en.libraryTabClips), findsOneWidget);
          expect(find.text(en.soundsTitle), findsNothing);
          expect(find.byType(ClipsTab), findsOneWidget);
        },
      );

      testWidgets('opens the drafts tab in withoutSounds mode', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            initialTabIndex: 1,
            tabsMode: LibraryTabsMode.withoutSounds,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text(en.libraryTabDrafts));
        await tester.pumpAndSettle();

        expect(find.byType(DraftsTab), findsOneWidget);
      });

      List<String> tabLabels(WidgetTester tester) => [
        for (final tab in tester.widgetList<Tab>(find.byType(Tab))) tab.text!,
      ];

      testWidgets('puts Series by Drafts and keeps both clip tabs together', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(tabLabels(tester), [
          en.libraryTabDrafts,
          en.seriesShelfTitle,
          en.libraryTabClips,
          en.libraryTabFromOthers,
          en.soundsTitle,
        ]);
      });

      testWidgets('hides Series when posting into a series is disabled', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            extraOverrides: [
              canPostIntoSeriesProvider.overrideWithValue(false),
            ],
          ),
        );
        await tester.pumpAndSettle();
        expect(tabLabels(tester), [
          en.libraryTabDrafts,
          en.libraryTabClips,
          en.libraryTabFromOthers,
          en.soundsTitle,
        ]);
      });

      // Series sits between Drafts and Clips, so the flag turning on or off
      // shifts every later tab. The open clip grid must stay open.
      for (final startsOn in [false, true]) {
        testWidgets(
          'keeps Clips open when Series ${startsOn ? 'hides' : 'appears'}',
          (tester) async {
            final seriesOn = ValueNotifier<bool>(startsOn);
            addTearDown(seriesOn.dispose);
            await tester.pumpWidget(
              buildWidget(
                extraOverrides: [
                  canPostIntoSeriesProvider.overrideWith((ref) {
                    void changed() => ref.invalidateSelf();
                    seriesOn.addListener(changed);
                    ref.onDispose(() => seriesOn.removeListener(changed));
                    return seriesOn.value;
                  }),
                ],
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text(en.libraryTabClips));
            await tester.pumpAndSettle();
            expect(find.byType(ClipsTab), findsOneWidget);

            seriesOn.value = !startsOn;
            await tester.pumpAndSettle();

            expect(
              tabLabels(tester).contains(en.seriesShelfTitle),
              !startsOn,
            );
            final controller = tester
                .widget<TabBar>(find.byType(TabBar))
                .controller!;
            expect(
              tabLabels(tester)[controller.index],
              en.libraryTabClips,
            );
            expect(find.byType(ClipsTab), findsOneWidget);
          },
        );
      }

      testWidgets('omits Sounds and Series in recorder mode', (tester) async {
        await tester.pumpWidget(
          buildWidget(tabsMode: LibraryTabsMode.withoutSounds),
        );
        await tester.pumpAndSettle();

        expect(tabLabels(tester), [
          en.libraryTabDrafts,
          en.libraryTabClips,
          en.libraryTabFromOthers,
        ]);
      });

      testWidgets('shows only Clips and From others in selection mode', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(selectionMode: true, initialTabIndex: 1),
        );
        await tester.pumpAndSettle();

        expect(tabLabels(tester), [
          en.libraryTabClips,
          en.libraryTabFromOthers,
        ]);
        expect(
          tester.widget<TabBar>(find.byType(TabBar)).controller!.index,
          0,
        );
        expect(find.byType(ClipsTab), findsOneWidget);
        expect(find.byType(DraftsTab), findsNothing);
      });

      testWidgets('can switch to $ClipsTab', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        // Switch to clips tab
        await tester.tap(find.text(en.libraryTabClips));
        await tester.pumpAndSettle();

        expect(find.byType(ClipsTab), findsOneWidget);
      });

      testWidgets('can switch back to $DraftsTab', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        // Switch to clips tab
        await tester.tap(find.text(en.libraryTabClips));
        await tester.pumpAndSettle();

        // Switch back to drafts tab
        await tester.tap(find.text(en.libraryTabDrafts));
        await tester.pumpAndSettle();

        expect(find.byType(DraftsTab), findsOneWidget);
      });
    });

    group('From others', () {
      const viewer =
          'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
      const vineAuthor =
          'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';

      final ownTake = DivineVideoClip(
        id: 'clip_1_0',
        video: EditorVideo.file('/test/take.mp4'),
        duration: const Duration(seconds: 2),
        recordedAt: DateTime(2026, 1, 2),
        targetAspectRatio: models.AspectRatio.square,
        originalAspectRatio: 1,
        thumbnailPath: '/test/take.jpg',
        ghostFramePath: '/test/take_ghost.jpg',
      );
      final vine = DivineVideoClip(
        id: 'classic_vine_abc_1',
        video: EditorVideo.file('/test/vine.mp4'),
        duration: const Duration(seconds: 6),
        recordedAt: DateTime(2026, 1, 3),
        targetAspectRatio: models.AspectRatio.square,
        originalAspectRatio: 1,
        thumbnailPath: '/test/vine.jpg',
        ghostFramePath: '/test/vine_ghost.jpg',
        importedSource: true,
        importChecked: true,
        sourceCredits: const [
          models.ClipSourceCredit(authorPubkey: vineAuthor, eventId: 'vine-1'),
        ],
      );
      // Imported, but credited to the viewer, so it belongs in Clips: this
      // is what pins the library's owner as the viewer the tabs scope by.
      final ownImport = DivineVideoClip(
        id: 'video_own_1',
        video: EditorVideo.file('/test/own_import.mp4'),
        duration: const Duration(seconds: 3),
        recordedAt: DateTime(2026),
        targetAspectRatio: models.AspectRatio.square,
        originalAspectRatio: 1,
        thumbnailPath: '/test/own_import.jpg',
        ghostFramePath: '/test/own_import_ghost.jpg',
        importedSource: true,
        importChecked: true,
        sourceCredits: const [
          models.ClipSourceCredit(authorPubkey: viewer, eventId: 'own-1'),
        ],
      );

      setUp(() {
        when(() => mockClipLibraryService.ownerPubkey).thenReturn(viewer);
        when(
          () => mockClipLibraryService.getAllClips(),
        ).thenAnswer((_) async => [ownTake, vine, ownImport]);
        when(
          () => mockClipLibraryService.recoverMissingAssets(any()),
        ).thenAnswer(
          (invocation) async =>
              invocation.positionalArguments.single as List<DivineVideoClip>,
        );
      });

      ClipsLibraryBloc clipsBlocOf(WidgetTester tester) =>
          BlocProvider.of<ClipsLibraryBloc>(
            tester.element(find.byType(ClipsTab)),
          );

      testWidgets('keeps clips from others out of the Clips tab', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(initialTabIndex: 1));
        await tester.pumpAndSettle();

        expect(
          clipsBlocOf(tester).state.sortedClips.map((c) => c.id),
          ['clip_1_0', 'video_own_1'],
        );
        expect(find.byType(VideoClipThumbnailCard), findsNWidgets(2));
      });

      testWidgets('lists them in the From others tab', (tester) async {
        await tester.pumpWidget(buildWidget(initialTabIndex: 1));
        await tester.pumpAndSettle();

        await tester.tap(find.text(en.libraryTabFromOthers));
        await tester.pumpAndSettle();

        final bloc = clipsBlocOf(tester);
        expect(bloc.state.scope, ClipOwnershipScope.fromOthers);
        expect(bloc.state.sortedClips.map((c) => c.id), [
          'classic_vine_abc_1',
        ]);
        expect(find.byType(VideoClipThumbnailCard), findsOneWidget);
      });

      testWidgets("shows both tabs' clips while a swipe is in progress", (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(initialTabIndex: 1));
        await tester.pumpAndSettle();

        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(TabBarView)),
        );
        await gesture.moveBy(const Offset(-40, 0));
        await gesture.moveBy(const Offset(-160, 0));
        await tester.pump();

        final shown = tester
            .widgetList<VideoClipThumbnailCard>(
              find.byType(VideoClipThumbnailCard),
            )
            .map((card) => card.clip.id);
        expect(
          shown,
          unorderedEquals(['clip_1_0', 'video_own_1', 'classic_vine_abc_1']),
        );

        await gesture.up();
        await tester.pumpAndSettle();
      });

      testWidgets('opens on From others at its tab index', (tester) async {
        await tester.pumpWidget(buildWidget(initialTabIndex: 2));
        await tester.pumpAndSettle();

        expect(
          clipsBlocOf(tester).state.scope,
          ClipOwnershipScope.fromOthers,
        );
      });

      testWidgets('keeps a selection mode the user opened across the two '
          'clip tabs', (tester) async {
        await tester.pumpWidget(buildWidget(initialTabIndex: 1));
        await tester.pumpAndSettle();

        final bloc = clipsBlocOf(tester)
          ..add(const ClipsLibraryEnterSelectionMode())
          ..add(ClipsLibraryToggleSelection(ownTake));
        await tester.pumpAndSettle();

        await tester.tap(find.text(en.libraryTabFromOthers));
        await tester.pumpAndSettle();

        expect(bloc.state.isLibrarySelectionMode, isTrue);
        expect(bloc.state.selectedClipIds, {'clip_1_0'});
      });

      testWidgets('picks clips from both tabs in one selection', (
        tester,
      ) async {
        final mockGoRouter = MockGoRouter();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              gallerySaveServiceProvider.overrideWithValue(
                mockGallerySaveService,
              ),
              clipLibraryServiceProvider.overrideWithValue(
                mockClipLibraryService,
              ),
              draftStorageServiceProvider.overrideWithValue(
                mockDraftStorageService,
              ),
              clipManagerProvider.overrideWith(ClipManagerNotifier.new),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
              home: MockGoRouterProvider(
                goRouter: mockGoRouter,
                child: const LibraryScreen(
                  selectionMode: true,
                  initialTabIndex: 1,
                  tabsMode: LibraryTabsMode.withoutSounds,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byWidgetPredicate(
            (widget) =>
                widget is VideoClipThumbnailCard &&
                widget.clip.id == 'clip_1_0',
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text(en.libraryTabFromOthers));
        await tester.pumpAndSettle();

        final cards = find.byType(VideoClipThumbnailCard);
        expect(cards, findsOneWidget);
        await tester.tap(cards);
        await tester.pumpAndSettle();

        await tester.tap(find.text(en.librarySelect).first);
        await tester.pumpAndSettle();

        final captured = verify(
          () => mockGoRouter.pop<List<DivineVideoClip>>(captureAny()),
        ).captured;
        final picked = captured.single as List<DivineVideoClip>;
        expect(picked.map((c) => c.id), ['clip_1_0', 'classic_vine_abc_1']);
      });
    });

    group('selection across tab changes', () {
      DivineVideoClip sessionClip() => DivineVideoClip(
        id: 'session-clip',
        video: EditorVideo.file('/test/session.mp4'),
        duration: const Duration(seconds: 2),
        recordedAt: DateTime(2026),
        targetAspectRatio: models.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      );

      ClipsLibraryBloc clipsBlocOf(WidgetTester tester) =>
          BlocProvider.of<ClipsLibraryBloc>(
            tester.element(find.byType(ClipsTab)),
          );

      // The auto-opened selection mirrors the recorder session that opened the
      // library. Clearing it on a peek at Drafts would drop that session's
      // clips, so it has to survive the tab change.
      testWidgets('keeps an auto-opened selection when peeking at $DraftsTab', (
        tester,
      ) async {
        final clip = sessionClip();
        when(
          () => mockClipLibraryService.getAllClips(),
        ).thenAnswer((_) async => [clip]);
        when(
          () => mockClipLibraryService.recoverMissingAssets(any()),
        ).thenAnswer(
          (invocation) async =>
              invocation.positionalArguments.single as List<DivineVideoClip>,
        );

        await tester.pumpWidget(
          buildWidget(
            initialTabIndex: 1,
            tabsMode: LibraryTabsMode.withoutSounds,
            sessionClips: [clip],
          ),
        );
        await tester.pumpAndSettle();

        final clipsBloc = clipsBlocOf(tester);
        expect(clipsBloc.state.didAutoOpenSelectionMode, isTrue);

        await tester.tap(find.text(en.libraryTabDrafts));
        await tester.pumpAndSettle();

        final state = clipsBloc.state;
        expect(state.isLibrarySelectionMode, isTrue);
        expect(state.selectedClipIds, contains(clip.id));
      });

      testWidgets('clears a user-opened selection on a tab change', (
        tester,
      ) async {
        final clip = sessionClip();
        when(
          () => mockClipLibraryService.getAllClips(),
        ).thenAnswer((_) async => [clip]);
        when(
          () => mockClipLibraryService.recoverMissingAssets(any()),
        ).thenAnswer(
          (invocation) async =>
              invocation.positionalArguments.single as List<DivineVideoClip>,
        );

        await tester.pumpWidget(
          buildWidget(
            initialTabIndex: 1,
            tabsMode: LibraryTabsMode.withoutSounds,
          ),
        );
        await tester.pumpAndSettle();

        final clipsBloc = clipsBlocOf(tester)
          ..add(const ClipsLibraryEnterSelectionMode());
        await tester.pumpAndSettle();

        expect(clipsBloc.state.didAutoOpenSelectionMode, isFalse);

        clipsBloc.add(ClipsLibraryToggleSelection(clip));
        await tester.pumpAndSettle();
        expect(clipsBloc.state.selectedClipIds, contains(clip.id));

        await tester.tap(find.text(en.libraryTabDrafts));
        await tester.pumpAndSettle();

        expect(clipsBloc.state.isLibrarySelectionMode, isFalse);
        expect(clipsBloc.state.selectedClipIds, isEmpty);
      });
    });

    group('filter selection', () {
      DivineVideoClip savedClip() => DivineVideoClip(
        id: 'saved-clip',
        video: EditorVideo.file('/test/saved.mp4'),
        duration: const Duration(seconds: 2),
        recordedAt: DateTime(2026),
        targetAspectRatio: models.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      );

      test(
        'uses the full clip set when a selected clip is hidden by a filter',
        () {
          final clip = savedClip();
          // The filtered list is empty by default, matching an empty active
          // filter while the original selection remains in the full clip set.
          final state = ClipsLibraryState(
            clips: [clip],
            selectedClipIds: {clip.id},
            filter: const ClipLibraryArchiveFilter(),
          );

          expect(
            libraryTargetAspectRatioForSelection(
              selectionMode: false,
              editorClips: const [],
              clipsState: state,
            ),
            clip.targetAspectRatio.value,
          );
        },
      );
    });

    // A selection deliberately survives a filter switch so a video can span
    // categories. The bulk toolbar actions must not inherit that reach —
    // moving or trashing clips the grid is not showing is not something the
    // user can see coming.
    group('bulk actions across filters', () {
      final travel = ClipCategory(
        id: 'cat-travel',
        name: 'Travel',
        createdAt: DateTime(2026),
      );

      DivineVideoClip organizedClip(String id, {String? categoryId}) =>
          DivineVideoClip(
            id: id,
            video: EditorVideo.file('/test/$id.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2026),
            targetAspectRatio: models.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
            thumbnailPath: '/test/$id.jpg',
            ghostFramePath: '/test/${id}_ghost.jpg',
            categoryId: categoryId,
          );

      final unfiled = organizedClip('unfiled');
      final filed = organizedClip('filed', categoryId: travel.id);

      /// Opens the library with `unfiled` selected under All and `filed`
      /// selected under Travel, then leaves Travel active — so half the
      /// selection is off screen.
      Future<ClipsLibraryBloc> selectAcrossFilters(WidgetTester tester) async {
        when(
          () => mockClipLibraryService.getAllClips(),
        ).thenAnswer((_) async => [unfiled, filed]);
        when(
          () => mockClipLibraryService.getCategories(),
        ).thenAnswer((_) async => [travel]);

        await tester.pumpWidget(
          buildWidget(
            initialTabIndex: 1,
            tabsMode: LibraryTabsMode.withoutSounds,
          ),
        );
        await tester.pumpAndSettle();

        final clipsBloc =
            BlocProvider.of<ClipsLibraryBloc>(
                tester.element(find.byType(ClipsTab)),
              )
              ..add(const ClipsLibraryEnterSelectionMode())
              ..add(ClipsLibraryToggleSelection(unfiled))
              ..add(ClipsLibraryToggleSelection(filed))
              ..add(
                ClipsLibraryFilterChanged(ClipLibraryCategoryFilter(travel.id)),
              );
        await tester.pumpAndSettle();

        expect(clipsBloc.state.selectedClipIds, {'unfiled', 'filed'});
        expect(clipsBloc.state.sortedClips.map((c) => c.id), ['filed']);
        return clipsBloc;
      }

      testWidgets('delete trashes only the visible half of the selection', (
        tester,
      ) async {
        when(
          () => mockClipLibraryService.softDelete(any()),
        ).thenAnswer((_) async => true);

        final clipsBloc = await selectAcrossFilters(tester);

        await tester.tap(
          find.bySemanticsLabel(en.libraryDeleteSelectedClipsTooltip),
        );
        await tester.pumpAndSettle();

        verify(() => mockClipLibraryService.softDelete('filed')).called(1);
        verifyNever(() => mockClipLibraryService.softDelete('unfiled'));
        expect(clipsBloc.state.selectedClipIds, {'unfiled'});
      });

      testWidgets('move files only the visible half of the selection', (
        tester,
      ) async {
        when(
          () => mockClipLibraryService.setClipCategory(
            clipId: any(named: 'clipId'),
            categoryId: any(named: 'categoryId'),
          ),
        ).thenAnswer((_) async {});

        final clipsBloc = await selectAcrossFilters(tester);

        await tester.tap(
          find.bySemanticsLabel(en.libraryMoveSelectedClipsTooltip),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(en.libraryCategoryMoveNone));
        await tester.pumpAndSettle();

        verify(
          () => mockClipLibraryService.setClipCategory(
            clipId: 'filed',
            categoryId: null,
          ),
        ).called(1);
        verifyNever(
          () => mockClipLibraryService.setClipCategory(
            clipId: 'unfiled',
            categoryId: any(named: 'categoryId'),
          ),
        );
        expect(clipsBloc.state.selectedClipIds, {'unfiled'});
      });

      // What survives an action is off screen by definition, so the grid
      // shows no marked clip. Without the create-video bar accounting for
      // it, that is indistinguishable from having selected nothing.
      testWidgets('the surviving selection stays visible on the create bar', (
        tester,
      ) async {
        when(
          () => mockClipLibraryService.softDelete(any()),
        ).thenAnswer((_) async => true);

        await selectAcrossFilters(tester);
        expect(find.text(en.libraryCreateVideo(2)), findsOneWidget);

        await tester.tap(
          find.bySemanticsLabel(en.libraryDeleteSelectedClipsTooltip),
        );
        await tester.pumpAndSettle();

        expect(find.text(en.libraryCreateVideo(1)), findsOneWidget);
      });
    });

    group('empty state', () {
      testWidgets(
        'drafts tab does not show path_provider plugin errors after load',
        (tester) async {
          await tester.pumpWidget(buildWidget());
          await tester.pumpAndSettle();

          expect(find.textContaining('MissingPluginException'), findsNothing);
          expect(
            find.textContaining('getApplicationDocumentsDirectory'),
            findsNothing,
          );
        },
      );

      testWidgets('shows $EmptyLibraryState when no drafts', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        // Drafts tab is default; with no drafts should show empty state
        expect(find.byType(EmptyLibraryState), findsOneWidget);
        expect(find.text(en.libraryNoDraftsYetTitle), findsOneWidget);
      });

      testWidgets('shows $EmptyLibraryState when no clips', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        // Switch to clips tab
        await tester.tap(find.text(en.libraryTabClips));
        await tester.pumpAndSettle();

        // With no clips saved, should show empty state
        expect(find.byType(EmptyLibraryState), findsOneWidget);
        expect(find.text(en.libraryNoClipsYetTitle), findsOneWidget);

        await tester.tap(find.text(en.libraryTabFromOthers));
        await tester.pumpAndSettle();

        expect(find.text(en.libraryNoSavedClipsTitle), findsOneWidget);
        expect(find.text(en.libraryNoSavedClipsSubtitle), findsOneWidget);
        expect(find.text(en.libraryNoClipsYetSubtitle), findsNothing);
      });
    });

    group('_createVideoFromSelected', () {
      testWidgets(
        'selection mode does not return clips already in editorClips',
        (tester) async {
          final existingClip = DivineVideoClip(
            id: 'existing-clip',
            video: EditorVideo.file('/test/existing.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime.now(),
            targetAspectRatio: models.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
            thumbnailPath: '/test/existing.jpg',
            ghostFramePath: '/test/existing_ghost.jpg',
          );
          final newClip = DivineVideoClip(
            id: 'new-clip',
            video: EditorVideo.file('/test/new.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: models.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
            thumbnailPath: '/test/new.jpg',
            ghostFramePath: '/test/new_ghost.jpg',
          );

          when(
            () => mockClipLibraryService.getAllClips(),
          ).thenAnswer((_) async => [existingClip, newClip]);
          when(
            () => mockClipLibraryService.recoverMissingAssets(any()),
          ).thenAnswer((_) async => [existingClip, newClip]);

          final mockGoRouter = MockGoRouter();

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(sharedPreferences),
                gallerySaveServiceProvider.overrideWithValue(
                  mockGallerySaveService,
                ),
                clipLibraryServiceProvider.overrideWithValue(
                  mockClipLibraryService,
                ),
                draftStorageServiceProvider.overrideWithValue(
                  mockDraftStorageService,
                ),
                clipManagerProvider.overrideWith(ClipManagerNotifier.new),
              ],
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: VineTheme.theme,
                home: MockGoRouterProvider(
                  goRouter: mockGoRouter,
                  child: LibraryScreen(
                    selectionMode: true,
                    initialTabIndex: 1,
                    editorClips: [existingClip],
                    tabsMode: LibraryTabsMode.withoutSounds,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final cards = find.byType(VideoClipThumbnailCard);
          expect(cards, findsNWidgets(2));

          await tester.tap(cards.at(0));
          await tester.tap(cards.at(1));
          await tester.pumpAndSettle();

          await tester.tap(find.text(en.librarySelect).first);
          await tester.pumpAndSettle();

          final captured = verify(
            () => mockGoRouter.pop<List<DivineVideoClip>>(captureAny()),
          ).captured;
          expect(captured, hasLength(1));

          final clips = captured.first as List<DivineVideoClip>;
          expect(clips.map((c) => c.id), isNot(contains('existing-clip')));
          expect(clips.map((c) => c.id), contains('new-clip'));
        },
      );

      testWidgets(
        'selection mode pops with selected clips when Add is tapped',
        (tester) async {
          final testClip = DivineVideoClip(
            id: 'sel-clip-1',
            video: EditorVideo.file('/test/clip1.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime.now(),
            targetAspectRatio: models.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
            thumbnailPath: '/test/thumb1.jpg',
            ghostFramePath: '/test/ghost1.jpg',
          );

          when(
            () => mockClipLibraryService.getAllClips(),
          ).thenAnswer((_) async => [testClip]);
          when(
            () => mockClipLibraryService.recoverMissingAssets(any()),
          ).thenAnswer((_) async => [testClip]);

          final mockGoRouter = MockGoRouter();

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(sharedPreferences),
                gallerySaveServiceProvider.overrideWithValue(
                  mockGallerySaveService,
                ),
                clipLibraryServiceProvider.overrideWithValue(
                  mockClipLibraryService,
                ),
                draftStorageServiceProvider.overrideWithValue(
                  mockDraftStorageService,
                ),
                clipManagerProvider.overrideWith(ClipManagerNotifier.new),
              ],
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: VineTheme.theme,
                home: MockGoRouterProvider(
                  goRouter: mockGoRouter,
                  child: const LibraryScreen(
                    selectionMode: true,
                    initialTabIndex: 1,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Clips tab should show the clip
          expect(find.byType(ClipSelectionFooter), findsOneWidget);

          // Locate a clip thumbnail card and tap to select it
          final clipCard = find.byType(VideoClipThumbnailCard);
          expect(clipCard, findsOneWidget);
          await tester.tap(clipCard);
          await tester.pumpAndSettle();

          // Tap "Select" button (visible in the footer)
          await tester.tap(find.text(en.librarySelect).first);
          await tester.pumpAndSettle();

          // Verify context.pop was called with the selected clip list
          final captured = verify(
            () => mockGoRouter.pop<List<DivineVideoClip>>(captureAny()),
          ).captured;
          expect(captured, hasLength(1));
          final clips = captured.first as List<DivineVideoClip>;
          expect(clips, hasLength(1));
          expect(clips.first.id, equals('sel-clip-1'));
        },
      );

      group('with a clip imported before the camera proof', () {
        late _MockVideoClipImportService importService;
        late _GatedVideoPublishNotifier publish;

        DivineVideoClip clipNamed(String id) => DivineVideoClip(
          id: id,
          video: EditorVideo.file('/test/$id.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime(2026),
          targetAspectRatio: models.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          thumbnailPath: '/test/$id.jpg',
          ghostFramePath: '/test/${id}_ghost.jpg',
        );
        final recording = clipNamed('clip_own');
        final imported = clipNamed('video_earlier');

        setUp(() {
          registerFallbackValue(recording);
          importService = _MockVideoClipImportService();
          publish = _GatedVideoPublishNotifier(Completer<void>());
          when(
            () => importService.checkImportedClip(recording),
          ).thenAnswer((_) async => VideoClipImportSuccess(recording));
          when(
            () => mockClipLibraryService.getAllClips(),
          ).thenAnswer((_) async => [recording, imported]);
          when(
            () => mockDraftStorageService.draftExists(
              VideoEditorConstants.autoSaveId,
            ),
          ).thenAnswer((_) async => false);
        });

        Future<ClipsLibraryBloc> createVideoFrom(
          WidgetTester tester,
          List<DivineVideoClip> clips,
        ) async {
          await tester.pumpWidget(
            buildWidget(
              initialTabIndex: 1,
              tabsMode: LibraryTabsMode.withoutSounds,
              extraOverrides: [
                videoClipImportServiceProvider.overrideWithValue(importService),
                videoPublishProvider.overrideWith(() => publish),
              ],
            ),
          );
          await tester.pumpAndSettle();
          final bloc = BlocProvider.of<ClipsLibraryBloc>(
            tester.element(find.byType(ClipsTab)),
          )..add(const ClipsLibraryEnterSelectionMode());
          for (final clip in clips) {
            bloc.add(ClipsLibraryToggleSelection(clip));
          }
          await tester.pumpAndSettle();
          await tester.tap(find.text(en.libraryCreateVideo(clips.length)));
          await tester.pump();
          return bloc;
        }

        testWidgets('explains why it cannot be used and drops it from the '
            'selection', (tester) async {
          when(() => importService.checkImportedClip(imported)).thenAnswer((
            _,
          ) async {
            // What the check saved for the clip that passed.
            when(() => mockClipLibraryService.getAllClips()).thenAnswer(
              (_) async => [
                recording.copyWith(libraryTitle: 'saved'),
                imported,
              ],
            );
            return const VideoClipImportFailure(
              VideoClipImportFailureReason.noCameraProof,
            );
          });

          final bloc = await createVideoFrom(tester, [recording, imported]);
          await tester.pumpAndSettle();

          expect(
            bloc.state.clips.map((clip) => clip.libraryTitle),
            contains('saved'),
          );
          expect(find.text(en.remixNoCameraProofTitle), findsOneWidget);
          expect(find.text(en.libraryClipsNoCameraProof), findsOneWidget);
          expect(bloc.state.selectedClipIds, {recording.id});
          expect(publish.clearAllCalls, isZero);

          await tester.tap(find.text(en.profileSetupGotItButton));
          await tester.pumpAndSettle();
          expect(find.text(en.remixNoCameraProofTitle), findsNothing);
          expect(find.text(en.libraryCreateVideo(1)), findsOneWidget);
        });

        testWidgets('asks to try again when it could not be checked', (
          tester,
        ) async {
          when(() => importService.checkImportedClip(imported)).thenAnswer(
            (_) async => const VideoClipImportFailure(
              VideoClipImportFailureReason.downloadFailed,
            ),
          );

          final bloc = await createVideoFrom(tester, [imported]);
          await tester.pumpAndSettle();

          expect(find.text(en.dmClipCheckUnavailable), findsOneWidget);
          expect(find.text(en.remixNoCameraProofTitle), findsNothing);
          expect(bloc.state.selectedClipIds, {imported.id});
          expect(publish.clearAllCalls, isZero);
        });

        testWidgets('does not check the clip that passed a second time', (
          tester,
        ) async {
          when(() => importService.checkImportedClip(imported)).thenAnswer((
            _,
          ) async {
            // What the check saved for the clip that passed.
            when(() => mockClipLibraryService.getAllClips()).thenAnswer(
              (_) async => [
                recording.copyWith(libraryTitle: 'saved'),
                imported,
              ],
            );
            return const VideoClipImportFailure(
              VideoClipImportFailureReason.downloadFailed,
            );
          });

          final bloc = await createVideoFrom(tester, [recording, imported]);
          await tester.pumpAndSettle();

          expect(find.text(en.dmClipCheckUnavailable), findsOneWidget);
          expect(
            bloc.state.clips.map((clip) => clip.libraryTitle),
            contains('saved'),
          );
          expect(bloc.state.selectedClipIds, {recording.id, imported.id});
        });

        group('picked for an open project', () {
          late MockGoRouter goRouter;
          late Completer<VideoClipImportResult> check;

          Future<void> pickImported(WidgetTester tester) async {
            goRouter = MockGoRouter();
            check = Completer();
            when(
              () => importService.checkImportedClip(imported),
            ).thenAnswer((_) => check.future);
            await tester.pumpWidget(
              MockGoRouterProvider(
                goRouter: goRouter,
                child: buildWidget(
                  selectionMode: true,
                  initialTabIndex: 1,
                  tabsMode: LibraryTabsMode.withoutSounds,
                  extraOverrides: [
                    videoClipImportServiceProvider.overrideWithValue(
                      importService,
                    ),
                  ],
                ),
              ),
            );
            await tester.pumpAndSettle();
            BlocProvider.of<ClipsLibraryBloc>(
              tester.element(find.byType(ClipsTab)),
            ).add(ClipsLibraryToggleSelection(imported));
            await tester.pumpAndSettle();
            await tester.tap(find.text(en.librarySelect).first);
            await tester.pump();
          }

          testWidgets('is not handed over without a camera proof', (
            tester,
          ) async {
            await pickImported(tester);

            check.complete(
              const VideoClipImportFailure(
                VideoClipImportFailureReason.noCameraProof,
              ),
            );
            await tester.pumpAndSettle();

            expect(find.text(en.libraryClipNoCameraProof), findsOneWidget);
            verifyNever(() => goRouter.pop<List<DivineVideoClip>>(any()));
          });

          testWidgets('closes no other page that opened during the check', (
            tester,
          ) async {
            await pickImported(tester);
            Navigator.of(tester.element(find.byType(ClipsTab))).push(
              MaterialPageRoute<void>(builder: (_) => const Scaffold()),
            );
            await tester.pump();
            await tester.pump(const Duration(seconds: 1));

            check.complete(VideoClipImportSuccess(imported));
            await tester.pump();
            await tester.pump();

            verify(() => importService.checkImportedClip(imported)).called(1);
            verifyNever(() => goRouter.pop<List<DivineVideoClip>>(any()));
          });
        });

        testWidgets('shows progress, then goes on once it passes', (
          tester,
        ) async {
          final check = Completer<VideoClipImportResult>();
          when(
            () => importService.checkImportedClip(imported),
          ).thenAnswer((_) => check.future);

          await createVideoFrom(tester, [imported]);

          expect(
            find.text(en.libraryGalleryImportItemChecking),
            findsOneWidget,
          );
          expect(publish.clearAllCalls, isZero);

          check.complete(VideoClipImportSuccess(imported));
          await tester.pump();
          await tester.pump();

          expect(find.text(en.libraryGalleryImportItemChecking), findsNothing);
          expect(publish.clearAllCalls, equals(1));
        });
      });

      testWidgets(
        'keeps a screen reader out of the library while the video is prepared',
        (tester) async {
          final publish = _PreparableVideoPublishNotifier();
          await tester.pumpWidget(
            buildWidget(
              extraOverrides: [
                videoPublishProvider.overrideWith(() => publish),
              ],
            ),
          );
          await tester.pump();
          expect(
            _reachableLabels(tester),
            contains(en.libraryCloseSemanticLabel),
          );

          publish.startPreparing();
          await tester.pump();

          // The scrim stops touches; the library must leave the semantics
          // tree too, or a screen reader could still reach its controls.
          expect(
            _reachableLabels(tester),
            isNot(contains(en.libraryCloseSemanticLabel)),
          );
          expect(
            tester.getSemantics(find.text(en.libraryPreparingVideo)),
            isSemantics(label: en.libraryPreparingVideo, isLiveRegion: true),
          );
        },
      );

      testWidgets(
        'keeps an unfinished session as a draft before it starts the new one',
        (tester) async {
          final clip = DivineVideoClip(
            id: 'selected',
            video: EditorVideo.file('/test/selected.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2026),
            targetAspectRatio: models.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
            thumbnailPath: '/test/selected.jpg',
            ghostFramePath: '/test/selected_ghost.jpg',
          );
          when(
            () => mockClipLibraryService.getAllClips(),
          ).thenAnswer((_) async => [clip]);
          when(
            () => mockDraftStorageService.draftExists(
              VideoEditorConstants.autoSaveId,
            ),
          ).thenAnswer((_) async => true);
          when(
            () => mockDraftStorageService.getDraftById(
              VideoEditorConstants.autoSaveId,
            ),
          ).thenAnswer(
            (_) async => _createTestDraft().copyWith(
              id: VideoEditorConstants.autoSaveId,
            ),
          );
          final saved = Completer<void>();
          when(
            () => mockDraftStorageService.saveDraft(any()),
          ).thenAnswer((_) => saved.future);
          final publish = _GatedVideoPublishNotifier(Completer<void>());

          await tester.pumpWidget(
            buildWidget(
              initialTabIndex: 1,
              tabsMode: LibraryTabsMode.withoutSounds,
              extraOverrides: [
                videoPublishProvider.overrideWith(() => publish),
              ],
            ),
          );
          await tester.pumpAndSettle();
          BlocProvider.of<ClipsLibraryBloc>(
              tester.element(find.byType(ClipsTab)),
            )
            ..add(const ClipsLibraryEnterSelectionMode())
            ..add(ClipsLibraryToggleSelection(clip));
          await tester.pumpAndSettle();

          await tester.tap(find.text(en.libraryCreateVideo(1)));
          await tester.pump();

          final draft =
              verify(
                    () => mockDraftStorageService.saveDraft(captureAny()),
                  ).captured.single
                  as DivineVideoDraft;
          expect(draft.id, isNot(VideoEditorConstants.autoSaveId));
          expect(draft.title, equals('Test Draft'));
          // Clearing deletes the autosave, so it must wait for the copy.
          expect(publish.clearAllCalls, isZero);

          saved.complete();
          await tester.pump();

          expect(publish.clearAllCalls, equals(1));
        },
      );
    });
    group('delete undo snackbar', () {
      testWidgets('tapping Undo after the screen is gone does not add to the '
          'closed bloc', (tester) async {
        final clip = DivineVideoClip(
          id: 'undo-clip-1',
          video: EditorVideo.file('/test/undo.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: models.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          thumbnailPath: '/test/undo.jpg',
          ghostFramePath: '/test/undo_ghost.jpg',
        );

        when(
          () => mockClipLibraryService.getAllClips(),
        ).thenAnswer((_) async => [clip]);
        when(
          () => mockClipLibraryService.recoverMissingAssets(any()),
        ).thenAnswer((_) async => [clip]);
        when(
          () => mockClipLibraryService.softDelete(any()),
        ).thenAnswer((_) async => true);

        final showLibrary = ValueNotifier<bool>(true);
        addTearDown(showLibrary.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              gallerySaveServiceProvider.overrideWithValue(
                mockGallerySaveService,
              ),
              clipLibraryServiceProvider.overrideWithValue(
                mockClipLibraryService,
              ),
              draftStorageServiceProvider.overrideWithValue(
                mockDraftStorageService,
              ),
              clipManagerProvider.overrideWith(ClipManagerNotifier.new),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
              home: Scaffold(
                body: ValueListenableBuilder<bool>(
                  valueListenable: showLibrary,
                  builder: (context, show, _) => show
                      ? const LibraryScreen(
                          initialTabIndex: 1,
                          tabsMode: LibraryTabsMode.withoutSounds,
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Trigger the delete → the app-level "Undo" snackbar appears.
        final clipsBloc = BlocProvider.of<ClipsLibraryBloc>(
          tester.element(find.byType(ClipsTab)),
        )..add(ClipsLibraryDeleteClip(clip));
        await tester.pumpAndSettle();

        expect(find.text(en.libraryClipsDeletedUndoLabel), findsOneWidget);

        // Navigate away: unmount the screen, closing its bloc, while the
        // app-level snackbar stays on screen.
        showLibrary.value = false;
        await tester.pump();
        expect(clipsBloc.isClosed, isTrue);

        await tester.tap(find.text(en.libraryClipsDeletedUndoLabel));
        await tester.pump();

        expect(tester.takeException(), isNull);
      });

      testWidgets('renders without an external Scaffold because LibraryScreen '
          'presents its own', (tester) async {
        // Regression guard: in production LibraryScreen is a full-screen route
        // with no ancestor Scaffold, so its floating snackbars (delete undo,
        // clip download feedback) only render if LibraryScreen provides a
        // Scaffold itself. `buildWidget` pumps LibraryScreen as `home:` with no
        // Scaffold wrapper, mirroring that structure. Before the fix this found
        // nothing.
        final clip = DivineVideoClip(
          id: 'undo-clip-2',
          video: EditorVideo.file('/test/undo2.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: models.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          thumbnailPath: '/test/undo2.jpg',
          ghostFramePath: '/test/undo2_ghost.jpg',
        );
        when(
          () => mockClipLibraryService.getAllClips(),
        ).thenAnswer((_) async => [clip]);
        when(
          () => mockClipLibraryService.recoverMissingAssets(any()),
        ).thenAnswer((_) async => [clip]);
        when(
          () => mockClipLibraryService.softDelete(any()),
        ).thenAnswer((_) async => true);

        await tester.pumpWidget(
          buildWidget(
            initialTabIndex: 1,
            tabsMode: LibraryTabsMode.withoutSounds,
          ),
        );
        await tester.pumpAndSettle();

        BlocProvider.of<ClipsLibraryBloc>(
          tester.element(find.byType(ClipsTab)),
        ).add(ClipsLibraryDeleteClip(clip));
        await tester.pumpAndSettle();

        expect(find.text(en.libraryClipsDeletedUndoLabel), findsOneWidget);
      });

      testWidgets('does not scrim the screen while the delete is in flight', (
        tester,
      ) async {
        // Regression guard: the blocking progress scrim used to cover the
        // whole screen for the handful of frames a soft delete takes, which
        // read as the library flashing black on every trashed clip.
        final clip = DivineVideoClip(
          id: 'scrim-clip-1',
          video: EditorVideo.file('/test/scrim.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime.now(),
          targetAspectRatio: models.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          thumbnailPath: '/test/scrim.jpg',
          ghostFramePath: '/test/scrim_ghost.jpg',
        );
        when(
          () => mockClipLibraryService.getAllClips(),
        ).thenAnswer((_) async => [clip]);
        when(
          () => mockClipLibraryService.recoverMissingAssets(any()),
        ).thenAnswer((_) async => [clip]);
        // Held open so the assertions run while the bloc is still deleting.
        final softDelete = Completer<bool>();
        when(
          () => mockClipLibraryService.softDelete(any()),
        ).thenAnswer((_) => softDelete.future);

        await tester.pumpWidget(
          buildWidget(
            initialTabIndex: 1,
            tabsMode: LibraryTabsMode.withoutSounds,
          ),
        );
        await tester.pumpAndSettle();

        final bloc = BlocProvider.of<ClipsLibraryBloc>(
          tester.element(find.byType(ClipsTab)),
        )..add(ClipsLibraryDeleteClip(clip));
        // One pump lets the bloc emit `deleting`, the second paints it.
        await tester.pump();
        await tester.pump();

        expect(bloc.state.isDeleting, isTrue);
        expect(
          find.byWidgetPredicate(
            (widget) => widget is Material && widget.color == VineTheme.scrim65,
          ),
          findsNothing,
        );
        expect(find.byType(CircularProgressIndicator), findsNothing);

        softDelete.complete(true);
        await tester.pumpAndSettle();
      });
    });

    group('save to gallery', () {
      late _MockClipProvenanceVerifier verifier;

      final clip = DivineVideoClip(
        id: 'clip-save',
        video: EditorVideo.file('/test/save.mp4'),
        duration: const Duration(seconds: 4),
        recordedAt: DateTime(2026),
        targetAspectRatio: models.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
        thumbnailPath: '/test/save.jpg',
        ghostFramePath: '/test/save_ghost.jpg',
      );

      setUp(() {
        verifier = _MockClipProvenanceVerifier();
        when(
          () => mockClipLibraryService.getAllClips(),
        ).thenAnswer((_) async => [clip]);
        when(
          () => mockClipLibraryService.recoverMissingAssets(any()),
        ).thenAnswer((_) async => [clip]);
        when(
          () => mockGallerySaveService.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySaveSuccess());
      });

      void verifiesAs(ClipProvenanceStatus status) => when(
        () => verifier.verify(any()),
      ).thenAnswer((_) async => ClipProvenanceResult(status));

      Future<void> saveSelectedClip(WidgetTester tester) async {
        await tester.pumpWidget(
          buildWidget(
            initialTabIndex: 1,
            tabsMode: LibraryTabsMode.withoutSounds,
            extraOverrides: [
              clipProvenanceVerifierProvider.overrideWithValue(verifier),
            ],
          ),
        );
        await tester.pumpAndSettle();
        tester
            .element(find.byType(ClipsTab))
            .read<ClipsLibraryBloc>()
            .add(ClipsLibraryToggleSelection(clip));
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel(en.librarySaveSelectedClipsTooltip),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('saves the selected clips and says so', (tester) async {
        verifiesAs(ClipProvenanceStatus.verified);

        await saveSelectedClip(tester);

        verify(
          () => mockGallerySaveService.saveVideoToGallery(any()),
        ).called(1);
        expect(
          find.text(
            en.libraryClipsSavedToDestination(
              1,
              GallerySaveService.destinationName,
            ),
          ),
          findsOneWidget,
        );
        final bloc = tester
            .element(find.byType(ClipsTab))
            .read<ClipsLibraryBloc>();
        expect(bloc.state.selectedClipIds, isEmpty);
      });

      testWidgets('shows how far the save got', (tester) async {
        verifiesAs(ClipProvenanceStatus.verified);
        final second = clip.copyWith(
          id: 'clip-save-2',
          video: EditorVideo.file('/test/save-2.mp4'),
        );
        when(
          () => mockClipLibraryService.getAllClips(),
        ).thenAnswer((_) async => [clip, second]);
        when(
          () => mockClipLibraryService.recoverMissingAssets(any()),
        ).thenAnswer((_) async => [clip, second]);
        final firstSave = Completer<GallerySaveResult>();
        when(
          () => mockGallerySaveService.saveVideoToGallery(any()),
        ).thenAnswer((_) => firstSave.future);

        await tester.pumpWidget(
          buildWidget(
            initialTabIndex: 1,
            tabsMode: LibraryTabsMode.withoutSounds,
            extraOverrides: [
              clipProvenanceVerifierProvider.overrideWithValue(verifier),
            ],
          ),
        );
        await tester.pumpAndSettle();
        tester.element(find.byType(ClipsTab)).read<ClipsLibraryBloc>()
          ..add(ClipsLibraryToggleSelection(clip))
          ..add(ClipsLibraryToggleSelection(second));
        await tester.pumpAndSettle();
        expect(
          _reachableLabels(tester),
          contains(en.libraryDeleteSelectedClipsTooltip),
        );
        await tester.tap(
          find.bySemanticsLabel(en.librarySaveSelectedClipsTooltip),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text(en.libraryGallerySaveProgress(1, 2)), findsOneWidget);
        // The scrim stops touches; the library must leave the semantics tree
        // too, or a screen reader could still delete or move the clips.
        expect(
          _reachableLabels(tester),
          isNot(contains(en.libraryDeleteSelectedClipsTooltip)),
        );

        firstSave.complete(const GallerySaveSuccess());
        await tester.pumpAndSettle();

        expect(find.text(en.libraryGallerySaveProgress(1, 2)), findsNothing);
      });

      testWidgets(
        'warns about a clip saved without its proof and names it on request',
        (tester) async {
          verifiesAs(ClipProvenanceStatus.noCredentials);

          await saveSelectedClip(tester);

          expect(
            find.text(en.libraryClipsSavedWithoutProof(1)),
            findsOneWidget,
          );

          await tester.tap(find.text(en.libraryClipsSavedWithoutProofDetails));
          await tester.pumpAndSettle();

          expect(find.byType(ClipGallerySaveWarningPage), findsOneWidget);
          // Test builds carry no signing token, so nothing could sign it.
          expect(
            find.text(en.libraryGallerySaveWarningSigningUnsupported),
            findsOneWidget,
          );
          expect(find.text(en.commonRetry), findsNothing);
        },
      );

      // The failure arm used to render `e.toString()` straight into the
      // snackbar; this pins the localized copy and that the raw exception
      // text does NOT reach the screen.
      testWidgets('shows localized copy and never the raw exception text', (
        tester,
      ) async {
        verifiesAs(ClipProvenanceStatus.verified);
        when(
          () => mockGallerySaveService.saveVideoToGallery(any()),
        ).thenThrow(Exception('boom-secret-path-/Users/someone/clip.mp4'));

        await saveSelectedClip(tester);

        expect(
          find.text(
            en.libraryClipsSaveFailed(GallerySaveService.destinationName),
          ),
          findsOneWidget,
        );
        expect(find.textContaining('boom-secret-path'), findsNothing);
      });
    });

    group('draft conversion', () {
      final convertedClip = DivineVideoClip(
        id: 'clip-converted',
        video: EditorVideo.file('/test/converted.mp4'),
        duration: const Duration(seconds: 4),
        recordedAt: DateTime(2026),
        targetAspectRatio: models.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
        thumbnailPath: '/test/converted.jpg',
        ghostFramePath: '/test/converted_ghost.jpg',
      );

      /// Opens the clips tab while a conversion is running, then lets it end
      /// with [outcome] after the clip landed in the library.
      Future<void> finishConversion(
        WidgetTester tester,
        DraftClipConversionStatus outcome,
      ) async {
        var libraryClips = <DivineVideoClip>[];
        when(
          () => mockClipLibraryService.getAllClips(),
        ).thenAnswer((_) async => libraryClips);
        final conversions = DraftClipConversions();
        final running = Completer<DraftClipConversionStatus>();
        unawaited(conversions.run(() => running.future));

        await tester.pumpWidget(
          buildWidget(
            initialTabIndex: 1,
            tabsMode: LibraryTabsMode.withoutSounds,
            extraOverrides: [
              draftClipConversionsProvider.overrideWithValue(conversions),
            ],
          ),
        );
        // Not pumpAndSettle: the converting scrim spins until the end.
        await tester.pump();
        await tester.pump();
        expect(find.byType(VideoClipThumbnailCard), findsNothing);

        libraryClips = [convertedClip];
        running.complete(outcome);
        await tester.pumpAndSettle();
      }

      testWidgets('shows the converted clip and says so', (tester) async {
        await finishConversion(tester, DraftClipConversionStatus.converted);

        expect(find.byType(VideoClipThumbnailCard), findsOneWidget);
        expect(
          find.text(en.libraryDraftConvertedToClipSnackbar),
          findsOneWidget,
        );
        expect(
          tester
              .widget<DivineSnackbarContainer>(
                find.byType(DivineSnackbarContainer),
              )
              .error,
          isFalse,
        );
      });
    });

    group('detached failures', () {
      late CrashReporter originalReporter;
      late _RecordingCrashReporter reporter;
      late ValueNotifier<bool> libraryVisible;

      setUp(() {
        originalReporter = detachedFailureReporter;
        reporter = _RecordingCrashReporter();
        detachedFailureReporter = reporter;
        libraryVisible = ValueNotifier<bool>(true);
      });

      tearDown(() {
        detachedFailureReporter = originalReporter;
        libraryVisible.dispose();
      });

      // A sheet lives on the navigator, not under the library, so it outlasts
      // the screen when an account change swaps the library out from under it.
      testWidgets(
        'picking a sort order after the library is gone neither throws nor '
        'reports',
        (tester) async {
          await tester.pumpWidget(
            buildWidget(
              initialTabIndex: 1,
              tabsMode: LibraryTabsMode.withoutSounds,
              libraryVisible: libraryVisible,
            ),
          );
          await tester.pumpAndSettle();
          final clipsBloc = BlocProvider.of<ClipsLibraryBloc>(
            tester.element(find.byType(ClipsTab)),
          );

          await tester.tap(
            find.bySemanticsLabel(en.libraryDisplayOptionsLabel),
          );
          await tester.pumpAndSettle();
          expect(find.text(en.librarySortOldestCreation), findsOneWidget);

          libraryVisible.value = false;
          await tester.pump();
          expect(clipsBloc.isClosed, isTrue);
          expect(find.text(en.librarySortOldestCreation), findsOneWidget);

          await tester.tap(find.text(en.librarySortOldestCreation));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(reporter.recordedErrors, isEmpty);
        },
      );

      testWidgets(
        'confirming empty trash after the library is gone neither throws nor '
        'reports',
        (tester) async {
          final trashed = DivineVideoClip(
            id: 'trashed',
            video: EditorVideo.file('/test/trashed.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2026),
            targetAspectRatio: models.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
            thumbnailPath: '/test/trashed.jpg',
            ghostFramePath: '/test/trashed_ghost.jpg',
            deletedAt: DateTime(2026),
          );
          when(
            () => mockClipLibraryService.getTrashedClips(),
          ).thenAnswer((_) async => [trashed]);

          await tester.pumpWidget(
            buildWidget(
              initialTabIndex: 1,
              tabsMode: LibraryTabsMode.withoutSounds,
              libraryVisible: libraryVisible,
            ),
          );
          await tester.pumpAndSettle();
          final clipsBloc = BlocProvider.of<ClipsLibraryBloc>(
            tester.element(find.byType(ClipsTab)),
          )..add(const ClipsLibraryFilterChanged(ClipLibraryTrashFilter()));
          await tester.pumpAndSettle();

          await tester.tap(find.text(en.libraryTrashEmptyAllLabel));
          await tester.pumpAndSettle();
          expect(find.text(en.libraryTrashEmptyConfirmTitle), findsOneWidget);

          libraryVisible.value = false;
          await tester.pump();
          expect(clipsBloc.isClosed, isTrue);
          expect(find.text(en.libraryTrashEmptyConfirmTitle), findsOneWidget);

          await tester.tap(find.text(en.libraryDeleteConfirm));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(reporter.recordedErrors, isEmpty);
          verifyNever(() => mockClipLibraryService.hardDelete(any()));
        },
      );

      testWidgets(
        'creating a video after the library is gone neither throws nor '
        'reports',
        (tester) async {
          final clip = DivineVideoClip(
            id: 'selected',
            video: EditorVideo.file('/test/selected.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2026),
            targetAspectRatio: models.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
            thumbnailPath: '/test/selected.jpg',
            ghostFramePath: '/test/selected_ghost.jpg',
          );
          when(
            () => mockClipLibraryService.getAllClips(),
          ).thenAnswer((_) async => [clip]);
          when(
            () => mockDraftStorageService.draftExists(
              VideoEditorConstants.autoSaveId,
            ),
          ).thenAnswer((_) async => false);
          final publish = _GatedVideoPublishNotifier(Completer<void>());

          await tester.pumpWidget(
            buildWidget(
              initialTabIndex: 1,
              tabsMode: LibraryTabsMode.withoutSounds,
              libraryVisible: libraryVisible,
              extraOverrides: [
                videoPublishProvider.overrideWith(() => publish),
              ],
            ),
          );
          await tester.pumpAndSettle();
          BlocProvider.of<ClipsLibraryBloc>(
              tester.element(find.byType(ClipsTab)),
            )
            ..add(const ClipsLibraryEnterSelectionMode())
            ..add(ClipsLibraryToggleSelection(clip));
          await tester.pumpAndSettle();

          await tester.tap(find.text(en.libraryCreateVideo(1)));
          await tester.pump();
          expect(publish.clearAllCalls, equals(1));

          libraryVisible.value = false;
          await tester.pump();
          publish.gate.complete();
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(reporter.recordedErrors, isEmpty);
        },
      );

      group('keeping the session before creating a video', () {
        final clip = DivineVideoClip(
          id: 'selected',
          video: EditorVideo.file('/test/selected.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime(2026),
          targetAspectRatio: models.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          thumbnailPath: '/test/selected.jpg',
          ghostFramePath: '/test/selected_ghost.jpg',
        );
        final editedAutosave = _createTestDraft().copyWith(
          id: VideoEditorConstants.autoSaveId,
        );
        late List<Completer<DivineVideoDraft?>> lookups;
        late _SessionEndingVideoPublishNotifier publish;

        setUp(() {
          lookups = [];
          publish = _SessionEndingVideoPublishNotifier();
          when(
            () => mockClipLibraryService.getAllClips(),
          ).thenAnswer((_) async => [clip]);
          when(
            () => mockDraftStorageService.draftExists(
              VideoEditorConstants.autoSaveId,
            ),
          ).thenAnswer((_) async => true);
          // Each keep waits on its own lookup, so a test decides when the
          // session it holds finishes.
          when(
            () => mockDraftStorageService.getDraftById(
              VideoEditorConstants.autoSaveId,
            ),
          ).thenAnswer((_) {
            final lookup = Completer<DivineVideoDraft?>();
            lookups.add(lookup);
            return lookup.future;
          });
          when(
            () => mockDraftStorageService.saveDraft(any()),
          ).thenAnswer((_) async {});
        });

        Future<void> selectClip(WidgetTester tester) async {
          await tester.pumpWidget(
            buildWidget(
              initialTabIndex: 1,
              tabsMode: LibraryTabsMode.withoutSounds,
              routed: true,
              extraOverrides: [
                videoPublishProvider.overrideWith(() => publish),
              ],
            ),
          );
          await tester.pumpAndSettle();
          BlocProvider.of<ClipsLibraryBloc>(
              tester.element(find.byType(ClipsTab)),
            )
            ..add(const ClipsLibraryEnterSelectionMode())
            ..add(ClipsLibraryToggleSelection(clip));
          await tester.pumpAndSettle();
        }

        // The first tap's clear ended the session the second tap was still
        // keeping, which reached Crashlytics as a StateError.
        testWidgets('a second tap neither keeps the session twice nor '
            'reports', (tester) async {
          await selectClip(tester);

          await tester.tap(find.text(en.libraryCreateVideo(1)));
          await tester.pump();
          await tester.tap(find.text(en.libraryCreateVideo(1)));
          await tester.pump();
          expect(lookups, hasLength(1));
          for (final lookup in lookups.toList()) {
            lookup.complete(editedAutosave);
            await tester.pumpAndSettle();
          }

          expect(tester.takeException(), isNull);
          expect(reporter.recordedErrors, isEmpty);
          verify(() => mockDraftStorageService.saveDraft(any())).called(1);
          expect(publish.clearAllCalls, equals(1));
        });

        // The router applies the editor push on the next frame, so a tap that
        // lands before it still finds the Library current.
        testWidgets('a tap before the editor opens does not replace the '
            'session again', (tester) async {
          // The first tap's clips schedule an autosave the second keep flushes.
          when(
            () => mockDraftStorageService.saveDraft(
              any(),
              deferOrphanCleanup: any(named: 'deferOrphanCleanup'),
              ownedFilesMemo: any(named: 'ownedFilesMemo'),
            ),
          ).thenAnswer((_) async {});
          await selectClip(tester);
          Future<void> settleWithoutFrame() async {
            for (var i = 0; i < 20; i++) {
              await tester.idle();
            }
          }

          await tester.tap(find.text(en.libraryCreateVideo(1)));
          await tester.pump();
          lookups.single.complete(null);
          await settleWithoutFrame();
          expect(publish.clearAllCalls, equals(1));

          await tester.tap(find.text(en.libraryCreateVideo(1)));
          await settleWithoutFrame();
          for (final lookup in lookups.skip(1).toList()) {
            lookup.complete(null);
          }
          await settleWithoutFrame();
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(lookups, hasLength(1));
          expect(publish.clearAllCalls, equals(1));
        });

        testWidgets('a session that ends while it is kept stops without a '
            'report or an error', (tester) async {
          await selectClip(tester);

          await tester.tap(find.text(en.libraryCreateVideo(1)));
          await tester.pump();
          // An account switch resets the editor the same way.
          await ProviderScope.containerOf(
            tester.element(find.byType(LibraryScreen)),
          ).read(videoEditorProvider.notifier).reset(keepAutosavedDraft: true);
          lookups.single.complete(editedAutosave);
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(reporter.recordedErrors, isEmpty);
          expect(find.text(en.videoMetadataFailedToSaveSnackbar), findsNothing);
          verifyNever(() => mockDraftStorageService.saveDraft(any()));
          expect(publish.clearAllCalls, isZero);
          // The editor did not open over the Library.
          expect(find.byType(ClipsTab), findsOneWidget);
        });

        testWidgets('a draft store failure says so and keeps the session', (
          tester,
        ) async {
          when(
            () => mockDraftStorageService.saveDraft(any()),
          ).thenAnswer((_) async => throw const FileSystemException('full'));
          await selectClip(tester);

          await tester.tap(find.text(en.libraryCreateVideo(1)));
          await tester.pump();
          lookups.single.complete(editedAutosave);
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.text(en.videoMetadataFailedToSaveSnackbar),
            findsOneWidget,
          );
          expect(publish.clearAllCalls, isZero);
          expect(reporter.recordedErrors, isEmpty);
          expect(find.byType(ClipsTab), findsOneWidget);
        });
      });

      // The category flows chain several sheets, so they are the longest-lived
      // detached work on this screen. Whatever one of them throws must reach
      // runDetached rather than escape as an unhandled error.
      group('category flows', () {
        final travel = ClipCategory(
          id: 'cat-travel',
          name: 'Travel',
          createdAt: DateTime(2026),
        );

        testWidgets(
          'deleting a category after the library is gone leaves nothing '
          'unhandled',
          (tester) async {
            when(
              () => mockClipLibraryService.getCategories(),
            ).thenAnswer((_) async => [travel]);

            await tester.pumpWidget(
              buildWidget(
                initialTabIndex: 1,
                tabsMode: LibraryTabsMode.withoutSounds,
                libraryVisible: libraryVisible,
              ),
            );
            await tester.pumpAndSettle();
            final clipsBloc =
                BlocProvider.of<ClipsLibraryBloc>(
                  tester.element(find.byType(ClipsTab)),
                )..add(
                  ClipsLibraryFilterChanged(
                    ClipLibraryCategoryFilter(travel.id),
                  ),
                );
            await tester.pumpAndSettle();

            await tester.tap(
              find.bySemanticsLabel(en.libraryCategoryManageSemanticLabel),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text(en.libraryCategoryDeleteAction));
            await tester.pumpAndSettle();
            final confirmTitle = en.libraryCategoryDeleteConfirmTitle(
              travel.name,
            );
            expect(find.text(confirmTitle), findsOneWidget);

            libraryVisible.value = false;
            await tester.pump();
            expect(clipsBloc.isClosed, isTrue);
            expect(find.text(confirmTitle), findsOneWidget);

            await tester.tap(find.text(en.commonDelete));
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            expect(reporter.recordedErrors, isEmpty);
          },
        );

        testWidgets(
          'renaming a category after the library is gone leaves nothing '
          'unhandled',
          (tester) async {
            when(
              () => mockClipLibraryService.getCategories(),
            ).thenAnswer((_) async => [travel]);

            await tester.pumpWidget(
              buildWidget(
                initialTabIndex: 1,
                tabsMode: LibraryTabsMode.withoutSounds,
                libraryVisible: libraryVisible,
              ),
            );
            await tester.pumpAndSettle();
            final clipsBloc =
                BlocProvider.of<ClipsLibraryBloc>(
                  tester.element(find.byType(ClipsTab)),
                )..add(
                  ClipsLibraryFilterChanged(
                    ClipLibraryCategoryFilter(travel.id),
                  ),
                );
            await tester.pumpAndSettle();

            await tester.tap(
              find.bySemanticsLabel(en.libraryCategoryManageSemanticLabel),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text(en.libraryCategoryRenameAction));
            await tester.pumpAndSettle();
            expect(find.text(en.libraryCategoryRenameTitle), findsOneWidget);

            libraryVisible.value = false;
            await tester.pump();
            expect(clipsBloc.isClosed, isTrue);
            expect(find.text(en.libraryCategoryRenameTitle), findsOneWidget);

            await tester.tap(find.text(en.libraryCategoryRenameAction));
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            expect(reporter.recordedErrors, isEmpty);
          },
        );

        testWidgets(
          'archiving selected clips after the library is gone leaves nothing '
          'unhandled',
          (tester) async {
            final filed = DivineVideoClip(
              id: 'filed',
              video: EditorVideo.file('/test/filed.mp4'),
              duration: const Duration(seconds: 2),
              recordedAt: DateTime(2026),
              targetAspectRatio: models.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
              thumbnailPath: '/test/filed.jpg',
              ghostFramePath: '/test/filed_ghost.jpg',
              categoryId: travel.id,
            );
            when(
              () => mockClipLibraryService.getAllClips(),
            ).thenAnswer((_) async => [filed]);
            when(
              () => mockClipLibraryService.getCategories(),
            ).thenAnswer((_) async => [travel]);

            await tester.pumpWidget(
              buildWidget(
                initialTabIndex: 1,
                tabsMode: LibraryTabsMode.withoutSounds,
                libraryVisible: libraryVisible,
              ),
            );
            await tester.pumpAndSettle();
            final clipsBloc =
                BlocProvider.of<ClipsLibraryBloc>(
                    tester.element(find.byType(ClipsTab)),
                  )
                  ..add(const ClipsLibraryEnterSelectionMode())
                  ..add(ClipsLibraryToggleSelection(filed));
            await tester.pumpAndSettle();

            await tester.tap(
              find.bySemanticsLabel(en.libraryMoveSelectedClipsTooltip),
            );
            await tester.pumpAndSettle();
            // "Archive" is also a filter chip, so scope the tap to the sheet.
            await tester.tap(
              find.descendant(
                of: find.byType(VineBottomSheet),
                matching: find.text(en.libraryArchiveAction),
              ),
            );
            await tester.pumpAndSettle();
            final keepAction = en.libraryArchiveKeepCategoryAction(travel.name);
            expect(find.text(keepAction), findsOneWidget);

            libraryVisible.value = false;
            await tester.pump();
            expect(clipsBloc.isClosed, isTrue);
            expect(find.text(keepAction), findsOneWidget);

            await tester.tap(find.text(keepAction));
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            expect(reporter.recordedErrors, isEmpty);
          },
        );
      });
    });

    group('gallery import', () {
      const pickedPath = '/picked/clip.mp4';
      const manifestId = 'urn:c2pa:3fa85f64-5717-4562-b3fc-2c963f66afa6';
      final importedClip = DivineVideoClip(
        id: 'gallery_clip_1',
        video: EditorVideo.file('/test/gallery_clip_1.mp4'),
        duration: const Duration(seconds: 3),
        recordedAt: DateTime(2026),
        targetAspectRatio: models.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
        thumbnailPath: '/test/gallery_clip_1.jpg',
        ghostFramePath: '/test/gallery_clip_1_ghost.jpg',
      );
      const verified = ClipProvenanceResult(
        ClipProvenanceStatus.verified,
        activeManifestId: manifestId,
      );

      late _MockImagePicker picker;
      late _MockClipProvenanceVerifier verifier;
      late _MockVideoClipImportService importService;

      setUp(() {
        picker = _MockImagePicker();
        verifier = _MockClipProvenanceVerifier();
        importService = _MockVideoClipImportService();
        when(
          () => picker.pickMultiVideo(),
        ).thenAnswer((_) async => [XFile(pickedPath)]);
        when(
          () => mockClipLibraryService.recoverMissingAssets(any()),
        ).thenAnswer(
          (invocation) async =>
              invocation.positionalArguments.first as List<DivineVideoClip>,
        );
      });

      List<Override> importOverrides() => [
        libraryVideoPickerProvider.overrideWithValue(picker),
        clipProvenanceVerifierProvider.overrideWithValue(verifier),
        videoClipImportServiceProvider.overrideWithValue(importService),
        galleryClipThumbnailLoaderProvider.overrideWithValue((_) async => null),
      ];

      void stubImportSuccess() {
        when(
          () => importService.importGalleryClip(
            source: any(named: 'source'),
            c2paManifestId: any(named: 'c2paManifestId'),
            contributorPubkeys: any(named: 'contributorPubkeys'),
          ),
        ).thenAnswer((_) async {
          when(
            () => mockClipLibraryService.getAllClips(),
          ).thenAnswer((_) async => [importedClip]);
          return VideoClipImportSuccess(importedClip);
        });
      }

      Future<void> pumpLibrary(
        WidgetTester tester, {
        bool explainerSeen = true,
      }) async {
        if (explainerSeen) {
          await sharedPreferences.setBool(
            GalleryClipImportPrefs.explainerShownKey,
            true,
          );
        }
        // Routed, so the import page closes through go_router as in the app.
        await tester.pumpWidget(
          buildWidget(
            initialTabIndex: 1,
            extraOverrides: importOverrides(),
            routed: true,
          ),
        );
        await tester.pumpAndSettle();
      }

      /// Taps the import action and lets any sheet or page transition finish.
      ///
      /// Pumps for the transition instead of settling: a video still being
      /// checked keeps its spinner turning, so the tree never settles.
      Future<void> tapImport(WidgetTester tester) async {
        await tester.tap(find.bySemanticsLabel(en.libraryGalleryImportLabel));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      group('explainer', () {
        testWidgets('explains the check before the first pick', (
          tester,
        ) async {
          await pumpLibrary(tester, explainerSeen: false);

          await tapImport(tester);

          expect(
            find.text(en.libraryGalleryImportExplainerTitle),
            findsOneWidget,
          );
          verifyNever(() => picker.pickMultiVideo());

          await tester.tap(find.text(en.libraryGalleryImportExplainerButton));
          await tester.pumpAndSettle();

          verify(() => picker.pickMultiVideo()).called(1);
          expect(
            sharedPreferences.getBool(GalleryClipImportPrefs.explainerShownKey),
            isTrue,
          );
        });

        testWidgets('skips the explainer once it was confirmed', (
          tester,
        ) async {
          when(() => picker.pickMultiVideo()).thenAnswer((_) async => []);
          await pumpLibrary(tester);

          await tapImport(tester);

          expect(
            find.text(en.libraryGalleryImportExplainerTitle),
            findsNothing,
          );
          verify(() => picker.pickMultiVideo()).called(1);
        });

        testWidgets('opens no picker when the explainer is dismissed', (
          tester,
        ) async {
          await pumpLibrary(tester, explainerSeen: false);

          await tapImport(tester);
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();

          expect(
            find.text(en.libraryGalleryImportExplainerTitle),
            findsNothing,
          );
          verifyNever(() => picker.pickMultiVideo());
          expect(
            sharedPreferences.getBool(GalleryClipImportPrefs.explainerShownKey),
            isNull,
          );
        });
      });

      group('import page', () {
        testWidgets('checks each picked video and shows its result', (
          tester,
        ) async {
          final verification = Completer<ClipProvenanceResult>();
          when(
            () => verifier.verify(pickedPath),
          ).thenAnswer((_) => verification.future);
          stubImportSuccess();
          await pumpLibrary(tester);

          await tapImport(tester);

          expect(find.byType(GalleryClipImportView), findsOneWidget);
          expect(
            find.text(en.libraryGalleryImportItemChecking),
            findsOneWidget,
          );
          expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);

          verification.complete(verified);
          await tester.pumpAndSettle();

          expect(find.text(en.libraryGalleryImportItemAdded), findsOneWidget);
          expect(find.byType(DivineCircularProgressIndicator), findsNothing);
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is DivineIcon &&
                  widget.icon == DivineIconName.checkCircle,
            ),
            findsOneWidget,
          );
        });

        testWidgets('marks a video that fails the check as rejected', (
          tester,
        ) async {
          when(() => verifier.verify(pickedPath)).thenAnswer(
            (_) async =>
                const ClipProvenanceResult(ClipProvenanceStatus.noCredentials),
          );
          await pumpLibrary(tester);

          await tapImport(tester);

          expect(
            find.text(en.libraryGalleryImportItemNotVerified),
            findsOneWidget,
          );
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is DivineIcon &&
                  widget.icon == DivineIconName.prohibit,
            ),
            findsOneWidget,
          );
          verifyZeroInteractions(importService);
        });

        testWidgets('shows the added clip in the grid after Done', (
          tester,
        ) async {
          when(
            () => verifier.verify(pickedPath),
          ).thenAnswer((_) async => verified);
          stubImportSuccess();
          await pumpLibrary(tester);
          expect(find.byType(VideoClipThumbnailCard), findsNothing);

          await tapImport(tester);
          await tester.tap(find.text(en.libraryGalleryImportDone));
          await tester.pumpAndSettle();

          expect(find.byType(GalleryClipImportView), findsNothing);
          expect(find.byType(VideoClipThumbnailCard), findsOneWidget);
        });

        testWidgets('keeps importing after the page is closed', (
          tester,
        ) async {
          final verification = Completer<ClipProvenanceResult>();
          when(
            () => verifier.verify(pickedPath),
          ).thenAnswer((_) => verification.future);
          stubImportSuccess();
          await pumpLibrary(tester);

          await tapImport(tester);
          // The system back gesture, as the page has no Material back button.
          await tester.binding.handlePopRoute();
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          verification.complete(verified);
          await tester.pumpAndSettle();

          expect(find.byType(GalleryClipImportView), findsNothing);
          expect(find.byType(VideoClipThumbnailCard), findsOneWidget);
        });

        testWidgets('reopens the running import instead of picking again', (
          tester,
        ) async {
          final verification = Completer<ClipProvenanceResult>();
          when(
            () => verifier.verify(pickedPath),
          ).thenAnswer((_) => verification.future);
          stubImportSuccess();
          await pumpLibrary(tester);

          await tapImport(tester);
          // The system back gesture, as the page has no Material back button.
          await tester.binding.handlePopRoute();
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tapImport(tester);

          expect(find.byType(GalleryClipImportView), findsOneWidget);
          verify(() => picker.pickMultiVideo()).called(1);

          verification.complete(verified);
          await tester.pumpAndSettle();
        });

        testWidgets('opens no page when the picker is dismissed', (
          tester,
        ) async {
          when(() => picker.pickMultiVideo()).thenAnswer((_) async => []);
          await pumpLibrary(tester);

          await tapImport(tester);

          expect(find.byType(GalleryClipImportView), findsNothing);
          verifyZeroInteractions(verifier);
        });
      });
    });

    group('web', () {
      testWidgets('shows mobile-app intercept instead of tabs', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.text(en.libraryWebUnavailableHeadline), findsOneWidget);
        expect(find.text(en.libraryWebUnavailableDescription), findsOneWidget);
        expect(find.text(en.libraryTabDrafts), findsNothing);
        expect(find.text(en.libraryTabClips), findsNothing);
      }, skip: !kIsWeb);
    });

    group('crop guide', () {
      DivineVideoClip shaped(String id, models.AspectRatio aspectRatio) =>
          DivineVideoClip(
            id: id,
            video: EditorVideo.file('/test/$id.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2026),
            targetAspectRatio: aspectRatio,
            originalAspectRatio: aspectRatio.value,
            thumbnailPath: '/test/$id.jpg',
            ghostFramePath: '/test/${id}_ghost.jpg',
          );

      /// Taps a vertical clip and then a square one in the picker, and
      /// returns what ended up selected.
      Future<Set<String>> pickVerticalThenSquare(
        WidgetTester tester, {
        double? cropGuideAspectRatio,
      }) async {
        final vertical = shaped('vertical', models.AspectRatio.vertical);
        final square = shaped('square', models.AspectRatio.square);
        when(
          () => mockClipLibraryService.getAllClips(),
        ).thenAnswer((_) async => [vertical, square]);
        when(
          () => mockClipLibraryService.recoverMissingAssets(any()),
        ).thenAnswer((_) async => [vertical, square]);
        await tester.pumpWidget(
          buildWidget(
            selectionMode: true,
            initialTabIndex: 1,
            cropGuideAspectRatio: cropGuideAspectRatio,
          ),
        );
        await tester.pumpAndSettle();
        Finder cardOf(DivineVideoClip clip) => find.byWidgetPredicate(
          (widget) =>
              widget is VideoClipThumbnailCard && widget.clip.id == clip.id,
        );

        await tester.tap(cardOf(vertical));
        await tester.pumpAndSettle();
        await tester.tap(cardOf(square));
        await tester.pumpAndSettle();

        return tester
            .element(find.byType(ClipsTab))
            .read<ClipsLibraryBloc>()
            .state
            .selectedClipIds;
      }

      testWidgets(
        'editor picker selects a square Classic beside a vertical recording',
        (tester) async {
          final recording = shaped('recording', models.AspectRatio.vertical);
          final classic =
              shaped('classic_vine_source', models.AspectRatio.square).copyWith(
                importedSource: true,
                sourceCredits: const [
                  models.ClipSourceCredit(
                    authorPubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
                    eventId: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
                  ),
                ],
              );
          when(() => mockClipLibraryService.getAllClips())
              .thenAnswer((_) async => [recording, classic]);
          when(() => mockClipLibraryService.recoverMissingAssets(any()))
              .thenAnswer((_) async => [recording, classic]);
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(sharedPreferences),
                clipLibraryServiceProvider.overrideWithValue(
                  mockClipLibraryService,
                ),
                draftStorageServiceProvider.overrideWithValue(
                  mockDraftStorageService,
                ),
              ],
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: LibraryScreen.editorPicker(editorClips: [recording]),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(en.libraryTabFromOthers));
          await tester.pumpAndSettle();
          final card = find.byWidgetPredicate(
            (widget) =>
                widget is VideoClipThumbnailCard &&
                widget.clip.id == classic.id,
          );
          expect(tester.widget<VideoClipThumbnailCard>(card).disabled, isFalse);
          await tester.tap(card);
          await tester.pumpAndSettle();
          expect(
            tester
                .element(find.byType(ClipsTab))
                .read<ClipsLibraryBloc>()
                .state
                .selectedClipIds,
            {recording.id, classic.id},
          );
        },
      );

      testWidgets('lets a picker with a crop guide pick two shapes', (
        tester,
      ) async {
        expect(
          await pickVerticalThenSquare(tester, cropGuideAspectRatio: 1),
          {'vertical', 'square'},
        );
      });

      testWidgets('keeps a second shape out without a crop guide', (
        tester,
      ) async {
        expect(await pickVerticalThenSquare(tester), {'vertical'});
      });
    });
  });
}
