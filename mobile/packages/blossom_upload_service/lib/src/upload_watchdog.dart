// ABOUTME: Bounds in-process transfers and cancels stalled network requests.

import 'dart:async';

import 'package:dio/dio.dart';

/// Gives an in-process upload a shorter inactivity budget within its absolute
/// deadline. The native background transfer must never run under this timer.
///
/// [cancelToken] is the token handed to [transfer], so a caller that keeps it
/// can stop the transfer too.
Future<T> watchUpload<T>({
  required Duration deadline,
  required T Function() stalled,
  required Future<T> Function(
    CancelToken token,
    void Function(double) progress,
    void Function() restart,
  )
  transfer,
  CancelToken? cancelToken,
}) async {
  const inactivity = Duration(seconds: 90);
  final token = cancelToken ?? CancelToken();
  final timeout = Completer<T>();
  Timer? idle;
  var finished = false;
  var furthest = -1.0;

  void progress(double value) {
    if (finished || token.isCancelled || value <= furthest) return;
    furthest = value;
    idle?.cancel();
    idle = Timer(inactivity, () {
      timeout.complete(stalled());
      token.cancel('Upload stopped advancing');
    });
  }

  // Progress fractions start over on each server and legacy fallback.
  void restart() {
    furthest = -1;
    progress(0);
  }

  final limit = Timer(deadline, () {
    timeout.completeError(
      TimeoutException('Upload deadline exceeded', deadline),
    );
    token.cancel('Upload deadline exceeded');
  });
  try {
    progress(0);
    return await Future.any([
      timeout.future,
      transfer(token, progress, restart),
    ]);
  } finally {
    finished = true;
    idle?.cancel();
    limit.cancel();
  }
}
