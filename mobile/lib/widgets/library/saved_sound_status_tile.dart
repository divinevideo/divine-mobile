// ABOUTME: Row on a sound's own page saying it is saved to the library, with
// ABOUTME: the private label and hashtags, opening the sheet that edits them.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/saved_sounds/saved_sounds_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/saved_sound.dart';
import 'package:openvine/widgets/library/saved_sound_details_editor.dart';

/// Says that [sound] is in the library, and opens its details to edit.
///
/// When the last edit could not be written it says so instead, and a tap
/// writes the edit again.
class SavedSoundStatusTile extends StatelessWidget {
  const SavedSoundStatusTile({required this.sound, super.key});

  final SavedSound sound;

  void _retrySave(BuildContext context) {
    context.read<SavedSoundsBloc>().add(
      SavedSoundDetailsChanged(
        soundId: sound.id,
        label: sound.personalLabel,
        hashtags: sound.personalHashtags,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final l10n = context.l10n;
    final hasSaveError = context.select<SavedSoundsBloc, bool>(
      (bloc) => bloc.state.unsavedSoundIds.contains(sound.id),
    );
    final details = [
      ?sound.personalLabel,
      for (final hashtag in sound.personalHashtags) '#$hashtag',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Material(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          child: ListTile(
            key: const Key('saved_sound_status_tile'),
            minTileHeight: 48,
            onTap: hasSaveError
                ? () => _retrySave(context)
                : () => SavedSoundDetailsEditor.show(context, sound: sound),
            leading: DivineIcon(
              icon: hasSaveError ? .warningCircle : .checkCircle,
              color: hasSaveError
                  ? colors.onErrorContainer
                  : colors.accentPositive,
            ),
            title: Text(
              l10n.soundsSavedToLibrary,
              style: VineTheme.titleMediumFont(color: colors.onSurface),
            ),
            subtitle: Text(
              hasSaveError
                  ? l10n.savedSoundDetailsRetry
                  : details.isEmpty
                  ? l10n.savedSoundEditAction
                  : details,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: VineTheme.bodyMediumFont(
                color: hasSaveError
                    ? colors.onErrorContainer
                    : colors.onSurfaceVariant,
              ),
            ),
            trailing: hasSaveError
                ? null
                : Semantics(
                    // The subtitle already names the action when there are no
                    // details to show.
                    label: details.isEmpty ? null : l10n.savedSoundEditAction,
                    child: DivineIcon(
                      icon: .pencilSimple,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
