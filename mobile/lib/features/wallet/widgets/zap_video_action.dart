// ABOUTME: Thin Zap action button mounted in the video overlay action column.
// ABOUTME: Resolves recipient profile lud16/lud06 on tap and opens Zap sheet.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/config/wallet_build_config.dart';
import 'package:openvine/features/wallet/widgets/zap_bottom_sheet.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:openvine/widgets/video_feed_item/actions/video_action_button.dart';
import 'package:wallet_repository/wallet_repository.dart';

/// Thin Zap button slot for [VideoOverlayActionColumn].
///
/// Hidden on non-wallet builds, own videos, and archived Classic Vines.
class ZapVideoAction extends ConsumerWidget {
  /// Creates a [ZapVideoAction].
  const ZapVideoAction({
    required this.video,
    this.onInteracted,
    super.key,
  });

  /// Target video being viewed.
  final VideoEvent video;

  /// Optional interaction callback forwarded to the video feed.
  final VoidCallback? onInteracted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!kZapWalletCompiled) return const SizedBox.shrink();
    if (!ref.watch(walletEnabledProvider)) return const SizedBox.shrink();

    final l10n = context.l10n;
    return VideoActionButton(
      icon: DivineIconName.lightning,
      semanticIdentifier: 'zap_button',
      semanticLabel: l10n.zapActionLabel,
      labelWhenZero: l10n.zapActionLabel,
      onPressed: () async {
        final repository = ref.read(walletRepositoryProvider);
        if (!repository.isEnabled) return;

        final profile = (await AsyncValue.guard(
          () => ref.read(fetchUserProfileProvider(video.pubkey).future),
        )).value;
        if (!context.mounted ||
            !identical(repository, ref.read(walletRepositoryProvider)) ||
            !ref.read(canTargetUserProvider(video.pubkey))) {
          return;
        }
        onInteracted?.call();
        final target = ZapTarget(
          recipientPubkey: video.pubkey,
          videoEventId: video.id,
          videoAddressableCoord: video.addressableId,
          videoKind: video.referenceKind,
          recipientLud16: profile?.lud16,
          recipientLud06: profile?.lud06,
        );
        await showZapBottomSheet(
          context: context,
          walletRepository: repository,
          target: target,
          recipientDisplayName: profile?.bestDisplayName,
        );
      },
    );
  }
}
