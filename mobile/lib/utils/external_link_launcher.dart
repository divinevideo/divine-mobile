// ABOUTME: Shared launcher for outbound links with Divine route handling.
// ABOUTME: Centralizes external-link confirmation and trusted-domain policy.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nostr_sdk/nip05/nip05_validor.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/router/universal_link_resolver.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/npub_hex.dart';
import 'package:openvine/utils/public_identifier_normalizer.dart';
import 'package:url_launcher/url_launcher.dart';

/// Looks up the hex pubkey for a NIP-05 identifier (injectable for tests).
typedef DivineNip05PubkeyLookup = Future<String?> Function(String nip05);

/// Active NIP-05 link resolutions keyed by normalized URI so rapid double-taps
/// during a slow lookup neither issue duplicate fetches nor push duplicate
/// routes.
final Set<String> _inFlightDivineLinkResolutions = <String>{};

final _emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');

const _trustedDomains = {
  'divine.video',
};

bool isTrustedExternalLinkHost(String host) {
  final lower = host.toLowerCase();
  return _trustedDomains.any(
    (domain) => lower == domain || lower.endsWith('.$domain'),
  );
}

/// Resolves a Divine URL to an in-app GoRouter path, including username
/// profile URLs (`https://<user>.divine.video` and `https://divine.video/u/<user>`)
/// resolved via NIP-05 lookup.
Future<String?> resolveDivineInAppRoute(
  Uri uri, {
  DivineNip05PubkeyLookup? lookupNip05Pubkey,
}) async {
  final directRoute = divineUrlToPushRoute(uri);
  if (directRoute != null) return directRoute;

  final nip05 = divineProfileNip05ForUri(uri);
  if (nip05 == null) return null;

  try {
    final rawPubkey = await (lookupNip05Pubkey ?? Nip05Validor.getPubkey)(
      nip05,
    );
    if (rawPubkey == null || rawPubkey.isEmpty) return null;
    final normalized = normalizePublicIdentifier(rawPubkey);
    if (normalized == null) return null;
    return ProfileScreenRouter.pathForNpub(
      Uri.encodeComponent(NostrKeyUtils.encodePubKey(normalized.hexPubkey)),
    );
  } on Object {
    return null;
  }
}

/// Result of attempting to resolve a Divine URL while guarding against
/// concurrent taps and navigation/unmount races.
enum DivineRouteResolutionOutcome {
  /// The URI resolved to an in-app [route] while the origin stayed active.
  resolved,

  /// The URI is not an in-app Divine route (or NIP-05 lookup returned null)
  /// while the origin stayed active, so external launch may proceed.
  externalFallback,

  /// A duplicate tap arrived while a lookup for the same URI was already
  /// running, or the origin widget/route ceased to be current during the
  /// lookup. Callers must take no further action.
  aborted,
}

/// Resolves [uri] for an active [context], returning the synchronous route
/// immediately when possible and guarding async NIP-05 lookups against
/// double-taps, unmounting, and route/modal dismissal.
Future<({DivineRouteResolutionOutcome outcome, String? route})>
resolveDivineInAppRouteGuarded(
  BuildContext context,
  Uri uri, {
  DivineNip05PubkeyLookup? lookupNip05Pubkey,
}) async {
  final directRoute = divineUrlToPushRoute(uri);
  if (directRoute != null) {
    return (
      outcome: DivineRouteResolutionOutcome.resolved,
      route: directRoute,
    );
  }

  final nip05 = divineProfileNip05ForUri(uri);
  if (nip05 == null) {
    return (
      outcome: DivineRouteResolutionOutcome.externalFallback,
      route: null,
    );
  }

  final key = uri.toString();
  if (!_inFlightDivineLinkResolutions.add(key)) {
    return (outcome: DivineRouteResolutionOutcome.aborted, route: null);
  }

  try {
    final appRoute = await resolveDivineInAppRoute(
      uri,
      lookupNip05Pubkey: lookupNip05Pubkey,
    );
    if (!context.mounted || ModalRoute.isCurrentOf(context) != true) {
      return (outcome: DivineRouteResolutionOutcome.aborted, route: null);
    }
    if (appRoute != null) {
      return (
        outcome: DivineRouteResolutionOutcome.resolved,
        route: appRoute,
      );
    }
    return (
      outcome: DivineRouteResolutionOutcome.externalFallback,
      route: null,
    );
  } finally {
    _inFlightDivineLinkResolutions.remove(key);
  }
}

/// Extracts the decoded `npub` when [appRoute] is a profile route
/// (`/profile/:npub` or `/profile/:npub/:index`), or null otherwise.
String? profileNpubForRoute(String appRoute) {
  final parsed = Uri.tryParse(appRoute);
  if (parsed == null || parsed.hasQuery) return null;
  final List<String> segments;
  try {
    segments = parsed.pathSegments;
  } on FormatException {
    return null;
  }
  if ((segments.length == 2 || segments.length == 3) &&
      segments[0] == 'profile' &&
      segments[1].isNotEmpty) {
    return segments[1];
  }
  return null;
}

/// Whether [npub] identifies the signed-in account in [context], returning
/// `false` if no [ProviderScope] is mounted in the widget tree.
bool isSignedInProfileNpub(BuildContext context, String npub) {
  final hasScope =
      context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() !=
          null ||
      context.findAncestorWidgetOfExactType<ProviderScope>() != null;
  if (!hasScope) return false;
  final currentHex = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(authServiceProvider).currentPublicKeyHex;
  return routeIdentifiesUser(npub, currentHex);
}

/// Pushes an internal Divine route resolved by [resolveDivineInAppRoute].
///
/// Profile routes (`/profile/:npub` and `/profile/:npub/:index`) switch to the
/// Profile tab via `go` when targeting the signed-in user (preventing a
/// duplicate shell stack, #11097) and push [OtherProfileRouteData] otherwise.
///
/// Returns `true` if a [GoRouter] was available and navigation was started.
Future<bool> pushDivineInAppRoute(
  BuildContext context,
  String appRoute,
) async {
  if (!context.mounted) return false;
  final router = GoRouter.maybeOf(context);
  if (router == null) return false;

  final profileNpub = profileNpubForRoute(appRoute);
  if (profileNpub != null) {
    if (isSignedInProfileNpub(context, profileNpub)) {
      router.go(appRoute);
      return true;
    }
    await router.push<void>(OtherProfileRouteData(npub: profileNpub).location);
    return true;
  }

  await router.push<void>(appRoute);
  return true;
}

Future<void> openExternalLink(
  BuildContext context,
  String link, {
  bool requireConfirmationForUntrusted = true,
  DivineNip05PubkeyLookup? lookupNip05Pubkey,
}) async {
  final uri = _uriFromLink(link);
  if (uri == null) return;

  if (GoRouter.maybeOf(context) != null) {
    final resolution = await resolveDivineInAppRouteGuarded(
      context,
      uri,
      lookupNip05Pubkey: lookupNip05Pubkey,
    );
    switch (resolution.outcome) {
      case DivineRouteResolutionOutcome.resolved:
        if (context.mounted) {
          await pushDivineInAppRoute(context, resolution.route!);
        }
        return;
      case DivineRouteResolutionOutcome.aborted:
        return;
      case DivineRouteResolutionOutcome.externalFallback:
        break;
    }
  }

  if (requireConfirmationForUntrusted &&
      uri.scheme != 'mailto' &&
      !isTrustedExternalLinkHost(uri.host)) {
    if (!context.mounted) return;
    final confirmed = await _confirmExternalLink(context, uri);
    if (confirmed != true) return;
  }

  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

Uri? _uriFromLink(String link) {
  final trimmed = link.trim();
  if (trimmed.isEmpty) return null;
  if (_emailRegex.hasMatch(trimmed)) {
    return Uri(scheme: 'mailto', path: trimmed);
  }
  final normalized =
      trimmed.startsWith(RegExp('https?://', caseSensitive: false))
      ? trimmed
      : 'https://$trimmed';
  return Uri.tryParse(normalized);
}

Future<bool?> _confirmExternalLink(BuildContext context, Uri uri) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: context.vineColors.card,
      title: Text(
        ctx.l10n.messageExternalLinkDialogTitle,
        style: VineTheme.titleMediumFont(color: context.vineColors.primaryText),
      ),
      content: Text(
        ctx.l10n.messageExternalLinkDialogBody(uri.toString()),
        style: VineTheme.bodyMediumFont(
          color: context.vineColors.secondaryText,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => ctx.popModalIfMounted(false),
          child: Text(
            ctx.l10n.commonCancel,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.onSurface,
            ),
          ),
        ),
        TextButton(
          onPressed: () => ctx.popModalIfMounted(true),
          child: Text(
            ctx.l10n.messageExternalLinkDialogOpen,
            style: VineTheme.bodyMediumFont(color: VineTheme.primary),
          ),
        ),
      ],
    ),
  );
}
