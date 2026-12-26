// ABOUTME: Replaces the app with the update screen while the installed version
// ABOUTME: is too old to keep running, and keeps asking whether it is.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/app_update/app_update.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/services/back_button_handler.dart';
import 'package:openvine/startup/app_work_in_progress.dart';

/// Shows [RequiredUpdateScreen] instead of [child] while an update is
/// required.
///
/// Installed in `MaterialApp.builder`, so it takes the navigator out of the
/// tree: no route, deep link or back press leads around it, and videos stop.
/// The router keeps its location, so the app returns to it once the
/// requirement is lifted. What runs above it, such as uploads, goes on.
class RequiredUpdateGate extends ConsumerStatefulWidget {
  /// Creates a [RequiredUpdateGate] wrapping [child].
  const RequiredUpdateGate({required this.child, super.key});

  /// The app, shown while the installed version may run.
  final Widget child;

  @override
  ConsumerState<RequiredUpdateGate> createState() => _RequiredUpdateGateState();
}

class _RequiredUpdateGateState extends ConsumerState<RequiredUpdateGate> {
  /// How often to ask while the app is on screen. The repository answers most
  /// of these from its last check.
  static const _checkInterval = Duration(minutes: 1);

  /// How often to look for a safe moment once an update is required.
  static const _safeMomentInterval = Duration(seconds: 2);

  late final AppLifecycleListener _lifecycle;
  Timer? _checkTimer;
  Timer? _safeMomentTimer;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: _startChecking,
      onHide: _stopChecking,
    );
    // After the first frame, so the check never delays it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startChecking();
      _applyStatus(context.read<RequiredUpdateBloc>().state.status);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _checkTimer?.cancel();
    _safeMomentTimer?.cancel();
    BackButtonHandler.leavesApp = false;
    super.dispose();
  }

  void _startChecking() {
    _check();
    _checkTimer?.cancel();
    _checkTimer = Timer.periodic(_checkInterval, (_) => _check());
  }

  void _stopChecking() {
    _checkTimer?.cancel();
    _checkTimer = null;
  }

  void _check() => context.read<RequiredUpdateBloc>().add(
    const RequiredUpdateCheckRequested(),
  );

  void _applyStatus(RequiredUpdateStatus status) {
    BackButtonHandler.leavesApp = status == RequiredUpdateStatus.blocking;
    _safeMomentTimer?.cancel();
    if (status != RequiredUpdateStatus.waitingForSafeMoment) return;
    _safeMomentTimer = Timer.periodic(
      _safeMomentInterval,
      (_) => _lookForSafeMoment(),
    );
    _lookForSafeMoment();
  }

  void _lookForSafeMoment() {
    if (isAppWorkInProgress(context, ref.read(goRouterProvider))) return;
    context.read<RequiredUpdateBloc>().add(
      const RequiredUpdateSafeMomentReached(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RequiredUpdateBloc, RequiredUpdateState>(
      listener: (_, state) => _applyStatus(state.status),
      builder: (_, state) => state.status == RequiredUpdateStatus.blocking
          ? RequiredUpdateScreen(hasUpdate: state.hasUpdate)
          : widget.child,
    );
  }
}
