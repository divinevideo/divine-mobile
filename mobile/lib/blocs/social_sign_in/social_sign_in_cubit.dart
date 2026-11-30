// ABOUTME: Runs a Google or Apple sign-in from the welcome screen: terms,
// ABOUTME: provider token, Keycast session, app sign-in.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:openvine/blocs/close_guard.dart';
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
  SocialSignInCubit({
    required SocialSignInRepository repository,
    required AuthService authService,
  }) : _repository = repository,
       _authService = authService,
       super(
         SocialSignInState(availableProviders: _offeredBy(repository)),
       );

  static List<SocialProvider> _offeredBy(SocialSignInRepository repository) => [
    for (final provider in _displayOrder)
      if (repository.isAvailable(provider)) provider,
  ];

  /// Rechecks the providers once availability that depends on the running
  /// app is settled.
  Future<void> confirmProviders() async {
    await _repository.confirmAvailability();
    emitIfOpen(
      SocialSignInState(
        availableProviders: _offeredBy(_repository),
        status: state.status,
        activeProvider: state.activeProvider,
        failureReason: state.failureReason,
      ),
    );
  }

  /// Apple first where it is offered, as Apple's guidelines show it.
  static const List<SocialProvider> _displayOrder = [
    SocialProvider.apple,
    SocialProvider.google,
  ];

  final SocialSignInRepository _repository;
  final AuthService _authService;

  Future<void> signIn(SocialProvider provider) async {
    if (state.isBusy || !state.availableProviders.contains(provider)) return;
    emit(
      state.copyWith(
        status: SocialSignInStatus.inProgress,
        activeProvider: provider,
      ),
    );

    // Taken before the provider sheet opens: a sign-out, account switch or
    // other sign-in while it or the Keycast exchange runs retires it.
    final attempt = _authService.capturePendingAuthAttempt();
    try {
      await _authService.acceptTerms();
      if (isClosed) return;
      final result = await _repository.signIn(
        provider,
        // Keycast may create or link an account, so neither a closed screen
        // nor a retired attempt may reach it.
        ensureCurrent: () {
          if (isClosed) throw const AccountActivationRetiredException();
          attempt.ensureCurrent();
        },
      );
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
        _fail(provider, SocialSignInFailureReason.failed, 'not authenticated');
        return;
      }
      emitIfOpen(state.copyWith(status: SocialSignInStatus.signedIn));
    } on SocialIdentityException catch (e) {
      switch (e.failure) {
        case SocialIdentityFailure.cancelled:
          emitIfOpen(state.copyWith(status: SocialSignInStatus.idle));
        case SocialIdentityFailure.unavailable:
          _fail(provider, SocialSignInFailureReason.unavailable, e);
        case SocialIdentityFailure.failed:
          _fail(provider, SocialSignInFailureReason.failed, e);
      }
    } on SocialSignInException catch (e) {
      _fail(provider, _reasonFor(e.failure), e);
    } on UserDataCleanupException catch (e, stackTrace) {
      addError(e, stackTrace);
      _fail(provider, SocialSignInFailureReason.accountCleanupFailed, e);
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
      _fail(provider, SocialSignInFailureReason.failed, '${e.runtimeType}');
    }
  }

  void _fail(
    SocialProvider provider,
    SocialSignInFailureReason reason,
    Object cause,
  ) {
    Log.warning(
      'Sign in with ${provider.name} failed: ${reason.name} '
      '(${_describe(cause)})',
      name: 'SocialSignInCubit',
      category: LogCategory.auth,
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

  static SocialSignInFailureReason _reasonFor(SocialLoginFailure failure) =>
      switch (failure) {
        SocialLoginFailure.accountLinkRequired =>
          SocialSignInFailureReason.accountLinkRequired,
        SocialLoginFailure.emailMissing =>
          SocialSignInFailureReason.emailMissing,
        SocialLoginFailure.emailNotVerified =>
          SocialSignInFailureReason.emailNotVerified,
        SocialLoginFailure.providerUnavailable =>
          SocialSignInFailureReason.unavailable,
        SocialLoginFailure.rateLimited => SocialSignInFailureReason.rateLimited,
        SocialLoginFailure.network => SocialSignInFailureReason.network,
        SocialLoginFailure.invalidToken ||
        SocialLoginFailure.unknown => SocialSignInFailureReason.failed,
      };
}
