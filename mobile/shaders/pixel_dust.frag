// The pixel dust on a still, for its tile in the video editor's effects picker.
//
// The renderers draw the effect natively, with `PixelDustVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture crumbles into
// square grains from the right, and the wind blows them away.
//
// A ragged front runs down the frame, which noise lets wander. Left of it the
// picture is whole; right of it each cell of a grid falls out once a hash says
// so, all of them within 45% of the shorter side. Four layers of grains fly
// over the gap, each at a pace of its own, in the colours the picture has near
// the front.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far into the picture the front reaches, 0 to 1.
uniform float uIntensity;

// Seconds since the effect started, at the speed set.
uniform float uTime;

// How large the grains are, as a share of the default.
uniform float uScale;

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

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  float t = uTime;
  float grain = max(0.011 * s * uScale, 2.0);
  vec2 id = floor(p / grain);
  vec2 at = (id + 0.5) * grain;
  float reach = 0.45 * s;
  // Where the picture ends: it is whole left of the front and gone reach later.
  float front = uSize.x + 0.05 * s - k * (0.62 * uSize.x + 0.05 * s);
  float ragged = 0.3 * s * k * (noise(vec2(3.0 * at.y / s, 0.35 * t)) - 0.5);
  float gone = (at.x - front - ragged) / reach + 0.35 * (noise(5.0 * at / s + vec2(-0.5 * t, 0.0)) - 0.5) * min(4.0 * k, 1.0);
  float left = step(gone, 0.6 * hash1(id + 7.0));
  vec3 color = mix(tap(p) * 0.06, mix(tap(p), tap(at), clamp(6.0 * gone + 1.0, 0.0, 1.0) * min(4.0 * k, 1.0)), left);
  // The grains blown off it, in four layers, the faster ones the denser.
  for (int j = 0; j < 4; j++) {
    float n = float(j);
    float cell = grain * (2.4 - 0.3 * n);
    vec2 q = p - vec2((0.16 + 0.07 * n) * s * t, 0.035 * s * sin(0.9 * t + 1.7 * n + 4.0 * p.x / s) + 0.02 * n * s * t);
    vec2 cid = floor(q / cell);
    vec3 h = hash3(cid + 53.0 * n);
    vec2 d = abs(q - (cid + 0.25 + 0.5 * h.xy) * cell);
    float beyond = (p.x - front - ragged) / reach;
    float dense = smoothstep(-0.05, 0.25, beyond) * (0.7 - 0.45 * clamp(beyond - 0.3, 0.0, 1.0)) * min(4.0 * k, 1.0);
    float size = 0.5 * grain * (0.95 - 0.35 * clamp(beyond, 0.0, 1.2));
    float dust = (1.0 - step(dense, h.z)) * clamp(size + 0.5 - max(d.x, d.y), 0.0, 1.0);
    color = mix(color, tap(vec2(p.x - (0.55 + 0.45 * h.x) * reach * max(beyond, 0.0), p.y - 0.06 * s * beyond)), dust);
  }
  fragColor = vec4(color, 1.0);
}
