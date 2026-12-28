// ABOUTME: GoRouter configuration with ShellRoute for per-tab state preservation
// ABOUTME: URL is source of truth, bottom nav bound to routes; routes split by feature

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/config/screenshot_mode.dart';
import 'package:openvine/features/guest_classics/guest_classics_providers.dart';
import 'package:openvine/models/account_deletion_attempt.dart';
import 'package:openvine/models/minor_account_review_status.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/crash_reporting_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/router/crash_navigation_recorder.dart';
import 'package:openvine/router/navigator_keys.dart';
import 'package:openvine/router/product_analytics_navigation_observer.dart';
import 'package:openvine/router/providers/page_context_provider.dart';
import 'package:openvine/router/providers/redirect_provider.dart';
import 'package:openvine/router/route_error_screen.dart';
import 'package:openvine/router/route_extra_codec.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/router_refresh_listenable.dart';
import 'package:openvine/router/routes/account_deletion_recovery_routes.dart';
import 'package:openvine/router/routes/announcement_routes.dart';
import 'package:openvine/router/routes/apps_routes.dart';
import 'package:openvine/router/routes/auth_routes.dart';
import 'package:openvine/router/routes/challenge_routes.dart';
import 'package:openvine/router/routes/chat_routes.dart';
import 'package:openvine/router/routes/collab_room_routes.dart';
import 'package:openvine/router/routes/find_people_routes.dart';
import 'package:openvine/router/routes/interactive_sticker_routes.dart';
import 'package:openvine/router/routes/library_routes.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/router/routes/messaging_routes.dart';
import 'package:openvine/router/routes/minor_account_review_routes.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/router/routes/search_routes.dart';
import 'package:openvine/router/routes/settings_routes.dart';
import 'package:openvine/router/routes/shell.dart';
import 'package:openvine/router/routes/short_link_routes.dart';
import 'package:openvine/router/routes/username_profile_routes.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/router/routes/year_in_review_routes.dart';
import 'package:openvine/router/universal_link_resolver.dart';
import 'package:openvine/screens/account_deletion_recovery_screen.dart';
import 'package:openvine/screens/auth/email_verification_screen.dart';
import 'package:openvine/screens/auth/nostr_connect_screen.dart';
import 'package:openvine/screens/auth/reset_password.dart';
import 'package:openvine/screens/auth/welcome_screen.dart';
import 'package:openvine/screens/feed/video_feed_page.dart';
import 'package:openvine/screens/inbox/conversation/conversation_page.dart';
import 'package:openvine/screens/key_import_screen.dart';
import 'package:openvine/screens/minor_account_review_screen.dart';
import 'package:openvine/screens/minor_account_review_under13_screen.dart';
import 'package:openvine/screens/minor_account_review_under13_support_screen.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/screens/settings/support_center_screen.dart';
import 'package:openvine/screens/video_recorder_screen.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/deep_link_service.dart';
import 'package:openvine/ui/desktop/root_popup_route_observer.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/npub_hex.dart';
import 'package:openvine/utils/sensitive_uri_for_logs.dart';
import 'package:openvine/widgets/bug_report_dialog.dart';
import 'package:openvine/widgets/feature_request_dialog.dart';
import 'package:unified_logger/unified_logger.dart';

export 'routes/router_guards.dart'
    show
        homeInitialIndexFromPathParameters,
        pendingEmailVerificationLocation,
        pendingEmailVerificationRestoreLocation,
        pendingEmailVerificationStartupLocation,
        rewriteResetPasswordDeepLink;

part 'app_router_redirect.dart';

/// Global route observer for [RouteAware] subscribers (e.g. pausing video
/// when a new route is pushed on top of the feed).
final routeObserver = RouteObserver<ModalRoute<dynamic>>();

/// Optional first route for a newly-built account container.
///
/// Account switches use this to seed the target container's router with the
/// route the user was already viewing. Cold launch leaves it null so the normal
/// welcome-entry redirect flow remains unchanged.
final routerInitialLocationProvider = Provider<String?>((_) => null);

/// Every route the app registers, in matching order.
///
/// go_router matches same-segment-count routes top-to-bottom, so spread
/// order below is load-bearing whenever two routes share a literal first
/// path segment. It's match-safe today because every module's
/// parameterized routes (`:id`, `:listId`, etc.) sit under a first segment
/// no other module uses. The people-list same-prefix case is contained in
/// `lists_routes.dart`; `/following/new` intentionally spans shell and
/// profile modules, so `shellRoutes()` must precede `profileRoutes()`.
/// Both constraints have route-order regression tests. If you add another
/// shared first segment, place it deliberately and guard the ordering.
List<RouteBase> appRoutes(Ref ref) => [
  ...shortLinkRoutes(),
  ...usernameProfileRoutes(),
  ...challengeRoutes(),
  ...videoRoutes(),
  ...yearInReviewRoutes(),
  ...announcementRoutes(),
  ...shellRoutes(),
  ...searchRoutes(),
  ...findPeopleRoutes(),
  ...messagingRoutes(),
  ...chatRoutes(ref),
  ...collabRoomRoutes(),
  ...accountDeletionRecoveryRoutes(),
  ...interactiveStickerRoutes(),
  ...minorAccountReviewRoutes(),
  ...listsRoutes(),
  ...authRoutes(),
  ...appsRoutes(),
  ...settingsRoutes(),
  ...profileRoutes(),
  ...libraryRoutes(),
];

final goRouterProvider = Provider<GoRouter>((ref) {
  // Use ref.read to avoid recreating the router on auth state changes
  final authService = ref.read(authServiceProvider);

  // Keep one router instance alive; drive redirect reevaluation through a
  // dedicated listenable instead of rebuilding GoRouter when app state changes.
  final refreshListenable = RouterRefreshListenable(
    authService.authStateStream,
  );
  // Compared against the status last routed on rather than Riverpod's
  // `previous`: a finished fetch records the account's last-known status
  // before the provider settles, so recomputing `previous` would already see
  // the new value and could miss the change. Only the current fetch records,
  // so every store write is followed by the provider's own emission.
  var routedReviewStatus = _routedReviewStatus(
    ref,
    ref.read(currentMinorAccountReviewStatusProvider),
  );
  final crashNavigation = CrashNavigationRecorder(
    ref.read(crashReportingServiceProvider),
  );
  late final GoRouter router;
  ref.listen(currentMinorAccountReviewStatusProvider, (_, next) {
    final routed = _routedReviewStatus(ref, next);
    final affectsRouting = minorAccountReviewStatusAffectsRouting(
      routedReviewStatus,
      routed,
    );
    routedReviewStatus = routed;
    // A resume/background refetch that resolves to a routing-identical status
    // (active → active) must not refresh: refreshing churns the route pipeline
    // and tears down a reel pushed on top mid-init. Only refresh when the
    // redirect outcome can actually change.
    if (!affectsRouting) return;
    if (!_minorReviewRoutingSignature(routed).loadingWithoutValue &&
        _releaseHeldReviewStatusPushes(
          router,
          reopen:
              authService.authState == AuthState.authenticated &&
              routed.value?.isRestricted != true,
        )) {
      return;
    }
    refreshListenable.refresh();
  });
  bool deletionGateActiveForCurrentAccount(
    AsyncValue<AccountDeletionAttempt?>? attempt,
  ) {
    final submitted = ref.read(submittedAccountDeletionAttemptProvider);
    return accountDeletionRecoveryGateActive(
      attempt,
      submittedAttempt: submitted,
      authState: authService.authState,
      currentPubkeyHex: authService.currentPublicKeyHex,
    );
  }

  ref.listen(currentAccountDeletionAttemptProvider, (previous, next) {
    final before = deletionGateActiveForCurrentAccount(previous);
    final after = deletionGateActiveForCurrentAccount(next);
    if (before != after) refreshListenable.refresh();
  });
  ref.onDispose(() {
    unawaited(
      refreshListenable.dispose().catchError((Object error, StackTrace stack) {
        Log.error(
          'Failed to dispose router refresh subscription: $error',
          name: 'AppRouter',
          category: LogCategory.system,
          stackTrace: stack,
        );
      }),
    );
  });

  // A pushed hashtag (and other full-screen routes) must be shareable and
  // reloadable at its visible URL while retaining the source page for Back.
  GoRouter.optionURLReflectsImperativeAPIs = true;
  router = GoRouter(
    navigatorKey: NavigatorKeys.root,
    // Start at /welcome - redirect logic will navigate to appropriate route.
    initialLocation:
        ref.read(routerInitialLocationProvider) ??
        (ref.read(guestClassicsBaseProvider) == null
            ? WelcomeScreen.path
            : WelcomeScreen.guestEntryPath),
    observers: [..._buildRouterObservers(ref), crashNavigation],
    // Refresh router when auth or account-review state changes
    refreshListenable: refreshListenable,
    // A refresh re-decodes the route state, which drops non-JSON extras
    // without a codec (#9292).
    extraCodec: RouteExtraCodec(),
    errorPageBuilder: routeErrorPage,
    redirect: (context, state) => appRouterRedirect(ref, state),
    routes: appRoutes(ref),
  );

  // The delegate, unlike an observer on the root navigator, also hears a
  // change of tab.
  router.routerDelegate.addListener(
    () => crashNavigation.recordMatches(
      router.routerDelegate.currentConfiguration,
    ),
  );

  ref.onDispose(router.dispose);

  return router;
});

List<NavigatorObserver> _buildRouterObservers(Ref ref) {
  final observers = <NavigatorObserver>[
    routeObserver,
    PageLoadObserver(analytics: ref.read(screenAnalyticsServiceProvider)),
    ProductAnalyticsNavigationObserver(
      analytics: () => ref.read(analyticsServiceProvider),
    ),
    // Lets the desktop rail, drawn beside the navigator, go behind a dialog
    // or sheet as the screens do.
    ref.read(rootPopupRouteObserverProvider),
  ];

  return observers;
}
