// ABOUTME: The line that marks a group rename, in the thread and as the inbox
// ABOUTME: row's preview: "Maya renamed the group to “Pier crew”".

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/dm/conversation/conversation_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/dm_display_text.dart';
import 'package:openvine/screens/inbox/widgets/dm_peer_name_builder.dart';
import 'package:openvine/utils/string_utils.dart';
import 'package:text_sanitizer/text_sanitizer.dart';

/// The sentence that says the group was renamed to [name].
///
/// Names the viewer as "You" when [isMine], else [senderName]; without a
/// sender name, or with one that is empty once cleaned, it says only that the
/// group was renamed. [name] and [senderName] are shown as bounded plain text
/// on one line: any member's client sets the name, and a display name is
/// whatever its owner chose.
String dmGroupRenameText(
  AppLocalizations l10n, {
  required String name,
  required bool isMine,
  String? senderName,
}) {
  final safeName = _plainOneLine(name);
  if (isMine) return l10n.inboxGroupRenamedByYou(safeName);
  final safeSender = _plainOneLine(senderName ?? '').trim();
  if (safeSender.isEmpty) return l10n.inboxGroupRenamed(safeName);
  return l10n.inboxGroupRenamedBy(safeSender, safeName);
}

/// Every hard break Flutter's text layout honours, in runs.
final _lineBreaks = RegExp(
  r'(?:\r\n|[\n\r\u{B}\u{C}\u{85}\u{2028}\u{2029}])+',
  unicode: true,
);

/// Explicit bidi controls. One left open in a name reorders the sentence's
/// own words after it.
final _bidiControls = RegExp(
  r'[\u{61C}\u{200E}\u{200F}\u{202A}-\u{202E}\u{2066}-\u{2069}]',
  unicode: true,
);

/// [text] as one line that cannot pass for, or rearrange, the text around it.
String _plainOneLine(String text) {
  final bounded = sliceDmDisplayText(text, dmPreviewDisplayCodeUnits).text;
  // Unpaired surrogates crash the paragraph builder during layout.
  final wellFormed = StringUtils.sanitizeUtf16(bounded);
  // Controls go before the combining-mark cap: each one would let two more
  // marks through.
  final oneLine = wellFormed
      .replaceAll(_bidiControls, '')
      .replaceAll(_lineBreaks, ' ');
  return sanitizeForDisplay(oneLine);
}

/// A centered line in a group thread where a member renamed the group.
class DmGroupRenameNotice extends ConsumerWidget {
  const DmGroupRenameNotice({
    required this.name,
    required this.senderPubkey,
    required this.isMine,
    this.deliveryStatus = DmDeliveryStatus.delivered,
    this.onTap,
    super.key,
  });

  /// The group's new name.
  final String name;

  /// Who renamed it.
  final String senderPubkey;

  /// Whether the viewer renamed it.
  final bool isMine;

  /// Delivery state for the viewer's own rename. Received notices ignore it.
  final DmDeliveryStatus deliveryStatus;

  /// Called when tapping a failed own rename to retry or remove it.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final senderName = isMine
        ? null
        : watchDmPeerName(context, ref, senderPubkey).name;
    final statusLabel = isMine ? _statusLabel(context.l10n) : null;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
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
          if (statusLabel != null) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                ExcludeSemantics(
                  child: DivineIcon(
                    icon: DivineIconName.warningCircle,
                    size: 14,
                    color: context.vineColors.onErrorContainer,
                  ),
                ),
                Flexible(
                  child: Text(
                    statusLabel,
                    textAlign: TextAlign.center,
                    textWidthBasis: TextWidthBasis.longestLine,
                    style: VineTheme.labelSmallFont(
                      color: context.vineColors.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return Semantics(
      button: true,
      // The tap opens the resend-or-delete sheet a failed bubble opens.
      onTapHint: context.l10n.dmMessageBubbleFailedTapHint,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: content,
      ),
    );
  }

  String? _statusLabel(AppLocalizations l10n) => switch (deliveryStatus) {
    DmDeliveryStatus.failed => l10n.dmStatusFailed,
    DmDeliveryStatus.blocked => l10n.dmSendBlockedRetiredMessage,
    DmDeliveryStatus.notSentToEveryone => l10n.dmStatusNotSentToEveryone,
    DmDeliveryStatus.notSent => l10n.dmStatusNotSent,
    DmDeliveryStatus.pending ||
    DmDeliveryStatus.delivered ||
    DmDeliveryStatus.deliveredSelfFailed => null,
  };
}
