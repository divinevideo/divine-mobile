// ABOUTME: Opens the camera from the DM composer to record clips to send,
// ABOUTME: behind a provider so the composer's camera path can be tested.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/router/creation_session_guard.dart';
import 'package:openvine/screens/video_editor/video_editor_screen.dart';
import 'package:openvine/screens/video_recorder_screen.dart';
import 'package:unified_logger/unified_logger.dart' show Log, LogCategory;

/// Records clips to send in a DM. Resolves to the recorded clips, or null
/// when nothing was recorded or the camera was closed.
typedef DmClipRecorder = Future<List<DivineVideoClip>?> Function(
  BuildContext context,
  WidgetRef ref,
);

/// The composer's camera.
///
/// A provider for the same reason as `dmClipPickerProvider`: widget tests
/// hand back clips with a fake instead of driving the camera.
final dmClipRecorderProvider = Provider<DmClipRecorder>(
  (_) => recordDmClips,
);

/// Opens the camera, and resolves to the takes once the person continues.
///
/// The camera records into the shared creation session, so an unfinished
/// project there is first kept as a draft, as a library reaction does, and
/// the session is cleared: the takes then have the whole recording budget,
/// and nothing of the project goes out with them. The takes keep their
/// Library rows and leave the session before they are returned. Closing the
/// camera discards them, as closing it anywhere else does.
Future<List<DivineVideoClip>?> recordDmClips(
  BuildContext context,
  WidgetRef ref,
) async {
  final router = GoRouter.maybeOf(context);
  // One creation session at a time: a camera or editor further down the
  // stack still owns it.
  if (router != null &&
      hasCreationSessionInRouteStack(
        router.routerDelegate.currentConfiguration,
      )) {
    return null;
  }

  final editor = ref.read(videoEditorProvider.notifier);
  final publish = ref.read(videoPublishProvider.notifier);
  final manager = ref.read(clipManagerProvider.notifier);
  final library = ref.read(clipLibraryServiceProvider);
  final authService = ref.read(authServiceProvider);
  final owner = authService.currentPublicKeyHex;
  bool isCurrentAccount() => authService.currentPublicKeyHex == owner;

  final startGeneration = manager.sessionGeneration;
  bool ownsStartSession() =>
      manager.isSessionCurrent(startGeneration) && isCurrentAccount();

  final String? keptDraftId;
  try {
    keptDraftId = await editor.keepAutosaveAsDraft(
      isCurrent: ownsStartSession,
      retainUneditedClips: (clips) async {
        for (final clip in clips) {
          if (!ownsStartSession()) {
            throw StateError('The creation session changed');
          }
          if (!clip.isPlaceholder && !clip.isFreezeFrame) {
            await library.retainClip(clip);
          }
        }
      },
    );
  } catch (error, stackTrace) {
    Log.warning(
      'Could not keep the active draft before recording for a DM',
      name: 'DmClipRecorder',
      category: LogCategory.video,
      error: error,
      stackTrace: stackTrace,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        DivineSnackbarContainer.snackBar(
          context.l10n.videoMetadataFailedToSaveSnackbar,
          error: true,
        ),
      );
    }
    return null;
  }
  if (!context.mounted || !ownsStartSession()) {
    if (keptDraftId != null) await editor.discardKeptDraft(keptDraftId);
    return null;
  }

  await publish.clearAll();
  // Clearing the session advances its generation once.
  final generation = startGeneration + 1;
  bool ownsRecording() =>
      isCurrentAccount() && manager.isSessionCurrent(generation);
  if (!context.mounted || !ownsRecording() || manager.clips.isNotEmpty) {
    return null;
  }

  final recorded = await Navigator.of(context).push<bool>(
    editorRecorderRoute(
      const VideoRecorderRoute(
        fromEditor: true,
        entryPoint: CreationEntryPoint.directMessage,
      ),
    ),
  );
  if (!ownsRecording()) return null;
  if (recorded != true) {
    await publish.clearAll();
    return null;
  }

  final takeIds = {for (final clip in manager.clips) clip.id};
  if (takeIds.isEmpty) return null;
  final takes = await manager.extractClips(
    takeIds,
    retain: (takes) async {
      for (final take in takes) {
        await library.retainClip(take);
      }
    },
  );
  // The takes live on in the Library; the empty session goes, so the next
  // camera starts clean instead of reopening this one.
  if (ownsRecording()) await publish.clearAll();
  return takes.isEmpty ? null : takes;
}
