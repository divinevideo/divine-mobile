// ABOUTME: Bottom sheet that picks a saved library clip to play behind a
// ABOUTME: green-screened subject.

import 'dart:io';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/clips_library/clips_library_bloc.dart';
import 'package:openvine/blocs/imported_clip_check/imported_clip_check_cubit.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/library/imported_clip_check.dart';
import 'package:unified_logger/unified_logger.dart';

/// Opens the library picker, resolving with the chosen clip's file path or
/// `null` when dismissed.
///
/// Backgrounds come from the clip library rather than the phone's gallery: a
/// library clip is already a local, editor-normalised file, so it can be fed
/// straight into the composition render.
Future<String?> showChromaKeyClipPicker(BuildContext context) {
  return VineBottomSheet.show<String>(
    context: context,
    contentTitle: context.l10n.videoEditorChromaKeyPickClipTitle,
    isScrollControlled: true,
    // The sheet's own messenger: the message that a clip could not be checked
    // would otherwise land underneath the sheet.
    contentWrapper: (_, sheet) => ScaffoldMessenger(
      child: Scaffold(
        backgroundColor: VineTheme.transparent,
        resizeToAvoidBottomInset: false,
        body: sheet,
      ),
    ),
    body: const _ClipPickerBody(),
  );
}

class _ClipPickerBody extends ConsumerWidget {
  const _ClipPickerBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clipLibraryService = ref.watch(clipLibraryServiceProvider);

    return ImportedClipCheckProvider(
      child: BlocProvider<ClipsLibraryBloc>(
        // The library service is rebuilt on account switches; re-key so the
        // bloc never keeps serving the previous identity's clips.
        key: ValueKey(clipLibraryService),
        create: (_) => ClipsLibraryBloc(
          clipLibraryService: clipLibraryService,
          sharedPreferences: ref.read(sharedPreferencesProvider),
          clipTypeFilter: LibraryClipTypeFilter.video,
        )..add(const ClipsLibraryLoadRequested()),
        child: const _ClipPickerGrid(),
      ),
    );
  }
}

class _ClipPickerGrid extends ConsumerWidget {
  const _ClipPickerGrid();

  Future<void> _pick(BuildContext context, DivineVideoClip clip) async {
    final usable = await usableLibraryClips(context, [clip]);
    if (usable == null || !context.mounted) return;
    context.popModalIfMounted(usable.single.video?.file?.path);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A chroma-key take recorded just before this opened can still be baking;
    // when its keyed file lands, show that instead of the raw take.
    ref.listen(
      clipManagerProvider.select((s) => s.libraryRevision),
      (_, _) => context.read<ClipsLibraryBloc>().add(
        const ClipsLibraryClipsChanged(),
      ),
    );

    final (status, clips) = context.select(
      (ClipsLibraryBloc b) => (b.state.status, b.state.sortedClips),
    );

    final isChecking = context.select(
      (ImportedClipCheckCubit cubit) =>
          cubit.state == ImportedClipCheckStatus.checking,
    );

    if (isChecking || (status == ClipsLibraryStatus.loading && clips.isEmpty)) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: BrandedLoadingIndicator()),
      );
    }

    if (clips.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          context.l10n.videoEditorChromaKeyNoLibraryClips,
          textAlign: TextAlign.center,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.onSurfaceVariant,
          ),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      shrinkWrap: true,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 3 / 4,
      ),
      itemCount: clips.length,
      itemBuilder: (_, index) => _ClipTile(
        clip: clips[index],
        onPicked: () => runDetached(
          _pick(context, clips[index]),
          'pick a chroma key backdrop clip',
          logName: 'ChromaKeyClipPicker',
          category: LogCategory.ui,
        ),
      ),
    );
  }
}

class _ClipTile extends StatelessWidget {
  const _ClipTile({required this.clip, required this.onPicked});

  final DivineVideoClip clip;
  final VoidCallback onPicked;

  @override
  Widget build(BuildContext context) {
    final thumbnailPath = clip.thumbnailPath;
    final videoPath = clip.video?.file?.path;
    final canUseBackdrop =
        videoPath != null &&
        videoPath.isNotEmpty &&
        File(videoPath).existsSync();

    return Semantics(
      button: true,
      label:
          clip.libraryTitle ?? context.l10n.videoEditorChromaKeyPickClipTitle,
      child: InkWell(
        // A clip whose file went missing can't be a backdrop; leave it
        // untappable rather than failing after the sheet closes.
        onTap: canUseBackdrop ? onPicked : null,
        borderRadius: BorderRadius.circular(12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ColoredBox(
            color: context.vineColors.surfaceContainer,
            child: thumbnailPath == null
                ? const SizedBox.expand()
                : Image.file(
                    File(thumbnailPath),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    errorBuilder: (_, _, _) => const SizedBox.expand(),
                  ),
          ),
        ),
      ),
    );
  }
}
