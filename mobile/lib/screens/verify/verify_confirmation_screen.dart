// ABOUTME: The Divine Confirmation purchase screen: the pitch, the store's
// ABOUTME: offer and its terms, and the states a purchase passes through.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/verify/confirmation_purchase_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/confirmation/confirmation_access_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/supporter_providers.dart';
import 'package:openvine/screens/verify/verify_screen.dart';
import 'package:openvine/widgets/subscription_terms.dart';

/// Sells Divine Confirmation, the paid tier that lets an account link others
/// by signing in.
///
/// Opened while the `confirmationSignIn` flag is on. It closes itself once
/// Divine accepts a purchase and the verifier confirms it, so a sign-in
/// waiting for approval behind it can go ahead.
class VerifyConfirmationPage extends ConsumerWidget {
  /// Creates a [VerifyConfirmationPage].
  const VerifyConfirmationPage({super.key});

  /// Route name used by GoRouter.
  static const routeName = 'verify-confirmation';

  /// Route path segment, a child of [VerifyPage.path].
  static const path = 'confirmation';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeBillingAvailable = ref.watch(
      supporterStoreBillingAvailableProvider,
    );
    final repository = ref.watch(supporterRepositoryProvider);
    final readAccess = ref.watch(confirmationAccessReaderProvider);
    final checkAccess = ref.watch(confirmationAccessCheckProvider);
    return BlocProvider(
      // An account change brings a new repository, reader and check.
      key: ValueKey((repository, readAccess, checkAccess)),
      create: (_) => ConfirmationPurchaseCubit(
        repository: repository,
        readConfirmationAccess: readAccess,
        checkConfirmationAccess: checkAccess,
      ),
      child: BlocListener<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
        // A restore or recheck can change access without completing checkout.
        listenWhen: (previous, current) => previous.access != current.access,
        listener: (_, _) => ref.invalidate(ownConfirmationAccessProvider),
        child: VerifyConfirmationView(
          storeBillingAvailable: storeBillingAvailable,
        ),
      ),
    );
  }
}

/// The Divine Confirmation screen's content. Starts the
/// [ConfirmationPurchaseCubit] above it when it mounts.
class VerifyConfirmationView extends StatefulWidget {
  /// Creates a [VerifyConfirmationView].
  const VerifyConfirmationView({
    required this.storeBillingAvailable,
    super.key,
  });

  /// Whether a store can bill this build. When false, the offer is replaced
  /// by a note, because no checkout can succeed here.
  final bool storeBillingAvailable;

  @override
  State<VerifyConfirmationView> createState() => _VerifyConfirmationViewState();
}

class _VerifyConfirmationViewState extends State<VerifyConfirmationView> {
  @override
  void initState() {
    super.initState();
    context.read<ConfirmationPurchaseCubit>().start(
      loadStore: widget.storeBillingAvailable,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocListener<ConfirmationPurchaseCubit, ConfirmationPurchaseState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == ConfirmationPurchaseStatus.success,
      listener: (context, _) {
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(l10n.verifyConfirmationPurchased),
        );
        context.safePop(fallback: VerifyPage.path);
      },
      child: Scaffold(
        appBar: DiVineAppBar(
          title: l10n.verifyConfirmationTitle,
          showBackButton: true,
          // safePop: a registered path can be entered cold with no back stack.
          onBackPressed: () => context.safePop(fallback: VerifyPage.path),
        ),
        backgroundColor: context.vineColors.surface,
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child:
                BlocBuilder<
                  ConfirmationPurchaseCubit,
                  ConfirmationPurchaseState
                >(
                  builder: (context, state) => ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const _Pitch(),
                      const SizedBox(height: 24),
                      if (state.inCheckout ||
                          state.status == ConfirmationPurchaseStatus.success)
                        _CheckoutNote(status: state.status),
                      _Offer(
                        state: state,
                        storeBillingAvailable: widget.storeBillingAvailable,
                      ),
                      if (state.failure case final failure?)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: _FailureBanner(failure: failure),
                        ),
                    ],
                  ),
                ),
          ),
        ),
      ),
    );
  }
}

class _Pitch extends StatelessWidget {
  const _Pitch();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DivineIcon(
          icon: DivineIconName.sealCheckFill,
          color: VineTheme.vineGreen,
          size: 48,
        ),
        const SizedBox(height: 12),
        Text(
          l10n.verifyConfirmationTitle,
          style: textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          l10n.verifyConfirmationHeroBody,
          style: textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Text(
          l10n.verifyConfirmationIncludedTitle,
          style: textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Row(
          spacing: 12,
          children: [
            const DivineIcon(
              icon: DivineIconName.check,
              color: VineTheme.vineGreen,
            ),
            Expanded(
              child: Text(
                l10n.verifyConfirmationIncludedCheckmark,
                style: textTheme.bodyLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          spacing: 12,
          children: [
            const DivineIcon(
              icon: DivineIconName.check,
              color: VineTheme.vineGreen,
            ),
            Expanded(
              child: Text(
                l10n.verifyConfirmationIncludedSignIn,
                style: textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// What can be done about Confirmation here: buy it, or why not.
class _Offer extends StatelessWidget {
  const _Offer({required this.state, required this.storeBillingAvailable});

  final ConfirmationPurchaseState state;
  final bool storeBillingAvailable;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    switch (state.status) {
      case ConfirmationPurchaseStatus.receivedNotActive:
        return _NotActiveYet(
          l10n.verifyConfirmationReceivedNotActive,
          isRechecking: state.isRechecking,
        );
      case ConfirmationPurchaseStatus.includedNotActive:
        return _NotActiveYet(
          l10n.verifyConfirmationIncludedNotActive,
          isRechecking: state.isRechecking,
        );
      default:
        break;
    }
    // A late "has" answer must not replace a checkout the store has open.
    if (state.hasConfirmation &&
        !state.inCheckout &&
        state.status != ConfirmationPurchaseStatus.success) {
      return const _AlreadyHave();
    }
    if (!storeBillingAvailable) {
      return _Note(l10n.verifyConfirmationStoreOnly);
    }
    if (state.status == ConfirmationPurchaseStatus.loading) {
      return _Note(l10n.supporterStoreChecking);
    }
    final cubit = context.read<ConfirmationPurchaseCubit>();
    final restore = DivineButton(
      type: DivineButtonType.link,
      label: l10n.supporterRestorePurchases,
      isLoading: state.status == ConfirmationPurchaseStatus.restoring,
      onPressed: state.canRestore ? cubit.restore : null,
    );
    // A failure says what to do itself.
    final restoreHint =
        (state.hasUnfinishedPurchase || state.hasUnclaimedPurchase) &&
            !state.inCheckout &&
            state.failure == null
        ? _Note(l10n.verifyConfirmationUnfinishedPurchase)
        : null;
    final product = state.product;
    if (product == null || state.hasUnclaimedPurchase) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (product == null) _Note(l10n.verifyConfirmationUnavailable),
          ?restoreHint,
          restore,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DivineButton(
          label: subscriptionTierLabel(l10n, product),
          expanded: true,
          // Wrap instead of cutting off the price on narrow screens.
          maxLines: 3,
          onPressed: state.canBuy ? cubit.buy : null,
        ),
        const SizedBox(height: 16),
        ?restoreHint,
        restore,
        const SubscriptionTerms(),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: Theme.of(context).textTheme.bodyMedium,
      textAlign: TextAlign.center,
    );
  }
}

/// Where an open checkout stands.
class _CheckoutNote extends StatelessWidget {
  const _CheckoutNote({required this.status});

  final ConfirmationPurchaseStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final message = switch (status) {
      ConfirmationPurchaseStatus.purchasing => l10n.supporterPreparingCheckout,
      ConfirmationPurchaseStatus.pending => l10n.supporterPurchasePending,
      _ => l10n.verifyConfirmationPurchaseConfirming,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        liveRegion: true,
        child: Column(
          spacing: 12,
          children: [
            if (status == ConfirmationPurchaseStatus.purchasing ||
                status == ConfirmationPurchaseStatus.confirming)
              const DivineCircularProgressIndicator(),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _AlreadyHave extends StatelessWidget {
  const _AlreadyHave();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: VineTheme.accentOrange.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            spacing: 12,
            children: [
              const DivineIcon(
                icon: DivineIconName.checkCircle,
                color: VineTheme.accentOrange,
              ),
              Expanded(
                child: Text(
                  l10n.verifyConfirmationAlreadyHave,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ],
          ),
        ),
        DivineButton(
          label: l10n.commonBack,
          expanded: true,
          onPressed: () => context.safePop(fallback: VerifyPage.path),
        ),
      ],
    );
  }
}

/// Divine Confirmation should be held but the verifier doesn't confirm it
/// yet. Offers no way to buy, so a Supporter or a fresh buyer isn't charged
/// again: only asking again, and the way back.
class _NotActiveYet extends StatelessWidget {
  const _NotActiveYet(this.message, {required this.isRechecking});

  final String message;
  final bool isRechecking;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Semantics(liveRegion: true, child: _Note(message)),
        DivineButton(
          label: context.l10n.profileSetupCheckAgain,
          expanded: true,
          isLoading: isRechecking,
          onPressed: isRechecking
              ? null
              : context.read<ConfirmationPurchaseCubit>().recheck,
        ),
        DivineButton(
          type: DivineButtonType.link,
          label: context.l10n.commonBack,
          expanded: true,
          onPressed: () => context.safePop(fallback: VerifyPage.path),
        ),
      ],
    );
  }
}

class _FailureBanner extends StatelessWidget {
  const _FailureBanner({required this.failure});

  final ConfirmationPurchaseFailure failure;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final message = switch (failure) {
      ConfirmationPurchaseFailure.cancelled ||
      ConfirmationPurchaseFailure.purchaseFailed =>
        l10n.supporterErrorPurchaseFailed,
      ConfirmationPurchaseFailure.offerChanged =>
        l10n.supporterErrorOfferChanged,
      ConfirmationPurchaseFailure.storeUnavailable =>
        l10n.supporterErrorStoreUnavailable,
      ConfirmationPurchaseFailure.purchasePending =>
        l10n.supporterErrorPurchasePending,
      ConfirmationPurchaseFailure.ownershipConflict =>
        l10n.supporterErrorOwnershipConflict,
      ConfirmationPurchaseFailure.serviceUnavailable =>
        l10n.verifyConfirmationErrorServiceUnavailable,
      ConfirmationPurchaseFailure.notConfirmed =>
        l10n.verifyConfirmationErrorNotConfirmed,
      ConfirmationPurchaseFailure.refused =>
        l10n.verifyConfirmationErrorRefused,
      ConfirmationPurchaseFailure.restoreFailed =>
        l10n.verifyConfirmationErrorRestoreFailed,
      ConfirmationPurchaseFailure.unknown => l10n.supporterErrorUnknown,
    };
    return Row(
      spacing: 8,
      children: [
        const DivineIcon(
          icon: DivineIconName.warning,
          color: VineTheme.accentOrange,
        ),
        Expanded(child: Text(message)),
        DivineIconButton(
          icon: DivineIconName.x,
          type: DivineIconButtonType.ghostSecondary,
          onPressed: context.read<ConfirmationPurchaseCubit>().dismissError,
          semanticLabel: l10n.supporterDismissError,
        ),
      ],
    );
  }
}
