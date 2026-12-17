// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$walletRouteData];

RouteBase get $walletRouteData => GoRouteData.$route(
  path: '/wallet',
  name: 'wallet',
  hasOverriddenOnExit: false,
  factory: $WalletRouteData._fromState,
);

mixin $WalletRouteData on GoRouteData {
  static WalletRouteData _fromState(GoRouterState state) =>
      const WalletRouteData();

  @override
  String get location => GoRouteData.$location('/wallet');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}
