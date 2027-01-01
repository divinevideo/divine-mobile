// ABOUTME: Provides the services that make one video of a series: the one that
// ABOUTME: saves it to the gallery and the one that opens it in the editor.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/permissions_providers.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/openvine_media_cache.dart';
import 'package:openvine/services/series_video_edit_service.dart';
import 'package:openvine/services/series_video_save_service.dart';
import 'package:openvine/services/video_file_fetcher.dart';

/// Joins the episodes of a series into one video and saves it.
final seriesVideoSaveServiceProvider = Provider<SeriesVideoSaveService>(
  (ref) => SeriesVideoSaveService(
    videoFiles: VideoFileFetcher(mediaCache: ref.watch(mediaCacheProvider)),
    gallerySaveService: ref.watch(gallerySaveServiceProvider),
    c2paSigningService: C2paSigningService(),
  ),
);

/// Makes the drafts a series is edited in as one video, in the library of the
/// signed-in account.
final seriesVideoEditServiceProvider = Provider<SeriesVideoEditService>(
  (ref) => SeriesVideoEditService(
    videoFiles: VideoFileFetcher(mediaCache: ref.watch(mediaCacheProvider)),
    drafts: ref.watch(draftStorageServiceProvider),
    c2paSigningService: C2paSigningService(),
  ),
);
