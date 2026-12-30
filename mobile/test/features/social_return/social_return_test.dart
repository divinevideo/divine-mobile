// ABOUTME: Exercises private return visits, permitted shares and opt-in pairs.
// ABOUTME: Uses synthetic messages only, with no relays or push transport.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/features/social_return/social_drafts.dart';
import 'package:openvine/features/social_return/social_return.dart';
import 'package:openvine/l10n/generated/app_localizations_en.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Social return preview', () {
    final owner = 'a' * 64;
    final friend = 'b' * 64;
    final now = DateTime(2026, 12, 31, 18);
    final seconds = now.millisecondsSinceEpoch ~/ 1000;

    VideoEvent video(int age) => VideoEvent(
      id: age.toString(),
      pubkey: friend,
      createdAt: seconds - age,
      content: '',
      timestamp: now.subtract(Duration(seconds: age)),
      videoUrl: 'https://example.test/movie.mp4',
    );

    test('a new visit is private to one account and reset clears it', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final visits = FollowingVisits(prefs);
      expect(await visits.start(owner, seconds - 100), isNull);
      visits.leave();
      expect(await visits.start(owner, seconds), seconds - 100);
      expect(await visits.start(owner, seconds + 1), seconds - 100);
      visits.leave();
      expect(await visits.start(owner, seconds + 2), seconds);
      expect(await visits.start(friend, seconds), isNull);
      expect(prefs.getInt(FollowingVisits.key(owner)), isNull);
      await visits.reset(friend);
      expect(await visits.start(friend, seconds + 1), isNull);
    });

    test('the live eligible set is bounded, deduplicated and withdrawable', () {
      final videos = [
        video(0),
        video(0),
        video(-1),
        for (var i = 1; i <= 10; i++) video(i),
      ];
      List<int> indices(int? previous, {int? hidden}) => followingIndices(
        videos,
        previous: previous,
        now: seconds,
        hidden: (v) => v.id == hidden?.toString(),
      );
      expect(indices(null), isEmpty);
      expect(indices(seconds), isEmpty);
      expect(indices(seconds - 100), [0, 3, 4, 5, 6, 7]);
      expect(indices(seconds - 4, hidden: 2), [0, 3, 5]);
      videos.clear();
      expect(indices(seconds - 100), isEmpty);
    });

    test(
      'only an open configured staff edition yields a clean public link',
      () {
        String? link(
          DateTime time, {
          String date = '2026-12-31',
          String tab = 'ft_42abcdef',
          bool enabled = true,
        }) => editionLink(time, date: date, tabId: tab, enabled: enabled);
        expect(link(now), 'https://divine.video/six/2026-12-31');
        expect(link(now, enabled: false), isNull);
        expect(link(now, tab: ''), isNull);
        expect(link(now, date: '2026-12-31?person=someone'), isNull);
        expect(link(now, date: '2026-11-61'), isNull);
        expect(link(now.subtract(const Duration(seconds: 1))), isNull);
        expect(link(DateTime(2027, 1, 1, 18)), isNull);
      },
    );

    DmMessage message(String sender, int age, List<String> tag, {String? id}) =>
        DmMessage(
          id: id ?? age.toString(),
          conversationId: 'thread',
          senderPubkey: sender,
          content: 'example',
          createdAt: seconds - age,
          giftWrapId: 'wrap',
          tags: [tag],
        );

    test(
      'a mutual week needs the other person and expires without renewal',
      () {
        final invite = message(owner, 300, const [
          'divine:clip-week',
          'invite',
        ]);
        final accept = message(friend, 200, [
          'divine:clip-week',
          'accept',
          invite.id,
        ]);
        final exit = message(owner, 100, [
          'divine:clip-week',
          'leave',
          invite.id,
        ]);
        ClipWeek week(
          List<DmMessage> messages, {
          String? viewer,
          int later = 0,
        }) => clipWeek(
          messages,
          owner: viewer ?? owner,
          peer: viewer == null ? friend : owner,
          now: seconds + later,
        );
        expect(week([]).status, WeekStatus.available);
        expect(week([invite, invite]).status, WeekStatus.waiting);
        expect(week([invite], viewer: friend).status, WeekStatus.invited);
        expect(
          week([invite, message(owner, 200, accept.tags.single)]).status,
          WeekStatus.waiting,
        );
        expect(
          week([
            invite,
            message(friend, 200, ['divine:clip-week', 'accept', 'another']),
          ]).status,
          WeekStatus.waiting,
        );
        expect(week([accept, invite]).status, WeekStatus.active);
        expect(week([exit, accept, invite]).status, WeekStatus.closed);
        expect(
          week([exit, accept, invite], viewer: friend).status,
          WeekStatus.closed,
        );
        expect(
          week([accept, invite], later: 7 * 86400).status,
          WeekStatus.available,
        );
        expect(week([accept]).status, WeekStatus.available);
      },
    );

    test('a delayed duplicate cannot reopen a declined invitation', () {
      const day = Duration.secondsPerDay;
      final invite = message(owner, 7 * day, const [weekTag, 'invite']);
      final duplicate = message(owner, 6 * day, const [weekTag, 'invite']);
      final decline = message(friend, 5 * day, [weekTag, 'leave', invite.id]);
      final messages = [duplicate, decline, invite];
      ClipWeek at(int time) =>
          clipWeek(messages, owner: friend, peer: owner, now: time);

      expect(at(seconds - 1), (
        status: WeekStatus.closed,
        invitation: invite.id,
      ));
      expect(at(seconds), (status: WeekStatus.available, invitation: null));
      final fresh = message(owner, 0, const [weekTag, 'invite']);
      messages.insert(0, fresh);
      expect(at(seconds), (status: WeekStatus.invited, invitation: fresh.id));
      expect(at(seconds + 7 * day).status, WeekStatus.available);
    });

    test(
      'simultaneous invitations resolve by ID regardless of arrival order',
      () {
        final first = message(owner, 10, const [
          weekTag,
          'invite',
        ], id: 'a' * 64);
        final second = message(friend, 10, const [
          weekTag,
          'invite',
        ], id: 'b' * 64);
        for (final messages in [
          [first, second],
          [second, first],
        ]) {
          expect(clipWeek(messages, owner: owner, peer: friend, now: seconds), (
            status: WeekStatus.waiting,
            invitation: first.id,
          ));
        }
      },
    );

    test(
      'only a writable one-to-one thread can offer an invitation or edition',
      () {
        final l10n = AppLocalizationsEn();
        Map<String, SocialDraft> choices({
          bool? hidden = false,
          bool ready = true,
          bool enabled = true,
          List<String>? recipients,
          List<DmMessage> messages = const [],
        }) => socialDrafts(
          l10n: l10n,
          owner: owner,
          recipients: recipients ?? [friend],
          hidden: hidden,
          ready: ready,
          messages: messages,
          now: now,
          enabled: enabled,
          date: '2026-12-31',
          tabId: 'ft_12345678',
        );
        expect(choices(hidden: null), isEmpty);
        expect(choices(hidden: true), isEmpty);
        expect(choices(ready: false), isEmpty);
        expect(choices(enabled: false), isEmpty);
        expect(choices(recipients: [owner]), isEmpty);
        expect(choices(recipients: [owner, friend]), isEmpty);
        final selected = choices()[l10n.dmInviteWeekAction]!;
        expect(
          choices()[l10n.dmShareSix]!.text,
          'https://divine.video/six/2026-12-31',
        );
        final existing = message(friend, 100, const [weekTag, 'invite']);
        final current = choices(messages: [existing]);
        expect(current.containsValue(selected), isFalse);
        expect(current[l10n.dmAcceptWeek]!.invitation, existing.id);
        expect(current[l10n.dmDeclineWeek]!.action, 'leave');
        expect(choices().containsValue(current[l10n.dmAcceptWeek]), isFalse);
      },
    );
  });
}
