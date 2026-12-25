// ABOUTME: Settings "Storage" screen — how much space Divine uses, one button
// ABOUTME: that frees the cache and leftover files, and rows for the trash,
// ABOUTME: the video cache limit, broken clips, and troubleshooting.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/storage/storage_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_trash_usage.dart';
import 'package:openvine/providers/storage_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/settings_routes.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';
import 'package:openvine/screens/settings/storage/storage_confirm_sheet.dart';
import 'package:openvine/utils/byte_size_format.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';
import 'package:unified_logger/unified_logger.dart';

/// Settings screen showing what Divine stores and freeing what it can.
class StorageManagementPage extends ConsumerWidget {
  /// Creates the page.
  const StorageManagementPage({super.key});

  /// Named route.
  static const String routeName = 'storage-management';

  /// Route path.
  ///
  /// A flat, first-class path (not nested under `/settings`) so `parseRoute`
  /// reads it as its own `RouteType`: a `/settings/…` path it does not model
  /// reads as `RouteType.settings`.
  static const String path = RoutePaths.storageManagement;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(storageManagementServiceProvider);
    final recoverAllCaches = ref.watch(recoverAllCachesProvider);
    final readDeviceStorage = ref.watch(readDeviceStorageProvider);
    return BlocProvider(
      key: ValueKey((service, recoverAllCaches, readDeviceStorage)),
      create: (_) {
        final cubit = StorageCubit(
          service: service,
          recoverAllCaches: recoverAllCaches,
          readDeviceStorage: readDeviceStorage,
        );
        unawaited(cubit.loadAll());
        return cubit;
      },
      child: const StorageManagementView(),
    );
  }
}

/// The storage screen UI. Split from [StorageManagementPage] so it can be
/// tested with a stubbed [StorageCubit].
class StorageManagementView extends StatelessWidget {
  /// Creates the view.
  @visibleForTesting
  const StorageManagementView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DiVineAppBar(
        title: context.l10n.settingsStorageTitle,
        showBackButton: true,
        onBackPressed: () =>
            context.safePop(fallback: RoutePaths.settingsAppPreferences),
      ),
      backgroundColor: context.vineColors.nav,
      body: RoundedContentPanel(
        child: MultiBlocListener(
          listeners: [
            BlocListener<StorageCubit, StorageState>(
              listenWhen: (prev, curr) =>
                  prev.freeUpStatus != curr.freeUpStatus,
              listener: _showFreeUpResult,
            ),
            BlocListener<StorageCubit, StorageState>(
              listenWhen: (prev, curr) => prev.trashStatus != curr.trashStatus,
              listener: _showEmptyTrashResult,
            ),
            BlocListener<StorageCubit, StorageState>(
              listenWhen: (prev, curr) =>
                  prev.libraryStatus != curr.libraryStatus,
              listener: announceLibraryStatus,
            ),
          ],
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SettingsSearchList(
                padding: EdgeInsets.only(
                  bottom: 32 + MediaQuery.viewPaddingOf(context).bottom,
                ),
                children: [
                  const _UsageOverview(),
                  const _TrashTile(),
                  const _BrokenClipsTile(),
                  const _VideoCacheTile(),
                  if (_libraryBackupSupported) const _LibraryBackupTile(),
                  const _FixProblemsTile(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showFreeUpResult(BuildContext context, StorageState state) {
    switch (state.freeUpStatus) {
      case StorageFreeUpStatus.freed:
        _showFreed(context, state.freedBytes);
      case StorageFreeUpStatus.failure:
        _showError(context);
      case StorageFreeUpStatus.idle || StorageFreeUpStatus.freeing:
        break;
    }
  }

  void _showEmptyTrashResult(BuildContext context, StorageState state) {
    switch (state.trashStatus) {
      case StorageTrashStatus.emptied:
        _showFreed(context, state.freedBytes);
      case StorageTrashStatus.failure:
        _showError(context);
      case StorageTrashStatus.idle || StorageTrashStatus.emptying:
        break;
    }
  }

  void _showFreed(BuildContext context, int bytes) =>
      ScaffoldMessenger.of(context).showSnackBar(
        DivineSnackbarContainer.snackBar(
          context.l10n.settingsStorageFreedUp(formatByteSize(bytes)),
        ),
      );

  void _showError(BuildContext context) =>
      ScaffoldMessenger.of(context).showSnackBar(
        DivineSnackbarContainer.snackBar(
          context.l10n.settingsStorageError,
          error: true,
        ),
      );
}

/// Announces the outcome of removing broken clips to screen readers; sighted
/// users see the row change.
void announceLibraryStatus(BuildContext context, StorageState state) {
  final l10n = context.l10n;
  announceStorageStatus(context, switch (state.libraryStatus) {
    StorageLibraryStatus.cleaned => l10n.settingsStorageBrokenClipsRemoved,
    StorageLibraryStatus.failure => l10n.settingsStorageError,
    _ => null,
  });
}

/// Reads [message] out to screen readers. Does nothing for null.
void announceStorageStatus(BuildContext context, String? message) {
  if (message == null) return;
  runDetached(
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    ),
    'announce storage status',
    logName: 'StorageManagementPage',
    category: LogCategory.ui,
  );
}

/// Opens [location] and measures again once it closes: the video cache limit
/// can trim the cache, and the troubleshooting tools delete clips and data.
Future<void> _openAndRefresh(BuildContext context, String location) async {
  final cubit = context.read<StorageCubit>();
  await context.push<void>(location);
  if (cubit.isClosed) return;
  unawaited(cubit.refresh());
}

/// How much space Divine uses, drawn against the whole phone where the
/// platform reports it, with the one button that frees what it can.
class _UsageOverview extends StatelessWidget {
  const _UsageOverview();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final measured = context.select((StorageCubit c) => c.state.usageMeasured);
    final total = context.select((StorageCubit c) => c.state.totalUsageBytes);
    final contentBytes = context.select((StorageCubit c) => c.state.keptBytes);
    final reclaimable = context.select(
      (StorageCubit c) => c.state.reclaimableBytes,
    );
    final device = context.select((StorageCubit c) => c.state.deviceStorage);
    final failed = context.select(
      (StorageCubit c) =>
          c.state.cacheStatus == StorageCacheStatus.failure ||
          c.state.contentStatus == StorageContentStatus.failure,
    );

    final contentColor = colors.accentPositive;
    final cacheColor = colors.accentChipBlue.onContainer;
    final otherColor = colors.onSurfaceMuted;
    final freeColor = colors.surfaceContainer;
    final phone = measured ? device : null;
    // The rest of what the phone holds. On iOS the free figure counts space
    // the system could purge, so this can come out short; never below zero.
    final otherBytes = phone == null
        ? 0
        : (phone.totalBytes - phone.freeBytes - total).clamp(
            0,
            phone.totalBytes,
          );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  l10n.settingsStorageUsedByDivine,
                  style: VineTheme.bodyMediumFont(color: colors.mutedText),
                ),
                Text(
                  measured
                      ? formatByteSize(total)
                      : l10n.settingsStorageMeasuring,
                  style: VineTheme.headlineMediumFont(
                    color: colors.primaryText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _UsageBar(
            trackColor: freeColor,
            capacityBytes: phone?.totalBytes ?? total,
            segments: [
              _BarSegment(
                key: const ValueKey('storage-bar-content'),
                bytes: measured ? contentBytes : 0,
                color: contentColor,
              ),
              _BarSegment(
                key: const ValueKey('storage-bar-cache'),
                bytes: measured ? reclaimable : 0,
                color: cacheColor,
              ),
              if (phone != null)
                _BarSegment(
                  key: const ValueKey('storage-bar-other'),
                  bytes: otherBytes,
                  color: otherColor,
                  minWidth: 0,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              _LegendRow(
                color: contentColor,
                trackColor: freeColor,
                label: l10n.settingsStorageContentSectionTitle,
                bytes: measured ? contentBytes : null,
              ),
              _LegendRow(
                color: cacheColor,
                trackColor: freeColor,
                label: l10n.settingsStorageCacheLegend,
                bytes: measured ? reclaimable : null,
              ),
              if (phone != null) ...[
                _LegendRow(
                  color: otherColor,
                  trackColor: freeColor,
                  label: l10n.settingsStorageOtherLegend,
                  bytes: otherBytes,
                ),
                _LegendRow(
                  color: freeColor,
                  trackColor: freeColor,
                  label: l10n.settingsStorageFreeLegend,
                  bytes: phone.freeBytes,
                ),
              ],
            ],
          ),
          if (failed) ...[
            const SizedBox(height: 8),
            Text(
              l10n.settingsStorageError,
              style: VineTheme.bodyMediumFont(color: VineTheme.error),
            ),
          ],
          const SizedBox(height: 24),
          SettingsSearchTarget(
            id: SettingsSearchItem.settingsStorageFreeUpSpace.name,
            child: const _FreeUpButton(),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.settingsStorageFreeUpHint,
            textAlign: TextAlign.center,
            style: VineTheme.bodySmallFont(color: colors.mutedText),
          ),
        ],
      ),
    );
  }
}

/// One coloured part of [_UsageBar].
class _BarSegment {
  const _BarSegment({
    required this.key,
    required this.bytes,
    required this.color,
    this.minWidth = _UsageBar.minSegmentWidth,
  });

  final Key key;
  final int bytes;
  final Color color;

  /// Width the segment keeps however small its share, while it holds
  /// anything: Divine's few megabytes would vanish against a whole phone.
  final double minWidth;
}

/// A bar of [capacityBytes] filled by [segments] from the left; the rest is
/// the empty track. Decorative — the legend underneath carries the numbers
/// for screen readers.
class _UsageBar extends StatelessWidget {
  const _UsageBar({
    required this.capacityBytes,
    required this.segments,
    required this.trackColor,
  });

  /// Narrowest a non-empty segment is drawn.
  static const double minSegmentWidth = 4;

  final int capacityBytes;
  final List<_BarSegment> segments;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 8,
          child: ColoredBox(
            color: trackColor,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final widths = _widths(constraints.maxWidth);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < segments.length; i++)
                      if (widths[i] > 0)
                        SizedBox(
                          key: segments[i].key,
                          width: widths[i],
                          child: ColoredBox(color: segments[i].color),
                        ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Each segment's share of [width], raised to its minimum while it holds
  /// anything, then trimmed from the widest so the bar never overflows.
  List<double> _widths(double width) {
    if (capacityBytes <= 0) return [for (final _ in segments) 0];
    final widths = segments
        .map(
          (segment) => segment.bytes <= 0
              ? 0.0
              : (segment.bytes / capacityBytes * width).clamp(
                  segment.minWidth,
                  width,
                ),
        )
        .toList();
    final overflow = widths.fold<double>(0, (sum, w) => sum + w) - width;
    if (overflow > 0) {
      var widest = 0;
      for (var i = 1; i < widths.length; i++) {
        if (widths[i] > widths[widest]) widest = i;
      }
      widths[widest] = (widths[widest] - overflow).clamp(0, width);
    }
    return widths;
  }
}

/// One line of the bar's legend: a colour swatch, a label and its size.
class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.trackColor,
    required this.label,
    required this.bytes,
  });

  final Color color;

  /// The bar's track, painted under the swatch so a translucent colour
  /// matches its segment instead of blending with the page.
  final Color trackColor;
  final String label;

  /// Null while measuring.
  final int? bytes;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final size = bytes;
    return MergeSemantics(
      child: Row(
        spacing: 8,
        children: [
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: ColoredBox(
                color: trackColor,
                child: ColoredBox(
                  color: color,
                  child: const SizedBox.square(dimension: 10),
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              label,
              style: VineTheme.bodyMediumFont(color: colors.primaryText),
            ),
          ),
          if (size != null)
            Text(
              formatByteSize(size),
              style: VineTheme.bodyMediumFont(color: colors.secondaryText),
            ),
        ],
      ),
    );
  }
}

/// Clears the caches and the leftover files nothing uses, after asking.
class _FreeUpButton extends StatelessWidget {
  const _FreeUpButton();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final measured = context.select((StorageCubit c) => c.state.usageMeasured);
    final reclaimable = context.select(
      (StorageCubit c) => c.state.reclaimableBytes,
    );
    final freeing = context.select(
      (StorageCubit c) => c.state.freeUpStatus == StorageFreeUpStatus.freeing,
    );
    final busy = context.select((StorageCubit c) => c.state.isFreeingSpace);
    final canFree = measured && reclaimable > 0;

    return DivineButton(
      label: canFree
          ? l10n.settingsStorageFreeUpButton(formatByteSize(reclaimable))
          : SettingsSearchItem.settingsStorageFreeUpSpace.title(l10n),
      expanded: true,
      isLoading: freeing,
      onPressed: canFree && !busy
          ? () => _confirmFreeUp(context, reclaimable)
          : null,
    );
  }

  Future<void> _confirmFreeUp(BuildContext context, int bytes) async {
    final l10n = context.l10n;
    final cubit = context.read<StorageCubit>();
    final size = formatByteSize(bytes);
    final confirmed = await confirmStorageAction(
      context,
      title: l10n.settingsStorageFreeUpConfirmTitle(size),
      message: l10n.settingsStorageFreeUpConfirmMessage,
      confirmLabel: l10n.settingsStorageFreeUpConfirmAction,
      cubit: cubit,
      destructive: false,
    );
    if (confirmed) await cubit.freeUpSpace();
  }
}

/// Deleted clips that still take up space, of every account on the device.
/// Shown only when there are some; tapping offers to empty the trash.
///
/// The library shows only the current account's trash, so without this row the
/// clips another account deleted are counted above and found nowhere.
class _TrashTile extends StatelessWidget {
  const _TrashTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final measured = context.select((StorageCubit c) => c.state.usageMeasured);
    final usage = context.select((StorageCubit c) => c.state.trashUsage);
    final busy = context.select((StorageCubit c) => c.state.isFreeingSpace);
    if (!measured || usage.clipCount == 0) return const SizedBox.shrink();

    return DivineListTile(
      icon: DivineIconName.trash,
      title: l10n.settingsStorageTrashTitle(usage.clipCount),
      subtitle: l10n.settingsStorageTrashSubtitle(formatByteSize(usage.bytes)),
      trailingIcon: null,
      onTap: busy ? null : () => _confirmEmpty(context, usage),
    );
  }

  Future<void> _confirmEmpty(BuildContext context, ClipTrashUsage usage) async {
    final l10n = context.l10n;
    final cubit = context.read<StorageCubit>();
    final confirmed = await confirmStorageAction(
      context,
      title: l10n.libraryTrashEmptyConfirmTitle,
      message: l10n.libraryTrashEmptyConfirmMessage(usage.clipCount),
      confirmLabel: l10n.libraryTrashEmptyAllLabel,
      cubit: cubit,
      detail: usage.includesOtherAccounts
          ? Text(
              l10n.settingsStorageTrashOtherAccounts,
              style: VineTheme.bodyMediumFont(
                color: context.vineColors.primaryText,
              ),
            )
          : null,
    );
    if (confirmed) await cubit.emptyTrash();
  }
}

/// Shown only when the check on opening found clips whose video file is gone;
/// tapping offers to remove them.
class _BrokenClipsTile extends StatelessWidget {
  const _BrokenClipsTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Kept while a re-check runs so coming back from a sub-screen does not
    // make the row blink.
    final count = context.select((StorageCubit c) {
      final status = c.state.libraryStatus;
      final visible =
          status == StorageLibraryStatus.scanned ||
          status == StorageLibraryStatus.scanning;
      return visible ? c.state.brokenClips.length : 0;
    });
    if (count == 0) return const SizedBox.shrink();

    return DivineListTile(
      icon: DivineIconName.warning,
      iconColor: context.vineColors.accentWarning,
      title: l10n.settingsStorageBrokenClipsTitle(count),
      subtitle: l10n.settingsStorageBrokenClipsSubtitle,
      trailingIcon: null,
      onTap: () => confirmRemoveBrokenClips(context),
    );
  }
}

/// Opens the video cache limit, summarising the one in force.
class _VideoCacheTile extends StatelessWidget {
  const _VideoCacheTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final automatic = context.select(
      (StorageCubit c) => c.state.videoCacheLimitAutomatic,
    );
    final limit = context.select(
      (StorageCubit c) => c.state.videoCacheLimitBytes,
    );
    final size = formatByteSize(limit);

    return SettingsSearchTarget(
      id: SettingsSearchItem.settingsStorageVideoCacheTitle.name,
      child: DivineListTile(
        icon: DivineIconName.trayPlay,
        title: SettingsSearchItem.settingsStorageVideoCacheTitle.title(l10n),
        subtitle: automatic
            ? l10n.settingsStorageVideoCacheAutomatic(size)
            : l10n.settingsStorageVideoCacheFixed(size),
        onTap: () => _openAndRefresh(
          context,
          const StorageVideoCacheRouteData().location,
        ),
      ),
    );
  }
}

/// Whether this build can save and open backup files: only the Android and
/// iOS apps answer `LibraryBackupFiles`.
bool get _libraryBackupSupported =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// Opens the screen that backs up the clips and drafts to one file and
/// restores them. The figures refresh on return, since a restore adds clips.
class _LibraryBackupTile extends StatelessWidget {
  const _LibraryBackupTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DivineListTile(
      icon: DivineIconName.save,
      title: l10n.settingsStorageBackupButton,
      subtitle: l10n.settingsStorageBackupDescription,
      onTap: () =>
          _openAndRefresh(context, const LibraryBackupRouteData().location),
    );
  }
}

/// Opens the troubleshooting tools: the library check, leftover camera
/// recordings and the app reset.
class _FixProblemsTile extends StatelessWidget {
  const _FixProblemsTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SettingsSearchTarget(
      id: SettingsSearchItem.settingsStorageFixProblemsTitle.name,
      child: DivineListTile(
        icon: DivineIconName.warningCircle,
        title: SettingsSearchItem.settingsStorageFixProblemsTitle.title(l10n),
        subtitle: l10n.settingsStorageFixProblemsSubtitle,
        onTap: () => _openAndRefresh(
          context,
          const StorageFixProblemsRouteData().location,
        ),
      ),
    );
  }
}
