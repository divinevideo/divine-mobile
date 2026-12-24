// ABOUTME: Riverpod provider for the cache remote sounds are downloaded to.
// ABOUTME: One instance, so readers of one sound share a running download.

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sound_service/sound_service.dart';

/// Where remote sounds are downloaded to, or `null` on the web, which has no
/// file system for it.
///
/// The music loop timing screen plays a song, draws it and reads its beat at
/// the same time; sharing the cache downloads the song once instead of once
/// for each.
final remoteAudioCacheProvider = Provider<RemoteAudioCache?>(
  (_) => kIsWeb ? null : RemoteAudioCache(),
);
