// ABOUTME: Tells a user which relays kept a change from being saved, with a
// ABOUTME: way to the relay list where removing one helps.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/utils/relay_url_utils.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/manage_relays_button.dart';

/// How long the message stays: it names relays and offers a button, so it
/// needs more time than a one-line failure.
const Duration _relayGapSnackBarDuration = Duration(seconds: 12);

/// Why nothing was changed while the relays in [gap] stayed silent.
String relayGapText(AppLocalizations l10n, RelayGap gap) => switch (gap) {
  RelaysUnanswered(:final urls) => l10n.relaysUnansweredNothingChanged(
    urls.length,
    urls.map(relayDisplayName).join(', '),
  ),
  DefaultRelayUnanswered() => l10n.divineRelayUnansweredNothingChanged,
  NoRelayAnswered() => l10n.relaysUnreachableNothingChanged,
};

/// Whether removing a relay could help with [gap]. Nobody is asked to remove
/// Divine's own relay, or every relay because the connection is down.
bool relayGapOffersRelayList(RelayGap gap) => gap is RelaysUnanswered;

/// [relayGapText] on the page, with a button to the relay list when
/// [relayGapOffersRelayList].
class RelayGapNotice extends StatelessWidget {
  /// Creates a notice about [gap].
  const RelayGapNotice({required this.gap, super.key});

  /// What kept the change from being saved.
  final RelayGap gap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Semantics(
          container: true,
          liveRegion: true,
          child: Text(
            relayGapText(context.l10n, gap),
            style: VineTheme.bodySmallFont(
              color: context.vineColors.onErrorContainer,
            ),
          ),
        ),
        if (relayGapOffersRelayList(gap)) const ManageRelaysButton(),
      ],
    );
  }
}

/// Shows [relayGapText] in place of the current snackbar, with a button to the
/// relay list when [relayGapOffersRelayList].
void showRelayGapSnackBar(
  BuildContext context,
  RelayGap gap, {
  EdgeInsetsGeometry? margin,
}) {
  final l10n = context.l10n;
  final text = relayGapText(l10n, gap);
  // Both outlive the screen: the snackbar stays when the user goes back.
  final messenger = ScaffoldMessenger.of(context);
  final router = relayGapOffersRelayList(gap) ? GoRouter.of(context) : null;
  announceDetached(
    context,
    text,
    description: 'announce unanswered relays',
    logName: 'RelayGapMessage',
  );
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      DivineSnackbarContainer.snackBar(
        text,
        error: true,
        duration: _relayGapSnackBarDuration,
        margin: margin,
        actionLabel: router == null ? null : l10n.relaysManageAction,
        onActionPressed: router == null
            ? null
            : () {
                messenger.hideCurrentSnackBar();
                unawaited(router.push<void>(RoutePaths.relaySettings));
              },
        onDismissPressed: messenger.hideCurrentSnackBar,
        dismissSemanticLabel: l10n.commonClose,
      ),
    );
}
