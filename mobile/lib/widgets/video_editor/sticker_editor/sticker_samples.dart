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
    StickerSampleGroup.social: social(_social(context, options)),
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

/// What a sticker of [kind] shows before its creator fills it in: made-up
/// content, which never goes on a video.
///
/// `null` for a sound credit and a challenge, whose content comes from the
/// video. So does a reply's, but it loses it once its author is blocked.
SocialStickerData? socialStickerSampleOf(
  BuildContext context,
  SocialStickerKind kind,
) {
  final l10n = context.l10n;
  final now = clock.now();
  final localeName = Localizations.localeOf(context).toString();
  final use24HourFormat = MediaQuery.alwaysUse24HourFormatOf(context);
  return switch (kind) {
    SocialStickerKind.soundCredit || SocialStickerKind.challenge => null,
    SocialStickerKind.reply => SocialStickerData(
      kind: kind,
      name: l10n.socialStickerKindLabel(kind),
    ),
    SocialStickerKind.poll => SocialStickerData(
      kind: kind,
      pollQuestion: l10n.videoEditorSocialStickerPollSampleQuestion,
      pollOptions: [
        l10n.videoEditorSocialStickerPollSampleYes,
        l10n.videoEditorSocialStickerPollSampleNo,
      ],
    ),
    // Years read the same in every language.
    SocialStickerKind.quiz => SocialStickerData(
      kind: kind,
      pollQuestion: l10n.videoEditorSocialStickerQuizSampleQuestion,
      pollOptions: const ['2013', '2015'],
      quizAnswer: 0,
    ),
    SocialStickerKind.slider => SocialStickerData(
      kind: kind,
      pollQuestion: l10n.videoEditorSocialStickerSliderSampleQuestion,
      sliderEmoji: '😋',
    ),
    SocialStickerKind.question => SocialStickerData.interactive(
      kind,
      prompt: l10n.videoEditorSocialStickerQuestionSample,
    ),
    SocialStickerKind.addYours => SocialStickerData.interactive(
      kind,
      prompt: l10n.videoEditorSocialStickerAddYoursSample,
      // A prompt without Latin letters or digits makes no hashtag.
      hashtag:
          SocialStickerData.hashtagForPrompt(
            l10n.videoEditorSocialStickerAddYoursSample,
          ) ??
          l10n.videoEditorSocialStickerHashtagSample,
    ),
    SocialStickerKind.replies => SocialStickerData.interactive(
      kind,
      prompt: l10n.videoEditorSocialStickerRepliesSample,
    ),
    SocialStickerKind.countdown => SocialStickerData.countdown(
      now: now.add(const Duration(days: 11)),
      localeName: localeName,
      use24HourFormat: use24HourFormat,
    ).copyWith(countdownTitle: l10n.videoEditorSocialStickerCountdownSample),
    SocialStickerKind.rsvp => SocialStickerData.rsvp(
      now: now.add(const Duration(days: 4)),
      localeName: localeName,
      use24HourFormat: use24HourFormat,
      // A sample is never placed: the sheet makes the sticker anew.
      id: 'sample',
    ).copyWith(countdownTitle: l10n.videoEditorSocialStickerRsvpSample),
    SocialStickerKind.hashtag => SocialStickerData(
      kind: kind,
      hashtag: l10n.videoEditorSocialStickerHashtagSample,
    ),
    SocialStickerKind.mention => SocialStickerData(
      kind: kind,
      name: l10n.videoEditorSocialStickerMentionSample,
    ),
    // Four people, so the sample shows how a crew counts the rest; only the
    // first two are named on it.
    SocialStickerKind.crew => SocialStickerData(
      kind: kind,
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
    SocialStickerKind.link => SocialStickerData(
      kind: kind,
      url: 'https://divine.video',
    ),
    SocialStickerKind.playlist => SocialStickerData(
      kind: kind,
      playlistTitle: l10n.videoEditorSocialStickerPlaylistSample,
    ),
  };
}

/// What an info sticker of [kind] shows before it has its value.
InfoStickerData infoStickerSampleOf(
  BuildContext context,
  InfoStickerKind kind,
) {
  final now = clock.now();
  final sticker = InfoStickerData.initial(
    kind: kind,
    locale: Localizations.localeOf(context),
    use24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return switch (kind) {
    InfoStickerKind.time ||
    InfoStickerKind.date ||
    InfoStickerKind.moon => sticker.copyWith(dateTime: now),
    InfoStickerKind.weather => sticker.copyWith(
      weather: InfoStickerWeather.clear,
      temperatureCelsius: 21,
    ),
    InfoStickerKind.location => sticker.copyWith(
      placeName: context.l10n.videoEditorInfoStickerLocation,
    ),
    InfoStickerKind.sun => sticker.copyWith(
      sunrise: DateTime(now.year, now.month, now.day, 7),
      sunset: DateTime(now.year, now.month, now.day, 19),
    ),
    InfoStickerKind.dayCount => sticker.copyWith(dayNumber: 12, dayTotal: 30),
    InfoStickerKind.altitude => sticker.copyWith(altitudeMeters: 1200),
    InfoStickerKind.battery => sticker.copyWith(batteryLevel: 80),
    InfoStickerKind.recTimer => sticker,
  };
}

List<SocialStickerData> _interactive(
  BuildContext context,
  StickerSampleOptions options,
) {
  SocialStickerData? sample(SocialStickerKind kind) =>
      socialStickerSampleOf(context, kind);
  if (options.hasInteractiveCard) {
    return [?sample(SocialStickerKind.countdown), ?options.reply];
  }

  return [
    ?sample(SocialStickerKind.poll),
    ?sample(SocialStickerKind.addYours),
    ?sample(SocialStickerKind.slider),
    if (options.canAskQuestion) ?sample(SocialStickerKind.question),
    ?sample(SocialStickerKind.quiz),
    ?sample(SocialStickerKind.replies),
    ?sample(SocialStickerKind.countdown),
    if (options.canPlanEvent) ?sample(SocialStickerKind.rsvp),
    ?options.reply,
  ];
}

/// The playlist is offered whether or not the creator has a list yet: its
/// sheet says how to make one public.
List<SocialStickerData> _social(
  BuildContext context,
  StickerSampleOptions options,
) {
  SocialStickerData? sample(SocialStickerKind kind) =>
      socialStickerSampleOf(context, kind);
  return [
    // The challenge the video is recorded for comes first: it is why the
    // creator is here.
    ?options.challenge,
    ?sample(SocialStickerKind.hashtag),
    ?sample(SocialStickerKind.mention),
    ?sample(SocialStickerKind.crew),
    ?sample(SocialStickerKind.link),
    ?options.soundCredit,
    ?sample(SocialStickerKind.playlist),
  ];
}

List<InfoStickerData> _info(BuildContext context) => [
  for (final kind in const [
    InfoStickerKind.time,
    InfoStickerKind.weather,
    InfoStickerKind.location,
    InfoStickerKind.date,
    InfoStickerKind.sun,
    InfoStickerKind.dayCount,
    InfoStickerKind.altitude,
    InfoStickerKind.battery,
    InfoStickerKind.recTimer,
    InfoStickerKind.moon,
  ])
    infoStickerSampleOf(context, kind),
];
