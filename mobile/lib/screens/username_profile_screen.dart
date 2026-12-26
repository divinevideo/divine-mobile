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

class UsernameProfileScreen extends StatefulWidget {
  static const routeName = 'username-profile';

  const UsernameProfileScreen({required this.username, super.key});

  final String username;

  @override
  State<UsernameProfileScreen> createState() => _UsernameProfileScreenState();
}

class _UsernameProfileScreenState extends State<UsernameProfileScreen> {
  bool _didNavigate = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Subscribe to ModalRoute.isCurrent so if the lookup completed while a
    // modal or pushed overlay obscured this route, resuming visibility still
    // completes navigation instead of stranding the user on a spinner.
    if (ModalRoute.isCurrentOf(context) == true) {
      final state = context.read<UsernameProfileCubit>().state;
      if (state is UsernameProfileReady && !_didNavigate) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _navigateIfCurrent(state);
        });
      }
    }
  }

  void _navigateIfCurrent(UsernameProfileReady state) {
    if (_didNavigate || ModalRoute.isCurrentOf(context) != true) return;
    _didNavigate = true;
    if (isSignedInProfileNpub(context, state.npub)) {
      GoRouter.of(context).go(ProfileScreenRouter.pathForNpub(state.npub));
    } else {
      context.pushReplacement(OtherProfileRouteData(npub: state.npub).location);
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<UsernameProfileCubit, UsernameProfileState>(
        listener: (context, state) {
          if (state is UsernameProfileReady) {
            _navigateIfCurrent(state);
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
                      context.read<UsernameProfileCubit>().resolve(
                        widget.username,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}
