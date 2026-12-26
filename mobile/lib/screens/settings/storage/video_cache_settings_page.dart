// ABOUTME: Settings "Video cache" screen under Storage — lets the cache for
// ABOUTME: watched videos size itself to the disk, or caps it with a slider.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/storage/storage_cubit.dart';
import 'package:openvine/constants/storage_cache_constants.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/storage_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';
import 'package:openvine/screens/settings/storage/storage_management_page.dart';
import 'package:openvine/utils/byte_size_format.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';

/// How much space downloaded feed videos may use.
class VideoCacheSettingsPage extends ConsumerWidget {
  /// Creates the page.
  const VideoCacheSettingsPage({super.key});

  /// Named route.
  static const String routeName = 'storage-video-cache';

  /// Path segment under [StorageManagementPage.path].
  static const String subpath = RoutePaths.storageVideoCacheSubpath;

  /// Route path.
  static const String path = RoutePaths.storageVideoCache;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(storageManagementServiceProvider);
    return BlocProvider(
      key: ValueKey(service),
      create: (_) {
        final cubit = StorageCubit(service: service);
        unawaited(cubit.loadCacheSize());
        return cubit;
      },
      child: const VideoCacheSettingsView(),
    );
  }
}

/// The video cache screen UI. Split from [VideoCacheSettingsPage] so it can be
/// tested with a stubbed [StorageCubit].
class VideoCacheSettingsView extends StatelessWidget {
  /// Creates the view.
  @visibleForTesting
  const VideoCacheSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final automatic = context.select(
      (StorageCubit c) => c.state.videoCacheLimitAutomatic,
    );
    return Scaffold(
      appBar: DiVineAppBar(
        title: SettingsSearchItem.settingsStorageVideoCacheTitle.title(l10n),
        showBackButton: true,
        onBackPressed: () =>
            context.safePop(fallback: StorageManagementPage.path),
      ),
      backgroundColor: context.vineColors.nav,
      body: RoundedContentPanel(
        child: BlocListener<StorageCubit, StorageState>(
          listenWhen: (prev, curr) => prev.cacheStatus != curr.cacheStatus,
          listener: (context, state) => announceStorageStatus(
            context,
            state.cacheStatus == StorageCacheStatus.failure
                ? context.l10n.settingsStorageError
                : null,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SettingsSearchList(
                padding: EdgeInsets.only(
                  bottom: 32 + MediaQuery.viewPaddingOf(context).bottom,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(
                      l10n.settingsStorageVideoCacheDescription,
                      style: VineTheme.bodyMediumFont(color: colors.mutedText),
                    ),
                  ),
                  SettingsSearchTarget(
                    id: SettingsSearchItem.settingsStorageAutoCacheTitle.name,
                    child: const _AutoCacheSwitch(),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: automatic
                        ? const _AutoCacheSummary()
                        : const _CacheLimitSlider(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Switches the video cache between sizing itself to the disk and the size
/// the slider sets.
class _AutoCacheSwitch extends StatelessWidget {
  const _AutoCacheSwitch();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<StorageCubit>();
    final automatic = context.select(
      (StorageCubit c) => c.state.videoCacheLimitAutomatic,
    );
    final busy = context.select(
      (StorageCubit c) => c.state.cacheStatus == StorageCacheStatus.loading,
    );

    return DivineSwitchTile(
      title: SettingsSearchItem.settingsStorageAutoCacheTitle.title(l10n),
      subtitle: l10n.settingsStorageAutoCacheSubtitle,
      value: automatic,
      // Taps are ignored while a change is being applied rather than the row
      // being disabled, so it does not dim and brighten on every toggle.
      onChanged: (value) {
        if (busy) return;
        unawaited(cubit.setVideoCacheLimitAutomatic(automatic: value));
      },
    );
  }
}

/// What automatic sizing currently allows, and why when it has shrunk.
///
/// While the caches are being measured or resized the limit on hand can be
/// the fixed size the user just left, so it says "Measuring…" instead.
class _AutoCacheSummary extends StatelessWidget {
  const _AutoCacheSummary();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final status = context.select((StorageCubit c) => c.state.cacheStatus);
    final limit = context.select(
      (StorageCubit c) => c.state.videoCacheLimitBytes,
    );
    final shrunk = context.select(
      (StorageCubit c) => c.state.videoCacheShrunkForLowSpace,
    );

    if (status == StorageCacheStatus.initial ||
        status == StorageCacheStatus.loading) {
      return Text(
        l10n.settingsStorageMeasuring,
        style: VineTheme.bodyMediumFont(color: colors.mutedText),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          l10n.settingsStorageAutoCacheUsing(formatByteSize(limit)),
          style: VineTheme.bodyMediumFont(color: colors.accentPositive),
        ),
        // After a failed hand-back the limit is the fixed size the user left,
        // so a small one would read as a shrink it never was.
        if (shrunk && status != StorageCacheStatus.failure)
          Text(
            l10n.settingsStorageAutoCacheLowSpace,
            style: VineTheme.bodySmallFont(color: colors.mutedText),
          ),
      ],
    );
  }
}

/// The fixed maximum video-cache size the user picks.
class _CacheLimitSlider extends StatelessWidget {
  const _CacheLimitSlider();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final cubit = context.read<StorageCubit>();
    final limit = context.select(
      (StorageCubit c) => c.state.videoCacheLimitBytes,
    );
    final clampedBytes = limit.clamp(kCacheLimitMinBytes, kCacheLimitMaxBytes);
    final approxVideos = clampedBytes ~/ kApproxVideoBytes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.settingsStorageMaxVideoCacheLabel,
              style: VineTheme.bodyMediumFont(color: colors.primaryText),
            ),
            Text(
              formatByteSize(limit),
              style: VineTheme.bodyMediumFont(color: colors.accentPositive),
            ),
          ],
        ),
        DivineSlider(
          min: kCacheLimitMinBytes.toDouble(),
          max: kCacheLimitMaxBytes.toDouble(),
          divisions:
              (kCacheLimitMaxBytes - kCacheLimitMinBytes) ~/
              (512 * 1024 * 1024),
          value: clampedBytes.toDouble(),
          onChanged: (value) => cubit.previewVideoCacheLimit(value.round()),
          onChangeEnd: (value) => cubit.commitVideoCacheLimit(value.round()),
        ),
        Text(
          l10n.settingsStorageApproxVideos(approxVideos),
          style: VineTheme.bodySmallFont(color: colors.mutedText),
        ),
      ],
    );
  }
}
