import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/ios_background_task_service.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:openvine/services/nip98_http_client.dart';
import 'package:openvine/services/notification_activity_sender.dart';
import 'package:openvine/services/notification_activity_session_coordinator.dart';

final notificationActivityBackgroundTaskProvider =
    Provider<BackgroundTaskGuard>((ref) => const IosBackgroundTaskService());

final notificationActivitySendProvider = Provider<NotificationActivitySend>((
  ref,
) {
  final auth = ref.watch(nip98AuthServiceProvider);
  final baseUrl = ref.watch(currentEnvironmentProvider).apiBaseUrl;
  final transport = Nip98HttpClient(
    inner: ref.watch(instrumentedHttpClientFactoryProvider)(),
    authService: auth,
    trustedOrigin: Uri.parse(baseUrl),
    allowUserInteraction: false,
  );
  final client = FunnelcakeApiClient(
    baseUrl: baseUrl,
    httpClient: transport,
    appVersion: ref.watch(appVersionProvider),
  );
  ref.onDispose(transport.close);
  ref.onDispose(client.dispose);
  return NotificationActivitySender(client: client, authService: auth).send;
});

/// Activates authenticated lifecycle reporting throughout the account's UI.
///
/// Background isolates never activate this host. Inactive retains the previous
/// visibility, so system dialogs cannot turn one visit into several visits.
final notificationActivitySyncProvider = Provider<void>((ref) {
  // An environment change starts an independent server session.
  ref.watch(currentEnvironmentProvider);
  final auth = ref.watch(authServiceProvider);
  final coordinator = NotificationActivitySessionCoordinator(
    send: (owner, update, isCurrent) =>
        ref.read(notificationActivitySendProvider)(
          owner,
          update,
          () => ref.mounted && isCurrent(),
        ),
    // Only the person can grant a missing Amber permission, in Amber. The app
    // can't tell that from a slow Amber, which the retries cover.
    stopsUntilReturn: (error) =>
        error is Nip98AuthException &&
        auth.currentIdentity is AmberNostrIdentity,
    backgroundTaskGuard: ref.watch(notificationActivityBackgroundTaskProvider),
  );

  void synchronizeAccount() {
    final owner = auth.currentPublicKeyHex;
    final readiness = ref.read(nostrSessionProvider);
    final identity = auth.currentIdentity;
    // Without a key on the device, an expired Divine session can't sign.
    final needsSignIn =
        ref.read(hasExpiredOAuthSessionProvider) &&
        (identity?.signsRemotelyNonInteractive ?? false);
    coordinator.setAccount(
      owner: owner,
      ready:
          auth.isAuthenticated &&
          readiness.pubkey == owner &&
          readiness.isReadyForActiveClient &&
          !needsSignIn &&
          // Without silent signing every report would fail; an unknown (null)
          // identity may still try. AuthService repeats its state when a late
          // signer arrives, which checks this again.
          identity?.canSignWithoutUserInteraction != false,
    );
  }

  void visibility(AppLifecycleState? state) {
    switch (state) {
      case AppLifecycleState.resumed:
        coordinator.setHeartbeatPaused(paused: false);
        coordinator.setForeground(true);
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        coordinator.setForeground(false);
      case AppLifecycleState.inactive:
        coordinator.setHeartbeatPaused(paused: true);
      case null:
        break;
    }
  }

  synchronizeAccount();
  visibility(WidgetsBinding.instance.lifecycleState);
  ref.listen(nostrSessionProvider, (_, _) => synchronizeAccount());
  ref.listen(hasExpiredOAuthSessionProvider, (_, _) => synchronizeAccount());
  final authChanges = auth.authStateStream.listen((_) => synchronizeAccount());
  final lifecycle = AppLifecycleListener(onStateChange: visibility);
  ref.onDispose(() {
    lifecycle.dispose();
    coordinator.dispose();
    runProviderDetached(
      authChanges.cancel(),
      'cancel notification activity auth subscription',
      logName: 'NotificationActivity',
    );
  });
});
