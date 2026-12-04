// ABOUTME: The sound's Fit clips action: fits the clips to the sound, or
// ABOUTME: unlocks them when they are locked to it.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/clip_sound_fit.dart';

/// Fits the clips to [sound], or unlocks them when they are locked to it.
///
/// The outcome of a fit reaches the user through
/// [ClipEditorState.lastSoundFitResult]; an unlock is confirmed here, since
/// the bloc reports nothing for it.
void toggleClipsSoundFit(BuildContext context, AudioEvent sound) {
  final bloc = context.read<ClipEditorBloc>();
  switch (bloc.state.soundFitOfferFor(sound)) {
    case SoundFitOffer.locked:
      bloc.add(const ClipEditorSoundLockReleased());
      ScaffoldMessenger.of(context).showSnackBar(
        DivineSnackbarContainer.snackBar(
          context.l10n.videoEditorClipsUnlockedFromSound,
        ),
      );
    case SoundFitOffer.fit:
      final end = soundFitEndOf(sound);
      if (end == null) return;
      bloc.add(ClipEditorSoundFitRequested(soundId: sound.id, soundEnd: end));
    case SoundFitOffer.none:
      break;
  }
}
