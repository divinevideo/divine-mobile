// ABOUTME: Provides the FlashCheckService that measures final renders for
// ABOUTME: flashing beyond WCAG 2.3.1 before they are posted.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/services/video_publish/flash_check_service.dart';

/// The app's [FlashCheckService], reading frames through the platform's
/// color frame stream.
final flashCheckServiceProvider = Provider<FlashCheckService>(
  (ref) => FlashCheckService(),
);
