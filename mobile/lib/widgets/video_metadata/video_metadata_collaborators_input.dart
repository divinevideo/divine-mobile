// ABOUTME: Input widget for adding/managing video collaborators
// ABOUTME: Shows the confirmed collaborators' names on a selection tile and
// ABOUTME: opens UserPickerSheet for inviting via mutual-follow search

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/user_picker_sheet.dart';
import 'package:openvine/widgets/vanished_account_identity.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_selection_tile.dart';

/// Preserves confirmed collaborators whose profiles were still loading when the
/// picker opened, so they are not silently dropped on Done.
///
/// Removes [viewerPubkey] from the result, compared case-insensitively, so a
/// self-collaborator confirmed before the picker excluded the viewer cannot
/// survive a reconciliation — including one whose profile was still loading
/// and so never reached the picker's own filter.
@visibleForTesting
Set<String> computeEffectiveCollaboratorResultPubkeys({
  required Set<String> confirmedPubkeys,
  required Set<String> preselectedPubkeys,
  required Set<String> pickerResultPubkeys,
  required String? viewerPubkey,
}) {
  final unresolvedConfirmedPubkeys = confirmedPubkeys.difference(
    preselectedPubkeys,
  );
  final effectivePubkeys = {
    ...pickerResultPubkeys,
    ...unresolvedConfirmedPubkeys,
  };
  if (viewerPubkey == null) return effectivePubkeys;
  return effectivePubkeys
      .where((pubkey) => !pubkeysEqual(pubkey, viewerPubkey))
      .toSet();
}

/// What to show a confirmed collaborator as, or null while that is loading.
///
/// [read] is `ref.watch` in a build and `ref.read` in a callback.
UserProfile? _collaboratorProfile(
  T Function<T>(ProviderListenable<T> provider) read,
  String pubkey,
) {
  final profile = read(userProfileReactiveProvider(pubkey)).value;
  if (profile != null) return profile;
  // The stream also reports null while the profile is still being fetched, so
  // only a finished lookup means the account has none.
  final isLoading =
      !read(profileVanishedProvider(pubkey)) &&
      read(profileIdentityResolvingProvider(pubkey));
  return isLoading ? null : UserProfile.withoutMetadata(pubkey);
}

/// Input widget for adding and managing collaborators on a video.
///
/// Displays the confirmed collaborators' names on a selection tile that opens
/// the picker. Limited to [VideoEditorConstants.maxCollaborators].
class VideoMetadataCollaboratorsInput extends ConsumerWidget {
  /// Creates a video metadata collaborators input widget.
  const VideoMetadataCollaboratorsInput({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collaborators = ref.watch(
      videoEditorProvider.select((s) => s.collaboratorPubkeys),
    );

    final collaboratorNames = [
      for (final pubkey in collaborators)
        if (_collaboratorProfile(ref.watch, pubkey) case final profile?)
          vanishedAccountName(
            context,
            isVanished: ref.watch(profileVanishedProvider(pubkey)),
            fallbackName: profile.bestDisplayName,
          ),
    ].join(', ');

    return VideoMetadataSelectionTile(
      icon: .userPlus,
      onTap: () => _addCollaborator(context, ref),
      semanticsLabel: context.l10n.videoMetadataAddCollaboratorSemanticLabel,
      labelText: context.l10n.videoMetadataCollaboratorsLabel,
      value: collaboratorNames,
    );
  }

  Future<void> _addCollaborator(BuildContext context, WidgetRef ref) async {
    final editorState = ref.read(videoEditorProvider);
    final viewerPubkey = ref.read(authServiceProvider).currentPublicKeyHex;

    // Confirmed collaborators shown as pre-selected chips in the picker.
    final confirmedProfiles = editorState.collaboratorPubkeys
        .map((pubkey) => _collaboratorProfile(ref.read, pubkey))
        .nonNulls
        .toList();

    final result = await showUserPickerSheet(
      context,
      filterMode: UserPickerFilterMode.mutualFollowsOnly,
      title: context.l10n.videoMetadataCollaboratorsLabel,
      searchText: context.l10n.videoMetadataMutualFollowersSearchText,
      maxCount: VideoEditorConstants.maxCollaborators,
      initialSelectedProfiles: confirmedProfiles,
      excludeViewerPubkey: viewerPubkey,
    );

    if (result == null || !context.mounted) return;

    final notifier = ref.read(videoEditorProvider.notifier);
    final confirmedPubkeys = editorState.collaboratorPubkeys;
    final preselectedPubkeys = {for (final p in confirmedProfiles) p.pubkey};
    final resultPubkeys = {for (final p in result) p.pubkey};
    final effectiveResultPubkeys = computeEffectiveCollaboratorResultPubkeys(
      confirmedPubkeys: confirmedPubkeys,
      preselectedPubkeys: preselectedPubkeys,
      pickerResultPubkeys: resultPubkeys,
      viewerPubkey: viewerPubkey,
    );

    // Remove confirmed collaborators that were deselected in the picker.
    for (final pubkey in confirmedPubkeys) {
      if (!effectiveResultPubkeys.contains(pubkey)) {
        notifier.removeCollaborator(pubkey);
      }
    }

    // Confirm newly selected pubkeys. The picker's mutualFollowsOnly mode
    // narrows the rows to mutuals as each follower source answers, and only
    // falls back to plain follows when every follower source failed.
    for (final pubkey in effectiveResultPubkeys) {
      if (confirmedPubkeys.contains(pubkey)) continue;
      notifier.addCollaborator(pubkey);
    }
  }
}
