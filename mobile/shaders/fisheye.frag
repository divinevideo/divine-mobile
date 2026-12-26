// The fisheye and pinch effects on a still, for their tiles in the video
// editor's effects picker.
//
// The renderers draw the effects natively, with `FisheyeVideoEffect` on
// Android, iOS and macOS. This is the same mapping: Core Image's
// CIBumpDistortion around the centre, the frame's middle unless the settings
// move it, with the radius at half the diagonal times the size set. Every
// pixel samples the picture
//
//   source = centre + offset * (1 - scale * (1 - smoothstep(0, 1, t)))
//
// where t is the pixel's distance from the centre over the radius. The
// fisheye's scale is positive, so each pixel samples closer to the centre and
// the middle bulges out; the pinch's is negative, so each samples further out
// and the middle is pulled in. A pinch can read past the frame's edges, where
// the picture is mirrored back in; the fisheye never does.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// CIBumpDistortion's scale: 0 leaves the picture as it is, above 0 bulges
// the middle out and below 0 pulls it in.
uniform float uScale;

// Where the bulge sits, as shares of the width from the left and of the
// height from the top.
uniform vec2 uCenter;

// The radius, as a share of half the diagonal.
uniform float uRadius;

uniform sampler2D uTexture;

out vec4 fragColor;

void main() {
  vec2 center = uCenter * uSize;
  vec2 offset = FlutterFragCoord().xy - center;
  float t = length(offset) / (uRadius * length(0.5 * uSize));
  float pull = 1.0 - uScale * (1.0 - smoothstep(0.0, 1.0, t));
  vec2 q = center + offset * pull;
  q = uSize - abs(uSize - abs(q));
  fragColor = texture(uTexture, q / uSize);
}
