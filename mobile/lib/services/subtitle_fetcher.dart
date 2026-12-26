// ABOUTME: Shared subtitle fetch chain used by the display provider and the
// ABOUTME: editor's load path. Ordered fallback: embedded content → each
// ABOUTME: text-track ref (http or 39307 relay) → Blossom {sha256}/vtt.

import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:http/http.dart' as http;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/services/subtitle_service.dart';
import 'package:openvine/utils/sensitive_uri_for_logs.dart';
import 'package:unified_logger/unified_logger.dart';

/// Callback type for delaying between Blossom poll attempts.
typedef SubtitlePollDelay = Future<void> Function(Duration duration);

const _maxBlossomPollAttempts = 4;
const _maxBlossomPollWait = Duration(seconds: 15);
const _defaultBlossomRetryAfter = Duration(seconds: 3);

/// Source ordering for [fetchSubtitleCues].
enum SubtitleSourcePreference {
  /// Prefer embedded REST VTT before trying text-track refs.
  embeddedFirst,

  /// Prefer text-track refs before embedded REST VTT.
  refsFirst,
}

/// Why [fetchSubtitleCues] returned the cues it did.
///
/// Callers need this to tell "transcription is still running" apart from
/// "transcription finished and there was nothing to transcribe" — both yield
/// zero cues but mean opposite things to the user.
enum SubtitleFetchStatus {
  /// A source returned at least one cue.
  available,

  /// A source was reachable and served a subtitle track that holds no cues,
  /// e.g. a video with no speech. Transcription is done; there is nothing
  /// to show.
  empty,

  /// A source reported the track is still being generated (HTTP 202).
  processing,

  /// No source held a usable track: none was configured or reachable, or an
  /// editor load could not read one of the video's `text-track` refs.
  unavailable,
}

/// Which layer of the fallback chain produced a [SubtitleFetchResult].
enum SubtitleFetchSource {
  /// A verified machine-translated track from Blossom (`?lang=...`).
  translation,

  /// Embedded VTT content carried on the video payload (e.g. REST API).
  embedded,

  /// An explicit `text-track` reference (HTTP URL or Kind 39307 relay event).
  ref,

  /// Blossom automatic transcript (`https://media.divine.video/{sha256}/vtt`).
  autoTranscript,
}

/// Outcome of a subtitle fetch: the cues plus why they are what they are.
class SubtitleFetchResult {
  /// Creates a result with an explicit [status].
  const SubtitleFetchResult(
    this.status, {
    this.cues = const [],
    this.isMachineTranslated = false,
    this.isBurnedIn = false,
    this.ref,
    this.source,
  });

  /// Classifies a [body] a source served as a subtitle track:
  /// [SubtitleFetchStatus.available] when it holds cues, or
  /// [SubtitleFetchStatus.empty] when it is a track with none.
  ///
  /// Returns `null` when [body] is not WebVTT at all. An HTML error page or a
  /// JSON envelope served with HTTP 200 parses to zero cues just like a
  /// silent video's track does, and calling that `empty` would tell the
  /// creator no speech was detected when the fetch actually failed.
  static SubtitleFetchResult? fromBody(
    String body, {
    bool isMachineTranslated = false,
    SubtitleFetchSource? source,
  }) {
    if (!SubtitleService.isWebVtt(body)) return null;
    final cues = SubtitleService.parseVtt(body);
    final isBurnedIn = SubtitleService.isBurnedIn(body);
    return cues.isEmpty
        ? SubtitleFetchResult(
            SubtitleFetchStatus.empty,
            isBurnedIn: isBurnedIn,
            source: source,
          )
        : SubtitleFetchResult(
            SubtitleFetchStatus.available,
            cues: cues,
            isMachineTranslated: isMachineTranslated,
            isBurnedIn: isBurnedIn,
            source: source,
          );
  }

  /// Why the fetch ended the way it did.
  final SubtitleFetchStatus status;

  /// The resolved cues. Empty unless [status] is
  /// [SubtitleFetchStatus.available].
  final List<SubtitleCue> cues;

  /// True only for a response verified against the translation contract.
  final bool isMachineTranslated;

  /// Whether the video's picture shows the captions of this track as well.
  ///
  /// Without cues it is what a track said whose cues could not be used: one
  /// that holds none, or an embedded copy older than the video's tracks. The
  /// picture is the same for all of them.
  final bool isBurnedIn;

  /// The `text-track` reference that served [cues], or null when they came
  /// from embedded content or a generated track. It can be a fallback track
  /// in another language than the video's first one.
  final String? ref;

  /// Which layer of the fallback chain served [cues]. [fetchSubtitleCues]
  /// leaves it null unless [status] is [SubtitleFetchStatus.available].
  final SubtitleFetchSource? source;

  /// This result, as served by the `text-track` reference [ref].
  SubtitleFetchResult servedBy(String ref) => SubtitleFetchResult(
    status,
    cues: cues,
    isMachineTranslated: isMachineTranslated,
    isBurnedIn: isBurnedIn,
    ref: ref,
    source: SubtitleFetchSource.ref,
  );
}

Duration _parseRetryAfter(Map<String, String> headers) {
  final rawValue = headers['retry-after'];
  if (rawValue == null) return _defaultBlossomRetryAfter;

  final seconds = int.tryParse(rawValue.trim());
  if (seconds == null || seconds <= 0) return _defaultBlossomRetryAfter;

  return Duration(seconds: seconds);
}

bool _neverCancelled() => false;

Uri? _parseHttpSubtitleUrl(String ref) {
  if (ref.isEmpty) return null;

  final uri = Uri.tryParse(ref);
  if (uri == null) return null;
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  return uri;
}

String _decodeVtt(http.Response response) {
  // WebVTT is always UTF-8, even when the server omits the charset.
  return utf8.decode(response.bodyBytes, allowMalformed: true);
}

Future<SubtitleFetchResult?> _fetchHttp(
  http.Client client,
  Uri url, {
  required void Function(String message) warn,
}) async {
  final loggedUrl = redactUriStringForLogs(url.toString());
  try {
    final response = await client.get(url);
    if (response.statusCode == 200) {
      final track = SubtitleFetchResult.fromBody(_decodeVtt(response));
      if (track == null) warn('Direct VTT at $loggedUrl is not WebVTT');
      return track;
    }
    // Saved refs can point at the same generator Blossom fronts, so a direct
    // ref answers 202 while transcription runs. Report it rather than poll:
    // the retry-after contract belongs to the Blossom path.
    if (response.statusCode == 202) {
      return const SubtitleFetchResult(SubtitleFetchStatus.processing);
    }
    warn('Direct VTT fetch for $loggedUrl answered ${response.statusCode}');
  } catch (e) {
    warn('Direct VTT fetch failed for $loggedUrl: $e');
  }
  return null;
}

typedef _RelayCoordinate = ({int kind, String pubkey, String dTag});

_RelayCoordinate? _parseRelayRef(String ref) {
  final parts = ref.split(':');
  if (parts.length < 3) return null;

  final kind = int.tryParse(parts[0]);
  if (kind == null) return null;

  final pubkey = parts[1];
  // d-tag may contain colons (e.g. "subtitles:my-vine-id")
  final dTag = parts.sublist(2).join(':');
  return (kind: kind, pubkey: pubkey, dTag: dTag);
}

/// `isComplete` is false when the read did not finish or its event held no
/// WebVTT: either way the ref may hold a track this read could not show.
typedef _RelayFetchOutcome = ({SubtitleFetchResult? result, bool isComplete});

/// Reads [ref]'s subtitle event for playback: the newest version among the
/// events the read returned, cached ones included, even if a relay was silent.
Future<SubtitleFetchResult?> _fetchRelay(
  NostrClient nostrClient,
  _RelayCoordinate coordinate,
  String ref, {
  required void Function(String message) warn,
}) async {
  // No `limit`: on a one-filter read the client keeps only the newest
  // `created_at`, which would drop a same-second rival before the lowest-id
  // tie-break below.
  final read = await nostrClient.readEvents(
    [
      Filter(
        kinds: [coordinate.kind],
        authors: [coordinate.pubkey],
        d: [coordinate.dTag],
      ),
    ],
    tempRelays: const [AppConstants.defaultRelayUrl],
  );
  if (read.events.isEmpty) return null;
  final newest = read.events.reduce((a, b) {
    if (b.createdAt != a.createdAt) {
      return b.createdAt > a.createdAt ? b : a;
    }
    return b.id.compareTo(a.id) < 0 ? b : a;
  });
  return _relayTrack(newest.content, ref, warn: warn);
}

/// Reads [ref]'s subtitle event for the editor through
/// [NostrClient.readCurrentVersion]: uncached, answered by every relay, and
/// retried once on fresh connections.
Future<_RelayFetchOutcome> _readCurrentRelayTrack(
  NostrClient nostrClient,
  _RelayCoordinate coordinate,
  String ref, {
  required void Function(String message) warn,
}) async {
  final current = await nostrClient.readCurrentVersion(
    kind: coordinate.kind,
    pubkey: coordinate.pubkey,
    dTag: coordinate.dTag,
    extraRelays: const [AppConstants.defaultRelayUrl],
  );
  switch (current) {
    case CurrentVersionFound(:final event):
      final track = _relayTrack(event.content, ref, warn: warn);
      return (result: track, isComplete: track != null);
    case CurrentVersionAbsent():
      return (result: null, isComplete: true);
    case CurrentVersionFailed():
      warn('Could not read the current relay VTT for $ref');
      return (result: null, isComplete: false);
  }
}

SubtitleFetchResult? _relayTrack(
  String content,
  String ref, {
  required void Function(String message) warn,
}) {
  final track = SubtitleFetchResult.fromBody(content);
  if (track == null) {
    warn('Relay VTT event for $ref did not contain valid WebVTT');
  }
  return track;
}

Future<SubtitleFetchResult?> _fetchBlossom({
  required http.Client client,
  required SubtitlePollDelay delay,
  required Uri vttUrl,
  required bool Function() isCancelled,
}) async {
  var waited = Duration.zero;

  for (var attempt = 0; attempt < _maxBlossomPollAttempts; attempt++) {
    final response = await client.get(vttUrl);

    if (response.statusCode == 200) {
      return SubtitleFetchResult.fromBody(
        _decodeVtt(response),
        source: SubtitleFetchSource.autoTranscript,
      );
    }

    if (response.statusCode == 202) {
      const stillProcessing = SubtitleFetchResult(
        SubtitleFetchStatus.processing,
      );
      if (attempt == _maxBlossomPollAttempts - 1) return stillProcessing;

      final retryAfter = _parseRetryAfter(response.headers);
      if (waited + retryAfter > _maxBlossomPollWait) return stillProcessing;

      waited += retryAfter;
      await delay(retryAfter);
      if (isCancelled()) return null;
      continue;
    }

    return null;
  }

  return null;
}

Future<SubtitleFetchResult?> _fetchTranslation({
  required http.Client client,
  required String sha256,
  required String lang,
  required void Function(String message) warn,
}) async {
  final url = Uri.parse('https://media.divine.video/$sha256/vtt')
      .replace(queryParameters: {'lang': lang});
  try {
    final response = await client.get(url).timeout(const Duration(seconds: 5));
    if (response.statusCode != 200 ||
        response.headers['x-divine-machine-translated'] != 'true' ||
        response.headers['content-language']?.toLowerCase() !=
            lang.toLowerCase()) {
      return null;
    }
    return SubtitleFetchResult.fromBody(
      _decodeVtt(response),
      isMachineTranslated: true,
      source: SubtitleFetchSource.translation,
    );
  } on Object catch (error) {
    warn('Translated VTT fetch failed for $sha256: $error');
    return null;
  }
}

String? _refContentHash(String? ref) {
  if (ref == null) return null;
  final segments = Uri.tryParse(ref)?.pathSegments ?? const <String>[];
  final name = segments.isEmpty ? '' : segments.last.split('.').first;
  return _contentHash.hasMatch(name) ? name.toLowerCase() : null;
}

/// Whether [embedded] captions are the file [primaryRef] names.
///
/// A Blossom ref names its file by SHA-256. The embedded copy can still
/// contain earlier captions after the video is republished (#11250), so a
/// mismatch makes readers try the file first. A ref that names no hash
/// counts as matching.
bool embeddedCaptionsMatchRef(String embedded, String? primaryRef) {
  final expectedHash = _refContentHash(primaryRef);
  if (expectedHash == null) return true;
  return crypto.sha256.convert(utf8.encode(embedded)).toString() ==
      expectedHash;
}

final _contentHash = RegExp(r'^[0-9a-fA-F]{64}$');

/// Resolves subtitle cues with ordered fallback.
///
/// When [lang] and [sha256] are supplied, try a verified translation first.
/// A pending, failed, or unmarked response immediately falls back to the
/// original chain; translation requests never poll or replace creator captions
/// with an unmarked server transcript.
///
/// Original strategy (first source with cues wins): embedded content, then
/// HTTP/relay refs, then the plain Blossom URL with bounded transcription
/// polling. Embedded content goes after the refs when its hash differs from the
/// first ref's file hash ([embeddedCaptionsMatchRef]), or when
/// [sourcePreference] places refs first for the editor.
///
/// Pass `false` for [allowAutoTranscriptFallback] from the subtitle editor
/// (#9003). A video with `text-track` refs then never falls back to the
/// automatic transcript at `https://media.divine.video/{sha256}/vtt`, its relay
/// refs are read through [NostrClient.readCurrentVersion], and embedded content
/// is used only when it matches the first ref's hash, or that ref names no hash
/// and every ref read finished. Videos with no explicit `text-track` refs still
/// load the automatic transcript for editing.
///
/// A source that resolves to zero cues does not end the chain — the next
/// source still gets a turn. When no source yields cues, the returned status
/// says why: [SubtitleFetchStatus.processing] if any source reported the track
/// is still being generated, [SubtitleFetchStatus.empty] if a track was served
/// but held no cues and no editor ref read failed, otherwise
/// [SubtitleFetchStatus.unavailable].
///
/// Only a body carrying the WebVTT signature counts as a served track — see
/// [SubtitleFetchResult.fromBody].
///
/// [isCancelled] reports that the caller no longer wants the result: its
/// provider was disposed or rebuilt. An account switch disposes the container
/// that owns [httpClient], and closing that client fails an in-flight request.
/// Once cancelled the chain stops trying sources and polling, and records a
/// failure at debug level rather than as a warning, since nobody is waiting on
/// the subtitles (#10290).
Future<SubtitleFetchResult> fetchSubtitleCues({
  required http.Client httpClient,
  required NostrClient? nostrClient,
  required SubtitlePollDelay delay,
  String? textTrackContent,
  List<String> textTrackRefs = const [],
  String? sha256,
  String? lang,
  SubtitleSourcePreference sourcePreference =
      SubtitleSourcePreference.embeddedFirst,
  bool allowAutoTranscriptFallback = true,
  bool Function() isCancelled = _neverCancelled,
}) async {
  const cancelled = SubtitleFetchResult(SubtitleFetchStatus.unavailable);
  void warn(String message) {
    if (isCancelled()) {
      Log.debug(
        '$message (nothing was waiting for it any more)',
        name: 'fetchSubtitleCues',
        category: LogCategory.video,
      );
      return;
    }
    Log.warning(
      message,
      name: 'fetchSubtitleCues',
      category: LogCategory.video,
    );
  }

  if (lang != null && lang.isNotEmpty && sha256 != null && sha256.isNotEmpty) {
    final translated = await _fetchTranslation(
      client: httpClient,
      sha256: sha256,
      lang: lang,
      warn: warn,
    );
    if (translated?.status == SubtitleFetchStatus.available) return translated!;
  }

  var sawProcessing = false;
  var sawEmpty = false;
  var sawIncompleteRefRead = false;
  var sawBurnedInMark = false;

  // Returns the result only when it carries cues; otherwise records why this
  // source came up short so the chain can continue and still explain itself.
  SubtitleFetchResult? accept(SubtitleFetchResult? result) {
    if (result?.isBurnedIn ?? false) sawBurnedInMark = true;
    switch (result?.status) {
      case SubtitleFetchStatus.available:
        return result;
      case SubtitleFetchStatus.processing:
        sawProcessing = true;
      case SubtitleFetchStatus.empty:
        sawEmpty = true;
      case SubtitleFetchStatus.unavailable:
      case null:
        break;
    }
    return null;
  }

  SubtitleFetchResult? embedded() {
    if (textTrackContent == null || textTrackContent.isEmpty) return null;
    return SubtitleFetchResult.fromBody(
      textTrackContent,
      source: SubtitleFetchSource.embedded,
    );
  }

  final nonEmptyRefs = [
    for (final ref in textTrackRefs)
      if (ref.isNotEmpty) ref,
  ];
  final hasRefs = nonEmptyRefs.isNotEmpty;
  final primaryRefHash = _refContentHash(nonEmptyRefs.firstOrNull);
  final embeddedMatchesPrimaryHash =
      textTrackContent != null &&
      textTrackContent.isNotEmpty &&
      primaryRefHash != null &&
      crypto.sha256.convert(utf8.encode(textTrackContent)).toString() ==
          primaryRefHash;
  final embeddedIsCurrent =
      textTrackContent == null ||
      primaryRefHash == null ||
      embeddedMatchesPrimaryHash;

  if (sourcePreference == SubtitleSourcePreference.embeddedFirst &&
      embeddedIsCurrent &&
      (allowAutoTranscriptFallback || !hasRefs || embeddedMatchesPrimaryHash)) {
    final cues = accept(embedded());
    if (cues != null) return cues;
  }

  final requireCompleteRefRead = !allowAutoTranscriptFallback;
  for (final ref in nonEmptyRefs) {
    if (isCancelled()) return cancelled;
    final httpUrl = _parseHttpSubtitleUrl(ref);
    if (httpUrl != null) {
      final fetched = await _fetchHttp(httpClient, httpUrl, warn: warn);
      if (requireCompleteRefRead && fetched == null) {
        sawIncompleteRefRead = true;
      }
      final cues = accept(fetched);
      if (cues != null) return cues.servedBy(ref);
      continue;
    }

    final coordinate = _parseRelayRef(ref);
    if (coordinate == null) {
      warn('Skipping unrecognised text-track ref $ref');
      continue;
    }

    if (nostrClient != null) {
      try {
        final SubtitleFetchResult? served;
        if (requireCompleteRefRead) {
          final outcome = await _readCurrentRelayTrack(
            nostrClient,
            coordinate,
            ref,
            warn: warn,
          );
          if (!outcome.isComplete) sawIncompleteRefRead = true;
          served = outcome.result;
        } else {
          served = await _fetchRelay(nostrClient, coordinate, ref, warn: warn);
        }
        final cues = accept(served);
        if (cues != null) return cues.servedBy(ref);
      } catch (e) {
        if (requireCompleteRefRead) {
          sawIncompleteRefRead = true;
        }
        warn('Relay VTT fetch failed for $ref: $e');
      }
    } else if (requireCompleteRefRead) {
      sawIncompleteRefRead = true;
    }
  }

  final canUseEmbeddedAfterRefs = allowAutoTranscriptFallback
      ? sourcePreference == SubtitleSourcePreference.refsFirst ||
            !embeddedIsCurrent
      : embeddedIsCurrent &&
            (!sawIncompleteRefRead || embeddedMatchesPrimaryHash);
  if (canUseEmbeddedAfterRefs) {
    final cues = accept(embedded());
    if (cues != null) return cues;
  }

  if (isCancelled()) return cancelled;
  final canUseAutoTranscript = allowAutoTranscriptFallback || !hasRefs;
  if (canUseAutoTranscript && sha256 != null && sha256.isNotEmpty) {
    final vttUrl = Uri.parse('https://media.divine.video/$sha256/vtt');
    try {
      final cues = accept(
        await _fetchBlossom(
          client: httpClient,
          delay: delay,
          vttUrl: vttUrl,
          isCancelled: isCancelled,
        ),
      );
      if (cues != null) return cues;
    } catch (e) {
      warn('Blossom VTT fetch failed for $sha256: $e');
    }
  }

  return SubtitleFetchResult(
    sawProcessing
        ? SubtitleFetchStatus.processing
        : sawEmpty && !sawIncompleteRefRead
        ? SubtitleFetchStatus.empty
        : SubtitleFetchStatus.unavailable,
    isBurnedIn: sawBurnedInMark || (embedded()?.isBurnedIn ?? false),
  );
}
