// ABOUTME: Settings screen that backs up every clip and draft to one encrypted
// ABOUTME: file and restores such a file, content credentials included.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/library_backup/library_backup_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/library_backup_contents.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/library_backup_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/utils/byte_size_format.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:unified_logger/unified_logger.dart';

/// Backs up the clip library and drafts to one file, and restores one (#11841).
class LibraryBackupPage extends ConsumerWidget {
  /// Creates the page.
  const LibraryBackupPage({super.key});

  /// Named route.
  static const String routeName = 'library-backup';

  /// Route path.
  static const String path = RoutePaths.libraryBackup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(libraryBackupServiceProvider);
    final appVersion = ref.watch(appVersionProvider);
    final keepScreenAwake = ref.watch(libraryBackupScreenAwakeProvider);
    return switch (service) {
      // A new service means another account: the old cubit closes, which
      // cancels whatever it was writing with the old account's key.
      AsyncData(:final value?) => BlocProvider(
        key: ValueKey((value, appVersion, keepScreenAwake)),
        create: (_) => LibraryBackupCubit(
          service: value,
          appVersion: appVersion,
          keepScreenAwake: keepScreenAwake,
        ),
        child: const LibraryBackupView(),
      ),
      AsyncLoading() => _BackupScaffold(
        body: Center(
          child: DivineCircularProgressIndicator(
            semanticsLabel: context.l10n.commonLoading,
          ),
        ),
      ),
      _ => const _BackupScaffold(body: _Unavailable()),
    };
  }
}

/// The backup screen UI. Split from [LibraryBackupPage] so it can be tested
/// with a stubbed [LibraryBackupCubit].
class LibraryBackupView extends StatelessWidget {
  /// Creates the view.
  @visibleForTesting
  const LibraryBackupView({super.key});

  @override
  Widget build(BuildContext context) {
    final busy = context.select((LibraryBackupCubit c) => c.state.isBusy);
    final reviewing = context.select(
      (LibraryBackupCubit c) => c.state.status == LibraryBackupStatus.reviewing,
    );
    return _BackupScaffold(
      // Leaving would cancel the backup, so while it runs the screen is left
      // only through Cancel.
      canLeave: !busy,
      body: BlocListener<LibraryBackupCubit, LibraryBackupState>(
        listenWhen: (prev, curr) => prev.status != curr.status,
        listener: _announce,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: reviewing
                ? const _Review()
                : ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      16,
                      16,
                      32 + MediaQuery.viewPaddingOf(context).bottom,
                    ),
                    children: const [_Intro(), SizedBox(height: 24), _Body()],
                  ),
          ),
        ),
      ),
    );
  }

  void _announce(BuildContext context, LibraryBackupState state) {
    final l10n = context.l10n;
    final message = switch (state.status) {
      LibraryBackupStatus.reviewing => l10n.libraryBackupLeftOutTitle,
      LibraryBackupStatus.saved => l10n.libraryBackupSavedTitle,
      LibraryBackupStatus.restored => l10n.libraryBackupRestoredTitle,
      LibraryBackupStatus.failed => _failureMessage(l10n, state.failure),
      _ => null,
    };
    if (message == null) return;
    runDetached(
      SemanticsService.sendAnnouncement(
        View.of(context),
        message,
        Directionality.of(context),
      ),
      'announce library backup status',
      logName: 'LibraryBackupPage',
      category: LogCategory.ui,
    );
  }
}

String _failureMessage(AppLocalizations l10n, LibraryBackupFailure? failure) =>
    switch (failure) {
      LibraryBackupFailure.nothingToBackUp => l10n.libraryBackupNothingToBackUp,
      LibraryBackupFailure.signer => l10n.libraryBackupSignerFailed,
      LibraryBackupFailure.wrongAccount => l10n.libraryBackupWrongAccount,
      LibraryBackupFailure.notABackup => l10n.libraryBackupNotABackup,
      LibraryBackupFailure.newerVersion => l10n.libraryBackupNewerVersion,
      LibraryBackupFailure.damaged => l10n.libraryBackupDamaged,
      LibraryBackupFailure.unchecked => l10n.libraryBackupCheckUnavailable,
      LibraryBackupFailure.storage => l10n.libraryBackupStorageFailed,
      LibraryBackupFailure.unknown || null => l10n.commonSomethingWentWrong,
    };

class _BackupScaffold extends StatelessWidget {
  const _BackupScaffold({required this.body, this.canLeave = true});

  final Widget body;
  final bool canLeave;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: canLeave,
      child: Scaffold(
        appBar: DiVineAppBar(
          title: context.l10n.libraryBackupTitle,
          showBackButton: canLeave,
          onBackPressed: () =>
              context.safePop(fallback: RoutePaths.storageManagement),
        ),
        backgroundColor: context.vineColors.background,
        body: body,
      ),
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        context.l10n.libraryBackupUnavailable,
        style: VineTheme.bodyMediumFont(color: context.vineColors.mutedText),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          l10n.libraryBackupIntro,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.primaryText,
          ),
        ),
        Text(
          l10n.libraryBackupEncryptionNote,
          style: VineTheme.bodySmallFont(color: context.vineColors.mutedText),
        ),
      ],
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final status = context.select((LibraryBackupCubit c) => c.state.status);
    return switch (status) {
      // The review replaces the whole page; see LibraryBackupView.
      LibraryBackupStatus.idle ||
      LibraryBackupStatus.reviewing => const _Start(),
      LibraryBackupStatus.preparing ||
      LibraryBackupStatus.writing ||
      LibraryBackupStatus.reading ||
      LibraryBackupStatus.restoring => const _Progress(),
      LibraryBackupStatus.saved => const _Saved(),
      LibraryBackupStatus.restored => const _Restored(),
      LibraryBackupStatus.failed => const _Failed(),
    };
  }
}

class _Start extends StatelessWidget {
  const _Start();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<LibraryBackupCubit>();
    return Column(
      spacing: 12,
      children: [
        DivineButton(
          label: l10n.libraryBackupBackUpButton,
          expanded: true,
          onPressed: cubit.backUp,
        ),
        DivineButton(
          label: l10n.libraryBackupRestoreButton,
          type: DivineButtonType.secondary,
          expanded: true,
          onPressed: cubit.restore,
        ),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.select((LibraryBackupCubit c) => c.state);
    final label = switch (state.status) {
      LibraryBackupStatus.writing => l10n.libraryBackupWriting,
      LibraryBackupStatus.reading => l10n.libraryBackupReading,
      LibraryBackupStatus.restoring => l10n.libraryBackupRestoring,
      _ => l10n.libraryBackupPreparing,
    };
    // Only writing and restoring run on the isolate, so only they can stop.
    final cancellable =
        state.status == LibraryBackupStatus.writing ||
        state.status == LibraryBackupStatus.restoring;
    final progress = state.progress;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Text(
          label,
          style: VineTheme.titleMediumFont(
            color: context.vineColors.primaryText,
          ),
        ),
        DivineLinearProgressIndicator(
          value: progress,
          semanticsLabel: label,
        ),
        if (progress != null)
          Text(
            l10n.libraryBackupProgress(
              formatByteSize(state.doneBytes),
              formatByteSize(state.totalBytes),
            ),
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.mutedText,
            ),
          ),
        Text(
          l10n.libraryBackupKeepOpen,
          style: VineTheme.bodySmallFont(color: context.vineColors.mutedText),
        ),
        if (cancellable)
          DivineButton(
            label: l10n.commonCancel,
            type: DivineButtonType.secondary,
            expanded: true,
            onPressed: context.read<LibraryBackupCubit>().cancel,
          ),
      ],
    );
  }
}

class _Saved extends StatelessWidget {
  const _Saved();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.select((LibraryBackupCubit c) => c.state);
    return _Result(
      title: l10n.libraryBackupSavedTitle,
      rows: [
        (l10n.libraryTabClips, '${state.clipCount}'),
        (l10n.libraryTabDrafts, '${state.draftCount}'),
        (l10n.libraryBackupSizeLabel, formatByteSize(state.totalBytes)),
        if (state.leftOut.isNotEmpty)
          (l10n.libraryBackupLeftOutLabel, '${state.leftOut.length}'),
        if (state.leftOutDrafts.isNotEmpty)
          (
            l10n.libraryBackupLeftOutDraftsLabel,
            '${state.leftOutDrafts.length}',
          ),
      ],
    );
  }
}

/// Names the clips and drafts the backup leaves out, and why, before the
/// user picks where to save it.
class _Review extends StatelessWidget {
  const _Review();

  @override
  Widget build(BuildContext context) {
    final leftOut = context.select((LibraryBackupCubit c) => c.state.leftOut);
    final leftOutDrafts = context.select(
      (LibraryBackupCubit c) => c.state.leftOutDrafts,
    );
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: 1 + leftOut.length + leftOutDrafts.length,
            itemBuilder: (context, index) {
              if (index == 0) return const _ReviewHeader();
              final clipIndex = index - 1;
              if (clipIndex < leftOut.length) {
                return _LeftOutRow(entry: leftOut[clipIndex]);
              }
              return _LeftOutDraftRow(
                entry: leftOutDrafts[clipIndex - leftOut.length],
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            16 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: const _ReviewActions(),
        ),
      ],
    );
  }
}

class _ReviewHeader extends StatelessWidget {
  const _ReviewHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.select((LibraryBackupCubit c) => c.state);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(
            l10n.libraryBackupLeftOutTitle,
            style: VineTheme.titleMediumFont(
              color: context.vineColors.primaryText,
            ),
          ),
          Text(
            l10n.libraryBackupLeftOutIntro,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.secondaryText,
            ),
          ),
          _CountRow(label: l10n.libraryTabClips, value: '${state.clipCount}'),
          _CountRow(label: l10n.libraryTabDrafts, value: '${state.draftCount}'),
          if (state.leftOut.isNotEmpty)
            _CountRow(
              label: l10n.libraryBackupLeftOutLabel,
              value: '${state.leftOut.length}',
            ),
          if (state.leftOutDrafts.isNotEmpty)
            _CountRow(
              label: l10n.libraryBackupLeftOutDraftsLabel,
              value: '${state.leftOutDrafts.length}',
            ),
        ],
      ),
    );
  }
}

class _LeftOutRow extends StatelessWidget {
  const _LeftOutRow({required this.entry});

  final LibraryBackupLeftOutClip entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reason = switch (entry.reason) {
      LibraryBackupLeftOutReason.missingFootage =>
        l10n.libraryBackupLeftOutMissingFootage,
      LibraryBackupLeftOutReason.signingUnavailable =>
        l10n.libraryBackupLeftOutSigningUnavailable,
      LibraryBackupLeftOutReason.signingUnsupported =>
        l10n.libraryBackupLeftOutSigningUnsupported,
      LibraryBackupLeftOutReason.stopMotion =>
        l10n.libraryBackupLeftOutStopMotion,
      LibraryBackupLeftOutReason.noProof => l10n.libraryBackupLeftOutNoProof,
      LibraryBackupLeftOutReason.notVerified =>
        l10n.libraryBackupLeftOutNotVerified,
    };
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            _LeftOutThumbnail(
              path:
                  entry.clip.thumbnailPath ??
                  entry.clip.stopMotionFrames?.firstOrNull?.path,
            ),
            Expanded(
              child: Text(
                reason,
                style: VineTheme.bodyMediumFont(
                  color: context.vineColors.primaryText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A draft the backup leaves out: its cover, its title, and why.
class _LeftOutDraftRow extends StatelessWidget {
  const _LeftOutDraftRow({required this.entry});

  final LibraryBackupLeftOutDraft entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = entry.draft;
    final reason = switch (entry.reason) {
      LibraryBackupLeftOutReason.missingFootage =>
        l10n.libraryBackupLeftOutDraftMissingFootage,
      LibraryBackupLeftOutReason.signingUnavailable =>
        l10n.libraryBackupLeftOutDraftSigningUnavailable,
      LibraryBackupLeftOutReason.signingUnsupported =>
        l10n.libraryBackupLeftOutSigningUnsupported,
      LibraryBackupLeftOutReason.stopMotion =>
        l10n.libraryBackupLeftOutStopMotion,
      LibraryBackupLeftOutReason.noProof =>
        l10n.libraryBackupLeftOutDraftNoProof,
      LibraryBackupLeftOutReason.notVerified =>
        l10n.libraryBackupLeftOutDraftNotVerified,
    };
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            _LeftOutThumbnail(path: draft.coverThumbnailPath),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    draft.hasTitle ? draft.title : l10n.draftUntitled,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VineTheme.titleSmallFont(
                      color: context.vineColors.primaryText,
                    ),
                  ),
                  Text(
                    reason,
                    style: VineTheme.bodyMediumFont(
                      color: context.vineColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeftOutThumbnail extends StatelessWidget {
  const _LeftOutThumbnail({required this.path});

  static const double _width = 48;
  static const double _height = 64;

  /// The picture to show, or null for a placeholder.
  final String? path;

  @override
  Widget build(BuildContext context) {
    final path = this.path;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        child: SizedBox(
          width: _width,
          height: _height,
          child: path == null
              ? const _ThumbnailPlaceholder()
              : ClipThumbnailImage(
                  path: path,
                  fit: BoxFit.cover,
                  // Decode at the size it is shown, not the full frame.
                  cacheHeight:
                      (_height * MediaQuery.devicePixelRatioOf(context))
                          .round(),
                  placeholder: const _ThumbnailPlaceholder(),
                ),
        ),
      ),
    );
  }
}

class _ThumbnailPlaceholder extends StatelessWidget {
  const _ThumbnailPlaceholder();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.vineColors.surfaceContainerHigh,
      child: Center(
        child: DivineIcon(
          icon: .filmSlate,
          size: 20,
          color: context.vineColors.secondaryText,
        ),
      ),
    );
  }
}

class _ReviewActions extends StatelessWidget {
  const _ReviewActions();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<LibraryBackupCubit>();
    final canContinue = context.select(
      (LibraryBackupCubit c) => !(c.state.pendingContents?.isEmpty ?? true),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (canContinue)
          DivineButton(
            label: l10n.libraryBackupBackUpRestButton,
            expanded: true,
            onPressed: cubit.backUpRest,
          )
        else
          Text(
            l10n.libraryBackupNothingLeft,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.primaryText,
            ),
          ),
        DivineButton(
          label: canContinue ? l10n.commonCancel : l10n.libraryBackupDoneButton,
          type: DivineButtonType.secondary,
          expanded: true,
          onPressed: cubit.dismiss,
        ),
      ],
    );
  }
}

class _Restored extends StatelessWidget {
  const _Restored();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final result =
        context.select((LibraryBackupCubit c) => c.state.restoreResult) ??
        const LibraryRestoreResult();
    return _Result(
      title: l10n.libraryBackupRestoredTitle,
      rows: [
        (l10n.libraryTabClips, '${result.restoredClips}'),
        (l10n.libraryTabDrafts, '${result.restoredDrafts}'),
        if (result.alreadyPresent > 0)
          (l10n.libraryBackupAlreadyHereLabel, '${result.alreadyPresent}'),
        if (result.conflicting > 0)
          (l10n.libraryBackupConflictLabel, '${result.conflicting}'),
        if (result.unreadable > 0)
          (l10n.libraryBackupUnreadableLabel, '${result.unreadable}'),
        if (result.unproven > 0)
          (l10n.libraryBackupUnprovenLabel, '${result.unproven}'),
      ],
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.title, required this.rows});

  final String title;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Text(
          title,
          style: VineTheme.titleMediumFont(
            color: context.vineColors.accentPositive,
          ),
        ),
        for (final (label, value) in rows)
          _CountRow(label: label, value: value),
        const SizedBox(height: 4),
        const _DoneButton(),
      ],
    );
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Text(
              label,
              style: VineTheme.bodyMediumFont(
                color: context.vineColors.mutedText,
              ),
            ),
          ),
          Text(
            value,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed();

  @override
  Widget build(BuildContext context) {
    final failure = context.select((LibraryBackupCubit c) => c.state.failure);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Text(
          _failureMessage(context.l10n, failure),
          style: VineTheme.bodyMediumFont(color: VineTheme.error),
        ),
        const _DoneButton(),
      ],
    );
  }
}

class _DoneButton extends StatelessWidget {
  const _DoneButton();

  @override
  Widget build(BuildContext context) {
    return DivineButton(
      label: context.l10n.libraryBackupDoneButton,
      type: DivineButtonType.secondary,
      expanded: true,
      onPressed: context.read<LibraryBackupCubit>().dismiss,
    );
  }
}
