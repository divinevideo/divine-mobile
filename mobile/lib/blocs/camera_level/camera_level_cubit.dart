// ABOUTME: Turns gravity readings into the viewfinder level's horizon line
// ABOUTME: Snaps to the nearest right angle within a degree, hides when flat

import 'dart:async';
import 'dart:math' as math;

import 'package:divine_camera/divine_camera.dart' show DeviceGravity;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/camera_level/camera_level_state.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:unified_logger/unified_logger.dart';

/// Reads gravity for as long as it is open and tells the viewfinder where
/// the horizon runs and whether the camera is held straight.
///
/// The level snaps to the nearest right angle of the screen, so a phone
/// held sideways gets a level too. Both thresholds have some slack, so a
/// reading on the edge does not make the line flicker.
class CameraLevelCubit extends Cubit<CameraLevelState>
    with CloseGuardedEmit<CameraLevelState> {
  /// Starts listening to [gravityUpdates] right away.
  CameraLevelCubit({required Stream<DeviceGravity> gravityUpdates})
    : super(const CameraLevelState()) {
    _subscription = gravityUpdates.listen(
      _onGravity,
      onError: (Object error, StackTrace stackTrace) {
        Log.warning(
          'Viewfinder level has no motion sensor: $error',
          name: 'CameraLevelCubit',
          category: LogCategory.video,
        );
        emitIfOpen(const CameraLevelState());
      },
    );
  }

  /// Within this many radians of a right angle the camera counts as level.
  static const double levelTolerance = math.pi / 180;

  /// A level camera stays level until it turns past this many radians.
  static const double unlevelTolerance = 1.5 * math.pi / 180;

  /// Past this flatness the phone lies too flat for a horizon.
  static const double hideFlatness = 0.92;

  /// A hidden level comes back below this flatness.
  static const double showFlatness = 0.88;

  /// The steps the line moves in, a tenth of a degree, so readings that
  /// would not move it by a pixel do not rebuild it.
  static const double _angleStep = math.pi / 1800;

  late final StreamSubscription<DeviceGravity> _subscription;

  void _onGravity(DeviceGravity gravity) {
    final wasHidden = state.lineAngle == null;
    final flatLimit = wasHidden ? showFlatness : hideFlatness;
    if (gravity.flatness > flatLimit) {
      emitIfOpen(const CameraLevelState());
      return;
    }

    const quarterTurn = math.pi / 2;
    final roll = gravity.roll;
    final referenceRoll = (roll / quarterTurn).round() * quarterTurn;
    final deviation = (roll - referenceRoll).abs();
    final isLevel =
        deviation <= (state.isLevel ? unlevelTolerance : levelTolerance);
    // The device turns one way, so the horizon turns the other way on the
    // screen.
    final referenceAngle = _normalized(-referenceRoll);
    emitIfOpen(
      CameraLevelState(
        lineAngle: isLevel
            ? referenceAngle
            : (-roll / _angleStep).round() * _angleStep,
        referenceAngle: referenceAngle,
        isLevel: isLevel,
      ),
    );
  }

  /// Folds -π into π, the same upside-down reference either way.
  static double _normalized(double angle) =>
      angle == -math.pi ? math.pi : angle;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
