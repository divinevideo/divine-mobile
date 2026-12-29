// ABOUTME: Feature flag enum defining available feature flags for Divine
// ABOUTME: Provides type-safe flag definitions with display names and descriptions

enum FeatureFlagAudience { user, internal }

enum FeatureFlag {
  findPeople(
    'Find People',
    'Discover active creators and restored Vine archives.',
    audience: FeatureFlagAudience.internal,
  ),
  feedPeopleSuggestions(
    'Feed People Suggestions',
    'Show an optional people discovery card while watching the home feed.',
    audience: FeatureFlagAudience.internal,
  ),
  publishingIdeas(
    'Publishing Ideas',
    'Inline title, description, and hashtag ideas.',
    audience: FeatureFlagAudience.internal,
  ),
  debugTools('Debug Tools', 'Developer debugging utilities and diagnostics'),
  blueskyPublishing(
    'Bluesky Publishing',
    'Enable Bluesky crosspost toggle in settings',
  ),
  integratedApps(
    'Integrated Apps',
    'Enable the integrated Nostr apps directory and sandbox',
  ),
  accountSwitching(
    'Account Switching',
    'Enable switching between remembered accounts in Settings',
  ),
  advancedRelaySettings(
    'Advanced Relay Settings',
    'Show Nostr relay configuration and diagnostics in Settings. '
        'Changing relays can break publishing and discovery — only turn '
        'this on if you know what you are doing.',
  ),
  feedTuning(
    'Feed Tuning Swipes',
    'Swipe left/right on the fullscreen feed to send "less/more like this" '
        'signals that personalize recommendations. Off by default until the '
        'relay and recommendation backend are ready.',
    audience: FeatureFlagAudience.internal,
  ),
  communityContentWarnings(
    'Community Content Warnings',
    'Suggest content-warning labels on videos and blur videos whose labels '
        'crossed the community threshold. Off by default pending T&S '
        'rollout sign-off.',
    audience: FeatureFlagAudience.internal,
  ),
  newPostNotifications(
    'New Post Notifications',
    'Turn on a bell for creators you follow to get notified when they post. '
        'Off by default until the push service fans out kind 34236 to '
        'subscribers — with it off, the bell would publish a subscription '
        'that nothing ever delivers.',
  ),
  postLiveActivity(
    'Post Live Activity',
    'Follow a just-published post on the Lock Screen and in the Dynamic '
        'Island (iOS).',
    audience: FeatureFlagAudience.internal,
  ),
  clientSeenFiltering(
    'Client Seen-Video Filtering',
    'Demote recently-seen videos in home feeds and drop them from '
        'classics/discovery. Kill-switch for the Aug 2026 campaign load.',
  ),
  postPublishConfirmationExperiment(
    'Post-Publish Confirmation Test',
    'Enable the 50/50 View and Share confirmation test after publishing. '
        'Turn off to use the normal control behavior.',
    audience: FeatureFlagAudience.internal,
  ),
  postPublishConfirmationTreatment(
    'Post-Publish Confirmation Treatment',
    'Show the View and Share confirmation to its assigned group. Turn off '
        'while checking that both identical groups measure the same.',
    audience: FeatureFlagAudience.internal,
  ),
  groupMessages(
    'Group Messages',
    'Start a message with several people from the New message sheet, and '
        'file a group someone else starts as a group. Stays off until group '
        'messaging is ready (#8269).',
    audience: FeatureFlagAudience.internal,
  ),
  b2PlaybackCanary(
    'B2 Playback Canary',
    'Use B2 for public Divine originals after normal rendition selection. '
        'Internal per-device test; off restores canonical playback.',
    audience: FeatureFlagAudience.internal,
  ),
  bunnyPlayback(
    'Bunny Playback',
    'Use Bunny for public videos selected by the server, including HLS. '
        'Turn off to restore canonical playback.',
    audience: FeatureFlagAudience.internal,
  ),
  bunnyPlaybackCanary(
    'Bunny Playback Canary',
    'Try Bunny for verified public videos on this test device.',
    audience: FeatureFlagAudience.internal,
  ),
  concordChat(
    'Concord Rooms',
    'Show public community Rooms in Messages when this build includes an '
        'invitation. Unconfigured reviewer builds can opt into public test '
        'rooms. Messages are signed with your key and can be read publicly.',
    audience: FeatureFlagAudience.internal,
  ),
  songCatalog(
    'Songs (Apple Music previews)',
    "Add a Songs list to the editor's sound picker: the most played songs "
        'and a search by title or artist, played from Apple Music previews. '
        'Internal prototype, only in builds made with a developer token. A '
        'video posted with a song is public.',
    audience: FeatureFlagAudience.internal,
  ),
  confirmationSignIn(
    'Confirmation Sign-in',
    'Show who can link by signing in when the verifier requires Divine '
        'Confirmation, the placeholder Confirmation screen, and the refusal '
        'sheet. Off until the purchase exists (#8278).',
    audience: FeatureFlagAudience.internal,
  ),
  yearInReview(
    'Year in Review',
    'Preview and share the 2026 recap after yearly analytics are available.',
    audience: FeatureFlagAudience.internal,
  ),
  seriesPlayer(
    'Series Player',
    'Play a series with a strip of its episodes under the video: each '
        "episode's number and how much of it you watched, and a tap to jump "
        "to it. Also adds Explore's Series tab, which lists every creator's "
        'series (#11402).',
    audience: FeatureFlagAudience.internal,
  ),
  seriesCover(
    'Series Cover',
    'Choose which episode covers one of your series, in the sheet that edits '
        'its name and description (#11408).',
    audience: FeatureFlagAudience.internal,
  ),
  seriesEpisodeTags(
    'Series Episode Tags',
    'Choose the tags that new episodes of a series start with (#12196).',
    audience: FeatureFlagAudience.internal,
  ),
  seriesContinuousPlayback(
    'Series as One Video',
    'Play a series as one video, its episodes running into each other with '
        'no gap. Off, they play page by page. Needs the series flags on too '
        '(#8105).',
    audience: FeatureFlagAudience.internal,
  ),
  dmPushNotify(
    'DM Alerts For Contacts',
    'After a Divine relay stores a message to someone who gave you a push '
        'ticket, ask that relay to alert them. Off until the relay endpoint '
        'is live.',
    audience: FeatureFlagAudience.internal,
  ),
  dmPushTicketIssuance(
    'DM Alert Tickets',
    'Give the people you message or follow a private ticket that lets them '
        'alert you, and register those tickets with the alert service. Off '
        'switches both off: no ticket is issued, attached or registered.',
    audience: FeatureFlagAudience.internal,
  ),
  dmPushTicketHandoff(
    'DM Alert Ticket Handoffs',
    'Hand your private DM alert ticket to people you message or follow in '
        'a hidden message, so they can alert you when they write first. Off '
        'until other messaging apps are checked to ignore it.',
    audience: FeatureFlagAudience.internal,
  ),
  dmTypingSend(
    'DM Typing Signals Sent',
    'Tell the person you are writing to that you are typing, when you share '
        'typing and their last message does. A signal goes only to the '
        'Divine relay, and only if they list that relay as their DM inbox. '
        'Off until the relay serves typing signals to their recipient alone '
        '(#11819, divinevideo/divine-funnelcake#1810).',
    audience: FeatureFlagAudience.internal,
  ),
  videoSeries(
    'Video Series',
    'Post a video as the next episode of one of your series, or start a new '
        'series while posting. Needs Series Player on too (#11402).',
    audience: FeatureFlagAudience.internal,
  ),
  sixtySecondSeries(
    '60s Series',
    'Record up to a minute in the recorder and post it as a series of '
        'episodes. Needs Video Series on too (#8105).',
    audience: FeatureFlagAudience.internal,
  ),
  manageSeriesEpisodes(
    'Manage Series Episodes',
    "Manage opens a list of your series' episodes to drag into order, take "
        'out or add to, instead of the grid where you pick videos to remove '
        '(#11408).',
    audience: FeatureFlagAudience.internal,
  ),
  seriesTabSelector(
    'Series Tab Selector',
    "Put a New / Popular switch and a create button on top of Explore's "
        'Series tab, as on the Lists tab (#11402).',
    audience: FeatureFlagAudience.internal,
  ),
  thirtyDaysOfDivine(
    '30 Days of Divine',
    'Read 30 Days of Divine progress and report app-confirmed quests. Off '
        'until the quest service is deployed (#11627).',
    audience: FeatureFlagAudience.internal,
  ),
  desktopLayout(
    'Desktop Layout',
    'On a computer or in a wide browser window, show Divine with a side '
        'rail, the loop on a stage and a panel beside it for its details and '
        'comments. Off until every screen has its desktop layout.',
    audience: FeatureFlagAudience.internal,
  ),
  privateVideos(
    'Private Videos',
    'Choose Only me for a video you already posted, and find it under Private '
        'on your profile. Off until the relay, the API and the media server '
        'can hide a posted video.',
    audience: FeatureFlagAudience.internal,
  );

  const FeatureFlag(
    this.displayName,
    this.description, {
    this.audience = FeatureFlagAudience.user,
  });

  final String displayName;
  final String description;
  final FeatureFlagAudience audience;

  bool get isInternal => audience == FeatureFlagAudience.internal;
}
