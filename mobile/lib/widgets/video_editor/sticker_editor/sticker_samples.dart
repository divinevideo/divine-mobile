// ABOUTME: The info, social and interactive stickers the sticker sheet offers,
// ABOUTME: each as a sample filled with made-up values.

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/widgets/video_editor/info_sticker/info_sticker_labels.dart';
import 'package:openvine/widgets/video_editor/info_sticker/info_sticker_view.dart';
import 'package:openvine/widgets/video_editor/social_sticker/interactive_sticker_card.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_labels.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_view.dart';

/// The groups the sticker sheet shows its samples in.
enum StickerSampleGroup {
  interactive,
  social,
  info;

  /// What the group is called: "Interactive", "Social" or "Info".
  String label(AppLocalizations l10n) => switch (this) {
    interactive => l10n.videoEditorInteractiveStickersTitle,
    social => l10n.videoEditorSocialStickersTitle,
    info => l10n.videoEditorInfoStickersTitle,
  };
}

/// One kind of sticker that is set up before it goes on the video, and what
/// it looks like.
class StickerSample {
  const StickerSample({
    required this.kind,
    required this.label,
    required this.child,
  });

  /// A [SocialStickerKind] or an [InfoStickerKind].
  final Enum kind;

  /// What [kind] is called.
  final String label;

  /// The sticker itself, at the size it is drawn at on a video.
  final Widget child;
}

/// Which stickers the video and the account can take, and what the video
/// gives some of them to show.
class StickerSampleOptions {
  const StickerSampleOptions({
    this.soundCredit,
    this.challenge,
    this.reply,
    this.hasInteractiveCard = false,
    this.canAskQuestion = true,
    this.canPlanEvent = true,
  });

  /// The credit for the video's first creditable sound, or `null` when it has
  /// none, which leaves the sound sticker out.
  final SocialStickerData? soundCredit;

  /// The sticker pointing to the challenge the video is recorded for, or
  /// `null` when it is recorded for none, which leaves it out.
  final SocialStickerData? challenge;

  /// The sticker showing what the video replies to, or `null` when it replies
  /// to nothing, which leaves it out.
  final SocialStickerData? reply;

  /// Whether the video has an interactive card already, which leaves all of
  /// them out: a video carries one.
  final bool hasInteractiveCard;

  /// Whether the account may ask a question: its answers come as private
  /// messages, which an account restricted to messaging Divine alone could
  /// never receive.
  final bool canAskQuestion;

  /// Whether the account may plan an event: protected minors are kept out of
  /// events, which tie them to a time and a crowd, as they are out of
  /// messages.
  final bool canPlanEvent;
}

/// The samples of each group, for a video and account with these [options].
///
/// The interactive ones come last once the video has a card, which leaves few
/// of them. Neighbours in a list sit side by side in the sheet, so each pairs a
/// tall one with a tall one.
Map<StickerSampleGroup, List<StickerSample>> stickerSamplesOf(
  BuildContext context,
  StickerSampleOptions options,
) {
  final l10n = context.l10n;
  List<StickerSample> social(List<SocialStickerData> stickers) => [
    for (final sticker in stickers)
      StickerSample(
        kind: sticker.kind,
        label: l10n.socialStickerKindLabel(sticker.kind),
        child: SocialStickerView(
          data: sticker,
          responses: sampleStickerResponses,
        ),
      ),
  ];
  final interactive = social(_interactive(context, options));
  return {
    if (!options.hasInteractiveCard)
      StickerSampleGroup.interactive: interactive,
    StickerSampleGroup.social: social(_social(l10n, options)),
    StickerSampleGroup.info: [
      for (final sticker in _info(context))
        StickerSample(
          kind: sticker.kind,
          label: l10n.infoStickerKindLabel(sticker.kind),
          child: InfoStickerView(data: sticker),
        ),
    ],
    if (options.hasInteractiveCard) StickerSampleGroup.interactive: interactive,
  };
}

List<SocialStickerData> _interactive(
  BuildContext context,
  StickerSampleOptions options,
) {
  final l10n = context.l10n;
  final now = clock.now();
  final localeName = Localizations.localeOf(context).toString();
  final use24HourFormat = MediaQuery.alwaysUse24HourFormatOf(context);
  final countdown = SocialStickerData.countdown(
    now: now.add(const Duration(days: 11)),
    localeName: localeName,
    use24HourFormat: use24HourFormat,
  ).copyWith(countdownTitle: l10n.videoEditorSocialStickerCountdownSample);
  if (options.hasInteractiveCard) return [countdown, ?options.reply];

  return [
    SocialStickerData(
      kind: SocialStickerKind.poll,
      pollQuestion: l10n.videoEditorSocialStickerPollSampleQuestion,
      pollOptions: [
        l10n.videoEditorSocialStickerPollSampleYes,
        l10n.videoEditorSocialStickerPollSampleNo,
      ],
    ),
    SocialStickerData.interactive(
      SocialStickerKind.addYours,
      prompt: l10n.videoEditorSocialStickerAddYoursSample,
      hashtag: SocialStickerData.hashtagForPrompt(
        l10n.videoEditorSocialStickerAddYoursSample,
      ),
    ),
    SocialStickerData(
      kind: SocialStickerKind.slider,
      pollQuestion: l10n.videoEditorSocialStickerSliderSampleQuestion,
      sliderEmoji: '😋',
    ),
    if (options.canAskQuestion)
      SocialStickerData.interactive(
        SocialStickerKind.question,
        prompt: l10n.videoEditorSocialStickerQuestionSample,
      ),
    // Years read the same in every language.
    SocialStickerData(
      kind: SocialStickerKind.quiz,
      pollQuestion: l10n.videoEditorSocialStickerQuizSampleQuestion,
      pollOptions: const ['2013', '2015'],
      quizAnswer: 0,
    ),
    SocialStickerData.interactive(
      SocialStickerKind.replies,
      prompt: l10n.videoEditorSocialStickerRepliesSample,
    ),
    countdown,
    if (options.canPlanEvent)
      SocialStickerData.rsvp(
        now: now.add(const Duration(days: 4)),
        localeName: localeName,
        use24HourFormat: use24HourFormat,
        // A sample is never placed: the sheet makes the sticker anew.
        id: 'sample',
      ).copyWith(countdownTitle: l10n.videoEditorSocialStickerRsvpSample),
    ?options.reply,
  ];
}

/// The playlist is offered whether or not the creator has a list yet: its
/// sheet says how to make one public.
List<SocialStickerData> _social(
  AppLocalizations l10n,
  StickerSampleOptions options,
) => [
  // The challenge the video is recorded for comes first: it is why the
  // creator is here.
  ?options.challenge,
  SocialStickerData(
    kind: SocialStickerKind.hashtag,
    hashtag: l10n.videoEditorSocialStickerHashtagSample,
  ),
  SocialStickerData(
    kind: SocialStickerKind.mention,
    name: l10n.videoEditorSocialStickerMentionSample,
  ),
  // Four people, so the sample shows how a crew counts the rest; only the
  // first two are named on it.
  SocialStickerData(
    kind: SocialStickerKind.crew,
    people: [
      for (final (index, name) in [
        l10n.videoEditorSocialStickerCrewSampleFirst,
        l10n.videoEditorSocialStickerCrewSampleSecond,
        l10n.videoEditorSocialStickerCrewSampleFirst,
        l10n.videoEditorSocialStickerCrewSampleSecond,
      ].indexed)
        SocialStickerPerson(pubkey: '$index', name: name),
    ],
  ),
  // A domain is not translated; Divine's own stands in for any.
  const SocialStickerData(
    kind: SocialStickerKind.link,
    url: 'https://divine.video',
  ),
  ?options.soundCredit,
  SocialStickerData(
    kind: SocialStickerKind.playlist,
    playlistTitle: l10n.videoEditorSocialStickerPlaylistSample,
  ),
];

List<InfoStickerData> _info(BuildContext context) {
  final now = clock.now();
  InfoStickerData sticker(InfoStickerKind kind) => InfoStickerData.initial(
    kind: kind,
    locale: Localizations.localeOf(context),
    use24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return [
    sticker(InfoStickerKind.time).copyWith(dateTime: now),
    sticker(InfoStickerKind.weather).copyWith(
      weather: InfoStickerWeather.clear,
      temperatureCelsius: 21,
    ),
    sticker(
      InfoStickerKind.location,
    ).copyWith(placeName: context.l10n.videoEditorInfoStickerLocation),
    sticker(InfoStickerKind.date).copyWith(dateTime: now),
    sticker(InfoStickerKind.sun).copyWith(
      sunrise: DateTime(now.year, now.month, now.day, 7),
      sunset: DateTime(now.year, now.month, now.day, 19),
    ),
    sticker(InfoStickerKind.dayCount).copyWith(dayNumber: 12, dayTotal: 30),
    sticker(InfoStickerKind.altitude).copyWith(altitudeMeters: 1200),
    sticker(InfoStickerKind.battery).copyWith(batteryLevel: 80),
    sticker(InfoStickerKind.recTimer),
    sticker(InfoStickerKind.moon).copyWith(dateTime: now),
  ];
}
