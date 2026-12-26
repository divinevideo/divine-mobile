// ABOUTME: AudioEvent model for NIP-94 Kind 1063 audio file
// ABOUTME: metadata events. Used for audio reuse feature -
// ABOUTME: parsing audio shared for use in other videos

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';
import 'package:models/src/audio_reuse_policy.dart';
import 'package:models/src/equalizer_settings.dart';
import 'package:models/src/moved_bundled_sounds.dart';
import 'package:models/src/nostr_hex_utils.dart';
import 'package:models/src/sound_search_terms.dart';
import 'package:models/src/video_event.dart';
import 'package:models/src/vine_sound.dart';
import 'package:models/src/voice_effect.dart';
import 'package:nostr_sdk/event.dart';
import 'package:text_sanitizer/text_sanitizer.dart';

/// Kind number for audio file metadata events (NIP-94)
const int audioEventKind = 1063;

/// The least audio a sound the app no longer ships keeps after its start
/// offset once it plays the published copy: as much as the timing editor
/// leaves after the latest start it offers.
const Duration _minAudioAfterMovedStart = Duration(milliseconds: 500);

/// The kind of underlying media source backing an [AudioEvent].
///
/// Used to pick the correct loading strategy: a bundled [asset], an
/// on-disk [file] (imported audio), or a remote [network] URL.
enum AudioSourceKind {
  /// Bundled app asset. The resolved path is the bare asset path, with the
  /// `asset://` scheme stripped.
  asset,

  /// Local file on disk (imported audio).
  file,

  /// Remote `http`/`https` URL.
  network,
}

/// Represents an audio file metadata event (Kind 1063)
/// for the audio reuse feature.
///
/// Published when a user opts in to make their audio available for reuse.
/// Contains metadata about the audio file including URL, MIME type, duration,
/// and a reference to the source video (Kind 34236).
///
/// See NIP-94 for the full file metadata specification.
@immutable
class AudioEvent {
  /// Creates a new AudioEvent, normalizing its display text to well-formed
  /// UTF-16.
  ///
  /// Kind 1063 tags are remote text that reaches layout verbatim — the sound
  /// detail screen and the public-credit editor render [title], [source],
  /// [creatorName] and [licenseName] as plain `Text`, and [publicTags] as
  /// chips. Flutter's paragraph builder throws `Invalid argument(s): string
  /// is not well-formed UTF-16` on a lone surrogate, so this constructor is
  /// the display boundary, matching `UserProfile` and `VideoEvent`. Every
  /// factory below funnels through it, so a poisoned tag is repaired once at
  /// the point the event becomes a typed model rather than at each widget.
  ///
  /// [url], [proxyId], [sha256], [mimeType] and the id/reference fields are
  /// left untouched: they select a playback source or address an event, never
  /// reach text layout, and rewriting a code unit inside one would change
  /// which file is resolved.
  AudioEvent({
    required this.id,
    required this.pubkey,
    required this.createdAt,
    this.url,
    this.mimeType,
    this.sha256,
    this.fileSize,
    this.duration,
    String? title,
    String? description,
    String? source,
    this.sourceVideoReference,
    this.sourceVideoRelay,
    this.externalSource,
    this.imageUrl,
    this.blurhash,
    this.divineSoundId,
    this.linkedEventId,
    String? creatorName,
    this.creatorPubkey,
    this.creatorUrl,
    String? licenseName,
    this.licenseUrl,
    this.sourceUrl,
    List<String> publicTags = const [],
    this.proxyId,
    this.proxyProtocol,
    this.startOffset = Duration.zero,
    this.volume = 1.0,
    this.startTime = Duration.zero,
    this.endTime,
    this.anchorClipId,
    this.fadeInDuration = Duration.zero,
    this.fadeOutDuration = Duration.zero,
    this.playbackSpeed = 1.0,
    this.speedRampMap,
    this.voiceEffect = VoiceEffect.none,
    this.noiseReduction = false,
    this.equalizer = EqualizerSettings.none,
    this.ducksUnderVoiceOver = false,
    this.duckingVolume = defaultDuckingVolume,
    this.originalUrl,
    this.originalMimeType,
    this.allowsReuse = true,
    this.hasExplicitReuseConsent = false,
    this.requiresCurrentReuseVerification = false,
  }) : assert(
         playbackSpeed > 0 && playbackSpeed < double.infinity,
         'playbackSpeed must be finite and greater than 0',
       ),
       assert(
         speedRampMap == null || playbackSpeed == 1,
         'Set either playbackSpeed or speedRampMap, not both',
       ),
       assert(
         duckingVolume >= 0 && duckingVolume <= 1,
         'duckingVolume must be between 0 and 1',
       ),
       title = sanitizeUtf16OrNull(title),
       description = sanitizeUtf16OrNull(description),
       source = sanitizeUtf16OrNull(source),
       creatorName = sanitizeUtf16OrNull(creatorName),
       licenseName = sanitizeUtf16OrNull(licenseName),
       publicTags = sanitizeUtf16List(publicTags);

  /// Parse an AudioEvent from a Nostr Event.
  ///
  /// Throws [ArgumentError] if the event is not Kind 1063.
  /// Follows Postel's law: be liberal in what you accept from others.
  factory AudioEvent.fromNostrEvent(Event event) {
    if (event.kind != audioEventKind) {
      throw ArgumentError(
        'Event must be Kind $audioEventKind (audio file metadata), '
        'got Kind ${event.kind}',
      );
    }

    String? url;
    String? mimeType;
    String? sha256;
    int? fileSize;
    double? duration;
    String? title;
    String? source;
    String? sourceVideoReference;
    String? sourceVideoRelay;
    String? imageUrl;
    String? thumbUrl;
    String? blurhash;
    String? divineSoundId;
    String? creatorName;
    String? creatorPubkey;
    String? creatorUrl;
    String? licenseName;
    String? licenseUrl;
    final publicTags = <String>[];
    String? proxyId;
    String? proxyProtocol;
    var allowsReuse = false;
    var hasExplicitReuseConsent = false;

    // Parse tags according to NIP-94
    for (final tagRaw in event.tags) {
      if (tagRaw.isEmpty) continue;

      final tag = tagRaw.map((e) => e).toList();
      final tagName = tag[0];
      final tagValue = tag.length > 1 ? tag[1] : '';

      switch (tagName) {
        case 'url':
          url = tagValue.isNotEmpty ? tagValue : null;
        case 'm':
          mimeType = tagValue.isNotEmpty ? tagValue : null;
        case 'x':
          sha256 = tagValue.isNotEmpty ? tagValue : null;
        case 'size':
          fileSize = int.tryParse(tagValue);
        case 'duration':
          duration = double.tryParse(tagValue);
        case 'title':
          title = tagValue.isNotEmpty ? tagValue : null;
        case 'source':
          source = tagValue.isNotEmpty ? tagValue : null;
        case 'image':
          imageUrl = tagValue.isNotEmpty ? tagValue : null;
        case 'thumb':
          thumbUrl = tagValue.isNotEmpty ? tagValue : null;
        case 'blurhash':
          blurhash = tagValue.isNotEmpty ? tagValue : null;
        case divineSoundTag:
          divineSoundId = tagValue.isNotEmpty ? tagValue : null;
        case 'allow_audio_reuse':
          hasExplicitReuseConsent = true;
          allowsReuse =
              ReuseConsent.fromMarker(tagValue) == ReuseConsent.granted;
        case 'creator':
          creatorName = tagValue.isNotEmpty ? tagValue : null;
        case 'p':
          creatorPubkey ??= tagValue.isNotEmpty ? tagValue : null;
        case 'creator_url':
          creatorUrl = tagValue.isNotEmpty ? tagValue : null;
        case 'license':
          licenseName = tagValue.isNotEmpty ? tagValue : null;
        case 'license_url':
          licenseUrl = tagValue.isNotEmpty ? tagValue : null;
        case 't':
          if (tagValue.trim().isNotEmpty) {
            publicTags.add(tagValue.trim());
          }
        case 'proxy':
          if (tagValue.isNotEmpty && tag.length > 2 && tag[2].isNotEmpty) {
            proxyId = tagValue;
            proxyProtocol = tag[2];
          }
        case 'a':
          // Addressable reference to source video: "34236:<pubkey>:<d-tag>"
          sourceVideoReference = tagValue.isNotEmpty ? tagValue : null;
          // Optional relay hint is the third element
          if (tag.length > 2 && tag[2].isNotEmpty) {
            sourceVideoRelay = tag[2];
          }
      }
    }

    return AudioEvent(
      id: event.id,
      pubkey: event.pubkey,
      createdAt: event.createdAt,
      url: url,
      mimeType: mimeType,
      sha256: sha256,
      fileSize: fileSize,
      duration: duration,
      title: title,
      description: event.content,
      source: source,
      sourceVideoReference: sourceVideoReference,
      sourceVideoRelay: sourceVideoRelay,
      imageUrl: imageUrl ?? thumbUrl,
      blurhash: blurhash,
      divineSoundId: divineSoundId,
      creatorName: creatorName,
      creatorPubkey: creatorPubkey,
      creatorUrl: creatorUrl,
      licenseName: licenseName,
      licenseUrl: licenseUrl,
      publicTags: _normalizedStringList(publicTags),
      proxyId: proxyId,
      proxyProtocol: proxyProtocol,
      allowsReuse: allowsReuse,
      hasExplicitReuseConsent: hasExplicitReuseConsent,
    );
  }

  /// Create an AudioEvent from a bundled VineSound asset.
  ///
  /// Uses a special `asset://` URL scheme to indicate this is a bundled sound.
  /// The ID is prefixed with [bundledMarker] to distinguish from Nostr events.
  /// A sound the app no longer ships as a file ([movedBundledSounds]) keeps
  /// that id and plays its published copy instead, tied to the event that
  /// publishes it through [linkedEventId].
  ///
  /// Usage:
  /// ```dart
  /// final audioEvent = AudioEvent.fromBundledSound(vineSound);
  /// if (audioEvent.isBundled) {
  ///   // Play from assets
  /// }
  /// ```
  factory AudioEvent.fromBundledSound(VineSound sound, {int index = 0}) {
    String? source;
    if (sound.artist != null) {
      source =
          sound.sourceUrl != null && sound.sourceUrl!.contains('freesound.org')
          ? '${sound.artist} via Freesound'
          : sound.artist;
    }
    final assetPath = sound.assetPath;
    final moved = assetPath == null ? movedBundledSounds[sound.id] : null;

    return AudioEvent(
      id: '${bundledMarker}_${sound.id}',
      pubkey: bundledMarker, // Indicates this is not from a Nostr user
      createdAt: index, // List position as recency proxy
      url: assetPath != null ? 'asset://$assetPath' : moved?.url,
      mimeType: moved?.mimeType ?? 'audio/mpeg',
      linkedEventId: moved?.eventId,
      duration: sound.durationInSeconds,
      title: sound.title,
      source: source,
      // Only a licence with a link names one; the manifest marks the rest
      // `unknown` or leaves them out.
      licenseName: sound.licenseUrl == null ? null : sound.license,
      licenseUrl: sound.licenseUrl,
      sourceUrl: sound.sourceUrl,
    );
  }

  /// Create a synthetic AudioEvent from a video's audio track.
  ///
  /// Uses the video URL as the audio source. The audio player can extract
  /// the audio track from video files. The ID is prefixed with `video_`
  /// to distinguish from real Kind 1063 events.
  ///
  /// Classics use their original title/caption as a recognizable sound name.
  /// Other videos retain the localized original-sound fallback.
  factory AudioEvent.fromVideoOriginalSound(
    VideoEvent video, {
    String? creatorName,
  }) {
    final reuseTerms = originalSoundReuseTerms(video);
    final isClassic = video.isVerifiedArchive || video.isOriginalVine;
    final classicTitle = video.displayTitle?.trim();
    // Importer statistics are metadata, not part of the original caption.
    final classicCaption = video.displayContent
        .split(RegExp('^Original stats:', multiLine: true))
        .first
        .trim();
    final title = isClassic
        ? (classicTitle != null &&
                  classicTitle.isNotEmpty &&
                  classicTitle != 'Vine video'
              ? classicTitle
              : classicCaption.isNotEmpty
              ? classicCaption
              : null)
        : null;
    return AudioEvent(
      id: 'video_${video.id}',
      pubkey: video.pubkey,
      createdAt: video.createdAt,
      url: video.videoUrl,
      sha256: video.sha256,
      duration: video.duration?.toDouble(),
      title:
          title ??
          (creatorName == null ? null : 'Original sound - $creatorName'),
      description: isClassic ? video.displayContent : null,
      creatorName: isClassic ? creatorName : null,
      source: 'Original Sound',
      sourceVideoReference: video.addressableId,
      allowsReuse: reuseTerms ?? false,
      hasExplicitReuseConsent:
          video.audioReuseConsent == AudioReuseConsent.granted ||
          video.audioReuseConsent == AudioReuseConsent.declined,
      requiresCurrentReuseVerification:
          reuseTerms == true &&
          video.audioReuseConsent == AudioReuseConsent.unspecified,
    );
  }

  /// Create a draft-local AudioEvent for an imported audio file.
  factory AudioEvent.fromLocalImport({
    required String id,
    required String filePath,
    required int createdAt,
    required String title,
    required String mimeType,
    double? duration,
  }) {
    return AudioEvent(
      id: id,
      pubkey: localImportMarker,
      createdAt: createdAt,
      url: filePath,
      mimeType: mimeType,
      duration: duration,
      title: title,
      source: 'Imported audio',
    );
  }

  /// Deserialize from JSON for draft restoration.
  ///
  /// A bundled sound the app no longer ships as a file
  /// ([movedBundledSounds]) is read playing its published copy, since the
  /// `asset://` address a draft or saved sound stored for it no longer loads.
  factory AudioEvent.fromJson(Map<String, dynamic> json) {
    final event = AudioEvent(
      id: json['id'] as String,
      pubkey: json['pubkey'] as String,
      createdAt: json['createdAt'] as int,
      url: json['url'] as String?,
      mimeType: json['mimeType'] as String?,
      sha256: json['sha256'] as String?,
      fileSize: json['fileSize'] as int?,
      duration: json['duration'] as double?,
      title: json['title'] as String?,
      description: json['description'] as String?,
      source: json['source'] as String?,
      sourceVideoReference: json['sourceVideoReference'] as String?,
      sourceVideoRelay: json['sourceVideoRelay'] as String?,
      externalSource: _parseExternalSource(json['externalSource']),
      imageUrl: json['imageUrl'] as String?,
      blurhash: json['blurhash'] as String?,
      divineSoundId: json['divineSoundId'] as String?,
      linkedEventId: json['linkedEventId'] as String?,
      creatorName: json['creatorName'] as String?,
      creatorPubkey: json['creatorPubkey'] as String?,
      creatorUrl: json['creatorUrl'] as String?,
      licenseName: json['licenseName'] as String?,
      licenseUrl: json['licenseUrl'] as String?,
      sourceUrl: json['sourceUrl'] as String?,
      publicTags: _normalizedStringList(json['publicTags']),
      proxyId: json['proxyId'] as String?,
      proxyProtocol: json['proxyProtocol'] as String?,
      startOffset: json['startOffsetMs'] != null
          ? Duration(milliseconds: json['startOffsetMs'] as int)
          : Duration.zero,
      volume: (json['volume'] as num?)?.toDouble() ?? 1.0,
      startTime: json['startTimeMs'] != null
          ? Duration(milliseconds: json['startTimeMs'] as int)
          : Duration.zero,
      endTime: json['endTimeMs'] != null
          ? Duration(milliseconds: json['endTimeMs'] as int)
          : null,
      anchorClipId: json['anchorClipId'] as String?,
      fadeInDuration: Duration(
        milliseconds: (json['fadeInMs'] as num?)?.toInt() ?? 0,
      ),
      fadeOutDuration: Duration(
        milliseconds: (json['fadeOutMs'] as num?)?.toInt() ?? 0,
      ),
      playbackSpeed: switch ((json['playbackSpeed'] as num?)?.toDouble()) {
        // A ramp replaces the speed; a draft never stores both.
        _ when json['speedRamp'] is Map => 1.0,
        final double speed when speed > 0 && speed.isFinite => speed,
        _ => 1.0,
      },
      speedRampMap: switch (json['speedRamp']) {
        final Map<dynamic, dynamic> ramp => Map<String, dynamic>.from(ramp),
        _ => null,
      },
      voiceEffect: switch (json['voiceEffect']) {
        final Map<dynamic, dynamic> effect => VoiceEffect.fromJson(
          Map<String, dynamic>.from(effect),
        ),
        _ => VoiceEffect.none,
      },
      noiseReduction: json['noiseReduction'] as bool? ?? false,
      equalizer: switch (json['equalizer']) {
        final Map<dynamic, dynamic> equalizer => EqualizerSettings.fromJson(
          Map<String, dynamic>.from(equalizer),
        ),
        _ => EqualizerSettings.none,
      },
      ducksUnderVoiceOver: json['duck'] as bool? ?? false,
      duckingVolume: switch ((json['duckVolume'] as num?)?.toDouble()) {
        final double volume when volume >= 0 && volume <= 1 => volume,
        _ => defaultDuckingVolume,
      },
      originalUrl: json['originalUrl'] as String?,
      originalMimeType: json['originalMimeType'] as String?,
      // Persisted events without a terms field predate the reuse policy.
      // Treat them as unknown and let the source-video resolver decide;
      // archive compatibility is a provisional Divine policy grant, not an
      // affirmative creator-consent record, and must be verified again.
      allowsReuse: json['allowsReuse'] as bool? ?? false,
      hasExplicitReuseConsent:
          json['hasExplicitReuseConsent'] as bool? ?? false,
      requiresCurrentReuseVerification:
          json['requiresCurrentReuseVerification'] as bool? ?? false,
    );
    return event._withMovedBundledSource();
  }

  /// This sound playing its published copy when it is a bundled sound the app
  /// no longer ships as a file ([movedBundledSounds]) and names any other
  /// source: the asset, or a web address that is not the copy; otherwise this
  /// sound unchanged.
  ///
  /// Only the sources change: such a [url], or the [originalUrl] a voice
  /// effect's processed copy was made from. A processed copy itself is
  /// a local file and keeps playing, with its own [duration]. A moved [url]
  /// takes the published copy's [duration], which is shorter where edge
  /// silence was trimmed, so a [startOffset] past the copy's latest start is
  /// pulled back to it ([_minAudioAfterMovedStart]). Otherwise the timing
  /// stays as the user set it, though the copy can start a little earlier.
  AudioEvent _withMovedBundledSource() {
    final moved = _movedCopy;
    if (moved == null) return this;
    // A bundled sound plays only what Divine publishes for it, so a web
    // address other than its copy moves too.
    bool moves(String? address) =>
        address != null &&
        (address.startsWith('asset://') ||
            (_isWebAddress(address) && address != moved.url));
    final movesUrl = moves(url);
    final movesOriginal = moves(originalUrl);
    if (!movesUrl && !movesOriginal) return this;
    final latestStart = moved.duration - _minAudioAfterMovedStart;
    return copyWith(
      url: movesUrl ? moved.url : null,
      mimeType: movesUrl ? moved.mimeType : null,
      duration: movesUrl ? moved.durationMs / 1000 : null,
      startOffset: movesUrl && startOffset > latestStart
          ? (latestStart.isNegative ? Duration.zero : latestStart)
          : null,
      originalUrl: movesOriginal ? moved.url : null,
      originalMimeType: movesOriginal ? moved.mimeType : null,
      linkedEventId: linkedEventId ?? moved.eventId,
    );
  }

  /// The published copy a bundled sound the app no longer ships as a file
  /// plays ([movedBundledSounds]), or `null` for any other sound.
  MovedBundledSound? get _movedCopy {
    if (!isBundled) return null;
    final pageId = soundPageId;
    if (pageId == null) return null;
    return movedBundledSounds[pageId.substring('${bundledMarker}_'.length)];
  }

  /// Whether [address] is an `http` or `https` address with a host.
  static bool _isWebAddress(String address) {
    final uri = Uri.tryParse(address);
    return uri != null &&
        (uri.isScheme('https') || uri.isScheme('http')) &&
        uri.host.isNotEmpty;
  }

  /// Marker for bundled sounds to distinguish from Nostr events.
  /// Used as ID prefix (with underscore) and as pubkey value.
  static const bundledMarker = 'bundled';

  /// The title a video's sound is published under when its creator shares it
  /// without naming it.
  ///
  /// Deliberately not localized: it is event data, read by every viewer
  /// whatever their own locale.
  static const originalSoundTitle = 'Original sound';

  /// Opens the line of a sound's [description] that names what was changed
  /// from the original recording before the sound was shared:
  /// `Edited: loudness normalized`. Divine's imported sound library writes
  /// it, in English like the rest of the event.
  static const editedLinePrefix = 'Edited: ';

  /// The line of a sound's [description] saying it is a shortened cut of a
  /// longer recording.
  static const excerptLine = 'Excerpt of the original recording';

  /// The tag naming, on an event Divine publishes for one of the sounds the
  /// app ships, that sound's manifest id: `['divine_sound', 'wednesday']`.
  static const divineSoundTag = 'divine_sound';

  /// Marker for draft-local imported audio.
  static const localImportMarker = 'local_import';

  /// Id prefix shared by every voice-over take, a [localImportMarker] file
  /// the user recorded over the video; see [isVoiceOver].
  static const voiceOverIdPrefix = '${localImportMarker}_voice_over';

  /// Marker for audio the editor extracted from one of a draft's own clips.
  ///
  /// Deliberately not [localImportMarker]: an extracted track is the video's
  /// own sound rather than material the user brought in, so it must stay out
  /// of the reuse-consent and attribution paths that key on
  /// [isLocalImport]. It is still a draft-local file, which [localFilePath]
  /// and [isDraftLocalAudio] cover.
  static const localExtractedMarker = 'local_extracted';

  /// Marker for sounds resolved from server-side external provider search.
  static const externalProviderMarker = 'external_provider';

  /// Whether this audio is derived from a video's original sound.
  bool get isOriginalSound => id.startsWith('video_');

  /// The id this sound's page opens it by, without the suffixes the editor
  /// adds to a timeline track's id (`-<ms>` when placed, `_copy_<n>` when
  /// duplicated, `_fx<µs>` when given a voice effect, in any order):
  /// `bundled_<id>` for a sound from Divine's library, or the event id of a
  /// sound published on Nostr.
  ///
  /// `null` for a sound no page can find by id: a video's original sound,
  /// an imported file, or a sound from an external provider, which only get
  /// an event once the video using them is published.
  String? get soundPageId {
    if (isBundled) {
      return RegExp(
        '^(${bundledMarker}_[a-z0-9_]+?)(?:-\\d+|_copy_\\d+|_fx\\d+)*\$',
      ).firstMatch(id)?.group(1);
    }
    if (isOriginalSound || isLocalImport || isExternalProviderSound) {
      return null;
    }
    return attributionEventId;
  }

  /// The Nostr event id a reusing video should reference in its
  /// `["e", <id>, <relay>, "audio"]` attribution tag, or `null` when this
  /// audio has no referenceable Nostr event (bundled sounds, or imported
  /// audio that hasn't been published yet). A bundled sound Divine also
  /// published answers with its [linkedEventId].
  ///
  /// Resolves two id shapes on top of a plain Kind 1063 event id:
  /// * a reused *original sound*, whose [id] is `video_<eventId>` — the source
  ///   Kind 34236 video's own event id (see
  ///   [AudioEvent.fromVideoOriginalSound]); and
  /// * an editor timeline track, whose id carries a trailing `-<timestamp>`
  ///   uniqueness suffix (and, after a duplicate/split, one or more
  ///   `_copy_<micros>` suffixes) so the same sound can appear on the
  ///   timeline more than once.
  ///
  /// Without this the `video_` prefix / timeline suffix make the id fail a
  /// 32-byte-hex check, the attribution tag is dropped at publish, and the
  /// reused audio is mislabelled as the reusing user's original sound.
  String? get attributionEventId {
    var candidate = isOriginalSound ? id.substring('video_'.length) : id;
    // Recover the leading 64-hex event id, dropping any editor-added
    // uniqueness/duplicate suffixes (`-<timestamp>`, `_copy_<micros>`, or a
    // chain of them).
    final base = RegExp(
      r'^([0-9a-fA-F]{64})(?:[-_].*)?$',
    ).firstMatch(candidate);
    if (base != null) candidate = base.group(1)!;
    if (NostrHexUtils.isValidEventId(candidate)) return candidate;
    final linked = linkedEventId;
    return linked != null && NostrHexUtils.isValidEventId(linked)
        ? linked
        : null;
  }

  /// Whether this track is a video's original sound that is still anchored to
  /// one of the editor's clips.
  ///
  /// Clip-anchored original sound is controlled through its source clip's
  /// volume arc, so the timeline volume panel hides its individual arc. A
  /// standalone original sound the user *added* from another video
  /// (`anchorClipId == null`) is not clip-anchored and therefore keeps its
  /// own volume arc — unlike [isOriginalSound] alone, which would also hide
  /// those added tracks.
  bool get isClipAnchoredOriginalSound => isOriginalSound && isAnchored;

  /// Every value a sound search may match, in their published casing.
  ///
  /// Public tags are in here for the reason they are published at all: a
  /// creator who labels a clip "horses" and "hooves" expects those words to
  /// find it, and the title rarely carries them. The bundled catalogue's
  /// [VineSound.matchesSearch] has always searched its tags, so a community
  /// sound matching on title alone was the outlier.
  Iterable<String> get searchableValues sync* {
    yield* [
      title,
      description,
      creatorName,
      source,
      externalSource?.creatorName,
      externalSource?.providerName,
    ].nonNulls;
    yield* publicTags;
    yield* externalSource?.catalogTags ?? const [];
  }

  /// Whether [query] matches this sound's [searchableValues].
  ///
  /// See [matchesSearchTerms] for how a multi-word query is split and ANDed.
  bool matchesSearch(String query) =>
      matchesSearchTerms(query, searchableValues);

  /// Whether this audio is a bundled sound: one of Divine's own the app
  /// lists from its manifest, played from app assets or, for one it no
  /// longer ships ([movedBundledSounds]), from its published copy.
  bool get isBundled => id.startsWith('${bundledMarker}_');

  /// Whether its publisher gave it no title of its own: none at all, the
  /// [originalSoundTitle] a shared video sound gets by default, or that
  /// title followed by " - " and anything after it, which is how the app
  /// names a shared sound after its creator ("Original sound - @name").
  bool get hasDefaultTitle {
    final title = this.title?.trim().toLowerCase() ?? '';
    final defaultTitle = originalSoundTitle.toLowerCase();
    return title.isEmpty ||
        title == defaultTitle ||
        title.startsWith('$defaultTitle - ');
  }

  /// Whether this looks like a video's own audio, shared when the video was
  /// posted and left as it was: [hasDefaultTitle], credited to no [source],
  /// and neither [isBundled] nor [isExternalProviderSound].
  ///
  /// Judged from the title and credit alone; [sourceVideoReference] is not
  /// read. Most of these are someone talking over their video, so the sound
  /// lists hold them back until another account has used one.
  bool get isAutoSharedOriginal =>
      !isBundled &&
      !isExternalProviderSound &&
      hasDefaultTitle &&
      (source?.trim().isEmpty ?? true);

  /// Whether this audio is a draft-local imported file.
  bool get isLocalImport => id.startsWith('${localImportMarker}_');

  /// Whether its licence asks a work made with it to credit it and say that
  /// it was changed, as every Creative Commons Attribution licence does.
  ///
  /// Read from the provider's licence data when there is some, otherwise
  /// from the licence link or name. Without licence data, nothing is asked.
  bool get requiresAttribution {
    if (externalSource case final external?) {
      return external.license.requiresAttribution;
    }
    // Every licence under this path is an Attribution licence; public domain
    // tools such as CC0 live under `/publicdomain/`.
    if (licenseUrl?.toLowerCase().contains('creativecommons.org/licenses/') ??
        false) {
      return true;
    }
    final name = (licenseName ?? '').toLowerCase().replaceAll(
      RegExp('[^a-z]'),
      '',
    );
    return name.startsWith('ccby') || name.contains('attribution');
  }

  /// Whether its [description] says the file was changed from the original
  /// recording before it was shared: a line opening with [editedLinePrefix],
  /// or the [excerptLine].
  ///
  /// An Attribution licence asks whoever shares a changed copy to say so
  /// (CC BY 4.0 §3(a)(1)(B)).
  bool get isChangedFromOriginal {
    for (final line in (description ?? '').split('\n')) {
      final text = line.trim();
      if (text.startsWith(editedLinePrefix) || text == excerptLine) {
        return true;
      }
    }
    return false;
  }

  /// What the picker's rows and player bar and the editor's sound chip name
  /// for where the sound comes from: [source], or [creatorName] when [source]
  /// is only an http(s) link and [creatorName] is not blank.
  ///
  /// Divine's imported sound library publishes each sound's source page as
  /// [source] and its creator apart from it, and a row cut short after the
  /// host names neither the creator nor the recording. The link stays on the
  /// sound's own page.
  String? get sourceForDisplay {
    final source = this.source;
    final creator = creatorName?.trim() ?? '';
    if (source == null || creator.isEmpty) return source;
    final text = source.trim();
    final uri = text.contains(RegExp(r'\s')) ? null : Uri.tryParse(text);
    final isLink =
        uri != null &&
        const {'http', 'https'}.contains(uri.scheme) &&
        uri.host.isNotEmpty;
    return isLink ? creator : source;
  }

  /// Whether this audio was extracted from one of the draft's own clips.
  bool get isLocalExtracted => id.startsWith('${localExtractedMarker}_');

  /// Whether this audio is a voice-over take the user recorded over the
  /// video, rather than music or another sound.
  bool get isVoiceOver => id.startsWith(voiceOverIdPrefix);

  /// Whether this audio is backed by a file this device wrote for a draft.
  ///
  /// Covers imported audio, voice-over takes (both [isLocalImport]) and
  /// extracted clip audio. Distinct from [isLocalImport], which additionally
  /// means "material the user brought in" and so gates reuse consent and
  /// attribution.
  bool get isDraftLocalAudio => isLocalImport || isLocalExtracted;

  /// Local file path for draft-local audio.
  ///
  /// Returns null for bundled and published Nostr audio.
  String? get localFilePath {
    if (!isDraftLocalAudio || url == null || url!.isEmpty) return null;
    return url;
  }

  /// Local file path of the take as recorded, before [voiceEffect] and
  /// [noiseReduction] were applied — [localFilePath] when neither is.
  ///
  /// Returns null wherever [localFilePath] does.
  String? get originalLocalFilePath {
    final current = localFilePath;
    if (current == null) return null;
    final original = originalUrl;
    return original == null || original.isEmpty ? current : original;
  }

  /// Whether [url] names a processed copy of [originalUrl] on this device.
  ///
  /// The copy is always a local file, whatever kind of sound this is: a
  /// bundled, published or provider sound with an effect plays a file the
  /// editor wrote, while [originalUrl] keeps its asset or network address.
  bool get playsProcessedCopy {
    final original = originalUrl;
    return original != null && original.isNotEmpty;
  }

  /// Local file path of the processed copy [url] names, or `null` while the
  /// sound plays its source as is.
  ///
  /// A processed copy is always a local file. A classifier returning anything
  /// else — a network URL round-tripped through a persisted event, for
  /// instance — hands back `null` rather than passing a non-file address to a
  /// filesystem reader.
  String? get processedFilePath {
    if (!playsProcessedCopy) return null;
    final classified = _classifyUrl(url);
    if (classified == null || classified.kind != AudioSourceKind.file) {
      return null;
    }
    return classified.path;
  }

  /// Whether this audio came from a normalized external sound provider.
  bool get isExternalProviderSound => externalSource != null;

  /// Get the asset path for bundled sounds.
  /// Returns null if this is not a bundled sound, for a bundled sound that
  /// [playsProcessedCopy], whose [url] is then a local file, and for one the
  /// app no longer ships ([movedBundledSounds]), whose [url] is on the web.
  String? get assetPath {
    if (!isBundled || url == null) return null;
    const prefix = 'asset://';
    if (url!.startsWith(prefix)) {
      return url!.substring(prefix.length);
    }
    return null;
  }

  /// Classifies the playable source for this audio and returns the matching
  /// path, or `null` when no usable source exists.
  ///
  /// Imported audio stores its on-disk path in [url]; it must be loaded as a
  /// file rather than parsed as a network URL (which fails with "No host
  /// specified in URI" / iOS "unsupported URL"). Bundled sounds expose a bare
  /// asset path. Bare absolute paths (`/var/mobile/...`) and `file://` URIs —
  /// e.g. clip-extracted J-cut audio whose [url] is a raw on-disk path — are
  /// also classified as files, matching the `#4395` file-vs-network guard used
  /// at the duration/render/waveform call sites so this getter is a true
  /// superset they can migrate onto without reintroducing that bug. Everything
  /// else (`http(s)`, plus unhandled schemes like `content://`/`blob:`) is
  /// network.
  ///
  /// A sound that [playsProcessedCopy] resolves to that copy, a local file,
  /// whatever kind of sound it is; [originalSource] is where it came from.
  ({AudioSourceKind kind, String path})? get resolvedSource =>
      playsProcessedCopy ? _classifyUrl(url) : _sourceOf(url);

  /// Where the sound plays from before any voice effect: [resolvedSource]
  /// unless it [playsProcessedCopy], in which case [originalUrl] classified
  /// the same way.
  ({AudioSourceKind kind, String path})? get originalSource =>
      _sourceOf(playsProcessedCopy ? originalUrl : url);

  /// [rawUrl] classified the way this kind of sound stores its address.
  ({AudioSourceKind kind, String path})? _sourceOf(String? rawUrl) {
    if (rawUrl == null || rawUrl.isEmpty) return null;
    if (isBundled) {
      const prefix = 'asset://';
      if (!rawUrl.startsWith(prefix)) {
        // A sound the app no longer ships plays its published copy
        // ([movedBundledSounds]); a bundled sound names nothing else.
        final copy = _movedCopy?.url;
        return copy != null && rawUrl == copy
            ? (kind: AudioSourceKind.network, path: rawUrl)
            : null;
      }
      final path = rawUrl.substring(prefix.length);
      return path.isEmpty ? null : (kind: AudioSourceKind.asset, path: path);
    }
    // Imported audio stores its url as a bare on-disk path by construction,
    // but a round-tripped `file://` URI can still reach here — classify it
    // the same way every other kind is.
    return _classifyUrl(rawUrl);
  }

  /// [rawUrl] as a file when it is a path or `file://` URI, else as network.
  static ({AudioSourceKind kind, String path})? _classifyUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.isEmpty) return null;
    final parsed = Uri.tryParse(rawUrl);
    final isLocalFile =
        parsed == null ||
        parsed.scheme.isEmpty ||
        parsed.scheme == 'file' ||
        rawUrl.startsWith('/');
    if (isLocalFile) {
      // Uri.toFilePath throws on non-Windows when a file URI has a non-empty
      // host, so fall back to the raw string there rather than taking down
      // every reader of the enclosing getter.
      final filePath = parsed != null && parsed.scheme == 'file'
          ? (parsed.host.isEmpty ? parsed.toFilePath() : rawUrl)
          : rawUrl;
      return (kind: AudioSourceKind.file, path: filePath);
    }
    return (kind: AudioSourceKind.network, path: rawUrl);
  }

  /// The Nostr event ID (64-character hex string).
  final String id;

  /// The public key of the audio creator.
  final String pubkey;

  /// Unix timestamp when the event was created.
  final int createdAt;

  /// Blossom audio file URL.
  final String? url;

  /// MIME type of the audio file (e.g., "audio/aac", "audio/mp4").
  final String? mimeType;

  /// SHA-256 hash of the audio file.
  final String? sha256;

  /// File size in bytes.
  final int? fileSize;

  /// Duration in seconds.
  final double? duration;

  /// Audio title (e.g., "Original sound - @username").
  final String? title;

  /// Public sound description, including source captions and search aliases.
  /// This is the Kind 1063 event content, separate from displayed hashtags.
  final String? description;

  /// Source attribution (e.g., "Original Sound", "Spotify", "SoundCloud").
  final String? source;

  /// Addressable reference to source video in format "kind:pubkey:d-tag".
  /// For OpenVine videos: `34236:<pubkey>:<vine-id>`
  final String? sourceVideoReference;

  /// Optional relay hint for the source video.
  final String? sourceVideoRelay;

  /// Normalized source, attribution, and license metadata for proxy-backed
  /// sounds from Freesound, Openverse, or future providers.
  final AudioExternalSource? externalSource;

  /// Cover art the sound was published with: NIP-94's `image` tag, or its
  /// `thumb` tag when there is no `image`.
  final String? imageUrl;

  /// NIP-94 `blurhash` of [imageUrl], shown while it loads.
  final String? blurhash;

  /// The id, in the app's bundled sound manifest, of the Divine sound this
  /// event publishes: its [divineSoundTag]. Lets the app tie a sound it ships
  /// to the event that stands for it on the network.
  final String? divineSoundId;

  /// The published Kind 1063 that stands for this sound on the network, for
  /// a sound whose own [id] is not an event id: one the app ships that Divine
  /// also published. [attributionEventId] falls back to it, so a video made
  /// with the shipped file still references the event.
  final String? linkedEventId;

  /// Public creator name included when this sound is shared.
  final String? creatorName;

  /// Public Nostr pubkey of the credited creator.
  final String? creatorPubkey;

  /// Public profile or portfolio URL for the credited creator.
  final String? creatorUrl;

  /// Human-readable public license name.
  final String? licenseName;

  /// Canonical public license URL.
  final String? licenseUrl;

  /// The page the sound was published on, for a sound the app ships: the
  /// link its manifest names. Never read from a Nostr event, so a credit can
  /// link it without trusting whoever published one.
  final String? sourceUrl;

  /// Public catalog tags. These are distinct from private library hashtags.
  final List<String> publicTags;

  /// Provider-native identifier used by a sound proxy.
  final String? proxyId;

  /// Provider protocol paired with [proxyId], such as `freesound`.
  final String? proxyProtocol;

  /// Start offset within the audio track.
  ///
  /// This is the point from which the audio will start
  /// playing during video playback. Default is
  /// [Duration.zero] (start from beginning). Only used
  /// locally, not published to Nostr.
  final Duration startOffset;

  /// Volume of the audio track (0.0 silent, 1.0 full).
  final double volume;

  /// The time on the editor timeline where this audio event starts playing.
  /// Default is [Duration.zero] (start of the timeline).
  final Duration startTime;

  /// The time on the editor timeline where this audio event stops playing.
  /// If null, the audio plays until the end of its duration.
  final Duration? endTime;

  /// ID of the `DivineVideoClip` this audio was extracted from and is
  /// currently anchored to.
  ///
  /// When non-null, the audio is "anchored": editing the source clip's
  /// trim (e.g. trimming its left edge) keeps the audio aligned with the
  /// clip's source content so a J-Cut can be created without losing sync.
  /// Set when audio is extracted from a clip; cleared (set to `null`) when
  /// the user manually moves the audio on the timeline, after which it
  /// behaves as an independent, free-floating track.
  ///
  /// Local-only editor state, never published to Nostr.
  final String? anchorClipId;

  /// How long this track rises from silence to [volume] once it starts
  /// playing at [startTime].
  ///
  /// Local-only editor state, never published to Nostr.
  final Duration fadeInDuration;

  /// How long this track falls from [volume] to silence before it stops
  /// playing.
  ///
  /// Local-only editor state, never published to Nostr.
  final Duration fadeOutDuration;

  /// Whether this track fades in or out at all.
  bool get hasFade =>
      fadeInDuration > Duration.zero || fadeOutDuration > Duration.zero;

  /// How fast the track plays its sound, at unchanged pitch: `2` plays it in
  /// half the time, `0.5` in twice the time.
  ///
  /// [startOffset] and [duration] stay positions and lengths in the sound;
  /// [startTime], [endTime] and the fades stay editor-timeline time. The
  /// editor converts between the two, through [speedRampMap] where the sound
  /// has one. Local-only editor state, never published to Nostr.
  final double playbackSpeed;

  /// A speed that changes while the track plays, instead of [playbackSpeed],
  /// at unchanged pitch.
  ///
  /// It is the map pro_video_editor's `VideoSpeedRamp.toMap` writes, read back
  /// with `VideoSpeedRamp.fromMap`: this package cannot depend on the editor,
  /// so it keeps the map as it is. The ramp's positions run along the stretch
  /// of the sound the track plays, from [startOffset] to wherever [endTime]
  /// stops it. Null plays the sound at [playbackSpeed]. Local-only editor
  /// state, never published to Nostr.
  final Map<String, dynamic>? speedRampMap;

  /// The voice effect baked into the file at [url].
  ///
  /// Local-only editor state, never published to Nostr.
  final VoiceEffect voiceEffect;

  /// Whether background noise was filtered out of the file at [url].
  ///
  /// Local-only editor state, never published to Nostr.
  final bool noiseReduction;

  /// How the track is raised or lowered in each frequency band while it
  /// plays.
  ///
  /// Applied live by the preview and the export rather than baked into [url],
  /// so it combines with a [voiceEffect] without a new file. Local-only editor
  /// state, never published to Nostr.
  final EqualizerSettings equalizer;

  /// Whether the track gets quieter while a voice-over talks and comes back
  /// up when it stops; see [duckingVolume].
  ///
  /// A voice-over itself never ducks. Local-only editor state, never
  /// published to Nostr.
  final bool ducksUnderVoiceOver;

  /// How loud the track stays while a voice-over talks, as a share of its
  /// [volume]: `0.25` plays it at a quarter. Only heard while
  /// [ducksUnderVoiceOver] is set. Local-only editor state, never published
  /// to Nostr.
  final double duckingVolume;

  /// The [duckingVolume] of a track the user has not set one for.
  static const double defaultDuckingVolume = 0.25;

  /// The sound as recorded, bundled or published, when [url] names a
  /// processed copy of it — one with [voiceEffect] or [noiseReduction]
  /// applied. `null` while the track plays that sound itself.
  ///
  /// Holds the address exactly as [url] held it: a path, an `asset://` URL or
  /// a network URL. Kept so the creator can switch back, or to another
  /// effect, without re-recording or re-picking the sound. Local-only editor
  /// state, never published to Nostr.
  final String? originalUrl;

  /// The [mimeType] of [originalUrl], restored when the track switches back
  /// to it. `null` when it had none, and for copies made before this was
  /// kept, which only ever processed takes whose file name still tells it.
  ///
  /// Local-only editor state, never published to Nostr.
  final String? originalMimeType;

  /// Whether this track has a voice effect or noise reduction applied.
  ///
  /// Distinct from [playsProcessedCopy], which asks whether [url] names a
  /// local processed copy of [originalUrl]: a track is processed when either
  /// is non-trivial, but a track that has already been reverted back to its
  /// source carries neither.
  bool get hasVoiceProcessing => !voiceEffect.isNone || noiseReduction;

  /// Whether the source creator permits this sound to be reused by others.
  ///
  /// Parsed Kind 1063 events fail closed: only an explicit
  /// `allow_audio_reuse=true` tag enables reuse. The constructor retains a
  /// `true` default for bundled and existing in-memory app sounds.
  final bool allowsReuse;

  /// Whether this event carries definitive audio-reuse terms.
  ///
  /// Parsed Kind 1063 events set this only for an explicit consent tag.
  /// Synthetic original sounds set it only for an explicit source marker.
  final bool hasExplicitReuseConsent;

  /// Whether reuse must be checked against the current source video.
  ///
  /// Archive compatibility is controlled by server state and cannot become a
  /// durable grant when this sound is saved or carried through the editor.
  final bool requiresCurrentReuseVerification;

  /// Whether this audio is currently anchored to a source video clip.
  bool get isAnchored => anchorClipId != null;

  /// Get the kind number from the source video reference.
  /// Returns null if no source video reference is set.
  int? get sourceVideoKind {
    if (sourceVideoReference == null) return null;
    final parts = sourceVideoReference!.split(':');
    if (parts.isEmpty) return null;
    return int.tryParse(parts[0]);
  }

  /// Get the pubkey from the source video reference.
  /// Returns null if no source video reference is set or format is invalid.
  String? get sourceVideoPubkey {
    if (sourceVideoReference == null) return null;
    final parts = sourceVideoReference!.split(':');
    if (parts.length < 2) return null;
    return parts[1];
  }

  /// Get the d-tag identifier from the source video reference.
  /// Returns null if no source video reference is set or format is invalid.
  String? get sourceVideoIdentifier {
    if (sourceVideoReference == null) return null;
    final parts = sourceVideoReference!.split(':');
    if (parts.length < 3) return null;
    return parts[2];
  }

  /// Get formatted duration string (e.g., "0:06", "1:05").
  /// Returns empty string if duration is null.
  String get formattedDuration {
    if (duration == null) return '';
    final totalSeconds = duration!.round();
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  /// Get file size in kilobytes.
  /// Returns null if file size is not set.
  double? get fileSizeKB {
    if (fileSize == null) return null;
    return fileSize! / 1024.0;
  }

  /// Generate tags list for publishing this audio event.
  ///
  /// Only includes tags for non-null fields.
  List<List<String>> toTags() {
    final tags = <List<String>>[];

    if (url != null) {
      tags.add(['url', url!]);
    }

    if (mimeType != null) {
      tags.add(['m', mimeType!]);
    }

    if (sha256 != null) {
      tags.add(['x', sha256!]);
    }

    if (fileSize != null) {
      tags.add(['size', fileSize.toString()]);
    }

    if (duration != null) {
      tags.add(['duration', duration.toString()]);
    }

    if (title != null) {
      tags.add(['title', title!]);
    }

    if (source != null) {
      tags.add(['source', source!]);
    }

    if (imageUrl?.trim().isNotEmpty ?? false) {
      tags.add(['image', imageUrl!.trim()]);
    }
    if (blurhash?.trim().isNotEmpty ?? false) {
      tags.add(['blurhash', blurhash!.trim()]);
    }
    if (divineSoundId?.trim().isNotEmpty ?? false) {
      tags.add([divineSoundTag, divineSoundId!.trim()]);
    }

    tags.add(['allow_audio_reuse', allowsReuse.toString()]);

    if (creatorName?.trim().isNotEmpty ?? false) {
      tags.add(['creator', creatorName!.trim()]);
    }
    if (creatorPubkey?.trim().isNotEmpty ?? false) {
      tags.add(['p', creatorPubkey!.trim()]);
    }
    if (creatorUrl?.trim().isNotEmpty ?? false) {
      tags.add(['creator_url', creatorUrl!.trim()]);
    }
    if (licenseName?.trim().isNotEmpty ?? false) {
      tags.add(['license', licenseName!.trim()]);
    }
    if (licenseUrl?.trim().isNotEmpty ?? false) {
      tags.add(['license_url', licenseUrl!.trim()]);
    }
    for (final publicTag in _normalizedStringList(publicTags)) {
      tags.add(['t', publicTag]);
    }
    if ((proxyId?.trim().isNotEmpty ?? false) &&
        (proxyProtocol?.trim().isNotEmpty ?? false)) {
      tags.add(['proxy', proxyId!.trim(), proxyProtocol!.trim()]);
    }

    if (sourceVideoReference != null) {
      if (sourceVideoRelay != null) {
        tags.add(['a', sourceVideoReference!, sourceVideoRelay!]);
      } else {
        tags.add(['a', sourceVideoReference!]);
      }
    }

    return tags;
  }

  /// Create a copy with updated fields.
  AudioEvent copyWith({
    String? id,
    String? pubkey,
    int? createdAt,
    String? url,
    String? mimeType,
    bool clearMimeType = false,
    String? sha256,
    int? fileSize,
    double? duration,
    String? title,
    String? description,
    String? source,
    String? sourceVideoReference,
    String? sourceVideoRelay,
    AudioExternalSource? externalSource,
    String? imageUrl,
    String? blurhash,
    String? divineSoundId,
    String? linkedEventId,
    String? creatorName,
    String? creatorPubkey,
    String? creatorUrl,
    String? licenseName,
    String? licenseUrl,
    String? sourceUrl,
    List<String>? publicTags,
    String? proxyId,
    String? proxyProtocol,
    Duration? startOffset,
    double? volume,
    Duration? startTime,
    Duration? endTime,
    String? anchorClipId,
    bool clearAnchorClipId = false,
    Duration? fadeInDuration,
    Duration? fadeOutDuration,
    double? playbackSpeed,
    Map<String, dynamic>? speedRampMap,
    VoiceEffect? voiceEffect,
    bool? noiseReduction,
    EqualizerSettings? equalizer,
    bool? ducksUnderVoiceOver,
    double? duckingVolume,
    String? originalUrl,
    bool clearOriginalUrl = false,
    String? originalMimeType,
    bool clearOriginalMimeType = false,
    bool? allowsReuse,
    bool? hasExplicitReuseConsent,
    bool? requiresCurrentReuseVerification,
  }) {
    return AudioEvent(
      id: id ?? this.id,
      pubkey: pubkey ?? this.pubkey,
      createdAt: createdAt ?? this.createdAt,
      url: url ?? this.url,
      mimeType: clearMimeType ? null : (mimeType ?? this.mimeType),
      sha256: sha256 ?? this.sha256,
      fileSize: fileSize ?? this.fileSize,
      duration: duration ?? this.duration,
      title: title ?? this.title,
      description: description ?? this.description,
      source: source ?? this.source,
      sourceVideoReference: sourceVideoReference ?? this.sourceVideoReference,
      sourceVideoRelay: sourceVideoRelay ?? this.sourceVideoRelay,
      externalSource: externalSource ?? this.externalSource,
      imageUrl: imageUrl ?? this.imageUrl,
      blurhash: blurhash ?? this.blurhash,
      divineSoundId: divineSoundId ?? this.divineSoundId,
      linkedEventId: linkedEventId ?? this.linkedEventId,
      creatorName: creatorName ?? this.creatorName,
      creatorPubkey: creatorPubkey ?? this.creatorPubkey,
      creatorUrl: creatorUrl ?? this.creatorUrl,
      licenseName: licenseName ?? this.licenseName,
      licenseUrl: licenseUrl ?? this.licenseUrl,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      publicTags: publicTags ?? this.publicTags,
      proxyId: proxyId ?? this.proxyId,
      proxyProtocol: proxyProtocol ?? this.proxyProtocol,
      startOffset: startOffset ?? this.startOffset,
      volume: volume ?? this.volume,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      anchorClipId: clearAnchorClipId
          ? null
          : (anchorClipId ?? this.anchorClipId),
      fadeInDuration: fadeInDuration ?? this.fadeInDuration,
      fadeOutDuration: fadeOutDuration ?? this.fadeOutDuration,
      // The sound plays at either a speed or a ramp, so passing one of them
      // drops the other.
      playbackSpeed:
          playbackSpeed ?? (speedRampMap == null ? this.playbackSpeed : 1.0),
      speedRampMap:
          speedRampMap ?? (playbackSpeed == null ? this.speedRampMap : null),
      voiceEffect: voiceEffect ?? this.voiceEffect,
      noiseReduction: noiseReduction ?? this.noiseReduction,
      equalizer: equalizer ?? this.equalizer,
      ducksUnderVoiceOver: ducksUnderVoiceOver ?? this.ducksUnderVoiceOver,
      duckingVolume: duckingVolume ?? this.duckingVolume,
      originalUrl: clearOriginalUrl ? null : (originalUrl ?? this.originalUrl),
      originalMimeType: clearOriginalMimeType
          ? null
          : (originalMimeType ?? this.originalMimeType),
      allowsReuse: allowsReuse ?? this.allowsReuse,
      hasExplicitReuseConsent:
          hasExplicitReuseConsent ?? this.hasExplicitReuseConsent,
      requiresCurrentReuseVerification:
          requiresCurrentReuseVerification ??
          this.requiresCurrentReuseVerification,
    );
  }

  /// Compares [speedRampMap]s by their contents: a map read back from a
  /// draft is a new instance.
  static const _mapEquality = DeepCollectionEquality();

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AudioEvent &&
        other.id == id &&
        other.startOffset == startOffset &&
        other.startTime == startTime &&
        other.endTime == endTime &&
        other.anchorClipId == anchorClipId &&
        other.fadeInDuration == fadeInDuration &&
        other.fadeOutDuration == fadeOutDuration &&
        other.playbackSpeed == playbackSpeed &&
        _mapEquality.equals(other.speedRampMap, speedRampMap) &&
        other.equalizer == equalizer &&
        other.ducksUnderVoiceOver == ducksUnderVoiceOver &&
        other.duckingVolume == duckingVolume;
  }

  @override
  int get hashCode => Object.hash(
    id,
    startOffset,
    startTime,
    endTime,
    anchorClipId,
    fadeInDuration,
    fadeOutDuration,
    playbackSpeed,
    _mapEquality.hash(speedRampMap),
    equalizer,
    ducksUnderVoiceOver,
    duckingVolume,
  );

  @override
  String toString() {
    return 'AudioEvent('
        'id: $id, '
        'title: $title, '
        'duration: $duration'
        ')';
  }

  /// Serialize to JSON for draft persistence.
  Map<String, dynamic> toJson() => {
    'id': id,
    'pubkey': pubkey,
    'createdAt': createdAt,
    'url': ?url,
    'mimeType': ?mimeType,
    'sha256': ?sha256,
    'fileSize': ?fileSize,
    'duration': ?duration,
    'title': ?title,
    'description': ?description,
    'source': ?source,
    'sourceVideoReference': ?sourceVideoReference,
    'sourceVideoRelay': ?sourceVideoRelay,
    'imageUrl': ?imageUrl,
    'blurhash': ?blurhash,
    'divineSoundId': ?divineSoundId,
    'linkedEventId': ?linkedEventId,
    'creatorName': ?creatorName,
    'creatorPubkey': ?creatorPubkey,
    'creatorUrl': ?creatorUrl,
    'licenseName': ?licenseName,
    'licenseUrl': ?licenseUrl,
    'sourceUrl': ?sourceUrl,
    if (publicTags.isNotEmpty) 'publicTags': publicTags,
    'proxyId': ?proxyId,
    'proxyProtocol': ?proxyProtocol,
    'allowsReuse': allowsReuse,
    'hasExplicitReuseConsent': hasExplicitReuseConsent,
    'requiresCurrentReuseVerification': requiresCurrentReuseVerification,
    // Always serialize volume so history and draft snapshots preserve
    // explicit user edits instead of relying on an implicit default.
    'volume': volume,
    if (externalSource != null) 'externalSource': externalSource!.toJson(),
    if (startOffset != .zero) 'startOffsetMs': startOffset.inMilliseconds,
    if (startTime != Duration.zero) 'startTimeMs': startTime.inMilliseconds,
    if (endTime != null) 'endTimeMs': endTime!.inMilliseconds,
    'anchorClipId': ?anchorClipId,
    if (fadeInDuration > Duration.zero)
      'fadeInMs': fadeInDuration.inMilliseconds,
    if (fadeOutDuration > Duration.zero)
      'fadeOutMs': fadeOutDuration.inMilliseconds,
    if (playbackSpeed != 1.0) 'playbackSpeed': playbackSpeed,
    'speedRamp': ?speedRampMap,
    if (!voiceEffect.isNone) 'voiceEffect': voiceEffect.toJson(),
    if (noiseReduction) 'noiseReduction': true,
    if (!equalizer.isNone) 'equalizer': equalizer.toJson(),
    if (ducksUnderVoiceOver) 'duck': true,
    if (duckingVolume != defaultDuckingVolume) 'duckVolume': duckingVolume,
    'originalUrl': ?originalUrl,
    'originalMimeType': ?originalMimeType,
  };
}

AudioExternalSource? _parseExternalSource(Object? value) {
  if (value is! Map<String, dynamic>) {
    return null;
  }
  return AudioExternalSource.fromJson(value);
}

/// Normalized metadata for a sound result served by the sound library proxy.
@immutable
class AudioExternalSource {
  /// Creates external-source metadata, normalizing its display text to
  /// well-formed UTF-16.
  ///
  /// The proxy normalizes third-party catalog data (Freesound, Openverse) but
  /// does not own the strings inside it, and the sound detail screen renders
  /// [providerName], [creatorName] and [catalogTags] directly. See
  /// [AudioEvent] for why the constructor is the boundary.
  AudioExternalSource({
    required this.provider,
    required this.providerSoundId,
    required String providerName,
    required this.license,
    String? creatorName,
    this.creatorUrl,
    this.sourceUrl,
    this.previewUrl,
    List<String> catalogTags = const [],
  }) : providerName = sanitizeUtf16(providerName),
       creatorName = sanitizeUtf16OrNull(creatorName),
       catalogTags = sanitizeUtf16List(catalogTags);

  factory AudioExternalSource.fromJson(Map<String, dynamic> json) {
    final licenseJson = json['license'];
    if (licenseJson is! Map<String, dynamic>) {
      throw const FormatException('External audio source missing license');
    }

    return AudioExternalSource(
      provider: json['provider'] as String,
      providerSoundId: json['providerSoundId'] as String,
      providerName: json['providerName'] as String,
      creatorName: json['creatorName'] as String?,
      creatorUrl: json['creatorUrl'] as String?,
      sourceUrl: json['sourceUrl'] as String?,
      previewUrl: json['previewUrl'] as String?,
      catalogTags: _normalizedStringList(json['catalogTags']),
      license: AudioLicenseMetadata.fromJson(licenseJson),
    );
  }

  final String provider;
  final String providerSoundId;
  final String providerName;
  final String? creatorName;
  final String? creatorUrl;
  final String? sourceUrl;
  final String? previewUrl;
  final List<String> catalogTags;
  final AudioLicenseMetadata license;

  Map<String, dynamic> toJson() => {
    'provider': provider,
    'providerSoundId': providerSoundId,
    'providerName': providerName,
    'creatorName': ?creatorName,
    'creatorUrl': ?creatorUrl,
    'sourceUrl': ?sourceUrl,
    'previewUrl': ?previewUrl,
    'catalogTags': catalogTags,
    'license': license.toJson(),
  };

  @override
  bool operator ==(Object other) {
    return other is AudioExternalSource &&
        other.provider == provider &&
        other.providerSoundId == providerSoundId &&
        other.providerName == providerName &&
        other.creatorName == creatorName &&
        other.creatorUrl == creatorUrl &&
        other.sourceUrl == sourceUrl &&
        other.previewUrl == previewUrl &&
        _stringListsEqual(other.catalogTags, catalogTags) &&
        other.license == license;
  }

  @override
  int get hashCode => Object.hash(
    provider,
    providerSoundId,
    providerName,
    creatorName,
    creatorUrl,
    sourceUrl,
    previewUrl,
    Object.hashAll(catalogTags),
    license,
  );
}

List<String> _normalizedStringList(Object? value) {
  if (value is! List) return const [];
  final seen = <String>{};
  final result = <String>[];
  for (final item in value.whereType<String>()) {
    final trimmed = item.trim();
    if (trimmed.isNotEmpty && seen.add(trimmed.toLowerCase())) {
      result.add(trimmed);
    }
  }
  return List.unmodifiable(result);
}

bool _stringListsEqual(List<String> left, List<String> right) {
  if (identical(left, right)) return true;
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

/// License metadata that has already been normalized by the sound proxy.
@immutable
class AudioLicenseMetadata {
  /// Creates license metadata, normalizing [name] to well-formed UTF-16.
  ///
  /// [name] is the human-readable licence label the credit UI renders;
  /// [type] and [url] are machine values. See [AudioEvent].
  AudioLicenseMetadata({
    required this.type,
    required String name,
    required this.url,
    required this.allowsCommercialUse,
    required this.allowsDerivatives,
    required this.requiresAttribution,
  }) : name = sanitizeUtf16(name);

  factory AudioLicenseMetadata.fromJson(Map<String, dynamic> json) {
    return AudioLicenseMetadata(
      type: json['type'] as String,
      name: json['name'] as String,
      url: json['url'] as String,
      allowsCommercialUse: json['allowsCommercialUse'] as bool,
      allowsDerivatives: json['allowsDerivatives'] as bool? ?? true,
      requiresAttribution: json['requiresAttribution'] as bool,
    );
  }

  final String type;
  final String name;
  final String url;
  final bool allowsCommercialUse;
  final bool allowsDerivatives;
  final bool requiresAttribution;

  Map<String, dynamic> toJson() => {
    'type': type,
    'name': name,
    'url': url,
    'allowsCommercialUse': allowsCommercialUse,
    'allowsDerivatives': allowsDerivatives,
    'requiresAttribution': requiresAttribution,
  };

  @override
  bool operator ==(Object other) {
    return other is AudioLicenseMetadata &&
        other.type == type &&
        other.name == name &&
        other.url == url &&
        other.allowsCommercialUse == allowsCommercialUse &&
        other.allowsDerivatives == allowsDerivatives &&
        other.requiresAttribution == requiresAttribution;
  }

  @override
  int get hashCode => Object.hash(
    type,
    name,
    url,
    allowsCommercialUse,
    allowsDerivatives,
    requiresAttribution,
  );
}
