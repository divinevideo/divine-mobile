// ABOUTME: Whether the user is in the middle of something that closing every
// ABOUTME: screen at once would interrupt or throw away.

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/blocs/codec_heavy_surface/codec_heavy_surface_cubit.dart';
import 'package:openvine/router/creation_session_guard.dart';
import 'package:openvine/services/video_editor/native_render_task_registry.dart';

/// Whether closing every screen of the app now would interrupt or throw away
/// something: a recording, an edit, an export, an upload, text being typed,
/// or a screen that does not want to be left.
///
/// [context] is above the app's navigator, and [router] drives it.
bool isAppWorkInProgress(BuildContext context, GoRouter router) =>
    hasCreationSessionInRouteStack(
      router.routerDelegate.currentConfiguration,
    ) ||
    context.read<CodecHeavySurfaceCubit>().state.isActive ||
    context.read<BackgroundPublishBloc>().state.hasUploadInProgress ||
    NativeRenderTaskRegistry.activeTaskIds.isNotEmpty ||
    _isTyping() ||
    _topRouteHoldsUser(router);

bool _isTyping() =>
    FocusManager.instance.primaryFocus?.context
        ?.findAncestorStateOfType<EditableTextState>() !=
    null;

/// Whether a dialog or sheet waits for the user, or the screen on top refuses
/// to be left, as screens do while they save or hold unsaved changes.
bool _topRouteHoldsUser(GoRouter router) {
  final navigator = router.routerDelegate.navigatorKey.currentState;
  if (navigator == null) return false;

  Route<dynamic>? top;
  // The way to read the top route: popUntil stops before popping anything.
  navigator.popUntil((route) {
    top = route;
    return true;
  });
  return top is PopupRoute ||
      top?.popDisposition == RoutePopDisposition.doNotPop;
}
