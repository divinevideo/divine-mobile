// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'curation_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provider for FunnelcakeApiClient (typed client for Funnelcake REST API)

@ProviderFor(funnelcakeApiClient)
final funnelcakeApiClientProvider = FunnelcakeApiClientProvider._();

/// Provider for FunnelcakeApiClient (typed client for Funnelcake REST API)

final class FunnelcakeApiClientProvider
    extends
        $FunctionalProvider<
          FunnelcakeApiClient,
          FunnelcakeApiClient,
          FunnelcakeApiClient
        >
    with $Provider<FunnelcakeApiClient> {
  /// Provider for FunnelcakeApiClient (typed client for Funnelcake REST API)
  FunnelcakeApiClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'funnelcakeApiClientProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$funnelcakeApiClientHash();

  @$internal
  @override
  $ProviderElement<FunnelcakeApiClient> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FunnelcakeApiClient create(Ref ref) {
    return funnelcakeApiClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FunnelcakeApiClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FunnelcakeApiClient>(value),
    );
  }
}

String _$funnelcakeApiClientHash() =>
    r'11ed027fa4affdbe56921081b3fe89654cd4d887';

/// Single source of truth for Funnelcake REST API availability.
///
/// Uses capability detection - actually probes the API to verify it works.
/// Re-checks when the environment's API client changes.
///
/// All feed providers should watch this instead of checking
/// `client.isAvailable` directly.

@ProviderFor(FunnelcakeAvailable)
final funnelcakeAvailableProvider = FunnelcakeAvailableProvider._();

/// Single source of truth for Funnelcake REST API availability.
///
/// Uses capability detection - actually probes the API to verify it works.
/// Re-checks when the environment's API client changes.
///
/// All feed providers should watch this instead of checking
/// `client.isAvailable` directly.
final class FunnelcakeAvailableProvider
    extends $AsyncNotifierProvider<FunnelcakeAvailable, bool> {
  /// Single source of truth for Funnelcake REST API availability.
  ///
  /// Uses capability detection - actually probes the API to verify it works.
  /// Re-checks when the environment's API client changes.
  ///
  /// All feed providers should watch this instead of checking
  /// `client.isAvailable` directly.
  FunnelcakeAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'funnelcakeAvailableProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$funnelcakeAvailableHash();

  @$internal
  @override
  FunnelcakeAvailable create() => FunnelcakeAvailable();
}

String _$funnelcakeAvailableHash() =>
    r'651c74fcb36f7810c2113cbd43fdd03a8da6e535';

/// Single source of truth for Funnelcake REST API availability.
///
/// Uses capability detection - actually probes the API to verify it works.
/// Re-checks when the environment's API client changes.
///
/// All feed providers should watch this instead of checking
/// `client.isAvailable` directly.

abstract class _$FunnelcakeAvailable extends $AsyncNotifier<bool> {
  FutureOr<bool> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<bool>, bool>,
              AsyncValue<bool>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Provider for analytics-based trending videos with cursor pagination

@ProviderFor(AnalyticsTrending)
final analyticsTrendingProvider = AnalyticsTrendingProvider._();

/// Provider for analytics-based trending videos with cursor pagination
final class AnalyticsTrendingProvider
    extends $NotifierProvider<AnalyticsTrending, List<VideoEvent>> {
  /// Provider for analytics-based trending videos with cursor pagination
  AnalyticsTrendingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsTrendingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsTrendingHash();

  @$internal
  @override
  AnalyticsTrending create() => AnalyticsTrending();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<VideoEvent> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<VideoEvent>>(value),
    );
  }
}

String _$analyticsTrendingHash() => r'5f350bca12baa278295901c155736d8bf63a8822';

/// Provider for analytics-based trending videos with cursor pagination

abstract class _$AnalyticsTrending extends $Notifier<List<VideoEvent>> {
  List<VideoEvent> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<VideoEvent>, List<VideoEvent>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<VideoEvent>, List<VideoEvent>>,
              List<VideoEvent>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Provider for analytics-based popular videos

@ProviderFor(AnalyticsPopular)
final analyticsPopularProvider = AnalyticsPopularProvider._();

/// Provider for analytics-based popular videos
final class AnalyticsPopularProvider
    extends $NotifierProvider<AnalyticsPopular, List<VideoEvent>> {
  /// Provider for analytics-based popular videos
  AnalyticsPopularProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'analyticsPopularProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$analyticsPopularHash();

  @$internal
  @override
  AnalyticsPopular create() => AnalyticsPopular();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<VideoEvent> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<VideoEvent>>(value),
    );
  }
}

String _$analyticsPopularHash() => r'0b9ba30c3115d2a1df6e7e33c39f3fd4f9af428c';

/// Provider for analytics-based popular videos

abstract class _$AnalyticsPopular extends $Notifier<List<VideoEvent>> {
  List<VideoEvent> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<VideoEvent>, List<VideoEvent>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<VideoEvent>, List<VideoEvent>>,
              List<VideoEvent>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Provider for trending hashtags

@ProviderFor(TrendingHashtags)
final trendingHashtagsProvider = TrendingHashtagsProvider._();

/// Provider for trending hashtags
final class TrendingHashtagsProvider
    extends $AsyncNotifierProvider<TrendingHashtags, List<TrendingHashtag>> {
  /// Provider for trending hashtags
  TrendingHashtagsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trendingHashtagsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trendingHashtagsHash();

  @$internal
  @override
  TrendingHashtags create() => TrendingHashtags();
}

String _$trendingHashtagsHash() => r'96670aea8643f2da445e851978b3b78e09863482';

/// Provider for trending hashtags

abstract class _$TrendingHashtags
    extends $AsyncNotifier<List<TrendingHashtag>> {
  FutureOr<List<TrendingHashtag>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<List<TrendingHashtag>>, List<TrendingHashtag>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<TrendingHashtag>>,
                List<TrendingHashtag>
              >,
              AsyncValue<List<TrendingHashtag>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
