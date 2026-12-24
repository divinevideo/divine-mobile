// ABOUTME: How many deleted clips the trash holds on this device and how much
// ABOUTME: space emptying it frees, across every account.

import 'package:equatable/equatable.dart';

/// What the clip trash of every account on this device holds.
class ClipTrashUsage extends Equatable {
  /// Creates a trash usage.
  const ClipTrashUsage({
    required this.clipCount,
    required this.bytes,
    this.includesOtherAccounts = false,
  });

  /// An empty trash.
  static const empty = ClipTrashUsage(clipCount: 0, bytes: 0);

  /// Clips in the trash.
  final int clipCount;

  /// Bytes that emptying the trash frees. A file that a draft or a clip
  /// outside the trash still uses is not counted.
  final int bytes;

  /// Whether some of the clips belong to an account other than the current
  /// one.
  final bool includesOtherAccounts;

  @override
  List<Object?> get props => [clipCount, bytes, includesOtherAccounts];
}
