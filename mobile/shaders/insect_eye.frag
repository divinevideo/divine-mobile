// The insect eye effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `InsectEyeVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture as a fly sees
// it, through many small hexagonal lenses, each showing its own small view of
// what lies around it.
//
// Each lens samples the picture from its own middle outwards, further than it
// covers and further still towards its rim, so it bulges and overlaps what its
// neighbours show. Dark seams run between the lenses, a small light sits on
// each, and the picture darkens towards its corners.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far each lens looks and how strongly the seams show, 0 to 1.
uniform float uIntensity;

// How large the lenses are, as a share of the default.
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
  float k = uIntensity;
  float size = 0.17 * s * uScale;
  vec2 c = 0.5 * uSize;
  // The nearer of two grids of middles makes the facets hexagons.
  vec2 step2 = vec2(1.0, 1.7320508) * size;
  vec2 q = p - c;
  vec2 a = q - step2 * floor(q / step2 + 0.5);
  vec2 b = q - step2 * (floor(q / step2) + 0.5);
  vec2 g = dot(a, a) < dot(b, b) ? a : b;
  vec2 m = abs(g) / (0.5 * size);
  float e = max(m.x, 0.5 * m.x + 0.8660254 * m.y);
  float bulge = dot(g, g) / (size * size);
  // Each facet looks from its own place and sees far more than it covers.
  vec2 seen = p - g + g * (2.6 + 2.4 * bulge);
  vec3 color = tap(mix(p, seen, k));
  float pixel = 2.0 / size;
  float seam = smoothstep(0.955 - pixel, 0.975, e);
  color *= 1.0 - k * 0.4 * smoothstep(0.6, 1.0, e);
  vec2 shine = g / size - vec2(-0.17, 0.2);
  color += k * 0.28 * exp(-dot(shine, shine) / 0.008);
  color = mix(color, vec3(0.03, 0.02, 0.035), k * 0.92 * seam);
  float far = dot(q, q) / dot(c, c);
  color *= 1.0 - k * 0.35 * far;
  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
