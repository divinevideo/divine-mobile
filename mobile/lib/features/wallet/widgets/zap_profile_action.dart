// ABOUTME: Thin Zap icon button mounted in other-user ProfileActionButtons.
// ABOUTME: Resolves recipient lud16/lud06 on tap and presents the Zap sheet.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/config/wallet_build_config.dart';
import 'package:openvine/features/wallet/widgets/zap_bottom_sheet.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:wallet_repository/wallet_repository.dart';

/// Thin Zap icon button slot for another user's profile action row.
class ZapProfileAction extends ConsumerWidget {
  /// Creates a [ZapProfileAction].
  const ZapProfileAction({
    required this.recipientPubkey,
    this.recipientDisplayName,
    super.key,
  });

  /// Recipient's 64-char hex pubkey.
  final String recipientPubkey;

  /// Optional recipient display name shown in the Zap sheet title.
  final String? recipientDisplayName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!kZapWalletCompiled) return const SizedBox.shrink();
    if (!ref.watch(walletEnabledProvider)) return const SizedBox.shrink();

    return DivineIconButton(
      icon: DivineIconName.lightning,
      type: DivineIconButtonType.secondary,
      size: DivineIconButtonSize.small,
      semanticLabel: context.l10n.zapActionLabel,
      onPressed: () async {
        final repository = ref.read(walletRepositoryProvider);
        if (!repository.isEnabled) return;
        final profile = (await AsyncValue.guard(
          () => ref.read(fetchUserProfileProvider(recipientPubkey).future),
        )).value;
        if (!context.mounted ||
            !identical(repository, ref.read(walletRepositoryProvider)) ||
            !ref.read(canTargetUserProvider(recipientPubkey))) {
          return;
        }
        final target = ZapTarget(
          recipientPubkey: recipientPubkey,
          recipientLud16: profile?.lud16,
          recipientLud06: profile?.lud06,
        );
        await showZapBottomSheet(
          context: context,
          walletRepository: repository,
          target: target,
          recipientDisplayName:
              recipientDisplayName ?? profile?.bestDisplayName,
        );
      },
    );
  }
}
