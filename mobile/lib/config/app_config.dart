// ABOUTME: Backend URLs, app name and people-list discovery policy
// ABOUTME: Centralizes build-time configuration shared across the app

import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;

class AppConfig {
  /// Public discovery policy supplied by release configuration as a JSON array.
  /// A missing or malformed input is reported by the repository provider.
  static final Set<String>? publicPeopleListExcludedDTags =
      parsePublicPeopleListExcludedDTags(
        const String.fromEnvironment(
          'DIVINE_PUBLIC_PEOPLE_LIST_EXCLUDED_D_TAGS',
        ),
      );

  /// Reads an immutable deployment policy without logging identifying values.
  /// Returns null when the build did not supply a valid policy. An explicit
  /// empty array deliberately enables no additional exclusions.
  static Set<String>? parsePublicPeopleListExcludedDTags(String input) {
    if (input.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(input);
      if (decoded is! List ||
          decoded.any((value) => value is! String || value.trim().isEmpty)) {
        return null;
      }
      return Set.unmodifiable(decoded.cast<String>());
    } on FormatException {
      return null;
    }
  }

  // Backend configuration

  /// Canonical Divine REST API base (funnelcake, `api.divine.video`).
  ///
  /// Single source of truth for the Divine backend host. Retained as the base
  /// for future `/api/*` calls; the `check_backend_host_defaults.sh` CI guard
  /// pins this (and the other `*BaseUrl` defaults below) to `*.divine.video`.
  static const String backendBaseUrl = String.fromEnvironment(
    'BACKEND_URL',
    defaultValue: 'https://api.divine.video',
  );

  static const String appsDirectoryBaseUrl = String.fromEnvironment(
    'APPS_DIRECTORY_URL',
    defaultValue: 'https://apps.divine.video',
  );

  static const String crossposterBaseUrl = String.fromEnvironment(
    'CROSSPOSTER_URL',
    defaultValue: 'https://crossposter.divine.video',
  );

  /// The Meta app id that names Divine to Instagram when a video is handed
  /// to its story composer, set per build with `META_APP_ID`.
  ///
  /// Instagram refuses a story share that carries no app id, so sharing to
  /// Instagram Stories is offered only in builds that set one.
  static const String metaAppId = String.fromEnvironment('META_APP_ID');

  /// The folder the animated stickers are downloaded from. It has to be an
  /// `https` address without a slash at the end: the media cache turns any
  /// other scheme away.
  ///
  /// The files in it never change and are cached for a year, so a new version
  /// of them goes into a new folder. Empty on web, where the full-size file of
  /// a placed sticker cannot be kept on the device; the sticker picker offers
  /// its Animated mode only where this is set.
  static const String animatedStickersUrl = kIsWeb
      ? ''
      : String.fromEnvironment(
          'ANIMATED_STICKERS_URL',
          defaultValue: 'https://static.divine.video/stickers/v1',
        );

  /// The folder the effect catalog and its files, color tables and shaders, are
  /// downloaded from, without a slash at the end. Empty on web, which has no
  /// video editor to draw them.
  static const String effectCatalogUrl = kIsWeb
      ? ''
      : String.fromEnvironment(
          'EFFECT_CATALOG_URL',
          defaultValue: 'https://static.divine.video/effects/v1',
        );

  /// The public keys, in hex, the effect catalog may be signed with.
  /// Without one the app offers its own looks and mixes and downloads nothing.
  ///
  /// A test build trusts the key it is built with. The production keys go
  /// here once they exist (#12572), so a store build never trusts another one.
  static const Set<String> effectCatalogKeys = {
    if (_testEffectCatalogKey != '') _testEffectCatalogKey,
  };

  static const String _testEffectCatalogKey = String.fromEnvironment(
    'EFFECT_CATALOG_KEY',
  );

  // App configuration
  static const String appName = 'Divine';
}
