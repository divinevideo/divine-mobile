// ABOUTME: Per-feature Reportable `context:` constants for
// ABOUTME: ConfirmationPurchaseCubit, per .claude/rules/error_handling.md.

/// Stable `context:` identifiers for `Reportable(...)` wraps inside
/// `ConfirmationPurchaseCubit`.
abstract class ConfirmationPurchaseReportableSites {
  /// Unexpected failure while loading the store's Confirmation product.
  static const String loadProduct = 'loadProduct';

  /// Unexpected failure while buying Confirmation.
  static const String buy = 'buy';

  /// Unexpected failure while restoring purchases.
  static const String restore = 'restore';

  /// Unexpected failure delivered with a store or verification update.
  static const String purchaseUpdate = 'purchaseUpdate';
}
