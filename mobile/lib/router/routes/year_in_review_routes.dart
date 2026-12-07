// ABOUTME: Typed navigation to a creator's private recap.

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:openvine/features/year_in_review/year_in_review_page.dart';
import 'package:openvine/router/route_paths.dart';

part 'year_in_review_routes.g.dart';

List<RouteBase> yearInReviewRoutes() => $appRoutes;

@TypedGoRoute<YearInReviewRouteData>(
  path: RoutePaths.yearInReview,
  name: YearInReviewPage.routeName,
)
class YearInReviewRouteData extends GoRouteData with $YearInReviewRouteData {
  const YearInReviewRouteData();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const YearInReviewPage();
}
