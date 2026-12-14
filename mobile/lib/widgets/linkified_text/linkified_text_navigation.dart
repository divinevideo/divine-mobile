import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/router/nav_extensions.dart';
import 'package:openvine/router/navigation/hashtag_feed_navigation.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/router/routes/search_routes.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/external_link_launcher.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:url_launcher/url_launcher.dart';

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
      final appRoute = await resolveDivineInAppRoute(
        uri,
        lookupNip05Pubkey: lookupNip05Pubkey,
      );
      if (appRoute != null && context.mounted) {
        final profileNpub = gridProfileNpubForRoute(appRoute);
        if (dismissModalBeforeNavigation) {
          if (profileNpub != null) {
            final route = OtherProfileRouteData(npub: profileNpub);
            _afterModalPop(
              context,
              beforeNavigate: beforeNavigate,
              navigate: (hostContext) => runDetached(
                route.push<void>(hostContext),
                'navigate after linkified text modal dismissal',
                logName: 'LinkifiedTextNavigation',
                category: LogCategory.ui,
              ),
            );
          } else {
            _pushAfterModalPop(
              context,
              appRoute,
              beforeNavigate: beforeNavigate,
            );
          }
          return;
        }

        beforeNavigate?.call();
        if (profileNpub != null) {
          final route = OtherProfileRouteData(npub: profileNpub);
          runDetached(
            route.push<void>(context),
            'navigate to Divine profile link',
            logName: 'LinkifiedTextNavigation',
            category: LogCategory.ui,
          );
        } else {
          _pushDetached(
            context,
            appRoute,
            description: 'navigate to Divine link',
          );
        }
        return;
      }
    }

    beforeNavigate?.call();
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<void> launchRawUrl(String rawUrl) async {
    final uri = uriForRawUrl(rawUrl);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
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
