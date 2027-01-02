import 'dart:async';

import 'package:badge_repository/src/badge_account_state_closed_exception.dart';
import 'package:badge_repository/src/badge_account_unavailable_exception.dart';
import 'package:badge_repository/src/badge_coordinate.dart';
import 'package:badge_repository/src/badge_definition_draft.dart';
import 'package:badge_repository/src/badge_dismissal_sync.dart';
import 'package:badge_repository/src/badge_read_incomplete_exception.dart';
import 'package:badge_repository/src/badge_write_refused_exception.dart';
import 'package:badge_repository/src/indexed_badge_discovery.dart';
import 'package:badge_repository/src/nip58_badge_models.dart';
import 'package:badge_repository/src/nip58_badge_parser.dart';
import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:text_sanitizer/text_sanitizer.dart';
import 'package:unified_logger/unified_logger.dart';

typedef BadgeCurrentPubkeyReader = String? Function();

/// Whether [pubkey] is hidden for the current user — blocked, muted, or on
/// the platform blocklist.
///
/// A function rather than the blocklist repository itself: a repository does
/// not depend on another repository, and the app layer already owns the
/// canonical hide set.
typedef BadgeHiddenPubkeyReader = bool Function(String pubkey);

// Trust-safety bulk actions must stay bounded even when a public badge is
// claimed by a very large group. Verify latest profile-badge state in author
// chunks instead of issuing per-claimant REQs.
const int _claimantProfileAuthorChunkSize = 100;
const int _profileBadgeEventsPerAuthorLimit = 10;
const int _detailRecipientCheckLimit = 50;

/// Badges asked about in one read when filling in a profile's badges.
const int _profileBadgeReadChunkSize = 100;

/// Leaves room for definitions that match a chunk without being in it.
const int _profileBadgeReadLimit = 500;

/// Reads the events one filter matches, from the relays or from this device.
typedef _BadgeEventReader = Future<List<Event>> Function(Filter filter);

final _badgeSignaturePattern = RegExp(r'^[0-9a-fA-F]{128}$');

/// Signs a badge event as the current account, or returns null.
///
/// A non-null `createdAt` must be stamped on the event unchanged:
/// [BadgeRepository] refuses an event that carries any other `created_at`.
typedef BadgeEventSigner =
    Future<Event?> Function({
      required int kind,
      required String content,
      required List<List<String>> tags,
      int? createdAt,
    });

class BadgeDashboardData {
  const BadgeDashboardData({
    required this.awarded,
    required this.issued,
    required this.created,
    this.hidden = const [],
  });

  /// Awards addressed to the user that they have not dismissed.
  final List<BadgeAwardViewData> awarded;

  final List<IssuedBadgeViewData> issued;
  final List<CreatedBadgeViewData> created;

  /// Awards the user dismissed for this account.
  ///
  /// Kept alongside [awarded] rather than dropped, so a dismissal made by
  /// accident can be taken back.
  final List<BadgeAwardViewData> hidden;
}

/// A badge definition authored by the current user, with award totals.
class CreatedBadgeViewData {
  /// Creates created-badge view data.
  const CreatedBadgeViewData({
    required this.definition,
    this.awardCount = 0,
    this.recipientPubkeys = const {},
  });

  final Nip58BadgeDefinition definition;

  /// Number of award events published for this badge.
  final int awardCount;

  /// Distinct pubkeys this badge was awarded to.
  ///
  /// Lets a surface that awards one person tell whether they already hold
  /// it, without a second relay read.
  final Set<String> recipientPubkeys;

  /// Number of distinct pubkeys awarded this badge.
  int get recipientCount => recipientPubkeys.length;

  String get coordinate => definition.coordinate;

  /// Badge name, falling back to the identifier when the definition carries
  /// no `name` tag.
  ///
  /// [Nip58BadgeDefinition.dTag] stays raw on the model because the badge
  /// editor republishes it as the event's `d` tag — rewriting a code unit
  /// there would address a different badge. Sanitizing on the way out keeps
  /// the rendered name well-formed without moving the address, the same split
  /// [_definitionNameFromCoordinate] uses.
  String get displayName => definition.name ?? sanitizeUtf16(definition.dTag);
  String? get imageUrl =>
      definition.imageUrl ??
      (definition.thumbnails.isNotEmpty ? definition.thumbnails.first : null);
}

/// One awardee of a badge, with whether they pinned it to their profile.
class BadgeRecipientViewData {
  /// Creates recipient view data.
  const BadgeRecipientViewData({
    required this.pubkey,
    required this.awardEventId,
    required this.isAccepted,
    this.isViewer = false,
  });

  final String pubkey;

  /// The award event that named this recipient.
  final String awardEventId;

  /// Whether this recipient is the current user.
  ///
  /// Revoking yourself also takes your own pin down, which the confirmation
  /// promises only in that case — for anyone else the pin is their event.
  /// Resolved here so the UI does not have to reach for the signed-in pubkey.
  final bool isViewer;

  /// Whether the recipient's profile badge list references this badge's
  /// coordinate.
  ///
  /// Null when acceptance was not resolved for this recipient, which happens
  /// past the recipient-check limit. The recipient stays in the list; only the
  /// status is unknown.
  final bool? isAccepted;
}

/// Everything the badge detail screen renders for one badge coordinate.
class BadgeDetailData {
  /// Creates badge detail data.
  const BadgeDetailData({
    required this.coordinate,
    required this.definition,
    required this.recipients,
    required this.isOwner,
    this.viewerAward,
  });

  final BadgeCoordinate coordinate;

  /// Null when no definition event for [coordinate] could be found.
  final Nip58BadgeDefinition? definition;

  /// The awarded recipients when the viewer is the issuer. Otherwise at most
  /// the viewer's own entry, and empty for guests.
  final List<BadgeRecipientViewData> recipients;

  /// Whether the current user issued this badge and may award or edit it.
  final bool isOwner;

  /// The award naming the current user, when they are an awardee.
  final BadgeAwardViewData? viewerAward;
}

/// What Funnelcake's index says about a badge, shown until its signed events
/// arrive from the relays.
class IndexedProfileBadge {
  IndexedProfileBadge({
    required this.issuerPubkey,
    String? name,
    String? description,
    this.imageUrl,
  }) : name = sanitizeUtf16OrNull(name),
       description = sanitizeUtf16OrNull(description);

  final String issuerPubkey;
  final String? name;
  final String? description;
  final String? imageUrl;
}

class ProfileBadgeViewData {
  const ProfileBadgeViewData({
    required this.badge,
    this.definition,
    this.award,
    this.indexed,
  });

  final Nip58ProfileBadgeRef badge;
  final Nip58BadgeDefinition? definition;
  final Nip58BadgeAward? award;

  /// Fills in for a [definition] or an [award] that has not been read.
  final IndexedProfileBadge? indexed;

  String get awardEventId => badge.awardEventId;
  String get definitionCoordinate => badge.definitionCoordinate;
  String get displayName =>
      definition?.name ??
      indexed?.name ??
      _definitionNameFromCoordinate(definitionCoordinate);
  String? get description => definition?.description ?? indexed?.description;
  String? get imageUrl =>
      definition?.imageUrl ??
      definition?.thumbnails.firstOrNull ??
      indexed?.imageUrl;
  String? get issuerPubkey => award?.event.pubkey ?? indexed?.issuerPubkey;
  List<String> get recipientPubkeys => award?.recipientPubkeys ?? const [];
  List<String> get uniqueRecipientPubkeys {
    final seen = <String>{};
    return [
      for (final pubkey in recipientPubkeys)
        if (pubkey.isNotEmpty && seen.add(pubkey)) pubkey,
    ];
  }
}

class BadgeAwardViewData {
  /// A badge delivered by an award event addressed to the user.
  BadgeAwardViewData({
    required Nip58BadgeAward award,
    this.definition,
    this.isAccepted = false,
    this.isHidden = false,
  }) : award = award,
       definitionCoordinate = award.definitionCoordinate,
       awardEventId = award.event.id,
       awardedAt = award.event.createdAt;

  /// A badge pinned to the user's own profile whose award event could not
  /// be found.
  ///
  /// The award is the issuer's event, so it can disappear — a deletion
  /// request, a banned account, a relay that no longer carries it — while
  /// the pin, which is the user's own event, stays. Without this the badge
  /// renders on their profile with no row anywhere to take it down from.
  const BadgeAwardViewData.pinnedWithoutAward({
    required this.definitionCoordinate,
    required this.awardEventId,
    required this.awardedAt,
    this.definition,
  }) : award = null,
       isAccepted = true,
       // A pin cannot be dismissed: hiding the row is what stranded the
       // badge in the first place.
       isHidden = false;

  /// Null when the award event backing this badge could not be found.
  final Nip58BadgeAward? award;

  final Nip58BadgeDefinition? definition;
  final bool isAccepted;
  final bool isHidden;

  /// Address of the badge, which survives the award event going missing.
  final String definitionCoordinate;

  final String awardEventId;

  /// When the badge arrived — the award's timestamp, or the pin's when the
  /// award is gone. Orders the awarded list.
  final int awardedAt;

  /// Whether the award event behind this badge was found.
  ///
  /// False means the only action that makes sense is removing it: it is
  /// already pinned, and dismissing the row would hide it while leaving it
  /// on the profile.
  bool get hasAwardEvent => award != null;

  String get displayName =>
      definition?.name ?? _definitionNameFromCoordinate(definitionCoordinate);
  String? get imageUrl => definition?.imageUrl;
}

/// One badge the current user has awarded, with everyone who received it.
///
/// Grouped by badge rather than by award event: awarding the same badge to
/// someone a second time is a normal thing to do (their first award may have
/// been dismissed), and listing both would leave a row that can never resolve.
class IssuedBadgeViewData {
  /// Creates issued-badge view data.
  const IssuedBadgeViewData({
    required this.coordinate,
    this.definition,
    this.recipients = const [],
    this.latestAwardedAt = 0,
  });

  /// Address of the awarded badge.
  final String coordinate;

  final Nip58BadgeDefinition? definition;

  /// Every distinct recipient, each against their newest award.
  final List<IssuedBadgeRecipientViewData> recipients;

  /// Timestamp of the newest award for this badge, used for ordering.
  final int latestAwardedAt;

  /// Badge name, falling back to the identifier when no definition loaded.
  String get displayName =>
      definition?.name ?? _definitionNameFromCoordinate(coordinate);
}

class IssuedBadgeRecipientViewData {
  const IssuedBadgeRecipientViewData({
    required this.pubkey,
    required this.isAccepted,
  });

  final String pubkey;

  /// Null when acceptance was not resolved for this recipient — see
  /// [BadgeRecipientViewData.isAccepted].
  final bool? isAccepted;
}

/// Failure to publish profile badges to at least one relay.
///
/// Carries the relay-level [outcome] for logging and triage.
class BadgePublishException implements Exception {
  const BadgePublishException(
    this.message, {
    required this.outcome,
    this.eventKind,
  });

  final String message;
  final PublishOutcome outcome;

  /// The kind of event whose publish failed, when known.
  final int? eventKind;

  @override
  String toString() => 'BadgePublishException: $message';
}

/// Signing was declined or could not complete before the signer timed out.
///
/// An expected interaction failure, not a programming invariant.
class BadgeSigningException implements Exception {
  const BadgeSigningException(this.message);

  final String message;

  @override
  String toString() => 'BadgeSigningException: $message';
}

class BadgeRepository {
  /// Creates a badge repository. [sessionChanges] ends any cached subscription
  /// absence proof, including a sign-out/sign-in to the same account.
  BadgeRepository({
    required NostrClient nostrClient,
    required SharedPreferences sharedPreferences,
    required BadgeCurrentPubkeyReader currentPubkey,
    required BadgeEventSigner signEvent,
    required NostrSigner Function() signer,
    required BadgeAccountStateFactory createAccountState,
    BadgeHiddenPubkeyReader? isHiddenPubkey,
    EventVerifyWorkerSpawner? discoveryVerifierSpawner,
    Iterable<String> discoveryIssuerPubkeys = const [],
    void Function(String owner, Future<void> Function() close)?
    onAccountCreated,
    String? definitionRelayUrl,
    FunnelcakeApiClient? funnelcakeApiClient,
    Stopwatch Function()? stopwatchFactory,
    Stream<void>? sessionChanges,
  }) : _nostrClient = nostrClient,
       _funnelcakeApiClient = funnelcakeApiClient,
       _stopwatchFactory = stopwatchFactory ?? Stopwatch.new,
       _currentPubkey = currentPubkey,
       _signEvent = signEvent,
       _isHiddenPubkey = isHiddenPubkey,
       _discoveryVerifierSpawner = discoveryVerifierSpawner,
       _discoveryIssuerPubkeys = Set.unmodifiable(discoveryIssuerPubkeys),
       _dismissalSync = BadgeDismissalSync(
         client: nostrClient,
         preferences: sharedPreferences,
         signer: signer,
         createAccountState: createAccountState,
         onAccountCreated: onAccountCreated,
       ),
       _definitionRelayUrl = definitionRelayUrl {
    _subscriptionSessionChanges = sessionChanges?.listen(
      (_) => _resetSubscriptionSession(),
    );
  }

  final NostrClient _nostrClient;
  final EventVerifyWorkerSpawner? _discoveryVerifierSpawner;
  Future<EventVerifyWorker?>? _discoveryVerifier;
  final Set<String> _discoveryIssuerPubkeys;

  /// Trusted catalogue API that verifies signatures before serving events.
  final FunnelcakeApiClient? _funnelcakeApiClient;
  final Stopwatch Function() _stopwatchFactory;
  final BadgeCurrentPubkeyReader _currentPubkey;
  final BadgeEventSigner _signEvent;
  final BadgeDismissalSync _dismissalSync;
  Future<void>? _profileBadgeWriteTail;

  /// The latest `created_at` tried for each replaceable event written here:
  /// the owner for a profile badge list, the coordinate for a definition.
  final _attemptedAt = <String, int>{};

  /// How far past this device's clock a replacement may be stamped.
  ///
  /// The same pool-wide margin as `BookmarksRepository.maxPublishFutureSkew`:
  /// Divine's relay refuses `created_at` more than 60 s ahead, a stricter
  /// relay may refuse sooner, and this device's clock is not the relay's.
  /// Unlike bookmarks, a write that would need more is refused rather than
  /// published at the cap: a capped event would lose to the source it read,
  /// or to an earlier attempt that may already be live, dropping the change
  /// the user just made.
  static const _futureBudgetSeconds = 30;

  /// Null leaves awards unfiltered, which is what an anonymous or test
  /// repository wants — there is no blocklist to consult.
  final BadgeHiddenPubkeyReader? _isHiddenPubkey;

  /// Primary relay for public reads, including before sign-in.
  final String? _definitionRelayUrl;

  List<String>? get _publicReadRelays =>
      _definitionRelayUrl == null ? null : [_definitionRelayUrl];

  /// The profile badge list this repository last published, and whose it is.
  ///
  /// `kind:10008` is replaceable, and [NostrClient] deliberately does not
  /// optimistically cache replaceable events — a stale copy would shadow the
  /// real newest one. That leaves a window right after publishing where the
  /// relay has acknowledged the event but does not serve it yet, so a reload
  /// reads back the *previous* list and an accepted badge still renders as
  /// unaccepted until the user refreshes by hand.
  ///
  /// Holding the published list here closes that window. It is not a cache
  /// with a lifetime: a relay event that is newer, or the same second and
  /// first in canonical order, still wins, so it stops mattering as soon as
  /// the relay catches up.
  ({String pubkey, Nip58ProfileBadges badges})? _publishedProfileBadges;

  /// Badge definitions this repository published, keyed by coordinate.
  ///
  /// Same window as [_publishedProfileBadges], for the same reason:
  /// `kind:30009` is parameterized-replaceable, so it is not optimistically
  /// cached either, and an edit would read the previous definition straight
  /// back — the badge would keep its old name until a manual refresh.
  final Map<String, Nip58BadgeDefinition> _publishedDefinitions = {};

  /// How long a definition this device keeps a copy of counts as live while
  /// no relay serves it.
  ///
  /// Divine's relay can take more than a minute to serve an event it has
  /// accepted. Past this, a badge no relay holds was deleted somewhere else.
  static const _publishedDefinitionGrace = Duration(minutes: 5);

  /// Whether [definition] is new enough to count as live while no relay
  /// serves it.
  static bool _mayNotBeServedYet(Event definition) =>
      clock.now().difference(NostrTimestamp.toDateTime(definition.createdAt)) <=
      _publishedDefinitionGrace;

  /// What each definition sent from here that no relay confirmed was built
  /// on, by its event id; null for a new badge.
  ///
  /// Only the confirmation may have been lost, so the next attempt can meet
  /// the last one on a relay; see [_beforeUnconfirmed].
  final Map<String, Event?> _unconfirmedDefinitions = {};

  /// The account last seen to have created a badge, for [isKnownBadgeCreator].
  String? _knownBadgeCreator;

  /// Definitions [hasCreatedBadges] reads. More than one, so a single
  /// unreadable definition does not hide the readable ones behind it.
  static const _createdBadgesProbeLimit = 10;

  /// A just-published subscription event may take a moment to appear in relay
  /// queries. Keep it until the relay supplies the same or a newer event.
  Event? _publishedSubscriptions;
  final StreamController<void> _subscriptionChanges =
      StreamController<void>.broadcast();

  String? _subscriptionAccount;
  int _subscriptionSession = 0;
  int _subscriptionAccountSession = 0;
  final Map<String, Completer<void>> _subscriptionEditTails = {};
  int _subscriptionProof = 0;
  int _subscriptionEdits = 0;
  bool _verifiedEmptySubscriptions = false;
  bool _subscriptionDiscoveryPending = false;
  Event? _observedSubscriptions;
  Future<void>? _subscriptionRevalidation;
  StreamSubscription<void>? _subscriptionSessionChanges;
  bool _disposed = false;

  void _invalidateEmptySubscriptions() {
    _verifiedEmptySubscriptions = false;
    _subscriptionProof++;
  }

  void _resetSubscriptionSession({bool preserveObservedSubscriptions = false}) {
    final pubkey = _currentPubkey();
    if (!preserveObservedSubscriptions || pubkey != _subscriptionAccount) {
      _observedSubscriptions = null;
      _publishedSubscriptions = null;
      _subscriptionAccountSession++;
    }
    _subscriptionAccount = pubkey;
    _subscriptionSession++;
    _subscriptionEdits = 0;
    _subscriptionDiscoveryPending = false;
    _invalidateEmptySubscriptions();
    _subscriptionRevalidation = null;
  }

  String? _syncSubscriptionAccount() {
    final pubkey = _currentPubkey();
    if (pubkey != _subscriptionAccount) _resetSubscriptionSession();
    return pubkey;
  }

  bool _isSubscriptionSessionCurrent(String pubkey, int session) =>
      !_disposed &&
      session == _subscriptionSession &&
      pubkey == _subscriptionAccount &&
      pubkey == _currentPubkey();

  void _revalidateEmptySubscriptions(
    String pubkey,
    int session,
    Duration timeout,
  ) {
    if (_subscriptionRevalidation != null) return;
    final proof = _subscriptionProof;
    late final Future<void> revalidation;
    revalidation = (() async {
      try {
        await loadSubscriptions(requireComplete: true).timeout(timeout);
      } on Object {
        if (_isSubscriptionSessionCurrent(pubkey, session) &&
            proof == _subscriptionProof) {
          _invalidateEmptySubscriptions();
        }
      } finally {
        if (identical(_subscriptionRevalidation, revalidation)) {
          _subscriptionRevalidation = null;
        }
      }
    })();
    _subscriptionRevalidation = revalidation;
    unawaited(revalidation);
  }

  static const _subscriptionsIdentifier = 'divine.badge_subscriptions';

  /// Most recent badge definitions one discovery read asks for.
  static const _discoveryWindowSize = 300;

  /// A relay tag filter matches any d tag. A small window leaves room for
  /// matching revisions alongside events whose first identifier is different.
  static const _detailDefinitionLimit = 32;

  /// Keep one publisher from filling the displayed community gallery.
  static const int _discoveryDefinitionsPerIssuer =
      badgeDiscoveryDefinitionsPerIssuer;

  /// Per-filter deletion limit; a read that fills it is incomplete.
  static const _discoveryDeletionLimit = 1000;

  /// Budget for each discovery read to settle on every relay.
  static const _discoveryReadTimeout = Duration(seconds: 10);

  /// Most accepted holders one community preview shows.
  static const holderPreviewLimit = 3;

  /// How long the ranked index may take before discovery falls back to the
  /// relays.
  ///
  /// The index answers with a ~150 KB page in 0.4–0.9 s on a fast
  /// connection, and slower over a cold mobile connection, while the relay
  /// fallback takes over ten seconds and is not ranked. A cutoff below the
  /// index's own response time sent the first open after a cold start to the
  /// relays every time.
  static const _indexedDiscoveryTimeout = Duration(seconds: 5);
  bool _indexedDiscoveryNotFound = false;

  /// Prefers the ranked index, falling back to verified relay discovery when
  /// it is unavailable, or has no valid definition before viewer filtering.
  /// A 404 is cached for this repository session so refreshes do not
  /// repeatedly wait on an absent route.
  Future<List<IndexedBadgeDiscovery>> loadIndexedDiscovery({
    bool Function()? isActive,
  }) async {
    if (_disposed || !(isActive?.call() ?? true)) return const [];
    List<IndexedBadgeCard>? cards;
    final api = _funnelcakeApiClient;
    if (api != null && !_indexedDiscoveryNotFound) {
      try {
        cards = await api.getBadgeDiscovery().timeout(_indexedDiscoveryTimeout);
      } on FunnelcakeNotConfiguredException {
        // Relay-only environments intentionally have no index.
      } on FunnelcakeApiException catch (error, stackTrace) {
        if (error.statusCode == 404) {
          _indexedDiscoveryNotFound = true;
          Log.info(
            'Badge discovery index ${error.url} returned 404; using relays',
            name: 'BadgeRepository',
            category: LogCategory.system,
          );
        } else {
          Log.warning(
            'Badge discovery index unavailable; using relays',
            name: 'BadgeRepository',
            error: error,
            stackTrace: stackTrace,
          );
        }
      } on Exception catch (error, stackTrace) {
        Log.warning(
          'Badge discovery index unavailable; using relays',
          name: 'BadgeRepository',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    if (_disposed || !(isActive?.call() ?? true)) return const [];
    Future<List<IndexedBadgeDiscovery>> relayFallback() async => [
      for (final definition in await loadPublicDefinitions())
        (definition: definition, videos: const <BadgeVideoPreview>[]),
    ];
    if (cards == null || cards.isEmpty) return relayFallback();
    final result = <IndexedBadgeDiscovery>[];
    var validDefinitions = 0;
    final seen = <String>{};
    final counts = <String, int>{};
    for (final card in cards) {
      final event = card.definition;
      final definition = Nip58BadgeParser.parseDefinition(event);
      if (definition == null ||
          definition.dTag != event.dTagValue ||
          !isBadgePubkey(event.pubkey) ||
          !event.isValid ||
          !_badgeSignaturePattern.hasMatch(event.sig)) {
        Log.warning(
          'Skipping invalid indexed badge ${event.id} from ${pubkeyForLogs(event.pubkey)}',
          name: 'BadgeRepository',
        );
        continue;
      }
      validDefinitions++;
      if ((_isHiddenPubkey?.call(event.pubkey) ?? false) ||
          !seen.add(definition.coordinate)) {
        continue;
      }
      final count = counts.update(
        event.pubkey,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
      if (!_discoveryIssuerPubkeys.contains(event.pubkey) &&
          count > _discoveryDefinitionsPerIssuer) {
        continue;
      }
      result.add((
        definition: definition,
        videos: [
          for (final video in card.videos)
            if (isBadgePubkey(video.id) &&
                isBadgePubkey(video.pubkey) &&
                !(_isHiddenPubkey?.call(video.pubkey) ?? false))
              video,
        ],
      ));
    }
    // A page with nothing valid is as unusable as an empty one. A valid page
    // that viewer policy hides is not, so it does not reach the relays.
    if (validDefinitions == 0) return relayFallback();
    return result;
  }

  /// Recent public and pinned catalogue badge definitions, newest first.
  ///
  /// Needs no signer and drops the viewer's hidden pubkeys. Reads the
  /// recent relay window and pinned issuer catalogues in parallel. A failed
  /// catalogue read leaves the recent window usable. Bounded, issuer-scoped
  /// deletion reads settle pinned issuers first.
  ///
  /// Reuses signatures verified by the relay pool. Otherwise the injected
  /// worker verifies them, with an inline fallback while the repository is
  /// active.
  ///
  /// Throws [BadgeReadIncompleteException] when discovery goes unanswered.
  /// Omits issuers with inconclusive deletion reads. If none can be shown
  /// and a deletion read was inconclusive, the caller must retry.
  Future<List<Nip58BadgeDefinition>> loadPublicDefinitions() =>
      _loadRelayDiscovery();

  /// Appends federated discoveries under the same issuer cap as the index.
  List<Nip58BadgeDefinition> mergeDiscoveryDefinitions(
    List<Nip58BadgeDefinition> primary,
    List<Nip58BadgeDefinition> federated,
  ) => mergeBadgeDiscoveryDefinitions(
    primary,
    federated,
    pinnedIssuers: _discoveryIssuerPubkeys.toSet(),
  );

  /// Supplement the indexed page with definitions on configured external relays.
  Future<List<Nip58BadgeDefinition>> loadFederatedDiscovery() {
    final primary = Uri.tryParse(
      _definitionRelayUrl ?? _nostrClient.defaultRelayUrl,
    );
    final relays = _nostrClient.configuredRelays
        .where((url) => Uri.tryParse(url)?.host != primary?.host)
        .where(_nostrClient.isRelayAllowed)
        .toList();
    return relays.isEmpty
        ? Future.value(const [])
        : _loadRelayDiscovery(externalRelays: relays);
  }

  Future<List<Nip58BadgeDefinition>> _loadRelayDiscovery({
    List<String>? externalRelays,
  }) async {
    final [recentEvents, pinnedEvents] = await Future.wait([
      _readDiscoveryWindow([
        Filter(kinds: [EventKind.badgeDefinition], limit: _discoveryWindowSize),
      ], externalRelays: externalRelays),
      if (externalRelays == null)
        _readPinnedDiscoveryCatalogues()
      else
        Future.value(const <Event>[]),
    ], eagerError: true);
    final events = [
      ...recentEvents
          .where((event) => !(_isHiddenPubkey?.call(event.pubkey) ?? false))
          .take(_discoveryWindowSize),
      ...pinnedEvents,
    ];
    final definitions = <String, Nip58BadgeDefinition>{};
    for (final event in events) {
      final definition = await _verifiedPublicDefinition(event);
      if (definition == null ||
          (_isHiddenPubkey?.call(event.pubkey) ?? false)) {
        continue;
      }
      final previous = definitions[definition.coordinate];
      if (previous == null ||
          _compareReplaceableEvents(event, previous.event) < 0) {
        definitions[definition.coordinate] = definition;
      }
    }
    if (definitions.isEmpty) return const [];

    // Isolate each issuer's deletion window. A publisher flooding their own
    // coordinates can suppress only their badges, never another community.
    final byIssuer = <String, List<Nip58BadgeDefinition>>{};
    for (final definition in definitions.values) {
      (byIssuer[definition.event.pubkey] ??= []).add(definition);
    }
    final pending = [
      for (final issuer in _discoveryIssuerPubkeys)
        if (byIssuer[issuer] case final candidates?)
          MapEntry(issuer, candidates),
      for (final issuer in byIssuer.entries)
        if (!_discoveryIssuerPubkeys.contains(issuer.key)) issuer,
    ].iterator;
    final elapsed = _stopwatchFactory()..start();
    var omittedIssuers = 0;
    void excludeUnsettledIssuer(
      MapEntry<String, List<Nip58BadgeDefinition>> issuer,
      String reason, {
      Object? error,
      StackTrace? stackTrace,
    }) {
      omittedIssuers++;
      for (final definition in issuer.value) {
        definitions.remove(definition.coordinate);
      }
      Log.warning(
        'Omitted badge issuer ${pubkeyForLogs(issuer.key)}: $reason',
        name: 'BadgeRepository',
        category: LogCategory.relay,
        error: error,
        stackTrace: stackTrace,
      );
    }

    Future<void> readIssuerDeletions() async {
      while (!_disposed && pending.moveNext()) {
        final issuer = pending.current;
        final remaining = _discoveryReadTimeout - elapsed.elapsed;
        if (remaining <= Duration.zero) {
          excludeUnsettledIssuer(issuer, 'deletion phase deadline exceeded');
          continue;
        }
        final QueryResult deletions;
        try {
          deletions = await _readDiscoveryIssuerDeletions(
            issuer.key,
            issuer.value,
            remaining,
            externalRelays: externalRelays,
          ).timeout(remaining);
        } on Exception catch (error, stackTrace) {
          excludeUnsettledIssuer(
            issuer,
            'deletion read failed',
            error: error,
            stackTrace: stackTrace,
          );
          continue;
        }
        if (!deletions.isComplete) {
          excludeUnsettledIssuer(
            issuer,
            'incomplete deletion read (${deletions.endedBy.name})',
          );
          continue;
        }
        if (deletions.possiblyCapped ||
            deletions.events.length >= _discoveryDeletionLimit) {
          excludeUnsettledIssuer(issuer, 'deletion read reached its cap');
          continue;
        }
        final coordinatesByEventId = {
          for (final candidate in issuer.value)
            candidate.event.id: candidate.coordinate,
        };
        for (final deletion in deletions.events) {
          if (deletion.kind != EventKind.eventDeletion ||
              deletion.pubkey != issuer.key) {
            continue;
          }
          final targets = <String>{};
          for (final tag in deletion.tags) {
            switch (tag) {
              case ['a', final coordinate, ...]:
                final candidate = definitions[coordinate];
                if (candidate != null &&
                    candidate.event.pubkey == issuer.key &&
                    deletion.createdAt >= candidate.event.createdAt) {
                  targets.add(coordinate);
                }
              case ['e', final eventId, ...]:
                final coordinate = coordinatesByEventId[eventId];
                if (coordinate != null && definitions.containsKey(coordinate)) {
                  targets.add(coordinate);
                }
            }
          }
          if (targets.isEmpty) continue;

          final verificationBudget = _discoveryReadTimeout - elapsed.elapsed;
          bool? valid;
          if (verificationBudget > Duration.zero) {
            valid = await _isVerifiedBadgeEvent(deletion)
                .then<bool?>((verified) => verified)
                .timeout(verificationBudget, onTimeout: () => null);
          }
          if (valid == null || elapsed.elapsed >= _discoveryReadTimeout) {
            excludeUnsettledIssuer(
              issuer,
              'deletion verification deadline exceeded',
            );
            break;
          }
          if (!valid) continue;
          targets.forEach(definitions.remove);
        }
      }
    }

    // Both fan-out and the whole phase are bounded, including queued issuers.
    await Future.wait(List.generate(4, (_) => readIssuerDeletions()));
    if (_disposed) return const [];
    if (omittedIssuers > 0) {
      Log.warning(
        'Badge discovery omitted $omittedIssuers of ${byIssuer.length} issuers',
        name: 'BadgeRepository',
        category: LogCategory.relay,
      );
    }
    final newest = definitions.values.toList()
      ..sort((a, b) {
        final recency = b.event.createdAt.compareTo(a.event.createdAt);
        return recency != 0 ? recency : a.coordinate.compareTo(b.coordinate);
      });
    final counts = <String, int>{};
    for (final definition in newest) {
      final issuer = definition.event.pubkey;
      counts[issuer] = (counts[issuer] ?? 0) + 1;
      if (!_discoveryIssuerPubkeys.contains(issuer) &&
          counts[issuer]! > _discoveryDefinitionsPerIssuer) {
        definitions.remove(definition.coordinate);
      }
    }
    final visible =
        definitions.values
            .where((d) => !(_isHiddenPubkey?.call(d.event.pubkey) ?? false))
            .toList(growable: false)
          ..sort((a, b) {
            final recency = b.event.createdAt.compareTo(a.event.createdAt);
            return recency != 0
                ? recency
                : a.coordinate.compareTo(b.coordinate);
          });
    if (visible.isEmpty && omittedIssuers > 0) {
      throw const BadgeReadIncompleteException(
        'Public badge deletions could not be confirmed',
      );
    }
    return visible;
  }

  Future<QueryResult> _readDiscoveryIssuerDeletions(
    String issuer,
    List<Nip58BadgeDefinition> candidates,
    Duration timeout, {
    List<String>? externalRelays,
  }) => _nostrClient.readEvents(
    [
      Filter(
        kinds: [EventKind.eventDeletion],
        authors: [issuer],
        a: candidates.map((d) => d.coordinate).toList(),
        since: candidates
            .map((d) => d.event.createdAt)
            .reduce((a, b) => a < b ? a : b),
        limit: _discoveryDeletionLimit,
      ),
      // NIP-09 event-ID deletions apply even with an earlier clock.
      Filter(
        kinds: [EventKind.eventDeletion],
        authors: [issuer],
        e: candidates.map((d) => d.event.id).toList(),
        limit: _discoveryDeletionLimit,
      ),
    ],
    tempRelays: externalRelays == null
        ? _publicReadRelays
        : [...?_publicReadRelays, ...externalRelays],
    relayTypes: _definitionRelayUrl == null && externalRelays == null
        ? RelayType.all
        : RelayType.onlyTemp,
    useCache: false,
    timeout: timeout,
    requireAllRelaysSettled: true,
    maxCollectedEvents: _discoveryDeletionLimit,
  );

  Future<List<Event>> _readDiscoveryWindow(
    List<Filter> filters, {
    List<String>? externalRelays,
  }) async {
    final result = await _nostrClient.readEvents(
      filters,
      tempRelays: externalRelays ?? _publicReadRelays,
      relayTypes: _definitionRelayUrl == null && externalRelays == null
          ? RelayType.all
          : RelayType.onlyTemp,
      useCache: false,
      timeout: _discoveryReadTimeout,
      requireAllRelaysSettled: true,
      maxCollectedEvents: _discoveryWindowSize,
    );
    // A settled, capped recency window is expected for a busy directory.
    if (!result.isComplete) {
      throw const BadgeReadIncompleteException(
        'Public badges could not be completely loaded',
      );
    }
    return result.events;
  }

  Future<Nip58BadgeDefinition?> _verifiedPublicDefinition(
    Event event, {
    BadgeCoordinate? coordinate,
  }) async {
    final definition = Nip58BadgeParser.parseDefinition(event);
    if (definition == null ||
        definition.dTag != event.dTagValue ||
        !isBadgePubkey(event.pubkey) ||
        (coordinate != null && definition.coordinate != coordinate.value) ||
        !await _isVerifiedBadgeEvent(event)) {
      return null;
    }
    return definition;
  }

  Future<bool> _isVerifiedBadgeEvent(Event event) async {
    if (_disposed || !event.isValid) return false;
    if (event.hasVerifiedSignature) return true;
    final spawner = _discoveryVerifierSpawner;
    if (spawner == null) return event.isSigned;
    final verifier = await (_discoveryVerifier ??= _spawnDiscoveryVerifier(
      spawner,
      event.pubkey,
    ));
    if (_disposed) return false;
    if (verifier == null) return event.isSigned;
    try {
      final verified = await verifier.verify(event.toJson());
      return !_disposed && verified;
    } on Object {
      // A closing worker fails its pending requests. Only a live repository
      // can fall back to inline signature verification.
      return !_disposed && event.isSigned;
    }
  }

  Future<EventVerifyWorker?> _spawnDiscoveryVerifier(
    EventVerifyWorkerSpawner spawner,
    String issuer,
  ) async {
    try {
      final verifier = await spawner();
      if (_disposed) {
        verifier.close();
        return null;
      }
      return verifier;
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Badge signature worker unavailable for ${pubkeyForLogs(issuer)}; '
        'using signature verification on the calling isolate',
        name: 'BadgeRepository',
        category: LogCategory.relay,
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Up to [holderPreviewLimit] visible accepted holders from the indexed
  /// API: a preview, never the complete membership.
  ///
  /// Returns an empty list when no API client is configured or the issuer is
  /// hidden. Throws the [FunnelcakeException] from
  /// [FunnelcakeApiClient.getBadgeHolderPreview].
  Future<List<String>> loadHolderPreview(BadgeCoordinate coordinate) async {
    final api = _funnelcakeApiClient;
    if (api == null || (_isHiddenPubkey?.call(coordinate.pubkey) ?? false)) {
      return const [];
    }
    final holders = await api.getBadgeHolderPreview(
      creatorPubkey: coordinate.pubkey,
      dTag: coordinate.identifier,
    );
    return withoutHiddenPubkeys(
      holders.where(isBadgePubkey).toSet(),
    ).take(holderPreviewLimit).toList(growable: false);
  }

  /// Definitions published by [issuerPubkeys], sorted by name.
  ///
  /// Reads the API catalogue first, including every cursor page. Only an API
  /// failure triggers a relay walk; an empty HTTP success is authoritative.
  /// Throws [BadgeReadIncompleteException] when that fallback is incomplete.
  Future<List<Nip58BadgeDefinition>> loadDefinitionsByIssuers(
    Iterable<String> issuerPubkeys,
  ) async {
    final definitions = <String, Nip58BadgeDefinition>{};
    for (final issuer in issuerPubkeys.toSet()) {
      if (!isBadgePubkey(issuer)) continue;
      final events = await _loadIssuerDefinitions(issuer);
      for (final definition in _newestDefinitionPerIdentifier(events)) {
        definitions[definition.coordinate] = definition;
      }
    }
    return definitions.values.toList(growable: false)
      ..sort((a, b) => (a.name ?? a.dTag).compareTo(b.name ?? b.dTag));
  }

  Future<List<Event>> _readPinnedDiscoveryCatalogues() async {
    final reads = await Future.wait([
      for (final issuer in _discoveryIssuerPubkeys)
        if (isBadgePubkey(issuer) && !(_isHiddenPubkey?.call(issuer) ?? false))
          _readPinnedDiscoveryCatalogue(issuer),
    ]);
    return reads.expand((events) => events).toList();
  }

  Future<List<Event>> _readPinnedDiscoveryCatalogue(String issuer) async {
    final elapsed = _stopwatchFactory()..start();
    try {
      return await _loadIssuerDefinitions(
        issuer,
        discoveryElapsed: elapsed,
      ).timeout(_discoveryReadTimeout);
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'Pinned badge catalogue unavailable for ${pubkeyForLogs(issuer)}',
        name: 'BadgeRepository',
        category: LogCategory.relay,
        error: error,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }

  Future<List<Event>> _loadIssuerDefinitions(
    String issuer, {
    Stopwatch? discoveryElapsed,
  }) async {
    Duration remainingDiscoveryBudget() =>
        _discoveryReadTimeout - (discoveryElapsed?.elapsed ?? Duration.zero);

    final api = _funnelcakeApiClient;
    (Exception, StackTrace)? apiFailure;
    if (api != null) {
      try {
        return await _loadApiDefinitions(
          api,
          issuer,
          budget: discoveryElapsed == null
              ? const Duration(seconds: 15)
              : remainingDiscoveryBudget(),
        );
      } on Exception catch (error, stackTrace) {
        apiFailure = (error, stackTrace);
      }
    }
    final relayBudget = remainingDiscoveryBudget();
    if (relayBudget <= Duration.zero) {
      throw TimeoutException('Pinned badge catalogue deadline exceeded');
    }
    if (apiFailure case (final error, final stackTrace)) {
      Log.warning(
        'Badge catalogue API failed for ${pubkeyForLogs(issuer)}; '
        'using relay fallback',
        name: 'BadgeRepository',
        category: LogCategory.relay,
        error: error,
        stackTrace: stackTrace,
      );
    }
    final result = await _nostrClient.readAllEvents(
      Filter(authors: [issuer], kinds: [EventKind.badgeDefinition]),
      timeout: relayBudget,
      tempRelays: _publicReadRelays,
    );
    if (!result.isComplete) {
      throw const BadgeReadIncompleteException(
        'Badge definitions could not be fully loaded',
      );
    }
    return result.events.where((event) => event.pubkey == issuer).toList();
  }

  Future<List<Event>> _loadApiDefinitions(
    FunnelcakeApiClient api,
    String issuer, {
    required Duration budget,
  }) async {
    // Bound the whole walk, rather than multiplying the client's retry budget
    // by the number of pages. A timed-out request cannot start another page.
    final stopwatch = _stopwatchFactory()..start();
    final events = <Event>[];
    final cursors = <String>{};
    String? cursor;
    for (var pageNumber = 0; pageNumber < 50; pageNumber++) {
      final remaining = budget - stopwatch.elapsed;
      if (remaining <= Duration.zero) {
        throw TimeoutException('Badge catalogue API deadline exceeded');
      }
      final page = await api
          .getBadgeDefinitions(issuer: issuer, cursor: cursor)
          .timeout(remaining);
      if (page.badges.length > 100) {
        throw const FormatException('Badge catalogue page exceeds its limit');
      }
      for (final event in page.badges) {
        // The API verifies Schnorr signatures before serving its signed events.
        // Repeating the pure-Dart curve math here blocks browser rendering for
        // seconds. Keep the raw signature and verify the hash and scope locally.
        if (event.pubkey != issuer ||
            event.kind != EventKind.badgeDefinition ||
            !event.isValid ||
            !_badgeSignaturePattern.hasMatch(event.sig) ||
            Nip58BadgeParser.parseDefinition(event) == null) {
          throw const FormatException('Invalid signed badge definition');
        }
        events.add(event);
      }
      cursor = page.nextCursor;
      if (cursor == null) return events;
      if (cursor.isEmpty || !cursors.add(cursor)) {
        throw const FormatException('Badge catalogue cursor did not advance');
      }
    }
    throw const BadgeReadIncompleteException(
      'Badge catalogue API pagination limit exceeded',
    );
  }

  /// Every currently accepted holder with an issuer-signed award.
  ///
  /// An incomplete relay walk is an error: returning the partial set would
  /// misrepresent a large badge as having no further holders. Throws
  /// [BadgeReadIncompleteException] when awards, revocations or profiles
  /// cannot be completely read.
  Future<Set<String>> loadAcceptedHolders(BadgeCoordinate coordinate) =>
      _loadAcceptedHolders(coordinate, tempRelays: _publicReadRelays);

  Future<Set<String>> _loadAcceptedHolders(
    BadgeCoordinate coordinate, {
    List<String>? tempRelays,
    void Function()? ensureCurrent,
    Duration Function()? remainingBudget,
  }) async {
    ensureCurrent?.call();
    final awardsPage = await _nostrClient.readAllEvents(
      Filter(
        authors: [coordinate.pubkey],
        kinds: [EventKind.badgeAward],
        a: [coordinate.value],
      ),
      tempRelays: tempRelays,
      timeout: remainingBudget?.call() ?? const Duration(minutes: 2),
    );
    ensureCurrent?.call();
    if (!awardsPage.isComplete) {
      throw const BadgeReadIncompleteException(
        'Badge holders could not be fully loaded',
      );
    }
    final awardIds = awardsPage.events.map((event) => event.id).toList();
    final revokedIds = <String>{};
    for (var i = 0; i < awardIds.length; i += 100) {
      ensureCurrent?.call();
      final deletions = await _nostrClient.readAllEvents(
        Filter(
          authors: [coordinate.pubkey],
          kinds: [EventKind.eventDeletion],
          e: awardIds.skip(i).take(100).toList(),
        ),
        tempRelays: tempRelays,
        timeout: remainingBudget?.call() ?? const Duration(minutes: 2),
      );
      ensureCurrent?.call();
      if (!deletions.isComplete) {
        throw const BadgeReadIncompleteException(
          'Badge revocations could not be fully loaded',
        );
      }
      // NIP-09 honors a deletion only from the original author.
      for (final deletion in deletions.events) {
        if (deletion.pubkey != coordinate.pubkey) continue;
        for (final tag in deletion.tags) {
          if (tag.length >= 2 && tag[0] == 'e') revokedIds.add(tag[1]);
        }
      }
    }
    final awarded = <String>{};
    for (final event in awardsPage.events) {
      // An award counts only when the badge's own issuer signed it.
      if (event.pubkey != coordinate.pubkey) continue;
      if (revokedIds.contains(event.id)) continue;
      final award = Nip58BadgeParser.parseAward(event);
      if (award?.definitionCoordinate == coordinate.value) {
        awarded.addAll(award!.recipientPubkeys.where(isBadgePubkey));
      }
    }
    // Blocked, muted and platform-blocklisted accounts stay out of the public
    // holder list and of subscribers' Following, as in other user lists.
    final isHiddenPubkey = _isHiddenPubkey;
    if (isHiddenPubkey != null) awarded.removeWhere(isHiddenPubkey);
    if (awarded.isEmpty) return const {};
    final profiles = await _completeProfileBadgesByPubkeyChunked(
      awarded,
      tempRelays: tempRelays,
      ensureCurrent: ensureCurrent,
      remainingBudget: remainingBudget,
    );
    return Set.unmodifiable({
      for (final entry in profiles.entries)
        if (_containsBadgeCoordinateValue(entry.value, coordinate.value))
          entry.key,
    });
  }

  /// [pubkeys] without the accounts this viewer hides, in their given order.
  ///
  /// Applies the same filter as [loadAcceptedHolders], for holder sets that
  /// come from somewhere other than a relay walk.
  List<String> withoutHiddenPubkeys(Iterable<String> pubkeys) {
    final isHiddenPubkey = _isHiddenPubkey;
    return [
      for (final pubkey in pubkeys)
        if (isHiddenPubkey == null || !isHiddenPubkey(pubkey)) pubkey,
    ];
  }

  /// Every accepted holder of the badges the current account subscribes to.
  ///
  /// Empty when signed out or subscribed to nothing. Throws when the
  /// subscription list or a holder set cannot be fully loaded within [timeout].
  /// At most two badge holder walks run concurrently. Throws
  /// [BadgeReadIncompleteException] for incomplete reads and
  /// [TimeoutException] when the overall budget expires.
  ///
  /// A completed empty subscription read is reused within this account's
  /// session while one background read revalidates it. Failure revokes that
  /// shortcut; an observed subscription notifies [subscriptionChanges].
  Future<Set<String>> loadSubscribedHolders({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final pubkey = _syncSubscriptionAccount();
    if (pubkey == null || pubkey.isEmpty) return const {};
    final session = _subscriptionSession;
    final proof = _subscriptionProof;
    if (_verifiedEmptySubscriptions) {
      _revalidateEmptySubscriptions(pubkey, session, timeout);
      return const {};
    }
    var expired = false;
    final elapsed = _stopwatchFactory()..start();
    Duration remainingBudget() {
      final remaining = timeout - elapsed.elapsed;
      if (remaining <= Duration.zero) {
        expired = true;
        throw TimeoutException('Badge subscriptions could not be fully loaded');
      }
      return remaining;
    }

    Future<Set<String>> load() async {
      final subscriptions = (await NostrClient.readForDisplay(
        () => _loadSubscriptions(
          requireComplete: true,
          callerAwaiting: () => !expired,
        ),
      )).toList();
      if (expired || !_isSubscriptionSessionCurrent(pubkey, session)) {
        throw const BadgeReadIncompleteException(
          'Badge subscription read was superseded',
        );
      }
      if (subscriptions.isEmpty) {
        if (proof != _subscriptionProof) {
          throw const BadgeReadIncompleteException(
            'Badge subscriptions changed during the read',
          );
        }
        if (_subscriptionEdits == 0) {
          _verifiedEmptySubscriptions = true;
          _subscriptionDiscoveryPending = true;
        }
        return const {};
      }
      final holders = <String>{};
      // Leave the client's remaining query slots available for other screens.
      for (var offset = 0; offset < subscriptions.length; offset += 2) {
        if (expired) break;
        final batch = subscriptions.skip(offset).take(2);
        final results = await Future.wait(
          batch.map(
            (coordinate) => _loadAcceptedHolders(
              coordinate,
              remainingBudget: remainingBudget,
              ensureCurrent: () {
                if (expired ||
                    !_isSubscriptionSessionCurrent(pubkey, session)) {
                  throw const BadgeReadIncompleteException(
                    'Badge holder read was superseded',
                  );
                }
              },
            ),
          ),
        );
        if (!_isSubscriptionSessionCurrent(pubkey, session)) {
          throw const BadgeReadIncompleteException(
            'Badge holder read was superseded',
          );
        }
        results.forEach(holders.addAll);
      }
      return Set.unmodifiable(holders);
    }

    return load().timeout(
      timeout,
      onTimeout: () {
        // In-flight relay reads settle themselves; do not queue another batch.
        expired = true;
        if (_isSubscriptionSessionCurrent(pubkey, session) &&
            proof == _subscriptionProof &&
            _subscriptionCoordinates(_observedSubscriptions).isEmpty) {
          _subscriptionDiscoveryPending = true;
        }
        throw TimeoutException('Badge subscriptions could not be fully loaded');
      },
    );
  }

  /// Public, account-synced badge subscriptions stored in a NIP-78 event.
  ///
  /// Throws [BadgeReadIncompleteException] when [requireComplete] is true
  /// and the relays do not settle the subscription read, or when a session
  /// change supersedes the read.
  Future<Set<BadgeCoordinate>> loadSubscriptions({
    bool requireComplete = false,
  }) => _loadSubscriptions(requireComplete: requireComplete);

  Future<Set<BadgeCoordinate>> _loadSubscriptions({
    required bool requireComplete,
    bool Function()? callerAwaiting,
  }) async {
    final pubkey = _requireCurrentPubkey();
    _syncSubscriptionAccount();
    final session = _subscriptionSession;
    final filters = [
      Filter(
        authors: [pubkey],
        kinds: [EventKind.appSpecificData],
        d: [_subscriptionsIdentifier],
        limit: 10,
      ),
    ];
    final List<Event> events;
    if (requireComplete) {
      final result = await _nostrClient.queryEventsDetailed(
        filters,
        requireAllRelaysSettled: true,
        acceptRelayClosedWhenOthersAnswered: true,
      );
      if (result.timedOut || result.noRelays) {
        throw const BadgeReadIncompleteException(
          'Badge subscriptions could not be fully loaded',
        );
      }
      events = result.events;
    } else {
      events = await _nostrClient.queryEvents(filters);
    }
    if (!_isSubscriptionSessionCurrent(pubkey, session)) {
      throw const BadgeReadIncompleteException(
        'Badge subscription read was superseded',
      );
    }
    final matching =
        events
            .where(
              (event) =>
                  event.pubkey == pubkey &&
                  event.tags.any(
                    (tag) =>
                        tag.length >= 2 &&
                        tag[0] == 'd' &&
                        tag[1] == _subscriptionsIdentifier,
                  ),
            )
            .toList()
          ..sort(_compareReplaceableEvents);
    var event = matching.isEmpty ? null : matching.first;
    // A missing relay result cannot erase signed state already observed in
    // this session. Only a newer replaceable event (including an empty list)
    // can supersede it; query completion order is not event freshness.
    for (final known in [_publishedSubscriptions, _observedSubscriptions]) {
      if (known != null &&
          known.pubkey == pubkey &&
          (event == null || _compareReplaceableEvents(known, event) < 0)) {
        event = known;
      }
    }
    _observedSubscriptions = event;
    final coordinates = _subscriptionCoordinates(event);
    if (coordinates.isNotEmpty) {
      // A foreground caller owns its result; abandoned and background reads
      // refresh Following once when they discover signed subscriptions.
      final notify =
          _subscriptionDiscoveryPending && !(callerAwaiting?.call() ?? false);
      _subscriptionDiscoveryPending = false;
      _invalidateEmptySubscriptions();
      if (notify && !_subscriptionChanges.isClosed) {
        _subscriptionChanges.add(null);
      }
    }
    return Set.unmodifiable(coordinates);
  }

  static Set<BadgeCoordinate> _subscriptionCoordinates(Event? event) => {
    for (final tag in event?.tags ?? <List<String>>[])
      if (tag.length >= 2 && tag[0] == 'a') ?BadgeCoordinate.parse(tag[1]),
  };

  static int _compareReplaceableEvents(Event a, Event b) {
    final byTime = b.createdAt.compareTo(a.createdAt);
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  }

  static Event _newestVersion(List<Event> versions) =>
      versions.sorted(_compareReplaceableEvents).first;

  /// Add or remove one badge subscription without following its holders.
  ///
  /// Throws [BadgeReadIncompleteException] when the current subscription
  /// list cannot be completely read, leaving it unchanged. Throws
  /// [BadgeSigningException] if signing fails and [BadgePublishException]
  /// if no relay confirms the change.
  Future<Set<BadgeCoordinate>> setSubscription(
    BadgeCoordinate coordinate, {
    required bool subscribed,
  }) async {
    final pubkey = _requireCurrentPubkey();
    _syncSubscriptionAccount();
    final accountSession = _subscriptionAccountSession;
    final previous = _subscriptionEditTails[pubkey];
    final completed = Completer<void>();
    _subscriptionEditTails[pubkey] = completed;
    try {
      // Keep read/modify/sign/publish together: another edit must read the
      // acknowledged event, even before relays return it in queries.
      if (previous != null) await previous.future;
      if (_disposed ||
          accountSession != _subscriptionAccountSession ||
          pubkey != _currentPubkey()) {
        throw const BadgeReadIncompleteException(
          'Badge subscription edit was superseded',
        );
      }
      return await _setSubscription(coordinate, subscribed: subscribed);
    } finally {
      completed.complete();
      if (identical(_subscriptionEditTails[pubkey], completed)) {
        _subscriptionEditTails.remove(pubkey);
      }
    }
  }

  Future<Set<BadgeCoordinate>> _setSubscription(
    BadgeCoordinate coordinate, {
    required bool subscribed,
  }) async {
    final pubkey = _requireCurrentPubkey();
    _resetSubscriptionSession(preserveObservedSubscriptions: true);
    final session = _subscriptionSession;
    _subscriptionEdits++;
    try {
      final current = {...await loadSubscriptions(requireComplete: true)};
      if (subscribed) {
        current.add(coordinate);
      } else {
        current.remove(coordinate);
      }
      // NIP-01 replaces by created_at, with event ID as a tie-breaker.
      // Step past the latest observed revision even within the same second.
      final now = NostrTimestamp.now();
      final previous = _observedSubscriptions;
      final createdAt = previous != null && previous.createdAt >= now
          ? previous.createdAt + 1
          : now;
      final tags = [
        ['d', _subscriptionsIdentifier],
        for (final item
            in current.toList()..sort((a, b) => a.value.compareTo(b.value)))
          ['a', item.value],
      ];
      final published = await _signAndPublish(
        kind: EventKind.appSpecificData,
        label: 'badge subscriptions',
        tags: tags,
        createdAt: createdAt,
        canPublish: (event) =>
            event.pubkey == pubkey &&
            _isSubscriptionSessionCurrent(pubkey, session),
      );
      if (_isSubscriptionSessionCurrent(pubkey, session)) {
        _publishedSubscriptions = published;
        _subscriptionChanges.add(null);
      }
      return Set.unmodifiable(current);
    } finally {
      if (session == _subscriptionSession) {
        _subscriptionEdits--;
        _invalidateEmptySubscriptions();
      }
    }
  }

  /// Emits after this account saves a subscription change, or a read discovers
  /// subscriptions after a verified empty snapshot, so Following can reload.
  Stream<void> get subscriptionChanges => _subscriptionChanges.stream;

  /// Closes [subscriptionChanges].
  Future<void> dispose() async {
    _disposed = true;
    final verifier = _discoveryVerifier;
    if (verifier != null) {
      (await verifier)?.close();
    }
    _resetSubscriptionSession();
    await _subscriptionSessionChanges?.cancel();
    await _subscriptionChanges.close();
    await closeAccountState();
  }

  /// Loads the current account's awarded, hidden, issued and created badges.
  ///
  /// Throws:
  ///
  /// * [BadgeAccountUnavailableException] if there is no current pubkey.
  /// * [StateError] if its badge state is
  ///   already closed when the load starts.
  /// * [BadgeAccountStateClosedException] if that state closes while the load
  ///   still reads or writes it, as sign-out with data erasure can.
  Future<BadgeDashboardData> loadDashboard() async {
    final memo = _DashboardLookupMemo();
    final awardedFuture = _loadAwardedBadges(memo);
    final issuedFuture = _loadIssuedBadges(memo);
    final createdFuture = _loadCreatedBadges(memo);
    await Future.wait<void>([awardedFuture, issuedFuture, createdFuture]);
    final awarded = await awardedFuture;
    return BadgeDashboardData(
      awarded: [
        for (final award in awarded)
          if (!award.isHidden) award,
      ],
      hidden: [
        for (final award in awarded)
          if (award.isHidden) award,
      ],
      issued: await issuedFuture,
      created: await createdFuture,
    );
  }

  /// Every award addressed to the current user, dismissed ones included.
  ///
  /// Dismissed awards come back with [BadgeAwardViewData.isHidden] set rather
  /// than being dropped — the dashboard needs them to offer a way back.
  ///
  /// Throws as [loadDashboard] does.
  Future<List<BadgeAwardViewData>> loadAwardedBadges() =>
      _loadAwardedBadges(_DashboardLookupMemo());

  Future<List<BadgeAwardViewData>> _loadAwardedBadges(
    _DashboardLookupMemo memo,
  ) async {
    final pubkey = _requireCurrentPubkey();
    final awardsFuture = _queryAwardsForRecipient(pubkey);
    final dismissedFuture = _dismissedCoordinates(pubkey, awardsFuture);
    final profileBadgesFuture = memo.profileBadges(
      pubkey,
      () => _latestProfileBadges(pubkey),
    );
    // Future.wait (not sequential awaits) so a failure in one query cannot
    // leave the other as an unawaited error.
    final results = await Future.wait<Object?>([
      awardsFuture,
      profileBadgesFuture,
      dismissedFuture,
    ]);
    final awards = results[0]! as List<Nip58BadgeAward>;
    final profileBadges = results[1] as Nip58ProfileBadges?;

    // Newest award per badge, the same rule the issued list uses: being
    // awarded a badge twice is normal, and listing both leaves one row that
    // can never resolve.
    final newestPerCoordinate = <String, Nip58BadgeAward>{};
    for (final award in awards) {
      final existing = newestPerCoordinate[award.definitionCoordinate];
      if (existing == null ||
          award.event.createdAt > existing.event.createdAt) {
        newestPerCoordinate[award.definitionCoordinate] = award;
      }
    }

    final pinnedWithoutAward = _pinnedWithoutAward(
      profileBadges,
      newestPerCoordinate.keys.toSet(),
    );

    final dismissedCoordinates = results[2]! as Set<String>;
    final definitions = await _definitionsByCoordinate(memo, [
      for (final award in awards) award.definitionCoordinate,
      for (final ref in pinnedWithoutAward) ref.definitionCoordinate,
    ]);

    final isHiddenPubkey = _isHiddenPubkey;
    final viewData = <BadgeAwardViewData>[];
    for (final award in newestPerCoordinate.values) {
      final isAccepted = _containsBadgeCoordinate(profileBadges, award);
      // An award lands on you without your consent, so an account you
      // blocked can keep handing you badges. Dropping them is what makes
      // blocking the account the answer to unwanted badges, instead of
      // dismissing each one by hand forever. An accepted award stays: it is
      // pinned to the user's own profile, and hiding the row would strand it
      // there with no way to take it down.
      if (!isAccepted && (isHiddenPubkey?.call(award.event.pubkey) ?? false)) {
        continue;
      }
      viewData.add(
        BadgeAwardViewData(
          award: award,
          definition: definitions[award.definitionCoordinate],
          isAccepted: isAccepted,
          // A pinned badge is never hidden, the same rule
          // [BadgeAwardViewData.pinnedWithoutAward] hardcodes: the hidden
          // section only offers a way back, so hiding a pinned badge leaves
          // it on the profile with no row that can take it down. Rejecting
          // unpins first, so this only bites on a dismissal made before it
          // did — a legacy per-award one migrating onto a badge accepted
          // since, or one carried over from another device.
          isHidden:
              !isAccepted &&
              dismissedCoordinates.contains(award.definitionCoordinate),
        ),
      );
    }
    for (final ref in pinnedWithoutAward) {
      viewData.add(
        BadgeAwardViewData.pinnedWithoutAward(
          definitionCoordinate: ref.definitionCoordinate,
          awardEventId: ref.awardEventId,
          // The pin is the only event left to date this by.
          awardedAt: profileBadges?.event.createdAt ?? 0,
          definition: definitions[ref.definitionCoordinate],
        ),
      );
    }

    viewData.sort((left, right) {
      final byRecency = right.awardedAt.compareTo(left.awardedAt);
      if (byRecency != 0) return byRecency;
      // Pinned-without-award rows all carry the profile list's timestamp,
      // so tie-break on the coordinate to keep the order stable across
      // loads rather than leaving equal timestamps to a non-stable sort.
      return left.definitionCoordinate.compareTo(right.definitionCoordinate);
    });
    return List<BadgeAwardViewData>.unmodifiable(viewData);
  }

  /// The badges pinned to [profileBadges] that no award in
  /// [coordinatesWithAward] backs.
  ///
  /// Deduplicated by coordinate: the list is another client's event and can
  /// name the same badge twice, which would render two rows that both
  /// remove the same pin.
  static List<Nip58ProfileBadgeRef> _pinnedWithoutAward(
    Nip58ProfileBadges? profileBadges,
    Set<String> coordinatesWithAward,
  ) {
    final seen = <String>{};
    return [
      for (final ref in profileBadges?.badges ?? const <Nip58ProfileBadgeRef>[])
        if (ref.definitionCoordinate.isNotEmpty &&
            !coordinatesWithAward.contains(ref.definitionCoordinate) &&
            seen.add(ref.definitionCoordinate))
          ref,
    ];
  }

  /// The badges [pubkey] shows on their profile, as soon as any source has
  /// them: the ones saved on this device, then Funnelcake's index and the
  /// relays in whichever order they answer.
  ///
  /// The relays have the last word, since they hold the list its owner signed
  /// and who else was awarded each badge. A badge already shown keeps its
  /// place, so none moves under a finger. The viewer's own profile skips the
  /// index, which lags a change they just made, and takes the relays' order.
  ///
  /// A read started again while badges are on screen, as when the relays
  /// connect, passes them as [showing] and starts from them rather than from
  /// the shorter saved copy.
  Stream<List<ProfileBadgeViewData>> watchAcceptedBadgesForProfile(
    String pubkey, {
    List<ProfileBadgeViewData>? showing,
  }) async* {
    var shown = showing ?? await _savedAcceptedBadges(pubkey);
    if (shown.isNotEmpty) yield shown;
    // The index lags a change the viewer just published to their own list.
    if (pubkey.isEmpty || pubkey == _currentPubkey()) {
      final fromRelays = await loadAcceptedBadgesForProfile(pubkey);
      // The relays also decide the order here: the owner may just have
      // changed it.
      yield List.unmodifiable(_keepShownDefinitions(fromRelays, shown: shown));
      return;
    }

    List<ProfileBadgeViewData>? indexed;
    List<ProfileBadgeViewData>? fromRelays;
    var waitingFor = 2;
    final answers = Stream.fromFutures([
      _indexedAcceptedBadges(pubkey).then((badges) => indexed = badges),
      _relayAcceptedBadges(pubkey).then((badges) => fromRelays = badges),
    ]);
    await for (final _ in answers) {
      waitingFor--;
      final known = shown.length;
      shown = _reconcileAcceptedBadges(
        shown: shown,
        indexed: indexed ?? const [],
        fromRelays: fromRelays,
      );
      // A source that had nothing to add is no news until the other answers.
      if (fromRelays != null || shown.length > known || waitingFor == 0) {
        // After the yield, which a cancelled read never returns from, so
        // an abandoned read cannot overwrite a newer one's list.
        yield shown;
      }
    }
  }

  List<ProfileBadgeViewData> _reconcileAcceptedBadges({
    required List<ProfileBadgeViewData> shown,
    required List<ProfileBadgeViewData> indexed,
    required List<ProfileBadgeViewData>? fromRelays,
  }) {
    final places = <String, int>{};
    for (final badge in shown) {
      places.putIfAbsent(badge.definitionCoordinate, () => places.length);
    }
    if (fromRelays == null) {
      return List.unmodifiable([
        ...shown,
        for (final badge in indexed)
          if (!places.containsKey(badge.definitionCoordinate)) badge,
      ]);
    }
    final index = {
      for (final badge in indexed) badge.definitionCoordinate: badge.indexed,
    };
    final badges = _keepShownDefinitions(
      fromRelays,
      shown: shown,
      index: index,
    );
    int placeOf(ProfileBadgeViewData badge) =>
        places[badge.definitionCoordinate] ?? places.length;
    // Stable, so badges not shown yet follow in their owner's order.
    mergeSort(badges, compare: (a, b) => placeOf(a).compareTo(placeOf(b)));
    return List.unmodifiable(badges);
  }

  /// [fromRelays], with the definition and Funnelcake's data already shown
  /// for any badge the relays and this read did not describe: a definition
  /// read can come back short, and what was shown stays.
  List<ProfileBadgeViewData> _keepShownDefinitions(
    List<ProfileBadgeViewData> fromRelays, {
    required List<ProfileBadgeViewData> shown,
    Map<String, IndexedProfileBadge?> index = const {},
  }) {
    final shownDefinitions = <String, Nip58BadgeDefinition>{};
    final shownIndexed = <String, IndexedProfileBadge>{};
    for (final badge in shown) {
      if (badge.definition case final definition?) {
        shownDefinitions[badge.definitionCoordinate] ??= definition;
      }
      if (badge.indexed case final indexed?) {
        shownIndexed[badge.definitionCoordinate] ??= indexed;
      }
    }
    return [
      for (final badge in fromRelays)
        ProfileBadgeViewData(
          badge: badge.badge,
          definition:
              badge.definition ?? shownDefinitions[badge.definitionCoordinate],
          award: badge.award,
          indexed:
              index[badge.definitionCoordinate] ??
              shownIndexed[badge.definitionCoordinate],
        ),
    ];
  }

  /// Funnelcake's badges for [pubkey], or none when it cannot answer.
  Future<List<ProfileBadgeViewData>> _indexedAcceptedBadges(
    String pubkey,
  ) async {
    final api = _funnelcakeApiClient;
    if (api == null) return const [];
    try {
      final seen = <String>{};
      return [
        for (final badge in await api.getUserBadges(pubkey))
          // Anyone can sign an award for someone else's badge, and the
          // badge's owner is the one named in its coordinate.
          if (badge.awardedBy == badge.creatorPubkey &&
              BadgeCoordinate.parse(badge.coordinate)?.pubkey ==
                  badge.awardedBy &&
              seen.add(badge.coordinate))
            ProfileBadgeViewData(
              badge: Nip58ProfileBadgeRef(
                definitionCoordinate: badge.coordinate,
                awardEventId: badge.awardEventId,
              ),
              indexed: IndexedProfileBadge(
                issuerPubkey: badge.creatorPubkey,
                name: badge.name,
                description: badge.description,
                imageUrl: badge.image ?? badge.thumb,
              ),
            ),
      ];
    } on FunnelcakeNotConfiguredException {
      // Relay-only environments intentionally have no index.
      return const [];
    } on FunnelcakeException catch (error, stackTrace) {
      Log.warning(
        'Profile badge index unavailable; using relays',
        name: 'BadgeRepository',
        category: LogCategory.api,
        error: error,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }

  /// The relays' badges for [pubkey], or null when they hold no list, did not
  /// answer, or the read failed.
  Future<List<ProfileBadgeViewData>?> _relayAcceptedBadges(
    String pubkey,
  ) async {
    try {
      return await _acceptedBadges(
        pubkey,
        (filter) => _nostrClient.queryEvents([filter], useCache: false),
        supplement: _readSavedEvents,
      );
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'Could not read profile badges from the relays',
        name: 'BadgeRepository',
        category: LogCategory.relay,
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Loads the badges [pubkey] shows on their profile from the relays and
  /// this device's cache, in their order.
  Future<List<ProfileBadgeViewData>> loadAcceptedBadgesForProfile(
    String pubkey,
  ) async => await _acceptedBadges(pubkey, _queryRelays) ?? const [];

  /// Leaves out a badge whose definition is not saved: it has no name or
  /// picture to show yet. An unreadable cache has nothing saved.
  Future<List<ProfileBadgeViewData>> _savedAcceptedBadges(String pubkey) async {
    try {
      final badges = await _acceptedBadges(
        pubkey,
        _nostrClient.readCachedEvents,
      );
      return List<ProfileBadgeViewData>.unmodifiable(
        (badges ?? const []).where((badge) => badge.definition != null),
      );
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'Could not read saved profile badges',
        name: 'BadgeRepository',
        category: LogCategory.storage,
        error: error,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }

  /// A cache failure must not discard the relays' answer.
  Future<List<Event>> _readSavedEvents(Filter filter) async {
    try {
      return await _nostrClient.readCachedEvents(filter);
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'Could not read saved badge events',
        name: 'BadgeRepository',
        category: LogCategory.storage,
        error: error,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }

  Future<List<Event>> _queryRelays(Filter filter) =>
      _nostrClient.queryEvents([filter]);

  /// Null when [read] finds no profile badge list for [pubkey].
  /// Once it does, [supplement] can supply newer lists and missing details.
  Future<List<ProfileBadgeViewData>?> _acceptedBadges(
    String pubkey,
    _BadgeEventReader read, {
    _BadgeEventReader? supplement,
  }) async {
    if (pubkey.isEmpty) return null;

    final profileBadges = await _latestProfileBadges(
      pubkey,
      read: read,
      supplement: supplement,
    );
    if (profileBadges == null) return null;
    final refs = profileBadges.badges;
    if (refs.isEmpty) return const [];

    Future<List<Event>> readDetails(Filter filter) async {
      final events = await read(filter);
      if (supplement == null) return events;
      return [...events, ...await supplement(filter)];
    }

    // Some profiles show dozens of badges. One read per badge would queue
    // behind the client's few query slots and drop the ones that wait too long.
    // Future.wait preserves the original exception for the cache and relay
    // fallbacks, rather than wrapping it in a ParallelWaitError.
    late final Map<String, Nip58BadgeDefinition?> definitions;
    late final Map<String, Nip58BadgeAward?> awards;
    await Future.wait<void>([
      _definitionsFor({
        for (final ref in refs) ref.definitionCoordinate,
      }, readDetails).then((result) => definitions = result),
      _awardsById({
        for (final ref in refs) ref.awardEventId,
      }, readDetails).then((result) => awards = result),
    ]);

    // A profile badge list is its owner's event, so it can reference an award
    // nobody but its own publisher stands behind. When the award event is
    // available, require an award from that badge's issuer for this badge and
    // profile owner. Missing award events are kept because they may be
    // unavailable on the queried relay while still existing elsewhere.
    return List<ProfileBadgeViewData>.unmodifiable([
      for (final ref in refs)
        if (awards[ref.awardEventId] case final award
            when !awards.containsKey(ref.awardEventId) ||
                (award != null &&
                    _isIssuedByBadgeOwner(award) &&
                    award.definitionCoordinate == ref.definitionCoordinate &&
                    award.recipientPubkeys.contains(pubkey)))
          ProfileBadgeViewData(
            badge: ref,
            definition: definitions[ref.definitionCoordinate],
            award: award,
          ),
    ]);
  }

  /// Newest definition of each of [coordinates], in as few reads as possible.
  Future<Map<String, Nip58BadgeDefinition?>> _definitionsFor(
    Set<String> coordinates,
    _BadgeEventReader read,
  ) async {
    final wanted = [
      for (final coordinate in coordinates)
        if (_parseCoordinate(coordinate) case final parts?
            when parts.kind == EventKind.badgeDefinition)
          parts,
    ];
    final answers = await Future.wait([
      for (final chunk in wanted.slices(_profileBadgeReadChunkSize))
        // Also matches one issuer's badge under another's identifier. Those
        // are few, and are looked up by coordinate below.
        read(
          Filter(
            authors: {for (final parts in chunk) parts.pubkey}.toList(),
            kinds: [EventKind.badgeDefinition],
            d: {for (final parts in chunk) parts.dTag}.toList(),
            limit: _profileBadgeReadLimit,
          ),
        ),
    ]);
    final newest = <String, Nip58BadgeDefinition>{};
    for (final event in answers.expand((events) => events)) {
      final definition = Nip58BadgeParser.parseDefinition(event);
      if (definition == null) continue;
      final known = newest[definition.coordinate];
      if (known == null || _compareReplaceableEvents(event, known.event) < 0) {
        newest[definition.coordinate] = definition;
      }
    }
    return {
      for (final coordinate in coordinates)
        coordinate: _preferPublishedDefinition(coordinate, newest[coordinate]),
    };
  }

  // Keep a null value for a returned but malformed award. A missing key
  // alone means we could not retrieve the event to validate the reference.
  Future<Map<String, Nip58BadgeAward?>> _awardsById(
    Set<String> eventIds,
    _BadgeEventReader read,
  ) async {
    final wanted = eventIds.where((id) => id.isNotEmpty).toList();
    final answers = await Future.wait([
      for (final chunk in wanted.slices(_profileBadgeReadChunkSize))
        read(
          Filter(
            ids: chunk,
            kinds: [EventKind.badgeAward],
            limit: chunk.length,
          ),
        ),
    ]);
    return {
      for (final event in answers.expand((events) => events))
        event.id: Nip58BadgeParser.parseAward(event),
    };
  }

  Future<List<IssuedBadgeViewData>> loadIssuedBadges({
    int recipientCheckLimit = 50,
  }) => _loadIssuedBadges(
    _DashboardLookupMemo(),
    recipientCheckLimit: recipientCheckLimit,
  );

  Future<List<IssuedBadgeViewData>> _loadIssuedBadges(
    _DashboardLookupMemo memo, {
    int recipientCheckLimit = 50,
  }) async {
    final pubkey = _requireCurrentPubkey();
    final awards = await memo.issuedAwards(
      pubkey,
      () => _queryAwardsByAuthor(pubkey),
    );

    // Newest award per (badge, recipient): a re-award supersedes the earlier
    // one rather than adding a second, permanently pending row. Everyone
    // named is kept — the limit below bounds relay lookups, not the list.
    final awardByBadgeAndRecipient = <String, Map<String, Nip58BadgeAward>>{};
    final latestAwardedAt = <String, int>{};
    for (final award in awards) {
      final byRecipient = awardByBadgeAndRecipient.putIfAbsent(
        award.definitionCoordinate,
        () => {},
      );
      latestAwardedAt.update(
        award.definitionCoordinate,
        (current) =>
            current > award.event.createdAt ? current : award.event.createdAt,
        ifAbsent: () => award.event.createdAt,
      );
      for (final recipient in award.recipientPubkeys) {
        final existing = byRecipient[recipient];
        if (existing == null ||
            award.event.createdAt > existing.event.createdAt) {
          byRecipient[recipient] = award;
        }
      }
    }

    final checked = <String>{
      for (final byRecipient in awardByBadgeAndRecipient.values)
        ...byRecipient.keys.take(recipientCheckLimit),
    };

    final results = await Future.wait<Object?>([
      _definitionsByCoordinate(memo, [
        for (final award in awards) award.definitionCoordinate,
      ]),
      _profileBadgesByPubkeyChunked(memo, checked),
    ]);
    final definitions = results[0]! as Map<String, Nip58BadgeDefinition?>;
    final profileBadges = results[1]! as Map<String, Nip58ProfileBadges?>;

    final issued =
        [
          for (final entry in awardByBadgeAndRecipient.entries)
            IssuedBadgeViewData(
              coordinate: entry.key,
              definition: definitions[entry.key],
              latestAwardedAt: latestAwardedAt[entry.key]!,
              recipients: List<IssuedBadgeRecipientViewData>.unmodifiable([
                for (final recipient in entry.value.entries)
                  IssuedBadgeRecipientViewData(
                    pubkey: recipient.key,
                    isAccepted: checked.contains(recipient.key)
                        ? _containsBadgeCoordinate(
                            profileBadges[recipient.key],
                            recipient.value,
                          )
                        : null,
                  ),
              ]),
            ),
        ]..sort(
          (left, right) =>
              right.latestAwardedAt.compareTo(left.latestAwardedAt),
        );
    return List<IssuedBadgeViewData>.unmodifiable(issued);
  }

  /// Loads the badge definitions authored by the current user.
  ///
  /// Definitions are addressable, so only the newest event per identifier is
  /// returned, newest first. Award totals count every award the user
  /// published for each definition.
  ///
  /// Throws [BadgeAccountUnavailableException] if there is no current pubkey.
  Future<List<CreatedBadgeViewData>> loadCreatedBadges({int limit = 100}) =>
      _loadCreatedBadges(_DashboardLookupMemo(), limit: limit);

  Future<List<CreatedBadgeViewData>> _loadCreatedBadges(
    _DashboardLookupMemo memo, {
    int limit = 100,
  }) async {
    final pubkey = _requireCurrentPubkey();
    final results = await Future.wait<Object?>([
      _ownDefinitions(pubkey, limit: limit),
      memo.issuedAwards(pubkey, () => _queryAwardsByAuthor(pubkey)),
    ]);
    final definitions = results[0]! as List<Nip58BadgeDefinition>;
    final awards = results[1]! as List<Nip58BadgeAward>;

    final awardsByCoordinate = <String, List<Nip58BadgeAward>>{};
    for (final award in awards) {
      awardsByCoordinate
          .putIfAbsent(award.definitionCoordinate, () => [])
          .add(award);
    }

    final created =
        [
          for (final definition in definitions)
            CreatedBadgeViewData(
              definition: definition,
              awardCount:
                  awardsByCoordinate[definition.coordinate]?.length ?? 0,
              recipientPubkeys: Set<String>.unmodifiable({
                for (final award
                    in awardsByCoordinate[definition.coordinate] ??
                        const <Nip58BadgeAward>[])
                  ...award.recipientPubkeys,
              }),
            ),
        ]..sort(
          (left, right) => right.definition.event.createdAt.compareTo(
            left.definition.event.createdAt,
          ),
        );
    return List<CreatedBadgeViewData>.unmodifiable(created);
  }

  /// Loads the badge page for the current viewer.
  ///
  /// Only awards published by the badge's own issuer count, so a third party
  /// cannot inject awardees. Guests receive only its authenticated definition,
  /// which can be null. Signed-in visitors receive their own award and
  /// acceptance, never the issuer roster. The issuer receives the recipients of
  /// up to 200 awards, with at most 50 acceptance checks, plus their own status
  /// when they awarded themselves.
  Future<BadgeDetailData> loadViewerDetail(BadgeCoordinate coordinate) async {
    final viewerPubkey = _currentPubkey();
    final viewerOnly = viewerPubkey != coordinate.pubkey;
    final memo = _DashboardLookupMemo();
    final results = await Future.wait<Object?>([
      loadDetailDefinition(coordinate),
      if (viewerOnly && viewerPubkey == null)
        Future.value(const <Nip58BadgeAward>[])
      else
        _queryAwardsForCoordinate(
          coordinate,
          recipient: viewerOnly ? viewerPubkey : null,
          tempRelays: _publicReadRelays,
        ),
    ]);
    final definition = results[0] as Nip58BadgeDefinition?;
    final awards = results[1]! as List<Nip58BadgeAward>;

    // A recipient can be named by more than one award event; the profile
    // badge list references exactly one, so the newest award wins.
    final awardByRecipient = <String, Nip58BadgeAward>{};
    for (final award in awards) {
      for (final recipient in award.recipientPubkeys) {
        if (viewerOnly && recipient != viewerPubkey) continue;
        final existing = awardByRecipient[recipient];
        if (existing == null ||
            award.event.createdAt > existing.event.createdAt) {
          awardByRecipient[recipient] = award;
        }
      }
    }

    final checked = <String>{
      ...awardByRecipient.keys.take(_detailRecipientCheckLimit),
      if (viewerPubkey != null && awardByRecipient.containsKey(viewerPubkey))
        viewerPubkey,
    };
    final profileBadges = await _profileBadgesByPubkeyChunked(
      memo,
      checked,
      tempRelays: _publicReadRelays,
    );

    final recipients = [
      for (final entry in awardByRecipient.entries)
        BadgeRecipientViewData(
          pubkey: entry.key,
          awardEventId: entry.value.event.id,
          isAccepted: checked.contains(entry.key)
              ? _containsBadgeCoordinate(profileBadges[entry.key], entry.value)
              : null,
          isViewer: entry.key == viewerPubkey,
        ),
    ];

    final viewerAward = viewerPubkey == null
        ? null
        : awardByRecipient[viewerPubkey];
    return BadgeDetailData(
      coordinate: coordinate,
      definition: definition,
      recipients: List<BadgeRecipientViewData>.unmodifiable(recipients),
      isOwner: viewerPubkey != null && viewerPubkey == coordinate.pubkey,
      viewerAward: viewerAward == null
          ? null
          : BadgeAwardViewData(
              award: viewerAward,
              definition: definition,
              isAccepted: _containsBadgeCoordinate(
                profileBadges[viewerPubkey],
                viewerAward,
              ),
            ),
    );
  }

  /// Loads pubkeys whose latest profile-badge list claims [coordinate].
  ///
  /// NIP-58 profile badges are currently published as kind 10008 and, for
  /// older clients, legacy kind 30008 with `d=profile_badges`. The initial
  /// reverse `#a` query finds candidate claimants without walking every award
  /// recipient; each candidate is then checked against their complete latest
  /// profile badge list so an older claim does not survive after a newer
  /// removal.
  ///
  /// Throws [BadgeReadIncompleteException] when candidate discovery or any
  /// candidate's profile-badge read cannot be completed.
  Future<Set<String>> loadClaimantPubkeys(BadgeCoordinate coordinate) async {
    final viewerPubkey = _currentPubkey();
    final candidateEvents = await _queryProfileBadgeClaimsForCoordinate(
      coordinate,
    );
    final candidatePubkeys = {
      for (final event in candidateEvents)
        if (event.pubkey != viewerPubkey) event.pubkey,
    };
    if (candidatePubkeys.isEmpty) return const {};

    final latestByPubkey = await _completeProfileBadgesByPubkeyChunked(
      candidatePubkeys,
      requireAllReadableRelays: true,
    );

    return Set.unmodifiable({
      for (final entry in latestByPubkey.entries)
        if (_containsBadgeCoordinateValue(entry.value, coordinate.value))
          entry.key,
    });
  }

  /// Publishes a new badge definition (`kind:30009`) under [identifier].
  ///
  /// Definitions are addressable: one published under an identifier already
  /// in use replaces that badge, for everyone who holds it too. So every
  /// relay is asked for [identifier] first.
  ///
  /// Throws:
  ///
  /// * [ArgumentError] if the identifier, the name or the artwork is empty.
  /// * [BadgeAccountUnavailableException] if there is no current pubkey.
  /// * [BadgeDefinitionRefusedException] if the user already has a badge
  ///   under [identifier], or if a relay did not say whether they do.
  /// * [BadgeWriteRefusedException] if the account changes meanwhile, or if
  ///   time runs out before the relays' answers are checked.
  /// * [BadgeSigningException] if the definition cannot be signed.
  /// * [StateError] if signing does not yield a valid definition.
  /// * [BadgePublishException] when no relay accepts the definition.
  Future<Nip58BadgeDefinition> createDefinition({
    required String identifier,
    required BadgeDefinitionDraft draft,
  }) async {
    final owner = _requireCurrentPubkey();
    _requireText(identifier, 'identifier');
    _requireNameAndArtwork(draft);

    final coordinate = BadgeCoordinate(
      pubkey: owner,
      identifier: identifier.trim(),
    );
    final current = await _currentDefinitionForWrite(coordinate);
    if (current != null && _beforeUnconfirmed(current) != null) {
      throw BadgeIdentifierTakenException(coordinate.identifier);
    }
    return _publishDefinition(
      coordinate,
      tags: draft.applyTo([
        ['d', coordinate.identifier],
      ]),
    );
  }

  /// Publishes the changes [draft] makes to [opened], one of the current
  /// user's badges, for everyone who holds it too.
  ///
  /// [opened] is the version the form was filled from. The changes go on top
  /// of the current version, which every relay is asked for first, so what
  /// another app has written since and what the form does not show both stay;
  /// see [BadgeDefinitionDraft.applyTo].
  ///
  /// Throws:
  ///
  /// * [ArgumentError] if the name or the artwork is empty.
  /// * [BadgeAccountUnavailableException] if there is no current pubkey.
  /// * [BadgeDefinitionRefusedException] if no relay holds the badge any
  ///   more, or if a relay did not say what it holds.
  /// * [BadgeWriteRefusedException] if the account changes meanwhile, if time
  ///   runs out before the relays' answers are checked, or if the current
  ///   version is stamped past the clock window.
  /// * [BadgeSigningException] if the definition cannot be signed.
  /// * [StateError] if the badge belongs to someone else, or if signing does
  ///   not yield a valid definition.
  /// * [BadgePublishException] when no relay accepts the definition.
  Future<Nip58BadgeDefinition> updateDefinition({
    required Nip58BadgeDefinition opened,
    required BadgeDefinitionDraft draft,
  }) async {
    final owner = _requireCurrentPubkey();
    if (opened.event.pubkey != owner) {
      throw StateError('Cannot edit a badge issued by someone else');
    }
    _requireNameAndArtwork(draft);

    // Not trimmed: the identifier is part of the badge's address, and another
    // app may have published one with spaces around it.
    final coordinate = BadgeCoordinate(pubkey: owner, identifier: opened.dTag);
    final current = await _currentDefinitionForWrite(coordinate);
    if (current == null) throw const BadgeDefinitionMissingException();
    // The form can hold a version newer than any the relays serve yet, or an
    // attempt no relay confirmed.
    final source = _newestVersion([?_beforeUnconfirmed(current), opened.event]);
    return _publishDefinition(
      coordinate,
      tags: draft.applyTo(source.tags, opened: opened),
      source: source,
    );
  }

  /// Awards the badge at [coordinate] to [recipientPubkeys] (`kind:8`).
  ///
  /// Duplicate and malformed pubkeys are dropped before publishing.
  ///
  /// Throws:
  ///
  /// * [ArgumentError] if no valid recipient remains.
  /// * [BadgeAccountUnavailableException] if there is no current pubkey.
  /// * [StateError] if the badge belongs to
  ///   someone else, or the event cannot be signed into a valid award.
  /// * [BadgePublishException] when no relay accepts the award.
  Future<Nip58BadgeAward> awardBadge({
    required BadgeCoordinate coordinate,
    required List<String> recipientPubkeys,
  }) async {
    final pubkey = _requireCurrentPubkey();
    // Readers resolve awards through the badge's own issuer, so an award
    // signed by anyone else is an event nothing will ever honour.
    if (coordinate.pubkey != pubkey) {
      throw StateError('Cannot award a badge issued by someone else');
    }

    final recipients = <String>{
      for (final recipientPubkey in recipientPubkeys)
        if (isBadgePubkey(recipientPubkey)) recipientPubkey,
    }.toList(growable: false);
    if (recipients.isEmpty) {
      throw ArgumentError.value(
        recipientPubkeys,
        'recipientPubkeys',
        'Badge award needs at least one valid recipient',
      );
    }

    final event = await _signAndPublish(
      kind: EventKind.badgeAward,
      label: 'badge award',
      tags: [
        ['a', coordinate.value],
        for (final recipient in recipients) ['p', recipient],
      ],
    );

    final award = Nip58BadgeParser.parseAward(event);
    if (award == null) {
      throw StateError('Signed badge award event is not parseable');
    }
    return award;
  }

  /// Takes the badge at [coordinate] back from [recipientPubkey], leaving
  /// every other holder untouched.
  ///
  /// Every award naming them is revoked, not just their newest: the recipient
  /// list resolves someone through their newest award, so an older one left
  /// behind puts them straight back on it.
  ///
  /// NIP-58 has no per-recipient revoke and NIP-09 deletes whole events, so
  /// an award that also names other people is replaced rather than merely
  /// deleted — a fresh award for the remaining recipients goes out first, and
  /// only then does the deletion request. That order matters: a refused
  /// deletion strips the badge off nobody, where the reverse order would take
  /// it off the bystanders too.
  ///
  /// Acceptance is coordinate-based, so replacing a shared award does not
  /// require the remaining recipients to accept the badge again. Nobody is
  /// notified: a `kind:5` from the issuer reaches no notification path.
  ///
  /// Publishes no award or deletion when nothing names [recipientPubkey],
  /// but still takes down the current user's own pin.
  ///
  /// Throws:
  ///
  /// * [ArgumentError] if [recipientPubkey] is not a hex pubkey.
  /// * [BadgeAccountUnavailableException] if there is no current pubkey.
  /// * [StateError] if the badge belongs to
  ///   someone else.
  /// * [BadgeReadIncompleteException] if the badge's awards cannot be
  ///   completely read.
  /// * [BadgeSigningException] if an event cannot be signed.
  /// * [BadgeWriteRefusedException] when taking down the current
  ///   user's own pin is refused, for any reason listed on [removeAward].
  /// * [BadgePublishException] when no relay accepts one of the events.
  Future<void> revokeAward({
    required BadgeCoordinate coordinate,
    required String recipientPubkey,
  }) async {
    final pubkey = _requireCurrentPubkey();
    if (coordinate.pubkey != pubkey) {
      throw StateError('Cannot revoke a badge issued by someone else');
    }
    if (!isBadgePubkey(recipientPubkey)) {
      throw ArgumentError.value(
        recipientPubkey,
        'recipientPubkey',
        'Badge recipient must be a hex pubkey',
      );
    }

    final awards = await _readAllAwardsForCoordinate(
      coordinate,
      excludeRelayDeleted: true,
    );
    final revoked = [
      for (final award in awards)
        if (award.recipientPubkeys.contains(recipientPubkey)) award,
    ];

    if (revoked.isNotEmpty) {
      final remaining = <String>{
        for (final award in revoked)
          for (final recipient in award.recipientPubkeys)
            if (recipient != recipientPubkey && isBadgePubkey(recipient))
              recipient,
      }.toList(growable: false);
      final hasReplacement = awards.any((award) {
        final recipients = {
          for (final recipient in award.recipientPubkeys)
            if (isBadgePubkey(recipient)) recipient,
        };
        // A deletion retry can read the replacement published by its first
        // attempt alongside the still-present original. Reuse that award
        // instead of minting another identical event on every retry.
        return recipients.length == remaining.length &&
            recipients.containsAll(remaining);
      });
      if (remaining.isNotEmpty && !hasReplacement) {
        await awardBadge(coordinate: coordinate, recipientPubkeys: remaining);
      }

      // No `a` tag here, unlike [deleteBadge]: that one addresses the
      // definition, and a revoke must leave the badge itself standing.
      await _signAndPublish(
        kind: EventKind.eventDeletion,
        label: 'badge award revocation',
        tags: [
          for (final award in revoked) ['e', award.event.id],
          ['k', '${EventKind.badgeAward}'],
        ],
      );
    }

    // Taking a badge back from yourself is the one case where the pin is
    // ours to take down too. For anyone else the profile badge list is their
    // event and can only be asked about; leaving your own behind shows the
    // badge on your profile with the award already gone. Outside the block
    // above so a retry still reaches it once the awards are already deleted.
    if (recipientPubkey == pubkey) {
      await _unpinCoordinate(coordinate.value, expectedOwner: pubkey);
    }
  }

  /// Requests deletion of the badge at [coordinate] and every award the
  /// current user issued for it.
  ///
  /// Publishes one NIP-09 deletion request (`kind:5`) naming the addressable
  /// definition plus each award event, because an award that outlives its
  /// definition renders as a nameless badge. Two caveats the UI must be
  /// honest about: relays are free to ignore a deletion request, and a
  /// recipient's profile badge list is *their* event — an accepted badge can
  /// keep showing on their profile until they remove it.
  ///
  /// Throws:
  ///
  /// * [BadgeAccountUnavailableException] if there is no current pubkey.
  /// * [StateError] if the badge belongs to
  ///   someone else.
  /// * [BadgeReadIncompleteException] if the badge's awards cannot be
  ///   completely read.
  /// * [BadgeSigningException] if the request cannot be signed.
  /// * [BadgePublishException] when no relay accepts the request.
  Future<void> deleteBadge(BadgeCoordinate coordinate) async {
    final pubkey = _requireCurrentPubkey();
    if (coordinate.pubkey != pubkey) {
      throw StateError('Cannot delete a badge issued by someone else');
    }

    final results = await Future.wait<Object?>([
      _loadDefinition(coordinate.value),
      _readAllAwardsForCoordinate(coordinate),
    ]);
    final definition = results[0] as Nip58BadgeDefinition?;
    final awards = results[1]! as List<Nip58BadgeAward>;

    await _signAndPublish(
      kind: EventKind.eventDeletion,
      label: 'badge deletion',
      tags: [
        ['a', coordinate.value],
        if (definition != null) ['e', definition.event.id],
        for (final award in awards) ['e', award.event.id],
        ['k', '${EventKind.badgeDefinition}'],
        if (awards.isNotEmpty) ['k', '${EventKind.badgeAward}'],
      ],
    );

    // Only once the request is out: a relay can refuse a deletion, and
    // dropping the badge here first would make a freshly created badge — the
    // case a relay is most likely to refuse — vanish from the dashboard while
    // it still exists and the relay is not serving it yet.
    _publishedDefinitions.remove(coordinate.value);
    _knownBadgeCreator = null;
  }

  /// The `d` identifiers in use by the current user's badges.
  ///
  /// The editor uses this to warn about an identifier in use while the user
  /// is still typing. It is a hint only: it can miss a badge a silent relay
  /// holds or one past [limit]. [createDefinition] makes sure.
  ///
  /// Once every relay has answered, a copy kept on this device counts only
  /// while they may not serve the badge yet. After that, a badge none of them
  /// holds was deleted somewhere else.
  ///
  /// Throws [BadgeAccountUnavailableException] if there is no current pubkey.
  Future<Set<String>> loadCreatedIdentifiers({int limit = 100}) async {
    final pubkey = _requireCurrentPubkey();
    final filter = Filter(
      authors: [pubkey],
      kinds: [EventKind.badgeDefinition],
      limit: limit,
    );
    final read = await _nostrClient.readEvents(
      [filter],
      useCache: false,
      // Skipping a slow relay would keep a deleted badge's identifier taken.
      requireAllRelaysSettled: true,
    );
    final kept = [
      ...await _readSavedEvents(filter),
      for (final published in _publishedDefinitions.values)
        if (published.event.pubkey == pubkey) published.event,
    ];
    return {
      for (final event in [
        ...read.events,
        ..._isAnsweredInFull(read) ? kept.where(_mayNotBeServedYet) : kept,
      ])
        ?Nip58BadgeParser.parseDefinition(event)?.dTag,
    };
  }

  /// Whether an earlier [hasCreatedBadges] or a badge published here already
  /// showed that the current user has a badge to award.
  ///
  /// Answers without a relay read. False only means "not known yet".
  bool get isKnownBadgeCreator {
    final pubkey = _currentPubkey();
    return pubkey != null && pubkey.isNotEmpty && pubkey == _knownBadgeCreator;
  }

  /// Whether the current user has created at least one badge.
  ///
  /// A yes is remembered for the account until one of its badges is deleted.
  /// A no is read again each time, since the first badge can be made on
  /// another device.
  ///
  /// Throws [BadgeAccountUnavailableException] if there is no current pubkey.
  Future<bool> hasCreatedBadges() async {
    final pubkey = _requireCurrentPubkey();
    if (pubkey == _knownBadgeCreator) return true;
    if (await _hasSavedDefinition(pubkey)) {
      _knownBadgeCreator = pubkey;
      return true;
    }
    final definitions = await _ownDefinitions(
      pubkey,
      limit: _createdBadgesProbeLimit,
    );
    if (definitions.isNotEmpty) {
      _knownBadgeCreator = pubkey;
      return true;
    }
    // A read started later, once the relays connected, may have found some
    // while this one waited.
    return _knownBadgeCreator == pubkey;
  }

  Future<bool> _hasSavedDefinition(String pubkey) async {
    try {
      final saved = await _nostrClient.readCachedEvents(
        Filter(
          authors: [pubkey],
          kinds: [EventKind.badgeDefinition],
          limit: _createdBadgesProbeLimit,
        ),
      );
      return _newestDefinitionPerIdentifier(saved).isNotEmpty;
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'Could not read saved badge definitions',
        name: 'BadgeRepository',
        category: LogCategory.storage,
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<List<Event>> _queryDefinitionsByAuthor(
    String pubkey, {
    int limit = 100,
  }) {
    return _nostrClient.queryEvents([
      Filter(
        authors: [pubkey],
        kinds: [EventKind.badgeDefinition],
        limit: limit,
      ),
    ]);
  }

  Future<List<Nip58BadgeAward>> _queryAwardsByAuthor(
    String pubkey, {
    int limit = 100,
  }) async {
    final events = await _nostrClient.queryEvents([
      Filter(authors: [pubkey], kinds: [EventKind.badgeAward], limit: limit),
    ]);
    return events
        .map(Nip58BadgeParser.parseAward)
        .whereType<Nip58BadgeAward>()
        .toList(growable: false);
  }

  Future<List<Nip58BadgeAward>> _queryAwardsForCoordinate(
    BadgeCoordinate coordinate, {
    int limit = 200,
    String? recipient,
    List<String>? tempRelays,
  }) async {
    final events = await _nostrClient.queryEvents([
      Filter(
        authors: [coordinate.pubkey],
        kinds: [EventKind.badgeAward],
        a: [coordinate.value],
        p: recipient == null ? null : [recipient],
        limit: limit,
      ),
    ], tempRelays: tempRelays);

    return _parseAwardsForCoordinate(coordinate, events);
  }

  Future<List<Nip58BadgeAward>> _readAllAwardsForCoordinate(
    BadgeCoordinate coordinate, {
    bool excludeRelayDeleted = false,
  }) async {
    final filter = Filter(
      authors: [coordinate.pubkey],
      kinds: [EventKind.badgeAward],
      a: [coordinate.value],
    );
    final result = await _nostrClient.readAllEvents(filter);
    if (!result.isComplete || result.missedReadableRelay) {
      throw const BadgeReadIncompleteException(
        'Badge awards could not be fully loaded',
      );
    }

    final relayAwards = _parseAwardsForCoordinate(coordinate, result.events);
    final relayAwardIds = {for (final award in relayAwards) award.event.id};

    // Relays can take over a minute to serve an award they accepted, while
    // `readAllEvents` bypasses the local cache. Keep recent locally saved
    // awards inside the grace window so an immediate revoke, retry, or badge
    // delete still sees them, without reviving awards already deleted on this
    // or another device.
    // Apply the cutoff before paging so stale history cannot exhaust the
    // cache budget or stall the cursor on an old second.
    final cutoff = clock.now().subtract(_publishedDefinitionGrace);
    final saved = await _readAllSavedEvents(
      Filter(
        authors: filter.authors,
        kinds: filter.kinds,
        a: filter.a,
        since: NostrTimestamp.fromDateTime(cutoff),
      ),
      failureMessage: 'Saved badge awards could not be loaded',
    );
    final recentSavedAwards = _parseAwardsForCoordinate(
      coordinate,
      [
        for (final event in saved)
          if (!relayAwardIds.contains(event.id) &&
              !NostrTimestamp.toDateTime(event.createdAt).isBefore(cutoff))
            event,
      ],
    );

    final awardIdsToCheck = [
      if (excludeRelayDeleted)
        for (final award in relayAwards) award.event.id,
      for (final award in recentSavedAwards) award.event.id,
    ];
    if (awardIdsToCheck.isEmpty) return relayAwards;

    final deletedIds = await _readDeletedAwardIds(
      issuerPubkey: coordinate.pubkey,
      awardIds: awardIdsToCheck,
    );
    final awards =
        [
          for (final award in relayAwards)
            if (!excludeRelayDeleted || !deletedIds.contains(award.event.id))
              award,
          for (final award in recentSavedAwards)
            if (!deletedIds.contains(award.event.id)) award,
        ]..sort(
          (left, right) =>
              right.event.createdAt.compareTo(left.event.createdAt),
        );
    return awards;
  }

  Future<Set<String>> _readDeletedAwardIds({
    required String issuerPubkey,
    required List<String> awardIds,
  }) async {
    final deletedIds = <String>{};
    for (var i = 0; i < awardIds.length; i += 100) {
      final chunk = awardIds.skip(i).take(100).toList(growable: false);
      final deletionFilter = Filter(
        authors: [issuerPubkey],
        kinds: [EventKind.eventDeletion],
        e: chunk,
      );
      final relayDeletions = await _nostrClient.readAllEvents(deletionFilter);
      if (!relayDeletions.isComplete || relayDeletions.missedReadableRelay) {
        throw const BadgeReadIncompleteException(
          'Badge revocations could not be fully loaded',
        );
      }
      final savedDeletions = await _readAllSavedEvents(
        deletionFilter,
        failureMessage: 'Saved badge revocations could not be loaded',
      );
      // NIP-09 honors a deletion only from the original author.
      for (final deletion in [...relayDeletions.events, ...savedDeletions]) {
        if (deletion.kind != EventKind.eventDeletion ||
            deletion.pubkey != issuerPubkey) {
          continue;
        }
        for (final tag in deletion.tags) {
          if (tag.length >= 2 && tag[0] == 'e') deletedIds.add(tag[1]);
        }
      }
    }
    return deletedIds;
  }

  /// Reads every locally saved event matching [filter], paging with [pageSize]
  /// so `NostrEventsDao`'s default 100-row cap cannot silently drop rows.
  ///
  /// Throws [BadgeReadIncompleteException] if storage fails or if a single
  /// timestamp holds at least [pageSize] rows and cannot be paged cleanly.
  Future<List<Event>> _readAllSavedEvents(
    Filter filter, {
    required String failureMessage,
    int pageSize = 500,
    int maxPages = 20,
  }) async {
    final collected = <Event>[];
    final seenIds = <String>{};
    var until = filter.until;
    for (var page = 0; page < maxPages; page++) {
      final pageFilter = Filter(
        ids: filter.ids,
        authors: filter.authors,
        kinds: filter.kinds,
        e: filter.e,
        p: filter.p,
        a: filter.a,
        d: filter.d,
        t: filter.t,
        h: filter.h,
        since: filter.since,
        until: until,
        limit: pageSize,
      );
      final List<Event> rows;
      try {
        rows = await _nostrClient.readCachedEvents(pageFilter);
      } on Exception {
        throw BadgeReadIncompleteException(failureMessage);
      }
      var added = 0;
      int? oldestCreatedAt;
      for (final event in rows) {
        if (seenIds.add(event.id)) {
          collected.add(event);
          added++;
        }
        if (oldestCreatedAt == null || event.createdAt < oldestCreatedAt) {
          oldestCreatedAt = event.createdAt;
        }
      }
      if (rows.length < pageSize) return collected;
      if (added == 0 ||
          oldestCreatedAt == null ||
          (until != null && oldestCreatedAt >= until)) {
        throw BadgeReadIncompleteException(failureMessage);
      }
      until = oldestCreatedAt;
    }
    throw BadgeReadIncompleteException(failureMessage);
  }

  static List<Nip58BadgeAward> _parseAwardsForCoordinate(
    BadgeCoordinate coordinate,
    List<Event> events,
  ) {
    final seenIds = <String>{};
    final awards =
        events
            .where(
              (event) =>
                  event.pubkey == coordinate.pubkey && seenIds.add(event.id),
            )
            .map(Nip58BadgeParser.parseAward)
            .whereType<Nip58BadgeAward>()
            .where((award) => award.definitionCoordinate == coordinate.value)
            .toList()
          ..sort(
            (left, right) =>
                right.event.createdAt.compareTo(left.event.createdAt),
          );
    return awards;
  }

  Future<List<Event>> _queryProfileBadgeClaimsForCoordinate(
    BadgeCoordinate coordinate,
  ) async {
    final result = await _nostrClient.readAllEvents(
      Filter(
        kinds: [EventKind.profileBadges, EventKind.badgeSet],
        a: [coordinate.value],
      ),
    );
    if (!result.isComplete || result.missedReadableRelay) {
      throw const BadgeReadIncompleteException(
        'Badge claimants could not be completely loaded',
      );
    }

    return result.events
        .where(Nip58BadgeParser.isProfileBadgesEvent)
        .where(
          (event) =>
              Nip58BadgeParser.parseProfileBadges(event)?.badges.any(
                (ref) => ref.definitionCoordinate == coordinate.value,
              ) ??
              false,
        )
        .toList(growable: false);
  }

  static List<Nip58BadgeDefinition> _newestDefinitionPerIdentifier(
    List<Event> events,
  ) {
    final byIdentifier = <String, Nip58BadgeDefinition>{};
    for (final event in events) {
      final definition = Nip58BadgeParser.parseDefinition(event);
      if (definition == null) continue;
      final existing = byIdentifier[definition.dTag];
      if (existing == null ||
          definition.event.createdAt > existing.event.createdAt) {
        byIdentifier[definition.dTag] = definition;
      }
    }
    return byIdentifier.values.toList(growable: false);
  }

  Future<Map<String, Nip58BadgeDefinition?>> _definitionsByCoordinate(
    _DashboardLookupMemo memo,
    Iterable<String> coordinates,
  ) async {
    final unique = coordinates.toSet().toList(growable: false);
    final loaded = await Future.wait([
      for (final coordinate in unique)
        memo.definition(coordinate, () => _loadDefinition(coordinate)),
    ]);
    return {for (var i = 0; i < unique.length; i++) unique[i]: loaded[i]};
  }

  Future<Map<String, Nip58ProfileBadges?>> _profileBadgesByPubkeyChunked(
    _DashboardLookupMemo memo,
    Iterable<String> pubkeys, {
    List<String>? tempRelays,
  }) async {
    final unique = pubkeys.toSet().toList(growable: false);
    final result = <String, Nip58ProfileBadges?>{};
    for (
      var start = 0;
      start < unique.length;
      start += _claimantProfileAuthorChunkSize
    ) {
      final chunkEnd = start + _claimantProfileAuthorChunkSize;
      final end = chunkEnd > unique.length ? unique.length : chunkEnd;
      final chunk = unique.sublist(start, end);
      final badgesByPubkey = await memo.profileBadgeChunk(
        chunk,
        (missing) =>
            _latestProfileBadgesForAuthors(missing, tempRelays: tempRelays),
      );
      for (final pubkey in chunk) {
        result[pubkey] = badgesByPubkey[pubkey];
      }
    }
    return result;
  }

  Future<Map<String, Nip58ProfileBadges?>>
  _completeProfileBadgesByPubkeyChunked(
    Iterable<String> pubkeys, {
    List<String>? tempRelays,
    bool requireAllReadableRelays = false,
    void Function()? ensureCurrent,
    Duration Function()? remainingBudget,
  }) async {
    bool isComplete(PagedQueryResult result) =>
        result.isComplete &&
        (!requireAllReadableRelays || !result.missedReadableRelay);

    final unique = pubkeys.toSet().toList(growable: false);
    final profiles = <String, Nip58ProfileBadges?>{};
    for (
      var start = 0;
      start < unique.length;
      start += _claimantProfileAuthorChunkSize
    ) {
      final chunk = unique
          .skip(start)
          .take(_claimantProfileAuthorChunkSize)
          .toList(growable: false);
      ensureCurrent?.call();
      final current = await _nostrClient.readAllEvents(
        Filter(authors: chunk, kinds: [EventKind.profileBadges]),
        tempRelays: tempRelays,
        timeout: remainingBudget?.call() ?? const Duration(minutes: 2),
      );
      ensureCurrent?.call();
      if (!isComplete(current)) {
        throw const BadgeReadIncompleteException(
          'Badge holder profiles could not be fully loaded',
        );
      }
      final legacy = await _nostrClient.readAllEvents(
        Filter(
          authors: chunk,
          kinds: [EventKind.badgeSet],
          d: ['profile_badges'],
        ),
        tempRelays: tempRelays,
        timeout: remainingBudget?.call() ?? const Duration(minutes: 2),
      );
      ensureCurrent?.call();
      if (!isComplete(legacy)) {
        throw const BadgeReadIncompleteException(
          'Badge holder profiles could not be fully loaded',
        );
      }
      final byPubkey = <String, List<Event>>{};
      for (final event in [...current.events, ...legacy.events]) {
        if (!chunk.contains(event.pubkey)) continue;
        byPubkey.putIfAbsent(event.pubkey, () => []).add(event);
      }
      for (final pubkey in chunk) {
        profiles[pubkey] = _preferPublishedProfileBadges(
          pubkey,
          _newestParsedProfileBadges(byPubkey[pubkey] ?? const <Event>[]),
        );
      }
    }
    return profiles;
  }

  /// Accepts [award] by publishing the current user's profile badge list.
  ///
  /// Throws:
  ///
  /// * [BadgeAccountUnavailableException] if there is no current pubkey.
  /// * [StateError] if the signer returns an
  ///   event for a different account or `created_at`.
  /// * [BadgeSigningException] if signing is declined or times out.
  /// * [BadgeWriteRefusedException] if the relays cannot confirm the
  ///   current list, the account changes during the edit, or the replacement
  ///   would be stamped past the clock window.
  /// * [BadgePublishException] when no relay confirms the published list.
  Future<void> acceptAward(BadgeAwardViewData award) =>
      _withProfileBadgeWrite((pubkey) async {
        final currentProfileBadges = await _readProfileBadgesForWrite(pubkey);
        final coordinate = award.definitionCoordinate;
        final awardEventId = award.awardEventId;
        final current =
            currentProfileBadges?.badges ?? const <Nip58ProfileBadgeRef>[];

        // Accepting the award that is already pinned leaves the list as it is,
        // including any other pair that names the same badge.
        final alreadyAccepted = current.any(
          (ref) =>
              ref.definitionCoordinate == coordinate &&
              ref.awardEventId == awardEventId,
        );

        // Otherwise one entry per badge, not per award: being awarded the same
        // badge twice is normal, and appending a second a/e pair for the same
        // coordinate renders the badge twice on the profile.
        final refs = alreadyAccepted
            ? current.toList(growable: false)
            : [
                for (final ref in current)
                  if (ref.definitionCoordinate != coordinate) ref,
                Nip58ProfileBadgeRef(
                  definitionCoordinate: coordinate,
                  awardEventId: awardEventId,
                ),
              ];

        await _publishProfileBadges(
          refs,
          source: currentProfileBadges,
          owner: pubkey,
        );
      });

  /// Removes [award] from the current user's profile badge list.
  ///
  /// Throws:
  ///
  /// * [BadgeAccountUnavailableException] if there is no current pubkey.
  /// * [StateError] if the signer returns an
  ///   event for a different account or `created_at`.
  /// * [BadgeSigningException] if signing is declined or times out.
  /// * [BadgeWriteRefusedException] if the relays cannot confirm the
  ///   current list, the account changes during the edit, or the replacement
  ///   would be stamped past the clock window.
  /// * [BadgePublishException] when no relay confirms the published list.
  Future<void> removeAward(BadgeAwardViewData award) =>
      _unpinCoordinate(award.definitionCoordinate);

  /// Drops the badge at [coordinate] from the current user's profile badge
  /// list, publishing nothing when it was not pinned in the first place.
  ///
  /// [expectedOwner] pins the account, as for [_withProfileBadgeWrite].
  Future<void> _unpinCoordinate(String coordinate, {String? expectedOwner}) =>
      _withProfileBadgeWrite(expectedOwner: expectedOwner, (pubkey) async {
        final currentProfileBadges = await _readProfileBadgesForWrite(pubkey);
        final refs =
            currentProfileBadges?.badges ?? const <Nip58ProfileBadgeRef>[];
        final remaining = [
          for (final ref in refs)
            if (ref.definitionCoordinate != coordinate) ref,
        ];
        if (remaining.length == refs.length) return;

        await _publishProfileBadges(
          remaining,
          source: currentProfileBadges,
          owner: pubkey,
        );
      });

  /// Flushes durable account-owned badge choices after startup or reconnect.
  Future<void> synchronizeAccountState() =>
      _dismissalSync.synchronize(_requireCurrentPubkey());

  Future<void> startAccountState() =>
      _dismissalSync.start(_requireCurrentPubkey());

  Future<void> closeAccountState() => _dismissalSync.close();

  /// Brings the dismissed badge at [definitionCoordinate] back into the
  /// awarded list.
  ///
  /// Throws:
  ///
  /// * [BadgeAccountUnavailableException] if there is no current pubkey.
  /// * [StateError] if its badge state is
  ///   already closed when the call starts.
  /// * [BadgeAccountStateClosedException] if that state closes after the call
  ///   starts and before the choice is saved.
  Future<void> unhideAward(String definitionCoordinate) async {
    final pubkey = _requireCurrentPubkey();
    await _dismissalSync.whileOpen(pubkey, () async {
      final dismissed = await _dismissalSync.setHidden(
        pubkey,
        _dismissalSync.storedCoordinates(pubkey),
        definitionCoordinate,
        hidden: false,
      );
      if (_dismissalSync.storedCoordinates(pubkey).isNotEmpty ||
          dismissed.isNotEmpty) {
        await _dismissalSync.writeCoordinates(pubkey, dismissed);
      }
    });
  }

  /// Dismisses the badge at [definitionCoordinate] for the current user.
  ///
  /// Keyed on the badge, not on the award event that delivered it: the
  /// awarded list shows one row per badge — the newest award wins — so a
  /// dismissal keyed on an event id died the moment the same badge was
  /// awarded again, which is exactly what an account handing out unwanted
  /// badges does.
  ///
  /// Throws:
  ///
  /// * [BadgeAccountUnavailableException] if there is no current pubkey.
  /// * [StateError] if its badge state is
  ///   already closed when the call starts.
  /// * [BadgeAccountStateClosedException] if that state closes after the call
  ///   starts and before the choice is saved.
  Future<void> hideAward(String definitionCoordinate) async {
    final pubkey = _requireCurrentPubkey();
    await _dismissalSync.whileOpen(pubkey, () async {
      final dismissed = await _dismissalSync.setHidden(
        pubkey,
        _dismissalSync.storedCoordinates(pubkey),
        definitionCoordinate,
        hidden: true,
      );
      await _dismissalSync.writeCoordinates(pubkey, dismissed);
    });
  }

  /// Coordinates of the current user's badges that [recipientPubkey] was
  /// awarded.
  ///
  /// Reads only this recipient's awards, so an older one still counts after
  /// the user has published more awards than [loadCreatedBadges] reads. Only
  /// signature-verified awards count.
  ///
  /// Throws [BadgeAccountUnavailableException] if there is no current pubkey, and
  /// [BadgeReadIncompleteException] when a readable relay did not finish the
  /// read or the read may have been capped: a caller deciding whether to award again must
  /// not mistake a missing answer for "not awarded".
  Future<Set<String>> loadCoordinatesAwardedTo(
    String recipientPubkey, {
    int limit = 100,
  }) async {
    final pubkey = _requireCurrentPubkey();
    final result = await _nostrClient.readEvents(
      [
        Filter(
          authors: [pubkey],
          kinds: [EventKind.badgeAward],
          p: [recipientPubkey],
          limit: limit,
        ),
      ],
      // A cached row merged in could trim a live award out of the batch.
      useCache: false,
      maxCollectedEvents: limit,
    );
    if (!_isAnsweredInFull(result)) {
      throw const BadgeReadIncompleteException(
        'Awards to this recipient could not be completely loaded',
      );
    }
    final coordinates = <String>{};
    for (final event in result.events) {
      final award = Nip58BadgeParser.parseAward(event);
      if (award == null ||
          event.pubkey != pubkey ||
          !award.recipientPubkeys.contains(recipientPubkey) ||
          !_isIssuedByBadgeOwner(award) ||
          !await _isVerifiedBadgeEvent(event)) {
        continue;
      }
      coordinates.add(award.definitionCoordinate);
    }
    return coordinates;
  }

  /// Whether every readable relay answered without an unexpected cap.
  ///
  /// `isComplete` covers only the relays that took the request; one that could
  /// not take it may hold more.
  static bool _isAnsweredInFull(QueryResult read) =>
      read.isComplete &&
      !read.hasCapEvidence &&
      read.authRestrictedRelays.isEmpty &&
      read.unsentNetworkRelayCount == 0 &&
      read.unansweredRelayCount == 0;

  Future<List<Nip58BadgeAward>> _queryAwardsForRecipient(String pubkey) async {
    final events = await _nostrClient.queryEvents([
      Filter(kinds: [EventKind.badgeAward], p: [pubkey], limit: 100),
    ]);

    return events
        .map(Nip58BadgeParser.parseAward)
        .whereType<Nip58BadgeAward>()
        .where((award) => award.recipientPubkeys.contains(pubkey))
        .where(_isIssuedByBadgeOwner)
        .toList(growable: false);
  }

  /// Whether [award] was signed by the issuer of the badge it points at.
  ///
  /// A kind 8 naming you is not proof the badge's owner awarded it: this
  /// query filters on `p`, not on the author, so anyone could publish an
  /// award for someone else's coordinate and have it land in the awarded
  /// list carrying that badge's real name and artwork. The coordinate
  /// already encodes the issuer, so this costs no extra relay round trip.
  static bool _isIssuedByBadgeOwner(Nip58BadgeAward award) {
    final coordinate = BadgeCoordinate.parse(award.definitionCoordinate);
    return coordinate != null && coordinate.pubkey == award.event.pubkey;
  }

  /// Runs [operation] once every earlier profile badge edit has settled, so
  /// each edit reads the list the one before it published.
  ///
  /// The queue slot is taken before the first await, and the account is
  /// checked again when the turn comes. A caller that settled on an account
  /// earlier passes it as [expectedOwner], so a switch since then refuses the
  /// edit instead of applying it to the new account's list.
  Future<void> _withProfileBadgeWrite(
    Future<void> Function(String owner) operation, {
    String? expectedOwner,
  }) async {
    final owner = expectedOwner ?? _requireCurrentPubkey();
    final previous = _profileBadgeWriteTail;
    final finished = Completer<void>();
    _profileBadgeWriteTail = finished.future;
    try {
      if (previous != null) await previous;
      _ensureCurrentPubkey(owner);
      await operation(owner);
    } finally {
      finished.complete();
      if (identical(_profileBadgeWriteTail, finished.future)) {
        _profileBadgeWriteTail = null;
      }
    }
  }

  void _ensureCurrentPubkey(String owner) {
    if (_currentPubkey() != owner) {
      throw const BadgeWriteRefusedException(
        'Account changed during a badge write',
      );
    }
  }

  /// The newest profile badge list of [owner] in either NIP-58 format, to
  /// build its replacement from; null when no relay holds one.
  ///
  /// Throws [BadgeWriteRefusedException] when a relay did not answer in full:
  /// it may hold a newer list, whose badges the replacement would drop.
  Future<Nip58ProfileBadges?> _readProfileBadgesForWrite(String owner) async {
    // Divine reads badges from its own relay, whatever the user's list has.
    final extraRelays = _publicReadRelays ?? const <String>[];
    final reads = await Future.wait([
      _nostrClient.readCurrentVersion(
        kind: EventKind.profileBadges,
        pubkey: owner,
        extraRelays: extraRelays,
      ),
      _nostrClient.readCurrentVersion(
        kind: EventKind.badgeSet,
        pubkey: owner,
        dTag: 'profile_badges',
        extraRelays: extraRelays,
      ),
    ]);
    _ensureCurrentPubkey(owner);
    final failed = reads.whereType<CurrentVersionFailed>();
    if (failed.isNotEmpty) {
      throw BadgeWriteRefusedException(
        'Could not confirm the latest profile badges from relays',
        gap: _relayGapOf(failed),
      );
    }
    return _preferPublishedProfileBadges(
      owner,
      _newestParsedProfileBadges([
        for (final read in reads.whereType<CurrentVersionFound>()) read.event,
      ]),
    );
  }

  /// What kept all of [reads] from finishing, as one gap.
  RelayGap? _relayGapOf(Iterable<CurrentVersionFailed> reads) => RelayGap.of(
    CurrentVersionFailed(
      noRelay: reads.every((read) => read.noRelay),
      answeredRelays: [for (final read in reads) ...read.answeredRelays],
      unansweredRelays: [for (final read in reads) ...read.unansweredRelays],
      incompleteRelays: [for (final read in reads) ...read.incompleteRelays],
    ),
    defaultRelayUrl: _definitionRelayUrl ?? _nostrClient.defaultRelayUrl,
  );

  Future<Nip58ProfileBadges?> _latestProfileBadges(
    String pubkey, {
    List<String>? tempRelays,
    _BadgeEventReader? read,
    _BadgeEventReader? supplement,
  }) async {
    final ask =
        read ??
        (Filter filter) =>
            _nostrClient.queryEvents([filter], tempRelays: tempRelays);
    final filters = [
      Filter(authors: [pubkey], kinds: [EventKind.profileBadges], limit: 10),
      Filter(
        authors: [pubkey],
        kinds: [EventKind.badgeSet],
        d: ['profile_badges'],
        limit: 10,
      ),
    ];
    final results = await Future.wait(filters.map(ask));
    // NIP-58 treats legacy 30008/d=profile_badges as equivalent to 10008.
    // A reply in either format competes with both saved forms. Without a
    // relay list the cache must not override the index.
    var fromRelays = _newestParsedProfileBadges([...results[0], ...results[1]]);
    if (fromRelays != null && supplement != null) {
      final saved = await Future.wait(filters.map(supplement));
      fromRelays = _newestParsedProfileBadges([
        fromRelays.event,
        ...saved[0],
        ...saved[1],
      ]);
    }

    return _preferPublishedProfileBadges(pubkey, fromRelays);
  }

  Future<Map<String, Nip58ProfileBadges?>> _latestProfileBadgesForAuthors(
    List<String> pubkeys, {
    List<String>? tempRelays,
  }) async {
    if (pubkeys.isEmpty) return const {};
    final pubkeySet = pubkeys.toSet();
    final filters = [
      Filter(
        authors: pubkeys,
        kinds: [EventKind.profileBadges],
        limit: pubkeys.length * _profileBadgeEventsPerAuthorLimit,
      ),
      Filter(
        authors: pubkeys,
        kinds: [EventKind.badgeSet],
        d: ['profile_badges'],
        limit: pubkeys.length * _profileBadgeEventsPerAuthorLimit,
      ),
    ];
    // NostrClient answers only single-filter queries from its local cache.
    final results = await Future.wait([
      for (final filter in filters)
        _nostrClient.queryEvents([filter], tempRelays: tempRelays),
    ]);

    final byPubkey = <String, List<Event>>{};
    for (final event in results.expand((events) => events)) {
      if (!pubkeySet.contains(event.pubkey)) continue;
      byPubkey.putIfAbsent(event.pubkey, () => []).add(event);
    }

    return {
      for (final pubkey in pubkeys)
        pubkey: _preferPublishedProfileBadges(
          pubkey,
          _newestParsedProfileBadges(byPubkey[pubkey] ?? const <Event>[]),
        ),
    };
  }

  Nip58ProfileBadges? _preferPublishedProfileBadges(
    String pubkey,
    Nip58ProfileBadges? fromRelays,
  ) {
    final published = _publishedProfileBadges;
    if (published == null || published.pubkey != pubkey) return fromRelays;
    // A same-second tie resolves in canonical order, as relays resolve it. A
    // local write never ties its own source: each is stamped strictly later.
    return _newestParsedProfileBadges([
      published.badges.event,
      if (fromRelays != null) fromRelays.event,
    ]);
  }

  /// Returns the authenticated definition for any viewer, including guests.
  ///
  /// The exact coordinate is verified for attribution and report targets,
  /// including a pending local edit. Returns null when no authentic matching
  /// definition is available; this read does not load awards or acceptance.
  Future<Nip58BadgeDefinition?> loadDetailDefinition(
    BadgeCoordinate coordinate,
  ) async {
    final read = await _nostrClient.readEvents(
      [
        Filter(
          authors: [coordinate.pubkey],
          kinds: [EventKind.badgeDefinition],
          d: [coordinate.identifier],
          limit: _detailDefinitionLimit,
        ),
      ],
      tempRelays: _publicReadRelays,
      maxCollectedEvents: _detailDefinitionLimit,
    );
    final candidates = read.events.toList()..sort(_compareReplaceableEvents);
    Nip58BadgeDefinition? fromRelay;
    for (final event in candidates) {
      fromRelay = await _verifiedPublicDefinition(
        event,
        coordinate: coordinate,
      );
      if (fromRelay != null) break;
    }
    final published = _publishedDefinitions[coordinate.value];
    if (published == null ||
        (fromRelay != null &&
            fromRelay.event.createdAt > published.event.createdAt)) {
      return fromRelay;
    }
    // A local edit can reach the UI before the relay returns its revision.
    return await _verifiedPublicDefinition(
          published.event,
          coordinate: coordinate,
        ) ??
        fromRelay;
  }

  Future<Nip58BadgeDefinition?> _loadDefinition(String coordinate) async {
    final parts = _parseCoordinate(coordinate);
    if (parts == null || parts.kind != EventKind.badgeDefinition) {
      return null;
    }

    final events = await _nostrClient.queryEvents([
      Filter(
        authors: [parts.pubkey],
        kinds: [EventKind.badgeDefinition],
        d: [parts.dTag],
        limit: 1,
      ),
    ]);

    final sorted = events.toList()
      ..sort((left, right) => right.createdAt.compareTo(left.createdAt));
    final fromRelay = sorted.isEmpty
        ? null
        : Nip58BadgeParser.parseDefinition(sorted.first);
    return _preferPublishedDefinition(coordinate, fromRelay);
  }

  /// Prefers a definition this repository published over a relay read that is
  /// not strictly newer.
  ///
  /// A genuinely newer definition — an edit made on another device — still
  /// wins, so this stops mattering as soon as the relay catches up.
  Nip58BadgeDefinition? _preferPublishedDefinition(
    String coordinate,
    Nip58BadgeDefinition? fromRelay,
  ) {
    final published = _publishedDefinitions[coordinate];
    if (published == null) return fromRelay;
    if (fromRelay != null &&
        fromRelay.event.createdAt > published.event.createdAt) {
      return fromRelay;
    }
    return published;
  }

  /// The current version of the user's badge at [coordinate], or null when
  /// there is none.
  ///
  /// Throws [BadgeDefinitionRefusedException] when a relay did not answer in
  /// full, and [BadgeWriteRefusedException] when the read did not finish for
  /// another reason.
  Future<Event?> _currentDefinitionForWrite(BadgeCoordinate coordinate) async {
    final read = await _nostrClient.readCurrentVersion(
      kind: EventKind.badgeDefinition,
      pubkey: coordinate.pubkey,
      dTag: coordinate.identifier,
      // Divine reads badges from its own relay, whatever the user's list has.
      extraRelays: _publicReadRelays ?? const [],
    );
    final published = _publishedDefinitions[coordinate.value]?.event;
    switch (read) {
      case CurrentVersionFound(:final event):
        return _newestVersion([event, ?published]);
      case CurrentVersionAbsent():
        return published != null && _mayNotBeServedYet(published)
            ? published
            : null;
      case CurrentVersionFailed(
        :final answeredRelays,
        :final unansweredRelays,
        :final incompleteRelays,
      ):
        if (answeredRelays.isEmpty) {
          throw const BadgeRelaysUnreachableException();
        }
        final incomplete = [...unansweredRelays, ...incompleteRelays];
        if (incomplete.isEmpty) {
          throw const BadgeWriteRefusedException(
            'Every relay answered, but the read did not finish in time',
          );
        }
        if (incomplete.any(_isPrimaryRelay)) {
          throw const BadgePrimaryRelayUnansweredException();
        }
        throw BadgeRelaysUnansweredException(incomplete);
    }
  }

  /// [version], or what it was built on when it is an attempt from here that
  /// no relay confirmed; null when that attempt was a new badge.
  ///
  /// The user was told the attempt failed, so the form decides again.
  Event? _beforeUnconfirmed(Event version) {
    Event? base = version;
    while (base != null && _unconfirmedDefinitions.containsKey(base.id)) {
      base = _unconfirmedDefinitions[base.id];
    }
    return base;
  }

  bool _isPrimaryRelay(String url) {
    final primary = _definitionRelayUrl;
    return primary != null &&
        normalizeRelayUrl(url) == normalizeRelayUrl(primary);
  }

  Future<Nip58BadgeDefinition> _publishDefinition(
    BadgeCoordinate coordinate, {
    required List<List<String>> tags,
    Event? source,
  }) async {
    final Event event;
    try {
      event = await _signAndPublish(
        kind: EventKind.badgeDefinition,
        label: 'badge definition',
        // The signer attributes the edit to this app, not to the last one.
        tags: Nip89ClientTag.withoutClientTag(tags),
        content: source?.content ?? '',
        expectedPubkey: coordinate.pubkey,
        createdAt: _nextTimestamp(
          coordinate.value,
          kind: EventKind.badgeDefinition,
          source: source,
        ),
      );
    } on BadgePublishException catch (error) {
      _unconfirmedDefinitions[error.outcome.eventId] = source;
      rethrow;
    }

    final definition = Nip58BadgeParser.parseDefinition(event);
    if (definition == null) {
      throw StateError('Signed badge definition event is not parseable');
    }
    _publishedDefinitions[definition.coordinate] = definition;
    _knownBadgeCreator = definition.event.pubkey;
    return definition;
  }

  static void _requireNameAndArtwork(BadgeDefinitionDraft draft) {
    _requireText(draft.name, 'name');
    _requireText(draft.imageUrl, 'imageUrl');
  }

  static void _requireText(String value, String field) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, field, 'A badge needs one');
    }
  }

  /// The current user's badge definitions, newest per identifier.
  ///
  /// Merges in anything this repository published that the relay is not
  /// serving yet, so a badge created or edited moments ago is already part
  /// of the list.
  Future<List<Nip58BadgeDefinition>> _ownDefinitions(
    String pubkey, {
    required int limit,
  }) async {
    final events = await _queryDefinitionsByAuthor(pubkey, limit: limit);
    final byCoordinate = {
      for (final definition in _newestDefinitionPerIdentifier(events))
        definition.coordinate: definition,
    };
    for (final published in _publishedDefinitions.values) {
      if (published.event.pubkey != pubkey) continue;
      byCoordinate[published.coordinate] = _preferPublishedDefinition(
        published.coordinate,
        byCoordinate[published.coordinate],
      )!;
    }
    return byCoordinate.values.toList(growable: false);
  }

  /// The `created_at` for a replacement of the event at [address], strictly
  /// later than [source] and than every earlier attempt made here.
  int _nextTimestamp(String address, {required int kind, Event? source}) {
    final now = clock.now().millisecondsSinceEpoch ~/ 1000;
    // Start from the signer's usual backdate, which absorbs a device clock
    // that runs a little fast; only a newer source or an earlier attempt
    // pushes the stamp later.
    var timestamp = now - NostrTimestamp.getDriftToleranceForKind(kind);
    final latest = source?.createdAt;
    if (latest != null && latest >= timestamp) timestamp = latest + 1;
    final attempted = _attemptedAt[address];
    if (attempted != null && attempted >= timestamp) timestamp = attempted + 1;
    if (timestamp > now + _futureBudgetSeconds) {
      throw const BadgeWriteRefusedException(
        'Badge timestamp exceeds the clock window',
      );
    }
    // Reserve before signing: a send whose ACK is lost may already be live.
    _attemptedAt[address] = timestamp;
    return timestamp;
  }

  Future<void> _publishProfileBadges(
    List<Nip58ProfileBadgeRef> refs, {
    required Nip58ProfileBadges? source,
    required String owner,
  }) async {
    final tags = <List<String>>[];
    final retained = <(String, String)>{};
    // The signer stamps attribution from the current preference only when no
    // client tag is present, so the old one would credit the wrong app.
    final sourceTags = Nip89ClientTag.withoutClientTag(
      source?.event.tags ?? const <List<String>>[],
    );
    for (var index = 0; index < sourceTags.length; index++) {
      final tag = sourceTags[index];
      final next = index + 1 < sourceTags.length ? sourceTags[index + 1] : null;
      if (tag.length >= 2 &&
          tag[0] == 'a' &&
          next != null &&
          next.length >= 2 &&
          next[0] == 'e') {
        // Keep the original pair verbatim, including relay hints and fields
        // this client does not understand. Only the changed badge is replaced.
        for (final ref in refs) {
          if (ref.definitionCoordinate == tag[1] &&
              ref.awardEventId == next[1]) {
            tags
              ..add(List<String>.of(tag))
              ..add(List<String>.of(next));
            retained.add((ref.definitionCoordinate, ref.awardEventId));
            break;
          }
        }
        index++;
      } else {
        // An a or e tag outside a pair names no badge. Copied verbatim it can
        // fuse with a neighbour into a pin the user never made, once the pair
        // between them is removed.
        final unpairedBadgeTag =
            tag.length >= 2 && (tag[0] == 'a' || tag[0] == 'e');
        final legacyIdentifier =
            source?.isLegacyProfileBadges == true &&
            tag.length >= 2 &&
            tag[0] == 'd' &&
            tag[1] == 'profile_badges';
        if (!unpairedBadgeTag && !legacyIdentifier) {
          tags.add(List<String>.of(tag));
        }
      }
    }
    for (final ref in refs) {
      if (!retained.add((ref.definitionCoordinate, ref.awardEventId))) {
        continue;
      }
      tags
        ..add(['a', ref.definitionCoordinate])
        ..add(['e', ref.awardEventId]);
    }

    final event = await _signAndPublish(
      kind: EventKind.profileBadges,
      label: 'profile badges',
      tags: tags,
      content: source?.event.content ?? '',
      expectedPubkey: owner,
      createdAt: _nextTimestamp(
        owner,
        kind: EventKind.profileBadges,
        source: source?.event,
      ),
    );

    final published = Nip58BadgeParser.parseProfileBadges(event);
    if (published != null) {
      _publishedProfileBadges = (pubkey: event.pubkey, badges: published);
    }
  }

  /// Signs and publishes an event, returning the signed event.
  ///
  /// With [expectedPubkey], the account is checked before and after signing
  /// and the event must be that account's; with [createdAt], the signer must
  /// keep that timestamp. [canPublish] guards subscription ownership after
  /// asynchronous signing; a superseded edit fails before publication.
  ///
  /// Throws [BadgeSigningException] when signing fails, [StateError] when the
  /// signed event breaks either expectation,
  /// [BadgeWriteRefusedException] when the account changes,
  /// [BadgeReadIncompleteException] when a subscription edit is superseded,
  /// and [BadgePublishException] when no relay confirms the publish.
  Future<Event> _signAndPublish({
    required int kind,
    required String label,
    required List<List<String>> tags,
    bool Function(Event event)? canPublish,
    String content = '',
    String? expectedPubkey,
    int? createdAt,
  }) async {
    if (expectedPubkey != null) _ensureCurrentPubkey(expectedPubkey);
    final event = await _signEvent(
      kind: kind,
      content: content,
      tags: tags,
      createdAt: createdAt,
    );
    // Before the null check: a signer that gives up because the user signed
    // out is a refused edit, not a signing failure.
    if (expectedPubkey != null) _ensureCurrentPubkey(expectedPubkey);
    if (event == null) {
      throw BadgeSigningException('Could not sign $label event');
    }

    if (canPublish != null && !canPublish(event)) {
      throw const BadgeReadIncompleteException(
        'Badge subscription edit was superseded',
      );
    }
    if (expectedPubkey != null && event.pubkey != expectedPubkey) {
      throw StateError('The $label event was signed by a different account');
    }
    if (createdAt != null && event.createdAt != createdAt) {
      throw StateError(
        'The $label event was signed with a different timestamp',
      );
    }
    final outcome = await _nostrClient.publishEventAwaitOk(event);
    if (outcome.failed) {
      throw BadgePublishException(
        'Could not publish $label event: ${outcome.summary}',
        outcome: outcome,
        eventKind: kind,
      );
    }
    return event;
  }

  Future<Set<String>> _dismissedCoordinates(
    String pubkey,
    Future<List<Nip58BadgeAward>> awards,
  ) => _dismissalSync.whileOpen(pubkey, () async {
    final localFuture = awards.then(
      (awards) => _dismissalSync.localCoordinates(pubkey, awards),
    );
    final dismissed = await _dismissalSync.load(pubkey, localFuture);
    final local = await localFuture;
    if (local.isNotEmpty || dismissed.isNotEmpty) {
      await _dismissalSync.writeCoordinates(pubkey, dismissed);
    }
    return dismissed;
  });

  String _requireCurrentPubkey() {
    final pubkey = _currentPubkey();
    if (pubkey == null || pubkey.isEmpty) {
      throw const BadgeAccountUnavailableException();
    }
    return pubkey;
  }

  static Nip58ProfileBadges? _newestParsedProfileBadges(List<Event> events) {
    final parsed = events
        .map(Nip58BadgeParser.parseProfileBadges)
        .whereType<Nip58ProfileBadges>()
        .toList(growable: false);
    if (parsed.isEmpty) return null;

    final sorted = parsed.toList()
      ..sort((left, right) {
        final byCreatedAt = right.event.createdAt.compareTo(
          left.event.createdAt,
        );
        if (byCreatedAt != 0) return byCreatedAt;

        final byKind = (right.isLegacyProfileBadges ? 0 : 1).compareTo(
          left.isLegacyProfileBadges ? 0 : 1,
        );
        if (byKind != 0) return byKind;

        return left.event.id.compareTo(right.event.id);
      });
    return sorted.first;
  }

  static bool _containsBadgeCoordinate(
    Nip58ProfileBadges? profileBadges,
    Nip58BadgeAward award,
  ) {
    return _containsBadgeCoordinateValue(
      profileBadges,
      award.definitionCoordinate,
    );
  }

  static bool _containsBadgeCoordinateValue(
    Nip58ProfileBadges? profileBadges,
    String coordinate,
  ) {
    return profileBadges?.badges.any(
          (ref) => ref.definitionCoordinate == coordinate,
        ) ??
        false;
  }

  static ({int kind, String pubkey, String dTag})? _parseCoordinate(
    String coordinate,
  ) {
    final parts = coordinate.split(':');
    if (parts.length < 3) return null;
    final kind = int.tryParse(parts[0]);
    if (kind == null || parts[1].isEmpty) return null;
    return (kind: kind, pubkey: parts[1], dTag: parts.sublist(2).join(':'));
  }

  /// Exact owner compatibility inputs removed only by explicit account erasure.
  static Iterable<String> localAccountKeys(String pubkey) =>
      BadgeDismissalSync.localCompatibilityKeys(pubkey);
}

/// Deduplicates identical relay lookups within one dashboard load pass.
///
/// Memoizes futures so concurrent requests for the same definition
/// coordinate or pubkey share a single relay query. Created per public
/// load call — never stored on the repository — so a failed pass does not
/// poison a retry with cached errors.
class _DashboardLookupMemo {
  final Map<String, Future<Nip58BadgeDefinition?>> _definitions = {};
  final Map<String, Future<Nip58ProfileBadges?>> _profileBadges = {};
  final Map<String, Future<List<Nip58BadgeAward>>> _issuedAwards = {};

  Future<Nip58BadgeDefinition?> definition(
    String coordinate,
    Future<Nip58BadgeDefinition?> Function() load,
  ) => _definitions.putIfAbsent(coordinate, load);

  Future<Nip58ProfileBadges?> profileBadges(
    String pubkey,
    Future<Nip58ProfileBadges?> Function() load,
  ) => _profileBadges.putIfAbsent(pubkey, load);

  Future<Map<String, Nip58ProfileBadges?>> profileBadgeChunk(
    List<String> pubkeys,
    Future<Map<String, Nip58ProfileBadges?>> Function(List<String>) load,
  ) async {
    // The awarded section may already be reading the viewer's own profile.
    // Share that future and issue one request for the remaining authors.
    final missing = pubkeys
        .where((key) => !_profileBadges.containsKey(key))
        .toList();
    if (missing.isNotEmpty) {
      final batch = load(missing);
      for (final key in missing) {
        _profileBadges[key] = batch.then((profiles) => profiles[key]);
      }
    }
    final profiles = await Future.wait([
      for (final key in pubkeys) _profileBadges[key]!,
    ]);
    return {for (final (index, key) in pubkeys.indexed) key: profiles[index]};
  }

  /// Awards authored by [pubkey]. Shared by the issued and created passes,
  /// which read the same `kind:8`-by-author query.
  Future<List<Nip58BadgeAward>> issuedAwards(
    String pubkey,
    Future<List<Nip58BadgeAward>> Function() load,
  ) => _issuedAwards.putIfAbsent(pubkey, load);
}

/// Badge label to fall back on when no kind-30009 definition loaded: the
/// d-tag half of the coordinate, or the whole coordinate when it has no
/// d-tag.
///
/// The coordinate comes from an `a` tag on someone else's award or profile
/// badges event, so it is remote text and it renders as a badge name.
/// [Nip58BadgeDefinition] sanitizes the definition-backed path; this covers
/// the one that bypasses it.
String _definitionNameFromCoordinate(String coordinate) {
  final parts = coordinate.split(':');
  if (parts.length < 3) return sanitizeUtf16(coordinate);
  return sanitizeUtf16(parts.sublist(2).join(':'));
}
