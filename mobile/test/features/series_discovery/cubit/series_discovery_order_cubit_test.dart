// ABOUTME: Tests for SeriesDiscoveryOrderCubit: starts on the newest series
// ABOUTME: and switches to the order chosen on Explore's Series tab.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/features/series_discovery/cubit/series_discovery_order_cubit.dart';

void main() {
  group(SeriesDiscoveryOrderCubit, () {
    test('starts on the newest series', () {
      final cubit = SeriesDiscoveryOrderCubit();
      addTearDown(cubit.close);

      expect(cubit.state, SeriesDiscoveryOrder.newest);
    });

    group('select', () {
      blocTest<SeriesDiscoveryOrderCubit, SeriesDiscoveryOrder>(
        'switches to the popular series and back',
        build: SeriesDiscoveryOrderCubit.new,
        act: (cubit) => cubit
          ..select(SeriesDiscoveryOrder.popular)
          ..select(SeriesDiscoveryOrder.newest),
        expect: () => [
          SeriesDiscoveryOrder.popular,
          SeriesDiscoveryOrder.newest,
        ],
      );
    });
  });
}
