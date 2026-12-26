// The knitted effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `KnittedVideoEffect` on Android,
// iOS and macOS. This is the same shader: the picture as a knitted jumper, a
// stitch of one colour each.
//
// The stitches stand in columns 3.6% of the shorter side wide. Each is a V: its
// rows rise towards both sides of the column, so a pixel's row depends on how
// far it is from the column's middle. A stitch takes the mean colour of its
// place, and its two legs are lit as rounded strands with the twist of the yarn
// across them.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How much of the wool shows, 0 to 1.
uniform float uIntensity;

// How large the stitches are, as a share of the default.
uniform float uScale;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec2 cell = max(vec2(0.036, 0.031) * s * uScale, vec2(5.0));
  float col = floor(p.x / cell.x);
  // How far from the middle of the stitch, whose two legs rise outwards.
  float side = abs(2.0 * (p.x / cell.x - col) - 1.0);
  float y = p.y / cell.y - 0.85 * side;
  float row = floor(y);
  float v = 2.0 * (y - row) - 1.0;
  vec2 o = vec2(col + 0.5, row + 0.95) * cell;
  vec2 e = 0.25 * cell;
  vec3 yarn = 0.25 * (tap(o + e) + tap(o - e) + tap(o + vec2(e.x, -e.y)) + tap(o + vec2(-e.x, e.y)));
  float across = 1.0 - (2.0 * side - 1.0) * (2.0 * side - 1.0);
  float round0 = sqrt(max(1.0 - v * v, 0.0)) * sqrt(sqrt(max(across, 0.0)));
  float fiber = 0.5 + 0.5 * sin(6.2831853 * (1.6 * v + 2.2 * side));
  float light = (0.3 + 0.82 * round0) * (0.86 + 0.14 * fiber) + 0.08 * v * round0;
  vec3 color = mix(tap(p), min(yarn * light + 0.03 * round0, vec3(1.0)), uIntensity);
  fragColor = vec4(color, 1.0);
}
