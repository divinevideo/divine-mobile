// ABOUTME: Button beside a message about relays that did not answer, opening
// ABOUTME: the relay list, where they can be removed.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/route_paths.dart';

/// Opens the relay list on top of the current screen.
class ManageRelaysButton extends StatelessWidget {
  /// Creates a button to the relay list.
  const ManageRelaysButton({super.key});

  @override
  Widget build(BuildContext context) {
    return DivineButton(
      label: context.l10n.relaysManageAction,
      type: DivineButtonType.secondary,
      size: DivineButtonSize.small,
      maxLines: 3,
      // Pushed, so what the user typed is still there on the way back.
      onPressed: () => context.push(RoutePaths.relaySettings),
    );
  }
}
