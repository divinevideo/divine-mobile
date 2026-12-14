// ABOUTME: Compile-time build configuration for the Cashu wallet and Zaps.
// ABOUTME: Defaults off so iOS/macOS/Play AOT builds tree-shake all wallet code.

/// Compile-time gate for Cashu ecash wallet and Zap support.
///
/// Defaults to `false` so App Store (iOS/macOS) and Google Play builds compile
/// out all wallet screens, BLoCs, routes, and Cashu packages via Dart AOT
/// tree-shaking. Enabled only on Zapstore APK builds via
/// `--dart-define=ENABLE_ZAP_WALLET=true`.
const bool kZapWalletCompiled = bool.fromEnvironment('ENABLE_ZAP_WALLET');

/// Optional single preset default Cashu mint URL (Decision D1).
///
/// Set in Zapstore builds (`https://mint.minibits.cash/Bitcoin`) via
/// `--dart-define=ZAP_DEFAULT_MINT_URL=...`. Empty by default.
const String kZapDefaultMintUrl = String.fromEnvironment(
  'ZAP_DEFAULT_MINT_URL',
);

/// Optional D14 Lightning-address API base URL (e.g. `https://names.divine.video`).
const String kZapLightningAddressApiBaseUrl = String.fromEnvironment(
  'ZAP_LIGHTNING_ADDRESS_API_BASE_URL',
);

/// Whether NIP-61 `10019` publication and `9321` Nutzap sending are enabled.
///
/// Kept `false` by default until `divine-funnelcake` D8 migration `000366` is
/// live on `wss://relay.divine.video`.
const bool kZapNutzapsEnabled = bool.fromEnvironment('ENABLE_ZAP_NUTZAPS');

/// Wallet & zap `sign_event` kinds requested at sign-in on prompting signers
/// (Amber NIP-55 and NIP-46 `nostrconnect://`) when [kZapWalletCompiled] is
/// enabled (Decision D3a).
const List<int> kWalletSignInPermissionKinds = <int>[
  17375,
  10019,
  7375,
  7376,
  9321,
  9734,
  5,
];

/// Default NIP-46 `nostrconnect://` permission list including wallet/zap kinds
/// (Decision D3a), passed only when [kZapWalletCompiled] is `true`.
const String kNostrConnectWalletPermissions =
    'sign_event:0,sign_event:1,sign_event:3,sign_event:6,sign_event:7,'
    'sign_event:34236,sign_event:17375,sign_event:10019,sign_event:7375,'
    'sign_event:7376,sign_event:9321,sign_event:9734,sign_event:5,'
    'nip44_encrypt,nip44_decrypt';

/// Returns the configured default mint URL, or `null` if unset.
String? configuredZapDefaultMintUrl() =>
    kZapDefaultMintUrl.isEmpty ? null : kZapDefaultMintUrl;

/// Returns the configured D14 Lightning-address API base URL, or `null`.
String? configuredZapLightningAddressApiBaseUrl() =>
    kZapLightningAddressApiBaseUrl.isEmpty
    ? null
    : kZapLightningAddressApiBaseUrl;

/// Returns whether NIP-61 Nutzap sends/receives are enabled in this build.
bool configuredZapNutzapsEnabled() => kZapNutzapsEnabled;

/// Returns wallet `sign_event` kinds for NIP-55 sign-in when compiled in.
List<int> configuredWalletSignInPermissionKinds() =>
    kZapWalletCompiled ? kWalletSignInPermissionKinds : const <int>[];

/// Returns NIP-46 `nostrconnect://` permissions including wallet kinds when
/// compiled in, or `null` to keep the default non-wallet permission set.
String? configuredNostrConnectWalletPermissions() =>
    kZapWalletCompiled ? kNostrConnectWalletPermissions : null;
