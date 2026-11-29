// ABOUTME: Marker interface + wrapper + PII sanitizer used to gate Bloc errors
// ABOUTME: forwarded to Crashlytics. See .claude/rules/error_handling.md.

import 'package:openvine/utils/sensitive_uri_for_logs.dart';
import 'package:unified_logger/unified_logger.dart';

/// Marker interface signalling that an error is worth reporting to Crashlytics.
///
/// Errors that flow through `addError(error, st)` only reach the crash reporter
/// when they implement [ReportableError]. Default for an unmarked error is
/// "log locally, do not forward" — see the decision matrix in
/// `.claude/rules/error_handling.md`.
///
/// To opt an existing exception type in, declare
/// `class FooInvariantException implements ReportableError { … }`. To wrap a
/// foreign exception (e.g. a `StateError` raised by a third-party library) at
/// a specific call site, use [Reportable].
abstract interface class ReportableError implements Exception {}

/// Returns [error] in a form that is eligible for crash reporting.
///
/// The decision matrix in `.claude/rules/error_handling.md` treats explicit
/// [ReportableError]s and programming-invariant errors as reportable. All
/// other failures remain visible in the unified log without reaching the
/// crash reporter.
ReportableError? asReportableError(
  Object error, {
  required String context,
}) {
  if (error is ReportableError) return error;
  if (error is StateError || error is TypeError || error is RangeError) {
    return Reportable(error, context: context);
  }
  return null;
}

/// Wraps a foreign error so it can be forwarded to Crashlytics through a
/// `BlocObserver` filter without modifying the underlying exception type.
///
/// Use at the `addError` call site:
///
/// ```dart
/// } catch (e, stackTrace) {
///   addError(Reportable(e, context: '_publishLike'), stackTrace);
/// }
/// ```
///
/// [context] is a short identifier — usually the method name — that becomes
/// part of the Crashlytics report annotation so dashboards can distinguish
/// multiple call sites in the same bloc.
///
/// [toString] runs [sanitizeForCrashReport] over the inner error's
/// stringification *and* over [context] so `npub1…` / `nsec1…` identifiers
/// never reach the crash reporter, regardless of which call site produced the
/// error. [context] is sanitized too because callers build it from runtime
/// values — `runDetached` derives it from a caller-supplied description.
final class Reportable<T extends Object> implements ReportableError {
  const Reportable(this.error, {this.context});

  final T error;
  final String? context;

  T unwrap() => error;

  @override
  String toString() {
    final sanitized = sanitizeForCrashReport(error.toString());
    final rawContext = context;
    final ctx = rawContext == null ? null : sanitizeForCrashReport(rawContext);
    // Use the inner error's runtime type rather than the generic [T] —
    // most call sites live inside `catch (e, st)` blocks where `e` is
    // statically `Object`, so `T` would erase the actual inner type.
    final innerType = error.runtimeType;
    return ctx == null
        ? 'Reportable<$innerType>: $sanitized'
        : 'Reportable<$innerType>($ctx): $sanitized';
  }
}

final RegExp _npubPattern = RegExp('npub1[a-z0-9]+');
// Conservative email matcher: local-part of common chars then `@`, host with
// at least one `.`. Intentionally narrower than RFC 5322 — false negatives on
// exotic addresses are preferable to false positives on non-email strings.
final RegExp _emailPattern = RegExp(
  r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}',
);

/// Strips Nostr `npub1…` / `nsec1…` / `ncryptsec1…` identifiers and email
/// addresses from [input] before it is forwarded to a third-party crash
/// reporter.
///
/// Scope is intentionally narrow:
/// - Nostr: only `npub` (public-key bech32), which reads `npub1<redacted>`,
///   and the private keys `nsec` / `ncryptsec`, which read `[REDACTED]` via
///   the log sink's own [redactLogSecrets], as does the value of a DM push
///   ticket.
///   Other Nostr-format references (`note1`, `nevent1`, `nprofile1`) encode
///   event/profile pointers, not secrets, and removing them removes triage
///   value. Call sites that need to redact those should do so explicitly
///   before constructing the error message.
/// - Email: any RFC-5321-ish local@host.tld pattern. Replacement delegates to
///   [redactEmailForLogs] so log redaction and crash-report redaction stay in
///   lockstep.
String sanitizeForCrashReport(String input) {
  // The log sink's own redaction: private keys in any case, and the value of
  // every DM push ticket.
  return redactLogSecrets(input)
      .replaceAll(_npubPattern, 'npub1<redacted>')
      .replaceAllMapped(
        _emailPattern,
        // Reuse the log helper here so both redaction surfaces stay aligned.
        (match) => redactEmailForLogs(match.group(0)!),
      );
}
