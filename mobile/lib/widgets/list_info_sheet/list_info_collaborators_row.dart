// ABOUTME: The collaborators row of the list info sheet.
// ABOUTME: Names who can add to the list and opens the picker to change them.

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/curated_list_info/curated_list_info_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_picker_row.dart';
import 'package:openvine/widgets/user_picker_sheet.dart';
import 'package:openvine/widgets/vanished_account_identity.dart';

/// Names the list's collaborators and opens the picker that changes them.
///
/// Inert while the list is private: a private list's items are encrypted to
/// its owner alone, so nobody else could add to it. The picks are kept and
/// come back if the list is made public again before saving.
class ListInfoCollaboratorsRow extends ConsumerWidget {
  /// Creates the collaborators row.
  const ListInfoCollaboratorsRow({super.key});

  Future<void> _pickCollaborators(BuildContext context, WidgetRef ref) async {
    final cubit = context.read<CuratedListInfoCubit>();
    final l10n = context.l10n;
    final viewerPubkey = ref.read(authServiceProvider).currentPublicKeyHex;

    // Existing permissions remain removable while their profiles resolve.
    final offered = [
      for (final pubkey in cubit.state.collaboratorPubkeys)
        ref.read(userProfileReactiveProvider(pubkey)).value ??
            UserProfile(
              pubkey: pubkey,
              name: UserProfile.defaultDisplayNameFor(pubkey),
              rawData: const {},
              createdAt: DateTime.fromMillisecondsSinceEpoch(0),
              eventId: '',
            ),
    ];

    final picked = await showUserPickerSheet(
      context,
      filterMode: UserPickerFilterMode.mutualFollowsOnly,
      title: l10n.listAddCollaboratorTitle,
      searchText: l10n.videoMetadataMutualFollowersSearchText,
      searchHint: l10n.listCollaboratorSearchHint,
      initialSelectedProfiles: offered,
      showSelectedProfiles: true,
      excludeViewerPubkey: viewerPubkey,
      // Keeps the picker open for more than one pick. The selection is read
      // from its result, so closing it without confirming changes nothing.
      onUserToggled: (_) {},
    );
    if (picked == null || cubit.isClosed || !cubit.isSessionCurrent) return;

    cubit.collaboratorsPicked(
      offered: {for (final profile in offered) profile.pubkey},
      picked: {for (final profile in picked) profile.pubkey},
      viewerPubkey: viewerPubkey,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final pubkeys = context.select(
      (CuratedListInfoCubit cubit) => cubit.state.savedCollaboratorPubkeys,
    );
    final isEnabled = context.select(
      (CuratedListInfoCubit cubit) =>
          cubit.state.canHaveCollaborators && cubit.state.canEdit,
    );

    final names = [
      for (final pubkey in pubkeys)
        vanishedAccountName(
          context,
          isVanished: ref.watch(profileVanishedProvider(pubkey)),
          fallbackName:
              ref
                  .watch(userProfileReactiveProvider(pubkey))
                  .value
                  ?.bestDisplayName ??
              UserProfile.defaultDisplayNameFor(pubkey),
        ),
    ].join(l10n.listMemberNamesSeparator);
    final value = pubkeys.isEmpty ? l10n.listCollaboratorsNone : names;

    return ListInfoPickerRow(
      label: l10n.metadataCollaboratorsLabel,
      value: value,
      isEnabled: isEnabled,
      onTap: () => runDetached(
        _pickCollaborators(context, ref),
        'pick list collaborators',
        logName: 'ListInfoCollaboratorsRow',
        category: LogCategory.ui,
      ),
    );
  }
}
