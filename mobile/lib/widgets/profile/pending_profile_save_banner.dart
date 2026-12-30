// ABOUTME: Own-profile banner for a profile save that never went out (#8389),
// ABOUTME: with a Retry that sends the kept edit again.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/manage_relays_button.dart';
import 'package:openvine/widgets/profile/pending_profile_save_banner_cubit.dart';
import 'package:openvine/widgets/profile/profile_relays_unanswered_notice.dart';
import 'package:unified_logger/unified_logger.dart';

/// Shows the signed-in user that a profile edit could not be published after
/// every automatic retry, and lets them send it again. Renders nothing while
/// no save has failed.
class PendingProfileSaveBanner extends ConsumerWidget {
  const PendingProfileSaveBanner({required this.pubkey, super.key});

  /// The signed-in account whose pending profile save is shown.
  final String pubkey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(profileRepositoryProvider);
    if (repository == null) return const SizedBox.shrink();
    return BlocProvider(
      key: ValueKey((repository, pubkey)),
      create: (_) => PendingProfileSaveBannerCubit(
        profileRepository: repository,
        pubkey: pubkey,
      ),
      child: const _PendingProfileSaveBannerView(),
    );
  }
}

class _PendingProfileSaveBannerView extends StatelessWidget {
  const _PendingProfileSaveBannerView();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PendingProfileSaveBannerCubit>().state;
    if (state.status == PendingProfileSaveBannerStatus.hidden) {
      return const SizedBox.shrink();
    }
    final retrying = state.status == PendingProfileSaveBannerStatus.retrying;
    final unansweredRelays = state.unansweredRelays;
    final colors = context.vineColors;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(_BannerTokens.borderRadius),
          border: Border.all(
            color: colors.outlineMuted,
            width: _BannerTokens.borderWidth,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(_BannerTokens.padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _BannerTokens.contentSpacing,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: _BannerTokens.contentSpacing,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      top: _BannerTokens.iconTopPadding,
                    ),
                    child: ExcludeSemantics(
                      child: DivineIcon(
                        icon: DivineIconName.warningCircle,
                        color: colors.accentWarning,
                        size: 20,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Semantics(
                      container: true,
                      liveRegion: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: _BannerTokens.textSpacing,
                        children: [
                          Text(
                            l10n.profileSaveFailedTitle,
                            style: VineTheme.titleMediumFont(
                              color: colors.onSurface,
                            ),
                          ),
                          Text(
                            unansweredRelays == null
                                ? l10n.profileSaveFailedDetail
                                : profileRelaysUnansweredText(
                                    l10n,
                                    unansweredRelays,
                                  ),
                            style: VineTheme.bodySmallFont(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: _BannerTokens.buttonSpacing,
                  runSpacing: _BannerTokens.buttonSpacing,
                  children: [
                    if (unansweredRelays != null &&
                        !unansweredRelays.includesDefaultRelay)
                      const ManageRelaysButton(),
                    DivineButton(
                      label: retrying
                          ? l10n.profileSaveRetryingAction
                          : l10n.profileSaveRetryAction,
                      size: DivineButtonSize.small,
                      maxLines: 3,
                      onPressed: retrying
                          ? null
                          : () => runDetached(
                              context
                                  .read<PendingProfileSaveBannerCubit>()
                                  .retry(),
                              'retry failed profile save',
                              logName: 'PendingProfileSaveBanner',
                              category: LogCategory.ui,
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

abstract final class _BannerTokens {
  static const double borderRadius = 18;
  static const double borderWidth = 1.5;
  static const double padding = 14;
  static const double iconTopPadding = 2;
  static const double contentSpacing = 12;
  static const double textSpacing = 4;
  static const double buttonSpacing = 8;
}
