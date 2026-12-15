// ABOUTME: Maps typed wallet payment failures to localized display messages.

import 'package:openvine/l10n/l10n.dart';
import 'package:wallet_repository/wallet_repository.dart';

/// Returns a localized payment failure message safe to show in the wallet UI.
String walletPaymentFailureMessage(
  AppLocalizations l10n,
  WalletPaymentFailure? failure,
) => switch (failure) {
  WalletPaymentFailure.insufficientBalance =>
    l10n.walletPaymentInsufficientBalance,
  WalletPaymentFailure.recipientUnavailable =>
    l10n.zapRecipientWalletUnavailable,
  WalletPaymentFailure.sendingDisabled => l10n.walletPaymentSendingDisabled,
  WalletPaymentFailure.invalidInput => l10n.walletPaymentInvalidInput,
  null => l10n.walletGenericError,
};
