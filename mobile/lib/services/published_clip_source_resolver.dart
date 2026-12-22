// ABOUTME: Finds whether a received clip is a video already published on
// ABOUTME: Divine, so the person who published it is credited, not the sender.

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:models/models.dart';
import 'package:unified_logger/unified_logger.dart';

/// Reads the newest revision of the video at `addressableId`
/// (`kind:pubkey:d-tag`), or null when there is none.
///
/// Must also return a video the viewer's own filters hide, since a hidden post
/// would otherwise pass for one that does not exist. Throws when it cannot be
/// told whether there is one.
typedef PublishedVideoAtAddress = Future<VideoEvent?> Function(
  String addressableId,
);

/// Lists the videos whose event names the file with SHA-256 `sha256`.
typedef PublishedVideosByFileHash = Future<List<VideoEvent>> Function(
  String sha256,
);

/// What the server says about one video event's archive provenance.
enum ArchiveVerdict {
  /// The server verifies the event as an archived Vine.
  verified,

  /// The server checked the event and it is not an archived Vine.
  notVerified,

  /// The server could not check the event against its archive, so its answer
  /// is neither yes nor no.
  unchecked,
}

/// Asks the server, in one lookup, for the [ArchiveVerdict] of each of the
/// video events `eventIds`.
///
/// Each verdict is about that exact event, so another revision of the same
/// address does not inherit it. An event the server has no row for is absent
/// from the result. Throws when the server cannot be asked.
typedef ArchiveVerdicts = Future<Map<String, ArchiveVerdict>> Function(
  List<String> eventIds,
);

/// A Divine post whose exact file a received clip turned out to be.
class PublishedClipSource {
  /// Creates a [PublishedClipSource].
  const PublishedClipSource({
    required this.ownerPubkey,
    this.video,
    this.postLookupFailed = false,
  });

  /// Hex pubkey of the account that uploaded the file to Divine's media
  /// server, which is the account that published it.
  final String ownerPubkey;

  /// The published video event, when it could be found. Without it the
  /// owner is still the right person to credit, just without a link to the
  /// post.
  final VideoEvent? video;

  /// Whether [video] is missing because the search for it failed, rather than
  /// because it ended without a match. The post may then exist and say
  /// something nobody has read, such as that it must not be remixed.
  final bool postLookupFailed;
}

/// The lookup could not tell whether a file was published.
class PublishedClipSourceLookupException implements Exception {
  /// Creates a [PublishedClipSourceLookupException].
  const PublishedClipSourceLookupException(this.message);

  /// Why the lookup failed.
  final String message;

  @override
  String toString() => 'PublishedClipSourceLookupException: $message';
}

/// Looks a file's SHA-256 up on Divine's media server.
///
/// A published Divine video is signed at publish as a fresh camera capture,
/// so its C2PA credential cannot tell a post from a raw recording. A clip
/// forwarded from a post is the post's exact file, though, and the media
/// server keeps who uploaded every file it holds. Crediting that account
/// instead of the person who forwarded it keeps the credit with whoever
/// filmed it.
class PublishedClipSourceResolver {
  /// Creates a resolver against [mediaServer].
  PublishedClipSourceResolver({
    required Uri mediaServer,
    required PublishedVideoAtAddress videoAtAddress,
    required PublishedVideosByFileHash videosByFileHash,
    required ArchiveVerdicts archiveVerdicts,
    http.Client Function()? httpClientFactory,
  }) : _mediaServer = mediaServer,
       _videoAtAddress = videoAtAddress,
       _videosByFileHash = videosByFileHash,
       _archiveVerdicts = archiveVerdicts,
       _httpClientFactory = httpClientFactory ?? http.Client.new;

  /// Upper bound on the provenance request.
  static const Duration requestTimeout = Duration(seconds: 10);

  /// The kinds the app publishes videos as, the usual one first.
  static const List<int> _postKinds = [
    NIP71VideoKinds.addressableShortVideo,
    NIP71VideoKinds.addressableNormalVideo,
  ];

  static final RegExp _hexPubkey = RegExp(r'^[0-9a-f]{64}$');

  final Uri _mediaServer;
  final PublishedVideoAtAddress _videoAtAddress;
  final PublishedVideosByFileHash _videosByFileHash;
  final ArchiveVerdicts _archiveVerdicts;
  final http.Client Function() _httpClientFactory;

  /// Returns who published the file with SHA-256 [sha256], or null when the
  /// media server has never held it.
  ///
  /// Throws a [PublishedClipSourceLookupException] when the media server
  /// cannot be asked or gives no usable answer, since crediting the sender
  /// then could credit the wrong person. A failed search for the post itself
  /// does not throw: it sets [PublishedClipSource.postLookupFailed].
  Future<PublishedClipSource?> resolve(String sha256) async {
    final hash = sha256.toLowerCase();
    final owner = await _fetchOwner(hash);
    if (owner == null) return null;
    try {
      return PublishedClipSource(
        ownerPubkey: owner,
        video: await _findPost(owner, hash),
      );
    } on Exception catch (error, stackTrace) {
      // The owner is already known and is the right person to credit, so the
      // caller decides whether it can do without the post.
      Log.warning(
        'Could not find the post for a published clip',
        name: 'PublishedClipSourceResolver',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      return PublishedClipSource(ownerPubkey: owner, postLookupFailed: true);
    }
  }

  /// Returns the archived Vine whose post names the file with SHA-256
  /// [sha256], or null when no verified Vine post names it.
  ///
  /// An archived Vine carries no C2PA credential, since it was filmed before
  /// Divine existed, and the media server may name the archive's importer
  /// rather than the viner as its owner. Its post names the file in an `x`
  /// tag and says it is a Vine, but anyone can write both tags, so a post
  /// counts only once the server verifies that exact event as an archived
  /// Vine. Every candidate post is checked in one lookup, and the oldest
  /// verified one is taken.
  ///
  /// Throws a [PublishedClipSourceLookupException] when the relays or the
  /// verification cannot be asked, or when the server could not check a post
  /// older than the first verified one, since a null answer would then turn a
  /// real Vine away.
  Future<VideoEvent?> findArchivedVine(String sha256) async {
    final hash = sha256.toLowerCase();
    final List<VideoEvent> videos;
    try {
      videos = await _videosByFileHash(hash);
    } on Exception catch (error) {
      throw PublishedClipSourceLookupException('$error');
    }
    final candidates = {
      for (final video in videos)
        if (video.isOriginalVine && video.sha256?.toLowerCase() == hash)
          video.id: video,
    }.values.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    if (candidates.isEmpty) return null;

    final Map<String, ArchiveVerdict> verdicts;
    try {
      verdicts = await _archiveVerdicts([
        for (final video in candidates) video.id,
      ]);
    } on Exception catch (error) {
      throw PublishedClipSourceLookupException('$error');
    }
    for (final video in candidates) {
      switch (verdicts[video.id]) {
        case ArchiveVerdict.verified:
          return video;
        case ArchiveVerdict.unchecked:
          throw PublishedClipSourceLookupException(
            'the archive could not check ${video.id}',
          );
        case ArchiveVerdict.notVerified || null:
          continue;
      }
    }
    return null;
  }

  /// The newest revision of the post at [addressableId], or null when there is
  /// none. [VideoEvent.isVerifiedArchive] says whether the server verifies it
  /// as an archived Vine.
  ///
  /// Throws a [PublishedClipSourceLookupException] when either cannot be told.
  Future<VideoEvent?> findPostAt(String addressableId) async {
    try {
      final video = await _videoAtAddress(addressableId);
      if (video == null || !video.isOriginalVine) return video;
      return switch ((await _archiveVerdicts([video.id]))[video.id]) {
        ArchiveVerdict.verified => video.copyWith(isVerifiedArchive: true),
        ArchiveVerdict.notVerified || null => video,
        ArchiveVerdict.unchecked => throw PublishedClipSourceLookupException(
          'the archive could not check ${video.id}',
        ),
      };
    } on PublishedClipSourceLookupException {
      rethrow;
    } on Exception catch (error) {
      throw PublishedClipSourceLookupException('$error');
    }
  }

  /// The account that uploaded the file with SHA-256 [sha256], or null when
  /// the media server names none.
  Future<String?> _fetchOwner(String sha256) async {
    final uri = _mediaServer.replace(path: '/$sha256/provenance');
    final client = _httpClientFactory();
    try {
      final response = await client.get(uri).timeout(requestTimeout);
      if (response.statusCode == 404) return null;
      if (response.statusCode != 200) {
        throw PublishedClipSourceLookupException(
          'provenance request returned ${response.statusCode}',
        );
      }
      final body = jsonDecode(response.body);
      if (body is! Map) {
        throw const PublishedClipSourceLookupException(
          'provenance response is not an object',
        );
      }
      final owner = body['owner'];
      if (owner == null) return null;
      if (owner is! String || !_hexPubkey.hasMatch(owner)) {
        throw const PublishedClipSourceLookupException(
          'provenance response names no valid owner',
        );
      }
      return owner;
    } on PublishedClipSourceLookupException {
      rethrow;
    } on Exception catch (error) {
      throw PublishedClipSourceLookupException('$error');
    } finally {
      client.close();
    }
  }

  /// The post [owner] published the file with SHA-256 [sha256] as, or null
  /// when there is none.
  ///
  /// The app uses the uploaded file's hash as the post's `d` tag, so the post
  /// is read at that address. A list of the owner's videos would miss a post
  /// edited long after its upload, which is when a creator may decline
  /// remixes.
  Future<VideoEvent?> _findPost(String owner, String sha256) async {
    for (final kind in _postKinds) {
      final video = await _videoAtAddress('$kind:$owner:$sha256');
      if (video != null) return video;
    }
    return null;
  }
}
