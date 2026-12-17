// ABOUTME: Maps each crossposting platform to its logo.

import 'package:divine_ui/divine_ui.dart';
import 'package:openvine/repositories/crossposting_repository.dart';

extension CrosspostingPlatformIcon on CrosspostingPlatform {
  /// The platform's own logo.
  DivineIconName get icon => switch (this) {
    CrosspostingPlatform.instagram => DivineIconName.instagramLogoFill,
    CrosspostingPlatform.tiktok => DivineIconName.tiktokLogo,
    CrosspostingPlatform.x => DivineIconName.xLogo,
    CrosspostingPlatform.youtube => DivineIconName.youtubeLogo,
  };
}
