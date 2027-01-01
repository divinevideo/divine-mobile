import 'package:equatable/equatable.dart';
import 'package:models/src/video_editor/localized_text.dart';
import 'package:models/src/video_editor/sticker_category.dart';

/// Data model representing a sticker in the video editor.
///
/// A sticker can be loaded from either a network URL or a local asset path.
/// At least one of [networkUrl] or [assetPath] should be provided.
class StickerData extends Equatable {
  /// Creates a new [StickerData] instance.
  const StickerData({
    required this.description,
    required this.tags,
    required this.packData,
    this.networkUrl,
    this.assetPath,
    this.animation,
    this.category,
  });

  /// Creates a [StickerData] from a network URL.
  const factory StickerData.network(
    String url, {
    required LocalizedText description,
    required List<String> tags,
    required StickerPackData packData,
  }) = _NetworkStickerData;

  /// Creates a [StickerData] from a local asset path.
  const factory StickerData.asset(
    String path, {
    required LocalizedText description,
    required List<String> tags,
    required StickerPackData packData,
  }) = _AssetStickerData;

  /// Creates a [StickerData] from a JSON map.
  ///
  /// Expected keys:
  /// - `networkUrl` (String, optional): The URL of a network image.
  /// - `assetPath` (String, optional): The path to a local asset image.
  /// - `animation` (Map, optional): The sticker's moving version, when it
  ///   shows that instead of its still image.
  /// - `description` (String): A human-readable description.
  /// - `tags` (List): Keywords for search functionality.
  /// - `packData` (Map, optional): Sticker pack metadata. Absent in older
  ///   serialized data — falls back to an empty [StickerPackData] so legacy
  ///   JSON remains deserializable.
  factory StickerData.fromJson(Map<String, dynamic> json) {
    return StickerData(
      networkUrl: json['networkUrl'] as String?,
      assetPath: json['assetPath'] as String?,
      animation: StickerAnimation.tryFromJson(json['animation']),
      description: LocalizedText.fromJson(json['description']),
      tags: (json['tags'] as List<dynamic>).cast<String>(),
      packData: json['packData'] != null
          ? StickerPackData.fromJson(json['packData'] as Map<String, dynamic>)
          : const StickerPackData(packId: '', packName: ''),
    );
  }

  /// Builds the timeline strip label for [localeCode]: the localized
  /// [description], optionally suffixed with [packDisplayName].
  ///
  /// [packDisplayName] is supplied by the caller — resolved from app
  /// localizations for bundled packs — rather than read from [packData], so
  /// the displayed pack name follows the active locale instead of the
  /// English pack name baked into the model. An empty [packDisplayName]
  /// yields just the description.
  String layerName(String localeCode, {String packDisplayName = ''}) {
    final localizedDescription = description.resolve(localeCode);
    if (packDisplayName.isEmpty) return localizedDescription;

    return '$localizedDescription ∙ $packDisplayName';
  }

  /// The URL of a network image to display.
  ///
  /// If provided, the sticker image will be fetched from this URL.
  final String? networkUrl;

  /// The path to a local asset image to display.
  ///
  /// If provided, the sticker image will be loaded from the app's assets.
  final String? assetPath;

  /// The moving version this sticker shows, or `null` when it holds still.
  ///
  /// [assetPath] stays the still image, which stands in while the moving one
  /// loads and in versions of the app that cannot play it.
  final StickerAnimation? animation;

  /// Where the sticker picker lists this sticker, or `null` for a sticker that
  /// did not come from the bundled catalog.
  ///
  /// It belongs to the catalog, not to the sticker on a video, so [toJson]
  /// leaves it out: a draft must not hold on to a category that has changed
  /// since.
  final StickerCategory? category;

  /// This sticker holding still: itself without its [animation].
  StickerData get still => animation == null
      ? this
      : StickerData(
          networkUrl: networkUrl,
          assetPath: assetPath,
          category: category,
          description: description,
          tags: tags,
          packData: packData,
        );

  /// A human-readable, localized description of the sticker.
  ///
  /// Used for accessibility and semantic labels (e.g., screen readers) and as
  /// the timeline strip label. Resolve to the active locale with
  /// [LocalizedText.resolve].
  final LocalizedText description;

  /// A list of keywords associated with the sticker.
  ///
  /// Used for search functionality to help users find stickers by
  /// related terms.
  /// For example, a heart sticker might have tags like
  /// `['love', 'heart', 'romantic']`.
  final List<String> tags;

  /// The sticker pack this sticker belongs to.
  final StickerPackData packData;

  /// Creates a copy of this [StickerData] with the given fields
  /// replaced by new values.
  StickerData copyWith({
    String? networkUrl,
    String? assetPath,
    StickerAnimation? animation,
    StickerCategory? category,
    LocalizedText? description,
    List<String>? tags,
    StickerPackData? packData,
  }) {
    return StickerData(
      networkUrl: networkUrl ?? this.networkUrl,
      assetPath: assetPath ?? this.assetPath,
      animation: animation ?? this.animation,
      category: category ?? this.category,
      description: description ?? this.description,
      tags: tags ?? this.tags,
      packData: packData ?? this.packData,
    );
  }

  /// Converts this [StickerData] to a JSON map.
  Map<String, dynamic> toJson() {
    return {
      if (networkUrl != null) 'networkUrl': networkUrl,
      if (assetPath != null) 'assetPath': assetPath,
      if (animation case final animation?) 'animation': animation.toJson(),
      'description': description.toJson(),
      'tags': tags,
      'packData': packData.toJson(),
    };
  }

  @override
  List<Object> get props => [
    ?networkUrl,
    ?assetPath,
    ?animation,
    ?category,
    description,
    tags,
    packData,
  ];
}

/// The moving version of a sticker.
///
/// Holds only its size, not where it is loaded from: that depends on the
/// build, and a saved draft has to keep working when it changes.
class StickerAnimation extends Equatable {
  /// Creates a new [StickerAnimation] instance.
  const StickerAnimation({required this.width, required this.height});

  /// Creates a [StickerAnimation] from a JSON map.
  ///
  /// Expected keys:
  /// - `width` (int): The width of every frame, in pixels.
  /// - `height` (int): The height of every frame, in pixels.
  factory StickerAnimation.fromJson(Map<String, dynamic> json) {
    return tryFromJson(json) ??
        (throw const FormatException('Invalid sticker animation dimensions'));
  }

  /// Reads the optional animation on a sticker from a saved or imported draft.
  /// Each side must fit the 512-pixel canvas used by the animated catalog.
  static StickerAnimation? tryFromJson(Object? json) {
    if (json case {
      'width': final int width,
      'height': final int height,
    } when width > 0 && width <= 512 && height > 0 && height <= 512) {
      return StickerAnimation(width: width, height: height);
    }
    return null;
  }

  /// The width of every frame, in pixels.
  ///
  /// The moving version can need more room than the still image, so its
  /// proportions are its own.
  final int width;

  /// The height of every frame, in pixels.
  final int height;

  /// Converts this [StickerAnimation] to a JSON map.
  Map<String, dynamic> toJson() => {'width': width, 'height': height};

  @override
  List<Object> get props => [width, height];
}

/// Metadata about the sticker pack a [StickerData] belongs to.
///
/// Allows stickers to be grouped and filtered by pack in the picker UI.
class StickerPackData extends Equatable {
  /// Creates a new [StickerPackData] instance.
  const StickerPackData({
    required this.packId,
    required this.packName,
  });

  /// Creates a [StickerPackData] from a JSON map.
  ///
  /// Expected keys:
  /// - `packId` (String): The unique identifier of the sticker pack.
  /// - `packName` (String): The display name of the sticker pack.
  factory StickerPackData.fromJson(Map<String, dynamic> json) {
    return StickerPackData(
      packId: json['packId'] as String,
      packName: json['packName'] as String,
    );
  }

  /// The free Divine Originals, the pack of a catalog sticker that names none.
  ///
  /// The sticker pickers offer any other pack to supporters only.
  static const fallback = StickerPackData(
    packId: 'diVine',
    packName: 'Divine Originals',
  );

  /// The unique identifier of the sticker pack.
  final String packId;

  /// The display name of the sticker pack (e.g. "Holiday", "Reactions").
  final String packName;

  /// Creates a copy of this [StickerPackData] with the given fields
  /// replaced by new values.
  StickerPackData copyWith({
    String? packId,
    String? packName,
  }) {
    return StickerPackData(
      packId: packId ?? this.packId,
      packName: packName ?? this.packName,
    );
  }

  /// Converts this [StickerPackData] to a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'packId': packId,
      'packName': packName,
    };
  }

  @override
  List<Object?> get props => [packId, packName];
}

class _NetworkStickerData extends StickerData {
  const _NetworkStickerData(
    String url, {
    required super.description,
    required super.tags,
    required super.packData,
  }) : super(networkUrl: url);
}

class _AssetStickerData extends StickerData {
  const _AssetStickerData(
    String path, {
    required super.description,
    required super.tags,
    required super.packData,
  }) : super(assetPath: path);
}
