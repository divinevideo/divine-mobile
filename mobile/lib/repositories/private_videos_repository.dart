// ABOUTME: The account's own videos that only it sees, and how they go public.
// ABOUTME: Switches the post on Divine's API and its files on the media server.

import 'dart:async';
import 'dart:convert';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:equatable/equatable.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/aid.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:openvine/utils/blossom_blob_hash.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart'
    show
        LatestVideoRevision,
        LatestVideoRevisionAbsent,
        LatestVideoRevisionFound,
        LatestVideoRevisionUnknown;

/// Why a video's visibility could not be changed or read.
enum PrivateVideoFailure {
  /// The account already hides as many videos as it may.
  limitReached,

  /// Divine does not have this video.
  notFound,

  /// Making the video public stopped halfway, and hiding it again could not be
  /// confirmed: others may see the post or open one of its files.
  notFullyHidden,

  /// No answer, no signature, or a server error. Trying again is safe.
  unavailable,
}

/// Thrown by [PrivateVideosRepository] when a video could not be read or
/// switched. After a lost answer the server may still have made the change.
class PrivateVideoException implements Exception {
  const PrivateVideoException(this.failure);

  final PrivateVideoFailure failure;

  @override
  String toString() => 'PrivateVideoException(${failure.name})';
}

/// Who can still open a hidden video's files.
enum HiddenFilesAccess {
  /// Only the owner.
  ownerOnly,

  /// Anyone who has the link, because another account uploaded the same file
  /// or it is not on Divine's media server.
  linkStillWorks,

  /// Not switched yet. Hiding the video again tries once more.
  notSwitched,
}

/// A video that only its owner sees on Divine.
class PrivateVideo extends Equatable {
  const PrivateVideo({
    required this.video,
    required this.hiddenAt,
    this.likes = 0,
    this.comments = 0,
    this.reposts = 0,
    this.loops = 0,
    this.unpostedEvent,
  });

  final VideoEvent video;
  final DateTime hiddenAt;
  final int likes;
  final int comments;
  final int reposts;
  final int loops;

  /// The signed event of a video that was never posted, or null for a posted
  /// video that was hidden later.
  final Event? unpostedEvent;

  bool get wasPosted => unpostedEvent == null;

  @override
  List<Object?> get props => [
    video.id,
    hiddenAt,
    likes,
    comments,
    reposts,
    loops,
    unpostedEvent?.id,
  ];
}

/// Posts a video that was never posted, and returns whether a relay took it.
typedef PostUnpostedVideo = Future<bool> Function(Event event);

/// Reads from Divine's relay which revision of a video is posted at an address.
typedef ReadPostedVideo = Future<LatestVideoRevision> Function(
  String addressableId,
);

/// A page of hidden videos, last hidden first.
typedef PrivateVideosPage = ({List<PrivateVideo> videos, String? nextCursor});

/// The signed-in account's videos that only it sees on Divine.
///
/// A video can start out private: Divine then keeps its signed event apart
/// from every post, and it is posted only once it is made public. Hiding a
/// posted video keeps the post, so its likes, comments and loops are back when
/// it is public again. It covers Divine's own servers only: other relays may hold
/// copies, and no deletion is sent to them, because a deletion request anyone
/// can pass on would delete the hidden video here too.
class PrivateVideosRepository {
  PrivateVideosRepository({
    required FunnelcakeApiClient apiClient,
    required BlossomUploadService mediaService,
    required Nip98AuthService nip98AuthService,
    required String ownerPubkey,
    required String mediaServerUrl,
    required PostUnpostedVideo postVideo,
    required ReadPostedVideo readPostedVideo,
  }) : _apiClient = apiClient,
       _mediaService = mediaService,
       _nip98AuthService = nip98AuthService,
       _ownerPubkey = ownerPubkey,
       _postVideo = postVideo,
       _readPostedVideo = readPostedVideo,
       _mediaServerUrl = extractMediaServerUrl(mediaServerUrl);

  static const int _pageSize = 50;

  /// The refusals with status 409 that are not about the account's limit.
  static final RegExp _otherConflicts = RegExp(
    'revision_limit|already_posted',
  );

  final FunnelcakeApiClient _apiClient;
  final BlossomUploadService _mediaService;
  final Nip98AuthService _nip98AuthService;
  final String _ownerPubkey;
  final String? _mediaServerUrl;
  final PostUnpostedVideo _postVideo;
  final ReadPostedVideo _readPostedVideo;

  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Fires after a video was hidden, made public or deleted.
  Stream<void> get changes => _changes.stream;

  void dispose() => unawaited(_changes.close());

  /// Tells listeners that a hidden video was deleted elsewhere.
  void notifyDeleted() => _notifyChanged();

  /// Whether [video] is one this account can hide.
  bool canHide(VideoEvent video) => _addressOf(video) != null;

  /// Keeps the signed [event] of a new video for its owner alone. It is not
  /// posted anywhere.
  ///
  /// The files go first, so the video is never listed while others can open
  /// them. Throws [PrivateVideoException] when nothing was kept.
  Future<HiddenFilesAccess> keepUnposted(Event event) async {
    final access = await _hideFiles(VideoEvent.fromNostrEvent(event));
    if (access == HiddenFilesAccess.notSwitched) {
      throw const PrivateVideoException(PrivateVideoFailure.unavailable);
    }
    final uri = _apiClient.privatePostsUri(pubkey: _ownerPubkey);
    final body = jsonEncode(event.toJson());
    await _guard(
      () async => _apiClient.keepPrivatePost(
        requestUri: uri,
        body: body,
        authHeaders: await _sign(uri, HttpMethod.put, payload: body),
      ),
    );
    _notifyChanged();
    return access;
  }

  /// Opens the files at [urls] that an earlier [keepUnposted] closed before it
  /// failed. A post for everyone would not play with them.
  ///
  /// Throws [PrivateVideoException] when a file stays closed.
  Future<void> openFiles(Iterable<String?> urls) => Future.wait([
    for (final sha256 in _filesAt(urls).hashes) _openFile(sha256),
  ]);

  Future<void> _openFile(String sha256) async {
    if (await _mediaService.isBlobPublic(sha256)) return;
    final result = await _mediaService.setBlobVisibility(
      sha256: sha256,
      visibility: BlobVisibility.public,
    );
    if (result == BlobVisibilityResult.failed) {
      throw const PrivateVideoException(PrivateVideoFailure.unavailable);
    }
  }

  /// Whether others may see [entry]'s post although the server lists it as
  /// never posted.
  Future<bool> mayBePosted(PrivateVideo entry) async =>
      !entry.wasPosted &&
      await _readPosted(entry) is! LatestVideoRevisionAbsent;

  /// Deletes a video that was never posted, with its files, and returns null.
  ///
  /// If it went out after all, this only deletes the kept copy and returns the
  /// posted video, which needs a deletion request like any other post.
  Future<PrivateVideo?> deleteUnposted(PrivateVideo entry) async {
    final posted = await _readPosted(entry);
    if (posted is LatestVideoRevisionUnknown) {
      throw const PrivateVideoException(PrivateVideoFailure.unavailable);
    }
    await _forgetUnposted(entry);
    if (posted case LatestVideoRevisionFound(:final event)) {
      _notifyChanged();
      return PrivateVideo(
        video: VideoEvent.fromNostrEvent(event),
        hiddenAt: entry.hiddenAt,
      );
    }
    for (final sha256 in _filesOf(entry.video).hashes) {
      // Nobody else can open a file that stays behind.
      await _mediaService.deleteBlob(sha256: sha256);
    }
    _notifyChanged();
    return null;
  }

  /// Hides [video] from everyone else, then its files.
  ///
  /// The post goes first: with only the files hidden, everyone would see a
  /// post that does not play. Throws [PrivateVideoException] when the post is
  /// still public.
  Future<HiddenFilesAccess> hide(VideoEvent video) async {
    await _switchPost(video, isPrivate: true);
    final access = await _hideFiles(video);
    _notifyChanged();
    return access;
  }

  /// Hides [entry] again after [show] stopped halfway, then its files.
  Future<HiddenFilesAccess> hideAgain(PrivateVideo entry) async {
    await _hidePost(entry);
    final access = await _hideFiles(entry.video);
    _notifyChanged();
    return access;
  }

  /// Locks [video]'s files on Divine's media server without re-sending the
  /// post switch, for retrying after the post is already hidden.
  Future<HiddenFilesAccess> hideFiles(VideoEvent video) => _hideFiles(video);

  /// Whether others can still open one of [video]'s files on Divine's media
  /// server. Needs no signature.
  Future<bool> hasOpenFiles(VideoEvent video) async {
    for (final sha256 in _filesOf(video).hashes) {
      if (await _mediaService.isBlobPublic(sha256)) return true;
    }
    return false;
  }

  /// Shows [entry] to everyone, its files first. A video that was never posted
  /// is posted now.
  ///
  /// If opening a later file fails before the post is switched, closes any
  /// files that may have been opened. If showing the post fails ambiguously,
  /// re-hides the post first so we never lock files behind a public post; only
  /// once the post is confirmed hidden again are opened files closed. Throws
  /// [PrivateVideoFailure.notFullyHidden] when closing them cannot be confirmed,
  /// otherwise throws the underlying [PrivateVideoException].
  Future<void> show(PrivateVideo entry) async {
    final toRollback = <String>[];
    var postSwitchAttempted = false;
    try {
      for (final sha256 in _filesOf(entry.video).hashes) {
        final result = await _mediaService.setBlobVisibility(
          sha256: sha256,
          visibility: BlobVisibility.public,
        );
        // `pendingPurge` means Blossom stored `public` (503) even though cache
        // purge retries were exhausted, so include it in rollback. A plain
        // `failed` (offline, 403, declined signature) did not open the file.
        if (result == BlobVisibilityResult.changed ||
            result == BlobVisibilityResult.pendingPurge) {
          toRollback.add(sha256);
        }
        if (result == BlobVisibilityResult.failed ||
            result == BlobVisibilityResult.pendingPurge) {
          throw const PrivateVideoException(PrivateVideoFailure.unavailable);
        }
      }
      postSwitchAttempted = true;
      await _showPost(entry);
      _notifyChanged();
    } on PrivateVideoException catch (original) {
      if (postSwitchAttempted) {
        try {
          await _hidePost(entry);
        } on PrivateVideoException {
          // Could not confirm the post is hidden again; leave the files open
          // so nobody sees a public post that does not play, and warn so the
          // owner can retry hiding post + files. Only a refusal proves that
          // the post never became public.
          if (toRollback.isNotEmpty ||
              original.failure == PrivateVideoFailure.unavailable) {
            throw const PrivateVideoException(
              PrivateVideoFailure.notFullyHidden,
            );
          }
          throw original;
        }
      }
      if (toRollback.isNotEmpty) {
        var allClosed = true;
        for (final sha256 in toRollback) {
          final rollback = await _mediaService.setBlobVisibility(
            sha256: sha256,
            visibility: BlobVisibility.owner,
          );
          if (rollback == BlobVisibilityResult.failed ||
              rollback == BlobVisibilityResult.pendingPurge) {
            allClosed = false;
          }
        }
        if (!allClosed) {
          throw const PrivateVideoException(PrivateVideoFailure.notFullyHidden);
        }
      }
      rethrow;
    }
  }

  /// Reads every video this account hides, last hidden first.
  ///
  /// Without [allowUserInteraction], an account whose signer app would ask for
  /// approval gets a [PrivateVideoException] instead.
  Future<List<PrivateVideo>> fetchAll({
    bool allowUserInteraction = true,
  }) async {
    final videos = <String, PrivateVideo>{};
    String? cursor;
    do {
      final page = await fetchPage(
        cursor: cursor,
        allowUserInteraction: allowUserInteraction,
      );
      for (final entry in page.videos) {
        videos.putIfAbsent(entry.video.stableId, () => entry);
      }
      cursor = page.nextCursor;
    } while (cursor != null);
    return videos.values.toList();
  }

  /// Reads a page of the videos this account hides.
  Future<PrivateVideosPage> fetchPage({
    String? cursor,
    bool allowUserInteraction = true,
  }) async {
    final uri = _apiClient.privateVideosUri(
      pubkey: _ownerPubkey,
      limit: _pageSize,
      cursor: cursor,
    );
    final response = await _guard(
      () async => _apiClient.getPrivateVideos(
        requestUri: uri,
        authHeaders: await _sign(
          uri,
          HttpMethod.get,
          allowUserInteraction: allowUserInteraction,
        ),
      ),
    );
    return (
      videos: [for (final entry in response.videos) ?_parse(entry)],
      nextCursor: response.nextCursor,
    );
  }

  /// Finds the hidden video with the `d` value [dTag], or null.
  Future<PrivateVideo?> find(String dTag) async {
    String? cursor;
    do {
      final page = await fetchPage(cursor: cursor);
      for (final entry in page.videos) {
        if (entry.video.stableId == dTag) return entry;
      }
      cursor = page.nextCursor;
    } while (cursor != null);
    return null;
  }

  Future<void> _showPost(PrivateVideo entry) async {
    final unposted = entry.unpostedEvent;
    if (unposted == null) {
      return _switchPost(entry.video, isPrivate: false);
    }
    var isPosted = false;
    try {
      isPosted = await _postVideo(unposted);
    } on Exception catch (error) {
      Log.warning(
        'Posting a private video failed: $error',
        name: 'PrivateVideosRepository',
        category: LogCategory.video,
      );
    }
    if (!isPosted) {
      throw const PrivateVideoException(PrivateVideoFailure.unavailable);
    }
    try {
      await _forgetUnposted(entry);
    } on PrivateVideoException {
      // The server leaves out a kept video that has been posted by now.
    }
  }

  Future<void> _hidePost(PrivateVideo entry) async {
    try {
      await _switchPost(entry.video, isPrivate: true);
    } on PrivateVideoException catch (error) {
      if (entry.wasPosted || error.failure != PrivateVideoFailure.notFound) {
        rethrow;
      }
      // The server cannot hide a post before it is stored, minutes after the
      // relay took it. Only a post that is not out needs no hiding.
      if (await mayBePosted(entry)) {
        throw const PrivateVideoException(PrivateVideoFailure.unavailable);
      }
    }
  }

  Future<LatestVideoRevision> _readPosted(PrivateVideo entry) async {
    final address = entry.video.addressableId;
    return address == null
        ? const LatestVideoRevisionUnknown()
        : _readPostedVideo(address);
  }

  Future<void> _forgetUnposted(PrivateVideo entry) async {
    final uri = _apiClient.privatePostsUri(
      pubkey: _ownerPubkey,
      dTag: entry.video.stableId,
    );
    await _guard(
      () async => _apiClient.forgetPrivatePost(
        requestUri: uri,
        authHeaders: await _sign(uri, HttpMethod.delete),
      ),
    );
  }

  Future<void> _switchPost(VideoEvent video, {required bool isPrivate}) async {
    final address = _addressOf(video);
    if (address == null) {
      throw const PrivateVideoException(PrivateVideoFailure.notFound);
    }
    final uri = _apiClient.privateVideosUri(pubkey: _ownerPubkey);
    final body = FunnelcakeApiClient.buildPrivateVideoBody(
      dTag: address.dTag,
      isPrivate: isPrivate,
    );
    await _guard(
      () async => _apiClient.setPrivateVideo(
        requestUri: uri,
        body: body,
        authHeaders: await _sign(uri, HttpMethod.put, payload: body),
      ),
    );
  }

  Future<HiddenFilesAccess> _hideFiles(VideoEvent video) async {
    final files = _filesOf(video);
    var access = files.hasOthers
        ? HiddenFilesAccess.linkStillWorks
        : HiddenFilesAccess.ownerOnly;
    for (final sha256 in files.hashes) {
      final result = await _mediaService.setBlobVisibility(
        sha256: sha256,
        visibility: BlobVisibility.owner,
      );
      switch (result) {
        // A file the server no longer serves needs no hiding.
        case BlobVisibilityResult.changed || BlobVisibilityResult.notFound:
          break;
        case BlobVisibilityResult.shared:
          access = HiddenFilesAccess.linkStillWorks;
        case BlobVisibilityResult.failed || BlobVisibilityResult.pendingPurge:
          return HiddenFilesAccess.notSwitched;
      }
    }
    return access;
  }

  /// The hashes of [video]'s files on Divine's media server, and whether it
  /// has files anywhere else.
  ({Set<String> hashes, bool hasOthers}) _filesOf(VideoEvent video) =>
      _filesAt([video.videoUrl, video.thumbnailUrl, ...video.textTrackRefs]);

  /// Like [_filesOf], for [urls]. Anything else, such as the address of a
  /// caption event, is skipped.
  ({Set<String> hashes, bool hasOthers}) _filesAt(Iterable<String?> urls) {
    final hashes = <String>{};
    var hasOthers = false;
    for (final url in urls) {
      if (url == null || !url.startsWith('http')) continue;
      final sha256 = extractSha256FromBlossomUrl(url);
      if (sha256 != null && extractMediaServerUrl(url) == _mediaServerUrl) {
        hashes.add(sha256);
      } else {
        hasOthers = true;
      }
    }
    return (hashes: hashes, hasOthers: hasOthers);
  }

  AId? _addressOf(VideoEvent video) {
    final addressableId = video.addressableId;
    if (addressableId == null || video.pubkey != _ownerPubkey) return null;
    final address = AId.fromString(addressableId);
    if (address == null ||
        address.kind != NIP71VideoKinds.addressableShortVideo ||
        address.dTag.isEmpty) {
      return null;
    }
    return address;
  }

  PrivateVideo? _parse(PrivateVideoEntry entry) {
    try {
      final event = Event.fromJson(entry.event);
      return PrivateVideo(
        video: VideoEvent.fromNostrEvent(event),
        unpostedEvent: entry.isPosted ? null : event,
        hiddenAt: DateTime.fromMillisecondsSinceEpoch(entry.hiddenAt * 1000),
        likes: entry.stats.reactions,
        comments: entry.stats.comments,
        reposts: entry.stats.reposts,
        loops: entry.stats.views,
      );
    } on Object catch (error) {
      Log.warning(
        'Skipping a private video that does not parse: $error',
        name: 'PrivateVideosRepository',
        category: LogCategory.video,
      );
      return null;
    }
  }

  Future<Map<String, String>> _sign(
    Uri uri,
    HttpMethod method, {
    String? payload,
    bool allowUserInteraction = true,
  }) async {
    final token = await _nip98AuthService.createAuthToken(
      url: uri.toString(),
      method: method,
      payload: payload,
      reuseCached: method == HttpMethod.get,
      allowUserInteraction: allowUserInteraction,
    );
    if (token == null || token.signedEvent.pubkey != _ownerPubkey) {
      throw const PrivateVideoException(PrivateVideoFailure.unavailable);
    }
    return {'Authorization': token.authorizationHeader};
  }

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on FunnelcakeApiException catch (error) {
      Log.warning(
        'Private video request failed: $error',
        name: 'PrivateVideosRepository',
        category: LogCategory.video,
      );
      throw PrivateVideoException(switch (error.statusCode) {
        404 => PrivateVideoFailure.notFound,
        409 =>
          (error.responseBody?.contains(_otherConflicts) ?? false)
              ? PrivateVideoFailure.unavailable
              : PrivateVideoFailure.limitReached,
        _ => PrivateVideoFailure.unavailable,
      });
    } on FunnelcakeException catch (error) {
      Log.warning(
        'Private video request failed: $error',
        name: 'PrivateVideosRepository',
        category: LogCategory.video,
      );
      throw const PrivateVideoException(PrivateVideoFailure.unavailable);
    }
  }

  void _notifyChanged() {
    if (!_changes.isClosed) _changes.add(null);
  }
}
