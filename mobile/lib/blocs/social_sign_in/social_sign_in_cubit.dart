// ABOUTME: Runs a Google or Apple sign-in from the welcome screen: terms,
// ABOUTME: provider token, Keycast session, app sign-in.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/observability/auth_analytics_tracker.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/repositories/hosted_sign_in_repository.dart';
import 'package:openvine/repositories/social_sign_in_repository.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/social_identity_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:unified_logger/unified_logger.dart';

part 'social_sign_in_state.dart';

/// An unexpected sign-in failure, reduced to its type so that server or
/// plugin text never reaches a log.
class UnexpectedSocialSignInFailure implements Exception {
  const UnexpectedSocialSignInFailure(this.causeType);

  final Type causeType;

  @override
  String toString() => 'UnexpectedSocialSignInFailure($causeType)';
}

/// Signs in with Google or Apple.
///
/// Tapping a provider counts as accepting the terms, like the other buttons
/// on the welcome screen. On success the auth state flips and the router
/// leaves the screen; this cubit only reports progress and failures.
class SocialSignInCubit extends Cubit<SocialSignInState>
    with CloseGuardedEmit<SocialSignInState> {
  /// [displayOrder] is the order the buttons appear in; providers the
  /// device cannot use are left out of it.
  SocialSignInCubit({
    required SocialSignInRepository repository,
    required AuthService authService,
    required List<SocialProvider> displayOrder,
    required AuthAnalyticsTracker analyticsTracker,
    HostedSignInRepository? hostedRepository,
  }) : _hostedRepository = hostedRepository,
       _repository = repository,
       _authService = authService,
       _displayOrder = displayOrder,
       _analyticsTracker = analyticsTracker,
       super(
         SocialSignInState(
           availableProviders: _offeredBy(repository, displayOrder),
         ),
       );

  static List<SocialProvider> _offeredBy(
    SocialSignInRepository repository,
    List<SocialProvider> displayOrder,
  ) => [
    for (final provider in displayOrder)
      if (repository.isAvailable(provider)) provider,
  ];

  /// Rechecks the providers once availability that depends on the running
  /// app is settled.
  Future<void> confirmProviders() async {
    await _repository.confirmAvailability();
    emitIfOpen(
      SocialSignInState(
        availableProviders: _offeredBy(_repository, _displayOrder),
        status: state.status,
        activeProvider: state.activeProvider,
        failureReason: state.failureReason,
        mailboxStep: state.mailboxStep,
        mailboxCodeRejected: state.mailboxCodeRejected,
        marketingConsentStep: state.marketingConsentStep,
      ),
    );
  }

  final List<SocialProvider> _displayOrder;
  final SocialSignInRepository _repository;
  final AuthService _authService;
  final AuthAnalyticsTracker _analyticsTracker;

  final HostedSignInRepository? _hostedRepository;
  SignInWindow? _window;

  bool get offersHostedSignIn => _hostedRepository != null;

  /// Keycast owns provider selection and any hosted mailbox challenge.
  /// Its callback does not identify the provider or whether this was a
  /// registration, so do not attribute it to a particular native button.
  Future<void> signInHosted() async {
    final repository = _hostedRepository;
    if (repository == null || state.isBusy) return;
    // A hosted attempt has no active native provider, even on a retry.
    emit(
      SocialSignInState(
        availableProviders: state.availableProviders,
        status: SocialSignInStatus.inProgress,
      ),
    );
    try {
      final attempt = _authService.capturePendingAuthAttempt();
      final window = _window = repository.openWindow();
      await _authService.acceptTerms();
      _ensureCurrent(attempt);
      final session = await repository.signIn(
        window,
        ensureCurrent: () => _ensureCurrent(attempt),
      );
      _ensureCurrent(attempt);
      if (session == null) {
        emitIfOpen(state.copyWith(status: SocialSignInStatus.idle));
        return;
      }
      await _authService.signInWithDivineOAuth(
        session,
        pendingAttempt: attempt,
      );
      if (!_authService.isAuthenticated) {
        _hostedFailure(SocialSignInFailureReason.failed);
        return;
      }
      emitIfOpen(state.copyWith(status: SocialSignInStatus.signedIn));
    } on AccountActivationRetiredException {
      emitIfOpen(state.copyWith(status: SocialSignInStatus.idle));
    } on UserDataCleanupException {
      _hostedFailure(SocialSignInFailureReason.accountCleanupFailed);
    } catch (error, stackTrace) {
      // Neither the callback URL nor provider response text may reach logs.
      addError(UnexpectedSocialSignInFailure(error.runtimeType), stackTrace);
      _hostedFailure(SocialSignInFailureReason.failed);
    } finally {
      _window?.close();
      _window = null;
    }
  }

  void _hostedFailure(SocialSignInFailureReason reason) {
    emitIfOpen(
      state.copyWith(status: SocialSignInStatus.failed, failureReason: reason),
    );
  }

  @override
  Future<void> close() {
    _window?.close();
    _window = null;
    return super.close();
  }

  static AuthAnalyticsMethod _methodFor(SocialProvider provider) =>
      switch (provider) {
        SocialProvider.google => AuthAnalyticsMethod.google,
        SocialProvider.apple => AuthAnalyticsMethod.apple,
      };

  /// Digits in the code Keycast emails.
  static const mailboxCodeLength = 6;

  /// The only shape Keycast accepts; anything else counts as a failed try.
  static final RegExp _mailboxCodePattern = RegExp(
    '^[0-9]{$mailboxCodeLength}\$',
  );

  /// Spacing copied along with the code, as in "482 913", is not part of it.
  static final RegExp _whitespace = RegExp(r'\s');

  /// Whether [code], ignoring spacing, has the shape Keycast accepts.
  static bool isMailboxCodeShaped(String code) =>
      _mailboxCodePattern.hasMatch(code.replaceAll(_whitespace, ''));

  Future<void> signIn(SocialProvider provider) async {
    if (state.isBusy || !state.availableProviders.contains(provider)) return;
    _analyticsTracker.recordStarted(
      method: _methodFor(provider),
      flow: AuthAnalyticsFlow.social,
    );
    emit(
      state.copyWith(
        status: SocialSignInStatus.inProgress,
        activeProvider: provider,
      ),
    );

    // Taken before the provider sheet opens: a sign-out, account switch or
    // other sign-in while it, the emailed code or the Keycast exchange runs
    // retires it.
    final attempt = _authService.capturePendingAuthAttempt();
    var stage = AuthAnalyticsFailureStage.terms;
    await _guard(provider, () => stage, () async {
      await _authService.acceptTerms();
      if (isClosed) return;
      stage = AuthAnalyticsFailureStage.provider;
      final SocialSignInResult result;
      try {
        result = await _repository.signIn(
          provider,
          // Keycast may create or link an account, so neither a closed
          // screen nor a retired attempt may reach it.
          ensureCurrent: () {
            _ensureCurrent(attempt);
            stage = AuthAnalyticsFailureStage.keycast;
          },
        );
      } on SocialMailboxCodeRequired catch (e) {
        // A newer auth action during the request makes the code useless.
        _ensureCurrent(attempt);
        _analyticsTracker.recordCompleted(
          method: _methodFor(provider),
          flow: AuthAnalyticsFlow.social,
          outcome: AuthAnalyticsOutcome.verificationRequired,
        );
        emitIfOpen(
          state.copyWith(
            status: SocialSignInStatus.awaitingMailboxCode,
            mailboxStep: SocialMailboxStep(
              challenge: e.challenge,
              attempt: attempt,
            ),
          ),
        );
        return;
      }
      stage = AuthAnalyticsFailureStage.sessionActivation;
      await _afterAuthenticated(provider, result, attempt);
    });
  }

  /// Continues the paused sign-in with the [code] Keycast emailed.
  ///
  /// A wrong or expired code keeps the code screen open with
  /// [SocialSignInState.mailboxCodeRejected] set. A code that is not six
  /// digits is rejected without asking Keycast, which would count it against
  /// the account's sign-in attempts.
  Future<void> submitMailboxCode(String code) async {
    final step = state.mailboxStep;
    final normalized = code.replaceAll(_whitespace, '');
    if (state.status != SocialSignInStatus.awaitingMailboxCode ||
        step == null ||
        normalized.isEmpty) {
      return;
    }
    if (!_mailboxCodePattern.hasMatch(normalized)) {
      emit(
        state.copyWith(
          status: SocialSignInStatus.awaitingMailboxCode,
          mailboxStep: step,
          mailboxCodeRejected: true,
        ),
      );
      return;
    }
    final provider = step.challenge.provider;
    emit(
      state.copyWith(
        status: SocialSignInStatus.confirmingMailboxCode,
        mailboxStep: step,
      ),
    );
    var stage = AuthAnalyticsFailureStage.mailboxCode;
    await _guard(provider, () => stage, () async {
      final SocialSignInResult result;
      try {
        result = await _repository.confirmMailboxCode(
          step.challenge,
          normalized,
          ensureCurrent: () => _ensureCurrent(step.attempt),
        );
      } on SocialSignInException catch (e, stackTrace) {
        if (!_isConfirming(step)) {
          _reportTokenExchangeError(e, stackTrace);
          return;
        }
        if (e.failure != SocialLoginFailure.invalidMailboxCode) rethrow;
        _ensureCurrent(step.attempt);
        _analyticsTracker.recordCompleted(
          method: _methodFor(provider),
          flow: AuthAnalyticsFlow.social,
          outcome: AuthAnalyticsOutcome.verificationRejected,
          failureReason: SocialLoginFailure.invalidMailboxCode,
          failureStage: AuthAnalyticsFailureStage.mailboxCode,
        );
        Log.info(
          'Sign in with ${provider.name}: mailbox code rejected',
          name: 'SocialSignInCubit',
          category: LogCategory.auth,
        );
        emitIfOpen(
          state.copyWith(
            status: SocialSignInStatus.awaitingMailboxCode,
            mailboxStep: step,
            mailboxCodeRejected: true,
          ),
        );
        return;
      } on Object catch (e, stackTrace) {
        if (_isConfirming(step)) rethrow;
        // The person left the code step, and a newer sign-in may own the
        // state: report a programming error without touching it.
        if (e is Error) addError(e, stackTrace);
        return;
      }
      // The person left the code step while the code was checked.
      if (!_isConfirming(step)) return;
      stage = AuthAnalyticsFailureStage.sessionActivation;
      await _afterAuthenticated(provider, result, step.attempt);
    });
  }

  Future<void> _afterAuthenticated(
    SocialProvider provider,
    SocialSignInResult result,
    PendingAuthAttempt attempt,
  ) async {
    final accessToken = result.session.accessToken;
    if (result.created && accessToken != null && accessToken.isNotEmpty) {
      _ensureCurrent(attempt);
      emitIfOpen(
        state.copyWith(
          status: SocialSignInStatus.awaitingMarketingConsent,
          marketingConsentStep: SocialMarketingConsentStep(
            provider: provider,
            result: result,
            attempt: attempt,
          ),
        ),
      );
      return;
    }
    await _activate(provider, result, attempt);
  }

  /// Records the person's post-signup email marketing consent answer (best-effort)
  /// and finishes signing them in. A network failure never blocks sign-in.
  Future<void> submitMarketingConsent(bool optedIn) async {
    final step = state.marketingConsentStep;
    if (state.status != SocialSignInStatus.awaitingMarketingConsent ||
        step == null) {
      return;
    }
    emit(
      state.copyWith(
        status: SocialSignInStatus.submittingMarketingConsent,
        marketingConsentStep: step,
      ),
    );
    await _guard(
      step.provider,
      () => AuthAnalyticsFailureStage.sessionActivation,
      () async {
        _ensureCurrent(step.attempt);
        final token = step.result.session.accessToken;
        if (token != null && token.isNotEmpty) {
          try {
            await _repository.recordEmailMarketingConsent(
              accessToken: token,
              marketingConsent: optedIn,
            );
          } catch (e) {
            Log.warning(
              'Post-signup email consent record failed (${e.runtimeType}); continuing sign-in',
              name: 'SocialSignInCubit',
              category: LogCategory.auth,
            );
          }
        }
        _ensureCurrent(step.attempt);
        await _activate(step.provider, step.result, step.attempt);
      },
    );
  }

  /// Finishes sign-in without recording a marketing consent answer when the
  /// sheet is dismissed.
  Future<void> skipMarketingConsent() async {
    final step = state.marketingConsentStep;
    if (state.status != SocialSignInStatus.awaitingMarketingConsent ||
        step == null) {
      return;
    }
    emit(
      state.copyWith(
        status: SocialSignInStatus.submittingMarketingConsent,
        marketingConsentStep: step,
      ),
    );
    await _guard(
      step.provider,
      () => AuthAnalyticsFailureStage.sessionActivation,
      () async {
        _ensureCurrent(step.attempt);
        await _activate(step.provider, step.result, step.attempt);
      },
    );
  }

  /// Drops the paused sign-in when the person leaves the code screen,
  /// including the answer to a code still being checked.
  void cancelMailboxCode() {
    if (!state.needsMailboxCode) return;
    final provider = state.mailboxStep?.challenge.provider;
    if (provider != null) {
      _analyticsTracker.recordCompleted(
        method: _methodFor(provider),
        flow: AuthAnalyticsFlow.social,
        outcome: AuthAnalyticsOutcome.cancelled,
      );
    }
    emitIfOpen(state.copyWith(status: SocialSignInStatus.idle));
  }

  bool _isConfirming(SocialMailboxStep step) =>
      state.status == SocialSignInStatus.confirmingMailboxCode &&
      identical(state.mailboxStep, step);

  void _ensureCurrent(PendingAuthAttempt attempt) {
    if (isClosed) throw const AccountActivationRetiredException();
    attempt.ensureCurrent();
  }

  Future<void> _activate(
    SocialProvider provider,
    SocialSignInResult result,
    PendingAuthAttempt attempt,
  ) async {
    // The screen that started this attempt is gone, so it no longer owns
    // the sign-in; the unsaved session is dropped with it.
    if (isClosed) return;
    await _authService.signInWithDivineOAuth(
      result.session,
      newlyRegistered: result.created,
      pendingAttempt: attempt,
    );
    // signInWithDivineOAuth reports most failures through the auth state
    // instead of throwing.
    if (!_authService.isAuthenticated) {
      _fail(
        provider,
        SocialSignInFailureReason.failed,
        'not authenticated',
        AuthAnalyticsFailureStage.sessionActivation,
      );
      return;
    }
    _analyticsTracker.recordCompleted(
      method: _methodFor(provider),
      flow: AuthAnalyticsFlow.social,
      outcome: AuthAnalyticsOutcome.success,
      newlyRegistered: result.created,
    );
    emitIfOpen(state.copyWith(status: SocialSignInStatus.signedIn));
  }

  /// Runs one Keycast step and turns its failures into state.
  Future<void> _guard(
    SocialProvider provider,
    AuthAnalyticsFailureStage Function() readStage,
    Future<void> Function() step,
  ) async {
    try {
      await step();
    } on SocialIdentityException catch (e) {
      switch (e.failure) {
        case SocialIdentityFailure.cancelled:
          // On Android every way Apple's page closes reads as a cancel, so a
          // broken rollout would otherwise leave no trace.
          Log.info(
            'Sign in with ${provider.name}: cancelled',
            name: 'SocialSignInCubit',
            category: LogCategory.auth,
          );
          _analyticsTracker.recordCompleted(
            method: _methodFor(provider),
            flow: AuthAnalyticsFlow.social,
            outcome: AuthAnalyticsOutcome.cancelled,
          );
          emitIfOpen(state.copyWith(status: SocialSignInStatus.idle));
        case SocialIdentityFailure.unavailable:
          _fail(
            provider,
            SocialSignInFailureReason.unavailable,
            e,
            AuthAnalyticsFailureStage.provider,
          );
        case SocialIdentityFailure.failed:
          _fail(
            provider,
            SocialSignInFailureReason.failed,
            e,
            AuthAnalyticsFailureStage.provider,
          );
      }
    } on SocialSignInException catch (e, stackTrace) {
      _reportTokenExchangeError(e, stackTrace);
      _fail(
        provider,
        _reasonFor(e.failure),
        e,
        e.duringTokenExchange
            ? AuthAnalyticsFailureStage.tokenExchange
            : readStage(),
      );
    } on UserDataCleanupException catch (e, stackTrace) {
      addError(e, stackTrace);
      _fail(
        provider,
        SocialSignInFailureReason.accountCleanupFailed,
        e,
        readStage(),
      );
    } on AccountActivationRetiredException {
      // A newer sign-in, sign-out or account switch took over; it reports
      // its own outcome.
      emitIfOpen(state.copyWith(status: SocialSignInStatus.idle));
    } catch (e, stackTrace) {
      // The bloc observer logs what addError gets. An exception's text can
      // come from a server or plugin, so only its type goes there; a
      // programming error keeps its own object for crash reporting.
      addError(
        e is Error ? e : UnexpectedSocialSignInFailure(e.runtimeType),
        stackTrace,
      );
      // A thrown string would otherwise be logged verbatim.
      _fail(
        provider,
        SocialSignInFailureReason.failed,
        '${e.runtimeType}',
        readStage(),
      );
    }
  }

  void _reportTokenExchangeError(
    SocialSignInException error,
    StackTrace stackTrace,
  ) {
    final cause = error.cause;
    if (!error.duringTokenExchange || cause is! Error) return;

    const context = 'SocialSignInCubit.tokenExchange';
    final sanitized = UnexpectedSocialSignInFailure(cause.runtimeType);
    // Preserve the crash-reporting classification and stack without sending
    // the original exception's message, which may contain response data.
    addError(
      asReportableError(cause, context: context) == null
          ? sanitized
          : Reportable(sanitized, context: context),
      stackTrace,
    );
  }

  void _fail(
    SocialProvider provider,
    SocialSignInFailureReason reason,
    Object cause,
    AuthAnalyticsFailureStage stage,
  ) {
    Log.warning(
      'Sign in with ${provider.name} failed: ${reason.name} '
      '(${_describe(cause)})',
      name: 'SocialSignInCubit',
      category: LogCategory.auth,
    );
    _analyticsTracker.recordCompleted(
      method: _methodFor(provider),
      flow: AuthAnalyticsFlow.social,
      outcome: AuthAnalyticsOutcome.failure,
      failureReason: reason,
      failureStage: stage,
    );
    emitIfOpen(
      state.copyWith(status: SocialSignInStatus.failed, failureReason: reason),
    );
  }

  /// Typed detail only: provider and server messages can carry tokens,
  /// email or response bodies, so their text never reaches the log.
  static String _describe(Object cause) => switch (cause) {
    SocialIdentityException(:final failure) =>
      'SocialIdentityException ${failure.name}',
    SocialSignInException(:final failure, :final cause) =>
      'SocialSignInException ${failure.name}'
          '${cause == null ? '' : ' after ${cause.runtimeType}'}',
    String() => cause,
    _ => '${cause.runtimeType}',
  };

  static SocialSignInFailureReason _reasonFor(
    SocialLoginFailure failure,
  ) => switch (failure) {
    SocialLoginFailure.accountLinkRequired =>
      SocialSignInFailureReason.accountLinkRequired,
    SocialLoginFailure.emailMissing => SocialSignInFailureReason.emailMissing,
    SocialLoginFailure.emailNotVerified =>
      SocialSignInFailureReason.emailNotVerified,
    SocialLoginFailure.providerUnavailable =>
      SocialSignInFailureReason.unavailable,
    // Only sent after the person entered a code; a second request for
    // one, or a code rejected outside the code screen, is unexpected.
    SocialLoginFailure.mailboxCodeSent ||
    SocialLoginFailure.invalidMailboxCode => SocialSignInFailureReason.failed,
    SocialLoginFailure.rateLimited => SocialSignInFailureReason.rateLimited,
    SocialLoginFailure.network => SocialSignInFailureReason.network,
    SocialLoginFailure.invalidToken ||
    SocialLoginFailure.unknown => SocialSignInFailureReason.failed,
  };
}
