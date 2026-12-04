// ABOUTME: Every series a creator made, in a grid, behind "See all" on the
// ABOUTME: series shelf of their profile.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/series_shelf/series_shelf_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/profile/profile_series_shelf.dart';
import 'package:unified_logger/unified_logger.dart';

/// Every series the creator with [creatorPubkey] made, with how far the
/// viewer got in each.
class CreatorSeriesScreen extends ConsumerWidget {
  /// Creates a [CreatorSeriesScreen].
  const CreatorSeriesScreen({required this.creatorPubkey, super.key});

  /// The creator whose series are shown.
  final String creatorPubkey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.seriesPlayer),
    );
    return Scaffold(
      backgroundColor: context.vineColors.surfaceContainerHigh,
      appBar: const _AppBar(),
      body: enabled
          ? SeriesShelfScope(
              creatorPubkey: creatorPubkey,
              child: const CreatorSeriesView(),
            )
          : Center(
              child: Text(
                context.l10n.seriesShelfEmpty,
                style: VineTheme.bodyLargeFont(
                  color: context.vineColors.onSurfaceVariant,
                ),
              ),
            ),
    );
  }
}

class _AppBar extends StatelessWidget implements PreferredSizeWidget {
  const _AppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: context.vineColors.surfaceContainerHigh,
      // Explicit: a deep link lands here with a one-entry stack outside the
      // shell, where Material would draw no back button.
      leading: DivineIconButton(
        icon: DivineIconName.caretLeft,
        type: DivineIconButtonType.ghostSecondary,
        size: DivineIconButtonSize.small,
        showShadow: false,
        semanticLabel: context.l10n.commonBack,
        onPressed: context.safePop,
      ),
      title: Text(
        context.l10n.seriesShelfTitle,
        style: VineTheme.titleMediumFont(color: context.vineColors.onNav),
      ),
    );
  }
}

/// The grid of series, read from the nearest [SeriesShelfCubit].
@visibleForTesting
class CreatorSeriesView extends StatelessWidget {
  /// Creates a [CreatorSeriesView].
  @visibleForTesting
  const CreatorSeriesView({super.key});

  /// Series per row.
  static const columns = 3;

  @override
  Widget build(BuildContext context) {
    final status = context.select(
      (SeriesShelfCubit cubit) => cubit.state.status,
    );
    final series = context.select(
      (SeriesShelfCubit cubit) => cubit.state.series,
    );
    return switch (status) {
      SeriesShelfStatus.initial || SeriesShelfStatus.loading => const Center(
        child: DivineCircularProgressIndicator(),
      ),
      SeriesShelfStatus.failure => const _ReadFailure(),
      SeriesShelfStatus.loaded when series.isEmpty => Center(
        child: Text(
          context.l10n.seriesShelfEmpty,
          style: VineTheme.bodyLargeFont(
            color: context.vineColors.onSurfaceVariant,
          ),
        ),
      ),
      SeriesShelfStatus.loaded => _SeriesGrid(series: series),
    };
  }
}

class _SeriesGrid extends StatelessWidget {
  const _SeriesGrid({required this.series});

  final List<SeriesShelfSeries> series;

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (
        var start = 0;
        start < series.length;
        start += CreatorSeriesView.columns
      )
        series.sublist(
          start,
          (start + CreatorSeriesView.columns).clamp(0, series.length),
        ),
    ];
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 20),
      itemBuilder: (context, index) => _SeriesRow(series: rows[index]),
    );
  }
}

/// One row of the grid; a short last row keeps its cards the width of the
/// others.
class _SeriesRow extends StatelessWidget {
  const _SeriesRow({required this.series});

  final List<SeriesShelfSeries> series;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        for (var column = 0; column < CreatorSeriesView.columns; column++)
          Expanded(
            child: column < series.length
                ? SeriesShelfEntryCard(
                    key: ValueKey(series[column].list.authorScopedId),
                    entry: series[column],
                  )
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}

class _ReadFailure extends StatelessWidget {
  const _ReadFailure();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Text(
              l10n.commonSomethingWentWrong,
              textAlign: TextAlign.center,
              style: VineTheme.bodyLargeFont(
                color: context.vineColors.onSurfaceVariant,
              ),
            ),
            DivineButton(
              label: l10n.commonRetry,
              type: DivineButtonType.secondary,
              onPressed: () => runDetached(
                context.read<SeriesShelfCubit>().load(),
                'reload the series of a creator',
                logName: 'CreatorSeriesScreen',
                category: LogCategory.ui,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
