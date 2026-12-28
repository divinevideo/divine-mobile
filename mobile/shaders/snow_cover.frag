// The snow cover on a still, for its tile in the video editor's effects picker.
//
// The renderers draw the effect natively, with `SnowCoverVideoEffect` on
// Android, iOS and macOS. This is the same shader: it snows, and the snow stays
// on the ground and grows up from the bottom of the picture as the effect
// goes on.
//
// The drift is `uGrown` of its full height, with a line of soft mounds, `top`,
// and two more in front of it that lie lower and lighter. Each is lit from the
// top left by its slope, turns blue towards its foot and glitters. The flakes
// fall in four layers, one to a cell at most, from small and slow to large and
// soft; the far ones fall behind the drift, the near ones in front of it.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How much it snows, and how high the snow comes to lie, 0 to 1.
uniform float uIntensity;

// Seconds since the effect started, at the speed set.
uniform float uTime;

// How far the snow on the ground has grown, 0 to 1.
uniform float uGrown;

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

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash3(i).x, hash3(i + vec2(1.0, 0.0)).x, f.x), mix(hash3(i + vec2(0.0, 1.0)).x, hash3(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

// How high the drift n lies at x, both in shorter sides, `up` of its full
// height.
float drift(float x, float n, float up) {
  float mounds = 0.6 * noise(vec2(2.3 * x + 7.3 * n, 3.0 * n)) + 0.4 * noise(vec2(5.2 * x + 3.1 * n, 9.0 + n));
  float lean = n < 0.5 ? 0.1 * (x - 0.5) * (x - 0.5) * 4.0 : 0.0;
  return up * ((0.42 - 0.12 * n) * (0.62 + 0.62 * mounds) + lean) - 0.02 * (1.0 - min(8.0 * up, 1.0));
}

// The flakes of the layer l over color at x, after t seconds, `much` of them.
vec3 flakes(vec3 color, vec2 x, float l, float t, float much) {
  float cell = 0.075 + 0.055 * l;
  vec2 g = vec2(x.x + 0.03 * sin(0.7 * t + 1.9 * l + 3.0 * x.y), x.y + (0.13 + 0.075 * l) * t) / cell + 5.3 * l;
  vec2 id = floor(g);
  vec3 h = hash3(id + 17.0 * l + 2.0);
  vec2 d = (fract(g) - 0.28 - 0.44 * h.xy) * cell;
  d.x += 0.12 * cell * sin(1.3 * t + 6.28 * h.z);
  float size = (0.0036 + 0.0024 * l + 0.0012 * l * l) * (0.6 + 0.8 * h.y);
  float soft = l > 2.5 ? 0.1 : 0.35;
  float flake = 1.0 - smoothstep(soft, 1.0, length(d) / size);
  return mix(color, vec3(0.97, 0.985, 1.0), (0.92 - 0.12 * l) * flake * step(h.z, 0.85 * much));
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec2 x = p / s;
  vec3 plain = tap(p);
  vec3 color = plain;
  // Cold light, more so close to the snow.
  float grey = dot(plain, vec3(0.299, 0.587, 0.114));
  color = mix(color, mix(color, vec3(grey), 0.35) * vec3(0.92, 0.98, 1.08), uIntensity);
  float up = uGrown * uIntensity;
  float white = drift(x.x, 0.0, up);
  color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - vec3(0.5, 0.6, 0.75) * 0.5 * uIntensity * uGrown * exp(-max(x.y - white, 0.0) / 0.16));
  color = flakes(color, x, 0.0, uTime, uIntensity);
  color = flakes(color, x, 1.0, uTime, uIntensity);
  for (int i = 0; i < 3; i++) {
    float n = float(i);
    float top = drift(x.x, n, up);
    float slope = (drift(x.x + 0.012, n, up) - drift(x.x - 0.012, n, up)) / 0.024;
    float in0 = top - x.y;
    float lumps = noise(vec2(9.0 * x.x, 15.0 * x.y) + 5.0 * n);
    vec3 snow = mix(vec3(0.7, 0.8, 0.94), vec3(0.985, 0.992, 1.0), clamp(0.74 + 0.5 * slope - 1.5 * in0 + 0.09 * n + 0.22 * (lumps - 0.5), 0.0, 1.0));
    snow += 0.09 * exp(-max(in0, 0.0) / 0.011);
    // Crystals that catch the light.
    vec2 g = p / max(0.0065 * s, 1.5);
    vec3 h = hash3(floor(g) + 31.0 * n);
    snow += step(0.965, h.x) * (0.18 + 0.16 * sin(2.2 * uTime + 40.0 * h.y)) * exp(-9.0 * dot(fract(g) - 0.5, fract(g) - 0.5));
    snow += 0.035 * (noise(p / (0.004 * s)) - 0.5);
    color = mix(color, clamp(snow, 0.0, 1.0), smoothstep(-0.003, 0.004, in0) * min(12.0 * uGrown * uIntensity, 1.0));
  }
  color = flakes(color, x, 2.0, uTime, uIntensity);
  color = flakes(color, x, 3.0, uTime, uIntensity);
  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
