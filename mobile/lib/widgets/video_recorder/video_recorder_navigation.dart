// ABOUTME: View-layer navigation helpers for the video recorder. Navigation is
// ABOUTME: a UI concern, so it lives here rather than on VideoRecorderBloc; the
// ABOUTME: bloc only exposes VideoRecorderCameraPausedForNavigation so the
// ABOUTME: camera can be released cleanly during a push transition.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/clips_library/clips_library_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/collab_room/call/collab_room_call_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/recorder_start_frame_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/providers/video_reply_context_provider.dart';
import 'package:openvine/router/routes/auth_routes.dart';
import 'package:openvine/router/routes/library_routes.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/feed/video_feed_page.dart';
import 'package:openvine/utils/await_push_transition.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_clip_origin.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_opening.dart';
import 'package:openvine/widgets/video_recorder/remote_record_pause.dart';
import 'package:unified_logger/unified_logger.dart';

/// Closes the video recorder.
///
/// Pops if there is a route to pop to, otherwise navigates home (the recorder
/// was reached via `go`, so there is nothing on the stack).
void closeVideoRecorder(BuildContext context, WidgetRef ref) {
  if (context.canPop()) {
    // The recorder's `PopScope` discards the session on the way out; a `go`
    // never reaches it, so that branch has to do it here.
    context.pop();
    return;
  }
  discardRecorderSession(ref);
  context.go(VideoFeedPage.pathForIndex(0));
}

/// Ends the recording session the user is walking away from.
///
/// Every recorded clip is already saved to the persistent clip library, so
/// this only drops the session — which is what keeps the camera from
/// reopening on the previous session's settings. The aspect ratio is derived
/// from the clips in the session and its toggle is disabled while any exist
/// (mixing ratios in one video isn't supported), so a surviving 1:1 clip
/// pinned the next camera open to 1:1 until the selection was cleared in the
/// library.
///
/// An autosaved session's recovery point *is* the autosave draft, so
/// discarding the session takes that draft with it. A named draft holds its
/// own file and the autosave draft then belongs to some other session — leave
/// it alone.
///
/// Deleting it here loses nothing the user could miss: at the camera the
/// autosave draft only ever holds the selected clips, and those are already in
/// the persistent clip library. Editor state cannot be in it, because the
/// editor refuses to close on an autosaved session without a decision (its
/// close button prompts for one) — save turns it into a named draft, discard
/// ends the session, and an unedited close has nothing to keep. Keeping the
/// draft would instead have the next camera open offer a "continue?" prompt
/// whose only payload is the clip selection that pinned the aspect ratio in
/// the first place. An OS kill still leaves the draft intact, which is the
/// case recovery is for.
///
/// [keepAutosavedDraft] keeps it regardless, for a session that never wrote
/// to it.
void discardRecorderSession(
  WidgetRef ref, {
  bool keepAutosavedDraft = false,
}) {
  final isAutosavedDraft = ref.read(videoEditorProvider).isAutosavedDraft;
  runDetached(
    ref
        .read(videoPublishProvider.notifier)
        .clearAll(keepAutosavedDraft: keepAutosavedDraft || !isAutosavedDraft),
    'discard recorder session',
    logName: 'VideoRecorderNavigation',
    category: LogCategory.video,
  );
}

/// Navigates to the video editor (or the metadata screen, depending on mode),
/// releasing the camera during the transition and re-initializing it on return.
///
/// The camera is disposed only after the push animation is past the visible
/// frame (disposing immediately would flash the camera-init screen behind the
/// transition), and re-initialized once the pushed route pops.
///
/// A call made while an earlier one is still on its way to the editor, or
/// while the route it pushed is still open, does nothing.
Future<void> openVideoEditorFromRecorder(
  BuildContext context,
  WidgetRef ref,
) async {
  final bloc = context.read<VideoRecorderBloc>();
  // Everything below awaits (auth, the pending clip deletion, analytics)
  // before it pushes, so a second tap on "next" in that window would push a
  // second editor over the first, both seeded from the same clips. The bloc
  // handles the event within this tap's microtasks, before the next tap is
  // delivered.
  if (bloc.isClosed || bloc.state.editorNavigationInProgress) return;
  // Made at the tap, so the editor's `editor_ready` trace also covers the
  // awaits below.
  final opening = RecorderEditorOpening(
    firstClip: bloc.state.recorderMode.hasVideoEditor
        ? ref.read(clipManagerProvider).firstClipOrNull
        : null,
    startFrame: ref.read(recorderStartFrameProvider),
  );
  bloc.add(const VideoRecorderEditorNavigationStarted());
  try {
    await _openVideoEditorFromRecorder(context, ref, bloc, opening);
  } finally {
    bloc.addIfOpen(const VideoRecorderEditorNavigationEnded());
  }
}

Future<void> _openVideoEditorFromRecorder(
  BuildContext context,
  WidgetRef ref,
  VideoRecorderBloc bloc,
  RecorderEditorOpening opening,
) async {
  if (!await _ensureAuthenticatedForRecorderExit(context, ref)) return;
  if (!context.mounted) return;

  final recorderMode = bloc.state.recorderMode;
  final clipManager = ref.read(clipManagerProvider.notifier);

  // Both next steps snapshot the clip list right here (classic renders it
  // below, the editor seeds its session from it on init), so a clip-delete
  // Undo honored after this point would silently diverge from that snapshot.
  // Finalize the pending deletion and drop its snackbar instead.
  if (ref.read(clipManagerProvider).pendingDeletion != null) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    await ref.read(clipManagerProvider.notifier).commitPendingDeletion();
    if (!context.mounted) return;
  }

  await ref
      .read(creationAnalyticsTrackerProvider)
      .recordingCompleted(
        mode: recorderMode,
        clipCount: clipManager.clips.length,
        duration: clipManager.totalDuration,
        hasSound: ref.read(videoEditorProvider).selectedSound != null,
        // A take's mask is baked in the background, which moves it from
        // captureChromaKey to chromaKey.
        hasColorMask: clipManager.clips.any(
          (clip) => clip.captureChromaKey != null || clip.chromaKey != null,
        ),
      );
  if (!context.mounted) return;

  // Takes recorded against a sound are synced to it, so silence the clips
  // before the editor: only the chosen audio should be heard, with the clips
  // muted and the sound carried in as its own track (seeded on editor init).
  // Only a recorder-backed sound opts into this handoff. A restored draft's
  // selected sound alone must not overwrite the clips' saved volumes.
  final editorState = ref.read(videoEditorProvider);
  if (recorderMode.supportsSound &&
      editorState.selectedSound != null &&
      editorState.muteClipsForSelectedSound) {
    ref.read(clipManagerProvider.notifier).muteAllClips();
  }

  // Classic renders while the metadata screen is up: that screen shows the
  // render's progress and owns its retry, so do not hold the recorder here.
  if (!recorderMode.hasVideoEditor) {
    runDetached(
      ref.read(videoEditorProvider.notifier).startRenderVideo(),
      'start classic-mode render',
      logName: 'VideoRecorderNavigation',
      category: LogCategory.video,
    );
  }

  // Lock recording before the push so a volume / Bluetooth trigger that races
  // the navigation can't start (or leave) a recording on the camera we are
  // about to release. The camera is still live here, so the lock can reset any
  // in-flight recording cleanly — without racing the deferred dispose below.
  if (bloc.isClosed) return;
  bloc.add(const VideoRecorderRecordingLockedForNavigation());

  if (opening.firstClip != null) {
    opening.origin = RecorderClipOrigin.find(context);
  }
  final navigation = recorderMode.hasVideoEditor
      ? VideoEditorRouteData($extra: opening).push<void>(context)
      : const VideoMetadataRouteData().push<void>(context);

  // A route popped during its entrance animation never covers the recorder, so
  // the transition wait alone would never resolve: the camera would never come
  // back and the editor navigation would never end. Stop waiting once the route
  // has returned; the release and re-init below then run as for any return.
  await Future.any<void>([awaitPushTransition(context), navigation]);
  if (bloc.isClosed) return;
  await _pauseCameraForNavigation(bloc);
  if (recorderMode.hasVideoEditor) {
    await ref.read(audioSessionServiceProvider).configureForMixedPlayback();
  } else {
    await ref.read(audioSessionServiceProvider).resetAudioSession();
  }

  await navigation;
  if (!context.mounted || bloc.isClosed) return;
  // A room part's editor brought the room's call back, which holds the
  // microphone the camera is about to open.
  await stepAsideCollabRoomPartCall(ref);
  if (!context.mounted || bloc.isClosed) return;
  bloc.add(const VideoRecorderInitializeRequested());
}

/// Navigates to the library's drafts and clips tabs, releasing the camera
/// during the transition and re-initializing it on return.
Future<void> openRecorderLibrary(BuildContext context, WidgetRef ref) async {
  if (!await _ensureAuthenticatedForRecorderExit(context, ref)) return;
  if (!context.mounted) return;

  final bloc = context.read<VideoRecorderBloc>();

  // Remember the entry restrictions even if the Library resets the editor.
  final includeSeries =
      ref.read(videoReplyContextProvider) == null &&
      ref.read(videoEditorProvider.notifier).challengeContext == null;

  // Scope the library to the current mode's clip type. A recording session is
  // one mode from the moment it starts, and a clip of the other kind pulled in
  // here would leave the session neither stills nor video. Mixing the two is
  // the editor's job: its own picker offers both, and converts each pick to
  // the composition's shape on the way in.
  final clipTypeFilter = bloc.state.recorderMode.capturesStills
      ? LibraryClipTypeFilter.stopMotion
      : LibraryClipTypeFilter.video;

  // Lock recording before the push so a volume / Bluetooth trigger that races
  // the navigation can't start (or leave) a recording on the camera we are
  // about to release. The camera is still live here, so the lock can reset any
  // in-flight recording cleanly — without racing the deferred dispose below.
  if (bloc.isClosed) return;
  bloc.add(const VideoRecorderRecordingLockedForNavigation());

  final navigation = LibraryClipsOnlyRouteData(
    type: clipTypeFilter.queryValue,
  ).push<void>(context);

  // A library closed during its entrance animation never covers the recorder;
  // see [_openVideoEditorFromRecorder].
  await Future.any<void>([awaitPushTransition(context), navigation]);
  if (bloc.isClosed) return;
  await _pauseCameraForNavigation(bloc);
  await ref.read(audioSessionServiceProvider).resetAudioSession();

  await navigation;
  if (!context.mounted || bloc.isClosed) return;
  bloc.add(const VideoRecorderInitializeRequested());

  // Opening a draft from the library's Drafts tab resets the clip manager the
  // recorder shares with the editor. The session survives as its autosave, so
  // offer it back here — the recorder stays mounted throughout, so its own
  // check never re-runs and the session would otherwise only resurface on the
  // next app start.
  await offerAutosavedSession(
    context,
    ref,
    openEditorOnRestore: false,
    includeSeries: includeSeries,
  );
}

/// Offers the autosaved session back when the recorder is holding no clips.
///
/// The autosave draft is the app's recovery point for unfinished work: the
/// editor refuses to close on one without a decision, and opening the camera
/// on a fresh start asks the same question. Any other point where the clip
/// manager empties under a mounted recorder has to ask too, or the session
/// silently waits for the next launch.
///
/// [openEditorOnRestore] continues into the editor once the clips are back,
/// which is what opening the camera wants. A caller the user reached by
/// navigating back to the recorder leaves them there instead.
Future<void> offerAutosavedSession(
  BuildContext context,
  WidgetRef ref, {
  required bool openEditorOnRestore,
  bool includeSeries = true,
}) async {
  final draft = await findOfferableAutosavedDraft(ref);
  // A 60s recording that is a reply cannot be posted, so it is not offered.
  if (draft == null ||
      !context.mounted ||
      (draft.postsAsSeries &&
          (!includeSeries ||
              draft.videoReplyContext != null ||
              ref.read(videoReplyContextProvider) != null))) {
    return;
  }

  Log.info(
    '📹 Found valid autosaved draft',
    name: 'VideoRecorderNavigation',
    category: LogCategory.video,
  );

  // A button's work can outlast the sheet: the user can dismiss it while a
  // restore or discard runs, and a pop after that would close the recorder.
  var offerOpen = true;
  var actionStarted = false;
  final recorder = context.read<VideoRecorderBloc>();
  void closeOffer() {
    if (offerOpen && context.mounted) context.pop();
  }

  void runOnce(Future<void> Function() action, String description) {
    if (actionStarted) return;
    actionStarted = true;
    runDetached(
      showWithRemoteRecordPaused(recorder, action),
      description,
      logName: 'VideoRecorderNavigation',
      category: LogCategory.video,
    );
  }

  // The offer opens over the live preview, often while the camera is still
  // starting, so a volume key press would otherwise start a take behind it.
  await showWithRemoteRecordPaused(
    recorder,
    () => VineBottomSheetPrompt.show<void>(
      context: context,
      sticker: .videoClapBoard,
      title: context.l10n.videoRecorderAutosaveFoundTitle,
      subtitle: context.l10n.videoRecorderAutosaveFoundSubtitle,
      primaryButtonText: context.l10n.videoRecorderAutosaveContinueButton,
      onPrimaryPressed: () => runOnce(() async {
        final restoreSuccessful = await ref
            .read(videoEditorProvider.notifier)
            .restoreDraft();

        if (!context.mounted) return;
        // Dismissing the offer while it restored leaves the user on the
        // recorder with the restored clips, rather than carrying them into
        // the editor.
        final continueToEditor = openEditorOnRestore && offerOpen;
        closeOffer();

        if (!restoreSuccessful) {
          ScaffoldMessenger.of(context).showSnackBar(
            DivineSnackbarContainer.snackBar(
              context.l10n.videoRecorderAutosaveRestoreFailure,
              error: true,
            ),
          );
          return;
        }

        // Match the restored clips' aspect ratio so the user can't mix ratios
        // on subsequent recordings. The legacy restoreDraft set this on the
        // recorder directly; with the bloc the View owns the cross-feature
        // dispatch.
        final clipState = ref.read(clipManagerProvider);
        final clips = clipState.clips;
        if (clips.isNotEmpty) {
          context.read<VideoRecorderBloc>().add(
            VideoRecorderAspectRatioSet(clips.first.targetAspectRatio),
          );
        }
        // A saved camera preference must not change how the recovered
        // draft posts when the camera reinitializes after the editor.
        if (clipState.postsAsSeries ||
            recorder.state.recorderMode == VideoRecorderMode.sixtySeconds) {
          recorder.add(
            VideoRecorderSessionModeRestored(
              clipState.postsAsSeries
                  ? VideoRecorderMode.sixtySeconds
                  : VideoRecorderMode.capture,
            ),
          );
        }

        if (!continueToEditor) return;
        await openVideoEditorFromRecorder(context, ref);
      }, 'restore autosaved recorder draft'),
      secondaryButtonText: context.l10n.videoRecorderAutosaveDiscardButton,
      onSecondaryPressed: () => runOnce(() async {
        await ref.read(videoEditorProvider.notifier).removeAutosavedDraft();
        // The library lists the autosaved session's clips, and the discard
        // deleted the ones only it held, files included. The library button
        // loaded its preview before the offer opened, possibly from one of
        // them.
        recorder.addIfOpen(const VideoRecorderLibraryChanged());
        closeOffer();
      }, 'discard autosaved recorder draft'),
    ),
  );
  offerOpen = false;
}

/// The autosaved draft [offerAutosavedSession] would offer back, or `null`
/// when there is nothing to offer: the session is not the autosave one, the
/// recorder already holds clips, or no valid draft is stored.
///
/// Split out so the recorder can tell before initializing whether the open
/// will stop at the offer sheet (see `VideoRecorderView.autoRecord`).
Future<DivineVideoDraft?> findOfferableAutosavedDraft(WidgetRef ref) async {
  if (!ref.read(videoEditorProvider).isAutosavedDraft) return null;
  if (ref.read(clipManagerProvider).hasClips) return null;

  final draft = await ref.read(draftStorageServiceProvider).getAutosaveDraft();
  if (draft == null) {
    Log.debug(
      '📹 No valid autosaved draft found',
      name: 'VideoRecorderNavigation',
      category: LogCategory.video,
    );
  }
  return draft;
}

Future<void> _pauseCameraForNavigation(VideoRecorderBloc bloc) {
  // A closed bloc drops the event, so the completion would never resolve and
  // the awaiting caller would hang. Skip the handoff instead.
  if (bloc.isClosed) return Future<void>.value();
  final completion = Completer<void>();
  bloc.add(VideoRecorderCameraPausedForNavigation(completion: completion));
  return completion.future;
}

Future<bool> _ensureAuthenticatedForRecorderExit(
  BuildContext context,
  WidgetRef ref,
) async {
  final authGate = ref.read(recorderExitAuthGateProvider);
  final showedRestoreSnackbar = authGate.isRestoring;
  if (showedRestoreSnackbar && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.authSigningYouIn),
        duration: authGate.restoreTimeout,
      ),
    );
  }

  final authenticated = await authGate.waitForAuthenticatedOrTerminal();
  if (showedRestoreSnackbar) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
    }
  }

  if (authenticated) return true;

  final outcome = await ref
      .read(videoEditorProvider.notifier)
      .saveAsDraft(enforceCreateNewDraft: true);

  // Another save or a post was running; don't double-report or navigate.
  if (outcome == DraftSaveOutcome.alreadyInProgress) return false;
  if (!context.mounted) return false;

  final saved = outcome == DraftSaveOutcome.saved;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        saved
            ? context.l10n.uploadFailureSheetSavedToDraftsSnackbar
            : context.l10n.videoMetadataFailedToSaveSnackbar,
      ),
    ),
  );

  if (saved) {
    const WelcomeRouteData().go(context);
  }
  return false;
}
