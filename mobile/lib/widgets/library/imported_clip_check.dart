// ABOUTME: Checks picked library clips for the camera proof before they are
// ABOUTME: used, and explains why a clip without one cannot be.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/imported_clip_check/imported_clip_check_cubit.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/providers/video_clip_import_provider.dart';

/// Provides an [ImportedClipCheckCubit] to a screen that lets clips be picked.
class ImportedClipCheckProvider extends BlocProvider<ImportedClipCheckCubit> {
  /// Creates an [ImportedClipCheckProvider] above [child].
  const ImportedClipCheckProvider({super.key, super.child})
    : super(create: _createCubit);

  static ImportedClipCheckCubit _createCubit(BuildContext context) {
    // Read at each check, so an account switch in between is followed.
    final container = ProviderScope.containerOf(context, listen: false);
    return ImportedClipCheckCubit(
      importService: () => container.read(videoClipImportServiceProvider),
    );
  }
}

/// The clips to use for the picked [clips], or null when they must not be.
///
/// Clips imported before the camera proof was asked for are checked first,
/// with the [ImportedClipCheckCubit] above [context]; every other pick is
/// returned at once. When one has no proof, a sheet says so; when one could
/// not be checked, a snackbar does. Either way [onRefused] is told which have
/// no proof, an empty list when none was found without: the clips that passed
/// were saved as checked, so a list shown to the user is out of date.
Future<List<DivineVideoClip>?> usableLibraryClips(
  BuildContext context,
  List<DivineVideoClip> clips, {
  void Function(List<DivineVideoClip> withoutProof)? onRefused,
}) async {
  if (!clips.any(ImportedClipCheckCubit.needsCheck)) return clips;

  final outcome = await context.read<ImportedClipCheckCubit>().check(clips);
  if (outcome == null || !context.mounted) return null;
  if (outcome.isAllowed) return outcome.clips;

  onRefused?.call(outcome.withoutProof);
  if (outcome.withoutProof.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(
        context.l10n.dmClipCheckUnavailable,
        error: true,
      ),
    );
    return null;
  }

  await VineBottomSheet.show<void>(
    context: context,
    scrollable: false,
    showHeaderDivider: false,
    body: Builder(
      builder: (sheetContext) => VineBottomSheetPrompt(
        sticker: DivineStickerName.alert,
        title: sheetContext.l10n.remixNoCameraProofTitle,
        subtitle: clips.length == 1
            ? sheetContext.l10n.libraryClipNoCameraProof
            : sheetContext.l10n.libraryClipsNoCameraProof,
        primaryButtonText: sheetContext.l10n.profileSetupGotItButton,
        onPrimaryPressed: () => sheetContext.popModalIfMounted(),
      ),
    ),
  );
  return null;
}
