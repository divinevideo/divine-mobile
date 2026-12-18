// ABOUTME: Shows a picture of a take through the look it was recorded with,
// ABOUTME: since the take's file and thumbnail hold the raw camera picture.

import 'package:flutter/widgets.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';

/// Shows [child], a picture of a take, through the take's [look]: its
/// filter, contrast and saturation, the way the viewfinder showed them and
/// the editor applies them. The take's file and thumbnail hold the raw camera
/// picture, so without this a filtered take looks unfiltered.
class CaptureLookFiltered extends StatelessWidget {
  const CaptureLookFiltered({
    required this.look,
    required this.child,
    super.key,
  });

  final CaptureLook? look;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final matrix = look?.previewMatrix;
    if (matrix == null) return child;
    return ColorFiltered(colorFilter: ColorFilter.matrix(matrix), child: child);
  }
}
