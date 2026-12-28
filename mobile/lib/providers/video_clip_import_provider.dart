// ABOUTME: Riverpod wiring for importing videos into the clip library.
// ABOUTME: Keeps the import service testable while using app cache and storage services.

import 'dart:io';

import 'package:media_cache/media_cache.dart';
import 'package:models/models.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/models/viewer_auth_result.dart';
import 'package:openvine/providers/clip_provenance_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/upload_media_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/repositories/published_clip_repository.dart';
import 'package:openvine/services/media_auth_interceptor.dart';
import 'package:openvine/services/openvine_media_cache.dart';
import 'package:openvine/services/published_clip_source_resolver.dart';
import 'package:openvine/services/video_clip_import_service.dart';
import 'package:openvine/services/video_thumbnail_service.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

part 'video_clip_import_provider.g.dart';

/// Share and info sheets only need the published-video import operations.
@riverpod
PublishedClipRepository publishedClipRepository(Ref ref) =>
    ref.watch(videoClipImportServiceProvider);

@riverpod
VideoClipImportService videoClipImportService(Ref ref) {
  final videosRepository = ref.watch(videosRepositoryProvider);
  // Callers read this provider once and keep the service, so a later lookup
  // cannot go through a ref that is disposed by then.
  final container = ref.container;

  return VideoClipImportService(
    clipLibraryService: ref.watch(clipLibraryServiceProvider),
    getDocumentsPath: getDocumentsPath,
    downloadVideo: cachedVideoDownloader(
      mediaCache: ref.watch(mediaCacheProvider),
      authInterceptor: () => container.read(mediaAuthInterceptorProvider),
    ),
    provenanceVerifier: ref.watch(clipProvenanceVerifierProvider),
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

/// How long an import waits for a video to download.
///
/// The connection itself has no limit once it is open, so a server that stops
/// answering would hold up the library for as long.
const videoDownloadTimeLimit = Duration(minutes: 2);

/// Answers [VideoClipDownloader] from [mediaCache], downloading what it does
/// not hold.
///
/// The media server hands out an age-restricted file only to a signed-in
/// viewer, so a failed download of a Divine file is tried once more with the
/// viewer's authorization, which is only ever sent over https. That never asks
/// the viewer anything: without a verified age and a setting that shows such
/// videos there is no second try.
///
/// Answers null after [videoDownloadTimeLimit]. The download itself goes on,
/// so trying again later finds the file if it still arrived.
VideoClipDownloader cachedVideoDownloader({
  required MediaCacheManager mediaCache,
  required MediaAuthInterceptor Function() authInterceptor,
}) {
  Future<File?> download(String url, String cacheKey) async {
    final file = await mediaCache.cacheFile(url, key: cacheKey);
    final hash = VideoEventAppExtensions.divineBlobHashOf(url);
    if (file != null || hash == null || !Uri.parse(url).isScheme('https')) {
      return file;
    }

    final auth = await authInterceptor().createAutoAuthHeadersForAdultMedia(
      sha256Hash: hash,
      serverUrl: Uri.parse(url).origin,
    );
    return auth is ViewerAuthAuthorized
        ? await mediaCache.cacheFile(
            url,
            key: cacheKey,
            authHeaders: auth.headers,
          )
        : null;
  }

  return ({required String url, required String cacheKey}) async {
    final cached = mediaCache.getCachedFileSync(cacheKey);
    if (cached != null && cached.existsSync()) return cached;
    return download(url, cacheKey).timeout(
      videoDownloadTimeLimit,
      onTimeout: () {
        Log.warning(
          'Gave up waiting for the video $cacheKey to download',
          name: 'VideoClipImportProvider',
          category: LogCategory.video,
        );
        return null;
      },
    );
  };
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
