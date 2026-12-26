// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'video_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Video filter builder for constructing relay-aware filters with server-side sorting

@ProviderFor(videoFilterBuilder)
final videoFilterBuilderProvider = VideoFilterBuilderProvider._();

/// Video filter builder for constructing relay-aware filters with server-side sorting

final class VideoFilterBuilderProvider
    extends
        $FunctionalProvider<
          VideoFilterBuilder,
          VideoFilterBuilder,
          VideoFilterBuilder
        >
    with $Provider<VideoFilterBuilder> {
  /// Video filter builder for constructing relay-aware filters with server-side sorting
  VideoFilterBuilderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videoFilterBuilderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videoFilterBuilderHash();

  @$internal
  @override
  $ProviderElement<VideoFilterBuilder> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  VideoFilterBuilder create(Ref ref) {
    return videoFilterBuilder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VideoFilterBuilder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VideoFilterBuilder>(value),
    );
  }
}

String _$videoFilterBuilderHash() =>
    r'fa2390a9274ddcc619886531d6cfa0671b545d1a';

/// Personal event cache service for ALL user's own events

@ProviderFor(personalEventCacheService)
final personalEventCacheServiceProvider = PersonalEventCacheServiceProvider._();

/// Personal event cache service for ALL user's own events

final class PersonalEventCacheServiceProvider
    extends
        $FunctionalProvider<
          PersonalEventCacheService,
          PersonalEventCacheService,
          PersonalEventCacheService
        >
    with $Provider<PersonalEventCacheService> {
  /// Personal event cache service for ALL user's own events
  PersonalEventCacheServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'personalEventCacheServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$personalEventCacheServiceHash();

  @$internal
  @override
  $ProviderElement<PersonalEventCacheService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PersonalEventCacheService create(Ref ref) {
    return personalEventCacheService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PersonalEventCacheService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PersonalEventCacheService>(value),
    );
  }
}

String _$personalEventCacheServiceHash() =>
    r'35ba74612e96c106f5c1967d44ab2ac9cb97d4fb';

/// Seen videos service for tracking viewed content.
///
/// Split storage: seen set (id+lastSeen) in Drift `seen_videos` table
/// (unbounded, ~1yr TTL) + bounded metrics blob. DB injected when
/// available; tests get the pure-SharedPreferences fallback.

@ProviderFor(seenVideosService)
final seenVideosServiceProvider = SeenVideosServiceProvider._();

/// Seen videos service for tracking viewed content.
///
/// Split storage: seen set (id+lastSeen) in Drift `seen_videos` table
/// (unbounded, ~1yr TTL) + bounded metrics blob. DB injected when
/// available; tests get the pure-SharedPreferences fallback.

final class SeenVideosServiceProvider
    extends
        $FunctionalProvider<
          SeenVideosService,
          SeenVideosService,
          SeenVideosService
        >
    with $Provider<SeenVideosService> {
  /// Seen videos service for tracking viewed content.
  ///
  /// Split storage: seen set (id+lastSeen) in Drift `seen_videos` table
  /// (unbounded, ~1yr TTL) + bounded metrics blob. DB injected when
  /// available; tests get the pure-SharedPreferences fallback.
  SeenVideosServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'seenVideosServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$seenVideosServiceHash();

  @$internal
  @override
  $ProviderElement<SeenVideosService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SeenVideosService create(Ref ref) {
    return seenVideosService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SeenVideosService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SeenVideosService>(value),
    );
  }
}

String _$seenVideosServiceHash() => r'2573a97e009f58f55c2ec70680efaa45a13d734d';

/// Subscription manager for centralized subscription management

@ProviderFor(subscriptionManager)
final subscriptionManagerProvider = SubscriptionManagerProvider._();

/// Subscription manager for centralized subscription management

final class SubscriptionManagerProvider
    extends
        $FunctionalProvider<
          SubscriptionManager,
          SubscriptionManager,
          SubscriptionManager
        >
    with $Provider<SubscriptionManager> {
  /// Subscription manager for centralized subscription management
  SubscriptionManagerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subscriptionManagerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subscriptionManagerHash();

  @$internal
  @override
  $ProviderElement<SubscriptionManager> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SubscriptionManager create(Ref ref) {
    return subscriptionManager(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubscriptionManager value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubscriptionManager>(value),
    );
  }
}

String _$subscriptionManagerHash() =>
    r'b65a6978927d3004c6f841e0b80075f9db9645d2';

/// Video event service: the keystone that owns relay subscriptions and the
/// in-memory video-event set every feed reads from.
///
/// Composes the blocklist, moderation labels, the content/NSFW filter, and
/// the hosting and provenance filters; reattaches [brokenVideoTrackerProvider]
/// through a `ref.listen` rather than capturing one at build time.
///
/// `keepAlive` is load-bearing, not an optimisation: it keeps the service and
/// its relay subscriptions alive while no consumer is listening.
///
/// Tearing the old one down is a separate guard — `ref.onDispose` below.
/// Without it a NostrService client swap (auth cold start, account switch)
/// orphans a service whose periodic timers and auth subscription keep
/// running against the disposed EventRouter (#6174).

@ProviderFor(videoEventService)
final videoEventServiceProvider = VideoEventServiceProvider._();

/// Video event service: the keystone that owns relay subscriptions and the
/// in-memory video-event set every feed reads from.
///
/// Composes the blocklist, moderation labels, the content/NSFW filter, and
/// the hosting and provenance filters; reattaches [brokenVideoTrackerProvider]
/// through a `ref.listen` rather than capturing one at build time.
///
/// `keepAlive` is load-bearing, not an optimisation: it keeps the service and
/// its relay subscriptions alive while no consumer is listening.
///
/// Tearing the old one down is a separate guard — `ref.onDispose` below.
/// Without it a NostrService client swap (auth cold start, account switch)
/// orphans a service whose periodic timers and auth subscription keep
/// running against the disposed EventRouter (#6174).

final class VideoEventServiceProvider
    extends
        $FunctionalProvider<
          VideoEventService,
          VideoEventService,
          VideoEventService
        >
    with $Provider<VideoEventService> {
  /// Video event service: the keystone that owns relay subscriptions and the
  /// in-memory video-event set every feed reads from.
  ///
  /// Composes the blocklist, moderation labels, the content/NSFW filter, and
  /// the hosting and provenance filters; reattaches [brokenVideoTrackerProvider]
  /// through a `ref.listen` rather than capturing one at build time.
  ///
  /// `keepAlive` is load-bearing, not an optimisation: it keeps the service and
  /// its relay subscriptions alive while no consumer is listening.
  ///
  /// Tearing the old one down is a separate guard — `ref.onDispose` below.
  /// Without it a NostrService client swap (auth cold start, account switch)
  /// orphans a service whose periodic timers and auth subscription keep
  /// running against the disposed EventRouter (#6174).
  VideoEventServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videoEventServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videoEventServiceHash();

  @$internal
  @override
  $ProviderElement<VideoEventService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  VideoEventService create(Ref ref) {
    return videoEventService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VideoEventService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VideoEventService>(value),
    );
  }
}

String _$videoEventServiceHash() => r'fbebaf14969b99b035c78455ae7cb86eac50b10d';

/// Video event publisher for publishing video events to Nostr relays

@ProviderFor(videoEventPublisher)
final videoEventPublisherProvider = VideoEventPublisherProvider._();

/// Video event publisher for publishing video events to Nostr relays

final class VideoEventPublisherProvider
    extends
        $FunctionalProvider<
          VideoEventPublisher,
          VideoEventPublisher,
          VideoEventPublisher
        >
    with $Provider<VideoEventPublisher> {
  /// Video event publisher for publishing video events to Nostr relays
  VideoEventPublisherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videoEventPublisherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videoEventPublisherHash();

  @$internal
  @override
  $ProviderElement<VideoEventPublisher> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  VideoEventPublisher create(Ref ref) {
    return videoEventPublisher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VideoEventPublisher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VideoEventPublisher>(value),
    );
  }
}

String _$videoEventPublisherHash() =>
    r'03a1e2a666a58647bbeb99af13b73b012782ab0c';

/// View event publisher for kind 22236 ephemeral analytics events
///
/// Publishes video view events to track watch time, traffic sources,
/// and enable creator analytics and recommendation systems.

@ProviderFor(viewEventPublisher)
final viewEventPublisherProvider = ViewEventPublisherProvider._();

/// View event publisher for kind 22236 ephemeral analytics events
///
/// Publishes video view events to track watch time, traffic sources,
/// and enable creator analytics and recommendation systems.

final class ViewEventPublisherProvider
    extends
        $FunctionalProvider<
          ViewEventPublisher,
          ViewEventPublisher,
          ViewEventPublisher
        >
    with $Provider<ViewEventPublisher> {
  /// View event publisher for kind 22236 ephemeral analytics events
  ///
  /// Publishes video view events to track watch time, traffic sources,
  /// and enable creator analytics and recommendation systems.
  ViewEventPublisherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'viewEventPublisherProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$viewEventPublisherHash();

  @$internal
  @override
  $ProviderElement<ViewEventPublisher> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ViewEventPublisher create(Ref ref) {
    return viewEventPublisher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ViewEventPublisher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ViewEventPublisher>(value),
    );
  }
}

String _$viewEventPublisherHash() =>
    r'df9cf4b7bc80b36b4867e0bef308f12977ac45cd';

/// Subscribed list video cache for merging subscribed list videos into home feed
/// Depends on CuratedListService which is async, so watch the state provider

@ProviderFor(subscribedListVideoCache)
final subscribedListVideoCacheProvider = SubscribedListVideoCacheProvider._();

/// Subscribed list video cache for merging subscribed list videos into home feed
/// Depends on CuratedListService which is async, so watch the state provider

final class SubscribedListVideoCacheProvider
    extends
        $FunctionalProvider<
          SubscribedListVideoCache?,
          SubscribedListVideoCache?,
          SubscribedListVideoCache?
        >
    with $Provider<SubscribedListVideoCache?> {
  /// Subscribed list video cache for merging subscribed list videos into home feed
  /// Depends on CuratedListService which is async, so watch the state provider
  SubscribedListVideoCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subscribedListVideoCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subscribedListVideoCacheHash();

  @$internal
  @override
  $ProviderElement<SubscribedListVideoCache?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SubscribedListVideoCache? create(Ref ref) {
    return subscribedListVideoCache(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubscribedListVideoCache? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubscribedListVideoCache?>(value),
    );
  }
}

String _$subscribedListVideoCacheHash() =>
    r'dfe035c7b2e45278ef7839ef001ef6abfed73191';

/// Video sharing service
///
/// Returns `null` until an identity is known, because it is built from
/// [profileReadRepositoryProvider], which stays null below
/// `NostrSessionPhase.identityKnown` — so a caller during cold start must
/// null-check rather than assume Share is available.
///
/// It takes the read-only profile handle deliberately: gating on the
/// relay-ready client instead made Share a dead tap for that whole window
/// (#6423). The send path gates itself on `canPublishNostrWritesNow`.
///
/// The service sends videos as NIP-17 DMs through the [DmRepository].

@ProviderFor(videoSharingService)
final videoSharingServiceProvider = VideoSharingServiceProvider._();

/// Video sharing service
///
/// Returns `null` until an identity is known, because it is built from
/// [profileReadRepositoryProvider], which stays null below
/// `NostrSessionPhase.identityKnown` — so a caller during cold start must
/// null-check rather than assume Share is available.
///
/// It takes the read-only profile handle deliberately: gating on the
/// relay-ready client instead made Share a dead tap for that whole window
/// (#6423). The send path gates itself on `canPublishNostrWritesNow`.
///
/// The service sends videos as NIP-17 DMs through the [DmRepository].

final class VideoSharingServiceProvider
    extends
        $FunctionalProvider<
          VideoSharingService?,
          VideoSharingService?,
          VideoSharingService?
        >
    with $Provider<VideoSharingService?> {
  /// Video sharing service
  ///
  /// Returns `null` until an identity is known, because it is built from
  /// [profileReadRepositoryProvider], which stays null below
  /// `NostrSessionPhase.identityKnown` — so a caller during cold start must
  /// null-check rather than assume Share is available.
  ///
  /// It takes the read-only profile handle deliberately: gating on the
  /// relay-ready client instead made Share a dead tap for that whole window
  /// (#6423). The send path gates itself on `canPublishNostrWritesNow`.
  ///
  /// The service sends videos as NIP-17 DMs through the [DmRepository].
  VideoSharingServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videoSharingServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videoSharingServiceHash();

  @$internal
  @override
  $ProviderElement<VideoSharingService?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  VideoSharingService? create(Ref ref) {
    return videoSharingService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VideoSharingService? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VideoSharingService?>(value),
    );
  }
}

String _$videoSharingServiceHash() =>
    r'0603ad24e3b2cb7c6b7ccba59cdd1fb72d00ec60';

/// Unified resolver for fetching a [VideoEvent] by its event id, with
/// in-memory → personal cache → relay fallback. See [VideoEventResolver].

@ProviderFor(videoEventResolver)
final videoEventResolverProvider = VideoEventResolverProvider._();

/// Unified resolver for fetching a [VideoEvent] by its event id, with
/// in-memory → personal cache → relay fallback. See [VideoEventResolver].

final class VideoEventResolverProvider
    extends
        $FunctionalProvider<
          VideoEventResolver,
          VideoEventResolver,
          VideoEventResolver
        >
    with $Provider<VideoEventResolver> {
  /// Unified resolver for fetching a [VideoEvent] by its event id, with
  /// in-memory → personal cache → relay fallback. See [VideoEventResolver].
  VideoEventResolverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videoEventResolverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videoEventResolverHash();

  @$internal
  @override
  $ProviderElement<VideoEventResolver> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  VideoEventResolver create(Ref ref) {
    return videoEventResolver(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VideoEventResolver value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VideoEventResolver>(value),
    );
  }
}

String _$videoEventResolverHash() =>
    r'a076181f7238f6f3cb91443d714872abb5805ee0';

/// Service that orchestrates the video-metadata-edit republish flow.

@ProviderFor(videoMetadataUpdateService)
final videoMetadataUpdateServiceProvider =
    VideoMetadataUpdateServiceProvider._();

/// Service that orchestrates the video-metadata-edit republish flow.

final class VideoMetadataUpdateServiceProvider
    extends
        $FunctionalProvider<
          VideoMetadataUpdateService,
          VideoMetadataUpdateService,
          VideoMetadataUpdateService
        >
    with $Provider<VideoMetadataUpdateService> {
  /// Service that orchestrates the video-metadata-edit republish flow.
  VideoMetadataUpdateServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videoMetadataUpdateServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videoMetadataUpdateServiceHash();

  @$internal
  @override
  $ProviderElement<VideoMetadataUpdateService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  VideoMetadataUpdateService create(Ref ref) {
    return videoMetadataUpdateService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VideoMetadataUpdateService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VideoMetadataUpdateService>(value),
    );
  }
}

String _$videoMetadataUpdateServiceHash() =>
    r'fe2b63aba132b0a8c5401d80dbe830aa49a6094e';

/// Broken video tracker service for filtering non-functional videos.
///
/// `keepAlive: true` so this stays the single instance per identity —
/// [videoEventServiceProvider] attaches it to `VideoEventService` for
/// `filterVideoList`, and [deadMediaFeedGuardProvider] must mark broken
/// videos on that *same* instance. Without `keepAlive`, this autodisposes
/// once its initial watchers drop, so a later read can rebuild a fresh
/// tracker that `VideoEventService` never sees — the home feed would then
/// mark an item broken without it ever being filtered. See #5953 review.
///
/// It does rebuild on every auth transition, by design: the marks are stored
/// per pubkey so one account's prunes cannot hide videos from another. That is
/// safe only because [videoEventServiceProvider] reattaches the new tracker
/// through a `ref.listen` rather than capturing one at build time.

@ProviderFor(brokenVideoTracker)
final brokenVideoTrackerProvider = BrokenVideoTrackerProvider._();

/// Broken video tracker service for filtering non-functional videos.
///
/// `keepAlive: true` so this stays the single instance per identity —
/// [videoEventServiceProvider] attaches it to `VideoEventService` for
/// `filterVideoList`, and [deadMediaFeedGuardProvider] must mark broken
/// videos on that *same* instance. Without `keepAlive`, this autodisposes
/// once its initial watchers drop, so a later read can rebuild a fresh
/// tracker that `VideoEventService` never sees — the home feed would then
/// mark an item broken without it ever being filtered. See #5953 review.
///
/// It does rebuild on every auth transition, by design: the marks are stored
/// per pubkey so one account's prunes cannot hide videos from another. That is
/// safe only because [videoEventServiceProvider] reattaches the new tracker
/// through a `ref.listen` rather than capturing one at build time.

final class BrokenVideoTrackerProvider
    extends
        $FunctionalProvider<
          AsyncValue<BrokenVideoTracker>,
          BrokenVideoTracker,
          FutureOr<BrokenVideoTracker>
        >
    with
        $FutureModifier<BrokenVideoTracker>,
        $FutureProvider<BrokenVideoTracker> {
  /// Broken video tracker service for filtering non-functional videos.
  ///
  /// `keepAlive: true` so this stays the single instance per identity —
  /// [videoEventServiceProvider] attaches it to `VideoEventService` for
  /// `filterVideoList`, and [deadMediaFeedGuardProvider] must mark broken
  /// videos on that *same* instance. Without `keepAlive`, this autodisposes
  /// once its initial watchers drop, so a later read can rebuild a fresh
  /// tracker that `VideoEventService` never sees — the home feed would then
  /// mark an item broken without it ever being filtered. See #5953 review.
  ///
  /// It does rebuild on every auth transition, by design: the marks are stored
  /// per pubkey so one account's prunes cannot hide videos from another. That is
  /// safe only because [videoEventServiceProvider] reattaches the new tracker
  /// through a `ref.listen` rather than capturing one at build time.
  BrokenVideoTrackerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'brokenVideoTrackerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$brokenVideoTrackerHash();

  @$internal
  @override
  $FutureProviderElement<BrokenVideoTracker> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<BrokenVideoTracker> create(Ref ref) {
    return brokenVideoTracker(ref);
  }
}

String _$brokenVideoTrackerHash() =>
    r'ad8e0f446adb233b25ea05b39fa358f9830cbf63';

/// Guard that HEAD-confirms a feed item's media is 404 and verifies moderation
/// says the blob is `blocked` before marking it broken. A canonical API 404
/// is session-only and does not persist. Reuses the singleton
/// [brokenVideoTrackerProvider] so a mark here is visible to every surface's
/// `filterVideoList`. See #5953 / #6251.
///
/// `keepAlive: true` for the same reason as [brokenVideoTrackerProvider]: the
/// fullscreen feed reads this imperatively from a BLoC callback, and an
/// autoDispose future provider that nothing listens to is disposed right after
/// each `ref.read`, so `asData` is always null and the prune never fires. It
/// worked only while an unrelated widget happened to be watching it.

@ProviderFor(deadMediaFeedGuard)
final deadMediaFeedGuardProvider = DeadMediaFeedGuardProvider._();

/// Guard that HEAD-confirms a feed item's media is 404 and verifies moderation
/// says the blob is `blocked` before marking it broken. A canonical API 404
/// is session-only and does not persist. Reuses the singleton
/// [brokenVideoTrackerProvider] so a mark here is visible to every surface's
/// `filterVideoList`. See #5953 / #6251.
///
/// `keepAlive: true` for the same reason as [brokenVideoTrackerProvider]: the
/// fullscreen feed reads this imperatively from a BLoC callback, and an
/// autoDispose future provider that nothing listens to is disposed right after
/// each `ref.read`, so `asData` is always null and the prune never fires. It
/// worked only while an unrelated widget happened to be watching it.

final class DeadMediaFeedGuardProvider
    extends
        $FunctionalProvider<
          AsyncValue<DeadMediaFeedGuard>,
          DeadMediaFeedGuard,
          FutureOr<DeadMediaFeedGuard>
        >
    with
        $FutureModifier<DeadMediaFeedGuard>,
        $FutureProvider<DeadMediaFeedGuard> {
  /// Guard that HEAD-confirms a feed item's media is 404 and verifies moderation
  /// says the blob is `blocked` before marking it broken. A canonical API 404
  /// is session-only and does not persist. Reuses the singleton
  /// [brokenVideoTrackerProvider] so a mark here is visible to every surface's
  /// `filterVideoList`. See #5953 / #6251.
  ///
  /// `keepAlive: true` for the same reason as [brokenVideoTrackerProvider]: the
  /// fullscreen feed reads this imperatively from a BLoC callback, and an
  /// autoDispose future provider that nothing listens to is disposed right after
  /// each `ref.read`, so `asData` is always null and the prune never fires. It
  /// worked only while an unrelated widget happened to be watching it.
  DeadMediaFeedGuardProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deadMediaFeedGuardProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deadMediaFeedGuardHash();

  @$internal
  @override
  $FutureProviderElement<DeadMediaFeedGuard> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DeadMediaFeedGuard> create(Ref ref) {
    return deadMediaFeedGuard(ref);
  }
}

String _$deadMediaFeedGuardHash() =>
    r'7b590e30c5cc2dc5bdf1d136b7d671dd66c4c18c';

/// Stable gate over [videoEventServiceProvider], [brokenVideoTrackerProvider]
/// and [deadMediaFeedGuardProvider] for BLoCs that outlive the widget that
/// created them.
///
/// Never rebuilds: it only listens. Each per-identity dependency is attached
/// as it resolves and re-attached after an auth transition, so a bound method
/// captured once in `BlocProvider.create` keeps reading the current identity's
/// state — without the bloc holding a `WidgetRef`, which throws once the
/// launching screen is unmounted (#9341). Same reattach shape as
/// [videoEventServiceProvider]'s tracker listener.

@ProviderFor(feedUnavailabilityGate)
final feedUnavailabilityGateProvider = FeedUnavailabilityGateProvider._();

/// Stable gate over [videoEventServiceProvider], [brokenVideoTrackerProvider]
/// and [deadMediaFeedGuardProvider] for BLoCs that outlive the widget that
/// created them.
///
/// Never rebuilds: it only listens. Each per-identity dependency is attached
/// as it resolves and re-attached after an auth transition, so a bound method
/// captured once in `BlocProvider.create` keeps reading the current identity's
/// state — without the bloc holding a `WidgetRef`, which throws once the
/// launching screen is unmounted (#9341). Same reattach shape as
/// [videoEventServiceProvider]'s tracker listener.

final class FeedUnavailabilityGateProvider
    extends
        $FunctionalProvider<
          FeedUnavailabilityGate,
          FeedUnavailabilityGate,
          FeedUnavailabilityGate
        >
    with $Provider<FeedUnavailabilityGate> {
  /// Stable gate over [videoEventServiceProvider], [brokenVideoTrackerProvider]
  /// and [deadMediaFeedGuardProvider] for BLoCs that outlive the widget that
  /// created them.
  ///
  /// Never rebuilds: it only listens. Each per-identity dependency is attached
  /// as it resolves and re-attached after an auth transition, so a bound method
  /// captured once in `BlocProvider.create` keeps reading the current identity's
  /// state — without the bloc holding a `WidgetRef`, which throws once the
  /// launching screen is unmounted (#9341). Same reattach shape as
  /// [videoEventServiceProvider]'s tracker listener.
  FeedUnavailabilityGateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'feedUnavailabilityGateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$feedUnavailabilityGateHash();

  @$internal
  @override
  $ProviderElement<FeedUnavailabilityGate> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FeedUnavailabilityGate create(Ref ref) {
    return feedUnavailabilityGate(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FeedUnavailabilityGate value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FeedUnavailabilityGate>(value),
    );
  }
}

String _$feedUnavailabilityGateHash() =>
    r'5dab0f84135dd2099e4e496a5a8499d694fa764a';

/// Provider for VideoLocalStorage instance (SQLite-backed)
///
/// Creates a DbVideoLocalStorage for caching video events locally.
/// Used by VideosRepository for cache-first lookups.
///
/// Uses:
/// - NostrEventsDao from databaseProvider (for SQLite storage)

@ProviderFor(videoLocalStorage)
final videoLocalStorageProvider = VideoLocalStorageProvider._();

/// Provider for VideoLocalStorage instance (SQLite-backed)
///
/// Creates a DbVideoLocalStorage for caching video events locally.
/// Used by VideosRepository for cache-first lookups.
///
/// Uses:
/// - NostrEventsDao from databaseProvider (for SQLite storage)

final class VideoLocalStorageProvider
    extends
        $FunctionalProvider<
          VideoLocalStorage,
          VideoLocalStorage,
          VideoLocalStorage
        >
    with $Provider<VideoLocalStorage> {
  /// Provider for VideoLocalStorage instance (SQLite-backed)
  ///
  /// Creates a DbVideoLocalStorage for caching video events locally.
  /// Used by VideosRepository for cache-first lookups.
  ///
  /// Uses:
  /// - NostrEventsDao from databaseProvider (for SQLite storage)
  VideoLocalStorageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videoLocalStorageProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videoLocalStorageHash();

  @$internal
  @override
  $ProviderElement<VideoLocalStorage> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  VideoLocalStorage create(Ref ref) {
    return videoLocalStorage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VideoLocalStorage value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VideoLocalStorage>(value),
    );
  }
}

String _$videoLocalStorageHash() => r'0be44203ec8edf59105a013aae374c07637a3ba0';

/// Provider for VideosRepository instance
///
/// Creates a VideosRepository for loading video feeds with pagination.
/// Works without authentication for public feeds.
///
/// Rebuilds (yielding a fresh in-memory cache) when content filter, aspect
/// ratio, Divine-host, camera-verified, or seen-video filter preferences
/// change. Version and flag-state providers trigger rebuilds because the
/// underlying services are long-lived ChangeNotifiers that keep their identity
/// when preferences change.
///
/// Uses:
/// - NostrClient from nostrServiceProvider (for relay communication)
/// - VideoLocalStorage for cache-first lookups and caching results
/// - ContentBlocklistRepository for filtering blocked/muted users
/// - ContentFilterService for filtering NSFW content based on user preferences
/// - FunnelcakeApiClient for trending/popular video sorting

@ProviderFor(videosRepository)
final videosRepositoryProvider = VideosRepositoryProvider._();

/// Provider for VideosRepository instance
///
/// Creates a VideosRepository for loading video feeds with pagination.
/// Works without authentication for public feeds.
///
/// Rebuilds (yielding a fresh in-memory cache) when content filter, aspect
/// ratio, Divine-host, camera-verified, or seen-video filter preferences
/// change. Version and flag-state providers trigger rebuilds because the
/// underlying services are long-lived ChangeNotifiers that keep their identity
/// when preferences change.
///
/// Uses:
/// - NostrClient from nostrServiceProvider (for relay communication)
/// - VideoLocalStorage for cache-first lookups and caching results
/// - ContentBlocklistRepository for filtering blocked/muted users
/// - ContentFilterService for filtering NSFW content based on user preferences
/// - FunnelcakeApiClient for trending/popular video sorting

final class VideosRepositoryProvider
    extends
        $FunctionalProvider<
          VideosRepository,
          VideosRepository,
          VideosRepository
        >
    with $Provider<VideosRepository> {
  /// Provider for VideosRepository instance
  ///
  /// Creates a VideosRepository for loading video feeds with pagination.
  /// Works without authentication for public feeds.
  ///
  /// Rebuilds (yielding a fresh in-memory cache) when content filter, aspect
  /// ratio, Divine-host, camera-verified, or seen-video filter preferences
  /// change. Version and flag-state providers trigger rebuilds because the
  /// underlying services are long-lived ChangeNotifiers that keep their identity
  /// when preferences change.
  ///
  /// Uses:
  /// - NostrClient from nostrServiceProvider (for relay communication)
  /// - VideoLocalStorage for cache-first lookups and caching results
  /// - ContentBlocklistRepository for filtering blocked/muted users
  /// - ContentFilterService for filtering NSFW content based on user preferences
  /// - FunnelcakeApiClient for trending/popular video sorting
  VideosRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videosRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videosRepositoryHash();

  @$internal
  @override
  $ProviderElement<VideosRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  VideosRepository create(Ref ref) {
    return videosRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VideosRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VideosRepository>(value),
    );
  }
}

String _$videosRepositoryHash() => r'6b83b50203b5fa64a12ff903c964831032b9148f';

/// Provider for LikesRepository instance
///
/// Always returns an instance, signed in or out. "Authenticated" is three
/// different questions here, and this provider answers them with three
/// different signals — compare [NostrSessionPhase] for the app-wide readiness
/// vocabulary.
///
/// - **Auth identity cached** — `AuthService.currentPublicKeyHex`. This is wider
///   than `NostrSessionPhase.identityKnown` because it can fall back to the key
///   container or profile. It decides *only* whether `DbLikesLocalStorage` is
///   attached. Without it likes still publish and stream, but nothing persists
///   across a restart.
/// - **Key resolved** — `NostrClient.resolvePublicKey()`, a *different* cache
///   that retries the signer at call time. Decides whether an author-scoped
///   relay query runs at all. When it yields null the repository logs and
///   keeps local state rather than filtering on an empty author (#6813).
/// - **Signer capable** — `AuthService.canPublishNostrWritesNow`, sampled per
///   call in `isOnline` below because no stream carries it. Decides whether a
///   write publishes now or queues through `PendingActionService`. This is a
///   *relay-bound* use of that predicate; `state_management.md` documents only
///   the relay-free NIP-98 one.
///
/// Rebuilt whenever `NostrService` swaps its client — sign-in, sign-out,
/// account switch, and an offline-restored session whose identity can sign
/// again — which disposes the old instance and re-runs `initialize()` on the
/// new client. The `nostrServiceProvider` watch is what carries that last one:
/// the signer upgrade keeps the same `AuthState`. A key never arrives late on
/// one client: every `NostrIdentity` answers `getPublicKey()` with its stored
/// pubkey whatever its RPC state, and the keyless client never has one, so
/// `initialize()` subscribes and syncs with the key on every client that has
/// an identity (#6838). `video_providers_signer_resolution_test` pins both.
///
/// An empty result from `syncUserReactions()` is still not proof of emptiness:
/// a read only some relays answered returns whatever arrived, and
/// `ProfileLikedVideosBloc` renders an empty sync as `success`. The guards are
/// pinned by `likes_repository_test.dart`'s `signer readiness (#6813)` and
/// `initialize` groups. A read no relay answered throws instead, pinned by
/// `likes_repository_short_read_test.dart` (#11182).
///
/// Uses:
/// - NostrClient from nostrServiceProvider (for relay communication)
/// - PersonalReactionsDao from databaseProvider (for local storage)
/// - FunnelcakeApiClient for the "Liked by" list, which resolves the whole
///   addressable coordinate rather than one revision id (#6021)

@ProviderFor(likesRepository)
final likesRepositoryProvider = LikesRepositoryProvider._();

/// Provider for LikesRepository instance
///
/// Always returns an instance, signed in or out. "Authenticated" is three
/// different questions here, and this provider answers them with three
/// different signals — compare [NostrSessionPhase] for the app-wide readiness
/// vocabulary.
///
/// - **Auth identity cached** — `AuthService.currentPublicKeyHex`. This is wider
///   than `NostrSessionPhase.identityKnown` because it can fall back to the key
///   container or profile. It decides *only* whether `DbLikesLocalStorage` is
///   attached. Without it likes still publish and stream, but nothing persists
///   across a restart.
/// - **Key resolved** — `NostrClient.resolvePublicKey()`, a *different* cache
///   that retries the signer at call time. Decides whether an author-scoped
///   relay query runs at all. When it yields null the repository logs and
///   keeps local state rather than filtering on an empty author (#6813).
/// - **Signer capable** — `AuthService.canPublishNostrWritesNow`, sampled per
///   call in `isOnline` below because no stream carries it. Decides whether a
///   write publishes now or queues through `PendingActionService`. This is a
///   *relay-bound* use of that predicate; `state_management.md` documents only
///   the relay-free NIP-98 one.
///
/// Rebuilt whenever `NostrService` swaps its client — sign-in, sign-out,
/// account switch, and an offline-restored session whose identity can sign
/// again — which disposes the old instance and re-runs `initialize()` on the
/// new client. The `nostrServiceProvider` watch is what carries that last one:
/// the signer upgrade keeps the same `AuthState`. A key never arrives late on
/// one client: every `NostrIdentity` answers `getPublicKey()` with its stored
/// pubkey whatever its RPC state, and the keyless client never has one, so
/// `initialize()` subscribes and syncs with the key on every client that has
/// an identity (#6838). `video_providers_signer_resolution_test` pins both.
///
/// An empty result from `syncUserReactions()` is still not proof of emptiness:
/// a read only some relays answered returns whatever arrived, and
/// `ProfileLikedVideosBloc` renders an empty sync as `success`. The guards are
/// pinned by `likes_repository_test.dart`'s `signer readiness (#6813)` and
/// `initialize` groups. A read no relay answered throws instead, pinned by
/// `likes_repository_short_read_test.dart` (#11182).
///
/// Uses:
/// - NostrClient from nostrServiceProvider (for relay communication)
/// - PersonalReactionsDao from databaseProvider (for local storage)
/// - FunnelcakeApiClient for the "Liked by" list, which resolves the whole
///   addressable coordinate rather than one revision id (#6021)

final class LikesRepositoryProvider
    extends
        $FunctionalProvider<LikesRepository, LikesRepository, LikesRepository>
    with $Provider<LikesRepository> {
  /// Provider for LikesRepository instance
  ///
  /// Always returns an instance, signed in or out. "Authenticated" is three
  /// different questions here, and this provider answers them with three
  /// different signals — compare [NostrSessionPhase] for the app-wide readiness
  /// vocabulary.
  ///
  /// - **Auth identity cached** — `AuthService.currentPublicKeyHex`. This is wider
  ///   than `NostrSessionPhase.identityKnown` because it can fall back to the key
  ///   container or profile. It decides *only* whether `DbLikesLocalStorage` is
  ///   attached. Without it likes still publish and stream, but nothing persists
  ///   across a restart.
  /// - **Key resolved** — `NostrClient.resolvePublicKey()`, a *different* cache
  ///   that retries the signer at call time. Decides whether an author-scoped
  ///   relay query runs at all. When it yields null the repository logs and
  ///   keeps local state rather than filtering on an empty author (#6813).
  /// - **Signer capable** — `AuthService.canPublishNostrWritesNow`, sampled per
  ///   call in `isOnline` below because no stream carries it. Decides whether a
  ///   write publishes now or queues through `PendingActionService`. This is a
  ///   *relay-bound* use of that predicate; `state_management.md` documents only
  ///   the relay-free NIP-98 one.
  ///
  /// Rebuilt whenever `NostrService` swaps its client — sign-in, sign-out,
  /// account switch, and an offline-restored session whose identity can sign
  /// again — which disposes the old instance and re-runs `initialize()` on the
  /// new client. The `nostrServiceProvider` watch is what carries that last one:
  /// the signer upgrade keeps the same `AuthState`. A key never arrives late on
  /// one client: every `NostrIdentity` answers `getPublicKey()` with its stored
  /// pubkey whatever its RPC state, and the keyless client never has one, so
  /// `initialize()` subscribes and syncs with the key on every client that has
  /// an identity (#6838). `video_providers_signer_resolution_test` pins both.
  ///
  /// An empty result from `syncUserReactions()` is still not proof of emptiness:
  /// a read only some relays answered returns whatever arrived, and
  /// `ProfileLikedVideosBloc` renders an empty sync as `success`. The guards are
  /// pinned by `likes_repository_test.dart`'s `signer readiness (#6813)` and
  /// `initialize` groups. A read no relay answered throws instead, pinned by
  /// `likes_repository_short_read_test.dart` (#11182).
  ///
  /// Uses:
  /// - NostrClient from nostrServiceProvider (for relay communication)
  /// - PersonalReactionsDao from databaseProvider (for local storage)
  /// - FunnelcakeApiClient for the "Liked by" list, which resolves the whole
  ///   addressable coordinate rather than one revision id (#6021)
  LikesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'likesRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$likesRepositoryHash();

  @$internal
  @override
  $ProviderElement<LikesRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LikesRepository create(Ref ref) {
    return likesRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LikesRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LikesRepository>(value),
    );
  }
}

String _$likesRepositoryHash() => r'bb278266c3a77cbaeddb6ab6a494fddafff6f197';
