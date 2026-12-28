// ABOUTME: Presents pending profile actions in a bottom sheet, tall for the
// ABOUTME: supporter invitation, and animates between their prompts.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/email_confirmation/email_confirmation_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/supporter_providers.dart';
import 'package:openvine/router/routes/auth_routes.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/router/routes/settings_routes.dart';
import 'package:openvine/screens/settings/account_status_screen.dart';
import 'package:openvine/screens/settings/supporter_screen.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/profile/profile_actions_sheet/profile_action_type.dart';
import 'package:unified_logger/unified_logger.dart';

/// Sizes of the tall sheet the supporter invitation opens in: its content (the
/// Supporter screen's pitch, plans and terms) does not fit a half sheet. It
/// opens at the sheet's default maximum height.
abstract class ProfileActionsSheetSizing {
  static const double tallInitial = 0.9;
}

/// Shows the pending [actions] in a bottom sheet.
///
/// The short prompts use a sheet sized to its content. When the sheet opens on
/// the supporter invitation it is the tall, draggable variant, with the
/// content scrolling above a pinned "Maybe Later" footer. Either way it opens
/// on the root navigator, so it covers the tab shell's bottom navigation.
/// "Maybe Later" never advances into the invitation, so it shows only when it
/// is the first action.
Future<void> showProfileActionsSheet({
  required BuildContext context,
  required List<ProfileActionType> actions,
  void Function(ProfileActionType action)? onMaybeLater,
}) {
  final opensTall = switch (actions.first) {
    ProfileActionType.becomeSupporter => true,
    ProfileActionType.accountRestricted ||
    ProfileActionType.confirmEmail ||
    ProfileActionType.addEmail ||
    ProfileActionType.secureAccount ||
    ProfileActionType.recoverAccount ||
    ProfileActionType.completeProfile => false,
  };
  if (opensTall) {
    return context.showVideoPausingVineBottomSheet<void>(
      showHeaderDivider: false,
      initialChildSize: ProfileActionsSheetSizing.tallInitial,
      minChildSize: VineTheme.bottomSheetDismissFloor,
      buildScrollBody: (scrollController) => ProfileActionsSheetContent(
        actions: actions,
        onMaybeLater: onMaybeLater,
        scrollController: scrollController,
      ),
    );
  }
  return context.showVideoPausingVineBottomSheet<void>(
    scrollable: false,
    showHeaderDivider: false,
    body: ProfileActionsSheetContent(
      actions: actions,
      onMaybeLater: onMaybeLater,
    ),
  );
}

/// Content widget for the profile-actions bottom sheet.
///
/// Displays a prompt for each pending [ProfileActionType] in order.
/// When the user taps "Maybe Later", the sheet transitions to the next
/// action — unless no actions remain or the next action is
/// [ProfileActionType.becomeSupporter], in which case the sheet dismisses
/// rather than chaining immediately into the supporter invitation. Tapping
/// the primary button navigates to the corresponding screen and closes the
/// sheet. Email confirmation and the supporter prompt also offer actions
/// within the sheet.
class ProfileActionsSheetContent extends StatefulWidget {
  /// Creates a [ProfileActionsSheetContent].
  ///
  /// [actions] must contain at least one element.
  const ProfileActionsSheetContent({
    required this.actions,
    this.onMaybeLater,
    this.scrollController,
    super.key,
  }) : assert(actions.length > 0, 'actions must not be empty');

  /// Ordered list of actions to present. The first action is shown
  /// immediately; later ones appear after "Maybe Later", except
  /// [ProfileActionType.becomeSupporter], which shows only when it is first.
  final List<ProfileActionType> actions;

  /// Called with the action the user dismissed, before the sheet advances
  /// or closes.
  final void Function(ProfileActionType action)? onMaybeLater;

  /// The tall sheet's controller, so dragging the content drags the sheet.
  final ScrollController? scrollController;

  @override
  State<ProfileActionsSheetContent> createState() =>
      _ProfileActionsSheetContentState();
}

class _ProfileActionsSheetContentState
    extends State<ProfileActionsSheetContent> {
  int _currentIndex = 0;

  void _onMaybeLater() {
    widget.onMaybeLater?.call(widget.actions[_currentIndex]);
    final nextIndex = _currentIndex + 1;
    if (nextIndex >= widget.actions.length ||
        widget.actions[nextIndex] == ProfileActionType.becomeSupporter) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _currentIndex = nextIndex);
  }

  void _openDestination(String route) {
    Navigator.of(context).pop();
    runDetached(
      context.push<void>(route),
      'open profile action destination',
      logName: 'ProfileActionsSheetContent',
      category: LogCategory.ui,
    );
  }

  @override
  Widget build(BuildContext context) {
    final action = widget.actions[_currentIndex];
    final l10n = context.l10n;
    final key = ValueKey(action);

    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        switchInCurve: Curves.easeIn,
        switchOutCurve: Curves.easeOut,
        child: switch (action) {
          ProfileActionType.accountRestricted => _ActionPrompt(
            key: key,
            sticker: DivineStickerName.blocked,
            title: l10n.profileAccountRestricted,
            subtitle: l10n.accountStatusRestrictedBody,
            primaryLabel: l10n.accountStatusTitle,
            onPrimaryTap: () => _openDestination(AccountStatusScreen.path),
            onSecondaryTap: _onMaybeLater,
          ),
          ProfileActionType.confirmEmail => _ConfirmEmailPrompt(
            key: key,
            onMaybeLater: _onMaybeLater,
          ),
          ProfileActionType.addEmail => _ActionPrompt(
            key: key,
            sticker: DivineStickerName.email,
            title: l10n.emailConfirmationAddEmailTitle,
            subtitle: l10n.emailConfirmationAddEmailSubtitle,
            primaryLabel: l10n.emailConfirmationAddEmailButton,
            onPrimaryTap: () =>
                _openDestination(const ChangeEmailRouteData().location),
            onSecondaryTap: _onMaybeLater,
          ),
          ProfileActionType.secureAccount => _ActionPrompt(
            key: key,
            sticker: DivineStickerName.skeletonKey,
            title: l10n.profileSecureYourAccount,
            subtitle: l10n.profileSecureSubtitle,
            primaryLabel: l10n.profileSecurePrimaryButton,
            onPrimaryTap: () =>
                _openDestination(const SecureAccountRouteData().location),
            onSecondaryTap: _onMaybeLater,
          ),
          ProfileActionType.recoverAccount => _ActionPrompt(
            key: key,
            sticker: DivineStickerName.skeletonKey,
            title: l10n.authSignInTitle,
            subtitle: l10n.authRegisteredKeyRecoveryDescription,
            primaryLabel: l10n.authSignInButton,
            onPrimaryTap: () => _openDestination(
              const LoginOptionsRouteData(recovery: 'true').location,
            ),
            onSecondaryTap: _onMaybeLater,
          ),
          ProfileActionType.completeProfile => _ActionPrompt(
            key: key,
            sticker: DivineStickerName.profile,
            title: l10n.profileCompleteYourProfile,
            subtitle: l10n.profileCompleteSubtitle,
            primaryLabel: l10n.profileCompletePrimaryButton,
            onPrimaryTap: () =>
                _openDestination(const SetupProfileRouteData().location),
            onSecondaryTap: _onMaybeLater,
          ),
          ProfileActionType.becomeSupporter => _SupporterPrompt(
            key: key,
            onMaybeLater: _onMaybeLater,
            scrollController: widget.scrollController,
          ),
        },
      ),
    );
  }
}

/// Prompt asking the account to confirm its email, with a resend button.
///
/// Shows resend feedback inside the sheet, above the modal barrier.
class _ConfirmEmailPrompt extends StatefulWidget {
  const _ConfirmEmailPrompt({required this.onMaybeLater, super.key});

  final VoidCallback onMaybeLater;

  @override
  State<_ConfirmEmailPrompt> createState() => _ConfirmEmailPromptState();
}

class _ConfirmEmailPromptState extends State<_ConfirmEmailPrompt> {
  String? _resendAccount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (account, email, resendStatus) = context.select(
      (EmailConfirmationCubit cubit) =>
          (cubit.state.account, cubit.state.email, cubit.state.resendStatus),
    );
    final outcome = account == _resendAccount ? resendStatus : null;
    // Confirming in the mail app while this sheet is open clears the action,
    // so move on as "Maybe Later" would instead of offering a stale resend.
    return BlocListener<EmailConfirmationCubit, EmailConfirmationState>(
      listenWhen: (previous, current) =>
          previous.isUnconfirmed && !current.isUnconfirmed,
      listener: (_, _) => widget.onMaybeLater(),
      child: _ActionPrompt(
        sticker: DivineStickerName.email,
        title: l10n.emailConfirmationTitle,
        subtitle: email == null
            ? l10n.emailConfirmationCheckInbox
            : l10n.emailConfirmationProfileSubtitle(email),
        statusMessage: switch (outcome) {
          EmailConfirmationResendStatus.sent =>
            l10n.emailConfirmationResendSent,
          EmailConfirmationResendStatus.failed =>
            l10n.emailConfirmationResendFailed,
          _ => null,
        },
        primaryLabel: l10n.emailConfirmationResendButton,
        onPrimaryTap:
            account == null ||
                resendStatus == EmailConfirmationResendStatus.sending
            ? null
            : () {
                setState(() => _resendAccount = account);
                runDetached(
                  context.read<EmailConfirmationCubit>().resend(
                    account: account,
                  ),
                  'resend confirmation email',
                  logName: 'ProfileActionsSheetContent',
                  category: LogCategory.auth,
                );
              },
        onSecondaryTap: widget.onMaybeLater,
      ),
    );
  }
}

/// Prompt with a primary action and a "Maybe Later" button.
///
/// Displays a sticker illustration, title, subtitle, and primary/secondary
/// action buttons matching the [VineBottomSheetPrompt] layout pattern.
class _ActionPrompt extends StatelessWidget {
  const _ActionPrompt({
    required this.sticker,
    required this.title,
    required this.subtitle,
    required this.primaryLabel,
    required this.onPrimaryTap,
    required this.onSecondaryTap,
    this.statusMessage,
    super.key,
  });

  final DivineStickerName sticker;
  final String title;
  final String subtitle;
  final String? statusMessage;
  final String primaryLabel;
  final VoidCallback? onPrimaryTap;
  final VoidCallback onSecondaryTap;

  @override
  Widget build(BuildContext context) {
    // The fixed sheet supplies the safe area. Keep dismissal outside the
    // scroll view even when large text pushes the primary action down.
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DivineSticker(sticker: sticker),
                const SizedBox(height: 32),
                Text(
                  title,
                  style: VineTheme.headlineSmallFont(
                    color: context.vineColors.primaryText,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: VineTheme.bodyLargeFont(
                    color: context.vineColors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (statusMessage case final message?) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      message,
                      style: VineTheme.bodyMediumFont(
                        color: context.vineColors.primaryText,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                DivineButton(
                  label: primaryLabel,
                  onPressed: onPrimaryTap,
                  expanded: true,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
        _MaybeLaterButton(onPressed: onSecondaryTap),
      ],
    );
  }
}

/// The Supporter screen's content in a scrollable body above a pinned
/// "Maybe Later" footer, so the dismiss action stays visible without scrolling.
class _SupporterPrompt extends ConsumerWidget {
  const _SupporterPrompt({
    required this.onMaybeLater,
    this.scrollController,
    super.key,
  });

  final VoidCallback onMaybeLater;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeBillingAvailable = ref.watch(
      supporterStoreBillingAvailableProvider,
    );
    return SupporterCubitScope(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(16),
              child: SupporterContent(
                storeBillingAvailable: storeBillingAvailable,
              ),
            ),
          ),
          Divider(
            height: 2,
            color: context.vineColors.surfaceContainer,
          ),
          SafeArea(
            top: false,
            child: _MaybeLaterButton(onPressed: onMaybeLater),
          ),
        ],
      ),
    );
  }
}

class _MaybeLaterButton extends StatelessWidget {
  const _MaybeLaterButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: DivineButton(
      label: context.l10n.profileMaybeLaterLabel,
      onPressed: onPressed,
      type: DivineButtonType.secondary,
      expanded: true,
      maxLines: 2,
    ),
  );
}
