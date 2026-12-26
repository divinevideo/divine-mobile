// The Webcam 2005 effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `WebcamVideoEffect` on Android,
// iOS and macOS. This is the same shader: the picture as an early webcam sent
// it. It has 135 soft pixels across the shorter side, noise that is stronger in
// the dark, flat areas broken into square blocks of one level, colours smeared
// over those blocks and pale, greyish blacks.
//
// Each sensor pixel is the mean of four taps, and the picture is drawn between
// them bilinearly. A block of 8 by 8 pixels falls back to its own level where
// the picture hardly differs from it, as a hard-compressed video call does, so
// edges stay readable. The noise changes 12 times a second, too weak to flash.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How much of the webcam shows over the picture, 0 to 1.
uniform float uIntensity;

// How large the pixels are, as a share of the default.
uniform float uPixel;

// How strong the noise is, as a share of the default.
uniform float uNoise;

// Which noise pattern shows, a whole number.
uniform float uClock;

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

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

// The sensor's pixel `id`, `cell` wide: the mean of four taps, with the noise
// of the moment `clock`, more of it in the dark.
vec3 sensor(vec2 id, float cell, float noise, float clock) {
  vec2 q = (id + 0.5) * cell;
  float r = 0.25 * cell;
  vec3 c = 0.25 * (tap(q + vec2(r, r)) + tap(q + vec2(-r, r)) + tap(q + vec2(r, -r)) + tap(q - vec2(r, r)));
  vec3 h = hash3(id + clock * vec2(19.0, 7.0)) - 0.5;
  return c + noise * (0.16 - 0.1 * luma(c)) * mix(vec3(h.x), h, 0.6);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec3 base = tap(p);
  float cell = max(1.0, s / 135.0 * uPixel);
  vec2 g = p / cell - 0.5;
  vec2 id = floor(g);
  vec2 f = g - id;
  vec3 low = mix(sensor(id, cell, uNoise, uClock), sensor(id + vec2(1.0, 0.0), cell, uNoise, uClock), f.x);
  vec3 high = mix(sensor(id + vec2(0.0, 1.0), cell, uNoise, uClock), sensor(id + vec2(1.0, 1.0), cell, uNoise, uClock), f.x);
  vec3 soft = mix(low, high, f.y);
  float side = 8.0 * cell;
  vec2 block = floor(p / side);
  vec2 o = (block + 0.5) * side;
  float r = 0.25 * side;
  vec3 mean = 0.25 * (tap(o + vec2(r, r)) + tap(o + vec2(-r, r)) + tap(o + vec2(r, -r)) + tap(o - vec2(r, r)));
  float flatness = 1.0 - smoothstep(0.02, 0.12, abs(luma(soft) - luma(mean)));
  float level = mix(luma(soft), floor(luma(mean) * 18.0 + 0.5) / 18.0, 0.7 * flatness);
  vec3 chroma = mix(soft - luma(soft), mean - luma(mean), 0.75);
  vec3 cam = vec3(level) + 0.56 * chroma;
  cam = 1.0 - (1.0 - clamp(cam, 0.0, 1.0)) * (1.0 - 0.32 * clamp(cam, 0.0, 1.0));
  cam = 0.07 + 0.93 * cam + vec3(-0.015, 0.012, 0.022);
  fragColor = vec4(mix(base, clamp(cam, 0.0, 1.0), uIntensity), 1.0);
}
