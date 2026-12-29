// ABOUTME: Tells a user which relays kept their profile from being read or
// ABOUTME: saved, and offers what helps: trying again or the relay list.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/relay_url_utils.dart';
import 'package:openvine/widgets/manage_relays_button.dart';
import 'package:profile_repository/profile_repository.dart';

/// Why the profile could not be read or saved while [relays] stay silent.
///
/// Nobody is asked to remove Divine's own relay, so a message about it only
/// suggests trying again.
String profileRelaysUnansweredText(
  AppLocalizations l10n,
  UnansweredProfileRelays relays,
) => relays.includesDefaultRelay
    ? l10n.profileDivineRelayUnanswered
    : l10n.profileRelaysUnanswered(
        relays.urls.length,
        relays.urls.map(relayDisplayName).join(', '),
      );

/// Says which [relays] did not answer, with a way to the relay list unless
/// Divine's own relay is one of them.
class ProfileRelaysUnansweredNotice extends StatelessWidget {
  /// Creates a notice about [relays].
  const ProfileRelaysUnansweredNotice({
    required this.relays,
    this.onRetry,
    super.key,
  });

  /// The relays that did not answer.
  final UnansweredProfileRelays relays;

  /// Asks the relays again, or null where the control that failed is still on
  /// screen to be used again.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final canManageRelays = !relays.includesDefaultRelay;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Semantics(
          container: true,
          child: Text(
            profileRelaysUnansweredText(context.l10n, relays),
            style: VineTheme.bodySmallFont(
              color: context.vineColors.onErrorContainer,
            ),
          ),
        ),
        if (onRetry != null || canManageRelays)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (onRetry case final onRetry?)
                DivineButton(
                  label: context.l10n.commonRetry,
                  type: DivineButtonType.secondary,
                  size: DivineButtonSize.small,
                  maxLines: 3,
                  onPressed: onRetry,
                ),
              if (canManageRelays) const ManageRelaysButton(),
            ],
          ),
      ],
    );
  }
}
