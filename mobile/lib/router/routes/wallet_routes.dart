// ABOUTME: Compile-time-gated typed GoRoute for the Cashu wallet hub (/wallet).
// ABOUTME: Registered only when kZapWalletCompiled is true (Zapstore APK).

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/config/wallet_build_config.dart';
import 'package:openvine/features/wallet/screens/wallet_screen.dart';

part 'wallet_routes.g.dart';

/// Wallet routes, registered only when [enabled] is `true`.
///
/// The caller also gates on [kZapWalletCompiled] directly so release builds
/// without `ENABLE_ZAP_WALLET=true` tree-shake the entire wallet UI graph out.
List<RouteBase> walletRoutes({bool enabled = kZapWalletCompiled}) =>
    enabled ? $appRoutes : const <RouteBase>[];

/// Typed GoRoute for [WalletScreen] (`/wallet`).
@TypedGoRoute<WalletRouteData>(
  path: WalletScreen.path,
  name: WalletScreen.routeName,
)
class WalletRouteData extends GoRouteData with $WalletRouteData {
  /// Creates a [WalletRouteData].
  const WalletRouteData();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const WalletScreen();
}
