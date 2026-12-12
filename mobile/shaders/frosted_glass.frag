// The frosted glass effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `FrostedGlassVideoEffect` on
// Android, iOS and macOS. This is the same shader: each pixel averages eight
// reads of the picture, each scattered up to 3% of the shorter side away, in
// a direction and by a distance a fixed hash picks, so detail breaks up into
// a soft, grainy haze. The haze is lifted towards white, washed out a little
// and given the glass's own faint sparkle. Reads past an edge are mirrored
// back.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. The hash runs on a
// grid 540 cells across the shorter side, so the pane looks the same at any
// size, and nothing in it moves; each read shifts the grid by a different
// fraction of a cell, so the cells never show as blocks.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How strongly the picture is frosted, 0 to 1.
uniform float uIntensity;

// How far the glass scatters the picture, as a share of the default.
uniform float uFrost;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec2 g = p * (540.0 / s);
  float reach = 0.03 * uFrost * uIntensity * s;
  vec3 sum = vec3(0.0);
  float sparkle = 0.0;
  for (int i = 0; i < 8; i++) {
    float k = float(i);
    vec2 cell = floor(g + fract(k * vec2(0.7548777, 0.5698403)));
    vec3 h = hash3(cell + k * vec2(61.37, 37.61));
    float a = 6.2831853 * h.x;
    vec2 q = abs(p + reach * h.y * vec2(cos(a), sin(a)));
    sum += tap(uSize - abs(uSize - q));
    sparkle += h.z;
  }
  vec3 color = sum / 8.0;
  float luma = dot(color, vec3(0.299, 0.587, 0.114));
  color = mix(color, vec3(luma), 0.3 * uIntensity);
  color += (1.0 - color) * 0.14 * uIntensity;
  color += 0.1 * uIntensity * (sparkle / 8.0 - 0.5);
  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
