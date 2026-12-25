// ABOUTME: Chip for a badge someone shows on their profile, and the details
// ABOUTME: sheet it opens. Shared by the profile header and the profile card.

import 'package:badge_repository/badge_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/screens/badges/badge_editor_screen.dart';
import 'package:openvine/screens/badges/badges_screen.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/user_profile_tile.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:unified_logger/unified_logger.dart';

/// One of the badges someone shows on their profile, tappable for its details.
class ProfileBadgeChip extends StatelessWidget {
  /// Creates a chip for [badge].
  const ProfileBadgeChip({
    required this.badge,
    this.compact = false,
    this.backgroundColor,
    super.key,
  });

  /// The badge shown.
  final ProfileBadgeViewData badge;

  /// Hugs the content for a floating or filled chip: no 48dp height floor, no
  /// border, and the badge image sits as far from the leading edge as from
  /// the top and bottom, centred in the pill's rounded end. The static row
  /// keeps the full 48dp touch target, and its border, which is all that
  /// outlines a chip whose fill matches the page.
  final bool compact;

  /// Fill behind the badge. Defaults to the page surface.
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final imageUrl = badge.imageUrl;
    final l10n = context.l10n;
    const radius = 16.0;
    return Semantics(
      button: true,
      label: l10n.profileBadgeSemanticLabel(badge.displayName),
      child: Material(
        color: backgroundColor ?? context.vineColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: compact
              ? BorderSide.none
              : BorderSide(
                  color: context.vineColors.isLight
                      ? context.vineColors.outline
                      : VineTheme.neutral10,
                ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: () => showProfileBadgeSheet(context, badge),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: compact ? 0 : 48,
              minWidth: 48,
            ),
            child: Padding(
              padding: compact
                  ? const EdgeInsetsDirectional.fromSTEB(6, 6, 10, 6)
                  : const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ProfileBadgeImage(
                    imageUrl: imageUrl,
                    semanticLabel: badge.displayName,
                  ),
                  const SizedBox(width: 6),
                  // Flexible, so a long name ellipsizes within a floating
                  // chip's width cap instead of overflowing it.
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 180),
                      child: Text(
                        badge.displayName,
                        style: VineTheme.labelMediumFont(
                          color: context.vineColors.primaryText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileBadgeImage extends StatelessWidget {
  const _ProfileBadgeImage({
    required this.imageUrl,
    this.size = 20,
    this.semanticLabel,
  });

  final String? imageUrl;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final label =
        semanticLabel ?? context.l10n.profileBadgeFallbackSemanticLabel;
    final fallback = DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: VineTheme.vineGreen,
      ),
      child: Center(
        child: ExcludeSemantics(
          child: Text(
            'B',
            style: VineTheme.labelSmallFont(color: VineTheme.primaryDarkGreen),
          ),
        ),
      ),
    );

    return Semantics(
      image: true,
      label: label,
      child: ExcludeSemantics(
        child: SizedBox(
          width: size,
          height: size,
          child: imageUrl == null || imageUrl!.isEmpty
              ? fallback
              : ClipOval(
                  child: VineCachedImage(
                    imageUrl: imageUrl!,
                    width: size,
                    height: size,
                    // Badge pictures are served full size, some several MB.
                    // Decoded twice as wide as shown, so a picture up to
                    // twice as wide as tall still fills the circle sharply.
                    memCacheWidth:
                        (size * 2 * MediaQuery.devicePixelRatioOf(context))
                            .ceil(),
                    errorWidget: (_, _, _) => fallback,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Opens the details of [badge]: what it is, who awarded it, and who has it.
void showProfileBadgeSheet(BuildContext context, ProfileBadgeViewData badge) {
  _runDetached(
    _awaitResult(
      VineBottomSheet.show<void>(
        context: context,
        showHeaderDivider: false,
        body: _ProfileBadgeDetailsSheet(badge: badge),
      ),
    ),
    'show profile badge sheet',
  );
}

class _ProfileBadgeDetailsSheet extends ConsumerWidget {
  const _ProfileBadgeDetailsSheet({required this.badge});

  static const _maxVisibleRecipients = 12;

  final ProfileBadgeViewData badge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(blocklistVersionProvider);
    final blocklist = ref.watch(contentBlocklistRepositoryProvider);
    final issuerPubkey = badge.issuerPubkey;
    // Award `p` tags arrive raw. Filter, dedupe, render and link one
    // canonical hex key, so no spelling of a hidden account gets a row.
    final recipients = {
      for (final tag in badge.uniqueRecipientPubkeys)
        if (NostrKeyUtils.isValidKey(tag)) tag.toLowerCase(),
    }.where((pubkey) => !blocklist.shouldFilterFromFeeds(pubkey)).toList();
    final visibleRecipients = recipients.take(_maxVisibleRecipients).toList();
    final hiddenRecipientCount = recipients.length - visibleRecipients.length;
    final description = badge.description?.trim();
    final l10n = context.l10n;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ProfileBadgeImage(
                    imageUrl: badge.imageUrl,
                    size: 56,
                    semanticLabel: badge.displayName,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          badge.displayName,
                          style: VineTheme.titleMediumFont(
                            color: context.vineColors.onSurface,
                          ),
                        ),
                        if (description != null && description.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            description,
                            style: VineTheme.bodyMediumFont(
                              color: context.vineColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (issuerPubkey != null &&
                  issuerPubkey.isNotEmpty &&
                  !blocklist.shouldFilterFromFeeds(issuerPubkey)) ...[
                const SizedBox(height: 24),
                _ProfileBadgeSheetSectionTitle(l10n.profileBadgeAwardedBy),
                UserProfileTile(
                  pubkey: issuerPubkey,
                  showFollowButton: false,
                  onTap: () =>
                      _openProfileFromBadgeSheet(context, issuerPubkey),
                ),
              ],
              if (recipients.isNotEmpty) ...[
                const SizedBox(height: 12),
                _ProfileBadgeSheetSectionTitle(l10n.profileBadgeRecipients),
                for (final recipientPubkey in visibleRecipients)
                  UserProfileTile(
                    pubkey: recipientPubkey,
                    showFollowButton: false,
                    onTap: () =>
                        _openProfileFromBadgeSheet(context, recipientPubkey),
                  ),
                if (hiddenRecipientCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 4),
                    child: Text(
                      l10n.profileBadgeMoreRecipients(hiddenRecipientCount),
                      style: VineTheme.bodySmallFont(
                        color: context.vineColors.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              Text(
                l10n.profileBadgeFooterBody,
                style: VineTheme.bodySmallFont(
                  color: context.vineColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              DivineButton(
                label: l10n.profileBadgeFooterLink,
                type: DivineButtonType.secondary,
                size: DivineButtonSize.small,
                leadingIcon: DivineIconName.plus,
                onPressed: () => _openBadgeEditorFromBadgeSheet(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileBadgeSheetSectionTitle extends StatelessWidget {
  const _ProfileBadgeSheetSectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 2),
      child: Text(
        text,
        style: VineTheme.labelMediumFont(
          color: context.vineColors.onSurfaceVariant,
        ),
      ),
    );
  }
}

void _openProfileFromBadgeSheet(BuildContext context, String pubkey) {
  final route = OtherProfileRouteData(npub: NostrKeyUtils.encodePubKey(pubkey));
  final router = GoRouter.of(context);
  // Read before the pop, while the sheet's context is still mounted.
  final isOwnProfile = route.namesSignedInAccount(context);
  Navigator.of(context).pop();
  if (isOwnProfile) {
    router.go(route.ownProfileTab.location);
    return;
  }
  _runDetached(
    _awaitResult(router.push<Object?>(route.location)),
    'open badge recipient profile',
  );
}

void _openBadgeEditorFromBadgeSheet(BuildContext context) {
  final router = GoRouter.of(context);
  Navigator.of(context).pop();
  // Seat the dashboard under the editor. The editor pops itself once the
  // badge is published, and landing back on someone's profile reads as if
  // nothing happened — the new badge is on the dashboard.
  _runDetached(
    _awaitResult(router.push<Object?>(BadgesScreen.path)),
    'open badges dashboard',
  );
  _runDetached(
    _awaitResult(router.push<Object?>(BadgeEditorScreen.createPath)),
    'open badge editor',
  );
}

void _runDetached(Future<void> operation, String description) {
  runDetached(
    operation,
    description,
    logName: 'ProfileBadgeChip',
    category: LogCategory.ui,
  );
}

Future<void> _awaitResult(Future<Object?> operation) async {
  await operation;
}
