// ABOUTME: Which order Explore's Series tab shows its series in: newest or
// ABOUTME: most popular first. Lives above the discovery cubit it re-keys.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:curated_list_repository/curated_list_repository.dart'
    show SeriesDiscoveryOrder;

/// Holds the order chosen on Explore's Series tab.
///
/// Separate from `SeriesDiscoveryCubit` because that one is rebuilt when a
/// block or an account changes, and the choice must outlive it.
class SeriesDiscoveryOrderCubit extends Cubit<SeriesDiscoveryOrder> {
  /// Starts on [SeriesDiscoveryOrder.newest].
  SeriesDiscoveryOrderCubit() : super(SeriesDiscoveryOrder.newest);

  /// Shows the series in [order].
  void select(SeriesDiscoveryOrder order) => emit(order);
}
