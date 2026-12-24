// The frost on a still, for its tile in the video editor's effects picker.
//
// The renderers draw the effect natively, with `FrostVideoEffect` on Android,
// iOS and macOS. This is the same shader: ice flowers grow over the picture
// from its edges towards the middle, as on a cold window.
//
// The ice is thickest at the edges and ends at a ragged line that moves in as
// it grows. Its feathers lie in the cells of two grids, each turned at random,
// with a spine and barbs that slant off it. Under the ice the picture is
// blurred, bent a little and whitened.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far in the ice reaches, 0 to 1.
uniform float uIntensity;

// How much of it has grown, 0 to 1.
uniform float uGrown;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float hash1(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 3.33);
  return fract((q.x + q.y) * q.z);
}

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

float noise(vec2 x) {
  vec2 i = floor(x);
  vec2 f = fract(x);
  vec2 w = f * f * (3.0 - 2.0 * f);
  float a = hash1(i);
  float b = hash1(i + vec2(1.0, 0.0));
  float c = hash1(i + vec2(0.0, 1.0));
  float d = hash1(i + vec2(1.0, 1.0));
  return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
}

// How strongly a feather of ice shows at x, 0 to 1: a spine across each cell
// of the unit grid, turned at random, with barbs that slant off it.
float feathers(vec2 x) {
  vec2 id = floor(x);
  float ice = 0.0;
  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      vec2 g = id + vec2(float(i), float(j));
      vec3 h = hash3(g);
      vec2 d = x - g - 0.2 - 0.6 * h.xy;
      float a = 6.2831853 * h.z;
      d = vec2(d.x * cos(a) + d.y * sin(a), d.y * cos(a) - d.x * sin(a));
      float along = 1.0 - smoothstep(0.35, 1.0, length(d));
      float spine = exp(-abs(d.y) / 0.022);
      float barb = abs(fract(7.0 * (d.x - 0.9 * abs(d.y))) - 0.5);
      float comb = (1.0 - smoothstep(0.06, 0.24, barb)) * exp(-abs(d.y) / 0.2);
      ice = max(ice, along * max(spine, 0.75 * comb));
    }
  }
  return ice;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  vec2 x = p / s;
  // How far in from the edges the pixel lies, round where two of them meet.
  vec2 low = exp(-x / 0.12);
  vec2 high = exp(-(uSize - p) / (0.12 * s));
  float in0 = -0.12 * log(low.x + low.y + high.x + high.y);
  float ragged = 0.17 * (noise(4.0 * x) - 0.5) + 0.07 * (noise(13.0 * x + 5.0) - 0.5);
  // How thick the ice is here: whole at the edge, none past where it has grown.
  float thick = smoothstep(0.0, 0.22, 0.5 * k * uGrown - in0 + ragged) * min(5.0 * k * uGrown, 1.0);
  vec2 bent = x + 0.05 * vec2(noise(6.0 * x + 3.0), noise(6.0 * x + 19.0));
  float ice = max(feathers(3.6 * bent), 0.8 * feathers(8.5 * bent + 7.0));
  float grit = noise(p / max(0.006 * s, 1.5));
  vec2 slip = 0.03 * s * thick * vec2(noise(28.0 * x) - 0.5, noise(28.0 * x + 40.0) - 0.5);
  vec3 seen = tap(p + slip);
  vec3 haze = 0.25 * (tap(p + slip + vec2(0.018, 0.0) * s * thick) + tap(p + slip - vec2(0.018, 0.0) * s * thick) + tap(p + slip + vec2(0.0, 0.018) * s * thick) + tap(p + slip - vec2(0.0, 0.018) * s * thick));
  float white = thick * (0.3 + 0.55 * ice + 0.12 * grit);
  vec3 color = mix(mix(seen, haze, thick), vec3(0.88, 0.95, 1.0), clamp(white, 0.0, 0.92));
  fragColor = vec4(color, 1.0);
}
