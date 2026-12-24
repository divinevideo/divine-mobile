// ABOUTME: Gate providers for coordinating app readiness state
// ABOUTME: Ensures subscriptions only start when the app is foregrounded

import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:unified_logger/unified_logger.dart';

part 'readiness_gate_providers.g.dart';

/// Provider that combines all readiness gates to determine if app is ready for subscriptions
@riverpod
bool appReady(Ref ref) {
  final isForegrounded = ref.watch(appForegroundProvider);

  final ready = isForegrounded;

  // Debug logging to track gate state changes
  Log.debug(
    '[GATE] 🚦 appReady: $ready (foreground: $isForegrounded)',
    name: 'ReadinessGates',
    category: LogCategory.system,
  );

  return ready;
}
