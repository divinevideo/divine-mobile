// ABOUTME: Top-level GoRouter redirect + its auth/minor-review helpers and flags
// ABOUTME: `part of` app_router.dart so it shares the library-private navigation flags

part of 'app_router.dart';

// Track if we've done initial navigation to avoid redirect loops
bool _hasNavigated = false;
bool _suppressNextAuthenticatedAuthRouteRedirect = false;

/// Sends profile routes to the wrapper that owns their action surface.
///
/// [matchedTemplate] is the pattern of the route GoRouter matched for
/// [location], or null when it matched none (see [parseMatchedRoute]).
@visibleForTesting
String? profileOwnerRedirectTarget({
  required String location,
  required String? matchedTemplate,
  required String? currentPublicKeyHex,
}) {
  if (currentPublicKeyHex == null || currentPublicKeyHex.isEmpty) return null;

  final route = parseMatchedRoute(location, matchedTemplate: matchedTemplate);
  final npub = route?.npub;
  if (npub == null || npub.isEmpty) return null;
  final targetHex = npubToHexOrNull(npub);
  if (npub != 'me' && targetHex == null) return null;

  final isOwnProfile = routeIdentifiesUser(npub, currentPublicKeyHex);
  return switch (route?.type) {
    RouteType.profile when !isOwnProfile => OtherProfileScreen.pathForNpub(
      npub,
    ),
    RouteType.profileView when isOwnProfile => ProfileScreenRouter.pathForNpub(
      npub,
    ),
    _ => null,
  };
}

@visibleForTesting
bool accountDeletionRecoveryGateActive(
  AsyncValue<AccountDeletionAttempt?>? attempt, {
  SubmittedAccountDeletionAttempt? submittedAttempt,
  AuthState? authState,
  String? currentPubkeyHex,
}) {
  if (attempt == null || !attempt.hasValue) return false;
  if (authState == AuthState.authenticated &&
      submittedAttempt != null &&
      submittedAttempt.pubkeyHex != currentPubkeyHex &&
      attempt.value?.id == submittedAttempt.attempt.id) {
    return false;
  }
  return attempt.value?.requiresRecoveryScreen ?? false;
}

/// Whether the deletion lookup is still in flight for cold-start routing.
///
/// The router fails open while this is true so it never paints the recovery
/// screen without evidence of an interrupted deletion. The native startup
/// splash uses [authenticatedDeletionLookupSettled] and only waits for this
/// lookup when a matching durable deletion receipt exists.
///
/// Any in-flight load counts as pending, including the first post-auth refetch:
/// that re-run retains the pre-auth `AsyncData(null)`, so it is `isLoading`
/// while `hasValue` is true. Excluding it would settle against the stale null
/// and release a receipt-backed splash early.
bool accountDeletionRecoveryLookupPending(
  AsyncValue<AccountDeletionAttempt?>? attempt,
) => attempt == null || attempt.isLoading;

bool authenticatedDeletionLookupSettled(
  AuthState authState,
  AsyncValue<AccountDeletionAttempt?>? attempt, {
  SubmittedAccountDeletionAttempt? submittedAttempt,
  String? currentPubkeyHex,
}) =>
    authState == AuthState.authenticated &&
    (submittedAttempt == null ||
        submittedAttempt.pubkeyHex != currentPubkeyHex ||
        !accountDeletionRecoveryLookupPending(attempt));

/// Prevents the next authenticated auth-route redirect from going home.
///
/// Used when a cold-start quick action already opened a protected route before
/// auth restoration finishes. In that case the route should remain visible
/// instead of being covered by the normal `/welcome` -> home redirect.
void suppressNextAuthenticatedAuthRouteRedirect() {
  _suppressNextAuthenticatedAuthRouteRedirect = true;
}

/// Clears a pending authenticated auth-route redirect suppression.
void clearAuthenticatedAuthRouteRedirectSuppression() {
  _suppressNextAuthenticatedAuthRouteRedirect = false;
}

/// Where a `divine://` location resolves, and whether [appRouterRedirect]'s
/// gates still apply to it.
///
/// `gated: false` is reserved for the live NIP-46 pairing return.
/// `/nostr-connect` is an auth route, so running it through the
/// authenticated-auth-route bounce would pull a signed-in user straight out of
/// the pairing they just approved. Every other outcome is an ordinary
/// destination and must be gated like any other location.
typedef DivineSchemeTarget = ({String path, bool gated});

/// Where a `divine://` location has to go. Returns null for every other scheme.
///
/// This must never return null for a `divine://` URI. GoRouter matches a
/// location by `uri.path` alone — scheme and host are never consulted — so
/// falling through here does not mean "nothing happens", it means every one of
/// the app's registered routes becomes openable by any app on the device.
/// `divine:///developer-options` reaching the relay environment switcher is the
/// worked example (#7074).
///
/// Resolving to a path is not the same as being allowed to reach it: the
/// returned [DivineSchemeTarget.path] is a *destination*, which
/// [appRouterRedirect] then runs through the auth and minor-account-review
/// gates unless [DivineSchemeTarget.gated] is false.
@visibleForTesting
DivineSchemeTarget? divineSchemeRedirectTarget(
  Uri uri,
  AuthService authService,
) {
  if (uri.scheme != 'divine') {
    return null;
  }

  // Allow-listed app routes first, so the reported location stays clean
  // (/saved-videos, not divine:///saved-videos) for analytics, route
  // normalization, and the deep-link listener's currentLocation comparison.
  final appRoute = customSchemeToRouterPath(uri);
  if (appRoute != null) {
    return (path: appRoute, gated: true);
  }

  final deepLink = DeepLinkService.parseDeepLink(uri.toString());
  if (deepLink.type == DeepLinkType.signerCallback) {
    // The app-links stream handles this too, but GoRouter may see Android
    // custom-scheme callbacks first. Keep this idempotent: it only preserves
    // an already-listening NIP-46 session while routing back to its screen.
    authService.onSignerCallbackReceived(
      relayUrl: deepLink.signerCallbackRelay,
    );
    if (authService.nostrConnectUrl != null) {
      return (path: NostrConnectScreen.path, gated: false);
    }
  }

  // Either a stray callback (stale signer return, expired session, another app
  // probing the scheme) or a URI naming a route that is not allow-listed.
  //
  // Send a signed-in user home rather than to /welcome, which would leave them
  // on the account picker and read as a lost session. This is a destination
  // like any other, so the gates below still get to move them off it.
  return (
    path: authService.authState == AuthState.authenticated
        ? VideoFeedPage.pathForIndex(0)
        : WelcomeScreen.path,
    gated: true,
  );
}

/// Reset navigation state for testing purposes
@visibleForTesting
void resetNavigationState() {
  _hasNavigated = false;
  _suppressNextAuthenticatedAuthRouteRedirect = false;
}

String _minorAccountReviewLoadingPath(String fromLocation) {
  return Uri(
    path: MinorAccountReviewLoadingScreen.path,
    queryParameters: <String, String>{'from': fromLocation},
  ).toString();
}

/// Where a wait on the review-status loading screen was going, from its
/// `from`, or null when that names no destination the account can be sent on
/// to.
String? _reviewStatusWaitTarget(String? from) {
  if (from == null || from.isEmpty) return null;
  final path = Uri.parse(from).path;
  if (_isAuthEntryLocation(path) ||
      path == MinorAccountReviewLoadingScreen.path) {
    return null;
  }
  return from;
}

@visibleForTesting
String minorAccountReviewReturnLocationForTest(Uri uri) {
  return _reviewStatusWaitTarget(uri.queryParameters['from']) ??
      VideoFeedPage.pathForIndex(0);
}

String _minorAccountReviewReturnLocation(GoRouterState state) {
  return minorAccountReviewReturnLocationForTest(state.uri);
}

String? _inboxDmTapToken(Uri uri) {
  if (uri.path != RoutePaths.inbox) return null;
  final token = uri.queryParameters['dmTap'];
  return (token == null || token.isEmpty) ? null : token;
}

String? _inboxDmTapTokenFromParam(String? location) {
  if (location == null || location.isEmpty) return null;
  final uri = Uri.tryParse(location);
  return uri == null ? null : _inboxDmTapToken(uri);
}

String? moderationConversationIdFor({
  required String? currentPubkey,
  required MinorReviewCase? reviewCase,
}) {
  if (reviewCase == null) return null;
  if (reviewCase.moderationConversationId != null &&
      reviewCase.moderationConversationId!.isNotEmpty) {
    return reviewCase.moderationConversationId;
  }

  final moderationPubkey = reviewCase.moderationConversationPubkey;
  if (currentPubkey == null ||
      currentPubkey.isEmpty ||
      moderationPubkey == null ||
      moderationPubkey.isEmpty) {
    return null;
  }

  return DmRepository.computeConversationId([currentPubkey, moderationPubkey]);
}

String? _moderationConversationId(
  AuthService authService,
  MinorReviewCase? reviewCase,
) => moderationConversationIdFor(
  currentPubkey: authService.currentPublicKeyHex,
  reviewCase: reviewCase,
);

bool _isAuthEntryLocation(String location) {
  return location == WelcomeScreen.path ||
      location.startsWith('${WelcomeScreen.path}/') ||
      location.startsWith(KeyImportScreen.path) ||
      location.startsWith(NostrConnectScreen.path) ||
      location.startsWith(WelcomeScreen.resetPasswordPath) ||
      location.startsWith(ResetPasswordScreen.path) ||
      location.startsWith(EmailVerificationScreen.path) ||
      location == MinorAccountReviewScreen.welcomePath ||
      location == MinorAccountReviewParentConsentScreen.path ||
      location == MinorAccountReviewUnder13Screen.path;
}

bool _isPublicRecorderLocation(String location) =>
    location == VideoRecorderScreen.path ||
    location.startsWith('${VideoRecorderScreen.path}?');

/// The slice of [MinorAccountReviewStatus] (plus its async loading shape)
/// that [appRouterRedirect] actually branches on. Two emissions with an
/// equal signature always produce the same redirect decision.
///
/// Keep this in sync with the review-status reads in [appRouterRedirect]: if
/// the redirect starts branching on another field, add it here or the refresh
/// gate will swallow genuine changes to it. The coupling is guarded by
/// `test/router/router_refresh_gate_coupling_test.dart`.
typedef _MinorReviewRoutingSignature = ({
  bool loadingWithoutValue,
  bool isRestricted,
  bool hasCase,
  String? moderationConversationPubkey,
  String? moderationConversationId,
  bool allowsParentVideoOrEmail,
  bool canSubmitParentConsent,
});

_MinorReviewRoutingSignature _minorReviewRoutingSignature(
  AsyncValue<MinorAccountReviewStatus>? status,
) {
  // `value` (not `asData?.value`) mirrors `appRouterRedirect`, which reads the
  // previous value that Riverpod carries through a background refetch.
  final review = status?.value;
  final reviewCase = review?.currentCase;
  return (
    loadingWithoutValue:
        (status?.isLoading ?? false) && !(status?.hasValue ?? false),
    isRestricted: review?.isRestricted ?? false,
    hasCase: reviewCase != null,
    moderationConversationPubkey: reviewCase?.moderationConversationPubkey,
    moderationConversationId: reviewCase?.moderationConversationId,
    allowsParentVideoOrEmail: reviewCase?.allowsParentVideoOrEmail ?? false,
    canSubmitParentConsent: reviewCase?.canSubmitParentConsent ?? false,
  );
}

/// Whether a review-status emission can change the router's redirect outcome.
///
/// The router refreshes on every [currentMinorAccountReviewStatusProvider]
/// emission, but a background/resume refetch usually resolves to a routing-
/// identical value (active → active). Refreshing for those churns the whole
/// route pipeline while a video reel is pushed on top — reverting the reported
/// location to the shell branch and firing a spurious `didPushNext` that pauses
/// and tears down the reel's just-created player mid-initialization. Gating the
/// refresh on this predicate keeps genuine restriction flips reactive while
/// leaving an already-open reel untouched.
///
/// [previous] is nullable only for defensiveness and the first-emission tests;
/// [goRouterProvider] passes the status routed at the previous emission.
@visibleForTesting
bool minorAccountReviewStatusAffectsRouting(
  AsyncValue<MinorAccountReviewStatus>? previous,
  AsyncValue<MinorAccountReviewStatus> next,
) {
  return _minorReviewRoutingSignature(previous) !=
      _minorReviewRoutingSignature(next);
}

/// The review status [appRouterRedirect] gates on, given the [live] fetch.
///
/// While the fetch runs, [live] carries either no value, which holds the
/// account on the loading screen for the whole request unless all it carries
/// is an earlier failure, or the value it had before. At cold start that is
/// the `active()` resolved while auth was still restoring, which says nothing
/// about this account. The account's [lastKnownRestricted] status decides
/// instead, and is only read while fetching: an account never seen restricted
/// routes without waiting, and one seen restricted waits for the fetch rather
/// than routing on the placeholder. A settled [live] always wins, and so does
/// a result a refetch carries over, so a status that could not be fetched
/// still fails open, and a restriction is only routed on once fetched. A
/// refetch of a fetch that only ever failed carries that failure and no value;
/// it routes on the failure, so the account is not sent to the loading screen
/// and back (#11070).
@visibleForTesting
AsyncValue<MinorAccountReviewStatus> minorAccountReviewRoutingStatus(
  AsyncValue<MinorAccountReviewStatus> live, {
  required bool? Function() lastKnownRestricted,
}) {
  if (!live.isLoading) return live;
  final routed = _routingStatusWhileFetching(live, lastKnownRestricted());
  if (routed.isLoading && !routed.hasValue && live.hasError) {
    return AsyncError(live.error!, live.stackTrace ?? StackTrace.empty);
  }
  return routed;
}

AsyncValue<MinorAccountReviewStatus> _routingStatusWhileFetching(
  AsyncValue<MinorAccountReviewStatus> live,
  bool? lastKnownRestricted,
) {
  return switch (lastKnownRestricted) {
    null => live,
    // A refetch keeps what this account's fetch already settled on: a
    // result, a restriction's case included, or a failure that failed open.
    true
        when live.isRefreshing ||
            live.hasError ||
            (live.value?.isRestricted ?? false) =>
      live,
    true => const AsyncLoading(),
    false when live.hasValue => live,
    false => AsyncData(MinorAccountReviewStatus.active()),
  };
}

AsyncValue<MinorAccountReviewStatus> _routedReviewStatus(
  Ref ref,
  AsyncValue<MinorAccountReviewStatus> live,
) {
  final authService = ref.read(authServiceProvider);
  return minorAccountReviewRoutingStatus(
    live,
    lastKnownRestricted: () {
      final pubkeyHex = authService.currentPublicKeyHex;
      if (authService.authState != AuthState.authenticated ||
          pubkeyHex == null) {
        return null;
      }
      return ref
          .read(minorAccountReviewStatusStoreProvider)
          .lastKnownRestrictedFor(pubkeyHex);
    },
  );
}

/// Where a push held on the loading screen was going, or null when its
/// `from` names no destination the account can be sent on to.
String? _heldReviewStatusPushTarget(ImperativeRouteMatch page) =>
    _reviewStatusWaitTarget(page.matches.uri.queryParameters['from']);

/// The location of the page on top of [configuration].
String _topLocation(RouteMatchList configuration) {
  final last = configuration.matches.lastOrNull;
  return last is ImperativeRouteMatch
      ? last.matches.uri.toString()
      : configuration.uri.toString();
}

/// Takes the pushes held on the review-status loading screen off the stack
/// once the status has arrived and, with [reopen], pushes each one again to
/// where it was going. Returns false when nothing was held.
///
/// A router refresh cannot do this. go_router re-runs redirects for the base
/// location only, and replaces the whole stack once that base moves off the
/// loading screen, so a notification tap made while an account's status
/// first loaded was dropped and never opened. Only the held page's `from`
/// still says where it was going. Its route extra is already gone, because
/// go_router drops the extra when a redirect replaces a location.
bool _releaseHeldReviewStatusPushes(GoRouter router, {required bool reopen}) {
  final configuration = router.routerDelegate.currentConfiguration;
  // The loading screen is a top-level route, so its pushes are top-level pages.
  final held = configuration.matches
      .whereType<ImperativeRouteMatch>()
      .where(
        (page) => page.matches.uri.path == MinorAccountReviewLoadingScreen.path,
      )
      .toList();
  if (held.isEmpty) return false;

  // Every push made while waiting is held, so removing the lowest held page,
  // and with it the pages above, leaves only what was there before. The
  // restore re-runs the base location's redirect, as a refresh would.
  router.restore(configuration.remove(held.first));
  if (!reopen) return true;

  // Android can deliver a link to the router as well as to
  // DeepLinkCoordinator, which pushes it, so the restored page may already be
  // the held push's target. A target already on top isn't opened again.
  var top = _topLocation(router.routerDelegate.currentConfiguration);
  for (final page in held) {
    final target = _heldReviewStatusPushTarget(page);
    if (target == null || target == top) continue;
    top = target;
    Log.info(
      'Router: review status arrived — reopening held push '
      '${redactUriStringForLogs(target)}',
      name: 'AppRouter',
      category: LogCategory.auth,
    );
    runDetached(
      router.push<void>(target),
      'reopen a push held for the review status',
      logName: 'AppRouter',
      category: LogCategory.ui,
    );
  }
  return true;
}

/// Top-level GoRouter redirect: divine:// scheme → universal-link rewrite →
/// minor-account-review gating → auth-route gating → unauthenticated gating.
///
/// The order of these checks is load-bearing; reordering risks the
/// loading-screen ↔ review-screen loop (issue #5195) or feeding an
/// un-rewritten universal-link URL into the matcher (Page Not Found).
///
/// Both deep-link steps resolve a destination and then *keep going*, so the
/// gating below applies in the same redirect pass. Although go_router now
/// resolves chained top-level redirects, carrying the resolved location keeps
/// every gate reasoning about one destination — see
/// [divineSchemeRedirectTarget] and [universalLinkToRouterPath].
String? appRouterRedirect(Ref ref, GoRouterState state) {
  final authService = ref.read(authServiceProvider);

  // Resolve a divine:// location to the internal path it addresses — but do
  // not return it here.
  //
  // Returning a destination from this point used to be terminal: go_router
  // ran this top-level redirect at most once per navigation and did not
  // re-evaluate what it redirected to. Terminal meant every gate below was
  // skipped, and a restricted-minor account reached the feed by opening any
  // divine:// URI while a signed-out user reached /saved-videos and
  // /video/:id. Carrying the destination down to the gates instead is what
  // fixed that (#7146), and it is still the right shape: it keeps the gates
  // reasoning about one resolved location rather than a URI scheme.
  //
  // go_router 17.2.1 then started resolving chained top-level redirects, so
  // an early return is no longer terminal — it comes back through here as an
  // ordinary location and the gates get a second look at it. That is why the
  // one deliberately ungated destination, /nostr-connect for a live NIP-46
  // pairing, needs its own allowance in the authenticated-auth-route gate
  // below rather than relying on the early return alone.
  final divineScheme = divineSchemeRedirectTarget(state.uri, authService);
  if (divineScheme != null) {
    Log.info(
      'Router redirect: divine scheme '
      '${redactUriStringForLogs(state.uri.toString())} -> '
      '${redactUriStringForLogs(divineScheme.path)}'
      '${divineScheme.gated ? '' : ' (ungated)'}',
      name: 'AppRouter',
      category: LogCategory.auth,
    );
    if (!divineScheme.gated) {
      return divineScheme.path;
    }
  }

  // Rewrite divine.video universal-link URLs to internal paths before the
  // auth/match logic runs. Android delivers the full intent URL (scheme +
  // host + path) to GoRouter, which only matches on path. Without this
  // step, paths that differ between the public URL contract and the
  // internal route table (notably `/search/*` → `/search-results/:query`)
  // would fall through to GoRouter's "Page Not Found" page.
  //
  // Resolved here but not returned, for the same reason as the divine://
  // step above. Returning it was terminal, and terminal meant a
  // restricted-minor account reached /profile, /hashtag, /search and /list by
  // opening the https link instead of navigating to the path (#7146).
  final universalRedirect = universalLinkToRouterPath(state.uri);
  if (universalRedirect != null) {
    Log.info(
      'Router redirect: universal link '
      '${redactUriStringForLogs(state.uri.toString())} → '
      '${redactUriStringForLogs(universalRedirect)}',
      name: 'AppRouter',
      category: LogCategory.ui,
    );
  }

  // Non-null only for a deep link whose destination still has to clear the
  // gates. The two resolvers are mutually exclusive — one matches `divine://`
  // and the other `http(s)://` — so at most one is ever set. Every
  // `return deepLinkRewrite` below is a plain `return null` for ordinary
  // in-app navigation, so nothing changes off the deep-link path.
  final deepLinkRewrite = divineScheme?.path ?? universalRedirect;

  final location = deepLinkRewrite ?? state.matchedLocation;
  final authState = authService.authState;

  // Screenshot capture runs drive each screen via an imperative
  // `router.go(screenshotRoute)`. Once authenticated, suppress all redirect
  // gating (minor-account-review interstitial, empty-following bounce) so
  // the router honors that route instead of resolving to the home feed.
  // Only bypass when a capture route is actually set — otherwise fall
  // through so an authenticated launch with no route still leaves /welcome
  // for the home feed. Compile-time false outside SCREENSHOT_MODE debug
  // builds.
  if (ScreenshotMode.enabled &&
      authState == AuthState.authenticated &&
      ScreenshotMode.initialRoute != null) {
    return deepLinkRewrite;
  }

  final reviewStatusAsync = _routedReviewStatus(
    ref,
    ref.read(currentMinorAccountReviewStatusProvider),
  );
  final deletionAttemptAsync = ref.read(currentAccountDeletionAttemptProvider);
  final submittedDeletion =
      authState == AuthState.authenticated &&
          deletionAttemptAsync.value?.requiresRecoveryScreen == true
      ? ref.read(submittedAccountDeletionAttemptProvider)
      : null;
  final deletionRecoveryGateActive = accountDeletionRecoveryGateActive(
    deletionAttemptAsync,
    submittedAttempt: submittedDeletion,
    authState: authState,
    currentPubkeyHex: authService.currentPublicKeyHex,
  );
  final reviewStatus = reviewStatusAsync.value;
  final moderationConversationId = _moderationConversationId(
    authService,
    reviewStatus?.currentCase,
  );

  final isReviewRoute = location == MinorAccountReviewScreen.path;
  final isDeletionRecoveryRoute =
      location == AccountDeletionRecoveryScreen.path;
  final isPublicReviewRoute = location == MinorAccountReviewScreen.welcomePath;
  final isReviewLoadingRoute = location == MinorAccountReviewLoadingScreen.path;
  final isPublicParentConsentRoute =
      location == MinorAccountReviewParentConsentScreen.path;
  final isParentContactRoute =
      location == MinorAccountReviewParentContactScreen.path;
  final isRecordConsentRoute =
      location == RoutePaths.minorAccountReviewConsentRecord;
  final isPublicUnder13Route = location == MinorAccountReviewUnder13Screen.path;
  final isUnder13SupportRoute =
      location == MinorAccountReviewUnder13SupportScreen.path;
  final isSupportRoute =
      location == SupportCenterScreen.path ||
      location == BugReportScreen.path ||
      location == FeatureRequestScreen.path;
  final isPublicSupportRoute = location == SupportCenterScreen.path;
  final isModerationConversationRoute =
      moderationConversationId != null &&
      location == ConversationPage.pathForId(moderationConversationId);

  Log.debug(
    'Router redirect: location=${redactUriStringForLogs(location)}, '
    'authState=${authState.name}',
    name: 'AppRouter',
    category: LogCategory.auth,
  );

  // Auth routes don't require authentication — user is in the
  // process of logging in.
  final isAuthRoute = _isAuthEntryLocation(location);

  if (deletionRecoveryGateActive &&
      !isDeletionRecoveryRoute &&
      !isSupportRoute &&
      !(authState != AuthState.authenticated && isAuthRoute)) {
    return AccountDeletionRecoveryScreen.path;
  }
  if (!deletionRecoveryGateActive && isDeletionRecoveryRoute) {
    return authState == AuthState.authenticated
        ? VideoFeedPage.pathForIndex(0)
        : WelcomeScreen.path;
  }

  // Only bounce to the loading screen while the routed status has no value:
  // a cold load, or an account seen restricted whose only value is the
  // signed-out placeholder (see minorAccountReviewRoutingStatus). Riverpod
  // keeps the previous value through a background refetch (isLoading while
  // hasValue), and bouncing on those would take the user to the loading
  // screen and back, tearing down the video feed.
  if (authState == AuthState.authenticated &&
      reviewStatusAsync.isLoading &&
      !reviewStatusAsync.hasValue) {
    if (!isReviewLoadingRoute) {
      // Hand the loading screen the rewritten path, not the raw divine:// URI:
      // it round-trips through `from` and re-entering the scheme handling on
      // the way back would resolve it a second time.
      return _minorAccountReviewLoadingPath(
        deepLinkRewrite ?? state.uri.toString(),
      );
    }
    return deepLinkRewrite;
  }

  if (authState == AuthState.authenticated && isReviewLoadingRoute) {
    // Only route to the restricted-account screen once the backend has
    // *confirmed* a restriction. If the status could not be fetched
    // (a non-404/501 API failure surfaces here as AsyncError), fail open
    // and return the user to their destination instead of stranding them
    // on the review screen — an account whose restriction we cannot prove
    // must not be treated as restricted, and bouncing an errored status
    // through the review screen risks a loading-screen ↔ review-screen
    // loop (issue #5195).
    if (reviewStatus?.isRestricted == true) {
      final dmTap = _inboxDmTapTokenFromParam(
        state.uri.queryParameters['from'],
      );
      return dmTap != null
          ? MinorAccountReviewRouteData(dmTap: dmTap).location
          : MinorAccountReviewScreen.path;
    }
    return _minorAccountReviewReturnLocation(state);
  }

  if (authState == AuthState.authenticated &&
      reviewStatus?.isRestricted != true &&
      (isReviewRoute || isParentContactRoute || isUnder13SupportRoute) &&
      !(isReviewRoute && reviewStatus?.currentCase != null)) {
    return VideoFeedPage.pathForIndex(0);
  }

  // The in-app consent recording was for Divine Greenlight, which has ended,
  // so its flag is always off. Anyone who still reaches the recording route
  // goes back to their review, or to the 16+ family guide without one.
  if (authState == AuthState.authenticated && isRecordConsentRoute) {
    final reviewCase = reviewStatus?.currentCase;
    if (reviewCase != null && !reviewCase.allowsParentVideoOrEmail) {
      return reviewCase.isUnder13Path
          ? MinorAccountReviewUnder13SupportScreen.path
          : SupportCenterScreen.path;
    }
    if (reviewCase != null && !reviewCase.canSubmitParentConsent) {
      return MinorAccountReviewScreen.path;
    }
    if (!ref.read(
      isFeatureEnabledProvider(FeatureFlag.minorConsentInAppRecording),
    )) {
      return reviewStatus?.isRestricted == true
          ? MinorAccountReviewScreen.path
          : MinorAccountReviewScreen.welcomePath;
    }
  }

  if (authState == AuthState.authenticated &&
      reviewStatus?.isRestricted == true) {
    final reviewCase = reviewStatus?.currentCase;
    if (isParentContactRoute || isRecordConsentRoute) {
      if (reviewCase == null) {
        return MinorAccountReviewScreen.path;
      }
      if (!reviewCase.allowsParentVideoOrEmail) {
        return MinorAccountReviewUnder13SupportScreen.path;
      }
    }

    if (!isReviewRoute &&
        !isParentContactRoute &&
        !isRecordConsentRoute &&
        !isUnder13SupportRoute &&
        !isSupportRoute &&
        !isModerationConversationRoute &&
        !isPublicReviewRoute &&
        !isPublicParentConsentRoute &&
        !isPublicUnder13Route) {
      final dmTap = _inboxDmTapToken(state.uri);
      Log.info(
        'Router redirect: restricted account on '
        '${redactUriStringForLogs(location)} — '
        'redirecting to ${MinorAccountReviewScreen.path}',
        name: 'AppRouter',
        category: LogCategory.auth,
      );
      return dmTap != null
          ? MinorAccountReviewRouteData(dmTap: dmTap).location
          : MinorAccountReviewScreen.path;
    }
  }

  // Handle authenticated users on auth routes
  // Note: resetPasswordPath and EmailVerificationScreen are intentionally
  // excluded — authenticated users may navigate there via deep links.
  if (authState == AuthState.authenticated &&
      (location == WelcomeScreen.path ||
          location == NostrConnectScreen.path ||
          location == WelcomeScreen.createAccountPath ||
          location == WelcomeScreen.loginOptionsPath)) {
    // A live NIP-46 pairing returns through divine://nostrconnect, which
    // divineSchemeRedirectTarget resolves to this route ungated. go_router
    // 17.2.1 started re-evaluating this top-level redirect on its own result
    // (#8916 brought that in with the 18.x bump), so the ungated destination
    // now arrives back here as an ordinary location. Without this the gate
    // below hands a signed-in user straight to the feed and drops the pairing
    // they just approved.
    if (location == NostrConnectScreen.path &&
        authService.nostrConnectUrl != null) {
      return deepLinkRewrite;
    }
    // Allow expired-session users through to login options
    // so they can re-authenticate instead of being bounced home
    if (authService.hasExpiredOAuthSession &&
        location == WelcomeScreen.loginOptionsPath) {
      return deepLinkRewrite;
    }
    // Allow an anonymously-authenticated user through to login options when
    // they arrive from the Secure account key-conflict recovery flow, which
    // uses an explicit recovery marker or the existing form's `email` param.
    // Without this they would
    // be bounced to the feed and the "sign in to the existing account"
    // recovery affordance would dead-end.
    if (authService.isAnonymous &&
        location == WelcomeScreen.loginOptionsPath &&
        (state.uri.queryParameters.containsKey(AuthQueryParameters.email) ||
            state
                    .uri
                    .queryParametersAll[AuthQueryParameters.recovery]
                    ?.singleOrNull ==
                'true')) {
      return deepLinkRewrite;
    }
    if (_suppressNextAuthenticatedAuthRouteRedirect) {
      _suppressNextAuthenticatedAuthRouteRedirect = false;
      Log.info(
        'Router redirect: authenticated on auth route — '
        'staying on quick-action route instead of redirecting home',
        name: 'AppRouter',
        category: LogCategory.auth,
      );
      return deepLinkRewrite;
    }
    // On first navigation, redirect to explore if user has no following
    if (!_hasNavigated) {
      _hasNavigated = true;
      final viewer = authService.currentPublicKeyHex;
      if (viewer != null &&
          ClassicsWarmup.isEnrolled(
            ref.read(sharedPreferencesProvider),
            viewer,
          )) {
        return VideoFeedPage.pathForIndex(0);
      }
      final emptyFollowingRedirect = ref.read(
        checkEmptyFollowingRedirectProvider(location),
      );
      if (emptyFollowingRedirect != null) {
        Log.info(
          'Router redirect: authenticated on auth route — '
          'redirecting to $emptyFollowingRedirect (no following)',
          name: 'AppRouter',
          category: LogCategory.auth,
        );
        return emptyFollowingRedirect;
      }
    }
    return VideoFeedPage.pathForIndex(0);
  }

  // Non-authenticated users on protected routes → welcome.
  // awaitingTosAcceptance has no dedicated screen, so treat it like
  // unauthenticated.
  if (!isAuthRoute &&
      !isDeletionRecoveryRoute &&
      !isPublicSupportRoute &&
      !_isPublicRecorderLocation(location) &&
      (authState == AuthState.unauthenticated ||
          authState == AuthState.awaitingTosAcceptance)) {
    _hasNavigated = false;
    Log.info(
      'Router redirect: ${authState.name} on '
      '${redactUriStringForLogs(location)} — '
      'redirecting to ${WelcomeScreen.path}',
      name: 'AppRouter',
      category: LogCategory.auth,
    );
    return WelcomeScreen.path;
  }

  if (authState == AuthState.authenticated) {
    final profileRedirect = profileOwnerRedirectTarget(
      location: location,
      // A rewritten deep link is not the location GoRouter matched.
      matchedTemplate: deepLinkRewrite == null ? state.fullPath : null,
      currentPublicKeyHex: authService.currentPublicKeyHex,
    );
    if (profileRedirect != null) return profileRedirect;
  }

  return deepLinkRewrite;
}
