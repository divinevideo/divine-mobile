import 'package:models/models.dart' show AudioEvent;

/// Tells the songs on the editor's timeline from its other sounds.
extension SongTracksExtensions on Iterable<AudioEvent> {
  /// The song added last, or `null` when the video has none.
  ///
  /// A voice-over and the sound of the video's own clips are no songs.
  AudioEvent? get lastSong => where(
    (track) =>
        !track.isVoiceOver && !track.isLocalExtracted && !track.isAnchored,
  ).lastOrNull;

  /// These tracks without [song], including the pieces it was split into.
  Iterable<AudioEvent> withoutSong(AudioEvent song) =>
      where((track) => !track.playsSameSoundAs(song));
}

/// Compares sounds whatever id the timeline gave them.
extension SameSoundExtension on AudioEvent {
  /// Whether this plays the same recording as [other].
  ///
  /// The timeline gives every track an id of its own, and a voice effect a
  /// new file, so this compares the address of the unprocessed sound.
  bool playsSameSoundAs(AudioEvent other) {
    if (id == other.id) return true;
    final source = originalUrl ?? url;
    return source != null && source == (other.originalUrl ?? other.url);
  }
}
