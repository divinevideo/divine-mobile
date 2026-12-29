// ABOUTME: Build configuration service providing compile-time feature flag defaults
// ABOUTME: Maps environment variables to feature flag defaults for build-time configuration

import 'package:openvine/config/song_catalog_config.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';

class BuildConfiguration {
  const BuildConfiguration({
    this.songCatalogConfigured = SongCatalogConfig.isConfigured,
    this.newDivinersBackendVerified = const bool.fromEnvironment(
      'NEW_DIVINERS_BACKEND_VERIFIED',
    ),
  });

  /// Whether this build carries the developer token the song catalog needs.
  final bool songCatalogConfigured;

  /// This build targets Funnelcake endpoints verified to apply `creators=new`.
  final bool newDivinersBackendVerified;

  /// Get the default value for a feature flag from environment variables
  bool getDefault(FeatureFlag flag) {
    switch (flag) {
      case FeatureFlag.findPeople:
        return const bool.fromEnvironment('FF_FIND_PEOPLE');
      case FeatureFlag.feedPeopleSuggestions:
        return const bool.fromEnvironment('FF_FEED_PEOPLE_SUGGESTIONS');
      case FeatureFlag.publishingIdeas:
        return const bool.fromEnvironment('FF_PUBLISHING_IDEAS');
      case FeatureFlag.debugTools:
        return const bool.fromEnvironment('FF_DEBUG_TOOLS');
      case FeatureFlag.blueskyPublishing:
        return const bool.fromEnvironment(
          'FF_BLUESKY_PUBLISHING',
          defaultValue: true,
        );
      case FeatureFlag.integratedApps:
        return const bool.fromEnvironment('FF_INTEGRATED_APPS');
      case FeatureFlag.accountSwitching:
        return const bool.fromEnvironment('FF_ACCOUNT_SWITCHING');
      case FeatureFlag.advancedRelaySettings:
        return const bool.fromEnvironment('FF_ADVANCED_RELAY_SETTINGS');
      case FeatureFlag.feedTuning:
        // TODO(#6649): Re-promote after divine-funnelcake#691 ships.
        return const bool.fromEnvironment('FF_FEED_TUNING');
      case FeatureFlag.communityContentWarnings:
        // Default OFF pending T&S sign-off on surfacing warnings from
        // unverified community votes (#4771).
        return const bool.fromEnvironment('FF_COMMUNITY_CONTENT_WARNINGS');
      case FeatureFlag.newPostNotifications:
        // Default OFF until divine-push-service fans kind 34236 out to
        // d=notify subscribers. On without it, the bell publishes a
        // subscription no service reads.
        return const bool.fromEnvironment('FF_NEW_POST_NOTIFICATIONS');
      case FeatureFlag.postLiveActivity:
        // The server is the kill switch and the Notification settings toggle
        // is the person's control, so this defaults on.
        return const bool.fromEnvironment(
          'FF_POST_LIVE_ACTIVITY',
          defaultValue: true,
        );
      case FeatureFlag.clientSeenFiltering:
        return const bool.fromEnvironment(
          'FF_CLIENT_SEEN_FILTERING',
          defaultValue: true,
        );
      case FeatureFlag.postPublishConfirmationExperiment:
        return const bool.fromEnvironment(
          'FF_POST_PUBLISH_CONFIRMATION_EXPERIMENT',
          defaultValue: true,
        );
      case FeatureFlag.postPublishConfirmationTreatment:
        return const bool.fromEnvironment(
          'FF_POST_PUBLISH_CONFIRMATION_TREATMENT',
          defaultValue: true,
        );
      case FeatureFlag.groupMessages:
        // Default OFF until group messaging is ready to turn on (#8269). The
        // flag gates the picker that starts a group and filing a room someone
        // else starts as a room.
        return const bool.fromEnvironment('FF_GROUP_MESSAGES');
      case FeatureFlag.bunnyPlayback:
        // Default OFF. With it on, eligible videos wait on a lookup and skip
        // disk prefetch even at a 0% server rollout, and during the lookup
        // pause, network playback goes ahead without the lookup's policy
        // check. See the feature flag README before turning it on for a build.
        return const bool.fromEnvironment('FF_BUNNY_PLAYBACK');
      case FeatureFlag.b2PlaybackCanary:
      case FeatureFlag.bunnyPlaybackCanary:
        // A device-local developer opt-in, never enabled for an entire build.
        return false;
      case FeatureFlag.concordChat:
        // A configured public community is the release opt-in. Invalid invite
        // material stays visible as a membership error, never a POC fallback.
        // Unconfigured developer/reviewer builds retain their explicit opt-in.
        return const String.fromEnvironment('CONCORD_INVITE_URL').isNotEmpty ||
            const bool.fromEnvironment('FF_CONCORD_CHAT');
      case FeatureFlag.songCatalog:
        // An internal prototype: off unless a build asks for it, and a
        // preference cannot turn it on in a build without a developer token.
        return songCatalogConfigured &&
            const bool.fromEnvironment('FF_SONG_CATALOG');
      case FeatureFlag.confirmationSignIn:
        return const bool.fromEnvironment('FF_CONFIRMATION_SIGN_IN');
      case FeatureFlag.yearInReview:
        return const bool.fromEnvironment('FF_YEAR_IN_REVIEW');
      case FeatureFlag.seriesPlayer:
        // On: the episode strip and Explore's Series tab let people watch and
        // find series (#11402). Turning it off also stops posting into a
        // series, whatever videoSeries says (canPostIntoSeriesProvider).
        return const bool.fromEnvironment(
          'FF_SERIES_PLAYER',
          defaultValue: true,
        );
      case FeatureFlag.seriesCover:
        return const bool.fromEnvironment('FF_SERIES_COVER');
      case FeatureFlag.seriesEpisodeTags:
        return const bool.fromEnvironment('FF_SERIES_EPISODE_TAGS');
      case FeatureFlag.seriesContinuousPlayback:
        // On: a series plays straight through with no gap (#8105). Off, its
        // episodes play page by page, each advancing to the next.
        return const bool.fromEnvironment(
          'FF_SERIES_CONTINUOUS_PLAYBACK',
          defaultValue: true,
        );
      case FeatureFlag.dmPushNotify:
        // Default OFF until the relay's DM notify endpoint is live.
        return const bool.fromEnvironment('FF_DM_PUSH_NOTIFY');
      case FeatureFlag.dmPushTicketIssuance:
        // Default OFF: the kill switch for issuing and registering DM push
        // tickets, which cost signer work on every start. Revocations and a
        // protected minor's clear still read and publish while it is off.
        return const bool.fromEnvironment('FF_DM_PUSH_TICKET_ISSUANCE');
      case FeatureFlag.dmPushTicketHandoff:
        // Default OFF until at least two other NIP-17 clients are checked to
        // ignore the hidden kind-30078 handoff rumor.
        return const bool.fromEnvironment('FF_DM_PUSH_TICKET_HANDOFF');
      case FeatureFlag.dmTypingSend:
        // Default OFF until the Divine relay gives a typing wrap only to the
        // person it is for (#11819, divinevideo/divine-funnelcake#1810).
        return const bool.fromEnvironment('FF_DM_TYPING_SEND');
      case FeatureFlag.manageSeriesEpisodes:
        // Both Library and the creator's series page open the same editor.
        return const bool.fromEnvironment(
          'FF_MANAGE_SERIES_EPISODES',
          defaultValue: true,
        );
      case FeatureFlag.seriesTabSelector:
        // Popular reads Funnelcake's weekly series popularity
        // (divine-funnelcake#1865).
        return const bool.fromEnvironment(
          'FF_SERIES_TAB_SELECTOR',
          defaultValue: true,
        );
      case FeatureFlag.videoSeries:
        // On: creators can post a video into a series (#11402), while
        // seriesPlayer is on too (canPostIntoSeriesProvider).
        return const bool.fromEnvironment(
          'FF_VIDEO_SERIES',
          defaultValue: true,
        );
      case FeatureFlag.thirtyDaysOfDivine:
        // Default OFF until the quest service is deployed (#11627).
        return const bool.fromEnvironment('FF_THIRTY_DAYS_OF_DIVINE');
      case FeatureFlag.sixtySecondSeries:
        // Default OFF until a 60s series has been posted end to end and its
        // run of posts checked in followers' feeds (#8105).
        return const bool.fromEnvironment('FF_SIXTY_SECOND_SERIES');
      case FeatureFlag.desktopLayout:
        // Default OFF until every screen has its desktop layout.
        return const bool.fromEnvironment('FF_DESKTOP_LAYOUT');
      case FeatureFlag.privateVideos:
        // Default OFF until Funnelcake and Blossom can hide a posted video.
        return const bool.fromEnvironment('FF_PRIVATE_VIDEOS');
    }
  }

  /// Check if a flag has a default value defined
  bool hasDefault(FeatureFlag flag) {
    // All flags have defaults in our implementation
    return true;
  }

  /// Get the environment variable key for a flag
  String getEnvironmentKey(FeatureFlag flag) {
    switch (flag) {
      case FeatureFlag.findPeople:
        return 'FF_FIND_PEOPLE';
      case FeatureFlag.feedPeopleSuggestions:
        return 'FF_FEED_PEOPLE_SUGGESTIONS';
      case FeatureFlag.publishingIdeas:
        return 'FF_PUBLISHING_IDEAS';
      case FeatureFlag.debugTools:
        return 'FF_DEBUG_TOOLS';
      case FeatureFlag.blueskyPublishing:
        return 'FF_BLUESKY_PUBLISHING';
      case FeatureFlag.integratedApps:
        return 'FF_INTEGRATED_APPS';
      case FeatureFlag.accountSwitching:
        return 'FF_ACCOUNT_SWITCHING';
      case FeatureFlag.advancedRelaySettings:
        return 'FF_ADVANCED_RELAY_SETTINGS';
      case FeatureFlag.feedTuning:
        return 'FF_FEED_TUNING';
      case FeatureFlag.communityContentWarnings:
        return 'FF_COMMUNITY_CONTENT_WARNINGS';
      case FeatureFlag.newPostNotifications:
        return 'FF_NEW_POST_NOTIFICATIONS';
      case FeatureFlag.postLiveActivity:
        return 'FF_POST_LIVE_ACTIVITY';
      case FeatureFlag.clientSeenFiltering:
        return 'FF_CLIENT_SEEN_FILTERING';
      case FeatureFlag.postPublishConfirmationExperiment:
        return 'FF_POST_PUBLISH_CONFIRMATION_EXPERIMENT';
      case FeatureFlag.postPublishConfirmationTreatment:
        return 'FF_POST_PUBLISH_CONFIRMATION_TREATMENT';
      case FeatureFlag.groupMessages:
        return 'FF_GROUP_MESSAGES';
      case FeatureFlag.bunnyPlayback:
        return 'FF_BUNNY_PLAYBACK';
      case FeatureFlag.b2PlaybackCanary:
        return 'FF_B2_PLAYBACK_CANARY';
      case FeatureFlag.bunnyPlaybackCanary:
        return 'FF_BUNNY_PLAYBACK_CANARY';
      case FeatureFlag.concordChat:
        return 'FF_CONCORD_CHAT';
      case FeatureFlag.songCatalog:
        return 'FF_SONG_CATALOG';
      case FeatureFlag.confirmationSignIn:
        return 'FF_CONFIRMATION_SIGN_IN';
      case FeatureFlag.yearInReview:
        return 'FF_YEAR_IN_REVIEW';
      case FeatureFlag.seriesPlayer:
        return 'FF_SERIES_PLAYER';
      case FeatureFlag.seriesCover:
        return 'FF_SERIES_COVER';
      case FeatureFlag.seriesEpisodeTags:
        return 'FF_SERIES_EPISODE_TAGS';
      case FeatureFlag.seriesContinuousPlayback:
        return 'FF_SERIES_CONTINUOUS_PLAYBACK';
      case FeatureFlag.dmPushNotify:
        return 'FF_DM_PUSH_NOTIFY';
      case FeatureFlag.dmPushTicketIssuance:
        return 'FF_DM_PUSH_TICKET_ISSUANCE';
      case FeatureFlag.dmPushTicketHandoff:
        return 'FF_DM_PUSH_TICKET_HANDOFF';
      case FeatureFlag.dmTypingSend:
        return 'FF_DM_TYPING_SEND';
      case FeatureFlag.videoSeries:
        return 'FF_VIDEO_SERIES';
      case FeatureFlag.sixtySecondSeries:
        return 'FF_SIXTY_SECOND_SERIES';
      case FeatureFlag.manageSeriesEpisodes:
        return 'FF_MANAGE_SERIES_EPISODES';
      case FeatureFlag.seriesTabSelector:
        return 'FF_SERIES_TAB_SELECTOR';
      case FeatureFlag.thirtyDaysOfDivine:
        return 'FF_THIRTY_DAYS_OF_DIVINE';
      case FeatureFlag.desktopLayout:
        return 'FF_DESKTOP_LAYOUT';
      case FeatureFlag.privateVideos:
        return 'FF_PRIVATE_VIDEOS';
    }
  }
}
