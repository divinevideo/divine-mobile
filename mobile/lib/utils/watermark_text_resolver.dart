// ABOUTME: Resolves the watermark text shown on saved and shared videos, from
// ABOUTME: the creator's cached profile: displayed NIP-05, else a simple @name.

import 'dart:async';

import 'package:models/models.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:unified_logger/unified_logger.dart';

/// Returns the watermark text to render for a video's creator.
///
/// Prefers the creator's displayed NIP-05 so verified identities render
/// correctly, such as `@jackandjackofficial.divine.video`. If no NIP-05 is
/// available, falls back to a human-readable `@name`.
String resolveWatermarkText({
  UserProfile? profile,
  String? fallbackAuthorName,
}) {
  final displayNip05 = profile?.displayNip05?.trim();
  if (displayNip05 != null && displayNip05.isNotEmpty) {
    return displayNip05;
  }

  final fallbackName =
      profile?.displayName?.trim() ??
      profile?.name?.trim() ??
      fallbackAuthorName?.trim();

  if (fallbackName != null && fallbackName.isNotEmpty) {
    return fallbackName.startsWith('@') ? fallbackName : '@$fallbackName';
  }

  return '@Divine';
}

/// Returns the watermark text for the creator with [pubkey], from their cached
/// profile.
///
/// A failed lookup falls back to [fallbackAuthorName] rather than abandoning
/// the save or share. The failure is logged, and a programming error is also
/// sent to [reporter], which defaults to [detachedFailureReporter].
Future<String> resolveCreatorWatermarkText({
  required ProfileReader? profileReader,
  required String pubkey,
  String? fallbackAuthorName,
  CrashReporter? reporter,
}) async {
  UserProfile? profile;
  try {
    profile = await profileReader?.getCachedProfile(pubkey: pubkey);
  } catch (error, stackTrace) {
    Log.warning(
      'Could not read the cached profile for the watermark',
      name: 'WatermarkTextResolver',
      category: LogCategory.video,
      error: error,
      stackTrace: stackTrace,
    );
    final reportable = asReportableError(
      error,
      context: 'resolveCreatorWatermarkText',
    );
    if (reportable != null) {
      unawaited(
        (reporter ?? detachedFailureReporter).recordError(
          reportable,
          stackTrace,
          reason: 'resolveCreatorWatermarkText',
        ),
      );
    }
  }
  return resolveWatermarkText(
    profile: profile,
    fallbackAuthorName: fallbackAuthorName,
  );
}
