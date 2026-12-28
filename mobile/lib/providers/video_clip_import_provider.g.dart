// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'video_clip_import_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Share and info sheets only need the published-video import operations.

@ProviderFor(publishedClipRepository)
final publishedClipRepositoryProvider = PublishedClipRepositoryProvider._();

/// Share and info sheets only need the published-video import operations.

final class PublishedClipRepositoryProvider
    extends
        $FunctionalProvider<
          PublishedClipRepository,
          PublishedClipRepository,
          PublishedClipRepository
        >
    with $Provider<PublishedClipRepository> {
  /// Share and info sheets only need the published-video import operations.
  PublishedClipRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'publishedClipRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$publishedClipRepositoryHash();

  @$internal
  @override
  $ProviderElement<PublishedClipRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PublishedClipRepository create(Ref ref) {
    return publishedClipRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PublishedClipRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PublishedClipRepository>(value),
    );
  }
}

String _$publishedClipRepositoryHash() =>
    r'674a75a2f4d2797cb78c27f72c9578c8ff3c3b31';

@ProviderFor(videoClipImportService)
final videoClipImportServiceProvider = VideoClipImportServiceProvider._();

final class VideoClipImportServiceProvider
    extends
        $FunctionalProvider<
          VideoClipImportService,
          VideoClipImportService,
          VideoClipImportService
        >
    with $Provider<VideoClipImportService> {
  VideoClipImportServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'videoClipImportServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$videoClipImportServiceHash();

  @$internal
  @override
  $ProviderElement<VideoClipImportService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  VideoClipImportService create(Ref ref) {
    return videoClipImportService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VideoClipImportService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VideoClipImportService>(value),
    );
  }
}

String _$videoClipImportServiceHash() =>
    r'1767bab13735b792f244e6234da011782207b485';
