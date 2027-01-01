// ABOUTME: Tests for the recorder-exit auth gate in video_recorder_navigation.
// ABOUTME: Covers the authenticated (proceed) and restore-then-terminal
// ABOUTME: (draft + route to Welcome) paths for both recorder-exit entries.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/blocs/clips_library/clips_library_bloc.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_publish/video_publish_provider_state.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/models/video_reply_context.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/providers/video_reply_context_provider.dart';
import 'package:openvine/screens/auth/welcome_screen.dart';
import 'package:openvine/screens/feed/video_feed_page.dart';
import 'package:openvine/screens/library_screen.dart';
import 'package:openvine/screens/video_editor/video_editor_screen.dart';
import 'package:openvine/screens/video_metadata/video_metadata_screen.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_opening.dart';
import 'package:openvine/widgets/video_recorder/clip_delete_snackbar.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_navigation.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:sound_service/sound_service.dart';

import '../../helpers/test_pubkeys.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

class _MockAudioSessionService extends Mock implements AudioSessionService {}

class _MockDraftStorageService extends Mock implements DraftStorageService {}

class _FakeVideoPublishNotifier extends VideoPublishNotifier {
  final keepAutosavedDraftValues = <bool>[];

  @override
  VideoPublishProviderState build() => const VideoPublishProviderState();

  @override
  Future<void> clearAll({bool keepAutosavedDraft = false}) async {
    keepAutosavedDraftValues.add(keepAutosavedDraft);
  }
}

class _FakeVideoEditorNotifier extends VideoEditorNotifier {
  bool saveAsDraftCalled = false;
  bool startRenderVideoCalled = false;
  DraftSaveOutcome saveResult = DraftSaveOutcome.saved;
  int restoreDraftCalls = 0;
  int removeAutosavedDraftCalls = 0;
  Completer<void>? restoreGate;
  Completer<void>? removeGate;
  Completer<void>? startRenderCompleter;

  /// Clips the autosave hands back, mirroring the real restore writing them
  /// into the clip manager.
  List<DivineVideoClip> clipsToRestore = const [];

  /// The sound the recorder picked before the test navigates.
  AudioEvent? initialSound;
  bool muteClipsForSelectedSound = true;

  @override
  VideoEditorProviderState build() => VideoEditorProviderState(
    selectedSound: initialSound,
    muteClipsForSelectedSound: muteClipsForSelectedSound,
  );

  @override
  Future<bool> restoreDraft([String? draftId]) async {
    restoreDraftCalls++;
    await restoreGate?.future;
    if (clipsToRestore.isEmpty) return false;
    (ref.read(clipManagerProvider.notifier) as _FakeClipManagerNotifier)
        .setClips(clipsToRestore);
    return true;
  }

  @override
  Future<void> removeAutosavedDraft() async {
    removeAutosavedDraftCalls++;
    await removeGate?.future;
  }

  @override
  Future<DraftSaveOutcome> saveAsDraft({
    bool enforceCreateNewDraft = false,
  }) async {
    saveAsDraftCalled = true;
    return saveResult;
  }

  @override
  Future<void> startRenderVideo() async {
    startRenderVideoCalled = true;
    await startRenderCompleter?.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockAuthService mockAuthService;
  late _MockVideoRecorderBloc recorderBloc;
  late _MockAudioSessionService audioSessionService;
  late _FakeVideoEditorNotifier fakeEditor;
  late _FakeVideoPublishNotifier fakePublish;
  late _FakeClipManagerNotifier fakeClipManager;
  late _MockDraftStorageService mockDraftStorageService;

  setUpAll(() {
    registerFallbackValue(const VideoRecorderCameraPausedForNavigation());
  });

  setUp(() {
    mockAuthService = _MockAuthService();
    recorderBloc = _MockVideoRecorderBloc();
    audioSessionService = _MockAudioSessionService();
    fakeEditor = _FakeVideoEditorNotifier();
    fakePublish = _FakeVideoPublishNotifier();
    fakeClipManager = _FakeClipManagerNotifier();
    mockDraftStorageService = _MockDraftStorageService();
    when(
      () => mockDraftStorageService.getAutosaveDraft(),
    ).thenAnswer((_) async => null);

    when(() => recorderBloc.state).thenReturn(const VideoRecorderBlocState());
    when(() => recorderBloc.isClosed).thenReturn(false);
    when(() => recorderBloc.add(any())).thenAnswer((invocation) {
      final event = invocation.positionalArguments.single as VideoRecorderEvent;
      if (event is VideoRecorderCameraPausedForNavigation) {
        event.completion?.complete();
      }
    });
    when(
      () => audioSessionService.configureForMixedPlayback(),
    ).thenAnswer((_) async {});
    when(
      () => audioSessionService.resetAudioSession(),
    ).thenAnswer((_) async {});
    when(
      () => mockAuthService.authStateStream,
    ).thenAnswer((_) => const Stream<AuthState>.empty());
  });

  /// [pushRecorder] starts on a home screen so the recorder can be pushed over
  /// it, which is what lets a stray pop close the recorder.
  Widget buildHarness({bool pushRecorder = false}) {
    final router = GoRouter(
      initialLocation: pushRecorder ? '/home' : '/recorder',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => const _StubScreen(label: 'home'),
        ),
        GoRoute(
          path: '/recorder',
          builder: (context, state) => BlocProvider<VideoRecorderBloc>.value(
            value: recorderBloc,
            child: const _RecorderHarness(),
          ),
        ),
        GoRoute(
          path: VideoEditorScreen.path,
          builder: (_, _) => const _StubScreen(label: 'editor'),
        ),
        GoRoute(
          path: VideoMetadataScreen.path,
          builder: (_, _) => const _StubScreen(label: 'metadata'),
        ),
        GoRoute(
          path: LibraryScreen.clipsOnlyPath,
          name: LibraryScreen.clipsOnlyRouteName,
          builder: (_, _) => const _StubScreen(label: 'library'),
        ),
        GoRoute(
          path: WelcomeScreen.path,
          builder: (_, _) => const _StubScreen(label: 'welcome'),
        ),
        GoRoute(
          path: VideoFeedPage.pathForIndex(0),
          builder: (_, _) => const _StubScreen(label: 'feed'),
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        authServiceProvider.overrideWithValue(mockAuthService),
        videoEditorProvider.overrideWith(() => fakeEditor),
        videoPublishProvider.overrideWith(() => fakePublish),
        clipManagerProvider.overrideWith(() => fakeClipManager),
        audioSessionServiceProvider.overrideWithValue(audioSessionService),
        draftStorageServiceProvider.overrideWithValue(mockDraftStorageService),
      ],
      child: MaterialApp.router(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
  }

  group('closeVideoRecorder', () {
    testWidgets('discards the session when it has to leave via go', (
      tester,
    ) async {
      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('close-recorder')));
      await tester.pumpAndSettle();

      expect(find.text('feed'), findsOneWidget);
      // Nothing to pop means the recorder's PopScope never runs, so this exit
      // has to end the session itself — otherwise its clips (and with them the
      // aspect ratio they lock in) survive into the next camera open.
      expect(fakePublish.keepAutosavedDraftValues, [isFalse]);
    });
  });

  group('recorder-exit auth gate', () {
    group('when already authenticated', () {
      setUp(() {
        when(
          () => mockAuthService.authState,
        ).thenReturn(AuthState.authenticated);
      });

      testWidgets('openVideoEditorFromRecorder proceeds to the editor '
          'without saving a draft', (tester) async {
        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pumpAndSettle();

        expect(find.text('editor'), findsOneWidget);
        expect(fakeEditor.saveAsDraftCalled, isFalse);
        verify(() => audioSessionService.configureForMixedPlayback()).called(1);
        verifyNever(() => audioSessionService.resetAudioSession());
        // The lock guards the camera against a volume / BLE trigger racing the
        // push — it is the feature's only production trigger, so assert it
        // fired (deleting it would silently disable the lock).
        verify(
          () => recorderBloc.add(
            const VideoRecorderRecordingLockedForNavigation(),
          ),
        ).called(1);
      });

      testWidgets('opens metadata while classic-mode rendering runs', (
        tester,
      ) async {
        final renderCompleter = Completer<void>();
        fakeEditor.startRenderCompleter = renderCompleter;
        when(() => recorderBloc.state).thenReturn(
          const VideoRecorderBlocState(recorderMode: VideoRecorderMode.classic),
        );

        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pumpAndSettle();

        expect(fakeEditor.startRenderVideoCalled, isTrue);
        expect(renderCompleter.isCompleted, isFalse);
        expect(find.text('metadata'), findsOneWidget);

        renderCompleter.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('openRecorderLibrary proceeds to the library '
          'without saving a draft', (tester) async {
        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-library')));
        await tester.pumpAndSettle();

        expect(find.text('library'), findsOneWidget);
        expect(fakeEditor.saveAsDraftCalled, isFalse);
        verify(() => audioSessionService.resetAudioSession()).called(1);
        verifyNever(() => audioSessionService.configureForMixedPlayback());
        // The lock guards the camera against a volume / BLE trigger racing the
        // push — it is the feature's only production trigger, so assert it
        // fired (deleting it would silently disable the lock).
        verify(
          () => recorderBloc.add(
            const VideoRecorderRecordingLockedForNavigation(),
          ),
        ).called(1);
      });

      testWidgets('openRecorderLibrary scopes the library to stop-motion '
          'clips in stop-motion mode', (tester) async {
        when(() => recorderBloc.state).thenReturn(
          const VideoRecorderBlocState(
            recorderMode: VideoRecorderMode.stopMotion,
          ),
        );

        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-library')));
        await tester.pumpAndSettle();

        final library = GoRouterState.of(tester.element(find.text('library')));
        expect(
          library.uri.queryParameters['type'],
          equals(LibraryClipTypeFilter.stopMotion.queryValue),
        );
      });

      testWidgets('openRecorderLibrary scopes the library to video clips '
          'in capture mode', (tester) async {
        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-library')));
        await tester.pumpAndSettle();

        final library = GoRouterState.of(tester.element(find.text('library')));
        expect(
          library.uri.queryParameters['type'],
          equals(LibraryClipTypeFilter.video.queryValue),
        );
      });

      testWidgets('openRecorderLibrary brings the camera back after the '
          'library was closed during its entrance animation', (tester) async {
        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-library')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        // Popped before it covers the recorder, as Android back can do.
        GoRouter.of(tester.element(find.text('library'))).pop();
        await tester.pumpAndSettle();

        expect(find.text('library'), findsNothing);
        // Only this start releases the recording lock set before the push, and
        // the camera has to be released before it can start again.
        verifyInOrder([
          () => recorderBloc.add(
            const VideoRecorderRecordingLockedForNavigation(),
          ),
          () => recorderBloc.add(
            any(that: isA<VideoRecorderCameraPausedForNavigation>()),
          ),
          () => recorderBloc.add(const VideoRecorderInitializeRequested()),
        ]);
      });

      testWidgets('openVideoEditorFromRecorder mutes clips recorded against a '
          'sound', (tester) async {
        fakeEditor.initialSound = AudioEvent(
          id: 'sound',
          pubkey: 'a' * 64,
          createdAt: 0,
          url: 'https://example.com/audio.mp3',
        );

        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pumpAndSettle();

        expect(fakeClipManager.muteAllClipsCalled, isTrue);
        expect(find.text('editor'), findsOneWidget);
        verify(() => audioSessionService.configureForMixedPlayback()).called(1);
      });

      testWidgets('openVideoEditorFromRecorder does not mute clips recorded '
          'without a sound', (tester) async {
        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pumpAndSettle();

        expect(fakeClipManager.muteAllClipsCalled, isFalse);
        expect(find.text('editor'), findsOneWidget);
        verify(() => audioSessionService.configureForMixedPlayback()).called(1);
      });

      testWidgets('openVideoEditorFromRecorder preserves clip audio for a '
          'restored sound that is not a recorder track', (tester) async {
        fakeEditor
          ..initialSound = AudioEvent(
            id: 'sound',
            pubkey: 'a' * 64,
            createdAt: 0,
            url: 'https://example.com/audio.mp3',
          )
          ..muteClipsForSelectedSound = false;

        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pumpAndSettle();

        expect(fakeClipManager.muteAllClipsCalled, isFalse);
        expect(find.text('editor'), findsOneWidget);
      });

      testWidgets('openVideoEditorFromRecorder finalizes a pending clip '
          'deletion and dismisses the Undo snackbar', (tester) async {
        fakeClipManager.initialPendingDeletion = ClipPendingDeletion(
          clip: DivineVideoClip(
            id: 'pending-clip',
            video: EditorVideo.file('/path/to/video.mp4'),
            duration: const Duration(seconds: 1),
            recordedAt: DateTime(2026),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
          ),
          originalIndex: 0,
        );

        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.tap(find.byKey(const Key('show-delete-snackbar')));
        await tester.pump();
        expect(find.text(l10n.videoRecorderClipUndoLabel), findsOneWidget);

        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pumpAndSettle();

        // The editor seeds its session from the clip list at navigation time
        // (classic renders it), so a pending Undo must not survive the push.
        expect(find.text('editor'), findsOneWidget);
        expect(fakeClipManager.commitPendingDeletionCalls, equals(1));
        expect(find.text(l10n.videoRecorderClipUndoLabel), findsNothing);
      });

      testWidgets('openVideoEditorFromRecorder hands the editor the moment '
          '"Next" was tapped', (tester) async {
        fakeClipManager
          ..initialPendingDeletion = ClipPendingDeletion(
            clip: DivineVideoClip(
              id: 'pending-clip',
              video: EditorVideo.file('/path/to/video.mp4'),
              duration: const Duration(seconds: 1),
              recordedAt: DateTime(2026),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
            originalIndex: 0,
          )
          ..commitGate = Completer<void>();

        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pump();
        // The pending deletion holds the editor back after the tap.
        await tester.pump(const Duration(milliseconds: 400));
        fakeClipManager.commitGate!.complete();
        // The editor's first frame, before its entrance animation runs: no
        // time has passed since the push, so the 400 ms come from the tap.
        await tester.pump();
        await tester.pump();

        final extra = GoRouterState.of(
          tester.element(find.text('editor')),
        ).extra;
        expect(extra, isA<RecorderEditorOpening>());
        expect(
          (extra! as RecorderEditorOpening).elapsedMs,
          greaterThanOrEqualTo(400),
        );
        await tester.pumpAndSettle();
      });

      testWidgets('openVideoEditorFromRecorder resets the session for a mode '
          'without a video editor (routes to metadata)', (tester) async {
        when(() => recorderBloc.state).thenReturn(
          const VideoRecorderBlocState(recorderMode: VideoRecorderMode.classic),
        );

        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pumpAndSettle();

        expect(find.text('metadata'), findsOneWidget);
        verify(() => audioSessionService.resetAudioSession()).called(1);
        verifyNever(() => audioSessionService.configureForMixedPlayback());
      });
    });

    group('opening the editor more than once', () {
      setUp(() {
        when(
          () => mockAuthService.authState,
        ).thenReturn(AuthState.authenticated);
        // The bloc keeps the editor navigation in its state; the mock has to
        // carry it for the guard to have anything to read.
        var state = const VideoRecorderBlocState();
        when(() => recorderBloc.state).thenAnswer((_) => state);
        when(() => recorderBloc.add(any())).thenAnswer((invocation) {
          switch (invocation.positionalArguments.single) {
            case VideoRecorderEditorNavigationStarted():
              state = state.copyWith(editorNavigationInProgress: true);
            case VideoRecorderEditorNavigationEnded():
              state = state.copyWith(editorNavigationInProgress: false);
            case VideoRecorderCameraPausedForNavigation(:final completion):
              completion?.complete();
          }
        });
      });

      testWidgets('openVideoEditorFromRecorder opens one editor when next is '
          'tapped again before the first one opened', (tester) async {
        final authStates = StreamController<AuthState>.broadcast();
        addTearDown(authStates.close);
        when(() => mockAuthService.authState).thenReturn(AuthState.checking);
        when(
          () => mockAuthService.authStateStream,
        ).thenAnswer((_) => authStates.stream);

        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        // Both taps land while the first one waits on the auth restore: the
        // window a fast double tap on "next" hits before the editor is pushed.
        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pump();

        when(
          () => mockAuthService.authState,
        ).thenReturn(AuthState.authenticated);
        authStates.add(AuthState.authenticated);
        await tester.pumpAndSettle();

        expect(find.text('editor', skipOffstage: false), findsOneWidget);
      });

      testWidgets('openVideoEditorFromRecorder opens the editor again once '
          'the first one closed', (tester) async {
        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pumpAndSettle();
        GoRouter.of(tester.element(find.text('editor'))).pop();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pumpAndSettle();

        expect(find.text('editor'), findsOneWidget);
      });

      testWidgets('openVideoEditorFromRecorder opens the editor again after '
          'it was closed during its entrance animation', (tester) async {
        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        // Popped before it covers the recorder, as Android back can do.
        GoRouter.of(tester.element(find.text('editor'))).pop();
        await tester.pumpAndSettle();
        expect(find.text('editor'), findsNothing);
        // The camera comes back as after any other return, which also
        // releases the recording lock set before the push.
        verify(
          () => recorderBloc.add(const VideoRecorderInitializeRequested()),
        ).called(1);

        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pumpAndSettle();

        expect(find.text('editor'), findsOneWidget);
      });
    });

    group('when restore resolves to terminal unauthenticated', () {
      setUp(() {
        when(() => mockAuthService.authState).thenReturn(AuthState.checking);
        when(
          () => mockAuthService.authStateStream,
        ).thenAnswer((_) => Stream<AuthState>.value(AuthState.unauthenticated));
      });

      testWidgets('openVideoEditorFromRecorder saves a draft, shows the '
          'snackbar, and routes to Welcome', (tester) async {
        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pumpAndSettle();

        expect(fakeEditor.saveAsDraftCalled, isTrue);
        expect(
          find.text(l10n.uploadFailureSheetSavedToDraftsSnackbar),
          findsOneWidget,
        );
        expect(find.text('welcome'), findsOneWidget);
        expect(find.text('editor'), findsNothing);

        await tester.pumpAndSettle(const Duration(seconds: 5));
      });

      testWidgets('openRecorderLibrary saves a draft, shows the snackbar, '
          'and routes to Welcome', (tester) async {
        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.tap(find.byKey(const Key('open-library')));
        await tester.pumpAndSettle();

        expect(fakeEditor.saveAsDraftCalled, isTrue);
        expect(
          find.text(l10n.uploadFailureSheetSavedToDraftsSnackbar),
          findsOneWidget,
        );
        expect(find.text('welcome'), findsOneWidget);
        expect(find.text('library'), findsNothing);

        await tester.pumpAndSettle(const Duration(seconds: 5));
      });

      testWidgets('openVideoEditorFromRecorder with a save already in flight '
          'shows no snackbar and stays on the recorder', (tester) async {
        fakeEditor.saveResult = DraftSaveOutcome.alreadyInProgress;

        await tester.pumpWidget(buildHarness());
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.tap(find.byKey(const Key('open-editor')));
        await tester.pumpAndSettle();

        expect(fakeEditor.saveAsDraftCalled, isTrue);
        expect(
          find.text(l10n.uploadFailureSheetSavedToDraftsSnackbar),
          findsNothing,
        );
        expect(find.text(l10n.videoMetadataFailedToSaveSnackbar), findsNothing);
        expect(find.text('welcome'), findsNothing);
        expect(find.text('editor'), findsNothing);
        expect(find.byKey(const Key('open-editor')), findsOneWidget);
      });
    });
  });

  group('autosaved session after the library', () {
    final sessionClip = DivineVideoClip(
      id: 'session-clip',
      video: EditorVideo.file('/path/to/session.mp4'),
      duration: const Duration(seconds: 2),
      recordedAt: DateTime(2026),
      targetAspectRatio: .square,
      originalAspectRatio: 1,
    );

    setUp(() {
      when(() => mockAuthService.authState).thenReturn(AuthState.authenticated);
    });

    Future<void> openThenCloseLibrary(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('open-library')));
      await tester.pumpAndSettle();
      expect(find.text('library'), findsOneWidget);

      GoRouter.of(tester.element(find.text('library'))).pop();
      await tester.pumpAndSettle();
    }

    void stubAutosaveDraft({bool series = false}) {
      when(() => mockDraftStorageService.getAutosaveDraft()).thenAnswer(
        (_) async =>
            DivineVideoDraft.create(
              id: 'draft_autosave',
              clips: [sessionClip],
              title: '',
              description: '',
              hashtags: const {},
              selectedApproach: 'video',
            ).copyWith(
              maxOutputDuration: series
                  ? VideoEditorConstants.seriesMaxDuration
                  : null,
            ),
      );
    }

    testWidgets('a Library round trip keeps a reply out of series recovery', (
      tester,
    ) async {
      stubAutosaveDraft(series: true);
      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byKey(const Key('open-library'))),
        listen: false,
      );
      final target = VideoReplyContext(
        rootEventId: 'b' * 64,
        rootEventKind: 34236,
        rootAuthorPubkey: testPubkeyFromSeed(3),
      );
      container.read(videoReplyContextProvider.notifier).set(target);
      await openThenCloseLibrary(tester);
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.videoRecorderAutosaveFoundTitle), findsNothing);
      expect(container.read(videoReplyContextProvider), target);
      expect(fakeEditor.restoreDraftCalls, isZero);
    });

    testWidgets('a restored single video leaves the remembered 60s mode', (
      tester,
    ) async {
      when(() => recorderBloc.state).thenReturn(
        const VideoRecorderBlocState(
          recorderMode: VideoRecorderMode.sixtySeconds,
        ),
      );
      stubAutosaveDraft();
      fakeEditor.clipsToRestore = [sessionClip];
      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();
      await openThenCloseLibrary(tester);
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.videoRecorderAutosaveContinueButton));
      await tester.pumpAndSettle();
      verify(
        () => recorderBloc.add(
          const VideoRecorderSessionModeRestored(VideoRecorderMode.capture),
        ),
      ).called(1);
      expect(fakeClipManager.state.clips, [sessionClip]);
    });

    testWidgets('offers the session back when a draft emptied the recorder', (
      tester,
    ) async {
      // Opening a draft resets the shared clip manager while the recorder
      // stays mounted, so its own start-up check never re-runs.
      stubAutosaveDraft();
      fakeEditor.clipsToRestore = [sessionClip];

      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(const Locale('en'));

      await openThenCloseLibrary(tester);

      expect(find.text(l10n.videoRecorderAutosaveFoundTitle), findsOneWidget);

      await tester.tap(find.text(l10n.videoRecorderAutosaveContinueButton));
      await tester.pumpAndSettle();

      expect(fakeEditor.restoreDraftCalls, equals(1));
      expect(fakeClipManager.state.clips, equals([sessionClip]));
      verify(
        () => recorderBloc.add(
          VideoRecorderAspectRatioSet(sessionClip.targetAspectRatio),
        ),
      ).called(1);
      // Unlike the cold-start prompt, coming back from the library leaves the
      // user on the recorder they navigated to.
      expect(find.text('editor'), findsNothing);
    });

    testWidgets('stays quiet when the library left the clips alone', (
      tester,
    ) async {
      stubAutosaveDraft();
      fakeClipManager.initialClips = [sessionClip];

      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(const Locale('en'));

      await openThenCloseLibrary(tester);

      expect(find.text(l10n.videoRecorderAutosaveFoundTitle), findsNothing);
      expect(fakeEditor.restoreDraftCalls, isZero);
    });
  });

  group('offerAutosavedSession', () {
    final offeredClip = DivineVideoClip(
      id: 'offered-clip',
      video: EditorVideo.file('/path/to/offered.mp4'),
      duration: const Duration(seconds: 2),
      recordedAt: DateTime(2026),
      targetAspectRatio: .vertical,
      originalAspectRatio: 9 / 16,
    );

    setUp(() {
      when(() => mockAuthService.authState).thenReturn(AuthState.authenticated);
      when(() => mockDraftStorageService.getAutosaveDraft()).thenAnswer(
        (_) async => DivineVideoDraft.create(
          id: VideoEditorConstants.autoSaveId,
          clips: [offeredClip],
          title: '',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
        ),
      );
      fakeEditor.clipsToRestore = [offeredClip];
    });

    Future<AppLocalizations> pushRecorderAndOffer(WidgetTester tester) async {
      await tester.pumpWidget(buildHarness(pushRecorder: true));
      await tester.pumpAndSettle();
      unawaited(
        GoRouter.of(tester.element(find.text('home'))).push<void>('/recorder'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('offer-autosave')));
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.videoRecorderAutosaveFoundTitle), findsOneWidget);
      return l10n;
    }

    testWidgets('does not bring a 60s recording back as a reply', (
      tester,
    ) async {
      when(() => mockDraftStorageService.getAutosaveDraft()).thenAnswer(
        (_) async => DivineVideoDraft.create(
          id: VideoEditorConstants.autoSaveId,
          clips: [offeredClip],
          title: '',
          description: '',
          hashtags: const {},
          selectedApproach: 'video',
          videoReplyContext: const VideoReplyContext(
            rootEventId: 'root',
            rootEventKind: 34236,
            rootAuthorPubkey: 'author',
          ),
        ).copyWith(maxOutputDuration: VideoEditorConstants.seriesMaxDuration),
      );
      await tester.pumpWidget(buildHarness(pushRecorder: true));
      await tester.pumpAndSettle();
      unawaited(
        GoRouter.of(tester.element(find.text('home'))).push<void>('/recorder'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('offer-autosave')));
      await tester.pumpAndSettle();

      verify(() => mockDraftStorageService.getAutosaveDraft()).called(1);
      expect(
        find.text(
          lookupAppLocalizations(
            const Locale('en'),
          ).videoRecorderAutosaveFoundTitle,
        ),
        findsNothing,
      );
    });

    testWidgets('holds remote record while the offer is open', (
      tester,
    ) async {
      await pushRecorderAndOffer(tester);

      verify(
        () => recorderBloc.add(const VideoRecorderRemoteRecordPaused()),
      ).called(1);
      verifyNever(
        () => recorderBloc.add(const VideoRecorderRemoteRecordResumed()),
      );

      // Tap the barrier above the sheet.
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();

      verify(
        () => recorderBloc.add(const VideoRecorderRemoteRecordResumed()),
      ).called(1);
    });

    testWidgets('keeps the recorder open when the offer is dismissed while '
        'Continue restores', (tester) async {
      final restore = fakeEditor.restoreGate = Completer<void>();
      final l10n = await pushRecorderAndOffer(tester);

      await tester.tap(find.text(l10n.videoRecorderAutosaveContinueButton));
      await tester.pump();
      // Tap the barrier above the sheet.
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text(l10n.videoRecorderAutosaveFoundTitle), findsNothing);

      restore.complete();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('offer-autosave')), findsOneWidget);
      expect(find.text('editor'), findsNothing);
      expect(fakeClipManager.state.clips, equals([offeredClip]));
    });

    testWidgets('holds remote record until a dismissed Continue has restored', (
      tester,
    ) async {
      final restore = fakeEditor.restoreGate = Completer<void>();
      final l10n = await pushRecorderAndOffer(tester);

      await tester.tap(find.text(l10n.videoRecorderAutosaveContinueButton));
      await tester.pump();
      // Tap the barrier above the sheet. The offer's own pause ends here,
      // but the restore is still writing the session's clips.
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      verify(
        () => recorderBloc.add(const VideoRecorderRemoteRecordPaused()),
      ).called(2);
      verify(
        () => recorderBloc.add(const VideoRecorderRemoteRecordResumed()),
      ).called(1);

      restore.complete();
      await tester.pumpAndSettle();

      verify(
        () => recorderBloc.add(const VideoRecorderRemoteRecordResumed()),
      ).called(1);
    });

    testWidgets('restores once when Continue is tapped twice', (tester) async {
      final restore = fakeEditor.restoreGate = Completer<void>();
      final l10n = await pushRecorderAndOffer(tester);

      await tester.tap(find.text(l10n.videoRecorderAutosaveContinueButton));
      await tester.pump();
      await tester.tap(find.text(l10n.videoRecorderAutosaveContinueButton));
      await tester.pump();
      restore.complete();
      await tester.pumpAndSettle();

      expect(fakeEditor.restoreDraftCalls, equals(1));
      expect(find.text('editor'), findsOneWidget);
    });

    testWidgets('keeps the recorder open when the offer is dismissed while '
        'Discard runs', (tester) async {
      final removal = fakeEditor.removeGate = Completer<void>();
      final l10n = await pushRecorderAndOffer(tester);

      await tester.tap(find.text(l10n.videoRecorderAutosaveDiscardButton));
      await tester.pump();
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();

      removal.complete();
      await tester.pumpAndSettle();

      expect(fakeEditor.removeAutosavedDraftCalls, equals(1));
      expect(find.byKey(const Key('offer-autosave')), findsOneWidget);
    });

    testWidgets('tells the recorder the library changed once Discard has '
        'removed the session', (tester) async {
      final removal = fakeEditor.removeGate = Completer<void>();
      final l10n = await pushRecorderAndOffer(tester);

      await tester.tap(find.text(l10n.videoRecorderAutosaveDiscardButton));
      await tester.pump();
      verifyNever(() => recorderBloc.add(const VideoRecorderLibraryChanged()));

      removal.complete();
      await tester.pumpAndSettle();

      verify(
        () => recorderBloc.add(const VideoRecorderLibraryChanged()),
      ).called(1);
    });

    testWidgets('tells the recorder the library changed when the offer was '
        'dismissed while Discard ran', (tester) async {
      final removal = fakeEditor.removeGate = Completer<void>();
      final l10n = await pushRecorderAndOffer(tester);

      await tester.tap(find.text(l10n.videoRecorderAutosaveDiscardButton));
      await tester.pump();
      // Tap the barrier above the sheet.
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text(l10n.videoRecorderAutosaveFoundTitle), findsNothing);

      removal.complete();
      await tester.pumpAndSettle();

      verify(
        () => recorderBloc.add(const VideoRecorderLibraryChanged()),
      ).called(1);
    });

    testWidgets('drops the library change once the recorder has closed', (
      tester,
    ) async {
      final removal = fakeEditor.removeGate = Completer<void>();
      final l10n = await pushRecorderAndOffer(tester);

      await tester.tap(find.text(l10n.videoRecorderAutosaveDiscardButton));
      await tester.pump();
      // Dismiss the offer; the recorder then closes before the discard ends.
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      when(() => recorderBloc.isClosed).thenReturn(true);

      removal.complete();
      await tester.pumpAndSettle();

      verifyNever(() => recorderBloc.add(const VideoRecorderLibraryChanged()));
    });
  });
}

class _FakeClipManagerNotifier extends ClipManagerNotifier {
  bool muteAllClipsCalled = false;
  int commitPendingDeletionCalls = 0;
  Completer<void>? commitGate;
  ClipPendingDeletion? initialPendingDeletion;
  List<DivineVideoClip> initialClips = const [];

  @override
  ClipManagerState build() => ClipManagerState(
    clips: initialClips,
    pendingDeletion: initialPendingDeletion,
  );

  void setClips(List<DivineVideoClip> clips) {
    state = state.copyWith(clips: clips);
  }

  @override
  void muteAllClips() {
    muteAllClipsCalled = true;
  }

  @override
  Future<void> commitPendingDeletion() async {
    commitPendingDeletionCalls++;
    await commitGate?.future;
    state = state.copyWith(clearPendingDeletion: true);
  }
}

class _RecorderHarness extends ConsumerWidget {
  const _RecorderHarness();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Column(
        children: [
          ElevatedButton(
            key: const Key('open-editor'),
            onPressed: () =>
                unawaited(openVideoEditorFromRecorder(context, ref)),
            child: const Text('open editor'),
          ),
          ElevatedButton(
            key: const Key('open-library'),
            onPressed: () => unawaited(openRecorderLibrary(context, ref)),
            child: const Text('open library'),
          ),
          ElevatedButton(
            key: const Key('show-delete-snackbar'),
            onPressed: () => showClipDeleteSnackbar(context, ref),
            child: const Text('show delete snackbar'),
          ),
          ElevatedButton(
            key: const Key('close-recorder'),
            onPressed: () => closeVideoRecorder(context, ref),
            child: const Text('close recorder'),
          ),
          ElevatedButton(
            key: const Key('offer-autosave'),
            onPressed: () => unawaited(
              offerAutosavedSession(context, ref, openEditorOnRestore: true),
            ),
            child: const Text('offer autosave'),
          ),
        ],
      ),
    );
  }
}

class _StubScreen extends StatelessWidget {
  const _StubScreen({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text(label)));
  }
}
