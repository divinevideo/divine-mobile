// ABOUTME: Displays bounded username-profile loading and a retryable error before navigation.
// ABOUTME: Mirrors ShortLinkScreen for OS-level /u/:username deep links.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/username_profile/username_profile_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/utils/external_link_launcher.dart'
    show isSignedInProfileNpub;
import 'package:openvine/widgets/branded_loading_scaffold.dart';

class UsernameProfileScreen extends StatelessWidget {
  static const routeName = 'username-profile';

  const UsernameProfileScreen({required this.username, super.key});

  final String username;

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<UsernameProfileCubit, UsernameProfileState>(
        listener: (context, state) {
          if (state is! UsernameProfileReady ||
              ModalRoute.of(context)?.isCurrent != true) {
            return;
          }
          if (isSignedInProfileNpub(context, state.npub)) {
            GoRouter.of(
              context,
            ).go(ProfileScreenRouter.pathForNpub(state.npub));
          } else {
            context.pushReplacement(
              OtherProfileRouteData(npub: state.npub).location,
            );
          }
        },
        builder: (context, state) {
          if (state is UsernameProfileLoading ||
              state is UsernameProfileReady) {
            return const BrandedLoadingScaffold();
          }
          return Scaffold(
            backgroundColor: context.vineColors.background,
            appBar: DiVineAppBar(
              title: context.l10n.routeErrorTitle,
              showBackButton: true,
              onBackPressed: () => context.safePop(),
            ),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 24,
                children: [
                  Text(context.l10n.commonSomethingWentWrong),
                  DivineButton(
                    label: context.l10n.commonRetry,
                    onPressed: () => unawaited(
                      context.read<UsernameProfileCubit>().resolve(username),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}
