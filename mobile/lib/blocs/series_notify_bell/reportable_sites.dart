// ABOUTME: Per-feature Reportable `context:` constants for
// ABOUTME: SeriesNotifyBellCubit. See .claude/rules/error_handling.md.

/// Stable `context:` identifiers for `Reportable(...)` wraps inside
/// `SeriesNotifyBellCubit`.
abstract class SeriesNotifyBellReportableSites {
  /// `toggle` generic-catch arm. `NotifySubscriptionsRepository` reports
  /// publish failures as a `failed` status rather than throwing, so anything
  /// reaching this arm is an invariant violation, not a network fault.
  static const String toggle = 'toggle';
}
