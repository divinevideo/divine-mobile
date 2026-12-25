// ABOUTME: Typed route and composition root for incoming /u/:username profile links.
// ABOUTME: Validates the username segment before starting NIP-05 lookup.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:openvine/blocs/username_profile/username_profile_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/route_error_screen.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/username_profile_screen.dart';
import 'package:openvine/utils/divine_profile_url.dart';

part 'username_profile_routes.g.dart';

List<RouteBase> usernameProfileRoutes() => $appRoutes;

@TypedGoRoute<UsernameProfileRouteData>(
  path: RoutePaths.profileUsername,
  name: UsernameProfileScreen.routeName,
)
class UsernameProfileRouteData extends GoRouteData
    with $UsernameProfileRouteData {
  const UsernameProfileRouteData({required this.username});

  final String username;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    final incoming = state.uri.hasScheme
        ? state.uri
        : Uri.tryParse('https://divine.video${state.uri}');
    final canonical = incoming == null
        ? null
        : divineProfileUsernameForUri(incoming);
    if (canonical == null || canonical != username.toLowerCase()) {
      return RouteErrorScreen(message: context.l10n.routeUnknownPath);
    }

    return BlocProvider<UsernameProfileCubit>(
      key: ValueKey(canonical),
      create: (_) {
        final cubit = UsernameProfileCubit();
        unawaited(cubit.resolve(canonical));
        return cubit;
      },
      child: UsernameProfileScreen(username: canonical),
    );
  }
}
