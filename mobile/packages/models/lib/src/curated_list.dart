// ABOUTME: Model for NIP-51 curated video lists (kind 30005).
// ABOUTME: Represents user-created collections with playlist features,
// ABOUTME: collaboration support, and mixed video references
// ABOUTME: (event IDs + addressable coordinates).

import 'package:equatable/equatable.dart';
import 'package:models/src/nip71_video_kinds.dart';
import 'package:models/src/video_event.dart';
import 'package:text_sanitizer/text_sanitizer.dart';

/// Ordering options for playlist playback.
enum PlayOrder {
  /// The default for a list nobody ordered by hand: newest added first.
  ///
  /// The name is the `playorder` value lists carry and says how the list is
  /// stored (NIP-51 appends new items), not how it is shown. The app gives it
  /// to every new list except a series and offers no choice. A list without
  /// the tag reads as this too, also when its author picked "oldest first" on
  /// divine-web, which leaves the tag out for that choice.
  chronological,

  /// Newest added first, chosen explicitly.
  reverse,

  /// Custom manual order set by the user.
  manual,

  /// Randomized order.
  shuffle,
}

/// Serialization helpers for [PlayOrder].
extension PlayOrderExtension on PlayOrder {
  /// Converts this [PlayOrder] to its string representation.
  String get value {
    switch (this) {
      case PlayOrder.chronological:
        return 'chronological';
      case PlayOrder.reverse:
        return 'reverse';
      case PlayOrder.manual:
        return 'manual';
      case PlayOrder.shuffle:
        return 'shuffle';
    }
  }

  /// Parses a string into a [PlayOrder], defaulting to
  /// [PlayOrder.chronological].
  static PlayOrder fromString(String value) {
    switch (value) {
      case 'chronological':
        return PlayOrder.chronological;
      case 'reverse':
        return PlayOrder.reverse;
      case 'manual':
        return PlayOrder.manual;
      case 'shuffle':
        return PlayOrder.shuffle;
      default:
        return PlayOrder.chronological;
    }
  }
}

/// A curated list of videos with playlist features.
///
/// Represents a NIP-51 kind 30005 event containing references to video events.
/// Video references in [videoEventIds] are mixed:
/// - **Event IDs**: 64-character hex strings
/// - **Addressable coordinates**: `kind:pubkey:d-tag` format
///   (NIP-71 kinds 34235 and 34236)
///
/// [isPublic] decides which half of the event carries the references: a
/// public list puts them in `e`/`a` tags, a private one seals them into the
/// event content with NIP-44. Both are published, so both survive a device.
class CuratedList extends Equatable {
  /// Creates a curated list, normalizing [name] and [description] to
  /// well-formed UTF-16.
  ///
  /// Both come from a kind-30005 event that anyone may author — a
  /// collaborative list, or someone else's list surfaced by search — and both
  /// render as plain `Text`. A lone surrogate there throws `Invalid
  /// argument(s): string is not well-formed UTF-16` out of Flutter's
  /// paragraph builder, so the constructor is the display boundary, matching
  /// `UserProfile` and `VideoEvent`.
  ///
  /// Only empty descriptions are absent. An owner may type text that looks
  /// like a legacy public list placeholder.
  CuratedList({
    required this.id,
    required String name,
    required this.videoEventIds,
    required this.createdAt,
    required this.updatedAt,
    this.pubkey,
    String? description,
    this.unresolvedDescription,
    this.imageUrl,
    this.isPublic = true,
    this.nostrEventId,
    this.pendingRepublish = false,
    this.localEditDraft,
    this.hasRelayConflict = false,
    this.pendingVisibility,
    this.pendingPlaintextEventIds = const [],
    this.tags = const [],
    this.isCollaborative = false,
    this.allowedCollaborators = const [],
    this.thumbnailEventId,
    this.thumbnailUrls = const [],
    this.thumbnailVideos = const [],
    this.playOrder = PlayOrder.chronological,
    this.preservedTags = const [],
    this.preservedPrivateTags = const [],
  }) : name = sanitizeUtf16(name),
       description = description == null || description.isEmpty
           ? null
           : sanitizeUtf16OrNull(description);

  /// Creates a [CuratedList] from a JSON map.
  factory CuratedList.fromJson(Map<String, dynamic> json) {
    final description = json['description'] as String?;
    final draft = json['localEditDraft'] as Map<String, dynamic>?;
    final ambiguous =
        json['isPublic'] != false &&
        json['explicitDescription'] != true &&
        json['nostrEventId'] != null &&
        description != null &&
        _isGeneratedDescription(description) &&
        // Before edit drafts, even a rename queued the whole row for
        // republishing. The retry flag alone says nothing about this field.
        (draft == null ||
            CuratedListEditDraft._inheritsLegacyText(draft, description));
    return CuratedList(
      id: json['id'] as String,
      name: json['name'] as String,
      pubkey: json['pubkey'] as String?,
      description: ambiguous ? null : description,
      unresolvedDescription: ambiguous
          ? description
          : json['unresolvedDescription'] as String?,
      imageUrl: json['imageUrl'] as String?,
      videoEventIds: List<String>.from(json['videoEventIds'] as List? ?? []),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      isPublic: json['isPublic'] as bool? ?? true,
      nostrEventId: json['nostrEventId'] as String?,
      pendingRepublish: json['pendingRepublish'] as bool? ?? false,
      hasRelayConflict: json['hasRelayConflict'] as bool? ?? false,
      localEditDraft: draft == null
          ? null
          : CuratedListEditDraft._restore(
              draft,
              unresolvedDescription: ambiguous ? description : null,
            ),
      pendingVisibility: json['pendingVisibility'] == null
          ? null
          : CuratedListVisibility.fromJson(
              json['pendingVisibility'] as Map<String, dynamic>,
            ),
      pendingPlaintextEventIds: List<String>.from(
        json['pendingPlaintextEventIds'] as List? ?? const [],
      ),
      tags: List<String>.from(json['tags'] as List? ?? []),
      isCollaborative: json['isCollaborative'] as bool? ?? false,
      allowedCollaborators: List<String>.from(
        json['allowedCollaborators'] as List? ?? [],
      ),
      thumbnailEventId: json['thumbnailEventId'] as String?,
      thumbnailUrls: List<String>.from(json['thumbnailUrls'] as List? ?? []),
      playOrder: PlayOrderExtension.fromString(
        json['playOrder'] as String? ?? 'chronological',
      ),
      preservedTags: _tagsFromJson(json['preservedTags']),
      preservedPrivateTags: _tagsFromJson(json['preservedPrivateTags']),
    );
  }

  /// The start of the content older app versions published for a public list
  /// that had no description, followed by the list's name at the time.
  static const _generatedDescriptionPrefix = 'Curated video list: ';

  /// Whether [description] has the filler's shape: one line starting with
  /// [_generatedDescriptionPrefix]. The name after it is not compared, since
  /// the list may have been renamed since, so an owner's own one-line text
  /// with this prefix counts as filler too.
  static bool _isGeneratedDescription(String description) =>
      description.startsWith(_generatedDescriptionPrefix) &&
      !description.contains('\n') &&
      !description.contains('\r');

  /// Filters old public data with no reliable marker of author intent.
  /// Never apply this to edits or private metadata.
  static String? legacyPublicDescription(String? description) =>
      description == null ||
          description.isEmpty ||
          _isGeneratedDescription(description)
      ? null
      : description;

  static List<List<String>> _tagsFromJson(Object? json) => [
    for (final dynamic tag in json as List? ?? const [])
      List<String>.from(tag as List),
  ];

  /// The list identifier (Nostr d-tag).
  final String id;

  /// Display name of the list.
  final String name;

  /// Creator's public key for attribution.
  final String? pubkey;

  /// Identity across authors. Every account owns a `my_vine_list`, so the
  /// d-tag alone conflates lists from different accounts; a local-only list
  /// has no author yet and keys on its d-tag alone.
  String get authorScopedId => '${pubkey ?? ''}:$id';

  /// Optional description of the list.
  final String? description;

  /// An older cache stored both generated content and explicit tags here.
  /// Keep this text out of the UI and wait for a signed revision or an
  /// explicit owner edit before signing a replacement.
  final String? unresolvedDescription;

  /// Optional cover image URL.
  final String? imageUrl;

  /// Video references — mixed event IDs (64-char hex) and addressable
  /// coordinates (`kind:pubkey:d-tag`).
  final List<String> videoEventIds;

  /// Whether the list references at least one video.
  ///
  /// Discovery and search hide a list with no videos; only the viewer's own
  /// My Lists tab shows one.
  bool get hasVideos => videoEventIds.isNotEmpty;

  /// When the list was created.
  final DateTime createdAt;

  /// When the list was last updated.
  final DateTime updatedAt;

  /// Whether this list's video references are readable by anyone.
  ///
  /// `false` publishes them NIP-44 encrypted to the owner instead of as plain
  /// tags. The event envelope and list metadata stay public either way. A
  /// relay that retained or rejected replacement of an earlier public event
  /// may also continue serving that event's plaintext item tags.
  final bool isPublic;

  /// The Nostr event ID when published to relays.
  final String? nostrEventId;

  /// Whether a local edit failed to publish and should be retried.
  final bool pendingRepublish;

  /// Durable local intent, never permission to publish a cached snapshot.
  final CuratedListEditDraft? localEditDraft;

  /// A retained relay revision needs an explicit owner recovery choice.
  final bool hasRelayConflict;

  /// Privacy and permissions accepted remotely but not yet committed locally.
  /// Legacy proposals without [CuratedListVisibility.relayAccepted] are ignored
  /// by [publicationTarget]; an unconfirmed target needs a new explicit
  /// request.
  final CuratedListVisibility? pendingVisibility;

  /// Earlier plaintext events awaiting an acknowledged NIP-09 request.
  /// Local-only recovery state; relay acceptance does not prove erasure.
  final List<String> pendingPlaintextEventIds;

  /// A confirmed remote permission change needs its final local commit.
  /// Until explicit recovery settles it, unrelated edits cannot expand its
  /// remotely accepted public payload under the previously displayed privacy.
  bool get hasPendingPermissionRecovery =>
      pendingVisibility?.relayAccepted == true;

  /// Saved offline permissions await explicit Sync before unrelated edits.
  /// It is separate from an acknowledged permission recovery.
  bool get hasPendingPermissionDraft =>
      localEditDraft != null &&
      CuratedListVisibility.fromList(this) !=
          CuratedListVisibility.fromList(localEditDraft!.desired);

  /// Whether the published version of this public list already names all
  /// [videoRefs], so one request for them tells a server nothing new.
  ///
  /// [isPublic] alone does not say so: it stays true while an edit, or a
  /// version from another device, waits. A followed list can be stored without
  /// its event, so one by someone other than [viewer], the signed-in account,
  /// needs none.
  bool publiclyNames(Iterable<String> videoRefs, {required String? viewer}) {
    final published = localEditDraft?.baseline ?? this;
    final author = published.pubkey;
    final isBySomeoneElse =
        viewer != null && author != null && author != viewer;
    return isPublic &&
        published.isPublic &&
        !hasRelayConflict &&
        pendingVisibility?.isPublic != false &&
        localEditDraft?.desired.isPublic != false &&
        !published.pendingRepublish &&
        (published.nostrEventId != null || isBySomeoneElse) &&
        videoRefs.every(published.videoEventIds.toSet().contains);
  }

  /// Includes deletion delivery, which does not require republishing the list.
  bool get needsSync =>
      hasRelayConflict ||
      localEditDraft != null ||
      pendingRepublish ||
      hasPendingPermissionRecovery ||
      pendingPlaintextEventIds.isNotEmpty;

  /// Tags for categorization and discovery.
  final List<String> tags;

  /// Whether others can add videos to this list.
  final bool isCollaborative;

  /// Public keys allowed to collaborate on this list.
  final List<String> allowedCollaborators;

  /// The video whose thumbnail stands for the list: its event ID, or the
  /// address of one of a series' episodes (see [coverEpisode]).
  final String? thumbnailEventId;

  /// Resolved thumbnail URLs for the first videos in the list.
  ///
  /// Populated by the repository layer after resolving video event IDs
  /// to their thumbnail images, for surfaces that render plain URLs such as
  /// My Lists. Search and discovery cards read [thumbnailVideos] instead.
  final List<String> thumbnailUrls;

  /// Live preview candidates for a gallery that can check video warnings.
  /// These are resolved from the list's references and are never persisted.
  final List<VideoEvent> thumbnailVideos;

  /// How videos should be ordered during playback.
  final PlayOrder playOrder;

  /// Tags of the list's last event that this app does not read, in their
  /// original order, kept so that republishing the list does not drop them.
  ///
  /// These came from the event's public tags: a series marker or a NIP-32
  /// label another client wrote. The app's own tags are never kept here, and
  /// neither is another app's `client` tag: the signing path adds Divine's
  /// unless the user opted out.
  final List<List<String>> preservedTags;

  /// Every non-video tag in a private list's encrypted content, kept unread,
  /// including ones named like the app's own. A private list seals them
  /// again; making the list public publishes them, except the app-named
  /// ones, which are dropped.
  final List<List<String>> preservedPrivateTags;

  /// Whether the list is marked as a series (`["series", "true"]`), whose
  /// videos are episodes in the creator's order.
  bool get isSeries =>
      [...preservedTags, ...preservedPrivateTags].any(_isSeriesMarker);

  static bool _isSeriesMarker(List<String> tag) =>
      tag.length >= 2 && tag[0] == 'series' && tag[1] == 'true';

  /// [references], given as [videoEventIds] stores them, in the order the app
  /// shows and plays them.
  ///
  /// New videos are stored at the end, so a list shows the end first unless
  /// its order was arranged by hand ([PlayOrder.manual]) or it is a series,
  /// which always runs from its first episode. [PlayOrder.shuffle] gives a new
  /// order on each call.
  List<String> inPlayOrder(List<String> references) {
    if (isSeries) return List.of(references);
    return switch (playOrder) {
      PlayOrder.chronological ||
      PlayOrder.reverse => references.reversed.toList(),
      PlayOrder.manual => List.of(references),
      PlayOrder.shuffle => List.of(references)..shuffle(),
    };
  }

  /// The episodes of a series in its creator's order: the list's kind-34236
  /// addresses by the list's own author.
  ///
  /// Anything else on the list, such as another creator's video or a video
  /// referenced by event id, is not an episode. Empty for a list whose author
  /// is not known yet.
  List<String> get seriesEpisodes => videoEventIds.where(_isEpisode).toList();

  bool _isEpisode(String reference) {
    final owner = pubkey;
    if (owner == null || owner.isEmpty) return false;
    final prefix =
        '${NIP71VideoKinds.addressableShortVideo}:${owner.toLowerCase()}:';
    return reference.length > prefix.length && reference.startsWith(prefix);
  }

  /// Whether the creator of a series chose which episode covers it.
  ///
  /// [coverEpisode] then says what to show, so the cover follows the episode
  /// and the viewer's content settings. The list publishes no image for it:
  /// clients that read only an image would show it without those settings.
  bool get hasChosenCover {
    final chosen = thumbnailEventId;
    return isSeries && chosen != null && _isEpisode(chosen);
  }

  /// The address of the episode that covers a series: the one its creator
  /// chose while the series still holds it, else the first one. Null without
  /// episodes.
  String? get coverEpisode {
    final episodes = seriesEpisodes;
    return hasChosenCover && episodes.contains(thumbnailEventId)
        ? thumbnailEventId
        : episodes.firstOrNull;
  }

  /// This list without a chosen cover it can no longer carry, else itself.
  ///
  /// A private series does not say which episodes it holds, so it keeps no
  /// cover, and an episode taken out of a series no longer covers it.
  CuratedList withoutLapsedCover() {
    if (!hasChosenCover ||
        (isPublic && videoEventIds.contains(thumbnailEventId))) {
      return this;
    }
    return copyWith(clearImageUrl: true, clearThumbnailEventId: true);
  }

  /// The place of the video at [address] among [seriesEpisodes], counting
  /// from 1, or null when it is not one of them.
  int? episodeNumberOf(String address) {
    final index = seriesEpisodes.indexOf(address);
    return index < 0 ? null : index + 1;
  }

  /// Creates a copy of this list with the given fields replaced.
  ///
  /// Passing `null` leaves a nullable field unchanged. To null one out, set
  /// its `clear*` flag to `true`. Replacing [thumbnailUrls] or
  /// [videoEventIds] also drops [thumbnailVideos] unless new ones are given.
  CuratedList copyWith({
    String? id,
    String? name,
    String? pubkey,
    String? description,
    bool clearDescription = false,
    String? imageUrl,
    bool clearImageUrl = false,
    List<String>? videoEventIds,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isPublic,
    String? nostrEventId,
    bool clearNostrEventId = false,
    bool? pendingRepublish,
    CuratedListEditDraft? localEditDraft,
    bool? hasRelayConflict,
    bool clearLocalEditDraft = false,
    CuratedListVisibility? pendingVisibility,
    bool clearPendingVisibility = false,
    List<String>? pendingPlaintextEventIds,
    List<String>? tags,
    bool? isCollaborative,
    List<String>? allowedCollaborators,
    String? thumbnailEventId,
    bool clearThumbnailEventId = false,
    List<String>? thumbnailUrls,
    List<VideoEvent>? thumbnailVideos,
    PlayOrder? playOrder,
    List<List<String>>? preservedTags,
    List<List<String>>? preservedPrivateTags,
  }) => CuratedList(
    id: id ?? this.id,
    name: name ?? this.name,
    pubkey: pubkey ?? this.pubkey,
    description: clearDescription ? null : description ?? this.description,
    unresolvedDescription: clearDescription || description != null
        ? null
        : unresolvedDescription,
    imageUrl: clearImageUrl ? null : imageUrl ?? this.imageUrl,
    videoEventIds: videoEventIds ?? this.videoEventIds,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    isPublic: isPublic ?? this.isPublic,
    nostrEventId: clearNostrEventId ? null : nostrEventId ?? this.nostrEventId,
    pendingRepublish: pendingRepublish ?? this.pendingRepublish,
    hasRelayConflict: hasRelayConflict ?? this.hasRelayConflict,
    localEditDraft: clearLocalEditDraft
        ? null
        : localEditDraft ?? this.localEditDraft,
    pendingVisibility: clearPendingVisibility
        ? null
        : pendingVisibility ?? this.pendingVisibility,
    pendingPlaintextEventIds:
        pendingPlaintextEventIds ?? this.pendingPlaintextEventIds,
    tags: tags ?? this.tags,
    isCollaborative: isCollaborative ?? this.isCollaborative,
    allowedCollaborators: allowedCollaborators ?? this.allowedCollaborators,
    thumbnailEventId: clearThumbnailEventId
        ? null
        : thumbnailEventId ?? this.thumbnailEventId,
    thumbnailUrls: thumbnailUrls ?? this.thumbnailUrls,
    thumbnailVideos:
        thumbnailVideos ??
        (thumbnailUrls != null || videoEventIds != null
            ? const []
            : this.thumbnailVideos),
    playOrder: playOrder ?? this.playOrder,
    preservedTags: preservedTags ?? this.preservedTags,
    preservedPrivateTags: preservedPrivateTags ?? this.preservedPrivateTags,
  );

  /// Stages a privacy proposal while preserving the last accepted visibility.
  CuratedList stageVisibilityFrom(
    CuratedList accepted, {
    bool stageProposal = false,
    bool relayAccepted = false,
  }) {
    if (CuratedListVisibility.fromList(this) ==
        CuratedListVisibility.fromList(accepted)) {
      return this;
    }
    return copyWith(
      isPublic: accepted.isPublic,
      isCollaborative: accepted.isCollaborative,
      allowedCollaborators: accepted.allowedCollaborators,
      pendingVisibility: stageProposal
          ? CuratedListVisibility.fromList(this, relayAccepted: relayAccepted)
          : null,
    );
  }

  /// Uses only acknowledged privacy recovery, never an unconfirmed proposal.
  CuratedList get publicationTarget {
    final target = pendingVisibility;
    if (target == null) return this;
    if (!target.relayAccepted) {
      return copyWith(clearPendingVisibility: true);
    }
    return copyWith(
      isPublic: target.isPublic,
      isCollaborative: target.isCollaborative,
      allowedCollaborators: target.allowedCollaborators,
      clearPendingVisibility: true,
    );
  }

  /// Converts this list to a JSON map.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'pubkey': pubkey,
    'description': description,
    // The prefs store merges some legacy rows. Persist null to clear any
    // unresolved value when the owner or the signed event resolves it.
    'unresolvedDescription': unresolvedDescription,
    // Distinguish a new explicit edit from a cached legacy placeholder.
    if (isPublic &&
        description != null &&
        _isGeneratedDescription(description!))
      'explicitDescription': true,
    'imageUrl': imageUrl,
    'videoEventIds': videoEventIds,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'isPublic': isPublic,
    'nostrEventId': nostrEventId,
    'pendingRepublish': pendingRepublish,
    if (localEditDraft != null) 'localEditDraft': localEditDraft!.toJson(),
    if (hasRelayConflict) 'hasRelayConflict': true,
    if (pendingVisibility != null)
      'pendingVisibility': pendingVisibility!.toJson(),
    if (pendingPlaintextEventIds.isNotEmpty)
      'pendingPlaintextEventIds': pendingPlaintextEventIds,
    'tags': tags,
    'isCollaborative': isCollaborative,
    'allowedCollaborators': allowedCollaborators,
    'thumbnailEventId': thumbnailEventId,
    'thumbnailUrls': thumbnailUrls,
    'playOrder': playOrder.value,
    if (preservedTags.isNotEmpty) 'preservedTags': preservedTags,
    if (preservedPrivateTags.isNotEmpty)
      'preservedPrivateTags': preservedPrivateTags,
  };

  @override
  List<Object?> get props => [
    id,
    name,
    pubkey,
    description,
    unresolvedDescription,
    imageUrl,
    videoEventIds,
    createdAt,
    updatedAt,
    isPublic,
    nostrEventId,
    pendingRepublish,
    localEditDraft,
    hasRelayConflict,
    pendingVisibility,
    pendingPlaintextEventIds,
    tags,
    isCollaborative,
    allowedCollaborators,
    thumbnailEventId,
    thumbnailUrls,
    thumbnailVideos,
    playOrder,
    preservedTags,
    preservedPrivateTags,
  ];
}

/// A complete privacy target, separate from locally accepted list visibility.
class CuratedListVisibility extends Equatable {
  /// Creates the complete target so privacy and collaboration stay atomic.
  const CuratedListVisibility({
    required this.isPublic,
    required this.isCollaborative,
    required this.allowedCollaborators,
    this.relayAccepted = false,
  });

  /// Captures a list's intended visibility and permissions.
  factory CuratedListVisibility.fromList(
    CuratedList list, {
    bool relayAccepted = false,
  }) => CuratedListVisibility(
    isPublic: list.isPublic,
    isCollaborative: list.isCollaborative,
    allowedCollaborators: List.unmodifiable(list.allowedCollaborators),
    relayAccepted: relayAccepted,
  );

  /// Restores a locally stored proposal.
  factory CuratedListVisibility.fromJson(Map<String, dynamic> json) =>
      CuratedListVisibility(
        isPublic: json['isPublic'] as bool,
        isCollaborative: json['isCollaborative'] as bool,
        allowedCollaborators: List<String>.from(
          json['allowedCollaborators'] as List,
        ),
        relayAccepted: json['relayAccepted'] as bool? ?? false,
      );

  /// Whether the intended item references are public.
  final bool isPublic;

  /// Whether the intended list allows collaboration.
  final bool isCollaborative;

  /// The intended authorized collaborators.
  final List<String> allowedCollaborators;

  /// At least one relay acknowledged this target before it was journaled.
  /// Older JSON defaults to false so ambiguous proposals cannot publish later.
  final bool relayAccepted;

  /// Persists the proposal without altering accepted list fields.
  Map<String, dynamic> toJson() => {
    'isPublic': isPublic,
    'isCollaborative': isCollaborative,
    'allowedCollaborators': allowedCollaborators,
    if (relayAccepted) 'relayAccepted': true,
  };

  @override
  List<Object?> get props => [
    isPublic,
    isCollaborative,
    allowedCollaborators,
    relayAccepted,
  ];
}

/// The accepted baseline and explicit desired value of an unpublished edit.
/// Neither snapshot contains another draft; account identity must agree.
class CuratedListEditDraft extends Equatable {
  /// Captures bounded snapshots without nesting previous attempts.
  CuratedListEditDraft({
    required CuratedList baseline,
    required CuratedList desired,
    bool canReplay = true,
    this.relayBlocked = false,
  }) : canReplay = canReplay && !relayBlocked,
       baseline = _snapshot(baseline),
       desired = _snapshot(desired) {
    if (baseline.authorScopedId != desired.authorScopedId) {
      throw const FormatException('List draft coordinate mismatch');
    }
  }

  /// Restores intent without treating missing or nested data as an empty list.
  factory CuratedListEditDraft.fromJson(Map<String, dynamic> json) =>
      CuratedListEditDraft._restore(json);

  factory CuratedListEditDraft._restore(
    Map<String, dynamic> json, {
    String? unresolvedDescription,
  }) {
    final baseline = json['baseline'] as Map<String, dynamic>;
    final desired = json['desired'] as Map<String, dynamic>;
    if (json['version'] != 1 ||
        baseline['localEditDraft'] != null ||
        desired['localEditDraft'] != null) {
      throw const FormatException('Invalid list edit draft');
    }
    // Keep both snapshots aligned with the visible row. Filtering just one
    // side can invent an edit on a visibility change or lose a later clear.
    CuratedList restore(Map<String, dynamic> snapshot) => CuratedList.fromJson({
      ...snapshot,
      'explicitDescription': true,
      if (unresolvedDescription != null) ...{
        'description': null,
        'unresolvedDescription': unresolvedDescription,
      },
    });

    return CuratedListEditDraft(
      baseline: restore(baseline),
      desired: restore(desired),
      canReplay: json['canReplay'] as bool? ?? true,
      relayBlocked: json['relayBlocked'] as bool? ?? false,
    );
  }

  // A rename queued by an older build copied the same text into both
  // snapshots. A changed description or a private baseline is owner text.
  static bool _inheritsLegacyText(Map<String, dynamic> json, String text) {
    final baseline = json['baseline'] as Map<String, dynamic>;
    final desired = json['desired'] as Map<String, dynamic>;
    return baseline['isPublic'] != false &&
        baseline['explicitDescription'] != true &&
        desired['explicitDescription'] != true &&
        baseline['description'] == text &&
        desired['description'] == text;
  }

  static CuratedList _snapshot(CuratedList list) => list.copyWith(
    clearLocalEditDraft: true,
    hasRelayConflict: false,
    videoEventIds: List.unmodifiable(list.videoEventIds),
    allowedCollaborators: List.unmodifiable(list.allowedCollaborators),
    tags: List.unmodifiable(list.tags),
    thumbnailUrls: List.unmodifiable(list.thumbnailUrls),
    pendingPlaintextEventIds: List.unmodifiable(list.pendingPlaintextEventIds),
    preservedTags: _unmodifiableTags(list.preservedTags),
    preservedPrivateTags: _unmodifiableTags(list.preservedPrivateTags),
  );

  static List<List<String>> _unmodifiableTags(List<List<String>> tags) =>
      List.unmodifiable(tags.map(List<String>.unmodifiable));

  /// A relay blocked this revision. Keep the edit for explicit recovery.
  final bool relayBlocked;

  /// False for blocked drafts and legacy copies without a proven delta.
  /// They require explicit discard/adopt rather than replaying a full snapshot.
  final bool canReplay;

  /// Snapshot against which the owner's edit was made.
  final CuratedList baseline;

  /// Explicit owner intent, including permissions awaiting publication.
  final CuratedList desired;

  /// Persists both sides atomically with the existing account-scoped cache row.
  Map<String, dynamic> toJson() => {
    'version': 1,
    'baseline': baseline.toJson(),
    'desired': desired.toJson(),
    if (!canReplay) 'canReplay': false,
    if (relayBlocked) 'relayBlocked': true,
  };

  @override
  List<Object?> get props => [baseline, desired, canReplay, relayBlocked];
}
