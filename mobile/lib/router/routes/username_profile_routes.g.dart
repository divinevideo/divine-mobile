// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'username_profile_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$usernameProfileRouteData];

RouteBase get $usernameProfileRouteData => GoRouteData.$route(
  path: '/u/:username',
  name: 'username-profile',
  hasOverriddenOnExit: false,
  factory: $UsernameProfileRouteData._fromState,
);

mixin $UsernameProfileRouteData on GoRouteData {
  static UsernameProfileRouteData _fromState(GoRouterState state) =>
      UsernameProfileRouteData(username: state.pathParameters['username']!);

  UsernameProfileRouteData get _self => this as UsernameProfileRouteData;

  @override
  String get location =>
      GoRouteData.$location('/u/${Uri.encodeComponent(_self.username)}');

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
