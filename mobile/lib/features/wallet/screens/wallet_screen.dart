// ABOUTME: Self-contained Cashu wallet hub screen (/wallet).
// ABOUTME: Uses BLoC + divine_ui components; tree-shaken out unless compiled in.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/wallet/bloc/wallet_bloc.dart';
import 'package:openvine/features/wallet/copy_wallet_value.dart';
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
    final isWithdrawOnly =
        ref.watch(walletAccessModeProvider) == WalletAccessMode.withdrawOnly;
    return BlocProvider<WalletBloc>(
      key: ValueKey<(Object, bool)>((repository, isWithdrawOnly)),
      create: (_) => WalletBloc(
        walletRepository: repository,
        isWithdrawOnly: isWithdrawOnly,
      )..add(const WalletStarted()),
      child: WalletView(
        onUserRefresh: isWithdrawOnly
            ? () => retryWalletReceiveEndpointRetractionInteractively(
                ProviderScope.containerOf(context, listen: false),
              )
            : null,
      ),
    );
  }
}

/// Pure BLoC-driven view for [WalletScreen], directly testable with a fake
/// [WalletRepository].
@visibleForTesting
class WalletView extends StatelessWidget {
  /// Creates a [WalletView].
  const WalletView({this.onUserRefresh, super.key});

  /// Optional callback invoked when the user explicitly triggers a refresh
  /// (used in withdraw-only mode to allow interactive retraction retries).
  final VoidCallback? onUserRefresh;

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
                        : () {
                            onUserRefresh?.call();
                            context.read<WalletBloc>().add(
                              const WalletRefreshRequested(),
                            );
                          },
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
            WalletViewStatus.ready => _WalletReadyBody(
              state: state,
              onUserRefresh: onUserRefresh,
            ),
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
  const _WalletReadyBody({required this.state, this.onUserRefresh});

  final WalletState state;
  final VoidCallback? onUserRefresh;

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
        onUserRefresh?.call();
        bloc.add(const WalletRefreshRequested());
        await bloc.stream.firstWhere((s) => !s.isBusy);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _BalanceCard(snapshot: snapshot, isBusy: state.isBusy),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l10n.walletCustodyDisclosure,
              style: VineTheme.bodySmallFont(color: colors.onSurfaceVariant),
            ),
          ),
          if (state.isWithdrawOnly) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: VineTheme.accentOrange),
              ),
              child: Text(
                l10n.walletWithdrawOnlyNotice,
                style: VineTheme.bodySmallFont(color: colors.onSurface),
              ),
            ),
          ],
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
          if (state.isWithdrawOnly)
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: DivineButton(
                    label: l10n.walletWithdrawAction,
                    expanded: true,
                    size: DivineButtonSize.small,
                    onPressed: state.isBusy
                        ? null
                        : () => _showWithdrawSheet(context, bloc),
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
            )
          else ...[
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
          ],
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
              onTakeBack: state.isBusy
                  ? null
                  : () => bloc.add(
                      WalletRedeemTokenRequested(state.exportedToken!),
                    ),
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
              if (!state.isWithdrawOnly)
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
              final host = mintHostForDisplay(mintUrl);
              final showFullUrl = mintUrl != 'https://$host' && mintUrl != host;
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            host,
                            style: VineTheme.bodyMediumFont(
                              color: colors.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (showFullUrl)
                            Text(
                              mintUrl,
                              style: VineTheme.bodySmallFont(
                                color: colors.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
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
                  bloc.addIfOpen(WalletDepositRequested(amountSats: amount));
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
    final l10n = context.l10n;
    bloc.addIfOpen(const WalletWithdrawPreviewCleared());
    await VineBottomSheet.show<void>(
      context: context,
      contentTitle: l10n.walletWithdrawTitle,
      children: [
        BlocProvider<WalletBloc>.value(
          value: bloc,
          child: const _WithdrawSheetContent(),
        ),
      ],
    );
    bloc.addIfOpen(const WalletWithdrawPreviewCleared());
  }

  Future<void> _showRedeemSheet(BuildContext context, WalletBloc bloc) async {
    final l10n = context.l10n;
    bloc.addIfOpen(const WalletRedeemPreviewCleared());
    await VineBottomSheet.show<void>(
      context: context,
      contentTitle: l10n.walletReceiveTokenTitle,
      children: [
        BlocProvider<WalletBloc>.value(
          value: bloc,
          child: const _RedeemSheetContent(),
        ),
      ],
    );
    bloc.addIfOpen(const WalletRedeemPreviewCleared());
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
                  bloc.addIfOpen(
                    WalletExportTokenRequested(amountSats: amount),
                  );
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
                  bloc.addIfOpen(WalletAddMintRequested(url));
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
            Semantics(
              container: true,
              button: true,
              child: InkWell(
                onTap: () => copyWalletValue(
                  context,
                  lightningAddress,
                  successMessage: l10n.walletLightningAddressCopied,
                ),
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
                      Semantics(
                        label: l10n.shareSheetCopy,
                        child: DivineIcon(
                          icon: DivineIconName.copySimple,
                          size: 16,
                          color: colors.accentPositive,
                        ),
                      ),
                    ],
                  ),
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
                  onPressed: () => copyWalletValue(
                    context,
                    quote.bolt11,
                    successMessage: l10n.walletInvoiceCopied,
                  ),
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
  const _ExportedTokenCard({
    required this.token,
    required this.onCheckPayment,
    required this.onTakeBack,
  });

  final String token;
  final VoidCallback? onCheckPayment;
  final VoidCallback? onTakeBack;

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
                  onPressed: () => copyWalletValue(
                    context,
                    token,
                    successMessage: l10n.walletTokenCopied,
                  ),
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
          DivineButton(
            label: l10n.walletTakeBackTokenAction,
            type: DivineButtonType.ghost,
            expanded: true,
            size: DivineButtonSize.small,
            onPressed: onTakeBack,
          ),
        ],
      ),
    );
  }
}

class _WithdrawSheetContent extends StatefulWidget {
  const _WithdrawSheetContent();

  @override
  State<_WithdrawSheetContent> createState() => _WithdrawSheetContentState();
}

class _WithdrawSheetContentState extends State<_WithdrawSheetContent> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<WalletBloc, WalletState>(
      builder: (context, state) {
        final bloc = context.read<WalletBloc>();
        final preview = state.pendingWithdrawPreview;
        return Padding(
          padding: const EdgeInsets.all(16),
          child: preview == null
              ? Column(
                  spacing: 16,
                  children: [
                    DivineTextField(
                      controller: _controller,
                      labelText: l10n.walletInvoiceInputLabel,
                      maxLines: 3,
                    ),
                    DivineButton(
                      label: l10n.walletReviewPaymentAction,
                      expanded: true,
                      onPressed: state.isBusy
                          ? null
                          : () {
                              final bolt11 = _controller.text.trim();
                              if (bolt11.isEmpty) return;
                              bloc.addIfOpen(
                                WalletWithdrawPreviewRequested(bolt11: bolt11),
                              );
                            },
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    _PreviewDetailRow(
                      label: l10n.walletPreviewAmountLabel,
                      value: l10n.walletBalanceSats(preview.amountSats),
                    ),
                    _PreviewDetailRow(
                      label: l10n.walletWithdrawFeeReserveLabel,
                      value: l10n.walletBalanceSats(preview.feeReserveSats),
                    ),
                    _PreviewDetailRow(
                      label: l10n.walletPreviewMintLabel,
                      value: preview.mintHost,
                    ),
                    const SizedBox(height: 4),
                    DivineButton(
                      label: l10n.walletPayInvoiceAction,
                      expanded: true,
                      onPressed: state.isBusy
                          ? null
                          : () {
                              Navigator.of(context).pop();
                              bloc.addIfOpen(
                                WalletWithdrawInvoiceRequested(
                                  bolt11: preview.bolt11,
                                  mintUrl: preview.mintUrl,
                                ),
                              );
                            },
                    ),
                    DivineButton(
                      label: l10n.walletEditInputAction,
                      type: DivineButtonType.ghost,
                      expanded: true,
                      onPressed: state.isBusy
                          ? null
                          : () => bloc.addIfOpen(
                              const WalletWithdrawPreviewCleared(),
                            ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _RedeemSheetContent extends StatefulWidget {
  const _RedeemSheetContent();

  @override
  State<_RedeemSheetContent> createState() => _RedeemSheetContentState();
}

class _RedeemSheetContentState extends State<_RedeemSheetContent> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    return BlocBuilder<WalletBloc, WalletState>(
      builder: (context, state) {
        final bloc = context.read<WalletBloc>();
        final preview = state.pendingRedeemPreview;
        return Padding(
          padding: const EdgeInsets.all(16),
          child: preview == null
              ? Column(
                  spacing: 16,
                  children: [
                    DivineTextField(
                      controller: _controller,
                      labelText: l10n.walletTokenInputLabel,
                      maxLines: 4,
                    ),
                    DivineButton(
                      label: l10n.walletReviewTokenAction,
                      expanded: true,
                      onPressed: state.isBusy
                          ? null
                          : () {
                              final token = _controller.text.trim();
                              if (token.isEmpty) return;
                              bloc.addIfOpen(
                                WalletRedeemPreviewRequested(token),
                              );
                            },
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    _PreviewDetailRow(
                      label: l10n.walletPreviewAmountLabel,
                      value: l10n.walletBalanceSats(preview.amountSats),
                    ),
                    _PreviewDetailRow(
                      label: l10n.walletPreviewMintLabel,
                      value: preview.mintHost,
                    ),
                    if (!preview.isConfiguredMint)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainer,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: VineTheme.accentOrange),
                        ),
                        child: Text(
                          l10n.walletUnfamiliarMintWarning(preview.mintHost),
                          style: VineTheme.bodySmallFont(
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    DivineButton(
                      label: l10n.walletRedeemAction,
                      expanded: true,
                      onPressed: state.isBusy
                          ? null
                          : () {
                              Navigator.of(context).pop();
                              bloc.addIfOpen(
                                WalletRedeemTokenRequested(
                                  preview.encodedToken,
                                ),
                              );
                            },
                    ),
                    DivineButton(
                      label: l10n.walletEditInputAction,
                      type: DivineButtonType.ghost,
                      expanded: true,
                      onPressed: state.isBusy
                          ? null
                          : () => bloc.addIfOpen(
                              const WalletRedeemPreviewCleared(),
                            ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _PreviewDetailRow extends StatelessWidget {
  const _PreviewDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: VineTheme.bodyMediumFont(color: colors.onSurfaceVariant),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            style: VineTheme.titleSmallFont(color: colors.onSurface),
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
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
