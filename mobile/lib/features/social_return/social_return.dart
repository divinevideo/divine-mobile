// ABOUTME: Local Following visit boundaries and opt-in social preview rules.
// ABOUTME: These decisions never enqueue or deliver messages or alerts.

import 'package:flutter/foundation.dart';
import 'package:models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

const bool socialPreview =
    !kReleaseMode && bool.fromEnvironment('DIVINE_SOCIAL_TEST');

/// A visit stores one time, never an inventory of videos or people.
class FollowingVisits {
  FollowingVisits(this._prefs);

  final SharedPreferences _prefs;
  static const _prefix = 'following_last_visit_';

  static String key(String owner) => '$_prefix$owner';

  Future<void> clearOtherAccounts(String? owner) async {
    for (final name in _prefs.getKeys()) {
      if (name.startsWith(_prefix) && (owner == null || name != key(owner))) {
        await _prefs.remove(name);
      }
    }
  }

  String? _owner;
  Future<int?>? _cutoff;

  // Loading, failure and empty states unmount the picker. They must not
  // advance the cutoff on the next successful snapshot of the same visit.
  Future<int?> start(String owner, int now) {
    if (owner != _owner) leave();
    _owner = owner;
    return _cutoff ??= _recordVisit(owner, now);
  }

  void leave() {
    _owner = null;
    _cutoff = null;
  }

  Future<int?> _recordVisit(String owner, int now) async {
    final previous = _prefs.getInt(key(owner));
    final saved = _prefs.setInt(key(owner), now);
    await clearOtherAccounts(owner);
    return await saved && previous != null && previous < now ? previous : null;
  }

  Future<void> reset(String owner) async {
    if (_owner == owner) _cutoff = Future.value();
    await _prefs.remove(key(owner));
  }
}

/// Index into the same filtered snapshot the pager uses. No re-fetch or
/// separate "unseen" assumption. An addressable edit occupies one slot.
List<int> followingIndices(
  List<VideoEvent> videos, {
  required int? previous,
  required int now,
  required bool Function(VideoEvent) hidden,
}) {
  final indices = <int>[];
  if (previous == null) return indices;
  final seen = <String>{};
  for (final (index, video) in videos.indexed) {
    if (video.createdAt <= previous ||
        video.createdAt > now ||
        video.id.isEmpty ||
        video.pubkey.isEmpty ||
        !video.hasVideo ||
        video.hasContentWarning ||
        video.shouldShowWarning ||
        video.isExpired ||
        hidden(video) ||
        !seen.add(video.feedDedupKey)) {
      continue;
    }
    indices.add(index);
    if (indices.length == 6) break;
  }
  return indices;
}

/// Match the staff featured-tab window. No identifier except the public
/// edition date leaves the device, even in an invitation to a specific peer.
String? editionLink(
  DateTime now, {
  bool enabled = socialPreview,
  String date = const String.fromEnvironment('DIVINE_SIX_DATE'),
  String tabId = const String.fromEnvironment('DIVINE_SIX_TAB_ID'),
}) {
  if (!enabled ||
      !RegExp(r'^ft_[a-z0-9]{8}$').hasMatch(tabId) ||
      !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
    return null;
  }
  final start = DateTime.tryParse('${date}T18:00:00');
  if (start == null ||
      !start.toIso8601String().startsWith(date) ||
      now.isBefore(start) ||
      !now.isBefore(DateTime(start.year, start.month, start.day + 1, 18))) {
    return null;
  }
  return 'https://divine.video/six/$date';
}

enum WeekStatus { available, waiting, invited, active, closed }

typedef ClipWeek = ({WeekStatus status, String? invitation});

const weekTag = 'divine:clip-week';

/// Derive mutual consent only from persisted encrypted conversation messages.
/// A leave, decline or cancellation closes that invitation for both people.
/// Duplicate invites do not restart the week or bypass an exit.
ClipWeek clipWeek(
  List<DmMessage> messages, {
  required String owner,
  required String peer,
  required int now,
}) {
  final relevant =
      messages
          .where(
            (message) =>
                (message.senderPubkey == owner ||
                    message.senderPubkey == peer) &&
                message.messageKind == 14 &&
                !message.isMarkedSensitive &&
                message.retractionStatus == DmRetractionStatus.none &&
                message.createdAt <= now &&
                message.tags.any((tag) => tag.firstOrNull == weekTag),
          )
          .toList()
        ..sort((a, b) {
          final byTime = a.createdAt.compareTo(b.createdAt);
          return byTime != 0 ? byTime : a.id.compareTo(b.id);
        });

  // Establish each week's first invitation before checking expiry. A second
  // device may have sent another invitation before it learned of the first.
  const week = 7 * Duration.secondsPerDay;
  DmMessage? invitation;
  for (final message in relevant) {
    if (invitation != null && message.createdAt < invitation.createdAt + week) {
      continue;
    }
    if (message.tags.any((tag) => listEquals(tag, const [weekTag, 'invite']))) {
      invitation = message;
    }
  }
  if (invitation == null || now >= invitation.createdAt + week) {
    return (status: WeekStatus.available, invitation: null);
  }
  var status = invitation.senderPubkey == owner
      ? WeekStatus.waiting
      : WeekStatus.invited;
  for (final m in relevant) {
    if (m.createdAt < invitation.createdAt || m.id == invitation.id) continue;
    for (final tag in m.tags) {
      if (tag.length != 3 ||
          tag.first != weekTag ||
          tag.last != invitation.id) {
        continue;
      }
      if (tag[1] == 'leave') {
        return (status: WeekStatus.closed, invitation: invitation.id);
      }
      if (tag[1] == 'accept' && m.senderPubkey != invitation.senderPubkey) {
        status = WeekStatus.active;
      }
    }
  }
  return (status: status, invitation: invitation.id);
}

/// A caller with verified history can vary one existing opted-in bell row.
/// A notification timestamp or an empty local cache never establishes a gap.
class VerifiedReturn {
  const VerifiedReturn({
    required this.creator,
    required this.videoId,
    required this.bellEnabled,
    required this.previousPost,
    required this.currentPost,
  });

  final String creator;
  final String videoId;
  final bool bellEnabled;
  final DateTime previousPost;
  final DateTime currentPost;

  bool matches(VideoNotification row, DateTime now) =>
      bellEnabled &&
      creator.isNotEmpty &&
      videoId.isNotEmpty &&
      row.type == NotificationKind.newPost &&
      row.totalCount == 1 &&
      row.actors.single.pubkey == creator &&
      row.videoEventId == videoId &&
      !currentPost.isAfter(now) &&
      currentPost.difference(previousPost) >= const Duration(days: 30);
}
