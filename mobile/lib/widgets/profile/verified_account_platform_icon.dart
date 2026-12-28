// ABOUTME: Maps NIP-39 verified identity platform keys to Divine design icons.

import 'package:divine_ui/divine_ui.dart';

/// Platform logo icon for a NIP-39 verified account [platform], or null when
/// no platform-specific icon exists in the design system.
DivineIconName? verifiedAccountPlatformLogo(String platform) {
  return switch (platform.trim().toLowerCase()) {
    'github' => DivineIconName.githubLogo,
    'twitter' => DivineIconName.xLogo,
    'bluesky' => DivineIconName.blueskyLogo,
    'mastodon' => DivineIconName.mastodonLogo,
    'telegram' => DivineIconName.telegramLogo,
    'discord' => DivineIconName.discordLogo,
    'youtube' => DivineIconName.youtubeLogo,
    'tiktok' => DivineIconName.tiktokLogo,
    'instagram' => DivineIconName.instagramLogoFill,
    _ => null,
  };
}

/// Icon for a NIP-39 verified account [platform], falling back to a globe for
/// platforms added after this build.
DivineIconName verifiedAccountPlatformIcon(String platform) =>
    verifiedAccountPlatformLogo(platform) ?? DivineIconName.globe;
