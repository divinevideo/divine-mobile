// ABOUTME: Reopens an editable library draft while preserving any autosave.
// ABOUTME: Home reminders and the library use the same editor entry point.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/video_editor/video_editor_screen.dart';

Future<void> openLibraryDraft(
  BuildContext context,
  WidgetRef ref,
  String draftId,
) async {
  final publisher = ref.read(videoPublishProvider.notifier);
  await publisher.clearAll(keepAutosavedDraft: true);
  if (!context.mounted) return;
  await VideoEditorDraftRouteData(
    draftId: draftId,
    from: VideoEditorScreen.libraryOrigin,
  ).push<void>(context);
  await publisher.clearAll(keepAutosavedDraft: true);
}
