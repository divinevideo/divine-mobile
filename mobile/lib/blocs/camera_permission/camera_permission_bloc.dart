import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/config/screenshot_mode.dart';
import 'package:permissions_service/permissions_service.dart';
import 'package:unified_logger/unified_logger.dart';

part 'camera_permission_event.dart';
part 'camera_permission_state.dart';

/// BLoC for managing camera and microphone permissions.
///
/// A [CameraPermissionRequest] fires the native OS permission dialog directly —
/// dispatched by `pushToCameraWithPermission` on the current page, or by
/// `CameraPermissionGate` on direct navigation to the recorder. There is no
/// in-app priming screen; the dialog always follows the user's camera gesture.
///
/// Handles:
/// - Checking current permission status
/// - Requesting permissions via the OS dialog (from
///   `pushToCameraWithPermission` on the current page, or the gate)
/// - Caching status to avoid repeated OS calls
/// - Refreshing status when app resumes from background
///
/// [CameraPermissionRefresh] uses `droppable()` so overlapping refreshes are
/// ignored. [CameraPermissionRequest] uses `restartable()`: a new request
/// supersedes an in-flight one. This matters because `permission_handler`'s
/// native `request()` can hang and never complete when the Android permission
/// dialog is dismissed with the back button — `droppable()` would then block
/// every later request forever. `restartable()` lets the next camera tap
/// abandon the stuck request and fire a fresh native dialog.
///
/// Accepted tradeoff of `restartable()`: on a fast double-tap, the second
/// request supersedes the first while its dialog is still live, so a grant on
/// that first dialog is dropped and that one tap resolves to nothing. It
/// self-heals on the next tap (a refresh sees the OS grant and navigates), so
/// the visible cost is a single dead tap on an uncommon race — preferred over
/// permanently stranding the recorder on the back-dismiss hang.
class CameraPermissionBloc
    extends Bloc<CameraPermissionEvent, CameraPermissionState> {
  CameraPermissionBloc({
    required PermissionsService permissionsService,
    bool requestGalleryPermission = true,
    @visibleForTesting bool? skipLinuxBypass,
  }) : _permissionsService = permissionsService,
       _requestGalleryPermission = requestGalleryPermission,
       _skipLinuxBypass = skipLinuxBypass ?? false,
       super(const CameraPermissionInitial()) {
    on<CameraPermissionRequest>(_onRequest, transformer: restartable());
    on<CameraPermissionRefresh>(_onRefresh, transformer: droppable());
    on<CameraPermissionOpenSettings>(_onOpenSettings);
  }

  final PermissionsService _permissionsService;

  // Private capture flows never save to the gallery and need no access to it.
  final bool _requestGalleryPermission;
  final bool _skipLinuxBypass;

  Future<void> _onRequest(
    CameraPermissionRequest event,
    Emitter<CameraPermissionState> emit,
  ) async {
    final currentState = state;

    if (currentState is! CameraPermissionLoaded) {
      return;
    }

    if (currentState.status != CameraPermissionStatus.canRequest) {
      return;
    }

    // Emit a distinct loading state so a denial that leaves the permission
    // still requestable (canRequest -> canRequest) is observable as a real
    // transition. Without it, the equal Loaded(canRequest) emit is suppressed
    // by Equatable and the caller can't tell the request finished.
    emit(const CameraPermissionLoading());

    // A cancelled request must release its handler even when the native
    // dialog never resolves. Its late result must not start another prompt.
    await emit.onEach(
      _requestPermissions(emit).asStream(),
      onData: (state) {
        if (state != null) emit(state);
      },
    );
  }

  Future<CameraPermissionState?> _requestPermissions(
    Emitter<CameraPermissionState> emit,
  ) async {
    try {
      final cameraStatus = await _permissionsService.requestCameraPermission();
      if (emit.isDone) return null;
      if (cameraStatus != PermissionStatus.granted) {
        return CameraPermissionLoaded(
          _cameraStatusFromPermission(cameraStatus),
        );
      }

      final microphoneStatus = await _permissionsService
          .requestMicrophonePermission();
      if (emit.isDone) return null;
      if (microphoneStatus != PermissionStatus.granted) {
        return CameraPermissionLoaded(
          _cameraStatusFromPermission(microphoneStatus),
        );
      }

      // Private captures never request access to the gallery.
      if (_requestGalleryPermission) await _requestOptionalGallery();
      return const CameraPermissionLoaded(CameraPermissionStatus.authorized);
    } catch (_) {
      return const CameraPermissionError();
    }
  }

  /// Asks for the gallery, which recording does not need: a platform without
  /// that permission, such as macOS, throws here and must not turn a granted
  /// camera into an error.
  Future<void> _requestOptionalGallery() async {
    try {
      await _permissionsService.requestGalleryPermission();
    } catch (e, stackTrace) {
      Log.warning(
        '🔐 Gallery permission request failed: $e',
        name: 'CameraPermissionBloc',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _onRefresh(
    CameraPermissionRefresh event,
    Emitter<CameraPermissionState> emit,
  ) async {
    Log.info(
      '🔐 Refreshing camera permissions',
      name: 'CameraPermissionBloc',
      category: LogCategory.video,
    );

    // Screenshot capture runs stub the camera preview and must never
    // surface the native permission dialog (it deadlocks XCUITest waits).
    if (ScreenshotMode.enabled) {
      emit(const CameraPermissionLoaded(CameraPermissionStatus.authorized));
      return;
    }

    // Linux has no camera support yet, so permissions are irrelevant and we
    // assume authorized. macOS now goes through the real permission check
    // backed by the native AVFoundation channel (see PermissionsService).
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.linux &&
        !_skipLinuxBypass) {
      Log.info(
        '🔐 Linux detected - bypassing permission check, assuming authorized',
        name: 'CameraPermissionBloc',
        category: LogCategory.video,
      );
      emit(const CameraPermissionLoaded(CameraPermissionStatus.authorized));
      return;
    }

    try {
      final status = await checkPermissions();
      Log.info(
        '🔐 Permission check result: $status',
        name: 'CameraPermissionBloc',
        category: LogCategory.video,
      );
      emit(CameraPermissionLoaded(status));
    } catch (e) {
      Log.error(
        '🔐 Permission check failed: $e',
        name: 'CameraPermissionBloc',
        category: LogCategory.video,
      );
      emit(const CameraPermissionError());
    }
  }

  Future<void> _onOpenSettings(
    CameraPermissionOpenSettings event,
    Emitter<CameraPermissionState> emit,
  ) async {
    await _permissionsService.openAppSettings();
  }

  /// Maps a raw [PermissionStatus] from a request to the gate-facing
  /// [CameraPermissionStatus] so a denied/blocked request keeps the user on
  /// the recorder gate with the correct prompt.
  CameraPermissionStatus _cameraStatusFromPermission(PermissionStatus status) =>
      switch (status) {
        PermissionStatus.granted => CameraPermissionStatus.authorized,
        PermissionStatus.requiresSettings =>
          CameraPermissionStatus.requiresSettings,
        PermissionStatus.canRequest => CameraPermissionStatus.canRequest,
      };

  /// Check the status of camera and microphone permissions.
  Future<CameraPermissionStatus> checkPermissions() async {
    final (cameraStatus, micStatus) = await (
      _permissionsService.checkCameraStatus(),
      _permissionsService.checkMicrophoneStatus(),
    ).wait;

    if (cameraStatus == PermissionStatus.granted &&
        micStatus == PermissionStatus.granted) {
      return CameraPermissionStatus.authorized;
    }

    if (cameraStatus == PermissionStatus.requiresSettings ||
        micStatus == PermissionStatus.requiresSettings) {
      return CameraPermissionStatus.requiresSettings;
    }

    return CameraPermissionStatus.canRequest;
  }
}
