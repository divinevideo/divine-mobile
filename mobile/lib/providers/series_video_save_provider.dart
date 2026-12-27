// ABOUTME: Provides the service that saves a series to the gallery as one
// ABOUTME: video.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/permissions_providers.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/openvine_media_cache.dart';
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
