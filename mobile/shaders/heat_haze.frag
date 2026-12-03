// The heat haze effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `HeatHazeVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture shimmers as
// air does over hot asphalt, each pixel pushed sideways by thin bands of
// noise and up and down by rounder ones, both rising. The push is strongest
// at the bottom and 15% of that at the top. A point pushed past an edge is
// mirrored back in.
//
// The noise is value noise over Dave Hoskins' "hash without sine" with 3.33
// in place of its 33.33, as the blasts use it, with its rows repeating every
// 256 cells so the bands can rise without end: the renderers keep how far
// they have risen below 256 rows.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side and `cell` the height of a band, in pixels.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the haze pushes the picture, 0 to 1.
uniform float uIntensity;

// How many rows the bands and the round waves have risen, each below 256.
uniform vec2 uRise;

// How large the waves are, as a share of the default.
uniform float uWave;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float hash(vec2 q) {
  vec3 r = fract(vec3(q.xyx) * 0.1031);
  r += dot(r, r.yzx + 3.33);
  return fract((r.x + r.y) * r.z);
}

float rowOf(float y) {
  return y - 256.0 * floor(y / 256.0);
}

float noise(vec2 q) {
  vec2 i = floor(q);
  vec2 f = q - i;
  f = f * f * (3.0 - 2.0 * f);
  float y0 = rowOf(i.y);
  float y1 = rowOf(i.y + 1.0);
  float bottom = mix(hash(vec2(i.x, y0)), hash(vec2(i.x + 1.0, y0)), f.x);
  float top = mix(hash(vec2(i.x, y1)), hash(vec2(i.x + 1.0, y1)), f.x);
  return mix(bottom, top, f.y);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  if (uIntensity <= 0.0) {
    fragColor = vec4(tap(p), 1.0);
    return;
  }
  float s = min(uSize.x, uSize.y);
  float cell = 0.03 * s * uWave;
  float low = 1.0 - p.y / uSize.y;
  float reach = 0.016 * s * uIntensity * (0.15 + 0.85 * low * low);
  float bands = noise(vec2(p.x / (4.0 * cell), p.y / cell - uRise.x)) - 0.5;
  float waves = noise(vec2(p.x / (1.6 * cell) + 23.0, p.y / (1.6 * cell) - uRise.y)) - 0.5;
  vec2 q = p + reach * vec2(1.4 * bands + 0.6 * waves, 0.8 * waves);
  q = uSize - abs(uSize - abs(q));
  fragColor = vec4(tap(q), 1.0);
}
