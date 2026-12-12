import 'dart:convert';

import 'package:quest_repository/quest_repository.dart';

/// The quest ids of the contract's `progress_active.json` fixture, by day.
const questIdsByDay = <String>[
  'profile_basics',
  'like_videos',
  'follow_creators',
  'first_comment',
  'first_video',
  'follow_hashtag',
  'invite_friend',
  'reply_comment',
  'repost_video',
  'post_with_sound',
  'send_message',
  'challenge_or_prompt',
  'make_list',
  'welcome_newcomer',
  'share_invite_link',
  'start_group_chat',
  'invite_collaborator',
  'reply_own_comment',
  'daily_prompt',
  'share_external',
  'share_to_group',
  'share_invite_link',
  'post_with_friend',
  'comment_new_creators',
  'post_in_room',
  'share_list',
  'daily_prompt',
  'repost_newcomer',
  'thank_people',
  'recap_video',
];

/// Days whose quest is confirmed by an app report in the fixture.
const _appDays = {7, 11, 15, 16, 20, 21, 22, 26};

/// One day's overrides for [progressJson].
typedef DayOverride = ({String? questId, String? confirmation, String? state});

/// Builds a progress response body.
///
/// Days up to [today] are `open`, later days `locked`, unless [days]
/// overrides them.
String progressJson({
  String status = 'active',
  int today = 30,
  Map<int, DayOverride> days = const {},
  bool featuringOptIn = false,
}) {
  return jsonEncode({
    'version': 1,
    'status': status,
    'joinedAt': '2026-11-20T13:00:00Z',
    if (status == 'active') 'today': today,
    'deadline': '2027-01-04T05:00:00Z',
    'days': [
      for (var day = 1; day <= 30; day++)
        {
          'day': day,
          'questId': days[day]?.questId ?? questIdsByDay[day - 1],
          'confirmation':
              days[day]?.confirmation ??
              (_appDays.contains(day) ? 'app' : 'public'),
          'state': days[day]?.state ?? (day <= today ? 'open' : 'locked'),
          'onTime': false,
          'completedAt': null,
          'params': <String, Object?>{},
        },
    ],
    'awards': <Object?>[],
    'featuringOptIn': featuringOptIn,
  });
}

/// [progressJson] parsed into a document, as the client returns it.
QuestProgressDocument progressDocument({
  String status = 'active',
  int today = 30,
  Map<int, DayOverride> days = const {},
}) => QuestProgressDocument.parse(
  progressJson(status: status, today: today, days: days),
);

/// A [DayOverride] that only sets the state.
DayOverride withState(String state) =>
    (questId: null, confirmation: null, state: state);
