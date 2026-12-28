part of 'social_sign_in_cubit.dart';

/// Where a Google or Apple sign-in stands.
enum SocialSignInStatus {
  /// Nothing running; the buttons can be tapped.
  idle,

  /// The provider's sheet or the Keycast round trip is running.
  inProgress,

  /// Keycast emailed a code before it links or replaces an account;
  /// [SocialSignInState.mailboxStep] holds the paused sign-in.
  awaitingMailboxCode,

  /// The emailed code is being checked.
  confirmingMailboxCode,

  /// A brand-new Google/Apple account was created; waiting for the person's
  /// email marketing consent choice before entering the app.
  awaitingMarketingConsent,

  /// Recording the email marketing consent answer and finishing sign-in.
  submittingMarketingConsent,

  /// Signed in. The router leaves the screen on its own.
  signedIn,

  /// The last attempt failed; [SocialSignInState.failureReason] says why.
  failed,
}

/// Why a Google or Apple sign-in failed, for the UI to localize.
enum SocialSignInFailureReason {
  /// The provider cannot sign in on this device or build.
  unavailable,

  /// The email belongs to an account that must be signed in with email and
  /// password.
  accountLinkRequired,

  /// The provider shared no email address.
  emailMissing,

  /// The provider has not verified the email address.
  emailNotVerified,

  /// Too many attempts for now.
  rateLimited,

  /// No connection or a timeout.
  network,

  /// The previous account's local data could not be cleared.
  accountCleanupFailed,

  /// Anything else.
  failed,
}

/// A sign-in paused until the person enters the code Keycast emailed.
class SocialMailboxStep {
  const SocialMailboxStep({required this.challenge, required this.attempt});

  /// What Keycast needs repeated with the code.
  final SocialMailboxChallenge challenge;

  /// The auth attempt taken when the sign-in started; a sign-out, account
  /// switch or other sign-in while the code is entered retires it.
  final PendingAuthAttempt attempt;

  /// Names only the provider: the challenge carries the ID token, and
  /// state text reaches crash reports.
  @override
  String toString() => 'SocialMailboxStep(${challenge.provider.name})';
}

/// A newly created social sign-in paused for an explicit email marketing
/// consent choice before entering the app.
class SocialMarketingConsentStep {
  const SocialMarketingConsentStep({
    required this.provider,
    required this.result,
    required this.attempt,
  });

  final SocialProvider provider;
  final SocialSignInResult result;
  final PendingAuthAttempt attempt;

  /// Names only the provider so session credentials never reach crash reports.
  @override
  String toString() => 'SocialMarketingConsentStep(${provider.name})';
}

class SocialSignInState extends Equatable {
  const SocialSignInState({
    required this.availableProviders,
    this.status = SocialSignInStatus.idle,
    this.activeProvider,
    this.failureReason,
    this.mailboxStep,
    this.mailboxCodeRejected = false,
    this.marketingConsentStep,
  });

  /// Providers to offer, in display order. Empty when the feature is off.
  final List<SocialProvider> availableProviders;
  final SocialSignInStatus status;

  /// The provider of the running or last attempt.
  final SocialProvider? activeProvider;

  /// Set only when [status] is [SocialSignInStatus.failed].
  final SocialSignInFailureReason? failureReason;

  /// Set only while [status] is [SocialSignInStatus.awaitingMailboxCode] or
  /// [SocialSignInStatus.confirmingMailboxCode].
  final SocialMailboxStep? mailboxStep;

  /// Whether Keycast rejected the last code entered as wrong or expired.
  final bool mailboxCodeRejected;

  /// Set only while [status] is [SocialSignInStatus.awaitingMarketingConsent]
  /// or [SocialSignInStatus.submittingMarketingConsent].
  final SocialMarketingConsentStep? marketingConsentStep;

  /// Whether the code screen belongs on top.
  bool get needsMailboxCode =>
      status == SocialSignInStatus.awaitingMailboxCode ||
      status == SocialSignInStatus.confirmingMailboxCode;

  /// Whether the post-signup email marketing consent sheet belongs on top.
  bool get needsMarketingConsent =>
      status == SocialSignInStatus.awaitingMarketingConsent ||
      status == SocialSignInStatus.submittingMarketingConsent;

  /// Whether the buttons must stay disabled.
  bool get isBusy =>
      status == SocialSignInStatus.inProgress ||
      status == SocialSignInStatus.signedIn ||
      needsMailboxCode ||
      needsMarketingConsent;

  /// [failureReason], [mailboxStep], [mailboxCodeRejected], and
  /// [marketingConsentStep] are not carried over: each belongs only to the
  /// status it is passed with.
  SocialSignInState copyWith({
    SocialSignInStatus? status,
    SocialProvider? activeProvider,
    SocialSignInFailureReason? failureReason,
    SocialMailboxStep? mailboxStep,
    bool mailboxCodeRejected = false,
    SocialMarketingConsentStep? marketingConsentStep,
  }) => SocialSignInState(
    availableProviders: availableProviders,
    status: status ?? this.status,
    activeProvider: activeProvider ?? this.activeProvider,
    failureReason: failureReason,
    mailboxStep: mailboxStep,
    mailboxCodeRejected: mailboxCodeRejected,
    marketingConsentStep: marketingConsentStep,
  );

  @override
  List<Object?> get props => [
    availableProviders,
    status,
    activeProvider,
    failureReason,
    mailboxStep,
    mailboxCodeRejected,
    marketingConsentStep,
  ];
}
