// ABOUTME: The voice-message audio a DmVideoStore keeps beside its videos,
// ABOUTME: named for the container it plays under and deleted as they are.

part of 'dm_video_store.dart';

/// A voice message's decrypted audio, and the file extension of the container
/// its bytes were checked to be in.
typedef DmPlayableAudio = ({Uint8List bytes, String fileExtension});

/// Downloads, verifies and decrypts a voice message, returning its audio.
typedef DmAudioFetcher = Future<DmPlayableAudio> Function(DmMessage message);

/// The voice-message audio a [DmVideoStore] keeps in the account's folder.
///
/// Kept there as a video is, so everything that deletes a video deletes audio
/// too: [DmVideoStore.prune] by age, by the cap and once its message is gone,
/// and [DmVideoStore.deleteOwner] and [DmVideoStore.sweepOwners] with the
/// account's folder.
extension DmVideoStoreAudio on DmVideoStore {
  /// Extension of the name a fetch is leased under, which is never written.
  static const String _turnExtension = 'audio';

  /// [message]'s decrypted audio, fetched the first time and kept after that
  /// under the extension its fetch names: a player reads the container from
  /// the file's name.
  ///
  /// The caller holds the audio until it lets go with [releaseAudio]:
  /// meanwhile it is not deleted for its age or the cap, though it still goes
  /// when its message does. A copy kept past [DmVideoStore.maxAge] that
  /// nothing uses is fetched again rather than handed out.
  ///
  /// Throws whatever the fetcher throws, a [DmVideoGoneException] when the
  /// message was retracted or removed with its conversation, or a
  /// [DmVideoUnavailableException] when the store was given no fetcher or the
  /// audio cannot be stored, naming the cause but not the file. Nothing is
  /// kept on a failure.
  Future<File> audioFor(DmMessage message) async {
    final fetch = _fetchAudio;
    if (fetch == null) {
      throw const DmVideoUnavailableException('no audio fetcher was given');
    }
    final dir = await _ownerDirectory();
    final leased = <File>[];
    try {
      final audio = await _obtainAudio(message, fetch, dir, leased);
      _holds.update(audio.path, (count) => count + 1, ifAbsent: () => 1);
      return audio;
    } on Object {
      _releaseAll(leased);
      // A record written for audio that never landed describes nothing.
      try {
        _deleteOrphanedSatellites(dir, {
          for (final path in _leases.keys)
            DmVideoStore._messageIdOf(File(path)),
        });
      } on FileSystemException {
        // No folder to list: the next prune deletes what is left.
      }
      rethrow;
    } finally {
      _releaseAll(leased);
    }
  }

  /// Lets go of [audio], which a call to [audioFor] handed out; each call
  /// that completed is let go of once.
  void releaseAudio(File audio) => releaseVideo(audio);

  /// [message]'s audio in [dir], kept or fetched now, with every file it
  /// leases on the way added to [leased] for the caller to release.
  Future<File> _obtainAudio(
    DmMessage message,
    DmAudioFetcher fetch,
    Directory dir,
    List<File> leased,
  ) async {
    void lease(File file) {
      _lease(file);
      leased.add(file);
    }

    final id = dmVideoSafeName(message.id);
    // The audio's own name follows its fetch, so the fetch is leased under
    // one that is never written: a prune meanwhile sees the message as one
    // being fetched, and tells this store if it is gone.
    final turn = File('${dir.path}/$id.$_turnExtension');
    lease(turn);
    await _refuseIfGone(message, turn);
    var audio = _keptAudioOf(dir, id);
    if (audio != null && _isPastMaxAge(audio) && !_isInUse(audio)) {
      // Fetched again, so a takedown on the media server reaches it.
      _deleteKeptFor(audio);
      audio = null;
    }
    if (audio != null) {
      lease(audio);
      await _records.writeQuietly(message, dir);
    } else {
      final fetched = await fetch(message);
      await _refuseIfGone(message, turn);
      audio = File(
        '${dir.path}/$id.${dmVideoSafeName(fetched.fileExtension)}',
      );
      lease(audio);
      // Written first, so audio is never kept without it.
      await _records.write(message, dir);
      await _writeAtomically(audio, fetched.bytes);
      runDetached(
        prune(),
        'prune kept video DMs',
        logName: DmVideoStore._logName,
        category: LogCategory.video,
      );
    }
    // Gone while it was stored, as a card's video taken over can be.
    await _refuseIfGone(message, turn);
    return audio;
  }

  void _releaseAll(List<File> leased) {
    leased.forEach(_release);
    leased.clear();
  }

  /// The audio kept in [dir] for the message [id] names, if any: the one of
  /// its files that neither describes another nor is still being written.
  File? _keptAudioOf(Directory dir, String id) {
    final List<File> files;
    try {
      files = dir.listSync().whereType<File>().toList();
    } on FileSystemException {
      // Nothing was kept yet, or the folder cannot be read: fetched instead.
      return null;
    }
    for (final file in files) {
      if (DmVideoStore._messageIdOf(file) == id &&
          DmVideoStore._messageIdsWithVideo([file]).isNotEmpty) {
        return file;
      }
    }
    return null;
  }
}
