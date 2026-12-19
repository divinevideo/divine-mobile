// ABOUTME: The New / Popular switch and the create button on top of Explore's
// ABOUTME: Series tab, laid out as the Lists tab lays out its own.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/features/series_discovery/cubit/series_discovery_order_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/collapsing_toggle.dart';
import 'package:openvine/widgets/gallery_switch_header.dart';

/// The order switch, and the button that starts a new series across from it.
///
/// Requires a [SeriesDiscoveryOrderCubit] above it.
class SeriesDiscoveryHeader extends StatelessWidget {
  /// Creates the header.
  const SeriesDiscoveryHeader({required this.onCreate, super.key});

  /// Called by the create button; the button is disabled while null.
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<SeriesDiscoveryOrderCubit>();
    return GallerySwitchBar(
      toggle: CollapsingToggle<SeriesDiscoveryOrder>(
        segments: [
          for (final order in SeriesDiscoveryOrder.values)
            CollapsingSegment(
              value: order,
              label: switch (order) {
                SeriesDiscoveryOrder.newest => l10n.exploreTabNew,
                SeriesDiscoveryOrder.popular => l10n.exploreTabPopular,
              },
              icon: switch (order) {
                SeriesDiscoveryOrder.newest => DivineIconName.seal,
                SeriesDiscoveryOrder.popular => DivineIconName.trendUp,
              },
            ),
        ],
        selected: context.watch<SeriesDiscoveryOrderCubit>().state,
        onChanged: cubit.select,
      ),
      createButton: DivineIconButton(
        icon: DivineIconName.plus,
        type: DivineIconButtonType.secondary,
        size: DivineIconButtonSize.small,
        semanticLabel: l10n.videoSeriesNewSeries,
        onPressed: onCreate,
      ),
    );
  }
}
