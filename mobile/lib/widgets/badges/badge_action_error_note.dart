// ABOUTME: Says above a list of badges that accepting, removing or hiding one
// ABOUTME: failed, and which relays kept it from being saved.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:nostr_client/nostr_client.dart' show RelayGap;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/relay_gap_message.dart';

/// Tells the user that the last badge action failed.
class BadgeActionErrorNote extends StatelessWidget {
  /// Creates a note about a failed badge action.
  const BadgeActionErrorNote({required this.relayGap, super.key});

  /// Which relays were the reason, or null for any other.
  final RelayGap? relayGap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: switch (relayGap) {
        final gap? => RelayGapNotice(gap: gap),
        null => Semantics(
          container: true,
          liveRegion: true,
          child: Text(
            context.l10n.badgesUpdateError,
            style: VineTheme.bodySmallFont(color: VineTheme.error),
          ),
        ),
      },
    );
  }
}
