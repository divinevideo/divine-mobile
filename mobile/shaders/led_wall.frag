// The LED wall effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `LedWallVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture as round
// glowing lights on a dark grid, as on a stadium screen. Each square cell is
// lit with the mean of four taps around its centre, a little brighter than
// the picture; a light is hottest in its middle and glows faintly past its
// rim, and an unlit one still shows as a dim lens.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side and `cell` one light's cell, in texture pixels; `d` is the distance
// from the cell's centre in cells.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the picture turns into the wall, 0 to 1.
uniform float uIntensity;

// How large the lights are, as a share of the default.
uniform float uDot;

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
  float cell = max(3.0, s / 64.0 * uDot);
  vec2 index = floor(p / cell);
  vec2 centre = (index + 0.5) * cell;
  float q = 0.25 * cell;
  vec3 color = tap(p);
  vec3 block = 0.25 * (tap(centre + vec2(-q, -q)) + tap(centre + vec2(q, -q)) +
    tap(centre + vec2(-q, q)) + tap(centre + vec2(q, q)));
  vec3 led = clamp(1.2 * block - 0.02, 0.0, 1.0);
  float d = length(p - centre) / cell;
  float lens = clamp((0.38 - d) * cell + 0.5, 0.0, 1.0);
  float hot = 1.0 + 0.3 * (1.0 - smoothstep(0.0, 0.38, d));
  float halo = 0.35 * (1.0 - smoothstep(0.3, 0.7, d));
  vec3 wall = vec3(0.012, 0.012, 0.016) + lens * (0.05 + led * hot) + (1.0 - lens) * halo * led;
  fragColor = vec4(mix(color, clamp(wall, 0.0, 1.0), uIntensity), 1.0);
}
