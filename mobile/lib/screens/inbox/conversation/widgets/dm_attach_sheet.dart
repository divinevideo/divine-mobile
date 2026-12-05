// ABOUTME: Sheet the DM composer's attach button opens: one tile per thing
// ABOUTME: that can be sent, above a note that the recipient may reuse it.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';

/// What the composer's attach sheet can send.
enum DmAttachSource {
  /// A video recorded now with the camera.
  camera,

  /// A video from the phone's gallery.
  gallery,

  /// Clips from the person's Library.
  clipLibrary,

  /// One of the person's drafts, as an editable project.
  draft,
}

/// The attach sheet: a row of tiles, one for each of [sources].
class DmAttachSheet extends StatelessWidget {
  /// Creates the sheet's content.
  @visibleForTesting
  const DmAttachSheet({required this.sources, super.key});

  /// The tiles to offer, in order.
  final List<DmAttachSource> sources;

  /// Shows the sheet and resolves to the picked source, or null when it is
  /// dismissed.
  static Future<DmAttachSource?> show(
    BuildContext context, {
    required List<DmAttachSource> sources,
  }) => VineBottomSheet.show<DmAttachSource>(
    context: context,
    expanded: false,
    scrollable: false,
    isScrollControlled: true,
    showHeaderDivider: false,
    body: DmAttachSheet(sources: sources),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 20,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final source in sources)
                Expanded(child: _AttachTile(source: source)),
            ],
          ),
          // Any received video can be added to the recipient's clips and end
          // up in a post that credits the sender, so say so before they pick.
          Text(
            context.l10n.dmAttachReuseNotice,
            textAlign: TextAlign.center,
            style: VineTheme.bodySmallFont(
              color: context.vineColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

/// One source: a round tinted icon over a short name. Screen readers hear
/// the longer description, since the short name alone can be unclear.
class _AttachTile extends StatelessWidget {
  const _AttachTile({required this.source});

  final DmAttachSource source;

  /// Diameter of the round icon.
  static const double _iconCircle = 56;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final (icon, name, description, chip) = switch (source) {
      DmAttachSource.camera => (
        DivineIconName.videoCameraOutline,
        l10n.videoEditorCameraLabel,
        l10n.dmAttachRecordVideo,
        colors.accentChipGreen,
      ),
      DmAttachSource.gallery => (
        DivineIconName.images,
        l10n.dmAttachGallery,
        l10n.dmAttachVideoFromGallery,
        colors.accentChipBlue,
      ),
      DmAttachSource.clipLibrary => (
        DivineIconName.filmSlate,
        l10n.libraryTabClips,
        l10n.dmAttachClipFromLibrary,
        colors.accentChipViolet,
      ),
      DmAttachSource.draft => (
        DivineIconName.videoDraft,
        l10n.libraryTabDrafts,
        l10n.dmAttachDraftFromLibrary,
        colors.accentChipOrange,
      ),
    };
    return Semantics(
      button: true,
      label: description,
      identifier: 'dm_attach_${source.name}',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).pop(source),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: chip.container,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: _iconCircle,
                    child: Center(
                      child: DivineIcon(
                        icon: icon,
                        color: chip.onContainer,
                        size: 28,
                      ),
                    ),
                  ),
                ),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: VineTheme.labelMediumFont(color: colors.primaryText),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
