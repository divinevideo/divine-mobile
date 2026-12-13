// ABOUTME: Modal Zap bottom sheet (preset amounts, custom sats, inline deposit).
// ABOUTME: Handles paid, failed, pending, and uncertain outcomes safely.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/features/wallet/bloc/zap_sheet_cubit.dart';
import 'package:openvine/features/wallet/wallet_payment_failure_message.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:wallet_repository/wallet_repository.dart';

/// Presents the Zap bottom sheet for [target].
Future<void> showZapBottomSheet({
  required BuildContext context,
  required WalletRepository walletRepository,
  required ZapTarget target,
  String? recipientDisplayName,
}) {
  final l10n = context.l10n;
  final recipientName = recipientDisplayName?.trim();
  final title = (recipientName != null && recipientName.isNotEmpty)
      ? l10n.zapSheetTitle(recipientName)
      : l10n.zapSheetTitleFallback;

  return VineBottomSheet.show<void>(
    context: context,
    contentTitle: title,
    children: [
      BlocProvider<ZapSheetCubit>(
        create: (_) {
          final cubit = ZapSheetCubit(
            walletRepository: walletRepository,
            target: target,
          );
          unawaited(cubit.resumeZap());
          return cubit;
        },
        child: const ZapBottomSheetBody(),
      ),
    ],
  );
}

/// Content body of the Zap bottom sheet, directly testable via [BlocProvider].
@visibleForTesting
class ZapBottomSheetBody extends StatefulWidget {
  /// Creates a [ZapBottomSheetBody].
  const ZapBottomSheetBody({super.key});

  @override
  State<ZapBottomSheetBody> createState() => _ZapBottomSheetBodyState();
}

class _ZapBottomSheetBodyState extends State<ZapBottomSheetBody> {
  final _customAmountController = TextEditingController();
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _customAmountController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ZapSheetCubit, ZapSheetState>(
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: switch (state.phase) {
            ZapSheetPhase.checking => Center(
              child: DivineCircularProgressIndicator(
                semanticsLabel: context.l10n.walletPendingRecoveryNotice,
              ),
            ),
            ZapSheetPhase.sending => _SendingBody(state: state),
            ZapSheetPhase.depositing => _InlineDepositBody(state: state),
            ZapSheetPhase.result => _ResultBody(state: state),
            ZapSheetPhase.idle => _AmountSelectionBody(
              state: state,
              customAmountController: _customAmountController,
              commentController: _commentController,
            ),
          },
        );
      },
    );
  }
}

class _AmountSelectionBody extends StatelessWidget {
  const _AmountSelectionBody({
    required this.state,
    required this.customAmountController,
    required this.commentController,
  });

  final ZapSheetState state;
  final TextEditingController customAmountController;
  final TextEditingController commentController;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final cubit = context.read<ZapSheetCubit>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.walletTitle,
              style: VineTheme.bodyMediumFont(color: colors.onSurfaceVariant),
            ),
            Text(
              l10n.walletBalanceSats(state.snapshot.totalSats),
              style: VineTheme.titleMediumFont(color: colors.accentPositive),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kZapPresetAmountsSats.map((preset) {
            final selected = state.selectedAmountSats == preset;
            return DivineButton(
              label: l10n.walletBalanceSats(preset),
              type: selected
                  ? DivineButtonType.primary
                  : DivineButtonType.secondary,
              size: DivineButtonSize.small,
              onPressed: () {
                customAmountController.clear();
                cubit.selectAmount(preset);
              },
            );
          }).toList(),
        ),
        DivineTextField(
          controller: customAmountController,
          labelText: l10n.zapCustomAmountLabel,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (value) {
            final parsed = int.tryParse(value.trim());
            if (parsed != null && parsed > 0) {
              cubit.selectAmount(parsed);
            }
          },
        ),
        DivineTextField(
          controller: commentController,
          labelText: l10n.zapCommentLabel,
          onChanged: cubit.setComment,
        ),
        if (state.isWalletNotReady)
          Text(
            l10n.walletNotReadyError,
            style: VineTheme.bodySmallFont(color: VineTheme.accentOrange),
          )
        else if (state.hasError)
          Text(
            l10n.walletGenericError,
            style: VineTheme.bodySmallFont(color: VineTheme.accentOrange),
          ),
        if (!state.hasSufficientBalance) ...[
          Text(
            l10n.zapInsufficientBalance,
            style: VineTheme.bodySmallFont(color: colors.onSurfaceVariant),
          ),
          DivineButton(
            label: l10n.zapAddSatsAction,
            expanded: true,
            onPressed: () => unawaited(cubit.startInlineDeposit()),
          ),
        ] else
          DivineButton(
            label: l10n.zapSendButton(state.selectedAmountSats),
            leadingIcon: DivineIconName.lightning,
            expanded: true,
            onPressed: () => unawaited(cubit.sendZap()),
          ),
      ],
    );
  }
}

class _InlineDepositBody extends StatelessWidget {
  const _InlineDepositBody({required this.state});

  final ZapSheetState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final cubit = context.read<ZapSheetCubit>();
    final quote = state.depositQuote;

    if (quote == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: DivineCircularProgressIndicator(
            color: colors.accentBrand,
            semanticsLabel: l10n.walletDepositTitle,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          l10n.walletInvoiceReadyTitle,
          style: VineTheme.titleMediumFont(color: colors.onSurface),
          textAlign: TextAlign.center,
        ),
        Center(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: VineTheme.whiteText,
              borderRadius: BorderRadius.circular(12),
            ),
            child: QrImageView(
              data: quote.bolt11,
              size: 168,
            ),
          ),
        ),
        if (state.depositStillPending)
          Text(
            l10n.walletFeedbackDepositPending,
            style: VineTheme.bodySmallFont(color: VineTheme.accentOrange),
            textAlign: TextAlign.center,
          ),
        if (state.hasError)
          Text(
            l10n.walletGenericError,
            style: VineTheme.bodySmallFont(color: VineTheme.accentOrange),
            textAlign: TextAlign.center,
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
                    DivineSnackbarContainer.snackBar(l10n.walletInvoiceCopied),
                  );
                },
              ),
            ),
            Expanded(
              child: DivineButton(
                label: l10n.walletCheckPaymentAction,
                expanded: true,
                size: DivineButtonSize.small,
                onPressed: () => unawaited(cubit.checkInlineDeposit()),
              ),
            ),
          ],
        ),
        DivineButton(
          label: l10n.zapCancelAction,
          type: DivineButtonType.ghost,
          size: DivineButtonSize.small,
          onPressed: cubit.cancelInlineDeposit,
        ),
      ],
    );
  }
}

class _SendingBody extends StatelessWidget {
  const _SendingBody({required this.state});

  final ZapSheetState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          DivineCircularProgressIndicator(
            color: colors.accentBrand,
            semanticsLabel: l10n.zapSendingLabel,
          ),
          Text(
            l10n.zapSendingLabel,
            style: VineTheme.titleMediumFont(color: colors.onSurface),
          ),
        ],
      ),
    );
  }
}

class _ResultBody extends StatelessWidget {
  const _ResultBody({required this.state});

  final ZapSheetState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final result = state.lastResult;
    if (result == null) return const SizedBox.shrink();

    return switch (result.outcome) {
      PaymentOutcome.paid => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          DivineIcon(
            icon: DivineIconName.checkCircle,
            size: 48,
            color: colors.accentPositive,
          ),
          Text(
            l10n.zapSuccessTitle(result.amountSats),
            style: VineTheme.headlineSmallFont(color: colors.onSurface),
            textAlign: TextAlign.center,
          ),
          if (state.hasError) Text(l10n.walletGenericError),
          DivineButton(
            label: l10n.zapDoneAction,
            expanded: true,
            onPressed: () async {
              final acknowledged = await context
                  .read<ZapSheetCubit>()
                  .acknowledgePayment();
              if (acknowledged &&
                  context.mounted &&
                  ModalRoute.of(context)?.isCurrent == true) {
                Navigator.of(context).pop();
              }
            },
          ),
        ],
      ),
      PaymentOutcome.pending => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          const DivineIcon(
            icon: DivineIconName.clockCountdown,
            size: 48,
            color: VineTheme.accentOrange,
          ),
          Text(
            l10n.zapPendingTitle,
            style: VineTheme.headlineSmallFont(color: colors.onSurface),
            textAlign: TextAlign.center,
          ),
          DivineButton(
            label: l10n.zapDoneAction,
            expanded: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      PaymentOutcome.unknown => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          const DivineIcon(
            icon: DivineIconName.sealWarning,
            size: 48,
            color: VineTheme.accentOrange,
          ),
          Text(
            l10n.zapUncertainTitle,
            style: VineTheme.headlineSmallFont(color: colors.onSurface),
            textAlign: TextAlign.center,
          ),
          Text(
            l10n.zapUncertainBody,
            style: VineTheme.bodyMediumFont(color: colors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          DivineButton(
            label: l10n.zapDoneAction,
            expanded: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      PaymentOutcome.failed => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          const DivineIcon(
            icon: DivineIconName.sealWarning,
            size: 48,
            color: VineTheme.accentOrange,
          ),
          Text(
            l10n.zapFailedTitle,
            style: VineTheme.headlineSmallFont(color: colors.onSurface),
            textAlign: TextAlign.center,
          ),
          Text(
            walletPaymentFailureMessage(l10n, result.failure),
            style: VineTheme.bodyMediumFont(color: colors.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: DivineButton(
                  label: l10n.zapCancelAction,
                  type: DivineButtonType.secondary,
                  expanded: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                child: DivineButton(
                  label: l10n.zapRetryAction,
                  expanded: true,
                  onPressed: () =>
                      context.read<ZapSheetCubit>().retryFromFailure(),
                ),
              ),
            ],
          ),
        ],
      ),
    };
  }
}
