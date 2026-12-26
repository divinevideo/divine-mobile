// ABOUTME: Opens the viewer's conversation with someone from their profile,
// ABOUTME: unless the viewer may not message them

import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/router/routes/messaging_routes.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Whether the current user may not DM [pubkey] (#176) — DM-restricted
/// (protected minor, or an unresolved status that fails closed) and this
/// pubkey is not an approved official recipient. Drives hiding the Message
/// affordance and guards the tap itself.
///
/// Pass a watched [isDmRestricted] from a build, so it follows the status.
bool isProfileMessagingRestricted(
  WidgetRef ref, {
  required String pubkey,
  bool? isDmRestricted,
}) {
  if (!(isDmRestricted ?? ref.read(isDmRestrictedProvider))) return false;
  return !ref
      .read(officialAccountsServiceProvider)
      .isApprovedMinorDmRecipientSync(pubkey);
}

/// Opens the viewer's conversation with [pubkey].
void openProfileConversation(
  BuildContext context,
  WidgetRef ref, {
  required String pubkey,
}) {
  // Defense-in-depth: the button is hidden when blocked, but a stale tap or
  // programmatic call must not open a conversation the minor can't use.
  if (isProfileMessagingRestricted(ref, pubkey: pubkey)) return;
  final currentPubkey = ref.read(authServiceProvider).currentPublicKeyHex;
  if (currentPubkey == null || currentPubkey.isEmpty) return;
  // The route id must be the canonical sha256 of the sorted participants —
  // the same id `sendMessage` persists under. Passing the raw peer pubkey
  // here opened a thread whose id matched no stored row, so history never
  // rendered and messages sent from this screen never appeared in it.
  runDetached(
    ConversationRouteData(
      id: DmRepository.computeConversationId([currentPubkey, pubkey]),
      $extra: [pubkey],
    ).push<void>(context),
    'open direct message from profile',
    logName: 'ProfileConversation',
    category: LogCategory.ui,
  );
}
