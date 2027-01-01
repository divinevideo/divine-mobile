// ABOUTME: Runs a change that rebuilds widgets once they can take it in, for
// ABOUTME: callers the navigator may reach in the middle of a build.

import 'package:flutter/scheduler.dart';

/// Runs [change] now, or after the current frame while that is being built.
///
/// The navigator starts and ends routes while it builds too, when nothing may
/// be marked for a rebuild.
void whenWidgetsUnlocked(VoidCallback change) {
  final scheduler = SchedulerBinding.instance;
  if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
    scheduler.addPostFrameCallback((_) => change());
  } else {
    change();
  }
}
