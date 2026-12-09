// ABOUTME: Fetches a voice message as audio the store can keep: decrypted,
// ABOUTME: checked, and named for the container its bytes are really in.

import 'package:openvine/services/dm_video_decryptor.dart';
import 'package:openvine/services/dm_video_store.dart';

/// A [DmAudioFetcher] that downloads and decrypts through [decryptor].
///
/// The audio is named for the container the decryptor found in its bytes: a
/// sender's file type is only a label, and a player reads the name.
///
/// Throws what `DmVideoDecryptor.decryptAudio` throws.
DmAudioFetcher dmAudioFetcherFor(DmVideoDecryptor decryptor) =>
    (message) async {
      final audio = await decryptor.decryptAudio(message);
      return (bytes: audio.bytes, fileExtension: audio.container.fileExtension);
    };
