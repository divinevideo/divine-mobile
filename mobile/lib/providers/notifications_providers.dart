// ABOUTME: Notification-stack Riverpod providers split from app_providers.dart
// ABOUTME: FCM messaging, push registration, in-app prefs sync, dirty-state retry

import 'dart:async';
import 'dart:convert';

import 'package:dm_repository/dm_repository.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/feature_flags/services/build_configuration.dart';
import 'package:openvine/features/feature_flags/services/feature_flag_service.dart';
import 'package:openvine/l10n/current_app_l10n.dart';
import 'package:openvine/models/notification_preferences.dart';
import 'package:openvine/notifications/routing/dm_message_visibility.dart';
import 'package:openvine/notifications/services/notification_refresh_coordinator.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/install_source_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/services/app_badge_service.dart';
import 'package:openvine/services/locale_preference_service.dart';
import 'package:openvine/services/notification_background_preloader.dart';
import 'package:openvine/services/notification_content_preloader.dart';
import 'package:openvine/services/notification_helpers.dart';
import 'package:openvine/services/notification_preferences_service.dart';
import 'package:openvine/services/notification_service.dart';
import 'package:openvine/services/notification_target_resolver.dart';
import 'package:openvine/services/push_device_metadata.dart';
import 'package:openvine/services/push_notification_service.dart';
import 'package:openvine/services/push_notification_session_coordinator.dart';
import 'package:openvine/services/push_permission_prompt_gate.dart';
import 'package:openvine/utils/platform_support.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';

part 'notifications_providers.g.dart';

final bool _buildSupportsYearInReview = const BuildConfiguration().getDefault(
  FeatureFlag.yearInReview,
);

final notificationContentPreloaderProvider =
    Provider<NotificationContentPreloader>((ref) {
      final preloader = NotificationContentPreloader(
        loadVideo: (id) => ref
            .read(videosRepositoryProvider)
            .fetchVideoWithStatsForRouteId(id),
        resolveVideoTarget: (id) => NotificationTargetResolver(
          videoEventService: ref.read(videoEventServiceProvider),
          nostrService: ref.read(nostrServiceProvider),
        ).resolveVideoEventIdFromNotificationTarget(id),
        loadProfile: (pubkey) async {
          await ref
              .read(profileRepositoryProvider)
              ?.fetchFreshProfile(pubkey: pubkey);
        },
        cacheThumbnail: cacheNotificationThumbnail,
      );
      ref.onDispose(preloader.dispose);
      return preloader;
    });

final firebaseMessagingProvider = Provider<FirebaseMessaging>(
  (ref) => FirebaseMessaging.instance,
);

final firebaseOnMessageProvider = Provider<Stream<RemoteMessage>>(
  (ref) => FirebaseMessaging.onMessage,
);

/// Defers the initial OS push-notification permission prompt until after first
/// video playback so Day-0 startup is not interrupted by a blocking modal.
final pushPermissionPromptWaiterProvider = Provider<PushPermissionPromptWaiter>(
  (ref) {
    final gate = FirstPlaybackPushPromptGate(
      firstFrames: FeedFirstFrameMetrics.events,
      sessions: FeedFirstFrameMetrics.sessions,
      isInForeground: () => ref.read(appForegroundProvider),
      foregroundResumes: ref.read(appForegroundResumesProvider),
    );
    ref.onDispose(gate.dispose);
    return gate.waitForPrompt;
  },
);

final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = NotificationService();
  unawaited(service.initialize());
  ref.onDispose(service.dispose);
  return service;
});

final appBadgeServiceProvider = Provider<AppBadgeClearer>(
  (ref) => const AppBadgeService(),
);

final notificationPreferencesStoreProvider =
    Provider<NotificationPreferencesStore>((ref) {
      return const HiveNotificationPreferencesStore(
        openBox: HiveNotificationPreferencesStore.openBox,
      );
    });

final pushNotificationServiceProvider = Provider<PushNotificationService?>((
  ref,
) {
  // Only Android, iOS and macOS have a real Firebase project.
  if (!isFirebaseSupported || kIsWeb) {
    return null;
  }

  final readiness = ref.watch(nostrSessionProvider);
  if (!readiness.isReadyForActiveClient || readiness.client == null) {
    return null;
  }

  final authService = ref.watch(authServiceProvider);
  if (authService.currentIdentity?.pubkey != readiness.pubkey) {
    return null;
  }

  final notificationService = ref.watch(notificationServiceProvider);
  final envConfig = ref.watch(currentEnvironmentProvider);
  final firebaseMessaging = ref.watch(firebaseMessagingProvider);
  final preferencesStore = ref.watch(notificationPreferencesStoreProvider);
  final hivePreferencesStore =
      preferencesStore is HiveNotificationPreferencesStore
      ? preferencesStore
      : null;

  final pushService = PushNotificationService(
    authService: authService,
    nostrClient: readiness.client!,
    notificationService: notificationService,
    environmentConfig: envConfig,
    getToken: firebaseMessaging.getToken,
    readSupportsYearInReview: _buildSupportsYearInReview
        ? () => ref.read(isFeatureEnabledProvider(FeatureFlag.yearInReview))
        : null,
    deviceMetadata: PushDeviceMetadata.resolve(
      platform: defaultTargetPlatform,
      source: ref.watch(installSourceProvider),
      appVersion: ref.watch(appVersionProvider),
    ),
    readLastPreferencesCreatedAt:
        hivePreferencesStore?.loadLastPublishedCreatedAt,
    writeLastPreferencesCreatedAt:
        hivePreferencesStore?.saveLastPublishedCreatedAt,
    isCurrent: () {
      final currentReadiness = ref.read(nostrSessionProvider);
      return currentReadiness.isReadyForActiveClient &&
          currentReadiness.pubkey == readiness.pubkey &&
          identical(currentReadiness.client, readiness.client) &&
          authService.currentIdentity?.pubkey == readiness.pubkey;
    },
  );

  ref.onDispose(pushService.dispose);
  return pushService;
});

Future<bool> _updateNotificationPreferencesSafely(
  PushNotificationService pushService,
  NotificationPreferences preferences, {
  DmTicketPublish? dmTickets,
  bool Function()? isTicketWorkCurrent,
}) async {
  try {
    return await pushService.updatePreferences(
      preferences,
      dmTickets: dmTickets,
      isTicketWorkCurrent: isTicketWorkCurrent,
    );
  } catch (e) {
    // Only the type: a signer or relay error can quote the payload, ticket
    // hashes included.
    Log.warning(
      'Push notification preference publish failed: ${e.runtimeType}',
      name: 'PushNotificationSync',
      category: LogCategory.system,
    );
    return false;
  }
}

final Provider<void Function(String)>
notificationPreferencesDirtySyncBridgeProvider =
    Provider<void Function(String)>((ref) {
      const maxDirtySyncRetries = 3;
      var disposed = false;
      var drainGeneration = 0;
      final activeDrainPubkeys = <String>{};
      final retryCountsByPubkey = <String, int>{};

      ref.onDispose(() {
        disposed = true;
        drainGeneration += 1;
      });

      bool isReadyForPubkey(
        String pubkey, {
        PushNotificationService? pushService,
      }) {
        if (disposed) return false;

        final authService = ref.read(authServiceProvider);
        if (authService.currentIdentity?.pubkey != pubkey) return false;

        final readiness = ref.read(nostrSessionProvider);
        if (!readiness.isReadyForActiveClient || readiness.pubkey != pubkey) {
          return false;
        }

        return pushService == null ||
            identical(ref.read(pushNotificationServiceProvider), pushService);
      }

      Future<void> drainDirtyPreferences(String pubkey) async {
        if (!activeDrainPubkeys.add(pubkey)) return;
        final generation = ++drainGeneration;
        var shouldRetry = false;
        try {
          final preferencesService = ref.read(
            notificationPreferencesServiceProvider,
          );
          if (!isReadyForPubkey(pubkey)) return;
          // Upgrades that changed the published kind list have nothing marked
          // dirty, so without this the drain finds nothing and the push
          // service keeps filtering on the pre-upgrade kinds.
          await preferencesService.markDirtyIfSchemaOutdated(pubkey);
          if (!isReadyForPubkey(pubkey)) return;
          final outcome = await preferencesService
              .syncDirtyPreferencesForPubkey(
                pubkey,
              );
          if (disposed || generation != drainGeneration) return;
          switch (outcome) {
            case NotificationPreferencesSyncOutcome.publishedAndCleared:
            case NotificationPreferencesSyncOutcome.nothingToDrain:
            case NotificationPreferencesSyncOutcome.awaitingAccount:
              retryCountsByPubkey.remove(pubkey);
            case NotificationPreferencesSyncOutcome.stillDirty:
              shouldRetry = isReadyForPubkey(pubkey);
          }
        } catch (e) {
          Log.warning(
            'Push notification preference drain failed: $e',
            name: 'PushNotificationSync',
            category: LogCategory.system,
          );
        } finally {
          activeDrainPubkeys.remove(pubkey);
        }

        if (!shouldRetry || disposed) return;
        final retryCount = retryCountsByPubkey[pubkey] ?? 0;
        if (retryCount >= maxDirtySyncRetries) return;
        retryCountsByPubkey[pubkey] = retryCount + 1;
        runProviderDetached(
          Future<void>.microtask(() async {
            if (disposed || !isReadyForPubkey(pubkey)) return;
            await drainDirtyPreferences(pubkey);
          }),
          'retry dirty notification preferences',
          logName: 'PushNotificationSync',
        );
      }

      void scheduleDirtyPreferencesDrain(String pubkey) {
        if (disposed || !isReadyForPubkey(pubkey)) return;
        runProviderDetached(
          Future<void>.microtask(() async {
            if (disposed || !isReadyForPubkey(pubkey)) return;
            await drainDirtyPreferences(pubkey);
          }),
          'schedule dirty notification preferences',
          logName: 'PushNotificationSync',
        );
      }

      void handleReadiness(NostrSessionReadiness readiness) {
        final readinessPubkey = readiness.pubkey;
        if (readiness.isReadyForActiveClient && readinessPubkey != null) {
          unawaited(drainDirtyPreferences(readinessPubkey));
        }
      }

      ref.listen<NostrSessionReadiness>(nostrSessionProvider, (_, readiness) {
        handleReadiness(readiness);
      });

      // A protected minor's pushes are always summarized. Before the session
      // is ready, the readiness drain above catches up instead.
      ref.listen<bool>(isProtectedMinorProvider, (_, _) {
        final pubkey = ref.read(nostrSessionProvider).pubkey;
        if (pubkey == null || !isReadyForPubkey(pubkey)) return;
        unawaited(
          ref
              .read(notificationPreferencesServiceProvider)
              .protectedMinorStatusChanged(),
        );
      });

      runProviderDetached(
        Future.microtask(
          () => handleReadiness(ref.read(nostrSessionProvider)),
        ),
        'apply initial notification readiness',
        logName: 'PushNotificationSync',
      );
      return scheduleDirtyPreferencesDrain;
    });

/// Where the 3083 publisher gets the DM push-ticket state it registers, and
/// how it reads back and publishes it. `null` publishes no ticket fields at
/// all, which only tests of the dirty outbox alone want.
///
/// A confirmed protected minor (`isDmRestrictedProvider`) registers no active
/// hash: the publisher sends an empty `dmTicketHashes` when an account becomes
/// restricted.
final Provider<DmTicketRegistration?> dmTicketRegistrationProvider =
    Provider<DmTicketRegistration?>((ref) {
      final authService = ref.watch(authServiceProvider);
      final scope = ref.watch(dmTicketRegistrationScopeProvider);
      final deliveries = DmTicketDeliveryStore(
        ref.read(sharedPreferencesProvider),
        scope,
      );
      var disposed = false;
      ref.onDispose(() => disposed = true);
      bool isCurrentScope() =>
          !disposed &&
          ref.mounted &&
          ref.read(dmTicketRegistrationScopeProvider) == scope;
      // The restriction belongs to the account signed in when it was read,
      // so it never carries over to the state another account's feed emits.
      ({String? owner, bool restricted}) restriction(bool restricted) => (
        owner: authService.currentIdentity?.pubkey.toLowerCase(),
        restricted: restricted,
      );
      final restricted = BehaviorSubject.seeded(
        restriction(ref.read(isDmRestrictedProvider)),
      );
      // A value stamped for another account says nothing about [owner]:
      // `isDmRestrictedProvider` can stay true across a switch between two
      // protected minors without notifying. Read it again for the account
      // signed in now, and fail closed when that is not [owner].
      bool restrictedFor(String owner) {
        if (!isCurrentScope() ||
            authService.currentIdentity?.pubkey.toLowerCase() != owner) {
          return true;
        }
        return ref.read(isDmRestrictedProvider);
      }

      ref
        ..listen<bool>(
          isDmRestrictedProvider,
          (_, next) => restricted.add(restriction(next)),
        )
        ..listen<NostrSessionReadiness>(nostrSessionProvider, (_, next) {
          if (next.signedInPubkey != null) {
            restricted.add(restriction(ref.read(isDmRestrictedProvider)));
          }
        })
        ..onDispose(restricted.close);

      // Owners arrive in lowercase; the signed-in key may not be stored so.
      PushNotificationService? readyPushService(String pubkey) {
        final owner = pubkey.toLowerCase();
        if (!isCurrentScope() ||
            authService.currentIdentity?.pubkey.toLowerCase() != owner) {
          return null;
        }
        final pushService = ref.read(pushNotificationServiceProvider);
        final readiness = ref.read(nostrSessionProvider);
        if (!readiness.isReadyForActiveClient ||
            readiness.pubkey?.toLowerCase() != owner) {
          return null;
        }
        return pushService;
      }

      // A preferences-service rebuild may listen again to this registration.
      // Capture dependencies during build; each listener gets a fresh combine.
      final ticketHashes = ref
          .watch(dmTicketHashFeedProvider)
          .stream
          .cast<DmTicketFeed?>();
      return DmTicketRegistration(
        registeredHashes: Rx.defer(
          () => Rx.combineLatest2(
            ticketHashes.startWith(null),
            restricted.stream.distinct(),
            (DmTicketFeed? state, ({String? owner, bool restricted}) account) {
              final owner = authService.currentIdentity?.pubkey.toLowerCase();
              if (owner == null) return null;
              final isRestricted = account.owner == owner
                  ? account.restricted
                  : restrictedFor(owner);
              if (state != null && state.owner == owner) {
                return (
                  owner: owner,
                  active: state.active,
                  revoked: state.revoked,
                  withheld: state.withheld,
                  restricted: isRestricted,
                );
              }
              // Clearing registration requires no DM history. Only publish
              // positive registration state after this account's history loads.
              return isRestricted
                  ? (
                      owner: owner,
                      active: const <String>{},
                      revoked: const <String>{},
                      withheld: const <String>{},
                      restricted: true,
                    )
                  : null;
            },
          ).whereNotNull(),
          reusable: true,
        ),
        restrictionOf: restrictedFor,
        localState: (pubkey) async {
          bool currentOwner() =>
              isCurrentScope() &&
              authService.currentIdentity?.pubkey.toLowerCase() == pubkey;
          if (!currentOwner()) return null;
          final tickets = ref.read(dmPushTicketsProvider);
          final snapshot = await tickets.registrationSnapshot(pubkey);
          if (snapshot == null) return null;
          bool current() =>
              currentOwner() &&
              identical(ref.read(dmPushTicketsProvider), tickets) &&
              snapshot.isCurrent();
          if (!current()) return null;
          return (
            active: snapshot.active,
            revoked: snapshot.revoked,
            withheld: snapshot.withheld,
            isCurrent: current,
          );
        },
        absorbRevoked: (pubkey, revokedAt) async {
          if (!isCurrentScope()) return;
          final tickets = ref.read(dmPushTicketsProvider);
          await tickets.absorbRevoked(pubkey, revokedAt);
        },
        // Off unless the build or a tester turns it on: the kill switch for
        // ticket registration. Read each time, so a change takes effect.
        enabled: () =>
            isCurrentScope() &&
            ref
                .read(featureFlagServiceProvider)
                .isEnabled(FeatureFlag.dmPushTicketIssuance),
        everPublished: deliveries.everPublished,
        hasUnboundPublication: deliveries.hasUnboundPublication,
        lastPublished: deliveries.lastPublished,
        markPublished: deliveries.markPublished,
        readPublished: (pubkey) async {
          final pushService = readyPushService(pubkey);
          if (pushService == null) return null;
          try {
            final published = await pushService.fetchPublishedTicketState();
            return isCurrentScope() ? published : null;
          } on Object catch (e) {
            Log.warning(
              'Reading published push preferences failed: ${e.runtimeType}',
              name: 'PushNotificationSync',
              category: LogCategory.system,
            );
            return null;
          }
        },
        publish: (pubkey, prefs, tickets, workCurrent) {
          final pushService = readyPushService(pubkey);
          if (pushService == null) return Future<bool>.value(false);
          return _updateNotificationPreferencesSafely(
            pushService,
            prefs,
            dmTickets: tickets,
            isTicketWorkCurrent: () => isCurrentScope() && workCurrent(),
          );
        },
      );
    });

final Provider<NotificationPreferencesService>
notificationPreferencesServiceProvider =
    Provider<NotificationPreferencesService>((ref) {
      final authService = ref.watch(authServiceProvider);
      final dmTickets = ref.watch(dmTicketRegistrationProvider);

      PushNotificationService? readyPushService(String pubkey) {
        if (!ref.mounted || authService.currentIdentity?.pubkey != pubkey) {
          return null;
        }
        final readiness = ref.read(nostrSessionProvider);
        return readiness.isReadyForActiveClient && readiness.pubkey == pubkey
            ? ref.read(pushNotificationServiceProvider)
            : null;
      }

      final service = NotificationPreferencesService(
        accountPreferences: ref.watch(accountPreferenceStoreProvider),
        store: ref.watch(notificationPreferencesStoreProvider),
        currentPubkey: () => authService.currentIdentity?.pubkey,
        isProtectedMinor: () =>
            ref.mounted && ref.read(isProtectedMinorProvider),
        onStillDirty: (pubkey) {
          if (!ref.mounted) return;
          ref.read(notificationPreferencesDirtySyncBridgeProvider)(pubkey);
        },
        publishPreferences: (pubkey, prefs) async {
          final pushService = readyPushService(pubkey);
          return pushService != null &&
              await _updateNotificationPreferencesSafely(pushService, prefs);
        },
        fetchPublishedPreferences: (pubkey) =>
            readyPushService(pubkey)?.fetchPublishedPreferences(),
        dmTickets: dmTickets,
      );
      // The issuance switch turning on registers the tickets it held back
      // at once. The flag service is listened to, not read, so a rebuilt one
      // is followed too.
      if (dmTickets != null) {
        FeatureFlagService? flags;
        final flagSource = ref.listen<FeatureFlagService>(
          featureFlagServiceProvider,
          (_, next) {
            flags?.removeListener(service.ticketRegistrationSwitchChanged);
            flags = next..addListener(service.ticketRegistrationSwitchChanged);
            service.ticketRegistrationSwitchChanged();
          },
          fireImmediately: true,
        );
        ref.onDispose(() {
          flagSource.close();
          flags?.removeListener(service.ticketRegistrationSwitchChanged);
        });
      }
      ref.onDispose(service.dispose);
      return service;
    });

/// Bridges Nostr session readiness to push notification registration.
///
/// Registers FCM token only after the signer-backed Nostr client is ready.
/// Deregisters the last ready client through AuthService's pre-teardown hook so
/// outgoing-session cleanup runs before signers and callbacks are cleared. The
/// returned coordinator lets account switching run the same captured-identity
/// cleanup after the replacement account has committed.
@Riverpod(keepAlive: true)
PushNotificationSessionCoordinator? pushNotificationSync(Ref ref) {
  // Only Android, iOS and macOS have a real Firebase project.
  if (!isFirebaseSupported) {
    return null;
  }

  final authService = ref.watch(authServiceProvider);
  ref.watch(notificationPreferencesDirtySyncBridgeProvider);
  final nostrClientFactory = ref.read(nostrClientFactoryProvider);
  final dbClient = ref.read(appDbClientProvider);

  final coordinator = PushNotificationSessionCoordinator(
    authService: authService,
    firebaseMessaging: ref.read(firebaseMessagingProvider),
    readReadiness: () => ref.read(nostrSessionProvider),
    readPushService: () => ref.read(pushNotificationServiceProvider),
    readCleanupClientFactory: () {
      final environmentConfig = ref.read(currentEnvironmentProvider);
      return (identity) => nostrClientFactory(
        signer: identity,
        environmentConfig: environmentConfig,
        dbClient: dbClient,
      );
    },
    waitForPermissionPrompt: ref.read(pushPermissionPromptWaiterProvider),
  );

  final unregisterBeforeSessionTeardown = authService
      .registerBeforeSessionTeardownCallback(
        coordinator.deregisterLastReadyPubkey,
      );

  final authStateSubscription = authService.authStateStream.listen((_) {
    coordinator.handleAuthStateChange();
  });

  coordinator.handleReadiness(ref.read(nostrSessionProvider));

  ref.listen<NostrSessionReadiness>(nostrSessionProvider, (_, next) {
    coordinator.handleReadiness(next);
  });
  if (_buildSupportsYearInReview) {
    ref.listen(isFeatureEnabledProvider(FeatureFlag.yearInReview), (_, _) {
      coordinator.handleReadiness(
        ref.read(nostrSessionProvider),
        registrationMetadataChanged: true,
      );
    });
  }

  final lifecycle = AppLifecycleListener(
    onResume: () => runProviderDetached(
      coordinator.handleAppResumed(),
      'refresh the push timezone after resume',
      logName: 'PushNotificationSync',
    ),
  );

  // Set up foreground message handler
  final onMessageSubscription = ref.read(firebaseOnMessageProvider).listen((
    message,
  ) {
    if (message.data[NotificationPayloadKeys.wireType] ==
        NotificationWireValues.directMessage) {
      unawaited(_handleForegroundDm(ref, message));
      return;
    }
    unawaited(
      ref.read(notificationContentPreloaderProvider).preload(message.data),
    );
    final pushService = ref.read(pushNotificationServiceProvider);
    if (pushService != null) {
      unawaited(
        pushService.handleForegroundMessage(
          fcmPayloadWithMessageId(message.data, message.messageId),
        ),
      );
    }
    ref.read(notificationRefreshCoordinatorProvider)?.schedulePushRefresh();
  });

  ref.onDispose(() {
    lifecycle.dispose();
    coordinator.dispose();
    unregisterBeforeSessionTeardown();
    runProviderDetached(
      authStateSubscription.cancel(),
      'cancel the notification auth subscription',
      logName: 'PushNotificationSync',
    );
    runProviderDetached(
      onMessageSubscription.cancel(),
      'cancel the foreground notification subscription',
      logName: 'PushNotificationSync',
    );
  });

  return coordinator;
}

Future<void> _handleForegroundDm(Ref ref, RemoteMessage message) async {
  final data = fcmPayloadWithMessageId(message.data, message.messageId);
  final parsed = parseFcmPayload(data);
  final owner = parsed?.receiverPubkey?.toLowerCase();
  final wrap = parsed?.eventId?.toLowerCase();
  final hex = RegExp(r'^[0-9a-f]{64}$');
  if (owner == null ||
      wrap == null ||
      !hex.hasMatch(owner) ||
      !hex.hasMatch(wrap)) {
    return;
  }
  bool current() =>
      ref.mounted &&
      ref.read(authServiceProvider).currentPublicKeyHex == owner &&
      ref.read(accountPreferenceStoreProvider).boundPubkey == owner &&
      ref.read(nostrSessionProvider).pubkey == owner;
  if (!current()) return;
  StreamSubscription<DmWrapLookup>? subscription;
  VoidCallback? removeDisposeListener;
  void stopWatching() {
    subscription?.cancel().ignore();
    subscription = null;
  }

  try {
    final service = ref.read(notificationServiceProvider);
    final prefs = ref.read(notificationPreferencesServiceProvider);
    if (!service.hasPermissions ||
        !(await prefs.loadPreferences()).directMessagesEnabled ||
        !current()) {
      return;
    }
    final firstResult = Completer<void>();
    DmWrapLookup lookup = const DmWrapPending();
    void receive(DmWrapLookup result) {
      // A known result that loses its evidence during the consent read cannot
      // use the timeout exception for a wrap that has never settled.
      lookup = firstResult.isCompleted && result is DmWrapPending
          ? const DmWrapSuppressed()
          : result;
      if (result is! DmWrapPending && !firstResult.isCompleted) {
        firstResult.complete();
      }
    }

    subscription = ref
        .read(dmRepositoryProvider)
        .watchWrapLookup(ownerPubkey: owner, giftWrapId: wrap)
        .listen(
          receive,
          onError: (Object _) => receive(const DmWrapSuppressed()),
          onDone: () {
            if (!firstResult.isCompleted) receive(const DmWrapSuppressed());
          },
          cancelOnError: true,
        );
    removeDisposeListener = ref.onDispose(() {
      receive(const DmWrapSuppressed());
      stopWatching();
    });
    await firstResult.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () {},
    );
    if (!current() || !service.hasPermissions) return;
    if (!(await prefs.loadPreferences()).directMessagesEnabled ||
        !current() ||
        !service.hasPermissions) {
      return;
    }
    // The account, the visible row, and minor restrictions can change while
    // the final consent read is in flight. There is no await before sendLocal.
    if (!shouldDisplayDmAlert(
      lookup,
      owner: owner,
      restricted: ref.read(isDmRestrictedProvider),
      allowedPeer: ref
          .read(officialAccountsServiceProvider)
          .isReadableByProtectedMinor,
    )) {
      return;
    }
    final languageCode = LocalePreferenceService(
      sharedPreferences: ref.read(sharedPreferencesProvider),
      accountPreferences: ref.read(accountPreferenceStoreProvider),
    ).getLocale();
    await service.sendLocal(
      title: 'Divine',
      body: appL10nForLanguage(languageCode).newMessageTitle,
      payload: jsonEncode(localNotificationTapPayload(data)),
    );
  } on Object {
    // A retired account scope or unavailable private state cannot authorize an alert.
    return;
  } finally {
    removeDisposeListener?.call();
    stopWatching();
  }
}
