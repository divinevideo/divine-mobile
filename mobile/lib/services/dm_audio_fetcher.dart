// ABOUTME: Fetches a voice message as audio the store can keep: decrypted,
// ABOUTME: checked, and in a file this device plays and no sender wrote.

import 'package:flutter/foundation.dart';
import 'package:openvine/services/dm_audio_container.dart';
import 'package:openvine/services/dm_opus_repack.dart';
import 'package:openvine/services/dm_video_decryptor.dart';
import 'package:openvine/services/dm_video_store.dart';

/// File extension of the Core Audio file Opus is repacked into.
const String _coreAudioExtension = 'caf';

/// A [DmAudioFetcher] that downloads and decrypts through [decryptor].
///
/// The audio is named for the container the decryptor found in its bytes: a
/// sender's file type is only a label, and a player reads the name.
///
/// Opus is never handed on in the file it arrived in. Its packets are
/// copied into a file written here: a Core Audio file on iOS and macOS,
/// with [dmOpusToCaf], and an Ogg file everywhere else, with [dmOpusToOgg].
/// Two things come of that. Apple's players read Opus from an Ogg file only
/// on recent versions and from a WebM file on none, and from a Core Audio
/// file on every version the app supports. And a player reads a WebM file
/// more freely than this app checks it, finding tracks where the check does
/// not look, so a file it is given holds the one Opus stream and nothing
/// else a sender put beside it.
///
/// AAC in an MP4 file is handed on as a copy without the metadata its
/// sender wrote beside the audio ([dmMp4WithoutMetadata]). WAV is handed on
/// as it arrived.
///
/// Throws what `DmVideoDecryptor.decryptAudio` throws, and a
/// [DmVideoUnavailableException] that will not pass, and says why, when the
/// audio cannot be made into the file that is played.
DmAudioFetcher dmAudioFetcherFor(
  DmVideoDecryptor decryptor,
) => (message) async {
  final audio = await decryptor.decryptAudio(message);
  final container = audio.container;
  if (container == DmAudioContainer.wav) {
    return (bytes: audio.bytes, fileExtension: container.fileExtension);
  }
  final toCoreAudio = _readsOpusFromCoreAudio;
  try {
    // Off the UI isolate: it reads and copies the whole file.
    final played = await compute(_madeForPlayer, (
      audio: audio,
      toCoreAudio: toCoreAudio,
    ));
    return (
      bytes: played,
      fileExtension: switch (container) {
        DmAudioContainer.mp4Aac => container.fileExtension,
        _ when toCoreAudio => _coreAudioExtension,
        _ => DmAudioContainer.oggOpus.fileExtension,
      },
    );
  } on DmOpusRepackException catch (error) {
    throw DmVideoUnavailableException(
      'the Opus audio could not be repacked for this device: ${error.reason}',
    );
  } on FormatException catch (error) {
    throw DmVideoUnavailableException(
      'the audio could not be made ready to play: ${error.message}',
    );
  }
};

Uint8List _madeForPlayer(({DmDecryptedAudio audio, bool toCoreAudio}) job) {
  final (:bytes, :container) = job.audio;
  if (container == DmAudioContainer.mp4Aac) return dmMp4WithoutMetadata(bytes);
  return job.toCoreAudio
      ? dmOpusToCaf(bytes, container)
      : dmOpusToOgg(bytes, container);
}

/// Whether this device's player is Apple's. Never on the web, where the
/// target platform is the browser's and no audio is kept.
bool get _readsOpusFromCoreAudio =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS);
