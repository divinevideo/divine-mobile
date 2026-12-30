// ABOUTME: States for Divine authentication cubit
// ABOUTME: Tracks sign in/sign up form state and email verification

part of 'divine_auth_cubit.dart';

/// Why authentication failed, mapped to localized copy by the UI.
///
/// Kept out of [KeycastLoginFailure] so the presentation layer never imports
/// the client package's taxonomy. Never carries a message string — the rule in
/// `state_management.md` (no error strings in state) is why this is an enum.
enum SignInFailureReason {
  /// Wrong credentials or no such account. Copy must not imply the account
  /// exists (keycast returns an identical 401 for both).
  invalidCredentials,

  /// The account's email is not yet verified.
  emailNotVerified,

  /// The submitted email was malformed.
  invalidEmail,

  /// Too many sign-in attempts have been made for now.
  rateLimited,

  /// A network/transport problem prevented a verdict.
  network,

  /// Outgoing account data could not be cleared before activating an account.
  accountCleanupFailed,

  /// Any other unexpected failure.
  unknown,
}

/// Why the sign-in or sign-up form shows an error that belongs to neither a
/// field nor a refused sign-in, mapped to localized copy by the UI.
enum AuthFormError {
  /// The email already has an account; the user should sign in instead.
  emailAlreadyRegistered,

  /// The server refused the email as malformed.
  invalidEmail,

  /// The server refused the password as too short or too common.
  weakPassword,

  /// Too many sign-up attempts for now.
  rateLimited,

  /// The request never reached a verdict.
  network,

  /// The sign-up was accepted, but the user has to confirm the email to get in.
  confirmationPending,

  /// Email and password were accepted, but no session could be opened.
  signInIncomplete,

  /// Any other failure, including a fault on the server's side.
  unknown,
}

/// State for Divine authentication cubit
sealed class DivineAuthState extends Equatable {
  const DivineAuthState();

  @override
  List<Object?> get props => [];
}

/// Initial state before form is ready
class DivineAuthInitial extends DivineAuthState {
  const DivineAuthInitial();
}

/// State when auth form is displayed and interactive
class DivineAuthFormState extends DivineAuthState {
  const DivineAuthFormState({
    this.email = '',
    this.password = '',
    this.confirmPassword = '',
    this.isSignIn = false,
    this.requiresPasswordConfirmation = false,
    this.emailError,
    this.passwordError,
    this.confirmPasswordError,
    this.generalError,
    this.signInFailureReason,
    this.showLoginOptionsRecovery = false,
    this.obscurePassword = true,
    this.isSubmitting = false,
    this.isSkipping = false,
    this.marketingConsent = false,
  });

  /// User's email address
  final String email;

  /// User's password
  final String password;

  /// Re-entered password for sign-up typo prevention.
  final String confirmPassword;

  /// True for sign in mode, false for sign up mode
  final bool isSignIn;

  /// Whether the current form should require confirm-password validation.
  final bool requiresPasswordConfirmation;

  /// Why the email failed validation, or null.
  final EmailValidationError? emailError;

  /// Why the password failed validation, or null.
  final PasswordValidationError? passwordError;

  /// Why the password confirmation failed validation, or null.
  final ConfirmPasswordValidationError? confirmPasswordError;

  /// Error for the form as a whole, or null.
  final AuthFormError? generalError;

  /// Typed reason sign-in or anonymous account activation failed, or null.
  ///
  /// Separate from [generalError] because the UI also offers the other ways to
  /// sign in when this is set.
  final SignInFailureReason? signInFailureReason;

  /// Whether the UI should route the user to sign in instead.
  final bool showLoginOptionsRecovery;

  /// Whether password is obscured in the UI
  final bool obscurePassword;

  /// Whether form is currently being submitted
  final bool isSubmitting;

  /// Whether anonymous account creation is in progress
  final bool isSkipping;

  /// Whether the user opted in to marketing communications at sign-up.
  ///
  /// Sign-up only and unchecked by default (explicit opt-in). Sent to keycast
  /// with headless registration and recorded on the account.
  final bool marketingConsent;

  /// Returns true if form has no validation errors and fields are filled
  bool get canSubmit =>
      email.isNotEmpty &&
      password.isNotEmpty &&
      (!requiresPasswordConfirmation || confirmPassword.isNotEmpty) &&
      emailError == null &&
      passwordError == null &&
      confirmPasswordError == null &&
      !isSubmitting &&
      !isSkipping;

  DivineAuthFormState copyWith({
    String? email,
    String? password,
    String? confirmPassword,
    bool? isSignIn,
    bool? requiresPasswordConfirmation,
    EmailValidationError? emailError,
    PasswordValidationError? passwordError,
    ConfirmPasswordValidationError? confirmPasswordError,
    AuthFormError? generalError,
    SignInFailureReason? signInFailureReason,
    bool? showLoginOptionsRecovery,
    bool? obscurePassword,
    bool? isSubmitting,
    bool? isSkipping,
    bool? marketingConsent,
    bool clearEmailError = false,
    bool clearPasswordError = false,
    bool clearConfirmPasswordError = false,
    bool clearGeneralError = false,
    bool clearSignInFailureReason = false,
  }) {
    return DivineAuthFormState(
      email: email ?? this.email,
      password: password ?? this.password,
      confirmPassword: confirmPassword ?? this.confirmPassword,
      isSignIn: isSignIn ?? this.isSignIn,
      requiresPasswordConfirmation:
          requiresPasswordConfirmation ?? this.requiresPasswordConfirmation,
      emailError: clearEmailError ? null : (emailError ?? this.emailError),
      passwordError: clearPasswordError
          ? null
          : (passwordError ?? this.passwordError),
      confirmPasswordError: clearConfirmPasswordError
          ? null
          : (confirmPasswordError ?? this.confirmPasswordError),
      generalError: clearGeneralError
          ? null
          : (generalError ?? this.generalError),
      signInFailureReason: clearSignInFailureReason
          ? null
          : (signInFailureReason ?? this.signInFailureReason),
      showLoginOptionsRecovery:
          showLoginOptionsRecovery ?? this.showLoginOptionsRecovery,
      obscurePassword: obscurePassword ?? this.obscurePassword,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSkipping: isSkipping ?? this.isSkipping,
      marketingConsent: marketingConsent ?? this.marketingConsent,
    );
  }

  @override
  List<Object?> get props => [
    email,
    password,
    confirmPassword,
    isSignIn,
    requiresPasswordConfirmation,
    emailError,
    passwordError,
    confirmPasswordError,
    generalError,
    signInFailureReason,
    showLoginOptionsRecovery,
    obscurePassword,
    isSubmitting,
    isSkipping,
    marketingConsent,
  ];
}

/// State when email verification is required after registration
class DivineAuthEmailVerification extends DivineAuthState {
  const DivineAuthEmailVerification({
    required this.email,
    required this.deviceCode,
    required this.verifier,
    this.attemptId,
  });

  /// Email address that needs verification
  final String email;

  /// Device code for polling verification status
  final String deviceCode;

  /// PKCE verifier for code exchange
  final String verifier;
  final String? attemptId;

  @override
  List<Object?> get props => [email, deviceCode, verifier, attemptId];
}

/// State after successful authentication
class DivineAuthSuccess extends DivineAuthState {
  const DivineAuthSuccess();
}
