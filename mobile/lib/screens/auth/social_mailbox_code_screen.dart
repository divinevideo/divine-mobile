// ABOUTME: Full-screen step of a Google or Apple sign-in where the person
// ABOUTME: enters the code Keycast emailed before it links an account.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/social_sign_in/social_sign_in_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/auth_back_button.dart';

/// Asks for the code Keycast emailed during a Google or Apple sign-in.
///
/// Opened by `SocialSignInScope` over the screen whose button started the
/// sign-in, and closes itself once the sign-in leaves the code step.
class SocialMailboxCodeScreen extends StatefulWidget {
  @visibleForTesting
  const SocialMailboxCodeScreen({super.key});

  /// Opens the code step over [context]'s screen, sharing its [cubit].
  static Future<void> show(BuildContext context, SocialSignInCubit cubit) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => BlocProvider.value(
            value: cubit,
            child: const SocialMailboxCodeScreen(),
          ),
        ),
      );

  @override
  State<SocialMailboxCodeScreen> createState() =>
      _SocialMailboxCodeScreenState();
}

class _SocialMailboxCodeScreenState extends State<SocialMailboxCodeScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isComplete =>
      SocialSignInCubit.isMailboxCodeShaped(_controller.text);

  void _submit() =>
      context.read<SocialSignInCubit>().submitMailboxCode(_controller.text);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.watch<SocialSignInCubit>().state;
    final isConfirming =
        state.status == SocialSignInStatus.confirmingMailboxCode;
    final isComplete = _isComplete;

    return MultiBlocListener(
      listeners: [
        BlocListener<SocialSignInCubit, SocialSignInState>(
          listenWhen: (previous, current) =>
              previous.needsMailboxCode && !current.needsMailboxCode,
          listener: (context, _) {
            final route = ModalRoute.of(context);
            if (route != null && route.isCurrent) Navigator.of(context).pop();
          },
        ),
        // The error appears under the field without moving focus.
        BlocListener<SocialSignInCubit, SocialSignInState>(
          listenWhen: (previous, current) =>
              current.mailboxCodeRejected && !previous.mailboxCodeRejected,
          listener: (context, _) => SemanticsService.sendAnnouncement(
            View.of(context),
            context.l10n.authSocialMailboxCodeInvalid,
            Directionality.of(context),
          ),
        ),
      ],
      child: PopScope(
        // Leaving drops the sign-in, so a code already sent to Keycast is
        // allowed to finish first.
        canPop: !isConfirming,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) context.read<SocialSignInCubit>().cancelMailboxCode();
        },
        child: Scaffold(
          backgroundColor: context.vineColors.background,
          resizeToAvoidBottomInset: true,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          AuthBackButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                          const SizedBox(height: 32),
                          Semantics(
                            header: true,
                            child: Text(
                              l10n.authSocialMailboxCodeTitle,
                              style: VineTheme.headlineMediumFont(
                                color: context.vineColors.primaryText,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.authSocialMailboxCodeBody,
                            style: VineTheme.bodyLargeFont(
                              color: context.vineColors.secondaryText,
                            ),
                          ),
                          const SizedBox(height: 32),
                          DivineAuthTextField(
                            controller: _controller,
                            label: l10n.authSocialMailboxCodeLabel,
                            enabled: !isConfirming,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            autocorrect: false,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            // A pasted "482 913" loses only its spacing. Any
                            // other stray character stays visible, so a
                            // mangled paste is never silently rewritten into
                            // six digits that cost a sign-in attempt.
                            inputFormatters: [
                              FilteringTextInputFormatter.deny(RegExp(r'\s')),
                            ],
                            onChanged: (_) => setState(() {}),
                            errorText: state.mailboxCodeRejected
                                ? l10n.authSocialMailboxCodeInvalid
                                : null,
                            onSubmitted: (_) {
                              if (_isComplete) _submit();
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DivineButton(
                    label: l10n.authSocialMailboxCodeSubmit,
                    expanded: true,
                    isLoading: isConfirming,
                    onPressed: isComplete ? _submit : null,
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
