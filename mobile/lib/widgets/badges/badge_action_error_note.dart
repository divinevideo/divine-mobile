// ABOUTME: Says above a list of badges that accepting, removing or hiding one
// ABOUTME: failed, and which relays kept it from being saved.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:nostr_client/nostr_client.dart' show RelayGap;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/relay_gap_message.dart';

/// Puts a note above a list of badges when the last badge action failed.
///
/// The note stays in view while the list scrolls. It gets at most half of the
/// room: on a small screen with large text it scrolls in place rather than
/// push the list off the screen.
class BadgeActionErrorNote extends StatelessWidget {
  /// Creates a note about a failed badge action above [child].
  const BadgeActionErrorNote({
    required this.visible,
    required this.relayGap,
    required this.child,
    super.key,
  });

  /// Whether the last badge action failed.
  final bool visible;

  /// Which relays were the reason, or null for any other.
  final RelayGap? relayGap;

  /// The scrolling list of badges.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (visible)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: constraints.maxHeight / 2),
              child: SingleChildScrollView(
                primary: false,
                // Pulling the note down refreshes, as pulling the list does.
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: switch (relayGap) {
                  final gap? => RelayGapNotice(gap: gap),
                  null => Semantics(
                    container: true,
                    liveRegion: true,
                    child: Text(
                      context.l10n.badgesUpdateError,
                      style: VineTheme.bodySmallFont(
                        color: context.vineColors.onErrorContainer,
                      ),
                    ),
                  ),
                },
              ),
            ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
