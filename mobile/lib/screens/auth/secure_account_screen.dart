// ABOUTME: Secure account screen for existing anonymous users
// ABOUTME: Allows adding email/password to an existing anonymous account

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/router_guards.dart';
import 'package:openvine/screens/auth/welcome_screen.dart';
import 'package:openvine/screens/settings/support_center_screen.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/validators.dart';
import 'package:openvine/widgets/auth/auth_error_box.dart';
import 'package:openvine/widgets/auth/auth_form_scaffold.dart';
import 'package:unified_logger/unified_logger.dart';

class SecureAccountScreen extends ConsumerStatefulWidget {
  /// Route name for this screen.
  static const routeName = 'secure-account';

  /// Path for this route.
  static const String path = RoutePaths.secureAccount;

  const SecureAccountScreen({super.key});

  @override
  ConsumerState<SecureAccountScreen> createState() =>
      _SecureAccountScreenState();
}

class _SecureAccountScreenState extends ConsumerState<SecureAccountScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  bool _hasConflict = false;
  String? _emailError;
  String? _passwordError;
  String? _confirmPasswordError;
  String? _generalError;

  void _setGeneralError(String? message) {
    if (mounted) {
      setState(() => _generalError = message);
    }
  }

  void _onConflictSignIn() {
    // Push (not go) so a failed sign-in pops back here, where the
    // "Contact support" fallback is still available.
    runDetached(
      context.push<void>(
        WelcomeScreen.loginOptionsPathWithRecovery(
          email: _emailController.text.trim(),
        ),
      ),
      'open sign-in recovery',
      logName: 'SecureAccountScreen',
      category: LogCategory.auth,
    );
  }

  void _onConflictContactSupport() {
    runDetached(
      context.push<void>(SupportCenterScreen.path),
      'open support center',
      logName: 'SecureAccountScreen',
      category: LogCategory.ui,
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final messages = AuthValidationMessages.fromL10n(context.l10n);
    final emailError = Validators.validateEmail(
      _emailController.text.trim(),
      messages: messages,
    );
    final passwordError = Validators.validatePassword(
      _passwordController.text,
      messages: messages,
    );
    final confirmPasswordError = Validators.validateConfirmPassword(
      _confirmPasswordController.text,
      password: _passwordController.text,
      messages: messages,
    );

    if (emailError != null ||
        passwordError != null ||
        confirmPasswordError != null) {
      setState(() {
        _emailError = emailError;
        _passwordError = passwordError;
        _confirmPasswordError = confirmPasswordError;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _emailError = null;
      _passwordError = null;
      _confirmPasswordError = null;
      _generalError = null;
      _hasConflict = false;
    });

    final l10n = context.l10n;
    try {
      final oauth = ref.read(oauthClientProvider);
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      // Use authService.exportNsec() which accesses keys from secure storage
      // This works for both auto-generated and imported keys
      final authService = ref.read(authServiceProvider);
      final ownerActivation = authService.committedAccountActivationReceipt;
      bool isCurrentActivation() =>
          ownerActivation?.isCurrent == true &&
          identical(
            ownerActivation,
            authService.committedAccountActivationReceipt,
          );
      final registeredKeyConflictStore = ref.read(
        registeredKeyConflictStoreProvider,
      );
      void recordRegisteredKeyConflict({
        required String expectedPubkeyHex,
      }) => registeredKeyConflictStore.record(
        expectedPubkeyHex: expectedPubkeyHex,
        expectedActivation: ownerActivation,
      );
      final ownerPublicKeyHex = authService.currentPublicKeyHex;
      final nsec = await authService.exportNsec();

      if (!isCurrentActivation()) return;
      if (nsec == null) {
        _setGeneralError(l10n.authUnableToAccessKeys);
        return;
      }

      await _handleRegister(
        oauth: oauth,
        email: email,
        password: password,
        nsec: nsec,
        ownerPublicKeyHex: ownerPublicKeyHex,
        isCurrentActivation: isCurrentActivation,
        recordRegisteredKeyConflict: recordRegisteredKeyConflict,
      );
    } catch (e) {
      Log.error(
        'Auth error: $e',
        name: 'SecureAccountScreen',
        category: LogCategory.auth,
      );
      _setGeneralError(l10n.authUnexpectedError);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleRegister({
    required KeycastOAuth oauth,
    required String email,
    required String password,
    required String nsec,
    required String? ownerPublicKeyHex,
    required bool Function() isCurrentActivation,
    required void Function({
      required String expectedPubkeyHex,
    })
    recordRegisteredKeyConflict,
  }) async {
    final (result, verifier) = await oauth.headlessRegister(
      email: email,
      nsec: nsec,
      password: password,
      scope: 'policy:full',
    );

    // The same key can be reactivated after logout. Only the activation that
    // started this request may consume its response.
    if (!isCurrentActivation()) return;

    if (!result.success) {
      // Keycast distinguishes a BYOK key collision from an email collision.
      // Only the former changes future Secure account entry points; an email
      // collision can still be retried here with another address.
      final isRegisteredKey = result.errorCode == 'CONFLICT';
      if (result.failure == KeycastRegisterFailure.emailAlreadyRegistered) {
        if (isRegisteredKey && ownerPublicKeyHex != null) {
          recordRegisteredKeyConflict(
            expectedPubkeyHex: ownerPublicKeyHex,
          );
        }
        if (!mounted) return;
        setState(() {
          _hasConflict = true;
          _generalError = context.l10n.authSecureAccountAlreadyRegistered;
        });
        // Announce the new recovery state so a screen-reader user knows
        // registration hit a recoverable conflict.
        runDetached(
          SemanticsService.sendAnnouncement(
            View.of(context),
            context.l10n.authSecureAccountAlreadyRegistered,
            Directionality.of(context),
          ),
          'announce account conflict',
          logName: 'SecureAccountScreen',
          category: LogCategory.auth,
        );
        return;
      }
      _setGeneralError(
        result.errorDescription ?? context.l10n.authRegistrationFailed,
      );
      return;
    }

    final deviceCode = result.deviceCode;
    if (result.verificationRequired && deviceCode != null) {
      final pending = await ref
          .read(pendingVerificationServiceProvider)
          .save(
            deviceCode: deviceCode,
            verifier: verifier,
            email: email,
            ownerPublicKeyHex: ownerPublicKeyHex,
            isCurrentActivation: isCurrentActivation,
          );
      if (!mounted || !isCurrentActivation() || pending?.attemptId == null) {
        return;
      }

      TextInput.finishAutofillContext();
      context.go(
        pendingEmailVerificationLocation(attemptId: pending!.attemptId!),
      );
    } else {
      _setGeneralError(context.l10n.authRegistrationComplete);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormScaffold(
      title: context.l10n.authSecureAccountTitle,
      emailController: _emailController,
      passwordController: _passwordController,
      confirmPasswordController: _confirmPasswordController,
      emailLabel: context.l10n.authEmailLabel,
      passwordLabel: context.l10n.authPasswordLabel,
      confirmPasswordLabel: context.l10n.authConfirmPasswordLabel,
      emailError: _emailError,
      passwordError: _passwordError,
      confirmPasswordError: _confirmPasswordError,
      enabled: !_isLoading,
      onEmailChanged: (_) {
        if (_emailError == null && !_hasConflict) return;
        setState(() {
          _emailError = null;
          // Editing the email clears the conflict so a different address can
          // be retried in place (the email-already-registered case).
          if (_hasConflict) {
            _hasConflict = false;
            _generalError = null;
          }
        });
      },
      onPasswordChanged: (_) {
        if (_passwordError != null || _confirmPasswordError != null) {
          setState(() {
            _passwordError = null;
            _confirmPasswordError = null;
          });
        }
      },
      onConfirmPasswordChanged: (_) {
        if (_confirmPasswordError != null) {
          setState(() => _confirmPasswordError = null);
        }
      },
      // The conflict message rides at the top (above the fields) so it stays
      // in view alongside the recovery choices; transient errors stay inline.
      headerWidget: _hasConflict && _generalError != null
          ? AuthErrorBox(message: _generalError!)
          : null,
      errorWidget: !_hasConflict && _generalError != null
          ? AuthErrorBox(message: _generalError!)
          : null,
      primaryButton: DivineButton(
        expanded: true,
        label: context.l10n.authSecureAccountTitle,
        isLoading: _isLoading,
        onPressed: _handleSubmit,
      ),
      secondaryButton: _hasConflict
          ? _ConflictActions(
              onSignIn: _onConflictSignIn,
              onContactSupport: _onConflictContactSupport,
            )
          : null,
    );
  }
}

/// The sign-in and contact-support recovery actions shown below the retry
/// button when Secure account hits an already-registered conflict.
class _ConflictActions extends StatelessWidget {
  const _ConflictActions({
    required this.onSignIn,
    required this.onContactSupport,
  });

  final VoidCallback onSignIn;
  final VoidCallback onContactSupport;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        DivineButton(
          expanded: true,
          type: .secondary,
          label: context.l10n.authSignInButton,
          onPressed: onSignIn,
        ),
        DivineButton(
          expanded: true,
          type: .link,
          label: context.l10n.authContactSupport,
          onPressed: onContactSupport,
        ),
      ],
    );
  }
}
