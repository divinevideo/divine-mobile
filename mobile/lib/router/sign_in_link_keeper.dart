// ABOUTME: Keeps shared destinations in memory through sign-in and account gates.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/router/app_router.dart';
import 'package:openvine/router/auth_entry_redirect.dart';
import 'package:openvine/router/deep_link_coordinator.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/universal_link_resolver.dart';
import 'package:openvine/screens/saved_videos_screen.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/deep_link_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

final signInLinkKeeperProvider = Provider<SignInLinkKeeper>((ref) {
  final keeper = SignInLinkKeeper(
    router: ref.read(goRouterProvider),
    authService: ref.read(authServiceProvider),
  );
  ref.onDispose(keeper._dispose);
  return keeper;
});

class SignInLinkKeeper {
  SignInLinkKeeper({required GoRouter router, required AuthService authService})
    : _router = router,
      _authService = authService,
      _coordinator = DeepLinkCoordinator(
        router: router,
        authService: authService,
      ),
      _hasAuthenticated = authService.authState == AuthState.authenticated {
    _router.routerDelegate.addListener(_scheduleReplay);
    _authSubscription = _authService.authStateStream.listen(_authChanged);
  }

  final GoRouter _router;
  final AuthService _authService;
  final DeepLinkCoordinator _coordinator;
  late final StreamSubscription<AuthState> _authSubscription;

  ({DeepLink link, bool opened})? _pending;
  bool _hasAuthenticated;
  bool _replayScheduled = false;

  void handle(AsyncValue<DeepLink> next) {
    if (next case AsyncData(:final value)) {
      final destination = value.type == DeepLinkType.savedVideos
          ? SavedVideosScreen.path
          : deepLinkRouterPath(value);
      if (destination != null) {
        final authState = _authService.authState;
        final path = _visibleUri.path;
        if (authState != AuthState.authenticated) {
          // During a cold restore the destination can open immediately and
          // survive into the restored session. Leave an in-progress form or
          // signer screen on top so a new link cannot interrupt sign-in.
          if ((path.isEmpty && _isSignedOut(authState)) ||
              (isAuthEntryLocation(path) &&
                  (_isSignedOut(authState) || path != RoutePaths.welcome))) {
            _pending = (link: value, opened: false);
            return;
          }
          _pending = (link: value, opened: true);
        } else if (_pending case final pending?
            when _isHoldingRoute(path) ||
                (!pending.opened && !_isLandingPage)) {
          // The platform can deliver the same URL twice while sign-in is
          // finishing. Keep it behind the same gates as the first event.
          _pending = (link: value, opened: false);
          _scheduleReplay();
          return;
        } else {
          _pending = null;
        }
      }
    }
    _coordinator.handle(next);
  }

  bool _isSignedOut(AuthState state) =>
      state == AuthState.unauthenticated ||
      state == AuthState.awaitingTosAcceptance;

  void _authChanged(AuthState state) {
    if (state == AuthState.authenticated) {
      _hasAuthenticated = true;
    } else if (_isSignedOut(state)) {
      if (_hasAuthenticated) {
        _hasAuthenticated = false;
        _pending = null;
      } else if (_pending case final pending?) {
        // Restore failed and auth replaced any page opened during startup
        // with Welcome, so the link still needs to replay after sign-in.
        _pending = (link: pending.link, opened: false);
      }
    }
    _scheduleReplay();
  }

  Uri get _visibleUri {
    final pages = _router.routerDelegate.currentConfiguration;
    final top = pages.lastOrNull;
    return top is ImperativeRouteMatch ? top.matches.uri : pages.uri;
  }

  bool get _isLandingPage => isAuthEntryRedirectLanding(_visibleUri.path);

  bool _isHoldingRoute(String path) =>
      path.isEmpty ||
      isAuthEntryLocation(path) ||
      isAccountGateLocation(path) ||
      path == RoutePaths.findPeople;

  void _scheduleReplay() {
    if (_pending == null ||
        _replayScheduled ||
        _authService.authState != AuthState.authenticated) {
      return;
    }
    _replayScheduled = true;
    // Auth refreshes the router asynchronously. Wait for the landing page
    // to replace the sign-in flow before pushing a destination onto it.
    final binding = WidgetsBinding.instance;
    binding.addPostFrameCallback((_) {
      _replayScheduled = false;
      final pending = _pending;
      if (pending == null ||
          _authService.authState != AuthState.authenticated) {
        return;
      }
      if (_isLandingPage) {
        _pending = null;
        _coordinator.handle(AsyncData(pending.link));
      } else if (pending.opened && !_isHoldingRoute(_visibleUri.path)) {
        _pending = null;
      }
    });
    binding.ensureVisualUpdate();
  }

  void _dispose() {
    _pending = null;
    _router.routerDelegate.removeListener(_scheduleReplay);
    runDetached(
      _authSubscription.cancel(),
      'cancel the sign-in link auth listener',
      logName: 'SignInLinkKeeper',
      category: LogCategory.ui,
    );
  }
}
