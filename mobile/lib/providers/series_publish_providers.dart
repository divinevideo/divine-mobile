// ABOUTME: Hands the publish flow the series steps it runs through the
// ABOUTME: account's lists, while series are on: create one, add an episode,
// ABOUTME: and read the tags a new episode starts with.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/video_publish/published_series_episode.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:openvine/services/video_publish/video_series_tag_publisher.dart';
import 'package:unified_logger/unified_logger.dart';

/// Creates the series [request] names and returns it, or null when it was
/// not created.
typedef CreateSeriesForPublish = Future<ExistingVideoSeries?> Function(
  NewVideoSeries request,
);

/// Creates the series [request] names at an address [save] first keeps with
/// the post, so a retry finds a series a relay took and this device then lost.
///
/// [previous] is the request the post last saved. Returns null without sending
/// anything when [save] returns false.
Future<ExistingVideoSeries?> createSeriesAtSavedAddress({
  required NewVideoSeries request,
  required NewVideoSeries? previous,
  required Future<bool> Function(NewVideoSeries attempt) save,
  required CreateSeriesForPublish createSeries,
}) async {
  final attempt = request.addressedAfter(previous);
  // Saved again on a retry too: the last try may have failed to save it.
  if (!await save(attempt)) return null;
  try {
    return await createSeries(attempt);
  } on _DeletedSeriesAddressException {
    // Only the draft can reserve the replacement. A later retry must see
    // it even if the list service loses its copy right after relay acceptance.
    final replacement = request.addressedAfter(null);
    if (!await save(replacement)) return null;
    return createSeries(replacement);
  }
}

class _DeletedSeriesAddressException implements Exception {
  const _DeletedSeriesAddressException();
}

/// A failed draft write can send the next Post through either Library or
/// Edit. Share the creation in this account's container until the draft
/// points at it. The autosave ID is reused, so distinguish its recordings.
final pendingRecordingSeriesProvider = Provider<PendingRecordingSeries>(
  (ref) => PendingRecordingSeries(),
);

class _RecordingCreation {
  _RecordingCreation(this.result);

  final Future<ExistingVideoSeries?> result;
  ExistingVideoSeries? created;
}

class PendingRecordingSeries {
  final _requests =
      <(String?, String, String?, NewVideoSeries?), _RecordingCreation>{};

  Future<ExistingVideoSeries?> create({
    required String? owner,
    required String draftId,
    required String? firstClipId,
    required bool automatic,
    required NewVideoSeries request,
    required CreateSeriesForPublish createSeries,
  }) async {
    final key = (
      owner,
      draftId,
      draftId == VideoEditorConstants.autoSaveId ? firstClipId : null,
      // Only an explicit series choice is part of the key. An automatic
      // name can change when the episode title or locale changes on retry.
      automatic ? null : request,
    );
    final pending = _requests[key] ??= _RecordingCreation(
      createSeries(request),
    );
    void forgetFailure() {
      _requests.removeWhere(
        (k, value) => k == key && identical(value, pending),
      );
    }

    try {
      final created = await pending.result;
      pending.created = created;
      if (created == null) forgetFailure();
      return created;
    } catch (_) {
      forgetFailure();
      rethrow;
    }
  }

  /// Restore the selection even when Edit opens the old Library row and
  /// the next action is Save for Later instead of Post.
  ExistingVideoSeries? recover({
    required String? owner,
    required String draftId,
    required String? firstClipId,
    required VideoSeriesSelection? selection,
  }) {
    if (selection is ExistingVideoSeries) return null;
    return _requests[(
          owner,
          draftId,
          draftId == VideoEditorConstants.autoSaveId ? firstClipId : null,
          selection as NewVideoSeries?,
        )]
        ?.created;
  }

  void saved(String? owner, String draftId) {
    _requests.removeWhere((key, _) => key.$1 == owner && key.$2 == draftId);
  }
}

/// Reads the tags a new episode of [series] starts with. Empty when the
/// series has none, or cannot be read.
typedef SeriesTagsForPost = Future<List<String>> Function(
  ExistingVideoSeries series,
);

/// Whether a video can be posted into a series: [FeatureFlag.videoSeries]
/// and [FeatureFlag.seriesPlayer] are both on.
///
/// Posting needs the player too, so a build that turns series playback off
/// never lets a creator post into a series it cannot play.
final canPostIntoSeriesProvider = Provider<bool>(
  (ref) =>
      ref.watch(isFeatureEnabledProvider(FeatureFlag.videoSeries)) &&
      ref.watch(isFeatureEnabledProvider(FeatureFlag.seriesPlayer)),
);

/// Creates the new series a publish asks for, before its first episode is
/// uploaded and signed (#8105).
///
/// A series counts as created only once a relay accepted it and this device
/// saved it, so a video is never signed into a series no one can see.
///
/// Null while [canPostIntoSeriesProvider] is false: a series a draft chose
/// while it was true is not created. A single video then posts outside any
/// series, and a 60s recording is refused.
final createSeriesForPublishProvider = Provider<CreateSeriesForPublish?>((
  ref,
) {
  if (!ref.watch(canPostIntoSeriesProvider)) {
    return null;
  }
  return (request) async {
    final SeriesCreationResult result;
    try {
      result = await _withListService(
        ref,
        (service) async =>
            await service?.createSeries(
              request.name,
              description: request.description,
              tags:
                  ref.read(
                    isFeatureEnabledProvider(FeatureFlag.seriesEpisodeTags),
                  )
                  ? request.tags
                  : const [],
              address: request.address,
              freshAddress: request.freshAddress,
            ) ??
            const SeriesCreationFailed(),
      );
    } on Object catch (error, stackTrace) {
      // Loading the lists or creating the series threw; treat the series as
      // not created.
      Log.error(
        'Creating a new series failed',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
    if (result is SeriesCreationAddressDeleted && !request.freshAddress) {
      throw const _DeletedSeriesAddressException();
    }
    if (result case SeriesCreated(:final series) when series.pubkey != null) {
      final created = ExistingVideoSeries(
        '30005:${series.pubkey}:${series.id}',
        name: series.name,
      );
      Log.info(
        'Created series ${created.coordinate} for a new episode',
        category: LogCategory.video,
      );
      return created;
    }
    Log.warning(
      'A new series was not created (${result.runtimeType})',
      category: LogCategory.video,
    );
    return null;
  };
});

/// Adds a published video to the end of its creator's series (#8105).
///
/// Null while [canPostIntoSeriesProvider] is false, so a publish signs no
/// series into the video and adds it to none (see [PublishedSeriesEpisode]).
final appendSeriesEpisodeProvider = Provider<AppendSeriesEpisode?>((ref) {
  if (!ref.watch(canPostIntoSeriesProvider)) {
    return null;
  }
  return (seriesId, episodeCoordinate) =>
      _withListService<SeriesEpisodeOutcome>(ref, (service) async {
        if (service == null) {
          Log.warning(
            'No list service to add $episodeCoordinate to series $seriesId',
            category: LogCategory.video,
          );
          return SeriesEpisodeOutcome.retryLater;
        }
        final result = await service.appendToSeries(
          seriesId,
          episodeCoordinate,
        );
        switch (result) {
          case SeriesAppendSeriesUnavailable() ||
              SeriesAppendInvalidEpisode() ||
              SeriesAppendUnauthenticated():
            // The list service logs only SeriesAppendFailed.
            Log.warning(
              'Episode $episodeCoordinate was not added to series $seriesId '
              '(${result.runtimeType})',
              category: LogCategory.video,
            );
          case SeriesEpisodeAppended() ||
              SeriesEpisodeAppendedLocally() ||
              SeriesEpisodeAlreadyInSeries() ||
              SeriesAppendFailed():
            break;
        }
        return switch (result) {
          // A series saved on this device with the episode is published by
          // the list service's next sync.
          SeriesEpisodeAppended() ||
          SeriesEpisodeAppendedLocally() ||
          SeriesEpisodeAlreadyInSeries() => SeriesEpisodeOutcome.settled,
          SeriesAppendFailed(relayBlocked: true) =>
            SeriesEpisodeOutcome.unavailable,
          SeriesAppendFailed() ||
          SeriesAppendUnauthenticated() ||
          SeriesAppendSeriesUnavailable(
            mayStillArrive: true,
          ) => SeriesEpisodeOutcome.retryLater,
          SeriesAppendInvalidEpisode() ||
          SeriesAppendSeriesUnavailable() => SeriesEpisodeOutcome.unavailable,
        };
      });
});

/// Reads the tags a series' new episodes start with, which its creator set
/// on the series.
///
/// Null while series posting or episode tags are off. Never throws: a series
/// whose lists cannot be read fills in nothing.
final seriesTagsForPostProvider = Provider<SeriesTagsForPost?>((ref) {
  if (!ref.watch(canPostIntoSeriesProvider) ||
      !ref.watch(isFeatureEnabledProvider(FeatureFlag.seriesEpisodeTags))) {
    return null;
  }
  return (series) async {
    final address = _seriesAddress.firstMatch(series.coordinate);
    if (address == null) return const <String>[];
    try {
      return await _withListService(
        ref,
        (service) async =>
            service?.getListById('${address[1]}:${address[2]}')?.tags ??
            const <String>[],
      );
    } on Object catch (error, stackTrace) {
      Log.error(
        'Reading the tags of series ${series.coordinate} failed',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      return const <String>[];
    }
  };
});

final _seriesAddress = RegExp(r'^30005:([0-9a-f]{64}):(.+)$', dotAll: true);

/// Names a series in a video its creator already published, so the video can
/// be added to that series (#11408).
final videoSeriesTagPublisherProvider = Provider<VideoSeriesTagPublisher>(
  (ref) => VideoSeriesTagPublisher(
    authService: ref.watch(authServiceProvider),
    relayPublisher: SignedEventRelayPublisher(
      nostrClient: ref.watch(nostrServiceProvider),
      trustedRelayUrl: ref.watch(currentEnvironmentProvider).relayUrl,
    ),
    personalEventCache: ref.watch(personalEventCacheServiceProvider),
    videoEventService: ref.watch(videoEventServiceProvider),
    readLatestRevision: ref
        .watch(videosRepositoryProvider)
        .fetchLatestVideoRevision,
  ),
);

/// Runs [use] with the signed-in account's list service once its lists have
/// loaded, holding them while it runs: a publish outlives the screens that
/// keep them alive, and the list service is disposed with them.
Future<T> _withListService<T>(
  Ref ref,
  Future<T> Function(CuratedListService? service) use,
) async {
  final lists = ref.listen(curatedListsStateProvider, (_, _) {});
  try {
    await ref.read(curatedListsStateProvider.future);
    return await use(ref.read(curatedListsStateProvider.notifier).service);
  } finally {
    lists.close();
  }
}
