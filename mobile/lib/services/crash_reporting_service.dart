// ABOUTME: Crash reporting service for production error tracking
// ABOUTME: Uses Firebase Crashlytics to capture and report crashes from TestFlight/production

import 'dart:async';

import 'package:drift/drift.dart' show CouldNotRollBackException;
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/firebase_initialization.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/platform_support.dart';
import 'package:unified_logger/unified_logger.dart';

/// One call against Crashlytics, held until [CrashReportingService.initialize]
/// has decided whether Crashlytics exists.
typedef _CrashlyticsCall = Future<void> Function(
  FirebaseCrashlytics crashlytics,
);

/// Decides whether a non-fatal error handed to [CrashReportingService] is
/// another view of an incident the app has already reported and handled, and
/// therefore must not become a Crashlytics group of its own.
///
/// Returns `true` to drop the error. See [CrashReportingService.suppressWhen].
typedef CrashReportSuppression = bool Function(Object error);

class _NamedCrashReportSuppression {
  const _NamedCrashReportSuppression(this.name, this.claims);

  final String name;
  final CrashReportSuppression claims;
}

/// Whether Crashlytics can take a call right now.
enum _Readiness {
  /// [CrashReportingService.initialize] has not resolved; calls are held.
  pending,

  /// Crashlytics is up; calls are forwarded as they arrive.
  ready,

  /// Firebase is unsupported here or failed to initialize; nothing is
  /// forwarded, and non-fatal errors fall back to the unified log.
  unavailable,
}

/// Crash reporting service for production error tracking.
///
/// Nothing handed to this service is discarded silently (#8616). Until
/// [initialize] resolves, every call is held in order — the first
/// [pendingReportCapacity] of them — and replayed once Crashlytics is up, so
/// the breadcrumbs and non-fatal errors from the pre-init startup window still
/// reach the dashboard. A non-fatal error is also written to the unified log
/// at once, because that log is what a bug report carries and the process may
/// never reach [initialize]: a launch that fails closed before it, or an
/// isolate that never calls it. If Crashlytics turns out to be unavailable the
/// held calls are dropped with a count; from then on non-fatal errors go to
/// the unified log, while breadcrumbs and keys — which only mean anything
/// attached to a Crashlytics report — are dropped.
///
/// The one deliberate exception is a non-fatal error that echoes an incident
/// the app has already reported once and handled, which [suppressWhen] lets
/// the incident's owner claim (#7507).
class CrashReportingService implements DeduplicatingCrashReporter {
  /// [initializeFirebase] and [crashlytics] default to the real Firebase; tests
  /// inject stand-ins so the replay can be observed without a Firebase app.
  CrashReportingService({
    Future<void> Function() initializeFirebase =
        ensureDefaultFirebaseInitialized,
    FirebaseCrashlytics Function() crashlytics = _defaultCrashlytics,
  }) : _initializeFirebase = initializeFirebase,
       _crashlytics = crashlytics;

  /// How many calls are held before [initialize] resolves. The earliest are
  /// kept: in a startup error storm the first report is the root cause and the
  /// rest are its cascade.
  static const int pendingReportCapacity = 32;

  static FirebaseCrashlytics _defaultCrashlytics() =>
      FirebaseCrashlytics.instance;

  final Future<void> Function() _initializeFirebase;
  final FirebaseCrashlytics Function() _crashlytics;

  _Readiness _readiness = _Readiness.pending;
  final List<_CrashlyticsCall> _pending = [];
  int _overflowed = 0;
  final List<_NamedCrashReportSuppression> _suppressions = [];

  /// Stops forwarding non-fatal errors that [isSuppressed] claims.
  ///
  /// This is the one funnel every sink drains into — the uncaught-zone
  /// handler, `DivineBlocObserver`, and every service that holds the
  /// `CrashReporter` port — so a suppression registered here covers all of
  /// them at once, and no future call site can reintroduce the duplicate by
  /// forgetting a check. It is a registration rather than a constructor
  /// argument because the incident owner is built later than this service:
  /// the zone guard needs the reporter before `SharedPreferences` exists,
  /// while the database corruption service needs `SharedPreferences`.
  ///
  /// The owner must have reported the incident itself, once, before its
  /// suppression starts claiming echoes — otherwise the dashboard loses the
  /// incident along with the noise. `DatabaseCorruptionService` is the
  /// reference implementation (#7507). Global breadcrumbs and custom keys are
  /// never suppressed. Report-specific keys passed to
  /// [recordErrorWithCustomKeys] follow their report's suppression decision.
  void suppressWhen({
    required String name,
    required CrashReportSuppression isSuppressed,
  }) {
    _suppressions.add(_NamedCrashReportSuppression(name, isSuppressed));
  }

  /// Initialize crash reporting (Firebase Crashlytics)
  Future<void> initialize() async {
    if (_readiness != _Readiness.pending) return;

    // Only Android, iOS and macOS have a real Firebase project; see
    // isFirebaseSupported.
    if (!isFirebaseSupported) {
      _giveUp('Firebase is not supported on this platform');
      return;
    }

    try {
      await _initializeFirebase();
      final crashlytics = _crashlytics();

      // Pass all uncaught errors from the framework to Crashlytics
      FlutterError.onError = (errorDetails) {
        // Log locally first
        Log.error(
          'Flutter framework error: ${errorDetails.exception}',
          name: 'CrashReporting',
        );

        // Send to Crashlytics, without any secret the exception quotes.
        final redacted = _withoutSecrets(errorDetails.exception);
        runDetached(
          identical(redacted, errorDetails.exception)
              ? crashlytics.recordFlutterFatalError(errorDetails)
              : crashlytics.recordError(
                  redacted,
                  errorDetails.stack,
                  information: _informationOf(errorDetails),
                  fatal: true,
                ),
          'record a fatal Flutter framework error',
          logName: 'CrashReporting',
          category: LogCategory.system,
        );
      };

      // Pass all uncaught asynchronous errors to Crashlytics
      PlatformDispatcher.instance.onError = (error, stack) {
        // Log locally first
        Log.error('Async error: $error', name: 'CrashReporting');

        // Send to Crashlytics
        runDetached(
          crashlytics.recordError(_withoutSecrets(error), stack, fatal: true),
          'record a fatal asynchronous error',
          logName: 'CrashReporting',
          category: LogCategory.system,
        );
        return true;
      };

      // Set custom keys for debugging
      await crashlytics.setCustomKey(
        'environment',
        const String.fromEnvironment('ENVIRONMENT', defaultValue: 'production'),
      );
      await crashlytics.setCustomKey(
        'build_mode',
        kDebugMode ? 'debug' : 'release',
      );

      // Enable crash collection for release builds only (TestFlight, production)
      // Disabled in debug mode to avoid flooding dashboard with dev errors
      const enableCollection = !kDebugMode;
      Log.debug(
        '🔥 CRASHLYTICS: kDebugMode=$kDebugMode, enabling collection=$enableCollection',
        name: 'CrashReportingService',
        category: LogCategory.system,
      );
      await crashlytics.setCrashlyticsCollectionEnabled(enableCollection);

      // Verify it's actually enabled
      final isEnabled = crashlytics.isCrashlyticsCollectionEnabled;
      Log.debug(
        '🔥 CRASHLYTICS: Collection enabled check = $isEnabled',
        name: 'CrashReportingService',
        category: LogCategory.system,
      );

      _readiness = _Readiness.ready;
      await _replayPending();

      // Log a breadcrumb to prove connection works (visible in Crashlytics logs)
      if (isEnabled) {
        await crashlytics.log(
          'App started: kDebugMode=$kDebugMode, collection=$isEnabled',
        );
      }

      Log.info(
        'Crash reporting initialized: kDebugMode=$kDebugMode, enabled=$isEnabled',
        name: 'CrashReporting',
      );
    } catch (e) {
      final becameReady = _readiness == _Readiness.ready;
      Log.error(
        becameReady
            ? 'Crash reporting initialized, but completion logging failed: $e'
            : 'Failed to initialize crash reporting: $e',
        name: 'CrashReporting',
      );
      // Don't throw - app should continue even if crash reporting fails
      if (!becameReady) {
        _giveUp('Crashlytics failed to initialize');
      }
    }
  }

  /// Marks Crashlytics unusable for the rest of the process and drops what was
  /// held for it. Non-fatal errors among the held calls are already in the
  /// unified log, so only the count is worth a line.
  void _giveUp(String why) {
    _readiness = _Readiness.unavailable;
    final held = _pending.length + _overflowed;
    _pending.clear();
    _overflowed = 0;
    if (held == 0) return;
    Log.warning(
      '$why; $held Crashlytics call(s) made before initialization were not '
      'forwarded',
      name: 'CrashReporting',
    );
  }

  /// Replays the held calls now that Crashlytics is up.
  Future<void> _replayPending() async {
    final held = List<_CrashlyticsCall>.of(_pending);
    _pending.clear();
    // Started in one synchronous pass so the platform-channel messages keep
    // their original order ahead of any call that arrives while they settle.
    await Future.wait([
      for (final call in held) _forward(call, what: 'replay a held call'),
    ]);
    if (_overflowed == 0) return;
    Log.warning(
      'Startup buffer overflowed: $_overflowed Crashlytics call(s) made before '
      'initialization were not forwarded',
      name: 'CrashReporting',
    );
    _overflowed = 0;
  }

  /// Forwards, holds, or drops [call] depending on readiness.
  Future<void> _dispatch(_CrashlyticsCall call, {required String what}) async {
    switch (_readiness) {
      case _Readiness.ready:
        await _forward(call, what: what);
      case _Readiness.pending:
        _hold(call);
      case _Readiness.unavailable:
        // Crashlytics is unavailable; recordError has already used its local
        // fallback, while calls that only annotate Crashlytics can be dropped.
        break;
    }
  }

  void _hold(_CrashlyticsCall call) {
    if (_pending.length >= pendingReportCapacity) {
      _overflowed++;
      return;
    }
    _pending.add(call);
  }

  Future<void> _forward(_CrashlyticsCall call, {required String what}) async {
    try {
      await call(_crashlytics());
    } catch (e) {
      Log.error('Failed to $what in Crashlytics: $e', name: 'CrashReporting');
    }
  }

  /// Log a non-fatal error to Crashlytics.
  ///
  /// Written to the unified log as well whenever Crashlytics cannot take it
  /// right now, so a bug report carries it even if the process never gets to
  /// [initialize].
  ///
  /// An error a registered [suppressWhen] filter claims is not forwarded at
  /// all. That is the one deliberate drop in this service: the incident it
  /// echoes was reported once by the filter's owner, which is also where the
  /// unified log says the echoes are being dropped.
  @override
  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    String? reason,
  }) => _recordError(exception, stack, reason: reason);

  /// Records a non-fatal after attaching the report-specific [customKeys].
  ///
  /// Suppression is evaluated before the keys are dispatched, so an incident
  /// echo cannot overwrite session-wide Crashlytics keys for reports that are
  /// actually forwarded.
  Future<void> recordErrorWithCustomKeys(
    Object exception,
    StackTrace? stack, {
    required Map<String, Object> customKeys,
    String? reason,
  }) => _recordError(
    exception,
    stack,
    reason: reason,
    customKeys: customKeys,
  );

  /// Records a framework error the app recovers from as a non-fatal, together
  /// with [appState].
  ///
  /// The two go out in one call. A [log] call beside the report would not do:
  /// Android runs each call on a thread pool, in no fixed order.
  ///
  /// What the framework collected about the error is left out, because it can
  /// quote what the app was working on. A failed local image names its file.
  Future<void> recordRecoveredFlutterError(
    FlutterErrorDetails details, {
    required String reason,
    required String appState,
  }) => _recordError(
    details.exception,
    details.stack,
    reason: reason,
    information: [redactLogSecrets(appState)],
  );

  static List<String> _informationOf(FlutterErrorDetails details) => [
    for (final node in details.informationCollector?.call() ?? const [])
      redactLogSecrets('$node'),
  ];

  Future<void> _recordError(
    Object? exception,
    StackTrace? stack, {
    String? reason,
    List<String> information = const [],
    Map<String, Object> customKeys = const {},
  }) {
    final suppression = exception == null
        ? null
        : _suppressionClaiming(exception);
    if (suppression != null) {
      Log.debug(
        'Non-fatal error not forwarded by suppression "$suppression": it '
        'echoes an incident already reported'
        '${reason == null ? '' : ' ($reason)'}',
        name: 'CrashReporting',
      );
      return Future<void>.value();
    }
    if (_readiness != _Readiness.ready) {
      final fate = _readiness == _Readiness.pending
          ? 'held until Crashlytics initializes'
          : 'not forwarded because Crashlytics is unavailable';
      Log.error(
        'Non-fatal error $fate${reason == null ? '' : ': $reason'}',
        name: 'CrashReporting',
        error: exception,
        stackTrace: stack,
      );
    }
    for (final entry in customKeys.entries) {
      unawaited(setCustomKey(entry.key, entry.value));
    }
    final safeException = exception == null ? null : _withoutSecrets(exception);
    final safeReason = reason == null ? null : redactLogSecrets(reason);
    return _dispatch(
      (crashlytics) => crashlytics.recordError(
        safeException,
        stack,
        reason: safeReason,
        information: information,
      ),
      what: 'record error',
    );
  }

  String? _suppressionClaiming(Object error) {
    for (final suppression in _suppressions) {
      try {
        if (suppression.claims(error)) return suppression.name;
      } on Object catch (failure, stackTrace) {
        Log.error(
          'Suppression "${suppression.name}" failed; forwarding the original '
          'non-fatal error.',
          name: 'CrashReporting',
          error: failure,
          stackTrace: stackTrace,
        );
      }
    }
    return null;
  }

  /// Log a custom message to Crashlytics
  @override
  void log(String message) {
    unawaited(
      _dispatch(
        (crashlytics) => crashlytics.log(redactLogSecrets(message)),
        what: 'log message',
      ),
    );
  }

  /// Set user identifier for crash reports
  Future<void> setUserId(String? userId) => _dispatch(
    (crashlytics) => crashlytics.setUserIdentifier(userId ?? ''),
    what: 'set user ID',
  );

  /// Add custom key-value pair to crash reports
  @override
  Future<void> setCustomKey(String key, dynamic value) => _dispatch(
    (crashlytics) => crashlytics.setCustomKey(key, value as Object),
    what: 'set custom key',
  );

  // Serialize writes to a gauge, including calls replayed after initialize.
  // The platform operation must succeed before its comparison value is cached.
  final _acceptedCustomKeyValues = <String, Object>{};
  final _customKeyWrites = <String, Future<void>>{};

  @override
  Future<void> setCustomKeyIfChanged(
    String key,
    Object value, {
    required Object comparisonValue,
  }) => _dispatch((crashlytics) async {
    final previous = _customKeyWrites[key];
    final write = () async {
      if (previous != null) await previous;
      if (_acceptedCustomKeyValues[key] == comparisonValue) return;
      try {
        await crashlytics.setCustomKey(key, value);
        _acceptedCustomKeyValues[key] = comparisonValue;
      } catch (error) {
        Log.error(
          'Failed to set custom key in Crashlytics: $error',
          name: 'CrashReporting',
        );
      }
    }();
    _customKeyWrites[key] = write;
    try {
      await write;
    } finally {
      if (identical(_customKeyWrites[key], write)) {
        final _ = _customKeyWrites.remove(key);
      }
    }
  }, what: 'set custom key');

  /// Log initialization step for debugging startup crashes
  void logInitializationStep(String step) {
    log('[INIT] $step');
    Log.info('Initialization: $step', name: 'CrashReporting');
  }
}

/// [error], or a stand-in with the same diagnostics and the log sink's
/// redactions applied.
///
/// Crashlytics reports an error by its `toString`, and a database error quotes
/// every value its statement bound, so a failed DM write would otherwise send
/// the message text and its pubkeys to a third party (#12017).
Object _withoutSecrets(Object error) {
  // Redact each part separately so a rollback statement's parameters do not
  // truncate the cause or the stack where the original failure occurred.
  if (error case CouldNotRollBackException(
    :final cause,
    :final originalStackTrace,
    :final exception,
  )) {
    final safeCause = _withoutSecrets(cause);
    final safeException = _withoutSecrets(exception);
    final stackText = originalStackTrace.toString();
    final safeStackText = redactLogSecrets(stackText);
    if (identical(safeCause, cause) &&
        identical(safeException, exception) &&
        safeStackText == stackText) {
      return error;
    }
    return CouldNotRollBackException(
      safeCause,
      StackTrace.fromString(safeStackText),
      safeException,
    );
  }
  final text = error.toString();
  final redacted = redactLogSecrets(text);
  return redacted == text ? error : _RedactedReportError(redacted);
}

/// An error whose text had a secret removed before it was reported.
class _RedactedReportError implements Exception {
  const _RedactedReportError(this._text);

  final String _text;

  @override
  String toString() => _text;
}
