// ABOUTME: Thin Settings screen tile opening /wallet when Cashu wallet is active.
// ABOUTME: Returns SizedBox.shrink when !kZapWalletCompiled or wallet disabled.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/config/wallet_build_config.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:openvine/router/route_paths.dart';

/// Thin slot mounted in SettingsScreen; renders nothing on iOS/macOS/Play
/// builds or when the current account is not eligible for wallet access.
class WalletSettingsTile extends ConsumerWidget {
  /// Creates a [WalletSettingsTile].
  const WalletSettingsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!kZapWalletCompiled) return const SizedBox.shrink();
    if (!ref.watch(walletEnabledProvider)) return const SizedBox.shrink();

    final l10n = context.l10n;
    final snapshot = ref.watch(walletSnapshotProvider).value;
    final balanceSats = snapshot?.totalSats ?? 0;
    final subtitle = balanceSats > 0
        ? l10n.walletBalanceSats(balanceSats)
        : l10n.walletSettingsSubtitle;

    return DivineListTile(
      icon: DivineIconName.lightning,
      title: l10n.walletTitle,
      subtitle: subtitle,
      onTap: () => context.push(RoutePaths.wallet),
    );
  }
}
