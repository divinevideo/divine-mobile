// ABOUTME: Google OAuth client IDs and Apple's Android web flow settings.
// ABOUTME: All are public, and each must agree with Keycast's configuration.

/// Google and Apple clients the app signs in with.
///
/// While a Google value is empty, Google sign-in is reported unavailable on
/// that platform instead of failing inside the plugin. On Android, Apple is
/// offered only in [appleAndroidPackages].
abstract final class SocialSignInConfig {
  /// The web client ID. Google issues every ID token for this audience, on
  /// iOS and Android alike, and Keycast accepts it as the token's `aud`.
  static const googleServerClientId =
      '972941478875-rgd0b5c9fs0s5nlf1fm5f9qe9ag7aslo.apps.googleusercontent.com';

  /// iOS client IDs by bundle ID: each Xcode configuration ships its own
  /// bundle, while the backend environment can change at runtime. Each one
  /// needs its reversed form as a URL scheme in `ios/Runner/Info.plist`.
  ///
  /// The staging bundle has no iOS client, so Debug builds show no Google
  /// button.
  static const googleIosClientIds = <String, String>{
    'co.openvine.app': '972941478875-ola2pqhk40lo1gbo4jdlir5nrftnriha.apps.googleusercontent.com',
  };

  /// Apple Services ID for Android, which has no native Apple sheet. Apple's
  /// page opens in a Custom Tab and issues the token to this ID.
  static const appleAndroidServicesId = 'co.openvine.app.android';

  /// Keycast's return URL, registered for [appleAndroidServicesId]. Apple
  /// posts its answer there and Keycast opens the app named in `state`.
  static const appleAndroidRedirectUri =
      'https://login.divine.video/api/headless/social-login/apple/callback';

  /// Android packages Keycast hands Apple's answer to. Only the Play package:
  /// Keycast opens whatever app is installed under it, so Android Debug
  /// builds (`co.openvine.app.staging`) show no Apple button.
  static const appleAndroidPackages = <String>{'co.openvine.app'};
}
