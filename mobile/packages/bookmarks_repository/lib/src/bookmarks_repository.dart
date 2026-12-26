// ABOUTME: Service for the NIP-51 global bookmark list (kind 10003)
// ABOUTME: Reconciles with the relay before every read and every publish

import 'dart:async';
import 'dart:convert';

import 'package:bookmarks_repository/src/bookmark_signer.dart';
import 'package:meta/meta.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

/// An item on the user's NIP-51 bookmark list.
///
/// Models only what this client acts on — which tag name, and which id. The
/// positions after those belong to whoever wrote the tag: NIP-51 puts a relay
/// hint at index 2, NIP-01 the author pubkey at `e[3]`, NIP-10 a marker there
/// with the pubkey at `e[4]`. None of them are read anywhere in the app, and
/// parsing them into fields is what let a republish truncate them (#7137), so
/// they are carried on the source tag array instead — see
/// [BookmarksRepository._publicTags].
@immutable
class BookmarkItem {
  /// Creates a bookmark item.
  const BookmarkItem({required this.type, required this.id});

  /// Reads the tag name and id from a NIP-51 tag, ignoring every later
  /// position. Nothing is lost: the tag itself is what gets republished.
  factory BookmarkItem.fromTag(List<String> tag) =>
      BookmarkItem(type: tag[0], id: tag[1]);

  /// Rebuilds an item from its [toJson] form.
  ///
  /// Snapshots written before #7137 also carry `relay` and `petname` keys;
  /// they are ignored rather than rejected, so an existing cache still loads.
  factory BookmarkItem.fromJson(Map<String, dynamic> json) =>
      BookmarkItem(type: json['type'] as String, id: json['id'] as String);

  /// NIP-51 tag name: `e` (event), `a` (parameterized replaceable),
  /// `t` (hashtag) or `r` (URL).
  final String type;

  /// Event id, article coordinate, hashtag, or URL, depending on [type].
  final String id;

  /// Serializes this item for the SharedPreferences snapshot.
  Map<String, dynamic> toJson() => {'type': type, 'id': id};

  @override
  bool operator ==(Object other) =>
      other is BookmarkItem && other.type == type && other.id == id;

  @override
  int get hashCode => Object.hash(type, id);
}

/// Maps video event ids to the `kind:pubkey:d-tag` coordinate of the video
/// each one is a version of. Ids that are not addressable videos, or that
/// cannot be found, are left out of the result.
///
/// Lets [BookmarksRepository] recognise an `e` item saved before #7135 as the
/// same video as its edited version.
typedef BookmarkVideoAddressResolver =
    Future<Map<String, String>> Function(List<String> eventIds);

/// Outcome of [BookmarksRepository.toggleVideoInGlobalBookmarks].
///
/// Carries the state observed *after* reconciling with the relay, so callers
/// render "Saved" / "Removed" from what actually happened rather than from a
/// local read that predates the sync.
class BookmarkToggleResult {
  /// Creates a toggle outcome.
  const BookmarkToggleResult({
    required this.succeeded,
    required this.wasBookmarked,
    required this.isBookmarked,
    this.failure,
  });

  /// Whether reconciliation confirmed the requested state or a relay accepted
  /// the change.
  final bool succeeded;

  /// Whether the video was bookmarked before the toggle, per the relay.
  final bool wasBookmarked;

  /// Whether the video is bookmarked now. Equals [wasBookmarked] when the
  /// toggle failed, since no relay accepted a new list.
  final bool isBookmarked;

  /// Why the toggle failed, or `null` when [succeeded] is true. Lets the UI
  /// tell "we could not reach the network" apart from publish-leg failures.
  final BookmarkToggleFailure? failure;
}

/// Why a bookmark mutation did not complete.
///
/// Deliberately does not name a member "offline": `noRelays` is also reported
/// for a disposed client, so [couldNotReachRelays] describes what was observed
/// rather than guessing at the device's connectivity.
enum BookmarkToggleFailure {
  /// No relay could be reached, so the current list could not be read.
  couldNotReachRelays,

  /// Relays were reachable but did not answer before the query deadline.
  timedOut,

  /// The list reconciled, but the change failed to complete: auth
  /// disappeared mid-flow, signing failed, the private items could not
  /// be re-encrypted, no relay accepted the publish, or the publish
  /// path threw for another reason.
  publishDidNotComplete,

  /// There is no signed-in identity to read or publish as.
  notAuthenticated,

  /// The list carries NIP-51 private items this client could not read, so the
  /// current state is unknown and any write could disclose one of them.
  privateItemsUnreadable,

  /// Anything else, including an unexpected throw.
  unknown,
}

/// What this client managed to make of a kind-10003's `content`.
enum _PrivateItemsState {
  /// There is nothing encrypted to read.
  none,

  /// The private item array was decrypted and parsed.
  readable,

  /// `content` is non-empty but did not yield items — a payload encrypted to
  /// another key, a signer that declined, or malformed plaintext.
  ///
  /// Distinct from [none] on purpose: treating it as "no private items" is
  /// what lets the write path publish a public duplicate of an item it cannot
  /// see (#7136).
  unreadable,
}

/// The outcome of reading a kind-10003's `content`, returned rather than
/// stored so the caller can apply it without suspending mid-update.
class _PrivateItemsRead {
  const _PrivateItemsRead({required this.state, required this.tags});

  final _PrivateItemsState state;

  /// The decrypted array verbatim, not just the entries this client models.
  /// Re-encrypting from parsed items would silently drop another client's
  /// non-item tags and any tag position past the fourth.
  final List<List<String>> tags;
}

/// Service for the user's NIP-51 global bookmark list (kind 10003).
class BookmarksRepository {
  /// Creates the repository and loads the cached snapshot synchronously,
  /// so [globalBookmarks] is readable before any relay round trip.
  BookmarksRepository({
    required NostrClient nostrClient,
    required BookmarkSigner signer,
    required SharedPreferences prefs,
    DateTime Function() now = DateTime.now,
    BookmarkVideoAddressResolver? resolveVideoAddresses,
  }) : _nostrClient = nostrClient,
       _signer = signer,
       _prefs = prefs,
       _now = now,
       _resolveVideoAddresses = resolveVideoAddresses {
    _loadBookmarksFromSharedPreferences();
  }

  final NostrClient _nostrClient;
  final BookmarkSigner _signer;
  final SharedPreferences _prefs;
  final DateTime Function() _now;
  final BookmarkVideoAddressResolver? _resolveVideoAddresses;

  /// The coordinate of each `e` item's video, as [_resolveVideoAddresses]
  /// reported it. Lives as long as the instance: a version keeps its address.
  /// The public items' entries are also kept on the device, under
  /// [globalBookmarksVideoAddressesStorageKey], so the next instance starts
  /// with them.
  final Map<String, String> _videoAddressByEventId = {};

  /// How long an event id a completed lookup found nothing for waits before
  /// it is looked up again. A relay that times out answers with nothing
  /// rather than an error, so a miss is not taken as final.
  static const videoAddressRetryInterval = Duration(minutes: 10);

  /// How long a save waits for the list read asked again on new connections.
  ///
  /// The slowest such read measured on a phone took 4.6 s (#9335). Past this
  /// the save gives up, since the video's other actions stay locked while it
  /// waits.
  static const freshConnectionReadTimeout = Duration(seconds: 6);

  /// When a completed [_resolveVideoAddresses] call last found nothing for
  /// each event id, so an id that never resolves is not looked up on every
  /// sync.
  final Map<String, DateTime> _videoAddressMissedAt = {};

  /// Set by [dispose]. An operation still in flight then stops writing the
  /// device snapshot, whose keys the next account reuses.
  bool _disposed = false;

  /// Set by [suspend] for the length of an account switch, with the same
  /// effect on the device snapshot as [_disposed].
  bool _suspended = false;

  /// A NIP-01 event id: 64 lowercase hex characters.
  static final _eventIdPattern = RegExp(r'^[0-9a-f]{64}$');

  /// The addressable video kinds NIP-71 defines (34235 and 34236).
  static const Set<int> _addressableVideoKinds = {
    EventKind.videoHorizontal,
    EventKind.videoVertical,
  };

  /// Storage key for the cached public-item snapshot.
  ///
  /// `UserDataCleanupService.userSpecificKeys` references this constant, so
  /// the key is cleared on identity change. The value must not change:
  /// devices already hold their snapshot under it. The snapshot names the
  /// account it was saved for, and one saved for another account is ignored
  /// when loading (#8313).
  static const String globalBookmarksStorageKey = 'global_bookmarks';

  /// Storage key for [_revision] and its complete publish source.
  ///
  /// Persisted next to the snapshot because an in-memory-only watermark is
  /// blank in every [BookmarksRepository] built after the one that saved —
  /// the next app launch, and, until #7596 gave the app one shared instance,
  /// the next share sheet too. That blank watermark is the ordinary
  /// save/close/save loss in #7163. The source tag array and encrypted event
  /// content travel in the same record so that watermark can never authorize
  /// a flattened publish.
  /// Cleared with the snapshot on identity change — see
  /// `UserDataCleanupService.userSpecificKeys`.
  static const String globalBookmarksRevisionStorageKey =
      'global_bookmarks_revision';

  /// Storage key for the coordinates of the public `e` items' videos.
  ///
  /// An event id's coordinate never changes, and a lookup a slow relay leaves
  /// unanswered finds nothing, so a launch that had to ask again would name an
  /// edited video by its old event id. Cleared with the snapshot on identity
  /// change — see `UserDataCleanupService.userSpecificKeys`.
  static const String globalBookmarksVideoAddressesStorageKey =
      'global_bookmarks_video_addresses';

  /// NIP-51 kind for the uncategorized ("global") bookmark list.
  static const int globalBookmarksKind = 10003;

  /// How far past this device's clock a kind-10003 may be stamped.
  ///
  /// A publish goes to the whole pool and only needs `acceptedByAny`, so this
  /// is a best-effort pool-wide compromise rather than any one relay's limit:
  /// Divine's refuses `created_at` more than 60 s ahead, a stricter relay may
  /// refuse sooner, and this device's clock is not the relay's either.
  static const int maxPublishFutureSkew = 30;

  /// The `content` Divine wrote into kind 10003 before it respected NIP-51's
  /// reservation of that field for the encrypted private-item array.
  ///
  /// Carrying an unrecognized `content` through is what protects another
  /// client's ciphertext, but this literal is Divine's own former output and
  /// is not ciphertext. Preserving it would republish the malformed value for
  /// exactly the users who already carry it — every account that saved a
  /// bookmark on an older build.
  static const String _legacyProseContent = 'Divine global bookmarks';

  /// The list's **public** items — the ones carried in `tags`.
  ///
  /// Kept separate from [_privateBookmarks] because this is the sole input to
  /// the published `tags`. A private item that leaked in here would be
  /// republished in the clear, which is the disclosure #7136 is about.
  final List<BookmarkItem> _globalBookmarks = [];

  /// The list's **private** items, decrypted from `content`.
  ///
  /// Never persisted. [SharedPreferences] is unencrypted, so caching these
  /// would move the user's private bookmarks into plaintext local storage —
  /// a disclosure of its own. They are re-read on every sync instead, and
  /// decrypted from the kept ciphertext when a read fails
  /// ([_readKeptPrivateItems]).
  final List<BookmarkItem> _privateBookmarks = [];

  /// [_privateBookmarks]' source array, kept verbatim so a re-encryption
  /// rewrites only the entry being removed. Never persisted, for the same
  /// reason [_privateBookmarks] is not.
  List<List<String>> _privateTags = const [];

  /// [_globalBookmarks]' source array, kept verbatim for the same reason
  /// [_privateTags] is: rebuilding `tags` from parsed items would silently drop
  /// another client's non-item tags and any tag position past the second.
  ///
  /// NIP-51 defines a bookmark item as at most three positions, but NIP-01 puts
  /// the author pubkey at `e[3]` and NIP-10 a marker there with the pubkey at
  /// `e[4]` — positions this client has no reason to model and no right to
  /// delete. Refreshed from the relay before every publish, since every write
  /// path reconciles first. Persisted with [_revision] because the writing
  /// surface builds a new repository per sheet, and a relay may still answer
  /// with the revision the previous sheet replaced.
  List<List<String>> _publicTags = const [];

  /// Whether [_publicTags] and [_lastKnownRemoteContent] describe [_revision].
  ///
  /// Revision records written before the source payload was added still load,
  /// but cannot safely drive a publish while the relay returns an older event.
  bool _publishSourceHydrated = false;

  /// What became of the newest `content` we saw. Drives the write path's
  /// refusal to act on a list it cannot fully see.
  _PrivateItemsState _privateItemsState = _PrivateItemsState.none;

  /// The `content` of the newest kind-10003 we have seen for this user.
  ///
  /// NIP-51 reserves `.content` for the NIP-44-encrypted private item array.
  /// Carried through untouched whenever the private items are not the thing
  /// being changed, so a public-item write can never disturb them — except for
  /// [_legacyProseContent], which is Divine's own malformed output and is
  /// dropped rather than propagated. The ciphertext (never its plaintext) is
  /// persisted with [_revision] because it is already public relay data and is
  /// required to preserve the complete replaceable event across sheet rebuilds,
  /// and to read the private items when the relay cannot be read.
  String _lastKnownRemoteContent = '';

  /// How long a full-settlement "this user has no list" answer is reused
  /// before the next empty answer is confirmed again.
  ///
  /// Reuse, not a query budget. Every sync still queries; what the window
  /// skips is the *second*, full-settlement query that confirms an empty
  /// answer. And it is keyed on a confirmed absence rather than on having
  /// tried: a confirmation that could not settle establishes nothing, so it
  /// opens no window and the next empty answer is confirmed again.
  ///
  /// Bounds two opposing costs: without it a user who genuinely has no
  /// bookmarks pays a full-settlement wait every time Saved opens, and with an
  /// unbounded latch a list created on another device stays invisible for the
  /// life of the service whenever a relay is mute.
  ///
  /// The exact value is uninteresting because this is only ever consulted
  /// after a read came back empty — a user who has bookmarks never reaches it
  /// and pays nothing for it.
  static const absenceConfirmationTtl = Duration(minutes: 5);

  /// How long a confirmed-empty answer may lag behind a local publish.
  ///
  /// Relay `OK` means the event was accepted, not that every later query can
  /// read it back. During that indexing window, an empty answer is not evidence
  /// that the user deleted the list elsewhere; after the window expires, a
  /// confirmed absence is allowed to clear the list normally.
  static const localPublishAbsenceGracePeriod = Duration(seconds: 30);

  /// When a full-settlement read last established that this user has no
  /// kind-10003 at all.
  DateTime? _absenceConfirmedAt;

  /// The kind-10003 revision this device has established — the newest event it
  /// adopted, or the one it last published. `null` once a confirmed-empty
  /// answer established that no list exists.
  ({int createdAt, String id})? _revision;

  /// The locally published revision that is still inside the relay read-after-
  /// write grace period.
  ({int createdAt, String id, DateTime acceptedAt})? _localPublishRevision;

  /// Tail of the serialized operation queue. See [_serialized].
  ///
  /// Depth is not capped. Every leg is individually bounded — a 5 s relay
  /// query, a video lookup for event ids not looked up yet (whatever bounds
  /// [_resolveVideoAddresses] has), a 20 s Keycast `sign_event`, a 15 s
  /// publish — so a caller cannot wait on a hung operation, but it does wait
  /// for each one queued ahead of it. Bounded is not the same as short.
  Future<void> _queue = Future<void>.value();

  /// Runs [operation] only after every operation queued before it.
  ///
  /// Reading and publishing both reach the relay, suspend, and then replace
  /// the whole in-memory list and the persisted snapshot. Left overlapping,
  /// the last one to resume wins whatever revision it happened to read, so a
  /// display read issued before a save lands after it and undoes it (#7163).
  ///
  /// Only the public entry points take this. The private cores they compose
  /// must not, or a toggle would wait on the queue slot it already holds.
  Future<T> _serialized<T>(Future<T> Function() operation) {
    final result = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        result.complete(await operation());
      } catch (error, stackTrace) {
        // Kept off the queue future: letting it reject would strand every
        // operation queued behind this one.
        result.completeError(error, stackTrace);
      }
    });
    return result.future;
  }

  /// NIP-01's order for two versions of a replaceable event: newer
  /// `created_at` first, and on a tie the lexically lower id — the one relays
  /// are told to retain. Sorting the same way keeps this device's idea of the
  /// current revision identical to theirs.
  static int _newestRevisionFirst(Event a, Event b) =>
      a.createdAt != b.createdAt
      ? b.createdAt.compareTo(a.createdAt)
      : a.id.compareTo(b.id);

  /// Whether [event] is an older revision than the one this device already
  /// holds, by that same comparison.
  bool _isStaleRevision(Event event) {
    final revision = _revision;
    if (revision == null) return false;
    if (event.createdAt != revision.createdAt) {
      return event.createdAt < revision.createdAt;
    }
    return event.id.compareTo(revision.id) > 0;
  }

  bool get _hasRecentLocalPublish {
    final revision = _revision;
    final local = _localPublishRevision;
    if (revision == null || local == null) return false;
    if (revision.createdAt != local.createdAt || revision.id != local.id) {
      return false;
    }
    return _now().difference(local.acceptedAt) < localPublishAbsenceGracePeriod;
  }

  /// The `created_at` for the next publish.
  ///
  /// Kind 10003 is normally stamped `now - 30s` for relay clock drift. A
  /// NIP-51 client that does not backdate can therefore hold the current
  /// revision at a timestamp this device's stamp cannot beat, and the relay
  /// keeps the higher `created_at` — so the publish is accepted, the user is
  /// told "Saved", and the merge discards it (#7629). Step past that revision
  /// instead, capped at [maxPublishFutureSkew].
  ///
  /// The cap is best-effort, never a refusal. Adoption applies no upper bound
  /// on how far ahead a revision may be stamped ([_isStaleRevision] only
  /// rejects older), and [_revision] is persisted, so one implausibly
  /// future-dated event — a skewed clock, or milliseconds written as seconds —
  /// would otherwise block every later write on this device until the wall
  /// clock caught up, across restarts. A capped stamp still beats the plain
  /// backdated one everywhere the bogus revision is absent.
  int _nextPublishCreatedAt() {
    final nowSeconds = _now().millisecondsSinceEpoch ~/ 1000;
    final backdated =
        nowSeconds -
        NostrTimestamp.getDriftToleranceForKind(globalBookmarksKind);
    final revision = _revision;
    if (revision == null || backdated > revision.createdAt) return backdated;

    final superseding = revision.createdAt + 1;
    final ceiling = nowSeconds + maxPublishFutureSkew;
    if (superseding <= ceiling) return superseding;

    Log.warning(
      'Cannot stamp past kind 10003 revision ${revision.createdAt}; '
      'publishing at $ceiling, which the relay merge may discard',
      name: 'BookmarksRepository',
      category: LogCategory.system,
    );
    return ceiling;
  }

  /// Whether an empty answer from a partial set of relays still has to be
  /// confirmed before it is believed.
  ///
  /// Always, while this device holds bookmarks an unconfirmed empty would
  /// discard. Otherwise whenever the last confirmation has aged out — the
  /// reinstall case starts with an empty cache, so "nothing to lose" is
  /// exactly when the confirmation matters.
  bool get _mustConfirmAbsence {
    if (_globalBookmarks.isNotEmpty) return true;
    final confirmedAt = _absenceConfirmedAt;
    return confirmedAt == null ||
        _now().difference(confirmedAt) >= absenceConfirmationTtl;
  }

  /// Every bookmark on the list — public items first, then private ones.
  ///
  /// A set literal, so an item held both publicly and privately appears once
  /// ([BookmarkItem] compares on type and id).
  List<BookmarkItem> get globalBookmarks =>
      List.unmodifiable({..._globalBookmarks, ..._privateBookmarks});

  /// Whether the list carries private items this client could not read.
  ///
  /// While true the bookmark state is genuinely unknown: callers must not
  /// render "not saved", and the write path refuses rather than publishing a
  /// public copy of an item it cannot see.
  bool get hasUnreadablePrivateItems =>
      _privateItemsState == _PrivateItemsState.unreadable;

  /// Announces [globalBookmarks] after a sync or a publish replaces the list.
  final _globalBookmarksController =
      StreamController<List<BookmarkItem>>.broadcast();

  /// [globalBookmarks], each time a sync or a publish replaces the list.
  ///
  /// Changes only: a new listener reads [globalBookmarks] for the value it
  /// starts from. A sync that adopts the list it already held still emits, so
  /// a listener compares against what it is showing rather than treating every
  /// event as a difference.
  ///
  /// This is what lets a surface that is already on screen learn about a save
  /// made elsewhere — the share sheet writes through the same instance.
  Stream<List<BookmarkItem>> watchGlobalBookmarks() =>
      _globalBookmarksController.stream;

  /// The bookmarked videos, one reference each, in list order: a video's
  /// `kind:pubkey:d-tag` coordinate when it has one, or its event id.
  ///
  /// An `e` item counts under its video's coordinate once a sync has resolved
  /// it — for a public item, a sync on an earlier instance counts too — so an
  /// item saved before an edit and one saved after it are one video, placed
  /// where the later item is. `a` items for anything but a NIP-71
  /// addressable video, and `t` and `r` items, are not videos, and neither is
  /// an `e` item that is not a well-formed event id: fetched by id, one would
  /// close the relay query for every other video with it.
  List<String> get bookmarkedVideoReferences =>
      List.unmodifiable(_videoReferencesOf(globalBookmarks));

  /// The references in [bookmarkedVideoReferences] that the list holds
  /// publicly, in its `tags`.
  ///
  /// The rest are private, and like the private items themselves they must
  /// not reach unencrypted storage (#11180). A video saved both publicly and
  /// privately is public: its reference is already in the clear.
  Set<String> get publicBookmarkedVideoReferences =>
      Set.unmodifiable(_videoReferencesOf(_globalBookmarks));

  /// The video reference each of [items] names, in list order, each video
  /// once at the position of its latest item.
  Set<String> _videoReferencesOf(Iterable<BookmarkItem> items) {
    final references = <String>{};
    for (final item in items) {
      final reference = switch (item.type) {
        'e' when _eventIdPattern.hasMatch(item.id) =>
          _videoAddressByEventId[item.id] ?? item.id,
        'a' when _isVideoAddress(item.id) => item.id,
        _ => null,
      };
      if (reference == null) continue;
      references
        ..remove(reference)
        ..add(reference);
    }
    return references;
  }

  /// [bookmarkedVideoReferences], each time [watchGlobalBookmarks] announces a
  /// new list.
  Stream<List<String>> watchBookmarkedVideoReferences() =>
      watchGlobalBookmarks().map((_) => bookmarkedVideoReferences);

  static bool _isVideoAddress(String coordinate) =>
      _addressableVideoKinds.contains(AId.fromString(coordinate)?.kind);

  /// Guarded because an operation already in flight can finish after
  /// [dispose] — an account switch tears the instance down mid-publish.
  void _emitGlobalBookmarks() {
    if (_globalBookmarksController.isClosed) return;
    _globalBookmarksController.add(globalBookmarks);
  }

  /// Closes [watchGlobalBookmarks]. Operations still in flight finish; they
  /// just stop announcing, and stop writing the device snapshot.
  void dispose() {
    _disposed = true;
    unawaited(_globalBookmarksController.close());
  }

  /// Stops writing the device snapshot until [resume].
  ///
  /// An account switch calls this on the outgoing account's repository before
  /// the incoming sign-in clears the device-wide keys. The outgoing container
  /// is disposed only after the switch commits, so a sync still in flight
  /// would otherwise save this account's list into the keys the next account
  /// reads (#8313). The list in memory and relay publishes are unaffected.
  void suspend() => _suspended = true;

  /// Undoes [suspend], for a switch that rolled back and left this account
  /// signed in.
  void resume() => _suspended = false;

  /// Reconciles [globalBookmarks] against the user's kind-10003 on the relay.
  ///
  /// Returns `false` when the remote list could not be established — signed
  /// out, no reachable relay, or a timed-out query. **Callers that are about
  /// to publish must not write on `false`**: kind 10003 is replaceable, so
  /// republishing a list this device never reconciled deletes every bookmark
  /// it has not seen.
  ///
  /// A zero-event answer is only trusted when the relay actually answered,
  /// which is why this uses [NostrClient.queryEventsDetailed] rather than
  /// [NostrClient.queryEvents] — the latter cannot tell "you have no
  /// bookmarks" apart from "nobody replied", and treating the second as the
  /// first is precisely how the list gets destroyed.
  ///
  /// Pass [requireAuthoritative] when the result is about to become the base of
  /// a replacing publish. Without it, `true` only means *some* relay answered:
  /// the pool releases a query one second after the first terminal frame, so a
  /// relay that stays connected and never answers is skipped and its copy of
  /// the list is invisible here — indistinguishable from the user having no
  /// bookmarks, and from a newer revision not existing. Republishing on that
  /// answer is what deletes the list. With it, the query holds out for every
  /// relay and an incomplete answer reports `false` instead.
  ///
  /// A non-authoritative read still never *discards* a list on a partial
  /// answer. An empty answer is confirmed against every relay before it is
  /// believed — always while this device holds bookmarks, otherwise whenever
  /// the last confirmed absence is older than [absenceConfirmationTtl].
  /// Inside that window an empty answer is believed on the strength of that
  /// earlier confirmation instead of being re-confirmed; the sync itself is
  /// never skipped. Seeing a list clears the confirmation, so a list that
  /// keeps going missing is re-confirmed every time rather than once per
  /// window. An answer that stays unconfirmed changes nothing. A read that
  /// finds a list keeps the fast trade and pays for none of this.
  ///
  /// On `false` the list stays as this device holds it. Its private items are
  /// never stored in plaintext, so an instance that has not read them yet
  /// decrypts the ciphertext the device kept (#11181). A decrypt that fails
  /// leaves [hasUnreadablePrivateItems] true rather than reading as "no
  /// private items".
  ///
  /// Runs after any bookmark operation already in flight ([_serialized]), so
  /// its answer is applied to — and observed against — that operation's
  /// result rather than interleaved with it.
  Future<bool> syncGlobalBookmarks({bool requireAuthoritative = false}) =>
      _serialized(() async {
        final failure = await _syncGlobalBookmarks(
          requireAuthoritative: requireAuthoritative,
        );
        // Equality to success, never `!= someFailure`: a blacklist would let
        // any failure member added later fall through as "reconciled" and
        // publish kind 10003 from an inconclusive read — the #6966
        // regression.
        if (failure == null) return true;
        if (failure != BookmarkToggleFailure.notAuthenticated) {
          await _readKeptPrivateItems();
        }
        return false;
      });

  /// Decrypts the private items of the revision this device kept, when this
  /// instance has not read the private section yet.
  ///
  /// At most once per instance: afterwards [_privateItemsState] is no longer
  /// [_PrivateItemsState.none]. A Keycast decrypt is a network call, and this
  /// runs inside the operation queue. Nothing is announced on
  /// [watchGlobalBookmarks], because a failed read replaced no list.
  Future<void> _readKeptPrivateItems() async {
    if (_privateItemsState != _PrivateItemsState.none ||
        _lastKnownRemoteContent.isEmpty) {
      return;
    }
    final private = await _readPrivateItems(_lastKnownRemoteContent);
    _privateTags = private.tags;
    _privateBookmarks
      ..clear()
      ..addAll(_itemsFromTags(private.tags));
    _privateItemsState = private.state;
  }

  /// [syncGlobalBookmarks], but reporting *why* it failed.
  ///
  /// Returns `null` on success. Only [toggleVideoInGlobalBookmarks] needs the
  /// reason, so the public surface stays a bool.
  Future<BookmarkToggleFailure?> _syncGlobalBookmarks({
    required bool requireAuthoritative,
  }) async {
    final pubkey = _signer.currentPublicKeyHex;
    if (!_signer.isAuthenticated || pubkey == null) {
      Log.warning(
        'Skipping bookmark sync - user not authenticated',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
      return BookmarkToggleFailure.notAuthenticated;
    }

    try {
      final read = await _readRemoteGlobalBookmarks(
        pubkey,
        requireAuthoritative: requireAuthoritative,
      );
      var events = read.events;
      if (events == null) return read.failure ?? BookmarkToggleFailure.unknown;
      var answeredAuthoritatively = requireAuthoritative;

      if (events.isEmpty && !requireAuthoritative && _mustConfirmAbsence) {
        // Only *some* relay said the list does not exist, and the settle
        // window's latency trade cannot afford to be wrong about that one
        // answer: it is indistinguishable from a relay that stayed mute. Left
        // unchecked it either tells a user with bookmarks that they have none
        // — the reinstall #6627 is about, where the cache is empty too — or
        // overwrites the snapshot Saved falls back to offline. Confirm it
        // against every relay before believing it.
        final confirmation = await _readRemoteGlobalBookmarks(
          pubkey,
          requireAuthoritative: true,
        );
        events = confirmation.events;
        if (events == null) {
          // The absence stamp is deliberately left alone. A confirmation that
          // could not settle establishes nothing, so opening a window on it
          // would let the next partial empty answer through unconfirmed.
          Log.warning(
            'Empty bookmark answer not confirmed by every relay - keeping '
            'the ${globalBookmarks.length} bookmarks this device has',
            name: 'BookmarksRepository',
            category: LogCategory.system,
          );
          return confirmation.failure ?? BookmarkToggleFailure.unknown;
        }
        answeredAuthoritatively = true;
      }

      if (events.isEmpty) {
        if (_hasRecentLocalPublish) {
          Log.info(
            'Ignoring empty kind 10003 answer inside local publish grace '
            'period, keeping ${globalBookmarks.length} bookmarks',
            name: 'BookmarksRepository',
            category: LogCategory.system,
          );
          return null;
        }

        // Nobody holds a list, and — because of the confirmation above — that
        // is either an authoritative answer or one that had nothing to
        // destroy. The first save may create one.
        //
        // Only an authoritative answer renews the absence: stamping an
        // unconfirmed one would slide the window forward on every read, and a
        // session that opens Saved often enough would never re-confirm.
        if (answeredAuthoritatively) _absenceConfirmedAt = _now();
        _globalBookmarks.clear();
        _publicTags = const [];
        _privateBookmarks.clear();
        _privateTags = const [];
        _privateItemsState = _PrivateItemsState.none;
        _lastKnownRemoteContent = '';
        _revision = null;
        _localPublishRevision = null;
        _publishSourceHydrated = true;
      } else {
        // Seeing the event disproves the absence, so the stamp cannot stand.
        // A list whose items are all private has no public tags, leaving
        // [_globalBookmarks] empty while [_lastKnownRemoteContent] holds
        // another client's ciphertext — a stale stamp would let the next
        // partial empty answer through unconfirmed and wipe it.
        _absenceConfirmedAt = null;
        final newest = ([...events]..sort(_newestRevisionFirst)).first;

        // A replaceable event has exactly one current version, so a revision
        // older than the one this device established is never the user's list
        // — it is a copy the relay had not replaced yet. The relay answers
        // `OK` once the event is queued for storage rather than once it is
        // stored, so that copy is what a read right after a save sees.
        // Adopting it would undo the publish (#7163).
        if (_isStaleRevision(newest)) {
          if (!_publishSourceHydrated) {
            Log.warning(
              'Cannot publish from cached kind 10003 revision: its complete '
              'tag and content source is unavailable',
              name: 'BookmarksRepository',
              category: LogCategory.system,
            );
            return BookmarkToggleFailure.unknown;
          }
          final private = await _readPrivateItems(_lastKnownRemoteContent);
          _privateTags = private.tags;
          _privateBookmarks
            ..clear()
            ..addAll(_itemsFromTags(private.tags));
          _privateItemsState = private.state;
          await _resolveEventItemAddresses();
          await _saveVideoAddresses();
          _emitGlobalBookmarks();
          Log.info(
            'Ignoring kind 10003 ${newest.id} - older than the revision this '
            'device holds, keeping ${globalBookmarks.length} bookmarks',
            name: 'BookmarksRepository',
            category: LogCategory.system,
          );
          return null;
        }
        await _adoptGlobalBookmarksFromEvent(newest);
        _localPublishRevision = null;
      }

      await _resolveEventItemAddresses();
      await _saveBookmarksToSharedPreferences(owner: pubkey);
      _emitGlobalBookmarks();

      Log.info(
        'Synced ${globalBookmarks.length} global bookmarks from relay '
        '(${_privateBookmarks.length} private)',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
      return null;
    } on Object catch (e) {
      Log.error(
        'Failed to sync global bookmarks from relay: $e',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
      return BookmarkToggleFailure.unknown;
    }
  }

  /// Learns the video coordinate of each `e` item not resolved yet, so
  /// [isVideoBookmarkedGlobally] and [bookmarkedVideoReferences] can match it
  /// to the video's edited versions.
  ///
  /// Best effort: an item that does not resolve is still matched by its event
  /// id. A coordinate, once found, is kept; an id the lookup found nothing for
  /// is asked about again after [videoAddressRetryInterval], and one whose
  /// lookup threw on the next sync.
  Future<void> _resolveEventItemAddresses() async {
    final resolve = _resolveVideoAddresses;
    if (resolve == null) return;
    final now = _now();
    bool due(String eventId) {
      if (_videoAddressByEventId.containsKey(eventId)) return false;
      final missedAt = _videoAddressMissedAt[eventId];
      return missedAt == null ||
          now.difference(missedAt) >= videoAddressRetryInterval;
    }

    // Only well-formed ids: one a relay cannot parse closes the whole lookup.
    final unresolved = [
      for (final item in globalBookmarks)
        if (item.type == 'e' &&
            _eventIdPattern.hasMatch(item.id) &&
            due(item.id))
          item.id,
    ];
    if (unresolved.isEmpty) return;

    try {
      final found = await resolve(unresolved);
      _videoAddressByEventId.addAll(found);
      for (final eventId in unresolved) {
        if (!found.containsKey(eventId)) _videoAddressMissedAt[eventId] = now;
      }
    } on Object catch (e) {
      Log.warning(
        'Could not resolve the videos of ${unresolved.length} bookmarked '
        'event ids: $e',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
    }
  }

  /// The user's kind-10003 events as the relays report them, or `null` when
  /// the answer was inconclusive — no reachable relay, or a query that timed
  /// out. `null` is never "you have no bookmarks": mistaking the two is what
  /// truncates the list.
  ///
  /// An authoritative read skips the local event cache. The cache is merged in
  /// regardless of settlement, so leaving it on would let a stale locally-held
  /// kind-10003 stand in for a relay answer — and the next publish would
  /// resurrect a list the user had already emptied.
  ///
  /// An authoritative read that a relay did not settle on the shared
  /// connections asks every relay again on new ones, and still needs each of
  /// them to settle there. Divine's relay serves one connection's requests in
  /// order, so the shared connection can hold the read behind a slow request
  /// for minutes while a new one answers in a second or two (#9335).
  /// The retry conservatively needs every relay configured during the read:
  /// the first read can reconnect one, then lose it before it answers. A
  /// configured relay that remains unreachable therefore blocks the retry.
  Future<({List<Event>? events, BookmarkToggleFailure? failure})>
  _readRemoteGlobalBookmarks(
    String pubkey, {
    required bool requireAuthoritative,
  }) async {
    final filters = [
      Filter(kinds: [globalBookmarksKind], authors: [pubkey], limit: 1),
    ];
    // Connectivity can change during reconnect or query-pool waits. Keep all
    // configured relays so one that connected and then dropped cannot vanish
    // from the retry and allow a replacement of a list we never saw.
    final requiredRelays = <String>{
      if (requireAuthoritative) ..._nostrClient.configuredRelays,
    };
    // Status snapshots include newly configured relays, even while connecting.
    // Keep their identities after removal too: a list they did not answer
    // before leaving is still unknown.
    final relayChanges = requireAuthoritative
        ? _nostrClient.relayStatusStream.listen(
            (statuses) => requiredRelays.addAll(statuses.keys),
          )
        : null;
    late ({List<Event> events, bool timedOut, bool noRelays}) result;
    try {
      result = await _nostrClient.queryEventsDetailed(
        filters,
        useCache: !requireAuthoritative,
        requireAllRelaysSettled: requireAuthoritative,
      );
    } finally {
      // The manager owns this broadcast source. Removing our listener is
      // synchronous; its source cleanup must not hold the list read open.
      relayChanges?.cancel().ignore();
    }

    if (requireAuthoritative && result.timedOut && !result.noRelays) {
      Log.info(
        'Authoritative bookmark read did not settle on the shared '
        'connections - asking every relay again on new connections',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
      final fresh = await _nostrClient.queryEventsOnFreshConnections(
        filters,
        timeout: freshConnectionReadTimeout,
        requiredRelays: {
          ...requiredRelays,
          ..._nostrClient.configuredRelays,
        }.toList(),
      );
      result = (
        events: [...result.events, ...fresh.events],
        timedOut: fresh.timedOut,
        noRelays: fresh.noRelays,
      );
    }

    if (result.timedOut || result.noRelays) {
      Log.warning(
        'Bookmark sync inconclusive (timedOut=${result.timedOut}, '
        'noRelays=${result.noRelays}, '
        'requireAuthoritative=$requireAuthoritative) - '
        'remote list left unchanged',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
      // A device with no reachable relay sets *both* flags, so noRelays has to
      // be tested first or offline would always report as a timeout.
      return (
        events: null,
        failure: result.noRelays
            ? BookmarkToggleFailure.couldNotReachRelays
            : BookmarkToggleFailure.timedOut,
      );
    }

    return (
      events: result.events
          .where((event) => event.kind == globalBookmarksKind)
          .toList(),
      failure: null,
    );
  }

  /// If the video is globally bookmarked, removes it; otherwise adds it.
  ///
  /// Pass the video's [addressableId] when it has one. An addressable video
  /// is saved as that coordinate, because an edit republishes it under a new
  /// event id, and removing it drops every item that names it: the
  /// coordinate, [videoEventId], and an event id saved for an earlier version
  /// once a sync has matched it to the coordinate (#7135).
  ///
  /// The direction is decided *after* reconciling with the relay, so a video
  /// bookmarked on another device is removed rather than added a second time.
  /// The returned [BookmarkToggleResult] carries both the reconciled
  /// before-state and the resulting state; callers must not assume the
  /// direction from their own pre-read.
  ///
  /// Reconcile and publish run as one serialized operation ([_serialized]), so
  /// no other read can land between the direction being decided and the new
  /// list being published.
  Future<BookmarkToggleResult> toggleVideoInGlobalBookmarks(
    String videoEventId, {
    String? addressableId,
  }) => _serialized(
    () => _updateVideoBookmark(videoEventId, addressableId),
  );

  /// Sets a video's bookmark to the requested state after reconciliation.
  ///
  /// If another device has already made the requested change, reconciliation
  /// confirms it and no list is published. [addressableId] matches the video
  /// across edits, as in [toggleVideoInGlobalBookmarks].
  Future<BookmarkToggleResult> setVideoBookmarkedGlobally(
    String videoEventId, {
    required bool bookmarked,
    String? addressableId,
  }) => _serialized(
    () => _updateVideoBookmark(
      videoEventId,
      addressableId,
      bookmarked: bookmarked,
    ),
  );

  Future<BookmarkToggleResult> _updateVideoBookmark(
    String videoEventId,
    String? addressableId, {
    bool? bookmarked,
  }) async {
    final failure = await _syncGlobalBookmarks(requireAuthoritative: true);
    final namingItems = _itemsNamingVideo(videoEventId, addressableId);
    final wasBookmarked = namingItems.isNotEmpty;

    if (failure != null) {
      return BookmarkToggleResult(
        succeeded: false,
        wasBookmarked: wasBookmarked,
        isBookmarked: wasBookmarked,
        failure: failure,
      );
    }

    // The list reconciled, but part of it stayed encrypted. Either direction
    // would be a guess: adding could publish an item already held privately,
    // and removing could report "Removed" for one that survives in `content`.
    if (hasUnreadablePrivateItems) {
      return BookmarkToggleResult(
        succeeded: false,
        wasBookmarked: wasBookmarked,
        isBookmarked: wasBookmarked,
        failure: BookmarkToggleFailure.privateItemsUnreadable,
      );
    }

    if (bookmarked == wasBookmarked) {
      return BookmarkToggleResult(
        succeeded: true,
        wasBookmarked: wasBookmarked,
        isBookmarked: wasBookmarked,
      );
    }

    final succeeded = wasBookmarked
        ? await _removeFromGlobalBookmarks(
            namingItems,
            alreadyReconciled: true,
          )
        : await _addToGlobalBookmarks(
            addressableId == null
                ? BookmarkItem(type: 'e', id: videoEventId)
                : BookmarkItem(type: 'a', id: addressableId),
            alreadyReconciled: true,
          );

    return BookmarkToggleResult(
      succeeded: succeeded,
      wasBookmarked: wasBookmarked,
      isBookmarked: succeeded ? !wasBookmarked : wasBookmarked,
      // The read already reconciled, so anything failing past this point is
      // the publish leg: auth disappeared, signing failed, the private items
      // could not be re-encrypted, no relay accepted the publish, or the
      // publish path threw.
      failure: succeeded ? null : BookmarkToggleFailure.publishDidNotComplete,
    );
  }

  /// Add an item to global bookmarks.
  ///
  /// Reconciles with the relay first and refuses to publish if that fails, so
  /// a device whose cache is empty (fresh install, second device) cannot
  /// replace the user's list with a one-item one.
  ///
  /// Pass [alreadyReconciled] only when the caller has just run
  /// [syncGlobalBookmarks] with `requireAuthoritative: true` and the extra
  /// round trip would be redundant. Callers that have not just completed that
  /// authoritative sync must leave it false so this method reconciles first.
  ///
  /// Reconcile and publish run as one serialized operation ([_serialized]).
  Future<bool> addToGlobalBookmarks(
    BookmarkItem item, {
    bool alreadyReconciled = false,
  }) => _serialized(
    () => _addToGlobalBookmarks(item, alreadyReconciled: alreadyReconciled),
  );

  Future<bool> _addToGlobalBookmarks(
    BookmarkItem item, {
    required bool alreadyReconciled,
  }) async {
    try {
      if (!alreadyReconciled &&
          await _syncGlobalBookmarks(requireAuthoritative: true) != null) {
        Log.warning(
          'Not adding to global bookmarks: could not reconcile with relay',
          name: 'BookmarksRepository',
          category: LogCategory.system,
        );
        return false;
      }

      if (hasUnreadablePrivateItems) {
        Log.warning(
          'Not adding to global bookmarks: the list has private items this '
          'client could not read, so a public tag could disclose one',
          name: 'BookmarksRepository',
          category: LogCategory.system,
        );
        return false;
      }

      // Already bookmarked either way. Adding a public tag for an item held
      // privately would publish a bookmark the user chose to keep encrypted.
      if (_globalBookmarks.contains(item) || _privateBookmarks.contains(item)) {
        Log.debug(
          'Item already in global bookmarks: ${item.id}',
          name: 'BookmarksRepository',
          category: LogCategory.system,
        );
        return true;
      }

      final published = await _publishGlobalBookmarks([
        ..._globalBookmarks,
        item,
      ]);
      if (!published) return false;

      Log.info(
        'Added item to global bookmarks: ${item.id}',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );

      return true;
    } on Object catch (e) {
      Log.error(
        'Failed to add to global bookmarks: $e',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
      return false;
    }
  }

  /// Remove an item from global bookmarks.
  ///
  /// Reconciles with the relay first for the same reason as
  /// [addToGlobalBookmarks] — the republished list must be the user's real
  /// one minus [item], not this device's cache minus [item].
  ///
  /// Pass [alreadyReconciled] only when the caller has just run
  /// [syncGlobalBookmarks] with `requireAuthoritative: true` and the extra
  /// round trip would be redundant. Callers that have not just completed that
  /// authoritative sync must leave it false so this method reconciles first.
  ///
  /// Reconcile and publish run as one serialized operation ([_serialized]).
  Future<bool> removeFromGlobalBookmarks(
    BookmarkItem item, {
    bool alreadyReconciled = false,
  }) => _serialized(
    () => _removeFromGlobalBookmarks({
      item,
    }, alreadyReconciled: alreadyReconciled),
  );

  /// Removes every one of [items] in a single publish.
  Future<bool> _removeFromGlobalBookmarks(
    Set<BookmarkItem> items, {
    required bool alreadyReconciled,
  }) async {
    final removedIds = items.map((item) => item.id).join(', ');
    try {
      if (!alreadyReconciled &&
          await _syncGlobalBookmarks(requireAuthoritative: true) != null) {
        Log.warning(
          'Not removing from global bookmarks: could not reconcile with relay',
          name: 'BookmarksRepository',
          category: LogCategory.system,
        );
        return false;
      }

      if (hasUnreadablePrivateItems) {
        Log.warning(
          'Not removing from global bookmarks: the list has private items this '
          'client could not read, so the result could not be reported honestly',
          name: 'BookmarksRepository',
          category: LogCategory.system,
        );
        return false;
      }

      // A private item is removed from the encrypted array. Dropping only a
      // public copy would report "Removed" while every conforming client still
      // shows it bookmarked (#7136) — and the reverse is just as untrue, so an
      // item the pre-fix leak left in *both* halves loses both. `removeWhere`
      // rather than `remove`, which drops only the first of a duplicate pair.
      if (_privateBookmarks.any(items.contains)) {
        final privateCandidate = [..._privateTags]
          ..removeWhere(
            (tag) =>
                tag.length >= 2 &&
                items.contains(BookmarkItem(type: tag[0], id: tag[1])),
          );
        final published = await _publishGlobalBookmarks(
          [..._globalBookmarks]..removeWhere(items.contains),
          privateCandidate: privateCandidate,
        );
        if (!published) return false;

        Log.info(
          'Removed private item from global bookmarks: $removedIds',
          name: 'BookmarksRepository',
          category: LogCategory.system,
        );
        return true;
      }

      // `removeWhere` for the same reason the private path uses it: another
      // client is free to write the same tag twice, and `List.remove` would
      // drop one copy and republish the other while reporting "Removed".
      final candidate = [..._globalBookmarks]..removeWhere(items.contains);
      if (candidate.length == _globalBookmarks.length) {
        Log.warning(
          'Item not found in global bookmarks: $removedIds',
          name: 'BookmarksRepository',
          category: LogCategory.system,
        );
        return false;
      }

      final published = await _publishGlobalBookmarks(candidate);
      if (!published) return false;

      Log.info(
        'Removed item from global bookmarks: $removedIds',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );

      return true;
    } on Object catch (e) {
      Log.error(
        'Failed to remove from global bookmarks: $e',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
      return false;
    }
  }

  /// Every item, public or private, that names the video [videoEventId] is a
  /// version of: that event id, the video's [addressableId], or an event id a
  /// sync resolved to that coordinate.
  ///
  /// Consulting only the public tags is what made a privately-bookmarked video
  /// read as unsaved, and then let a save publish it in the clear (#7136).
  Set<BookmarkItem> _itemsNamingVideo(
    String videoEventId,
    String? addressableId,
  ) {
    bool names(BookmarkItem item) => switch (item.type) {
      'e' =>
        item.id == videoEventId ||
            (addressableId != null &&
                _videoAddressByEventId[item.id] == addressableId),
      'a' => item.id == addressableId,
      _ => false,
    };
    return {
      ..._globalBookmarks.where(names),
      ..._privateBookmarks.where(names),
    };
  }

  /// Whether the video [videoEventId] is a version of is bookmarked, publicly
  /// or privately.
  ///
  /// Pass the video's [addressableId] when it has one, so the edited version
  /// of a bookmarked video reads as saved.
  bool isVideoBookmarkedGlobally(
    String videoEventId, {
    String? addressableId,
  }) => _itemsNamingVideo(videoEventId, addressableId).isNotEmpty;

  // === NOSTR PUBLISHING ===

  /// Publishes [candidate] as the user's kind 10003 and adopts it locally only
  /// once a relay has confirmed acceptance.
  ///
  /// Returns whether a relay accepted the event. On `false` nothing local has
  /// moved: memory and the [SharedPreferences] cache still hold the list this
  /// device last reconciled, so a failed save cannot leave a bookmark that
  /// exists only on this device until the next sync happens to wipe it.
  ///
  /// Acceptance means at least one `OK true`. [NostrClient.publishEvent] would
  /// only prove the frame was handed to a socket, and this result is what the
  /// share sheet turns into "Saved" — a relay-policy rejection has to be able
  /// to say the save did not stick. It is still breadth, not durability: the
  /// relay acknowledges from an in-memory queue and commits afterwards.
  /// Pass [privateCandidate] only when the private items are the thing being
  /// changed; it is re-encrypted and replaces `content`. Leaving it null keeps
  /// the ciphertext byte-for-byte, which is what makes a public-item write
  /// incapable of disturbing another client's private bookmarks.
  Future<bool> _publishGlobalBookmarks(
    List<BookmarkItem> candidate, {
    List<List<String>>? privateCandidate,
  }) async {
    try {
      if (!_signer.isAuthenticated) {
        Log.warning(
          'Cannot publish bookmarks - user not authenticated',
          name: 'BookmarksRepository',
          category: LogCategory.system,
        );
        return false;
      }

      // NIP-51 reserves `content` for the encrypted private item array, so it
      // is either ciphertext or empty — never prose.
      final String content;
      if (privateCandidate == null) {
        content = _lastKnownRemoteContent;
      } else {
        final encrypted = await _encryptPrivateItems(privateCandidate);
        if (encrypted == null) return false;
        content = encrypted;
      }

      final publishedTags = _buildPublishTags(candidate);
      final event = await _signer.createAndSignEvent(
        kind: globalBookmarksKind,
        content: content,
        tags: publishedTags,
        createdAt: _nextPublishCreatedAt(),
      );

      if (event == null) return false;

      final outcome = await _nostrClient.publishEventAwaitOk(event);
      if (!outcome.acceptedByAny) {
        Log.warning(
          'Relay did not accept global bookmarks: ${event.id} '
          '(${outcome.summary})',
          name: 'BookmarksRepository',
          category: LogCategory.system,
        );
        return false;
      }

      // The revision this device now holds. A read that still answers with the
      // one this replaced is stale, not a correction — see [_isStaleRevision].
      _revision = (createdAt: event.createdAt, id: event.id);
      _localPublishRevision = (
        createdAt: event.createdAt,
        id: event.id,
        acceptedAt: _now(),
      );
      _publicTags = publishedTags;
      _publishSourceHydrated = true;
      _globalBookmarks
        ..clear()
        ..addAll(candidate);
      if (privateCandidate != null) {
        _privateTags = privateCandidate;
        _privateBookmarks
          ..clear()
          ..addAll(_itemsFromTags(privateCandidate));
        _lastKnownRemoteContent = content;
        _privateItemsState = privateCandidate.isEmpty
            ? _PrivateItemsState.none
            : _PrivateItemsState.readable;
      }
      await _saveBookmarksToSharedPreferences(owner: event.pubkey);
      _emitGlobalBookmarks();

      Log.debug(
        'Published global bookmarks to Nostr: ${event.id} '
        '(${outcome.summary})',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
      return true;
    } on Object catch (e) {
      Log.error(
        'Failed to publish global bookmarks to Nostr: $e',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
      return false;
    }
  }

  /// Encrypts [items] as the NIP-51 private array, or `null` if the payload
  /// could not be produced **or did not read back**.
  ///
  /// The verification round trip is the point. Kind 10003 is replaceable, so a
  /// re-encryption that silently produced the wrong bytes would destroy
  /// private bookmarks this client cannot reconstruct. Everything else keeps
  /// carrying the original ciphertext untouched.
  Future<String?> _encryptPrivateItems(List<List<String>> items) async {
    // A list with no private items left carries no payload at all, rather than
    // the ciphertext of an empty array.
    if (items.isEmpty) return '';

    final pubkey = _signer.currentPublicKeyHex;
    final identity = _signer.currentIdentity;
    if (pubkey == null || identity == null) return null;

    final plaintext = jsonEncode(items);
    try {
      final ciphertext = await identity.nip44Encrypt(pubkey, plaintext);
      if (ciphertext == null || ciphertext.isEmpty) {
        Log.warning(
          'Signer returned no ciphertext for the private bookmark items',
          name: 'BookmarksRepository',
          category: LogCategory.system,
        );
        return null;
      }

      if (await identity.nip44Decrypt(pubkey, ciphertext) != plaintext) {
        Log.error(
          'Re-encrypted private bookmark items did not read back - '
          'refusing to publish',
          name: 'BookmarksRepository',
          category: LogCategory.system,
        );
        return null;
      }
      return ciphertext;
    } on Object catch (e) {
      Log.error(
        'Failed to encrypt private bookmark items: $e',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
      return null;
    }
  }

  // === NOSTR LOADING ===

  /// Replace the in-memory lists with the contents of a kind-10003 [event].
  ///
  /// Reads both halves NIP-51 defines: the public items in `tags`, and the
  /// private items in `content` — a stringified tag array encrypted to the
  /// author's own key. The ciphertext is still captured verbatim so a
  /// public-item write can republish it untouched.
  ///
  /// Nothing here mutates state until every await has resolved. Decryption
  /// suspends, and syncs are not serialized (#7163), so a `clear()` before the
  /// await and an `addAll` after it would let two adopts interleave into a
  /// duplicated item — which `List.remove` then only half removes, leaving the
  /// relay holding a bookmark the user was told was gone.
  Future<void> _adoptGlobalBookmarksFromEvent(Event event) async {
    final content = event.content == _legacyProseContent ? '' : event.content;
    final private = await _readPrivateItems(content);

    _lastKnownRemoteContent = content;
    _publicTags = [for (final tag in event.tags) List<String>.of(tag)];
    _publishSourceHydrated = true;
    _globalBookmarks
      ..clear()
      ..addAll(_itemsFromTags(event.tags));
    _privateTags = private.tags;
    _privateBookmarks
      ..clear()
      ..addAll(_itemsFromTags(private.tags));
    _privateItemsState = private.state;
    _revision = (createdAt: event.createdAt, id: event.id);
  }

  /// The `tags` array to publish for [candidate], built from the relay's own
  /// array rather than rebuilt from parsed items.
  ///
  /// Walks [_publicTags] once and keeps everything this client did not author:
  /// a tag it does not model passes through untouched, and a modelled tag that
  /// survives the edit is re-emitted whole, so relay hints, NIP-10 markers and
  /// author pubkeys reach the relay as their writer left them. Only a bookmark
  /// being added here has no source tag, and it gets the two positions NIP-51
  /// requires.
  ///
  /// Every surviving source tag is kept, including duplicates whose later
  /// positions differ. The remove path still uses `removeWhere`, so removing
  /// an item removes every source tag for it rather than reporting success
  /// while leaving another copy behind.
  List<List<String>> _buildPublishTags(List<BookmarkItem> candidate) {
    final wanted = candidate.toSet();
    final sourced = <BookmarkItem>{};
    final tags = <List<String>>[];

    for (final tag in _publicTags) {
      if (tag.length < 2 || !_itemTagNames.contains(tag[0])) {
        tags.add(List<String>.of(tag));
        continue;
      }
      final item = BookmarkItem(type: tag[0], id: tag[1]);
      if (wanted.contains(item)) {
        tags.add(List<String>.of(tag));
        sourced.add(item);
      }
    }

    for (final item in candidate) {
      if (sourced.add(item)) tags.add([item.type, item.id]);
    }

    return tags;
  }

  /// The bookmark items among [tags], in order.
  static List<BookmarkItem> _itemsFromTags(List<List<String>> tags) => [
    for (final tag in tags)
      if (tag.length >= 2 && _itemTagNames.contains(tag[0]))
        BookmarkItem.fromTag(tag),
  ];

  /// The NIP-51 tag names this client models as bookmark items: `e` (event),
  /// `a` (addressable coordinate), `t` (hashtag) and `r` (URL). Every other tag
  /// name belongs to whoever wrote it and is carried through untouched.
  static const Set<String> _itemTagNames = {'e', 'a', 't', 'r'};

  /// Decrypts [content] into private items, and reports what happened.
  ///
  /// Returns the items rather than storing them, so the caller can apply the
  /// whole read in one synchronous step.
  ///
  /// NIP-51 encrypts private items to the author's own key, so this needs only
  /// the signer this device already has — every identity that can publish a
  /// bookmark can also decrypt one.
  ///
  /// Both schemes are read. NIP-51 deprecated NIP-04 for this field but tells
  /// clients to detect it by the `iv` marker and decrypt accordingly, and lists
  /// written under it are still live. Refusing them instead left the write path
  /// permanently blocked on a list it could have read.
  Future<_PrivateItemsRead> _readPrivateItems(String content) async {
    const unreadable = _PrivateItemsRead(
      state: _PrivateItemsState.unreadable,
      tags: [],
    );

    if (content.isEmpty) {
      return const _PrivateItemsRead(state: _PrivateItemsState.none, tags: []);
    }

    final pubkey = _signer.currentPublicKeyHex;
    final identity = _signer.currentIdentity;
    if (pubkey == null || identity == null) return unreadable;

    try {
      // A NIP-44 payload is base64, and `?` is outside that alphabet, so the
      // marker cannot appear in one.
      final plaintext = NIP04.isEncrypted(content)
          ? await identity.decrypt(pubkey, content)
          : await identity.nip44Decrypt(pubkey, content);
      if (plaintext == null) {
        Log.warning(
          'Signer could not decrypt the private bookmark items',
          name: 'BookmarksRepository',
          category: LogCategory.system,
        );
        return unreadable;
      }

      final tags = _tagsFromPrivatePayload(plaintext);
      if (tags == null) return unreadable;

      Log.debug(
        'Read ${_itemsFromTags(tags).length} private bookmark items',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
      return _PrivateItemsRead(state: _PrivateItemsState.readable, tags: tags);
    } on Object catch (e) {
      Log.error(
        'Failed to read private bookmark items: $e',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
      return unreadable;
    }
  }

  /// Parses a NIP-51 private payload — a stringified tag array — or `null`
  /// when it is not one.
  static List<List<String>>? _tagsFromPrivatePayload(String plaintext) {
    try {
      final decoded = jsonDecode(plaintext);
      if (decoded is! List) return null;

      final tags = <List<String>>[];
      for (final entry in decoded) {
        if (entry is! List) return null;
        // Rejected rather than filtered. Dropping a non-string would shift
        // every position after it — `['e', id, null, pubkey]` re-encrypts as
        // `['e', id, pubkey]`, promoting the author to the relay hint — and
        // silently rewriting an entry is exactly what carrying the array
        // verbatim exists to prevent.
        if (entry.any((value) => value is! String)) return null;
        tags.add([for (final value in entry) value as String]);
      }
      return tags;
    } on Object catch (_) {
      return null;
    }
  }

  // === STORAGE ===

  /// Load bookmarks from SharedPreferences cache (fast startup).
  ///
  /// The keys are shared by every account on the device, so a snapshot or
  /// revision saved for another account is ignored rather than adopted
  /// (#8313). Ones saved before they carried an owner are still loaded.
  void _loadBookmarksFromSharedPreferences() {
    final owner = _signer.currentPublicKeyHex;
    final globalBookmarksJson = _prefs.getString(globalBookmarksStorageKey);
    if (globalBookmarksJson != null) {
      try {
        final snapshot = jsonDecode(globalBookmarksJson);
        if (_savedForAnotherAccount(snapshot, owner)) {
          Log.warning(
            'Ignoring the cached bookmark list: it was saved for another '
            'account',
            name: 'BookmarksRepository',
            category: LogCategory.system,
          );
        } else {
          // Before #8313 the snapshot was the bare item list.
          final bookmarksData =
              (snapshot is Map ? snapshot['items'] : snapshot) as List<dynamic>;
          _globalBookmarks
            ..clear()
            ..addAll(
              bookmarksData.map(
                (json) => BookmarkItem.fromJson(json as Map<String, dynamic>),
              ),
            );
          Log.debug(
            'Loaded ${_globalBookmarks.length} global bookmarks from storage',
            name: 'BookmarksRepository',
            category: LogCategory.system,
          );
        }
      } on Object catch (e) {
        Log.error(
          'Failed to load global bookmarks: $e',
          name: 'BookmarksRepository',
          category: LogCategory.system,
        );
      }
    }

    final revisionJson = _prefs.getString(globalBookmarksRevisionStorageKey);
    if (revisionJson != null) {
      try {
        final revision = jsonDecode(revisionJson) as Map<String, dynamic>;
        if (_savedForAnotherAccount(revision, owner)) {
          // Adopting it would also make this account's own list look stale.
          Log.warning(
            'Ignoring the cached bookmark revision: it was saved for another '
            'account',
            name: 'BookmarksRepository',
            category: LogCategory.system,
          );
        } else {
          _adoptCachedRevision(revision);
        }
      } on Object catch (e) {
        // A corrupt watermark only costs the staleness guard, so drop it and
        // let the next read establish one rather than failing the load.
        Log.error(
          'Failed to load the global bookmark revision: $e',
          name: 'BookmarksRepository',
          category: LogCategory.system,
        );
      }
    }

    _loadVideoAddresses();
  }

  /// Restores [_revision] and its publish source from a cached [revision]
  /// record. Throws [FormatException] for a malformed tag array.
  void _adoptCachedRevision(Map<String, dynamic> revision) {
    final loadedRevision = (
      createdAt: revision['createdAt'] as int,
      id: revision['id'] as String,
    );
    final publicTags = revision['publicTags'];
    final content = revision['content'];
    if (publicTags is List && content is String) {
      final parsedTags = <List<String>>[];
      for (final entry in publicTags) {
        if (entry is! List || entry.any((value) => value is! String)) {
          throw const FormatException('Invalid cached bookmark tags');
        }
        parsedTags.add([for (final value in entry) value as String]);
      }
      _publicTags = parsedTags;
      _lastKnownRemoteContent = content;
      _publishSourceHydrated = true;
    }
    _revision = loadedRevision;
  }

  /// Whether [cached], a decoded snapshot or revision record, was saved for
  /// an account other than [owner]. Records saved before they carried an
  /// owner name none, and count as this account's.
  static bool _savedForAnotherAccount(Object? cached, String? owner) =>
      cached is Map && cached['owner'] != null && cached['owner'] != owner;

  void _loadVideoAddresses() {
    final json = _prefs.getString(globalBookmarksVideoAddressesStorageKey);
    if (json == null) return;
    try {
      final stored = jsonDecode(json) as Map<String, dynamic>;
      _videoAddressByEventId.addAll({
        for (final MapEntry(:key, :value) in stored.entries)
          key: value as String,
      });
    } on Object catch (e) {
      // Losing them only means asking the relay again on the next sync.
      Log.error(
        'Failed to load bookmarked video coordinates: $e',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
    }
  }

  /// Saves the list to the SharedPreferences cache, stamped with [owner]: the
  /// account whose list was read, or whose signer published it.
  ///
  /// The keys are shared by every account on the device, so this is skipped
  /// once [dispose] has run, while [suspend] holds, and once the signer has
  /// moved to another account: the next account would otherwise find this
  /// list in its keys (#8313).
  Future<void> _saveBookmarksToSharedPreferences({
    required String owner,
  }) async {
    if (!_maySave(owner)) return;
    try {
      await _prefs.setString(
        globalBookmarksStorageKey,
        jsonEncode({
          'owner': owner,
          'items': [for (final item in _globalBookmarks) item.toJson()],
        }),
      );
      // The revision record carries this account's watermark and ciphertext,
      // the half the next account must never inherit.
      if (!_maySave(owner)) return;

      final revision = _revision;
      if (revision == null) {
        // A confirmed-empty answer established there is no list; leaving the
        // old watermark behind would refuse the next one this device adopts.
        await _prefs.remove(globalBookmarksRevisionStorageKey);
      } else {
        await _prefs.setString(
          globalBookmarksRevisionStorageKey,
          jsonEncode({
            'owner': owner,
            'createdAt': revision.createdAt,
            'id': revision.id,
            'publicTags': _publicTags,
            'content': _lastKnownRemoteContent,
          }),
        );
      }
    } on Object catch (e) {
      Log.error(
        'Failed to save bookmarks to SharedPreferences: $e',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
    }
    await _saveVideoAddresses();
  }

  /// Whether a list read or published for [owner] may still be written to
  /// the device.
  bool _maySave(String owner) =>
      !_disposed && !_suspended && _signer.currentPublicKeyHex == owner;

  /// Saves the coordinates of the public `e` items only. Storing a private
  /// item's coordinate would put the fact that it is bookmarked into
  /// unencrypted storage, which is why [_privateBookmarks] is never persisted
  /// either.
  ///
  /// Skipped once [dispose] has run or while [suspend] holds, as the snapshot
  /// is. Not stamped with an owner: a coordinate is only ever looked up for an
  /// item on the loading account's own list, and is dropped from the device
  /// on that account's next save.
  Future<void> _saveVideoAddresses() async {
    if (_disposed || _suspended) return;
    final eventIds = {
      for (final item in _globalBookmarks)
        if (item.type == 'e') item.id,
    };
    final addresses = {
      for (final MapEntry(:key, :value) in _videoAddressByEventId.entries)
        if (eventIds.contains(key)) key: value,
    };
    try {
      if (addresses.isEmpty) {
        await _prefs.remove(globalBookmarksVideoAddressesStorageKey);
        return;
      }
      await _prefs.setString(
        globalBookmarksVideoAddressesStorageKey,
        jsonEncode(addresses),
      );
    } on Object catch (e) {
      Log.error(
        'Failed to save bookmarked video coordinates: $e',
        name: 'BookmarksRepository',
        category: LogCategory.system,
      );
    }
  }
}
