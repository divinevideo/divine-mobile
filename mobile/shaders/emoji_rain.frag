// The emoji rain on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `EmojiRainVideoEffect` on
// Android, iOS and macOS. This is the same shader: three layers of grid cells
// move with time, as the particles' do, and each cell holds at most one emoji,
// placed by a hash of the cell, swaying and rocking as it falls or floats up.
// The emoji is the picture the editor drew of it once, so every renderer
// draws the same one; four bilinear taps a pixel keep it smooth when it is
// drawn smaller than its picture.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. Sizes within a cell
// are in cells; `s` is the shorter side.
//
// The hash is Dave Hoskins' "hash without sine" with 3.33 in place of its
// 33.33, as the particles'.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How many of the cells hold an emoji, 0 to 1.
uniform float uIntensity;

// Seconds since the effect started.
uniform float uTime;

// How large the emoji are, as a share of the default.
uniform float uScale;

// How fast they fall or rise, as a share of the default.
uniform float uSpeed;

// How hard the wind blows them sideways: -1 to the left, 1 to the right, a
// third of the shorter side a second at most.
uniform float uWind;

// 1 for the emoji to fall, -1 for them to float up.
uniform float uDirection;

// How far the emoji show as the effect fades in and out, 0 to 1.
uniform float uFade;

uniform sampler2D uTexture;

// The emoji's picture: square, its first row its top, its colours
// premultiplied by its alpha, read with bilinear filtering.
uniform sampler2D uEmoji;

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

vec2 turn(vec2 d, float angle) {
  float c = cos(angle);
  float n = sin(angle);
  return vec2(c * d.x + n * d.y, c * d.y - n * d.x);
}

// The emoji's picture at u, from 0 to 1 across it with y up, transparent
// outside it.
vec4 emojiAt(vec2 u) {
  if (u.x < 0.0 || u.x > 1.0 || u.y < 0.0 || u.y > 1.0) return vec4(0.0);
  return texture(uEmoji, vec2(u.x, 1.0 - u.y));
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float t = uTime;
  vec3 color = tap(p);
  float drift = 0.3 * uWind;
  float rise = (uDirection < 0.0 ? 0.09 : -0.16) * uSpeed;
  for (int k = 0; k < 3; k++) {
    float depth = 0.55 + 0.225 * float(k);
    float cell = s * 0.32 * uScale * depth;
    vec2 q = (p - vec2(drift * depth * t * s, rise * depth * t * s)) / cell + vec2(0.37 * float(k), 0.0);
    vec2 id = floor(q) + vec2(131.0, 71.0) * float(k);
    vec3 h = hash3(id);
    if (h.z >= 0.5 * uIntensity) continue;
    vec3 g = hash3(id + 17.0);
    vec2 d = fract(q) - (0.25 + 0.5 * h.xy);
    d.x -= 0.08 * sin(t * (0.6 + 0.6 * g.x) + 6.2832 * g.y);
    float radius = 0.09 + 0.03 * g.z;
    vec2 u = turn(d, 0.35 * sin(t * (0.8 + 0.8 * g.x) + 6.2832 * h.y)) / (2.0 * radius) + 0.5;
    float pixel = 0.25 / (2.0 * radius * cell);
    vec4 e = 0.25 * (emojiAt(u + vec2(-pixel, -pixel)) + emojiAt(u + vec2(pixel, -pixel)) +
      emojiAt(u + vec2(-pixel, pixel)) + emojiAt(u + vec2(pixel, pixel)));
    float alpha = (0.7 + 0.3 * depth) * uFade;
    color = color * (1.0 - e.a * alpha) + e.rgb * alpha;
  }
  fragColor = vec4(color, 1.0);
}
