import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/utils/secure_account_prompt_dismissal.dart';

/// Reminds device-only creators how to secure their account. Starting email
/// verification here would replace the editor route with an unsaved draft.
class VideoMetadataRecoveryNotice extends ConsumerWidget {
  const VideoMetadataRecoveryNotice({required this.padding, super.key});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(currentAuthStateProvider) != AuthState.authenticated) {
      return const SizedBox.shrink();
    }
    ref.watch(currentAccountActivationReceiptProvider);
    final auth = ref.watch(authServiceProvider);
    final owner = auth.currentPublicKeyHex;
    if (owner == null ||
        !auth.isAnonymous ||
        ref.watch(registeredKeyConflictProvider) != null) {
      return const SizedBox.shrink();
    }

    final dismissal = SecureAccountPromptDismissalStore(
      prefs: ref.watch(sharedPreferencesProvider),
      userIdHex: owner,
    );
    if (dismissal.isDismissed()) return const SizedBox.shrink();

    return Padding(
      padding: padding,
      child: DivineInfoCard(
        compact: true,
        icon: .shieldCheck,
        title: context.l10n.settingsSecureAccount,
        message: context.l10n.authRecoveryReminder,
      ),
    );
  }
}
