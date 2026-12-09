// ABOUTME: Fetches a voice message as audio the store can keep: decrypted,
// ABOUTME: checked, and named for a container this device plays.

import 'package:flutter/foundation.dart';
import 'package:openvine/services/dm_audio_container.dart';
import 'package:openvine/services/dm_opus_caf.dart';
import 'package:openvine/services/dm_video_decryptor.dart';
import 'package:openvine/services/dm_video_store.dart';

/// File extension of the Core Audio file Opus is repacked into.
const String _coreAudioExtension = 'caf';

/// A [DmAudioFetcher] that downloads and decrypts through [decryptor].
///
/// The audio is named for the container the decryptor found in its bytes: a
/// sender's file type is only a label, and a player reads the name.
///
/// On iOS and macOS, Opus is repacked into a Core Audio file first, with
/// [dmOpusToCaf]: Apple's players read Opus from an Ogg file only on recent
/// versions and from a WebM file on none, and from a Core Audio file on
/// every version the app supports. Android plays both as they arrive.
///
/// Throws what `DmVideoDecryptor.decryptAudio` throws, and a
/// [DmVideoUnavailableException] that will not pass when Opus cannot be
/// repacked.
DmAudioFetcher dmAudioFetcherFor(DmVideoDecryptor decryptor) =>
    (message) async {
      final audio = await decryptor.decryptAudio(message);
      final isOpus =
          audio.container == DmAudioContainer.oggOpus ||
          audio.container == DmAudioContainer.webmOpus;
      if (!isOpus || !_readsOpusOnlyFromCoreAudio) {
        return (
          bytes: audio.bytes,
          fileExtension: audio.container.fileExtension,
        );
      }
      final repacked = dmOpusToCaf(audio.bytes, audio.container);
      if (repacked == null) {
        throw const DmVideoUnavailableException(
          'the Opus audio could not be repacked for this device',
        );
      }
      return (bytes: repacked, fileExtension: _coreAudioExtension);
    };

/// Whether this device's player is Apple's. Never on the web, where the
/// target platform is the browser's and no audio is kept.
bool get _readsOpusOnlyFromCoreAudio =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS);
