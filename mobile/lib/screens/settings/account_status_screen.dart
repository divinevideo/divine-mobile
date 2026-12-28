// ABOUTME: Shows the signed-in account's enforcement state in plain language,
// ABOUTME: with the paths to contest it and to take the account elsewhere.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/support_contact/support_contact_cubit.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/account_enforcement_l10n.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/account_enforcement_status.dart';
import 'package:openvine/providers/account_enforcement_providers.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/settings/settings_screen.dart';
import 'package:openvine/utils/external_link_launcher.dart';
import 'package:openvine/utils/mounted_post_frame.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';
import 'package:openvine/widgets/support_contact_action.dart';

/// Account status surface for s-t-s#200.
///
/// Reachable from settings without a failed post, so a restricted user can
/// find out what happened rather than discovering it by failing repeatedly.
///
/// Renders from [AccountEnforcementKind] and, for an age-review closure, the
/// closed [AccountEnforcementCategory]. Funnelcake deliberately omits
/// moderation reasons and administrative metadata from the self-status API.
class AccountStatusScreen extends ConsumerStatefulWidget {
  static const routeName = 'account-status';
  static const String path = RoutePaths.accountStatus;

  const AccountStatusScreen({
    this.publishRestrictionConfirmed = false,
    this.openSupportMessages,
    this.composeEmail,
    super.key,
  });

  /// Whether an authoritative publish response just confirmed enforcement.
  ///
  /// The publish result cannot distinguish suspended from banned, so it uses
  /// generic restriction copy while the status refresh resolves, unless this
  /// session already confirmed an age-review closure, which keeps its own.
  final bool publishRestrictionConfirmed;
  final OpenSupportMessages? openSupportMessages;
  final ComposeSupportEmail? composeEmail;

  @override
  ConsumerState<AccountStatusScreen> createState() =>
      _AccountStatusScreenState();
}

class _AccountStatusScreenState extends ConsumerState<AccountStatusScreen> {
  @override
  void initState() {
    super.initState();
    // Refetch on every visit. autoDispose alone is not enough: Settings stays
    // mounted underneath a pushed route and keeps watching
    // isAccountEnforcedProvider, so the status provider is never released and
    // would serve a value cached before the user was suspended. This is the
    // screen someone opens *to* check, so it must not show a stale answer.
    //
    // Guarded against unmount because a post-frame `ref` touch on a disposed
    // widget throws. Skipped entirely when nothing is cached yet (a cold deep
    // link), where the first watch has already started a fetch that
    // invalidating would only throw away and repeat.
    addPostFrameCallbackIfMounted(() {
      // Refetch anything already settled, success or failure alike: a first
      // fetch that failed (cold start offline) survives this screen's disposal
      // because Settings keeps the provider alive, and would otherwise render
      // stale on the next visit without ever retrying. Only an in-flight first
      // fetch is left alone, since invalidating would discard and repeat it.
      final current = ref.read(accountEnforcementStatusProvider);
      if (!current.isLoading) {
        refreshAccountEnforcementOnVisit(
          ProviderScope.containerOf(context, listen: false),
        );
      }
    });
  }

  void _retryStatus() => retryAccountEnforcementStatus(
    ProviderScope.containerOf(context, listen: false),
  );

  void _retryPendingWalletRetraction() =>
      retryWalletReceiveEndpointRetractionInteractively(
        ProviderScope.containerOf(context, listen: false),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(accountEnforcementStatusProvider);
    final lastConfirmed = ref.watch(lastConfirmedRestrictionProvider);
    final hasPendingWalletRetraction = ref.watch(
      walletReceiveEndpointRetractionPendingProvider,
    );
    final publishRestriction = widget.publishRestrictionConfirmed
        ? const AccountEnforcementStatus(
            kind: AccountEnforcementKind.unknownRestriction,
          )
        : null;
    AccountEnforcementStatus effective(AccountEnforcementStatus status) {
      if (status.isEnforced ||
          status.kind == AccountEnforcementKind.signedOut) {
        return status;
      }
      return publishRestriction ?? status;
    }

    return Scaffold(
      appBar: DiVineAppBar(
        title: l10n.accountStatusTitle,
        showBackButton: true,
        // safePop: this screen has a registered path, so it can be reached by
        // deep link with nothing beneath it to pop back to.
        onBackPressed: () => context.safePop(fallback: SettingsScreen.path),
      ),
      backgroundColor: context.vineColors.nav,
      body: RoundedContentPanel(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: async.when(
              // Show the spinner while refreshing rather than Riverpod's default
              // of holding the previous value on screen. A status cached before
              // the user was suspended must not remain visible while the refetch
              // is in flight; not knowing yet is the honest state. Publish
              // evidence is the exception: a restriction is then known, so the
              // loading branch shows it instead of the spinner.
              skipLoadingOnRefresh: false,
              loading: () {
                if (publishRestriction == null) {
                  return const Center(child: DivineCircularProgressIndicator());
                }
                // The publish result cannot tell a closure from any other ban,
                // so a closure this session already confirmed keeps its own
                // explanation instead of the generic paths it leaves out.
                return _ExplainedStatus(
                  status: switch (lastConfirmed) {
                    final known? when known.isAgeReviewClosure => known,
                    _ => publishRestriction,
                  },
                  openSupportMessages: widget.openSupportMessages,
                  composeEmail: widget.composeEmail,
                );
              },
              // Keep a confirmed restriction through a failed read so its appeal
              // and exit paths survive a bad connection. Without a confirmed
              // result, report that the lookup is indeterminate rather than
              // presenting an all-clear that Funnelcake never returned.
              error: (_, _) {
                final retained = lastConfirmed ?? publishRestriction;
                if (retained == null) {
                  return _UnavailableBody(onRetry: _retryStatus);
                }
                return _ExplainedStatus(
                  status: retained,
                  isLastKnown: true,
                  onRetry: _retryStatus,
                  openSupportMessages: widget.openSupportMessages,
                  composeEmail: widget.composeEmail,
                );
              },
              data: (status) => _ExplainedStatus(
                status: effective(status),
                onRetry: hasPendingWalletRetraction
                    ? _retryPendingWalletRetraction
                    : null,
                openSupportMessages: widget.openSupportMessages,
                composeEmail: widget.composeEmail,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A [_StatusBody] that records an age-review closure it explains as shown,
/// so the launch notice does not open Account Status again once the account
/// backs out of it (support-trust-safety#260).
class _ExplainedStatus extends ConsumerStatefulWidget {
  const _ExplainedStatus({
    required this.status,
    this.isLastKnown = false,
    this.onRetry,
    this.openSupportMessages,
    this.composeEmail,
  });

  final AccountEnforcementStatus status;
  final bool isLastKnown;
  final VoidCallback? onRetry;
  final OpenSupportMessages? openSupportMessages;
  final ComposeSupportEmail? composeEmail;

  @override
  ConsumerState<_ExplainedStatus> createState() => _ExplainedStatusState();
}

class _ExplainedStatusState extends ConsumerState<_ExplainedStatus> {
  @override
  void initState() {
    super.initState();
    _markIfClosure();
  }

  @override
  void didUpdateWidget(_ExplainedStatus oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.status.isAgeReviewClosure) _markIfClosure();
  }

  void _markIfClosure() {
    if (!widget.status.isAgeReviewClosure) return;
    // Called while building, which may not modify a provider, so the mark
    // waits for the frame.
    addPostFrameCallbackIfMounted(() {
      final pubkey = ref.read(activeEnforcementPubkeyProvider);
      if (pubkey == null) return;
      ref.read(ageReviewClosureLaunchShownProvider.notifier).markShown(pubkey);
    });
  }

  @override
  Widget build(BuildContext context) => _StatusBody(
    status: widget.status,
    isLastKnown: widget.isLastKnown,
    onRetry: widget.onRetry,
    openSupportMessages: widget.openSupportMessages,
    composeEmail: widget.composeEmail,
  );
}

class _UnavailableBody extends StatelessWidget {
  const _UnavailableBody({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 16,
        children: [
          Text(
            l10n.accountStatusUnavailableHeading,
            style: VineTheme.headlineSmallFont(color: colors.primaryText),
            textAlign: TextAlign.center,
          ),
          Text(
            l10n.accountStatusUnavailableBody,
            style: VineTheme.bodyMediumFont(color: colors.secondaryText),
            textAlign: TextAlign.center,
          ),
          DivineButton(
            label: l10n.accountStatusRetry,
            type: DivineButtonType.secondary,
            expanded: true,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

class _StatusBody extends StatelessWidget {
  const _StatusBody({
    required this.status,
    this.isLastKnown = false,
    this.onRetry,
    this.openSupportMessages,
    this.composeEmail,
  });

  /// The status to explain. Its category, not a separate flag, decides
  /// whether an age-review closure replaces the generic ban
  /// (support-trust-safety#260), so the two cannot disagree.
  final AccountEnforcementStatus status;
  final bool isLastKnown;
  final VoidCallback? onRetry;
  final OpenSupportMessages? openSupportMessages;
  final ComposeSupportEmail? composeEmail;

  /// Whether relay enforcement has anything to say about this account.
  ///
  /// [AccountEnforcementKind.noRestrictionReported] means no restriction to
  /// report; the relay reports a real one at the moment of action, so it is
  /// not worth telling the user Divine does not know.
  bool get _hasEnforcementToReport =>
      status.kind != AccountEnforcementKind.noRestrictionReported;

  @override
  Widget build(BuildContext context) {
    if (!_hasEnforcementToReport) return _AllClearBody(onRetry: onRetry);

    final l10n = context.l10n;
    final kind = status.kind;
    final isEnforced = kind.isEnforced;
    final isAgeReviewClosure = status.isAgeReviewClosure;
    final colors = context.vineColors;
    final heading = isAgeReviewClosure
        ? l10n.accountStatusAgeClosureHeading
        : l10n.accountEnforcementHeading(kind);
    final body = isAgeReviewClosure
        ? l10n.accountStatusAgeClosureAgeRuleBody
        : l10n.accountEnforcementBody(kind);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          heading,
          style: VineTheme.headlineSmallFont(color: colors.primaryText),
        ),
        if (body != null) ...[
          const SizedBox(height: 8),
          Text(
            body,
            style: VineTheme.bodyMediumFont(color: colors.primaryText),
          ),
        ],
        if (isLastKnown) ...[
          const SizedBox(height: 16),
          Text(
            l10n.accountStatusLastKnownBody,
            style: VineTheme.bodyMediumFont(color: colors.secondaryText),
          ),
        ],
        if (onRetry != null) ...[
          const SizedBox(height: 16),
          DivineButton(
            label: l10n.accountStatusRetry,
            type: DivineButtonType.secondary,
            expanded: true,
            onPressed: onRetry,
          ),
        ],
        if (isAgeReviewClosure)
          _AgeReviewClosurePaths(
            openSupportMessages: openSupportMessages,
            composeEmail: composeEmail,
          )
        else if (isEnforced) ...[
          const SizedBox(height: 32),
          Text(
            l10n.accountStatusKeysUnaffectedHeading,
            style: VineTheme.titleMediumFont(color: colors.primaryText),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.accountStatusKeysUnaffectedBody,
            style: VineTheme.bodyMediumFont(color: colors.primaryText),
          ),
          const SizedBox(height: 32),
          Text(
            l10n.accountAppealHeading,
            style: VineTheme.titleMediumFont(color: colors.primaryText),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.accountAppealBody,
            style: VineTheme.bodyMediumFont(color: colors.primaryText),
          ),
          const SizedBox(height: 16),
          SupportContactAction(
            emailSubject: l10n.supportAppealEmailSubject,
            emailBody: l10n.supportAppealEmailBody,
            openSupportMessages: openSupportMessages,
            composeEmail: composeEmail,
            builder: (context, isOpening, openSupport) => DivineButton(
              label: l10n.supportContactSupport,
              expanded: true,
              isLoading: isOpening,
              onPressed: openSupport,
            ),
          ),
          const SizedBox(height: 8),
          DivineButton(
            label: l10n.accountStatusMoveAccount,
            type: DivineButtonType.secondary,
            expanded: true,
            // openExternalLink rather than a raw launchUrl: it checks the URL
            // can be handled and routes divine.video links in-app, so the exit
            // path does not silently do nothing on a device without a browser.
            onPressed: () =>
                openExternalLink(context, AppConstants.accountPortabilityUrl),
          ),
        ],
      ],
    );
  }
}

/// The way back and the dispute path for an account closed by age review.
///
/// Leaves out the keys and move-account sections on purpose: most readers are
/// kids, and the honest way back for them is a parent's account or their own at
/// 16, not taking the account to another app. The dispute path speaks to a
/// parent, or to an account holder of 16 or older closed by mistake.
class _AgeReviewClosurePaths extends StatelessWidget {
  const _AgeReviewClosurePaths({this.openSupportMessages, this.composeEmail});

  final OpenSupportMessages? openSupportMessages;
  final ComposeSupportEmail? composeEmail;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Text(
          l10n.accountStatusAgeClosureFamilyBody,
          style: VineTheme.bodyMediumFont(color: colors.primaryText),
        ),
        const SizedBox(height: 16),
        DivineButton(
          label: l10n.minorAccountReviewKidsPolicyCta,
          expanded: true,
          onPressed: () =>
              openExternalLink(context, AppConstants.kidsPolicyUrl),
        ),
        const SizedBox(height: 32),
        Text(
          l10n.accountAppealHeading,
          style: VineTheme.titleMediumFont(color: colors.primaryText),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.accountStatusAgeClosureMistakeBody,
          style: VineTheme.bodyMediumFont(color: colors.primaryText),
        ),
        const SizedBox(height: 16),
        SupportContactAction(
          emailSubject: l10n.supportAppealEmailSubject,
          emailBody: l10n.supportAppealEmailBody,
          openSupportMessages: openSupportMessages,
          composeEmail: composeEmail,
          builder: (context, isOpening, openSupport) => DivineButton(
            label: l10n.supportContactSupport,
            type: DivineButtonType.secondary,
            expanded: true,
            isLoading: isOpening,
            onPressed: openSupport,
          ),
        ),
      ],
    );
  }
}

/// Shown when there is no restriction to report.
///
/// Sticker and heading only. A second line here could only describe how
/// Divine checks an account, and the screen exists to stay out of that.
class _AllClearBody extends StatelessWidget {
  const _AllClearBody({this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 24,
        children: [
          // Decorative: the heading below carries the whole message.
          const ExcludeSemantics(
            child: DivineSticker(sticker: DivineStickerName.hangLoose),
          ),
          Text(
            context.l10n.accountStatusAllClearHeading,
            style: VineTheme.headlineSmallFont(
              color: context.vineColors.primaryText,
            ),
            textAlign: TextAlign.center,
          ),
          if (onRetry != null)
            DivineButton(
              label: context.l10n.accountStatusRetry,
              type: DivineButtonType.secondary,
              expanded: true,
              onPressed: onRetry,
            ),
        ],
      ),
    );
  }
}
