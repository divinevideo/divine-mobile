// ABOUTME: Riverpod wiring for importing videos into the clip library.
// ABOUTME: Keeps the import service testable while using app cache and storage services.

import 'package:models/models.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/services/openvine_media_cache.dart';
import 'package:openvine/services/published_clip_source_resolver.dart';
import 'package:openvine/services/video_clip_import_service.dart';
import 'package:openvine/services/video_thumbnail_service.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:videos_repository/videos_repository.dart';

part 'video_clip_import_provider.g.dart';

@riverpod
VideoClipImportService videoClipImportService(Ref ref) {
  final mediaCache = ref.watch(mediaCacheProvider);
  final videosRepository = ref.watch(videosRepositoryProvider);

  return VideoClipImportService(
    clipLibraryService: ref.watch(clipLibraryServiceProvider),
    getDocumentsPath: getDocumentsPath,
    downloadVideo: ({required String url, required String cacheKey}) async {
      final cached = mediaCache.getCachedFileSync(cacheKey);
      if (cached != null && cached.existsSync()) return cached;
      return mediaCache.cacheFile(url, key: cacheKey);
    },
    extractThumbnail: ({required videoPath, required targetTimestamp}) async {
      final result = await VideoThumbnailService.extractThumbnail(
        videoPath: videoPath,
        targetTimestamp: targetTimestamp,
      );
      if (result == null) return null;
      return VideoClipThumbnail(
        path: result.path,
        timestamp: result.timestamp,
      );
    },
    extractLastFrame: VideoThumbnailService.extractLastFrame,
    publishedSourceResolver: PublishedClipSourceResolver(
      mediaServer: Uri.parse(ref.watch(currentEnvironmentProvider).blossomUrl),
      videoAtAddress: publishedVideoLookup(videosRepository),
      videosByFileHash: videosRepository.getVideosByFileHash,
      archiveVerdicts: archiveVerdictsLookup(videosRepository),
    ),
    remixConsentRepository: ref.watch(remixConsentRepositoryProvider),
  );
}

/// Answers [PublishedVideoAtAddress] with the newest revision the API or the
/// relays return, whatever the viewer's feed and content filters hide.
PublishedVideoAtAddress publishedVideoLookup(VideosRepository repository) =>
    (addressableId) async => switch (await repository.fetchLatestVideoRevision(
      addressableId,
    )) {
      LatestVideoRevisionFound(:final event) => VideoEvent.fromNostrEvent(
        event,
      ),
      LatestVideoRevisionAbsent() => null,
      LatestVideoRevisionUnknown() => throw PublishedClipSourceLookupException(
        'no answer whether there is a video at $addressableId',
      ),
    };

/// Answers [ArchiveVerdicts] from the events' REST rows, which the server
/// classifies against each exact event, fetched in bulk.
///
/// An event with no row, or every event when the API is not configured, gets
/// no verdict, so its file is not credited. A failed request throws, so the
/// import reports a lookup it could not make rather than "not a Vine".
ArchiveVerdicts archiveVerdictsLookup(VideosRepository repository) =>
    (eventIds) async {
      final rows = await repository.getVideoStatsByIds(eventIds);
      if (rows == null) return const {};
      return {
        for (final MapEntry(key: id, value: row) in rows.entries)
          id: row.isVerifiedArchive
              ? ArchiveVerdict.verified
              : row.isArchiveVerificationUnknown
              ? ArchiveVerdict.unchecked
              : ArchiveVerdict.notVerified,
      };
    };
