// ABOUTME: Builds the visible page region around a flying video tile.
// ABOUTME: Owns the native path operations used by the page reveal clipper.

import 'dart:typed_data';
import 'dart:ui';

/// Reveals the page around its viewport and inside the bounded flight.
/// A closed flight gate reveals the entire page.
Path videoTilePageRevealPath({
  required Size size,
  required RRect page,
  required RRect? flight,
  required RRect bounds,
  required bool gateIsOpen,
}) {
  // Paths store 32-bit coordinates, so finite doubles can still overflow.
  if (!_finitePathValues([size.width, size.height]) || size.isEmpty) {
    return Path();
  }
  final fullPage = Path()..addRect(Offset.zero & size);
  if (!gateIsOpen) return fullPage;
  if (!_finiteRRect(page) ||
      (flight != null && (!_finiteRRect(flight) || !_finiteRRect(bounds)))) {
    return fullPage;
  }
  try {
    final around = Path.combine(
      PathOperation.difference,
      fullPage,
      Path()..addRRect(page),
    );
    if (flight == null) return around;
    return Path.combine(
      PathOperation.union,
      around,
      Path.combine(
        PathOperation.intersect,
        Path()..addRRect(flight),
        Path()..addRRect(bounds),
      ),
    );
    // Path.combine uses StateError for recoverable native geometry rejection.
    // ignore: avoid_catching_errors
  } on StateError {
    // Native path operations can reject even finite, degenerate geometry.
    // Reveal the live page rather than failing a decorative transition.
    return fullPage;
  }
}

bool _finitePathValues(List<double> values) =>
    Float32List.fromList(values).every((value) => value.isFinite);

// RRect.isFinite checks only the edges, while paths also consume the radii.
bool _finiteRRect(RRect rect) => _finitePathValues([
  rect.left,
  rect.top,
  rect.right,
  rect.bottom,
  rect.tlRadiusX,
  rect.tlRadiusY,
  rect.trRadiusX,
  rect.trRadiusY,
  rect.brRadiusX,
  rect.brRadiusY,
  rect.blRadiusX,
  rect.blRadiusY,
]);
