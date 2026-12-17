// ABOUTME: Which kind of list the Explore Lists gallery shows: people or
// ABOUTME: videos. Lives above the discovery cubit, so a reload keeps it.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/models/lists_gallery_kind.dart';

export 'package:openvine/models/lists_gallery_kind.dart';

/// Holds the kind of list chosen in the Explore Lists gallery.
///
/// Separate from `ListsDiscoveryCubit` because that one is rebuilt when a
/// block, an account or a filter changes, and the choice must outlive it.
class ListsGalleryKindCubit extends Cubit<ListsGalleryKind> {
  /// Starts on [initialKind].
  ListsGalleryKindCubit({required ListsGalleryKind initialKind})
    : super(initialKind);

  /// Shows the lists of [kind].
  void select(ListsGalleryKind kind) => emit(kind);
}
