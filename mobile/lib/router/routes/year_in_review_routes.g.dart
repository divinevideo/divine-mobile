// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'year_in_review_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$yearInReviewRouteData];

RouteBase get $yearInReviewRouteData => GoRouteData.$route(
  path: '/year-in-review',
  name: 'year-in-review',
  hasOverriddenOnExit: false,
  factory: $YearInReviewRouteData._fromState,
);

mixin $YearInReviewRouteData on GoRouteData {
  static YearInReviewRouteData _fromState(GoRouterState state) =>
      const YearInReviewRouteData();

  @override
  String get location => GoRouteData.$location('/year-in-review');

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
