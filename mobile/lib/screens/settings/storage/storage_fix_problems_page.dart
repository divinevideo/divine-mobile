// ABOUTME: Settings "Fix problems" screen under Storage — checks the clip
// ABOUTME: library for clips that lost their video, deletes recordings no clip
// ABOUTME: uses, and resets app data.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/storage/storage_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/storage_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';
import 'package:openvine/screens/settings/storage/storage_confirm_sheet.dart';
import 'package:openvine/screens/settings/storage/storage_management_page.dart';
import 'package:openvine/utils/byte_size_format.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';

/// Troubleshooting tools for when the app misbehaves.
class StorageFixProblemsPage extends ConsumerWidget {
  /// Creates the page.
  const StorageFixProblemsPage({super.key});

  /// Named route.
  static const String routeName = 'storage-fix-problems';

  /// Path segment under [StorageManagementPage.path].
  static const String subpath = RoutePaths.storageFixProblemsSubpath;

  /// Route path.
  static const String path = RoutePaths.storageFixProblems;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(storageManagementServiceProvider);
    final recoverAllCaches = ref.watch(recoverAllCachesProvider);
    return BlocProvider(
      key: ValueKey((service, recoverAllCaches)),
      create: (_) {
        final cubit = StorageCubit(
          service: service,
          recoverAllCaches: recoverAllCaches,
        );
        // Finds the recordings no clip or draft uses, which this page offers
        // to delete.
        unawaited(cubit.loadDocumentsUsage());
        return cubit;
      },
      child: const StorageFixProblemsView(),
    );
  }
}

/// The troubleshooting screen UI. Split from [StorageFixProblemsPage] so it
/// can be tested with a stubbed [StorageCubit].
class StorageFixProblemsView extends StatelessWidget {
  /// Creates the view.
  @visibleForTesting
  const StorageFixProblemsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DiVineAppBar(
        title: SettingsSearchItem.settingsStorageFixProblemsTitle.title(
          context.l10n,
        ),
        showBackButton: true,
        onBackPressed: () =>
            context.safePop(fallback: StorageManagementPage.path),
      ),
      backgroundColor: context.vineColors.nav,
      body: RoundedContentPanel(
        child: MultiBlocListener(
          listeners: [
            BlocListener<StorageCubit, StorageState>(
              listenWhen: (prev, curr) =>
                  prev.libraryStatus != curr.libraryStatus,
              listener: announceLibraryStatus,
            ),
            BlocListener<StorageCubit, StorageState>(
              listenWhen: (prev, curr) =>
                  prev.recordingsStatus != curr.recordingsStatus,
              listener: _announceRecordings,
            ),
            BlocListener<StorageCubit, StorageState>(
              listenWhen: (prev, curr) =>
                  prev.recoveryStatus != curr.recoveryStatus,
              listener: _announceReset,
            ),
          ],
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SettingsSearchList(
                padding: EdgeInsets.only(
                  top: 8,
                  bottom: 32 + MediaQuery.viewPaddingOf(context).bottom,
                ),
                children: const [
                  _CheckLibraryTile(),
                  _UnclaimedRecordingsTile(),
                  _ResetAppDataTile(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _announceRecordings(BuildContext context, StorageState state) {
    final l10n = context.l10n;
    announceStorageStatus(context, switch (state.recordingsStatus) {
      StorageRecordingsStatus.removed => l10n.settingsStorageRecordingsRemoved,
      StorageRecordingsStatus.failure => l10n.settingsStorageError,
      _ => null,
    });
  }

  void _announceReset(BuildContext context, StorageState state) {
    final l10n = context.l10n;
    announceStorageStatus(context, switch (state.recoveryStatus) {
      StorageRecoveryStatus.recovered => l10n.settingsStorageRepairSuccess,
      StorageRecoveryStatus.failure => l10n.settingsStorageRepairFailure,
      _ => null,
    });
  }
}

/// Checks the clip library for clips whose video file is gone; once some are
/// found, the same row offers to remove them.
class _CheckLibraryTile extends StatelessWidget {
  const _CheckLibraryTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select((StorageCubit c) => c.state.libraryStatus);
    final brokenCount = context.select(
      (StorageCubit c) => c.state.brokenClips.length,
    );
    final foundBroken =
        status == StorageLibraryStatus.scanned && brokenCount > 0;
    final busy =
        status == StorageLibraryStatus.scanning ||
        status == StorageLibraryStatus.cleaning;

    final subtitle = switch (status) {
      StorageLibraryStatus.idle => l10n.settingsStorageLibraryDescription,
      StorageLibraryStatus.scanning ||
      StorageLibraryStatus.cleaning => l10n.settingsStorageChecking,
      StorageLibraryStatus.scanned when brokenCount > 0 =>
        l10n.settingsStorageBrokenClipsSubtitle,
      StorageLibraryStatus.scanned ||
      StorageLibraryStatus.cleaned => l10n.settingsStorageLibraryHealthy,
      StorageLibraryStatus.failure => l10n.settingsStorageError,
    };

    // One target for the slot, so the check giving way to the removal does
    // not replay the highlight.
    return SettingsSearchTarget(
      id: SettingsSearchItem.settingsStorageScanButton.name,
      highlighted: !foundBroken,
      child: DivineListTile(
        icon: foundBroken ? DivineIconName.warning : DivineIconName.filmSlate,
        iconColor: foundBroken ? context.vineColors.accentWarning : null,
        title: foundBroken
            ? l10n.settingsStorageBrokenClipsTitle(brokenCount)
            : SettingsSearchItem.settingsStorageScanButton.title(l10n),
        subtitle: subtitle,
        trailingIcon: null,
        onTap: busy
            ? null
            : foundBroken
            ? () => confirmRemoveBrokenClips(context)
            : () => context.read<StorageCubit>().scanLibrary(),
      ),
    );
  }
}

/// Camera recordings no clip, draft or upload uses any more, usually because
/// the library lost track of them. Shown only when there are some.
///
/// "Free up space" leaves them alone: they are original footage, and
/// Developer Options → Clip recovery can restore the takes among them, so
/// deleting them is permanent in a way the routine clear is not, and the
/// confirmation says so.
class _UnclaimedRecordingsTile extends StatelessWidget {
  const _UnclaimedRecordingsTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final count = context.select(
      (StorageCubit c) => c.state.documentsUsage.unclaimedRecordingCount,
    );
    final bytes = context.select(
      (StorageCubit c) => c.state.documentsUsage.unclaimedRecordingBytes,
    );
    final status = context.select(
      (StorageCubit c) => c.state.recordingsStatus,
    );
    if (count == 0) return const SizedBox.shrink();

    return DivineListTile(
      icon: DivineIconName.camera,
      title: l10n.settingsStorageUnclaimedRecordingsTitle(count),
      subtitle: status == StorageRecordingsStatus.failure
          ? l10n.settingsStorageError
          : l10n.settingsStorageUnclaimedRecordingsSubtitle(
              formatByteSize(bytes),
            ),
      trailingIcon: null,
      onTap: status == StorageRecordingsStatus.removing
          ? null
          : () => _confirmDelete(context, count, bytes),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    int count,
    int bytes,
  ) async {
    final l10n = context.l10n;
    final cubit = context.read<StorageCubit>();
    final confirmed = await confirmStorageAction(
      context,
      title: l10n.settingsStorageRemoveRecordingsConfirmTitle(count),
      message: l10n.settingsStorageRemoveRecordingsConfirmMessage(
        count,
        formatByteSize(bytes),
      ),
      confirmLabel: l10n.commonDelete,
      cubit: cubit,
    );
    if (confirmed) await cubit.removeUnclaimedRecordings();
  }
}

/// Last-resort reset for a corrupted install. Unlike "Free up space" — which
/// clears the media caches and leftover files — this wipes the Hive boxes,
/// Application Support and temp directories too. It stays clear of the word
/// "cache" so it cannot be mistaken for a thorough variant of the routine
/// clear.
class _ResetAppDataTile extends StatelessWidget {
  const _ResetAppDataTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select((StorageCubit c) => c.state.recoveryStatus);

    return SettingsSearchTarget(
      id: SettingsSearchItem.settingsStorageRepairButton.name,
      child: DivineListTile(
        icon: DivineIconName.arrowCounterClockwise,
        iconColor: VineTheme.error,
        titleColor: VineTheme.error,
        title: SettingsSearchItem.settingsStorageRepairButton.title(l10n),
        subtitle: switch (status) {
          StorageRecoveryStatus.recovering =>
            l10n.settingsStorageRepairInProgress,
          StorageRecoveryStatus.recovered => l10n.settingsStorageRepairSuccess,
          StorageRecoveryStatus.failure => l10n.settingsStorageRepairFailure,
          _ => l10n.settingsStorageRepairDescription,
        },
        trailingIcon: null,
        onTap: status == StorageRecoveryStatus.recovering
            ? null
            : () => _confirmReset(context),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<StorageCubit>();
    // Measure alongside the open sheet rather than on screen entry: walking
    // Application Support is too slow to pay for on every visit, and the
    // number only informs this one decision.
    unawaited(cubit.loadRecoveryFootprint());
    final confirmed = await confirmStorageAction(
      context,
      title: l10n.settingsStorageRepairConfirmTitle,
      message: l10n.settingsStorageRepairConfirmMessage,
      confirmLabel: l10n.settingsStorageRepairConfirmAction,
      cubit: cubit,
      detail: const _ResetFootprint(),
    );
    if (confirmed) await cubit.recoverFromCorruptedCache();
  }
}

/// How much the reset frees, shown inside the confirmation sheet. Renders
/// nothing until the measurement lands, and nothing at all if it fails — the
/// size informs the decision but must not block or alarm.
class _ResetFootprint extends StatelessWidget {
  const _ResetFootprint();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final status = context.select((StorageCubit c) => c.state.recoveryStatus);
    final bytes = context.select(
      (StorageCubit c) => c.state.recoveryFootprintBytes,
    );

    return switch (status) {
      StorageRecoveryStatus.measuring => Text(
        l10n.settingsStorageMeasuring,
        style: VineTheme.bodyMediumFont(color: colors.mutedText),
      ),
      StorageRecoveryStatus.measured => Text(
        l10n.settingsStorageRepairFootprint(formatByteSize(bytes)),
        style: VineTheme.titleMediumFont(color: colors.primaryText),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}
