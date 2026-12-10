// ABOUTME: Cubit for managing Divine authentication flow
// ABOUTME: Handles sign in, sign up, and email verification states

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/observability/auth_analytics_tracker.dart';
import 'package:openvine/repositories/email_confirmation_repository.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/pending_verification_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:openvine/utils/sensitive_uri_for_logs.dart';
import 'package:openvine/utils/validators.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

part 'divine_auth_state.dart';

/// Cubit for managing Divine authentication flow.
///
/// Handles:
/// - Switching between sign in and sign up modes
/// - Form field updates and validation
/// - Submitting login/register requests
/// - Email verification flow
class DivineAuthCubit extends Cubit<DivineAuthState>
    with CloseGuardedEmit<DivineAuthState> {
  DivineAuthCubit({
    required KeycastOAuth oauthClient,
    required AuthService authService,
    required PendingVerificationService pendingVerificationService,
    required AuthValidationMessages validationMessages,
    EmailConfirmationRepository? emailConfirmationRepository,
    SharedPreferences? sharedPreferences,
    bool requirePasswordConfirmation = false,
    String? appVersion,
    AuthAnalyticsTracker analyticsTracker = const AuthAnalyticsTracker.noop(),
  }) : _oauthClient = oauthClient,
       _emailConfirmationRepository = emailConfirmationRepository,
       _sharedPreferences = sharedPreferences,
       _authService = authService,
       _pendingVerificationService = pendingVerificationService,
       _validationMessages = validationMessages,
       _requirePasswordConfirmation = requirePasswordConfirmation,
       _appVersion = appVersion,
       _analyticsTracker = analyticsTracker,
       super(const DivineAuthInitial());

  final KeycastOAuth _oauthClient;
  final AuthService _authService;
  final PendingVerificationService _pendingVerificationService;
  final AuthValidationMessages _validationMessages;
  final EmailConfirmationRepository? _emailConfirmationRepository;

  /// Enrolls an instant sign-up in the Classics warmup; null skips it.
  final SharedPreferences? _sharedPreferences;
  final bool _requirePasswordConfirmation;
  final String? _appVersion;
  final AuthAnalyticsTracker _analyticsTracker;

  /// Initialize form with default state (sign up mode)
  void initialize({
    bool isSignIn = false,
    String? initialEmail,
    String? initialGeneralError,
  }) {
    emit(
      DivineAuthFormState(
        isSignIn: isSignIn,
        email: initialEmail ?? '',
        generalError: initialGeneralError,
        requiresPasswordConfirmation: _requirePasswordConfirmation && !isSignIn,
      ),
    );
  }

  /// Update email field
  void updateEmail(String email) {
    final current = state;
    if (current is! DivineAuthFormState) return;

    emit(
      current.copyWith(
        email: email,
        clearEmailError: true,
        clearGeneralError: true,
        clearSignInFailureReason: true,
      ),
    );
  }

  /// Update password field
  void updatePassword(String password) {
    final current = state;
    if (current is! DivineAuthFormState) return;

    emit(
      current.copyWith(
        password: password,
        clearPasswordError: true,
        clearConfirmPasswordError: true,
        clearGeneralError: true,
        clearSignInFailureReason: true,
      ),
    );
  }

  /// Update confirm password field
  void updateConfirmPassword(String confirmPassword) {
    final current = state;
    if (current is! DivineAuthFormState) return;

    emit(
      current.copyWith(
        confirmPassword: confirmPassword,
        clearConfirmPasswordError: true,
        clearGeneralError: true,
        clearSignInFailureReason: true,
      ),
    );
  }

  /// Toggle password visibility
  void togglePasswordVisibility() {
    final current = state;
    if (current is! DivineAuthFormState) return;

    emit(current.copyWith(obscurePassword: !current.obscurePassword));
  }

  /// Set whether the user opted in to marketing communications at sign-up.
  void updateMarketingConsent(bool value) {
    final current = state;
    if (current is! DivineAuthFormState) return;

    emit(current.copyWith(marketingConsent: value));
  }

  /// Validate and submit the form
  Future<void> submit() async {
    final current = state;
    if (current is! DivineAuthFormState) return;
    if (current.isSubmitting || current.isSkipping) return;

    // Validate fields
    final emailError = Validators.validateEmail(
      current.email,
      messages: _validationMessages,
    );
    final passwordError = Validators.validatePassword(
      current.password,
      messages: _validationMessages,
    );
    final confirmPasswordError =
        current.requiresPasswordConfirmation && !current.isSignIn
        ? Validators.validateConfirmPassword(
            current.confirmPassword,
            password: current.password,
            messages: _validationMessages,
          )
        : null;

    if (emailError != null ||
        passwordError != null ||
        confirmPasswordError != null) {
      emit(
        current.copyWith(
          emailError: emailError,
          passwordError: passwordError,
          confirmPasswordError: confirmPasswordError,
          clearEmailError: emailError == null,
          clearPasswordError: passwordError == null,
          clearConfirmPasswordError: confirmPasswordError == null,
        ),
      );
      return;
    }

    // Start submission
    final flow = current.isSignIn
        ? AuthAnalyticsFlow.signIn
        : AuthAnalyticsFlow.signUp;
    _analyticsTracker.recordStarted(
      method: AuthAnalyticsMethod.email,
      flow: flow,
    );
    emit(
      current.copyWith(
        isSubmitting: true,
        clearGeneralError: true,
        clearSignInFailureReason: true,
      ),
    );

    try {
      final email = Validators.normalizeAuthEmail(current.email);
      if (current.isSignIn) {
        await _handleSignIn(email, current.password);
      } else {
        await _handleSignUp(
          email,
          current.password,
          marketingConsent: current.marketingConsent,
        );
      }
    } catch (e, stackTrace) {
      Log.error(
        'Auth submission error: $e',
        name: 'DivineAuthCubit',
        category: LogCategory.auth,
      );
      _analyticsTracker.recordCompleted(
        method: AuthAnalyticsMethod.email,
        flow: flow,
        outcome: AuthAnalyticsOutcome.failure,
        failureReason: AuthAnalyticsFailureReason.unexpected,
      );
      // Auth submission failures dominate (OAuth/network) —
      // matrix-NO. YES-narrowing deferred per #4592 (analogous to
      // #4597's `_onMessageSent` deferral).
      addError(e, stackTrace);

      final currentState = state;
      if (currentState is DivineAuthFormState) {
        emitIfOpen(
          currentState.copyWith(
            isSubmitting: false,
            generalError: 'An unexpected error occurred. Please try again.',
          ),
        );
      }
    }
  }

  Future<void> _handleSignIn(String email, String password) async {
    Log.info(
      'Attempting sign in using email and password',
      name: 'DivineAuthCubit',
      category: LogCategory.auth,
    );

    final (result, verifier) = await _oauthClient.headlessLogin(
      email: email,
      password: password,
      scope: 'policy:full',
      instantAccess: true,
    );
    // The route can be dismissed while Keycast is answering. A closed form
    // must not seed the account's email cache or start another auth step.
    if (isClosed) return;

    if (!result.success || result.code == null) {
      final reason = _signInFailureReasonFrom(result.failure);
      Log.warning(
        'Sign in failed: code=${result.errorCode}, reason=$reason, '
        'description=${result.errorDescription}',
        name: 'DivineAuthCubit',
        category: LogCategory.auth,
      );
      _analyticsTracker.recordCompleted(
        method: AuthAnalyticsMethod.email,
        flow: AuthAnalyticsFlow.signIn,
        outcome: AuthAnalyticsOutcome.failure,
        failureReason: reason,
      );

      final current = state;
      if (current is DivineAuthFormState) {
        emitIfOpen(
          current.copyWith(isSubmitting: false, signInFailureReason: reason),
        );
      }
      return;
    }

    final pubkey = result.pubkey;
    final emailVerified = result.emailVerified;
    await _exchangeCodeAndLogin(
      result.code!,
      verifier,
      confirmation: pubkey != null && emailVerified != null
          ? (
              pubkey,
              EmailConfirmation.fromSignIn(
                email: email,
                emailVerified: emailVerified,
              ),
            )
          : null,
    );
  }

  /// Translates the client-layer [KeycastLoginFailure] into the UI-facing
  /// [SignInFailureReason]. Keeps the client taxonomy out of the state layer.
  SignInFailureReason _signInFailureReasonFrom(KeycastLoginFailure failure) {
    switch (failure) {
      case KeycastLoginFailure.invalidCredentials:
        return SignInFailureReason.invalidCredentials;
      case KeycastLoginFailure.emailNotVerified:
        return SignInFailureReason.emailNotVerified;
      case KeycastLoginFailure.invalidEmail:
        return SignInFailureReason.invalidEmail;
      case KeycastLoginFailure.rateLimited:
        return SignInFailureReason.rateLimited;
      case KeycastLoginFailure.network:
        return SignInFailureReason.network;
      case KeycastLoginFailure.unknown:
        return SignInFailureReason.unknown;
    }
  }

  Future<void> _handleSignUp(
    String email,
    String password, {
    required bool marketingConsent,
  }) async {
    Log.info(
      'Attempting sign up using email and password',
      name: 'DivineAuthCubit',
      category: LogCategory.auth,
    );

    final (result, verifier) = await _oauthClient.headlessRegister(
      email: email,
      password: password,
      scope: 'policy:full',
      marketingConsent: marketingConsent,
      appVersion: _appVersion,
      instantAccess: true,
    );

    if (!result.success) {
      // Log the error code and description for debugging/monitoring
      Log.warning(
        'Sign up failed: errorCode=${result.errorCode}, '
        'errorDescription=${result.errorDescription}',
        name: 'DivineAuthCubit',
        category: LogCategory.auth,
      );
      _analyticsTracker.recordCompleted(
        method: AuthAnalyticsMethod.email,
        flow: AuthAnalyticsFlow.signUp,
        outcome: AuthAnalyticsOutcome.failure,
        failureReason: result.failure,
      );

      // Convert server error codes to localized messages
      final errorMsg = _getLocalizedRegistrationError(result);

      final current = state;
      if (current is DivineAuthFormState) {
        emitIfOpen(
          current.copyWith(
            isSubmitting: false,
            generalError: errorMsg,
            showLoginOptionsRecovery:
                result.failure == KeycastRegisterFailure.emailAlreadyRegistered,
          ),
        );
      }
      return;
    }

    // Keycast created the account without waiting for the email link: sign
    // in now and let the app nudge for confirmation instead of blocking.
    if (result.isInstantAccess) {
      if (isClosed) return;
      Log.info(
        'Account created; signing in before email confirmation',
        name: 'DivineAuthCubit',
        category: LogCategory.auth,
      );
      // The account exists now. Enroll it before the exchange so a failed
      // exchange still starts its first password sign-in in Classics.
      final prefs = _sharedPreferences;
      if (prefs != null && result.pubkey.isNotEmpty) {
        await ClassicsWarmup.enroll(prefs, result.pubkey);
        if (isClosed) return;
      }
      await _exchangeCodeAndLogin(
        result.code!,
        verifier,
        confirmation: (result.pubkey, EmailConfirmation.unconfirmed(email)),
        newlyRegistered: true,
      );
      return;
    }

    if (result.verificationRequired && result.deviceCode != null) {
      Log.info(
        'Email verification required for ${redactEmailForLogs(email)}',
        name: 'DivineAuthCubit',
        category: LogCategory.auth,
      );

      // Persist verification data for cold-start deep link scenario
      final pending = await _pendingVerificationService.save(
        deviceCode: result.deviceCode!,
        verifier: verifier,
        email: email,
        isCurrentActivation: () => !isClosed,
      );
      if (pending?.attemptId == null) return;

      _analyticsTracker.recordCompleted(
        method: AuthAnalyticsMethod.email,
        flow: AuthAnalyticsFlow.signUp,
        outcome: AuthAnalyticsOutcome.verificationRequired,
      );

      // Emit email verification state
      emitIfOpen(
        DivineAuthEmailVerification(
          attemptId: pending!.attemptId,
          email: email,
          deviceCode: result.deviceCode!,
          verifier: verifier,
        ),
      );
    } else {
      final current = state;
      if (current is DivineAuthFormState) {
        emitIfOpen(
          current.copyWith(
            isSubmitting: false,
            generalError: 'Registration complete. Please check your email.',
          ),
        );
      }
    }
  }

  Future<void> _exchangeCodeAndLogin(
    String code,
    String verifier, {
    required (String, EmailConfirmation)? confirmation,
    bool newlyRegistered = false,
  }) async {
    final flow = newlyRegistered
        ? AuthAnalyticsFlow.signUp
        : AuthAnalyticsFlow.signIn;
    try {
      Log.info(
        'Exchanging code for tokens',
        name: 'DivineAuthCubit',
        category: LogCategory.auth,
      );

      // AuthService saves the bound credentials under the activation lease.
      final tokenResponse = await _oauthClient.exchangeCode(
        code: code,
        verifier: verifier,
        persistSession: false,
      );

      if (isClosed) return;

      final session = KeycastSession.fromTokenResponse(tokenResponse);

      // A failed or abandoned exchange must leave the email cache alone.
      // Seed it before activation so the first frame has the current status.
      if (confirmation case (final pubkey, final status)) {
        await _emailConfirmationRepository?.remember(pubkey, status);
        if (isClosed) return;
      }

      // Get the session and sign in
      await _authService.signInWithDivineOAuth(
        session,
        newlyRegistered: newlyRegistered,
      );

      // A failed activation can return normally with an unauthenticated state.
      final activated = _authService.isAuthenticated;
      _analyticsTracker.recordCompleted(
        method: AuthAnalyticsMethod.email,
        flow: flow,
        outcome: activated
            ? AuthAnalyticsOutcome.success
            : AuthAnalyticsOutcome.failure,
        newlyRegistered: newlyRegistered,
        failureReason: AuthAnalyticsFailureReason.sessionActivationFailed,
      );

      // Same close-mid-flight race as skipWithAnonymousAccount: the sign-in
      // above flips AuthService to `authenticated` before returning, which
      // can reroute off the auth screen and close this cubit.
      emitIfOpen(const DivineAuthSuccess());
    } on UserDataCleanupException catch (error, stackTrace) {
      addError(error, stackTrace);
      _analyticsTracker.recordCompleted(
        method: AuthAnalyticsMethod.email,
        flow: flow,
        outcome: AuthAnalyticsOutcome.failure,
        failureReason: SignInFailureReason.accountCleanupFailed,
      );
      final current = state;
      if (current is DivineAuthFormState) {
        emitIfOpen(
          current.copyWith(
            isSubmitting: false,
            signInFailureReason: SignInFailureReason.accountCleanupFailed,
          ),
        );
      }
    } on OAuthException catch (e, stackTrace) {
      Log.error(
        'OAuth exchange failed: ${e.message}',
        name: 'DivineAuthCubit',
        category: LogCategory.auth,
      );
      _analyticsTracker.recordCompleted(
        method: AuthAnalyticsMethod.email,
        flow: flow,
        outcome: AuthAnalyticsOutcome.failure,
        failureReason: AuthAnalyticsFailureReason.oauthExchangeFailed,
      );
      // OAuth token exchange — matrix-NO (Auth/session + API/domain).
      addError(e, stackTrace);

      final current = state;
      if (current is DivineAuthFormState) {
        emitIfOpen(
          current.copyWith(isSubmitting: false, generalError: e.message),
        );
      }
    } catch (e, stackTrace) {
      Log.error(
        'Error exchanging code: $e',
        name: 'DivineAuthCubit',
        category: LogCategory.auth,
      );
      _analyticsTracker.recordCompleted(
        method: AuthAnalyticsMethod.email,
        flow: flow,
        outcome: AuthAnalyticsOutcome.failure,
        failureReason: AuthAnalyticsFailureReason.exchangeUnexpected,
      );
      // Anything not Invite/OAuth — storage, signing, identity, network.
      // Matrix-NO; YES-narrowing deferred per #4592.
      addError(e, stackTrace);

      final current = state;
      if (current is DivineAuthFormState) {
        emitIfOpen(
          current.copyWith(
            isSubmitting: false,
            generalError: 'Failed to complete authentication',
          ),
        );
      }
    }
  }

  /// Sends a password reset request and returns whether it was accepted.
  Future<bool> sendPasswordResetEmail(String email) async {
    final normalizedEmail = Validators.normalizeAuthEmail(email);
    Log.info(
      'Sending password reset email to ${redactEmailForLogs(normalizedEmail)}',
      name: 'DivineAuthCubit',
      category: LogCategory.auth,
    );

    try {
      final result = await _oauthClient.sendPasswordResetEmail(normalizedEmail);

      if (!result.success) {
        Log.warning(
          'Password reset failed: ${result.error}',
          name: 'DivineAuthCubit',
          category: LogCategory.auth,
        );
      }
      return result.success;
    } catch (e, stackTrace) {
      Log.error(
        'Password reset error: $e',
        name: 'DivineAuthCubit',
        category: LogCategory.auth,
        stackTrace: stackTrace,
      );
      // OAuth client network failure — matrix-NO (Network/IO).
      addError(e, stackTrace);
      return false;
    }
  }

  /// Create an anonymous account (skip email/password registration).
  ///
  /// Throws if identity creation fails.
  Future<void> skipWithAnonymousAccount() async {
    final current = state;
    if (current is! DivineAuthFormState) return;
    if (current.isSubmitting || current.isSkipping) return;

    _analyticsTracker.recordStarted(
      method: AuthAnalyticsMethod.anonymous,
      flow: AuthAnalyticsFlow.signUp,
    );
    emit(
      current.copyWith(
        isSkipping: true,
        clearGeneralError: true,
        clearSignInFailureReason: true,
      ),
    );

    try {
      await _authService.createAnonymousAccount();

      Log.info(
        'Anonymous account created successfully',
        name: 'DivineAuthCubit',
        category: LogCategory.auth,
      );
      _analyticsTracker.recordCompleted(
        method: AuthAnalyticsMethod.anonymous,
        flow: AuthAnalyticsFlow.signUp,
        outcome: AuthAnalyticsOutcome.success,
        newlyRegistered: true,
      );

      // Account creation flips AuthService to `authenticated` before it
      // returns, which reroutes off the create-account screen and closes
      // this cubit. Nothing is lost: the redirect runs off auth state, and
      // no listener acts on DivineAuthSuccess here.
      emitIfOpen(const DivineAuthSuccess());
    } on UserDataCleanupException catch (error, stackTrace) {
      addError(error, stackTrace);
      _analyticsTracker.recordCompleted(
        method: AuthAnalyticsMethod.anonymous,
        flow: AuthAnalyticsFlow.signUp,
        outcome: AuthAnalyticsOutcome.failure,
        failureReason: SignInFailureReason.accountCleanupFailed,
      );
      final currentState = state;
      if (currentState is DivineAuthFormState) {
        emitIfOpen(
          currentState.copyWith(
            isSkipping: false,
            signInFailureReason: SignInFailureReason.accountCleanupFailed,
          ),
        );
      }
    } catch (e, stackTrace) {
      Log.error(
        'Anonymous account creation failed: $e',
        name: 'DivineAuthCubit',
        category: LogCategory.auth,
      );
      _analyticsTracker.recordCompleted(
        method: AuthAnalyticsMethod.anonymous,
        flow: AuthAnalyticsFlow.signUp,
        outcome: AuthAnalyticsOutcome.failure,
        failureReason: AuthAnalyticsFailureReason.anonymousCreationFailed,
      );
      // Key generation, storage, identity creation — matrix-NO
      // (Network/IO + signer). YES-narrowing deferred per #4592.
      addError(e, stackTrace);

      final currentState = state;
      if (currentState is DivineAuthFormState) {
        emitIfOpen(
          currentState.copyWith(
            isSkipping: false,
            generalError: 'Failed to create account. Please try again.',
          ),
        );
      }
    }
  }

  /// Return to form from email verification state
  void returnToForm() {
    final current = state;
    if (current is DivineAuthEmailVerification) {
      emit(
        DivineAuthFormState(
          email: current.email,
          requiresPasswordConfirmation: _requirePasswordConfirmation,
        ),
      );
    } else {
      emit(
        DivineAuthFormState(
          requiresPasswordConfirmation: _requirePasswordConfirmation,
        ),
      );
    }
  }

  /// Converts typed registration failures to user-facing messages.
  String _getLocalizedRegistrationError(HeadlessRegisterResult result) {
    switch (result.failure) {
      case KeycastRegisterFailure.emailAlreadyRegistered:
        return 'This email is already registered. Please sign in instead.';
      case KeycastRegisterFailure.invalidEmail:
        return 'Please enter a valid email address.';
      case KeycastRegisterFailure.rateLimited:
        return 'Too many attempts. Please try again later.';
      case KeycastRegisterFailure.server:
        return 'Server error. Please try again later.';
      case KeycastRegisterFailure.network:
        return 'Cannot connect to server. Please check your internet connection.';
      case KeycastRegisterFailure.unknown:
        // For unknown error codes, log it so we can add handling later
        if (result.errorCode != null &&
            result.errorCode != 'registration_failed') {
          Log.info(
            'Unhandled registration error code: ${result.errorCode}',
            name: 'DivineAuthCubit',
            category: LogCategory.auth,
          );
        }
        // Fall back to server description or generic message
        return result.errorDescription ??
            'Registration failed. Please try again.';
    }
  }
}
