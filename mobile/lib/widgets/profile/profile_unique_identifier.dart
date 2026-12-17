// ABOUTME: The line under a profile name: Divine username, NIP-05 or npub.
// ABOUTME: Tapping it copies the profile link.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/profile_link/profile_link_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/nip05_verification_provider.dart';
import 'package:openvine/utils/clipboard_utils.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:profile_repository/profile_repository.dart';

/// Unique identifier display (confirmed Divine username, NIP-05, or full npub
/// with ellipsis).
/// Uses profile accent color when available, falls back to vineGreen.
/// Shows your own Divine username as its `username.divine.video` domain.
/// Hides unverified NIP-05s for other profiles (potential impersonation).
/// Tapping copies the subdomain URL only once ownership is confirmed, by the
/// verified claim or by the name server's by-pubkey lookup.
class ProfileUniqueIdentifier extends ConsumerWidget {
  /// Creates the identifier line for the account at [userIdHex].
  const ProfileUniqueIdentifier({
    required this.userIdHex,
    required this.profile,
    required this.isOwnProfile,
    this.accentColor,
    super.key,
  });

  /// Hex pubkey of the account.
  final String userIdHex;

  /// The account's profile, or null while it is unknown.
  final UserProfile? profile;

  /// Whether the signed-in viewer owns the profile.
  final bool isOwnProfile;

  /// Optional accent color (from profile color) for the link text and icon.
  final Color? accentColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolvedLink = context.select<ProfileLinkCubit, ProfileLink>(
      (cubit) => cubit.state.link,
    );
    final nip05 = profile?.displayNip05;
    final showProfileDomain =
        isOwnProfile &&
        (resolvedLink.username != null || profile?.divineUsername != null);
    final hasNip05 = nip05 != null && nip05.isNotEmpty;
    final npub = NostrKeyUtils.encodePubKey(userIdHex);
    final linkColor = context.vineColors.accentPositive;

    // Watch NIP-05 verification status
    final verificationStatus = hasNip05
        ? ref
              .watch(
                nip05ClaimVerificationProvider(
                  Nip05Claim(pubkey: userIdHex, nip05: profile!.nip05!),
                ),
              )
              .whenOrNull(data: (status) => status)
        : null;

    final verificationFailed =
        verificationStatus == Nip05VerificationStatus.failed;

    // For other profiles: hide unverified NIP-05s (show npub instead)
    // For own profile: keep showing the claim, even when it failed
    final String displayText;
    if (resolvedLink.username != null) {
      displayText = isOwnProfile
          ? '${resolvedLink.username}.divine.video'
          : '@${resolvedLink.username}';
    } else if (hasNip05) {
      if (verificationFailed && !isOwnProfile) {
        // Don't show unverified NIP-05s for other users - potential impersonation
        displayText = truncateNpubForDisplay(npub);
      } else {
        displayText = showProfileDomain
            ? nip05.substring(1)
            : profile!.shortDisplayNip05!;
      }
    } else {
      displayText = truncateNpubForDisplay(npub);
    }

    return Semantics(
      button: true,
      hint: context.l10n.authCopyUrl,
      child: GestureDetector(
        onTap: () {
          runDetached(
            ClipboardUtils.copy(
              context,
              resolvedLink.url,
              message: context.l10n.profileLinkCopied,
            ),
            'copy profile link',
            logName: 'ProfileUniqueIdentifier',
            category: LogCategory.ui,
          );
        },
        child: Text(
          displayText,
          style: VineTheme.bodyMediumFont(color: linkColor).copyWith(
            decoration: showProfileDomain ? TextDecoration.underline : null,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

/// Maximum characters of a raw npub to show before the ellipsis when it is
/// used as the fallback identifier on the profile screen.
const int profileNpubMaxChars = 16;

/// Trim a raw npub for the profile identifier row.
///
/// Shows the first [profileNpubMaxChars] characters followed by an ellipsis
/// when the npub is longer than that. Used only when no NIP-05 / divine
/// username is available (or the NIP-05 is unverified on another user's
/// profile).
String truncateNpubForDisplay(String npub) {
  if (npub.length <= profileNpubMaxChars) return npub;
  return '${npub.substring(0, profileNpubMaxChars)}...';
}
