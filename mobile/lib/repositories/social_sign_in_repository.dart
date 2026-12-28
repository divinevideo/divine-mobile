// ABOUTME: Turns a Google or Apple ID token into a Keycast session: Keycast
// ABOUTME: verifies the token, then the code is exchanged like a password login.

import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/social_identity_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Thrown when Keycast refused the provider's token or the code exchange
/// failed.
class SocialSignInException implements Exception {
  const SocialSignInException(this.failure, [this.cause])
    : duringTokenExchange = false;

  const SocialSignInException.tokenExchange(this.failure, this.cause)
    : duringTokenExchange = true;

  final SocialLoginFailure failure;
  final Object? cause;
  final bool duringTokenExchange;

  @override
  String toString() =>
      'SocialSignInException(${failure.name}'
      '${cause == null ? '' : ', $cause'})';
}

/// A sign-in that Keycast holds until the person enters the code it emailed
/// to the provider's address.
///
/// Keycast binds the code to the provider token and the PKCE challenge, so
/// [SocialSignInRepository.confirmMailboxCode] repeats both. Carries the ID
/// token, so [toString] names only the provider.
class SocialMailboxChallenge {
  const SocialMailboxChallenge._(this._token, this._verifier);

  final SocialIdentityToken _token;
  final String _verifier;

  SocialProvider get provider => _token.provider;

  @override
  String toString() => 'SocialMailboxChallenge(${provider.name})';
}

/// Thrown when Keycast emailed a code before it links or replaces an
/// account; continue with [SocialSignInRepository.confirmMailboxCode].
class SocialMailboxCodeRequired implements Exception {
  const SocialMailboxCodeRequired(this.challenge);

  final SocialMailboxChallenge challenge;

  @override
  String toString() => 'SocialMailboxCodeRequired(${challenge.provider.name})';
}

/// A Keycast session from a Google or Apple sign-in.
class SocialSignInResult {
  const SocialSignInResult(this.session, {required this.created});

  final KeycastSession session;

  /// Whether Keycast created the account for this sign-in.
  final bool created;
}

/// Signs in to a Keycast account with Google or Apple.
class SocialSignInRepository {
  SocialSignInRepository({
    required SocialIdentityService identityService,
    required KeycastOAuth oauthClient,
    required SharedPreferences preferences,
    String? appVersion,
  }) : _identityService = identityService,
       _oauthClient = oauthClient,
       _preferences = preferences,
       _appVersion = appVersion;

  final SocialIdentityService _identityService;
  final KeycastOAuth _oauthClient;
  final SharedPreferences _preferences;
  final String? _appVersion;

  /// Whether a sign-in button for [provider] belongs on this device.
  bool isAvailable(SocialProvider provider) =>
      _identityService.isAvailable(provider);

  /// Settles availability that depends on the running app, such as the iOS
  /// bundle Google needs or the Android package Apple needs. [isAvailable]
  /// may change afterwards.
  Future<void> confirmAvailability() => _identityService.confirmAvailability();

  /// Gets a token from [provider] and returns the Keycast session for the
  /// account it unlocks — signed in, linked by email, or newly created.
  /// The session is not saved; the caller activates it through
  /// `AuthService.signInWithDivineOAuth`.
  ///
  /// [ensureCurrent] runs once the provider returns its token, before
  /// Keycast is asked to sign in, link or create the account; throwing there
  /// stops the sign-in with nothing sent.
  ///
  /// A new account is enrolled in the Classics warmup before the code
  /// exchange, as a password sign-up is, so a failed exchange still starts
  /// its first sign-in in Classics.
  ///
  /// Throws:
  /// * [SocialIdentityException] when the provider produced no token,
  ///   including when the person cancelled.
  /// * [SocialMailboxCodeRequired] when Keycast emailed a code first.
  /// * [SocialSignInException] when Keycast refused the token or the code
  ///   could not be exchanged.
  Future<SocialSignInResult> signIn(
    SocialProvider provider, {
    required void Function() ensureCurrent,
  }) async {
    final token = await _identityService.obtainToken(provider);
    ensureCurrent();
    final (result, verifier) = await _oauthClient.headlessSocialLogin(
      provider: provider,
      idToken: token.idToken,
      rawNonce: token.rawNonce,
      authorizationCode: token.authorizationCode,
      mailboxProof: true,
      appVersion: _appVersion,
    );
    if (result.failure == SocialLoginFailure.mailboxCodeSent) {
      throw SocialMailboxCodeRequired(
        SocialMailboxChallenge._(token, verifier),
      );
    }
    return _complete(result, verifier);
  }

  /// Continues [challenge] with the [code] Keycast emailed.
  ///
  /// [ensureCurrent] runs before Keycast is asked again, as in [signIn].
  ///
  /// Throws [SocialSignInException], with
  /// [SocialLoginFailure.invalidMailboxCode] for a wrong or expired code.
  Future<SocialSignInResult> confirmMailboxCode(
    SocialMailboxChallenge challenge,
    String code, {
    required void Function() ensureCurrent,
  }) async {
    ensureCurrent();
    final token = challenge._token;
    final (result, verifier) = await _oauthClient.headlessSocialLogin(
      provider: token.provider,
      idToken: token.idToken,
      rawNonce: token.rawNonce,
      authorizationCode: token.authorizationCode,
      mailboxProof: true,
      mailboxCode: code.trim(),
      verifier: challenge._verifier,
      appVersion: _appVersion,
    );
    return _complete(result, verifier);
  }

  /// Records the person's post-signup email marketing consent choice in Keycast.
  Future<bool> recordEmailMarketingConsent({
    required String accessToken,
    required bool marketingConsent,
  }) => _oauthClient.recordEmailMarketingConsent(
    accessToken: accessToken,
    marketingConsent: marketingConsent,
    appVersion: _appVersion,
  );

  Future<SocialSignInResult> _complete(
    SocialLoginResult result,
    String verifier,
  ) async {
    final code = result.code;
    if (!result.success || code == null) {
      throw SocialSignInException(result.failure, result.errorDescription);
    }
    final pubkey = result.pubkey;
    if (result.created && pubkey != null && pubkey.isNotEmpty) {
      await ClassicsWarmup.enroll(_preferences, pubkey);
    }

    try {
      // AuthService saves the bound credentials under the activation lease,
      // so an abandoned attempt never writes a session.
      final tokens = await _oauthClient.exchangeCode(
        code: code,
        verifier: verifier,
        persistSession: false,
      );
      return SocialSignInResult(
        KeycastSession.fromTokenResponse(tokens),
        created: result.created,
      );
    } on OAuthException catch (e) {
      throw SocialSignInException.tokenExchange(SocialLoginFailure.unknown, e);
    } on Exception catch (e) {
      // exchangeCode lets transport failures through.
      throw SocialSignInException.tokenExchange(SocialLoginFailure.network, e);
      // The cubit reports programming errors from this boundary. Tag them with
      // the exchange stage, including TypeError from a malformed response.
      // ignore: avoid_catching_errors
    } on Error catch (e, stackTrace) {
      Error.throwWithStackTrace(
        SocialSignInException.tokenExchange(SocialLoginFailure.unknown, e),
        stackTrace,
      );
    }
  }
}
