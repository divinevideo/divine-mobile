// ABOUTME: The controls of the crew sticker sheet: the people on it, each to
// ABOUTME: take off, and the row that adds one more through the people search.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show VideoStickerRegion;
import 'package:openvine/blocs/video_editor/social_sticker/social_sticker_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/video_editor/info_sticker/sticker_sheet_controls.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_inputs.dart';

/// The people a crew names, each with a button that takes them off it, and
/// the row that adds one more until it names as many as a crew can.
class SocialStickerCrewFields extends ConsumerWidget {
  const SocialStickerCrewFields({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (people, personBlocked, isFull) = context.select(
      (SocialStickerCubit cubit) => (
        cubit.state.data.people,
        cubit.state.personBlocked,
        cubit.state.isCrewFull,
      ),
    );
    final l10n = context.l10n;
    Future<void> add() async {
      final cubit = context.read<SocialStickerCubit>();
      final profile = await pickMentionedPerson(
        context,
        viewerPubkey: ref.read(authServiceProvider).currentPublicKeyHex,
        title: l10n.videoEditorSocialStickerCrew,
        picked: {for (final person in people) person.pubkey},
      );
      if (profile != null) cubit.crewPersonAdded(profile);
    }

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        for (final person in people) _CrewPersonRow(person: person),
        Material(
          type: .transparency,
          child: DivineListTile(
            icon: DivineIconName.userPlus,
            title: l10n.videoEditorSocialStickerCrewAdd,
            subtitle: people.length < VideoStickerRegion.minCrewSize
                ? l10n.videoEditorSocialStickerCrewMinimum
                : null,
            trailingIcon: null,
            onTap: isFull ? null : add,
          ),
        ),
        if (personBlocked)
          StickerSheetNote(
            text: l10n.videoMetadataCreatorCannotBeReferencedSnackbar,
            warning: true,
          )
        else if (isFull)
          StickerSheetNote(text: l10n.videoEditorSocialStickerCrewFull)
        else
          StickerSheetNote(text: l10n.videoEditorSocialStickerCrewNote),
      ],
    );
  }
}

/// One person on the crew: their avatar and name, and the button that takes
/// them off it.
class _CrewPersonRow extends StatelessWidget {
  const _CrewPersonRow({required this.person});

  final SocialStickerPerson person;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.videoEditorSocialStickerCrewRemove(person.name);
    return Padding(
      padding: const .only(left: 16, right: 4),
      child: Row(
        spacing: 12,
        children: [
          UserAvatar(
            imageUrl: person.pictureUrl,
            name: person.name,
            placeholderSeed: person.pubkey,
            size: 40,
          ),
          Expanded(
            child: Text(
              person.name,
              style: VineTheme.titleMediumFont(
                color: context.vineColors.primaryText,
              ),
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ),
          DivineIconButton(
            icon: DivineIconName.x,
            type: DivineIconButtonType.ghostSecondary,
            size: DivineIconButtonSize.small,
            showShadow: false,
            tooltip: label,
            semanticLabel: label,
            onPressed: () => context
                .read<SocialStickerCubit>()
                .crewPersonRemoved(person.pubkey),
          ),
        ],
      ),
    );
  }
}
