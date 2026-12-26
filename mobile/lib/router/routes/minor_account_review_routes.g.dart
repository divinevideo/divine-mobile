// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'minor_account_review_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
  $minorAccountReviewWelcomeRouteData,
  $minorAccountReviewRouteData,
  $minorAccountReviewLoadingRouteData,
  $minorAccountReviewUnder13RouteData,
  $minorAccountReviewUnder13SupportRouteData,
];

RouteBase get $minorAccountReviewWelcomeRouteData => GoRouteData.$route(
  path: '/account-review/welcome',
  name: 'minor-account-review-welcome',
  hasOverriddenOnExit: false,
  parentNavigatorKey: MinorAccountReviewWelcomeRouteData.$parentNavigatorKey,
  factory: $MinorAccountReviewWelcomeRouteData._fromState,
);

mixin $MinorAccountReviewWelcomeRouteData on GoRouteData {
  static MinorAccountReviewWelcomeRouteData _fromState(GoRouterState state) =>
      const MinorAccountReviewWelcomeRouteData();

  @override
  String get location => GoRouteData.$location('/account-review/welcome');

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

RouteBase get $minorAccountReviewRouteData => GoRouteData.$route(
  path: '/account-review',
  name: 'minor-account-review',
  hasOverriddenOnExit: false,
  parentNavigatorKey: MinorAccountReviewRouteData.$parentNavigatorKey,
  factory: $MinorAccountReviewRouteData._fromState,
);

mixin $MinorAccountReviewRouteData on GoRouteData {
  static MinorAccountReviewRouteData _fromState(GoRouterState state) =>
      MinorAccountReviewRouteData(dmTap: state.uri.queryParameters['dmTap']);

  MinorAccountReviewRouteData get _self => this as MinorAccountReviewRouteData;

  @override
  String get location => GoRouteData.$location(
    '/account-review',
    queryParams: {if (_self.dmTap != null) 'dmTap': _self.dmTap},
  );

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

RouteBase get $minorAccountReviewLoadingRouteData => GoRouteData.$route(
  path: '/account-review/checking',
  name: 'minor-account-review-loading',
  hasOverriddenOnExit: false,
  parentNavigatorKey: MinorAccountReviewLoadingRouteData.$parentNavigatorKey,
  factory: $MinorAccountReviewLoadingRouteData._fromState,
);

mixin $MinorAccountReviewLoadingRouteData on GoRouteData {
  static MinorAccountReviewLoadingRouteData _fromState(GoRouterState state) =>
      const MinorAccountReviewLoadingRouteData();

  @override
  String get location => GoRouteData.$location('/account-review/checking');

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

RouteBase get $minorAccountReviewUnder13RouteData => GoRouteData.$route(
  path: '/account-review/under-13',
  name: 'minor-account-review-under13',
  hasOverriddenOnExit: false,
  parentNavigatorKey: MinorAccountReviewUnder13RouteData.$parentNavigatorKey,
  factory: $MinorAccountReviewUnder13RouteData._fromState,
);

mixin $MinorAccountReviewUnder13RouteData on GoRouteData {
  static MinorAccountReviewUnder13RouteData _fromState(GoRouterState state) =>
      const MinorAccountReviewUnder13RouteData();

  @override
  String get location => GoRouteData.$location('/account-review/under-13');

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

RouteBase get $minorAccountReviewUnder13SupportRouteData => GoRouteData.$route(
  path: '/account-review/under-13-support',
  name: 'minor-account-review-under13-support',
  hasOverriddenOnExit: false,
  parentNavigatorKey:
      MinorAccountReviewUnder13SupportRouteData.$parentNavigatorKey,
  factory: $MinorAccountReviewUnder13SupportRouteData._fromState,
);

mixin $MinorAccountReviewUnder13SupportRouteData on GoRouteData {
  static MinorAccountReviewUnder13SupportRouteData _fromState(
    GoRouterState state,
  ) => const MinorAccountReviewUnder13SupportRouteData();

  @override
  String get location =>
      GoRouteData.$location('/account-review/under-13-support');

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
