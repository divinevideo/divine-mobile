// ABOUTME: The line that marks a group rename, in the thread and as the inbox
// ABOUTME: row's preview: "Maya renamed the group to “Pier crew”".

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/widgets/dm_peer_name_builder.dart';
import 'package:openvine/utils/string_utils.dart';

/// The sentence that says the group was renamed to [name].
///
/// Names the viewer as "You" when [isMine], else [senderName]; without a
/// sender name yet it says only that the group was renamed.
String dmGroupRenameText(
  AppLocalizations l10n, {
  required String name,
  required bool isMine,
  String? senderName,
}) {
  // A name comes straight from another client, so it can carry unpaired
  // surrogates that crash the paragraph builder during layout.
  final safeName = StringUtils.sanitizeUtf16(name);
  if (isMine) return l10n.inboxGroupRenamedByYou(safeName);
  if (senderName == null || senderName.isEmpty) {
    return l10n.inboxGroupRenamed(safeName);
  }
  return l10n.inboxGroupRenamedBy(senderName, safeName);
}

/// A centered line in a group thread where a member renamed the group.
class DmGroupRenameNotice extends ConsumerWidget {
  const DmGroupRenameNotice({
    required this.name,
    required this.senderPubkey,
    required this.isMine,
    super.key,
  });

  /// The group's new name.
  final String name;

  /// Who renamed it.
  final String senderPubkey;

  /// Whether the viewer renamed it.
  final bool isMine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final senderName = isMine
        ? null
        : watchDmPeerName(context, ref, senderPubkey).name;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
      child: Text(
        dmGroupRenameText(
          context.l10n,
          name: name,
          isMine: isMine,
          senderName: senderName,
        ),
        textAlign: TextAlign.center,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: VineTheme.bodySmallFont(
          color: context.vineColors.onSurfaceVariant,
        ),
      ),
    );
  }
}
