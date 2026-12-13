// ABOUTME: Self-contained Cashu wallet hub screen (/wallet).
// ABOUTME: Uses BLoC + divine_ui components; tree-shaken out unless compiled in.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/wallet/bloc/wallet_bloc.dart';
import 'package:openvine/features/wallet/wallet_payment_failure_message.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/settings/settings_screen.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:wallet_repository/wallet_repository.dart';

/// Wallet hub screen (`/wallet`) showing Cashu balance, deposit/withdraw/token
/// actions, configured mints, and recent NIP-60 activity.
class WalletScreen extends ConsumerWidget {
  /// Creates a [WalletScreen].
  const WalletScreen({super.key});

  /// Canonical route path.
  static const String path = RoutePaths.wallet;

  /// Named GoRouter identifier.
  static const String routeName = 'wallet';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(walletRepositoryProvider);
    return BlocProvider<WalletBloc>(
      key: ValueKey<Object>(repository),
      create: (_) =>
          WalletBloc(walletRepository: repository)..add(const WalletStarted()),
      child: const WalletView(),
    );
  }
}

/// Pure BLoC-driven view for [WalletScreen], directly testable with a fake
/// [WalletRepository].
@visibleForTesting
class WalletView extends StatelessWidget {
  /// Creates a [WalletView].
  const WalletView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;

    return BlocConsumer<WalletBloc, WalletState>(
      listenWhen: (previous, current) =>
          current.feedback.hasMessage && previous.feedback != current.feedback,
      listener: (context, state) {
        final message = _feedbackMessage(context, state.feedback);
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(
            message,
            error: state.feedback.isError,
          ),
        );
        context.read<WalletBloc>().add(const WalletFeedbackCleared());
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: colors.background,
          appBar: DiVineAppBar(
            title: l10n.walletTitle,
            showBackButton: true,
            onBackPressed: () => context.safePop(fallback: SettingsScreen.path),
            customActions: [
              if (state.status == WalletViewStatus.ready)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: DivineIconButton(
                    icon: DivineIconName.arrowClockwise,
                    type: DivineIconButtonType.ghost,
                    size: DivineIconButtonSize.small,
                    semanticLabel: l10n.walletRefreshTooltip,
                    onPressed: state.isBusy
                        ? null
                        : () => context.read<WalletBloc>().add(
                            const WalletRefreshRequested(),
                          ),
                  ),
                ),
            ],
          ),
          body: switch (state.status) {
            WalletViewStatus.disabled => _CenteredNotice(
              message: l10n.walletDisabledMessage,
            ),
            WalletViewStatus.initial || WalletViewStatus.loading => Center(
              child: DivineCircularProgressIndicator(
                color: colors.accentBrand,
                semanticsLabel: l10n.walletTitle,
              ),
            ),
            WalletViewStatus.needsApproval => _ApprovalNeededBody(
              onRetry: () =>
                  context.read<WalletBloc>().add(const WalletStarted()),
            ),
            WalletViewStatus.ready => _WalletReadyBody(state: state),
          },
        );
      },
    );
  }

  String _feedbackMessage(BuildContext context, WalletFeedback feedback) {
    final l10n = context.l10n;
    return switch (feedback.kind) {
      WalletFeedbackKind.none => '',
      WalletFeedbackKind.depositClaimed => l10n.walletFeedbackDepositClaimed(
        feedback.amountSats,
      ),
      WalletFeedbackKind.depositPending => l10n.walletFeedbackDepositPending,
      WalletFeedbackKind.tokenRedeemed => l10n.walletFeedbackTokenRedeemed(
        feedback.amountSats,
      ),
      WalletFeedbackKind.tokenExported => l10n.walletFeedbackTokenExported(
        feedback.amountSats,
      ),
      WalletFeedbackKind.withdrawPaid => l10n.walletFeedbackWithdrawPaid(
        feedback.amountSats,
      ),
      WalletFeedbackKind.paymentPending => l10n.walletFeedbackWithdrawPending,
      WalletFeedbackKind.withdrawUncertain =>
        l10n.walletFeedbackWithdrawUncertain,
      WalletFeedbackKind.mintAdded => l10n.walletFeedbackMintAdded,
      WalletFeedbackKind.error => walletPaymentFailureMessage(
        l10n,
        feedback.failure,
      ),
    };
  }
}

class _CenteredNotice extends StatelessWidget {
  const _CenteredNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          style: VineTheme.bodyLargeFont(color: colors.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _ApprovalNeededBody extends StatelessWidget {
  const _ApprovalNeededBody({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            DivineIcon(
              icon: DivineIconName.lightning,
              size: 48,
              color: colors.accentBrand,
            ),
            Text(
              l10n.walletApprovalNeededTitle,
              style: VineTheme.headlineSmallFont(color: colors.onSurface),
              textAlign: TextAlign.center,
            ),
            Text(
              l10n.walletApprovalNeededBody,
              style: VineTheme.bodyMediumFont(color: colors.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            DivineButton(
              label: l10n.walletApprovalNeededAction,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletReadyBody extends StatelessWidget {
  const _WalletReadyBody({required this.state});

  final WalletState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final snapshot = state.snapshot;
    final bloc = context.read<WalletBloc>();
    // The balance card counts every bucket, so also list mints that hold
    // sats without being in the user's list, such as one a redeemed token
    // named.
    final mintsShown = <String>{
      ...snapshot.mints,
      for (final balance in snapshot.balances)
        if (balance.unit == 'sat' && balance.amount > 0) balance.mintUrl,
    };

    return RefreshIndicator(
      color: colors.accentBrand,
      onRefresh: () async {
        bloc.add(const WalletRefreshRequested());
        await bloc.stream.firstWhere((s) => !s.isBusy);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _BalanceCard(snapshot: snapshot, isBusy: state.isBusy),
          if (snapshot.unsettledOperationCount > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: VineTheme.accentOrange),
              ),
              child: Text(
                l10n.walletPendingRecoveryNotice,
                style: VineTheme.bodySmallFont(color: colors.onSurface),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: DivineButton(
                  label: l10n.walletDepositAction,
                  expanded: true,
                  size: DivineButtonSize.small,
                  onPressed: state.isBusy
                      ? null
                      : () => _showDepositSheet(context, bloc),
                ),
              ),
              Expanded(
                child: DivineButton(
                  label: l10n.walletWithdrawAction,
                  type: DivineButtonType.secondary,
                  expanded: true,
                  size: DivineButtonSize.small,
                  onPressed: state.isBusy
                      ? null
                      : () => _showWithdrawSheet(context, bloc),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: DivineButton(
                  label: l10n.walletReceiveTokenAction,
                  type: DivineButtonType.secondary,
                  expanded: true,
                  size: DivineButtonSize.small,
                  onPressed: state.isBusy
                      ? null
                      : () => _showRedeemSheet(context, bloc),
                ),
              ),
              Expanded(
                child: DivineButton(
                  label: l10n.walletSendTokenAction,
                  type: DivineButtonType.secondary,
                  expanded: true,
                  size: DivineButtonSize.small,
                  onPressed:
                      state.isBusy ||
                          snapshot.totalSats <= 0 ||
                          state.exportedToken != null
                      ? null
                      : () => _showExportSheet(context, bloc),
                ),
              ),
            ],
          ),
          if (state.activeDepositQuote != null) ...[
            const SizedBox(height: 16),
            _DepositQuoteCard(
              quote: state.activeDepositQuote!,
              isBusy: state.isBusy,
              onCheckPayment: () =>
                  bloc.add(const WalletDepositClaimRequested()),
              onDismiss: () => bloc.add(const WalletDepositDismissed()),
            ),
          ],
          if (state.exportedToken != null) ...[
            const SizedBox(height: 16),
            _ExportedTokenCard(
              token: state.exportedToken!,
              onCheckPayment: state.isBusy
                  ? null
                  : () => bloc.add(const WalletExportChecked()),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.walletMintsSectionTitle,
                style: VineTheme.titleMediumFont(color: colors.onSurface),
              ),
              DivineButton(
                label: l10n.walletAddMintAction,
                type: DivineButtonType.ghost,
                size: DivineButtonSize.small,
                onPressed: state.isBusy
                    ? null
                    : () => _showAddMintSheet(context, bloc),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (mintsShown.isEmpty)
            Text(
              l10n.walletNoMintsConfigured,
              style: VineTheme.bodyMediumFont(color: colors.onSurfaceVariant),
            )
          else
            ...mintsShown.map((mintUrl) {
              final mintBalance = snapshot.balances
                  .where((b) => b.mintUrl == mintUrl && b.unit == 'sat')
                  .fold<int>(0, (sum, b) => sum + b.amount);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        mintUrl,
                        style: VineTheme.bodyMediumFont(
                          color: colors.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.walletBalanceSats(mintBalance),
                      style: VineTheme.titleSmallFont(
                        color: colors.accentPositive,
                      ),
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 24),
          Text(
            l10n.walletHistorySectionTitle,
            style: VineTheme.titleMediumFont(color: colors.onSurface),
          ),
          const SizedBox(height: 8),
          if (state.history.isEmpty)
            Text(
              l10n.walletHistoryEmpty,
              style: VineTheme.bodyMediumFont(color: colors.onSurfaceVariant),
            )
          else
            ...state.history.map((entry) => _HistoryRow(entry: entry)),
        ],
      ),
    );
  }

  Future<void> _showDepositSheet(BuildContext context, WalletBloc bloc) async {
    final controller = TextEditingController(text: '1000');
    final l10n = context.l10n;
    await VineBottomSheet.show<void>(
      context: context,
      contentTitle: l10n.walletDepositTitle,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 16,
            children: [
              DivineTextField(
                controller: controller,
                labelText: l10n.walletAmountSatsLabel,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              DivineButton(
                label: l10n.walletCreateInvoiceAction,
                expanded: true,
                onPressed: () {
                  final amount = int.tryParse(controller.text.trim()) ?? 0;
                  if (amount <= 0) return;
                  Navigator.of(context).pop();
                  bloc.add(WalletDepositRequested(amountSats: amount));
                },
              ),
            ],
          ),
        ),
      ],
    );
    controller.dispose();
  }

  Future<void> _showWithdrawSheet(BuildContext context, WalletBloc bloc) async {
    final controller = TextEditingController();
    final l10n = context.l10n;
    await VineBottomSheet.show<void>(
      context: context,
      contentTitle: l10n.walletWithdrawTitle,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 16,
            children: [
              DivineTextField(
                controller: controller,
                labelText: l10n.walletInvoiceInputLabel,
                maxLines: 3,
              ),
              DivineButton(
                label: l10n.walletPayInvoiceAction,
                expanded: true,
                onPressed: () {
                  final bolt11 = controller.text.trim();
                  if (bolt11.isEmpty) return;
                  Navigator.of(context).pop();
                  bloc.add(WalletWithdrawInvoiceRequested(bolt11: bolt11));
                },
              ),
            ],
          ),
        ),
      ],
    );
    controller.dispose();
  }

  Future<void> _showRedeemSheet(BuildContext context, WalletBloc bloc) async {
    final controller = TextEditingController();
    final l10n = context.l10n;
    await VineBottomSheet.show<void>(
      context: context,
      contentTitle: l10n.walletReceiveTokenTitle,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 16,
            children: [
              DivineTextField(
                controller: controller,
                labelText: l10n.walletTokenInputLabel,
                maxLines: 4,
              ),
              DivineButton(
                label: l10n.walletRedeemAction,
                expanded: true,
                onPressed: () {
                  final token = controller.text.trim();
                  if (token.isEmpty) return;
                  Navigator.of(context).pop();
                  bloc.add(WalletRedeemTokenRequested(token));
                },
              ),
            ],
          ),
        ),
      ],
    );
    controller.dispose();
  }

  Future<void> _showExportSheet(BuildContext context, WalletBloc bloc) async {
    final controller = TextEditingController(text: '100');
    final l10n = context.l10n;
    await VineBottomSheet.show<void>(
      context: context,
      contentTitle: l10n.walletSendTokenTitle,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 16,
            children: [
              DivineTextField(
                controller: controller,
                labelText: l10n.walletAmountSatsLabel,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              DivineButton(
                label: l10n.walletExportTokenAction,
                expanded: true,
                onPressed: () {
                  final amount = int.tryParse(controller.text.trim()) ?? 0;
                  if (amount <= 0) return;
                  Navigator.of(context).pop();
                  bloc.add(WalletExportTokenRequested(amountSats: amount));
                },
              ),
            ],
          ),
        ),
      ],
    );
    controller.dispose();
  }

  Future<void> _showAddMintSheet(BuildContext context, WalletBloc bloc) async {
    final controller = TextEditingController();
    final l10n = context.l10n;
    await VineBottomSheet.show<void>(
      context: context,
      contentTitle: l10n.walletAddMintTitle,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 16,
            children: [
              DivineTextField(
                controller: controller,
                labelText: l10n.walletMintUrlLabel,
                keyboardType: TextInputType.url,
              ),
              DivineButton(
                label: l10n.walletAddMintAction,
                expanded: true,
                onPressed: () {
                  final url = controller.text.trim();
                  if (url.isEmpty) return;
                  Navigator.of(context).pop();
                  bloc.add(WalletAddMintRequested(url));
                },
              ),
            ],
          ),
        ),
      ],
    );
    controller.dispose();
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.snapshot, required this.isBusy});

  final WalletSnapshot snapshot;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final lightningAddress = snapshot.lightningAddress;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineMuted),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Row(
            children: [
              DivineIcon(
                icon: DivineIconName.lightning,
                color: colors.accentBrand,
              ),
              const SizedBox(width: 8),
              Text(
                l10n.walletTitle,
                style: VineTheme.titleSmallFont(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              if (isBusy)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: DivineCircularProgressIndicator(
                    strokeWidth: 2,
                    color: colors.accentBrand,
                  ),
                ),
            ],
          ),
          Text(
            l10n.walletBalanceSats(snapshot.totalSats),
            style: VineTheme.headlineLargeFont(color: colors.onSurface),
          ),
          if (lightningAddress != null && lightningAddress.isNotEmpty)
            InkWell(
              onTap: () {
                unawaited(
                  Clipboard.setData(ClipboardData(text: lightningAddress)),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  DivineSnackbarContainer.snackBar(
                    l10n.walletLightningAddressCopied,
                  ),
                );
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Flexible(
                      child: Text(
                        lightningAddress,
                        style: VineTheme.bodySmallFont(
                          color: colors.accentPositive,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DivineIcon(
                      icon: DivineIconName.copySimple,
                      size: 16,
                      color: colors.accentPositive,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DepositQuoteCard extends StatelessWidget {
  const _DepositQuoteCard({
    required this.quote,
    required this.isBusy,
    required this.onCheckPayment,
    required this.onDismiss,
  });

  final DepositQuote quote;
  final bool isBusy;
  final VoidCallback onCheckPayment;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineMuted),
      ),
      child: Column(
        spacing: 12,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.walletInvoiceReadyTitle,
                style: VineTheme.titleMediumFont(color: colors.onSurface),
              ),
              Text(
                l10n.walletBalanceSats(quote.amountSats),
                style: VineTheme.titleSmallFont(color: colors.accentPositive),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: VineTheme.whiteText,
              borderRadius: BorderRadius.circular(12),
            ),
            child: QrImageView(
              data: quote.bolt11,
              size: 180,
            ),
          ),
          SelectableText(
            quote.bolt11,
            maxLines: 2,
            style: VineTheme.bodySmallFont(color: colors.onSurfaceVariant),
          ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: DivineButton(
                  label: l10n.walletCopyInvoiceAction,
                  type: DivineButtonType.secondary,
                  expanded: true,
                  size: DivineButtonSize.small,
                  onPressed: () {
                    unawaited(
                      Clipboard.setData(ClipboardData(text: quote.bolt11)),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      DivineSnackbarContainer.snackBar(
                        l10n.walletInvoiceCopied,
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                child: DivineButton(
                  label: l10n.walletCheckPaymentAction,
                  expanded: true,
                  size: DivineButtonSize.small,
                  onPressed: isBusy ? null : onCheckPayment,
                ),
              ),
            ],
          ),
          DivineButton(
            label: l10n.walletDismissAction,
            type: DivineButtonType.ghost,
            size: DivineButtonSize.small,
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

class _ExportedTokenCard extends StatelessWidget {
  const _ExportedTokenCard({required this.token, required this.onCheckPayment});

  final String token;
  final VoidCallback? onCheckPayment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineMuted),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(
            l10n.walletExportedTokenTitle,
            style: VineTheme.titleMediumFont(color: colors.onSurface),
          ),
          SelectableText(
            token,
            maxLines: 4,
            style: VineTheme.bodySmallFont(color: colors.onSurfaceVariant),
          ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: DivineButton(
                  label: l10n.walletCopyTokenAction,
                  expanded: true,
                  size: DivineButtonSize.small,
                  onPressed: () async {
                    String message;
                    try {
                      await Clipboard.setData(ClipboardData(text: token));
                      message = l10n.walletTokenCopied;
                    } on PlatformException {
                      message = l10n.walletGenericError;
                    }
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      DivineSnackbarContainer.snackBar(message),
                    );
                  },
                ),
              ),
              Expanded(
                child: DivineButton(
                  label: l10n.walletCheckPaymentAction,
                  type: DivineButtonType.secondary,
                  expanded: true,
                  size: DivineButtonSize.small,
                  onPressed: onCheckPayment,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry});

  final WalletHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final isIncoming = entry.direction == WalletHistoryDirection.incoming;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          DivineIcon(
            icon: isIncoming
                ? DivineIconName.arrowDownLeft
                : DivineIconName.arrowUpRight,
            color: isIncoming ? colors.accentPositive : colors.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isIncoming ? l10n.walletHistoryReceived : l10n.walletHistorySent,
              style: VineTheme.bodyMediumFont(color: colors.onSurface),
            ),
          ),
          Text(
            '${isIncoming ? '+' : '-'}${l10n.walletBalanceSats(entry.amount)}',
            style: VineTheme.titleSmallFont(
              color: isIncoming ? colors.accentPositive : colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
