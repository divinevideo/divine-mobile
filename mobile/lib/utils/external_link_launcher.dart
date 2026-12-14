// ABOUTME: Shared launcher for outbound links with Divine route handling.
// ABOUTME: Centralizes external-link confirmation and trusted-domain policy.

import 'package:divine_ui/divine_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nostr_sdk/nip05/nip05_validor.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/router/universal_link_resolver.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/public_identifier_normalizer.dart';
import 'package:url_launcher/url_launcher.dart';

/// Looks up the hex pubkey for a NIP-05 identifier (injectable for tests).
typedef DivineNip05PubkeyLookup = Future<String?> Function(String nip05);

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

/// Extracts the decoded `npub` when [appRoute] is a grid-mode profile route
/// (`/profile/:npub`), or null otherwise.
String? gridProfileNpubForRoute(String appRoute) {
  final parsed = Uri.tryParse(appRoute);
  if (parsed == null || parsed.hasQuery) return null;
  final segments = parsed.pathSegments;
  if (segments.length == 2 &&
      segments[0] == 'profile' &&
      segments[1].isNotEmpty) {
    return segments[1];
  }
  return null;
}

/// Pushes an internal Divine route resolved by [resolveDivineInAppRoute].
///
/// Grid-mode profile routes go through [OtherProfileRouteData.push] so another
/// creator's profile stacks cleanly with a back button while the signed-in
/// user's own profile switches to the Profile tab (#11097).
///
/// Returns `true` if a [GoRouter] was available and navigation was started.
Future<bool> pushDivineInAppRoute(
  BuildContext context,
  String appRoute,
) async {
  if (!context.mounted) return false;
  final router = GoRouter.maybeOf(context);
  if (router == null) return false;

  final profileNpub = gridProfileNpubForRoute(appRoute);
  if (profileNpub != null) {
    await OtherProfileRouteData(npub: profileNpub).push<void>(context);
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
    final appRoute = await resolveDivineInAppRoute(
      uri,
      lookupNip05Pubkey: lookupNip05Pubkey,
    );
    if (appRoute != null && context.mounted) {
      await pushDivineInAppRoute(context, appRoute);
      return;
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
