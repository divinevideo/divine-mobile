// The mirror lake on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `MirrorLakeVideoEffect` on
// Android, iOS and macOS. This is the same shader: the lower part of the
// picture is a lake that mirrors the rest of it.
//
// Below the shore the picture is shown upside down, stretched if there is more
// water than picture above it. Two layers of noise, which look larger the
// nearer the water is, move the reflection and glint on the waves. The water is
// a little darker and bluer than what it mirrors, darkest along the shore.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How rough the water is, 0 (no lake at all) to 1.
uniform float uIntensity;

// Seconds since the effect started, at the speed set.
uniform float uTime;

// How high the water stands, as a share of the height.
uniform float uLevel;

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

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  float t = uTime;
  float shore = uLevel * uSize.y;
  float under = shore - p.y;
  vec3 base = tap(p);
  // How near the water lies, 0 at the far shore, and its waves, which look
  // larger and further apart the nearer they are.
  float near = clamp(under / max(shore, 1.0), 0.0, 1.0);
  float far = 1.0 / (0.12 + near);
  vec2 w = vec2(p.x / s * (0.6 + 0.5 * far), 3.2 * far);
  float wave = noise(vec2(3.0 * w.x + 0.3 * t, 4.0 * w.y + 1.3 * t)) + 0.5 * noise(vec2(7.0 * w.x - 0.4 * t, 9.0 * w.y + 1.9 * t)) - 0.75;
  float swell = (0.012 + 0.075 * near) * s * k;
  vec2 q = vec2(p.x + 0.55 * swell * wave, shore + under * min((uSize.y - shore - 0.065 * s * k) / max(shore, 1.0), 1.0) + swell * wave);
  q.y = max(q.y, shore);
  vec3 water = tap(q) * vec3(0.66, 0.8, 0.86) + vec3(0.0, 0.02, 0.035);
  water += 0.2 * smoothstep(0.32, 0.62, wave) * (0.35 + 0.65 * near) * (0.3 + water);
  water *= 1.0 - 0.35 * exp(-max(under, 0.0) / (0.012 * s));
  float wet = clamp(under + 0.5, 0.0, 1.0) * min(3.0 * k, 1.0);
  vec3 color = mix(base, min(water, vec3(1.0)), wet);
  fragColor = vec4(color, 1.0);
}
