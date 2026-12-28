// ABOUTME: Aggregates crossposter platform, connection, and preference data
// ABOUTME: Exposes immutable settings values and crossposting mutations

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:openvine/models/tiktok_review.dart';
import 'package:openvine/services/crossposting_api_client.dart';

export 'package:openvine/services/crossposting_api_client.dart'
    show CrosspostingConnection, CrosspostingMode, CrosspostingPlatform;

/// User-visible crossposting state for one advertised platform.
class CrosspostingPlatformSettings extends Equatable {
  const CrosspostingPlatformSettings({
    required this.platform,
    required this.supportsAutomatic,
    required this.mode,
    this.connection,
    this.activeConnection,
    this.enabled = true,
  });

  final CrosspostingPlatform platform;
  final bool supportsAutomatic;
  final bool enabled;
  final CrosspostingConnection? connection;
  // A mode change always targets the active account. It can differ from
  // the one saved when automatic posting was originally enabled.
  final CrosspostingConnection? activeConnection;
  final CrosspostingMode mode;

  bool get isConnected =>
      connection?.status == CrosspostingConnectionStatus.connected;

  bool get needsReauth =>
      connection?.status == CrosspostingConnectionStatus.needsReauth;

  CrosspostingPlatformSettings copyWith({CrosspostingMode? mode}) {
    return CrosspostingPlatformSettings(
      platform: platform,
      enabled: enabled,
      supportsAutomatic: supportsAutomatic,
      connection: mode == null ? connection : activeConnection ?? connection,
      activeConnection: mode == null ? activeConnection : null,
      mode: mode ?? this.mode,
    );
  }

  @override
  List<Object?> get props => [
    platform,
    supportsAutomatic,
    enabled,
    connection,
    activeConnection,
    mode,
  ];
}

/// Coordinates crossposter reads and writes for the settings feature.
class CrosspostingRepository {
  const CrosspostingRepository(this._apiClient);

  final CrosspostingApiClient _apiClient;

  Future<List<CrosspostingConnection>> getConnections() async {
    final connections = _publishingAccounts(await _apiClient.getConnections());
    if (connections.isEmpty) return connections;
    // Existing connections can outlive a provider being switched off.
    final enabled = {
      for (final info in await _apiClient.getPlatforms())
        if (info.enabled) info.platform,
    };
    return connections.where((c) => enabled.contains(c.platform)).toList();
  }

  // The manual endpoint accepts platform names and targets one active account
  // per platform, ordered by updated_at DESC, created_at DESC. The settings
  // preference can still point at an older channel after reconnecting.
  static List<CrosspostingConnection> _publishingAccounts(
    List<CrosspostingConnection> connections,
  ) {
    final active = <CrosspostingPlatform, CrosspostingConnection>{};
    for (final account in connections) {
      if (!account.isConnected) continue;
      final current = active[account.platform];
      if (current == null ||
          account.updatedAt > current.updatedAt ||
          (account.updatedAt == current.updatedAt &&
              account.createdAt > current.createdAt)) {
        active[account.platform] = account;
      }
    }
    return [
      for (final account in connections)
        if (!account.isConnected ||
            identical(account, active[account.platform]))
          account,
    ];
  }

  Future<List<CrosspostJob>> getCrossposts({required String eventId}) =>
      _apiClient.getCrossposts(eventId: eventId);

  Future<TikTokReview> reviewTikTok(String eventId, String connectionId) =>
      _apiClient.reviewTikTok(eventId, connectionId);

  /// Submits a crosspost once its newly published source is indexed.
  ///
  /// Relay acceptance can precede the crossposter's source lookup. Only an
  /// explicit video-not-found response is retried: that response creates no
  /// jobs. If a silent remote signature is temporarily unavailable during
  /// those retries, try signing again within the same attempt limit. A failed
  /// signature never sends a request; transport failures are not replayed.
  /// Waits at most 30 seconds between 16 attempts. Each attempt uses a fresh
  /// account-bound signature. Stops retries when [cancelled] completes and
  /// returns null after cancelling any pending retry timer.
  ///
  /// Throws [CrosspostingApiException] if submission fails or the source is
  /// still unavailable after the last attempt.
  Future<List<CrosspostJob>?> createCrossposts({
    required String eventId,
    required List<String> platforms,
    required Future<void> cancelled,
    TikTokConfirmation? confirmation,
    YouTubeConfirmation? youtube,
  }) async {
    var isCancelled = false;
    unawaited(cancelled.then<void>((_) => isCancelled = true));
    // Capture the consented destinations before the first await.
    final destinations = List<String>.unmodifiable(platforms);
    for (var attempt = 0; ; attempt++) {
      if (isCancelled) return null;
      try {
        return await _apiClient.createCrossposts(
          eventId: eventId,
          platforms: destinations,
          confirmation: confirmation,
          youtube: youtube,
          allowUserInteraction: attempt == 0,
        );
      } on CrosspostingApiException catch (error) {
        if (isCancelled) return null;
        final missingSource =
            error.statusCode == 404 && error.code == 'not_found';
        final missingRemoteSignature =
            attempt > 0 &&
            error is CrosspostingPassiveSigningUnavailable &&
            error.retryable;
        if (attempt >= 15 || !(missingSource || missingRemoteSignature)) {
          rethrow;
        }
      }

      final retryReady = Completer<void>();
      // Poll the explicit source-not-found condition rather than delaying all
      // posts. [cancelled] also ends the wait between retries.
      final timer = Timer(const Duration(seconds: 2), retryReady.complete);
      try {
        await Future.any([retryReady.future, cancelled]);
      } finally {
        timer.cancel();
      }
    }
  }

  /// Loads all settings data in strict sequence.
  ///
  /// Keep remote-signer approval requests from overlapping.
  Future<List<CrosspostingPlatformSettings>> loadSettings() async {
    final platforms = await _apiClient.getPlatforms();
    final connections = await _apiClient.getConnections();
    final preferences = await _apiClient.getPreferences();

    return [
      for (final platformInfo in platforms)
        _settingsFor(platformInfo, connections, preferences),
    ];
  }

  CrosspostingPlatformSettings _settingsFor(
    CrosspostingPlatformInfo platformInfo,
    List<CrosspostingConnection> connections,
    List<CrosspostingPreference> preferences,
  ) {
    final preference = _preferenceFor(
      preferences,
      platformInfo.platform,
    );
    // Degrade a stale automatic preference instead of failing the whole load:
    // one inconsistent server value must never brick the settings screen.
    // The user can still pick any supported mode; clamping to manual keeps the
    // platform reachable while surfaces that hide the automatic chip stay
    // driven by [CrosspostingPlatformSettings.supportsAutomatic].
    final mode =
        !platformInfo.supportsAutomatic &&
            preference?.mode == CrosspostingMode.automatic
        ? CrosspostingMode.manual
        : (preference?.mode ?? CrosspostingMode.disabled);
    final active = _connectionFor(
      _publishingAccounts(connections),
      platformInfo.platform,
      preference?.connectionId,
    );
    // Automatic jobs use the exact saved connection, even if it has expired.
    final saved = mode == CrosspostingMode.automatic
        ? connections
              .where(
                (c) =>
                    c.platform == platformInfo.platform &&
                    c.id == preference?.connectionId &&
                    c.status != CrosspostingConnectionStatus.disconnected,
              )
              .firstOrNull
        : null;
    return CrosspostingPlatformSettings(
      platform: platformInfo.platform,
      enabled: platformInfo.enabled,
      supportsAutomatic: platformInfo.supportsAutomatic,
      connection: saved ?? active,
      activeConnection: saved != null && saved != active ? active : null,
      mode: mode == CrosspostingMode.automatic && saved == null
          ? CrosspostingMode.disabled
          : mode,
    );
  }

  CrosspostingConnection? _connectionFor(
    List<CrosspostingConnection> connections,
    CrosspostingPlatform platform,
    String? preferredConnectionId,
  ) {
    CrosspostingConnection? preferredNeedsReauth;
    if (preferredConnectionId != null) {
      for (final connection in connections) {
        if (connection.platform != platform ||
            connection.id != preferredConnectionId) {
          continue;
        }
        if (connection.status == CrosspostingConnectionStatus.connected) {
          return connection;
        }
        if (connection.status == CrosspostingConnectionStatus.needsReauth) {
          preferredNeedsReauth = connection;
        }
        break;
      }
    }

    CrosspostingConnection? needsReauth;
    for (final connection in connections) {
      if (connection.platform != platform) continue;
      switch (connection.status) {
        case CrosspostingConnectionStatus.connected:
          return connection;
        case CrosspostingConnectionStatus.needsReauth:
          needsReauth ??= connection;
        case CrosspostingConnectionStatus.disconnected:
          break;
      }
    }
    return preferredNeedsReauth ?? needsReauth;
  }

  CrosspostingPreference? _preferenceFor(
    List<CrosspostingPreference> preferences,
    CrosspostingPlatform platform,
  ) {
    for (final preference in preferences) {
      if (preference.platform == platform) return preference;
    }
    return null;
  }

  Future<CrosspostingStart> startConnection(
    CrosspostingPlatform platform, {
    required Uri returnUrl,
  }) {
    return _apiClient.startConnection(platform, returnUrl: returnUrl);
  }

  Future<void> disconnect(
    CrosspostingPlatform platform,
    String connectionId,
  ) {
    return _apiClient.disconnect(platform, connectionId);
  }

  Future<void> setMode(
    CrosspostingPlatform platform,
    CrosspostingMode mode,
  ) {
    return _apiClient.setMode(platform, mode);
  }
}
