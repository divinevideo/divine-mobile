// ABOUTME: Publishes the NIP-52 calendar event an RSVP sticker points to, reads
// ABOUTME: who said they come, and publishes the viewer's own kind:31925 RSVP.

import 'dart:math' as math;

import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart'
    show Event, Filter, NostrTimestamp, PublishOutcome;
import 'package:rsvp_repository/src/calendar_event.dart';
import 'package:rsvp_repository/src/rsvp_attendance.dart';

/// Signs an event of [kind] as the signed-in account, stamped [createdAt]
/// when given, or gives `null` when it cannot.
typedef RsvpEventSigner =
    Future<Event?> Function({
      required int kind,
      required String content,
      required List<List<String>> tags,
      int? createdAt,
    });

/// Whether the account with hex public key `pubkey` is hidden from the
/// viewer, because they blocked or muted it, or it blocked them.
typedef RsvpBlockFilter = bool Function(String pubkey);

/// Whether the signed-in account may not plan or join events, as a
/// protected minor may not.
typedef RsvpRestriction = bool Function();

/// A calendar event or an RSVP that could not be read, signed or sent.
class RsvpException implements Exception {
  /// Creates the exception.
  const RsvpException(this.message, {this.outcome, this.gap});

  /// What went wrong.
  final String message;

  /// How the relays answered, when the event was signed and sent.
  final PublishOutcome? outcome;

  /// Which relays left the version it replaces unknown, when that is why
  /// nothing was sent.
  final RelayGap? gap;

  @override
  String toString() => 'RsvpException: $message';
}

/// A calendar event or an RSVP saying the account comes, refused because the
/// signed-in account may not plan or join events.
class RsvpRestrictedException extends RsvpException {
  /// Creates the exception.
  const RsvpRestrictedException(super.message);

  @override
  String toString() => 'RsvpRestrictedException: $message';
}

/// Calendar events on videos and the RSVPs on them.
///
/// Both are addressable, so a new version replaces the one before and is
/// stamped after it. An RSVP is published only once every relay said which
/// version it replaces; a calendar event also goes out while a relay is
/// silent, see [publishCalendarEvent].
/// The RSVPs are counted here from the `kind:31925` events the relays hold,
/// read in one request of at most [maxRsvpsRead]. An RSVP the viewer sent
/// here counts as theirs before the relays return it; see [ownResponseKept].
class RsvpRepository {
  /// Creates the repository, reading and publishing through [nostrClient],
  /// signing with [signEvent] as the account [currentPubkey] names. [now] is
  /// the Nostr time a replacement is stamped after. Those [blockFilter]
  /// hides are left out of who [visible] shows, and while [isRestricted]
  /// the account may not plan or join an event.
  RsvpRepository({
    required NostrClient nostrClient,
    required RsvpEventSigner signEvent,
    required String? Function() currentPubkey,
    RsvpBlockFilter? blockFilter,
    RsvpRestriction? isRestricted,
    int Function() now = NostrTimestamp.now,
  }) : _nostrClient = nostrClient,
       _signEvent = signEvent,
       _currentPubkey = currentPubkey,
       _blockFilter = blockFilter,
       _isRestricted = isRestricted,
       _now = now;

  final NostrClient _nostrClient;
  final RsvpEventSigner _signEvent;
  final String? Function() _currentPubkey;
  final RsvpBlockFilter? _blockFilter;
  final RsvpRestriction? _isRestricted;
  final int Function() _now;

  /// Whether the signed-in account may not plan or join an event now. It may
  /// still say it no longer comes.
  bool get isRestricted => _isRestricted?.call() ?? false;

  /// The kind of an RSVP.
  static const int rsvpKind = 31925;

  /// The most RSVPs one read asks for, the most the Divine relays answer.
  static const int maxRsvpsRead = 5000;

  /// How long an RSVP sent here counts while the relays do not return it.
  ///
  /// A relay's `OK` means it took the RSVP, not that it serves it yet, so a
  /// read soon after would show the viewer's answer undone.
  static const Duration ownResponseKept = Duration(minutes: 10);

  /// The latest RSVP each account sent here on each event, by [_ownKey].
  final Map<String, Event> _sent = {};

  /// When the newest RSVP each account was read to have sent on each event,
  /// by [_ownKey]. Another client can file it under another `d`, which
  /// the version an answer replaces does not include, so the answer is
  /// stamped after it to count as the newest.
  final Map<String, int> _seenOwn = {};

  /// Publishes [event] as the signed-in account, replacing the version of it
  /// they published before, if any; the address viewers answer it at.
  ///
  /// A relay that does not say which version it holds does not stop it, as
  /// that would keep back the video that points to it. [event] is the whole
  /// new version, so nothing only that relay holds is lost: the read only
  /// gives the time to stamp it after, and without one it is stamped now.
  ///
  /// Throws an [RsvpException] when there is no account, it could not be
  /// signed, or no relay took it, and an [RsvpRestrictedException] when the
  /// account may not plan an event, as asked right before it is signed and
  /// again right before it is sent.
  Future<String> publishCalendarEvent(CalendarEvent event) async {
    final pubkey = _currentPubkey();
    if (pubkey == null) {
      throw const RsvpException('No account to publish the calendar event as');
    }
    final createdAt = await _stampAfterCurrent(
      kind: CalendarEvent.eventKind,
      pubkey: pubkey,
      dTag: event.id,
      needsEveryRelay: false,
    );
    _checkMayJoin('calendar event');
    final signed = await _signEvent(
      kind: CalendarEvent.eventKind,
      content: '',
      tags: event.toTags(),
      createdAt: createdAt,
    );
    final checked = _checkSigned(signed, pubkey, what: 'calendar event');
    _checkMayJoin('calendar event');
    await _publish(checked, what: 'calendar event');
    return event.addressOf(checked.pubkey);
  }

  /// Who is coming to the calendar event at [address], and what the viewer
  /// said. A read no relay answered in time finds no one. Accounts the
  /// block filter hides are still in; [visible] leaves them out.
  ///
  /// Throws an [ArgumentError] if [address] is no calendar event's.
  Future<RsvpAttendance> fetchAttendance(String address) async {
    _checkAddress(address);
    final viewer = _currentPubkey();
    final read = await _nostrClient.queryEvents([
      Filter(kinds: [rsvpKind], a: [address], limit: maxRsvpsRead),
      // The viewer's own answer, which the newest RSVPs may leave out.
      if (viewer != null)
        Filter(kinds: [rsvpKind], authors: [viewer], d: [address], limit: 1),
    ]);
    final latest = <String, ({Event event, RsvpStatus status})>{};
    void consider(Event event) {
      final status = _statusOf(event, address);
      if (status == null) return;
      final before = latest[event.pubkey];
      if (before == null || _isNewer(event, before.event)) {
        latest[event.pubkey] = (event: event, status: status);
      }
    }

    read.forEach(consider);
    final sent = viewer == null ? null : _sent[_ownKey(viewer, address)];
    if (sent != null && _now() - sent.createdAt < ownResponseKept.inSeconds) {
      consider(sent);
    }
    final own = viewer == null ? null : latest[viewer];
    if (viewer != null && own != null) {
      // A later read that misses it must not lower the floor.
      _seenOwn.update(
        _ownKey(viewer, address),
        (seen) => math.max(seen, own.event.createdAt),
        ifAbsent: () => own.event.createdAt,
      );
    }
    final going =
        latest.values
            .where((rsvp) => rsvp.status == RsvpStatus.accepted)
            .map((rsvp) => rsvp.event)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return RsvpAttendance(
      going: [for (final event in going) event.pubkey],
      // The viewer's answer can come back from both filters.
      countIsAtLeast:
          {for (final event in read) event.id}.length >= maxRsvpsRead,
      ownStatus: own?.status,
    );
  }

  /// [attendance] without the accounts the block filter hides now, so they
  /// are not counted either. The viewer always stays.
  ///
  /// It reads nothing, so a block or mute made since [attendance] was read
  /// applies at once, and an answer on its way is kept.
  RsvpAttendance visible(RsvpAttendance attendance) {
    final viewer = _currentPubkey();
    return RsvpAttendance(
      going: [
        for (final pubkey in attendance.going)
          if (pubkey == viewer || !(_blockFilter?.call(pubkey) ?? false))
            pubkey,
      ],
      countIsAtLeast: attendance.countIsAtLeast,
      ownStatus: attendance.ownStatus,
    );
  }

  /// Answers the calendar event at [address] with [status] as the viewer,
  /// replacing what they answered before.
  ///
  /// Throws:
  ///
  /// * [ArgumentError] if [address] is no calendar event's.
  /// * [RsvpException] if there is no account, the RSVP it replaces could not
  ///   be read from every relay, it could not be signed, or no relay took it.
  /// * [RsvpRestrictedException] if the account may not join an event, as
  ///   asked right before it is signed and again right before it is sent,
  ///   unless [status] says it does not come.
  Future<void> respond(String address, {required RsvpStatus status}) async {
    _checkAddress(address);
    final viewer = _currentPubkey();
    if (viewer == null) {
      throw const RsvpException('No account to answer the calendar event as');
    }
    // One RSVP per account and event, so a new answer replaces the last.
    final dTag = address;
    final key = _ownKey(viewer, address);
    final readAfter = await _stampAfterCurrent(
      kind: rsvpKind,
      pubkey: viewer,
      dTag: dTag,
    );
    final before = [
      ?readAfter,
      if (_sent[key] case final sent?) sent.createdAt + 1,
      if (_seenOwn[key] case final seen?) seen + 1,
    ];
    final createdAt = before.isEmpty
        ? null
        : math.max(before.reduce(math.max), _now());
    if (status != RsvpStatus.declined) _checkMayJoin('RSVP');
    final signed = await _signEvent(
      kind: rsvpKind,
      content: '',
      tags: [
        ['a', address],
        ['d', dTag],
        ['status', status.name],
        ['p', CalendarEvent.pubkeyOfAddress(address)!],
      ],
      createdAt: createdAt,
    );
    final checked = _checkSigned(signed, viewer, what: 'RSVP');
    if (status != RsvpStatus.declined) _checkMayJoin('RSVP');
    await _publish(checked, what: 'RSVP');
    _sent[key] = checked;
  }

  /// The time a replacement of the newest [kind] event by [pubkey] at
  /// [dTag] is stamped with: after that one, or `null` for now when there is
  /// none.
  ///
  /// When it cannot be read from every relay, a relay that did not answer may
  /// hold a newer version, which a replacement built without it would delete.
  /// This then throws an [RsvpException] naming the gap when
  /// [needsEveryRelay], and gives `null` for now otherwise.
  Future<int?> _stampAfterCurrent({
    required int kind,
    required String pubkey,
    required String dTag,
    bool needsEveryRelay = true,
  }) async {
    final current = await _nostrClient.readCurrentVersion(
      kind: kind,
      pubkey: pubkey,
      dTag: dTag,
    );
    return switch (current) {
      CurrentVersionFound(:final event) => math.max(
        event.createdAt + 1,
        _now(),
      ),
      CurrentVersionAbsent() => null,
      CurrentVersionFailed() when !needsEveryRelay => null,
      CurrentVersionFailed() => throw RsvpException(
        'Could not read the version it replaces from every relay',
        gap: RelayGap.of(
          current,
          defaultRelayUrl: _nostrClient.defaultRelayUrl,
        ),
      ),
    };
  }

  /// [signed], once it is known to be signed by [pubkey], the account whose
  /// version it replaces was read.
  ///
  /// Throws an [RsvpException] when it is missing or signed by another
  /// account: the signed-in account can change while that read is on its way.
  static Event _checkSigned(
    Event? signed,
    String pubkey, {
    required String what,
  }) {
    if (signed == null) throw RsvpException('Could not sign the $what');
    if (signed.pubkey != pubkey) {
      throw RsvpException('The account changed before the $what was signed');
    }
    return signed;
  }

  Future<void> _publish(Event event, {required String what}) async {
    final PublishOutcome outcome;
    try {
      outcome = await _nostrClient.publishEventAwaitOk(event);
    } on Exception catch (error) {
      throw RsvpException('Could not send the $what: $error');
    }
    if (outcome.failed) {
      throw RsvpException(
        'No relay took the $what: ${outcome.summary}',
        outcome: outcome,
      );
    }
  }

  /// Throws an [RsvpRestrictedException] when the account may not plan or
  /// join an event. Asked right before signing, so a verdict that came in
  /// during the read before it stops [what], and again right before sending,
  /// for one that came in while an external signer was asked to sign.
  void _checkMayJoin(String what) {
    if (isRestricted) {
      throw RsvpRestrictedException('The account may not send this $what');
    }
  }

  /// What [event] says about coming to [address], or `null` when it is no
  /// RSVP to it.
  static RsvpStatus? _statusOf(Event event, String address) {
    if (event.kind != rsvpKind) return null;
    String? tag(String name) => event.tags
        .where((tag) => tag.length > 1 && tag[0] == name)
        .map((tag) => tag[1])
        .firstOrNull;
    if (tag('a') != address) return null;
    return RsvpStatus.parse(tag('status'));
  }

  /// Whether [event] replaces [other]: it is later, or as late with the
  /// lower id (NIP-01).
  static bool _isNewer(Event event, Event other) =>
      event.createdAt > other.createdAt ||
      (event.createdAt == other.createdAt && event.id.compareTo(other.id) < 0);

  static String _ownKey(String pubkey, String address) => '$pubkey|$address';

  static void _checkAddress(String address) {
    if (CalendarEvent.pubkeyOfAddress(address) == null) {
      throw ArgumentError.value(address, 'address', 'No calendar event');
    }
  }
}
