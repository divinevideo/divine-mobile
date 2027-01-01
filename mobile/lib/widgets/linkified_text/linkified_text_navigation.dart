import 'package:divine_ui/divine_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/nav_extensions.dart';
import 'package:openvine/router/navigation/hashtag_feed_navigation.dart';
import 'package:openvine/router/navigation/link_navigation.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/router/routes/search_routes.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/divine_username_profile_lookup.dart';
import 'package:openvine/utils/external_link_launcher.dart';
import 'package:openvine/utils/launch_external_url.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:unified_logger/unified_logger.dart';

/// Shared navigation and URL handling for linkified text renderers.
final class LinkifiedTextNavigation {
  const LinkifiedTextNavigation._();

  static void navigateToHashtagFeed(
    BuildContext context,
    String hashtag, {
    VoidCallback? beforeNavigate,
  }) {
    beforeNavigate?.call();
    openHashtagFeed(
      context,
      hashtag,
      logName: 'LinkifiedTextNavigation',
      description: 'navigate to hashtag feed',
    );
  }

  static void navigateToHashtagFeedFromModal(
    BuildContext context,
    String hashtag, {
    VoidCallback? beforeNavigate,
  }) {
    _pushAfterModalPop(
      context,
      HashtagRouteData(tag: hashtag).location,
      beforeNavigate: beforeNavigate,
    );
  }

  static void navigateToProfile(
    BuildContext context,
    String hexPubkey, {
    VoidCallback? beforeNavigate,
  }) {
    beforeNavigate?.call();
    if (!claimLinkNavigation(context)) return;
    context.pushOtherProfile(hexPubkey);
  }

  static void navigateToProfileFromModal(
    BuildContext context,
    String hexPubkey, {
    VoidCallback? beforeNavigate,
  }) {
    final route = OtherProfileRouteData(
      npub: NostrKeyUtils.encodePubKey(hexPubkey),
    );
    _afterModalPop(
      context,
      beforeNavigate: beforeNavigate,
      // The route's own push opens your own profile in the Profile tab.
      navigate: (hostContext) => runDetached(
        route.push<void>(hostContext),
        'navigate after linkified text modal dismissal',
        logName: 'LinkifiedTextNavigation',
        category: LogCategory.ui,
      ),
    );
  }

  static void navigateToVideo(
    BuildContext context,
    String routeReference, {
    VoidCallback? beforeNavigate,
  }) {
    beforeNavigate?.call();
    _pushDetached(
      context,
      VideoDetailRouteData(id: routeReference).location,
      description: 'navigate to video',
    );
  }

  static void navigateToVideoFromModal(
    BuildContext context,
    String routeReference, {
    VoidCallback? beforeNavigate,
  }) {
    _pushAfterModalPop(
      context,
      VideoDetailRouteData(id: routeReference).location,
      beforeNavigate: beforeNavigate,
    );
  }

  static void navigateToSearch(
    BuildContext context,
    String username, {
    VoidCallback? beforeNavigate,
  }) {
    beforeNavigate?.call();
    if (!claimLinkNavigation(context)) return;
    _pushDetached(
      context,
      SearchQueryRouteData(query: username).location,
      description: 'navigate to search results',
    );
  }

  static void navigateToSearchFromModal(
    BuildContext context,
    String username, {
    VoidCallback? beforeNavigate,
  }) {
    _pushAfterModalPop(
      context,
      SearchQueryRouteData(query: username).location,
      beforeNavigate: beforeNavigate,
    );
  }

  static Future<void> handleUrlTap(
    String rawUrl, {
    BuildContext? context,
    bool dismissModalBeforeNavigation = false,
    VoidCallback? beforeNavigate,
    Future<void> Function(String rawUrl)? customHandler,
    DivineNip05PubkeyLookup? lookupNip05Pubkey,
  }) async {
    if (customHandler != null) {
      beforeNavigate?.call();
      await customHandler(rawUrl);
      return;
    }

    final uri = uriForRawUrl(rawUrl);
    if (uri == null) return;

    if (context != null &&
        context.mounted &&
        GoRouter.maybeOf(context) != null) {
      final resolution = await resolveDivineInAppRouteGuarded(
        context,
        uri,
        lookupNip05Pubkey: lookupNip05Pubkey,
      );
      switch (resolution.outcome) {
        case DivineRouteResolutionOutcome.aborted:
          return;
        case DivineRouteResolutionOutcome.externalFallback:
          break;
        case DivineRouteResolutionOutcome.resolved:
          final appRoute = resolution.route!;
          if (!context.mounted) return;
          if (dismissModalBeforeNavigation) {
            _afterModalPop(
              context,
              beforeNavigate: beforeNavigate,
              navigate: (hostContext) => runDetached(
                pushDivineInAppRoute(hostContext, appRoute).then<void>((_) {}),
                'navigate after linkified text modal dismissal',
                logName: 'LinkifiedTextNavigation',
                category: LogCategory.ui,
              ),
            );
            return;
          }

          beforeNavigate?.call();
          runDetached(
            pushDivineInAppRoute(context, appRoute).then<void>((_) {}),
            'navigate to Divine link',
            logName: 'LinkifiedTextNavigation',
            category: LogCategory.ui,
          );
          return;
      }
    }

    beforeNavigate?.call();
    final opened = await launchExternalUrl(uri);
    if (opened || context == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final message = context.l10n.relaySettingsFailedToOpenLink;
    // A snackbar raised while the modal is open lands underneath it.
    if (dismissModalBeforeNavigation &&
        ModalRoute.isCurrentOf(context) == true) {
      Navigator.of(context).pop();
    }
    messenger?.showSnackBar(
      DivineSnackbarContainer.snackBar(message, error: true),
    );
  }

  static Uri? uriForRawUrl(String rawUrl) {
    if (_emailRegex.hasMatch(rawUrl)) {
      return Uri(scheme: 'mailto', path: rawUrl);
    }
    final normalizedUrl =
        rawUrl.startsWith(
          RegExp('https?://', caseSensitive: false),
        )
        ? rawUrl
        : 'https://$rawUrl';
    return Uri.tryParse(normalizedUrl);
  }

  static void _pushAfterModalPop(
    BuildContext context,
    String location, {
    VoidCallback? beforeNavigate,
  }) {
    _afterModalPop(
      context,
      beforeNavigate: beforeNavigate,
      navigate: (hostContext) => _pushDetached(
        hostContext,
        location,
        description: 'navigate after linkified text modal dismissal',
      ),
    );
  }

  /// Closes the modal holding [context], then runs [navigate] from the root.
  ///
  /// Does nothing once that modal is no longer the current route. A mention
  /// navigates only after a profile lookup, by which time the modal may be
  /// closing, dismissed by the viewer or popped by an earlier tap. Popping
  /// then removes the page beneath it, and popping the last page leaves
  /// go_router with no matches.
  static void _afterModalPop(
    BuildContext context, {
    required void Function(BuildContext hostContext) navigate,
    VoidCallback? beforeNavigate,
  }) {
    if (ModalRoute.isCurrentOf(context) != true) return;
    final hostContext = Navigator.of(context, rootNavigator: true).context;
    beforeNavigate?.call();
    Navigator.of(context).pop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!hostContext.mounted) return;
      navigate(hostContext);
    });
  }

  static void _pushDetached(
    BuildContext context,
    String location, {
    required String description,
  }) {
    runDetached(
      context.push(location).then<void>((_) {}),
      description,
      logName: 'LinkifiedTextNavigation',
      category: LogCategory.ui,
    );
  }
}

final _emailRegex = RegExp(
  r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
);
