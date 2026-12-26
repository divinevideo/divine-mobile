// The chalkboard effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `ChalkboardVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture drawn in chalk
// on a school board. Outlines are chalk lines, bright areas are hatched in
// slanting strokes, both in pale tints of the picture's own colours, and the
// board shows wiped streaks.
//
// The outlines are where the brightness changes, a little wobbly. A grain that
// stays with the board breaks lines and strokes up as chalk skips over it.
// Nothing depends on time, so it stands still where the picture does.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How much of the drawing shows over the picture, 0 to 1.
uniform float uIntensity;

// How strong and wide the outlines are, as a share of the default.
uniform float uOutline;

// The board's colour.
uniform vec3 uBoard;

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

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

// The picture's brightness around q, softened over e.
float soft(vec2 q, float e) {
  return 0.25 * (luma(tap(q + vec2(e, e))) + luma(tap(q + vec2(-e, e))) + luma(tap(q + vec2(e, -e))) + luma(tap(q - vec2(e, e))));
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float e = max(1.0, s / 540.0);
  // A hand never draws quite straight.
  vec2 q = p + 2.2 * e * (vec2(noise(p / (18.0 * e)), noise(p / (18.0 * e) + 40.0)) - 0.5);
  float w = 1.6 * e * (0.6 + 0.4 * uOutline);
  float gx = soft(q + vec2(w, 0.0), 0.7 * e) - soft(q - vec2(w, 0.0), 0.7 * e);
  float gy = soft(q + vec2(0.0, w), 0.7 * e) - soft(q - vec2(0.0, w), 0.7 * e);
  float edge = length(vec2(gx, gy)) * (0.6 + 0.4 * uOutline);
  float grain = 0.55 * noise(p / (1.7 * e)) + 0.45 * noise(p / (3.6 * e) + 7.0);
  float line = smoothstep(0.035, 0.16, edge) * smoothstep(0.12, 0.5, grain + 0.6 * edge);
  vec3 base = tap(p);
  float level = soft(p, 3.0 * e);
  float along = (p.x + p.y) * 0.70710678;
  float across = (p.x - p.y) * 0.70710678 + 5.0 * e * noise(p / (30.0 * e));
  float stroke = 0.5 + 0.5 * cos(6.2831853 * across / (9.0 * e));
  float dust = noise(vec2(along / (9.0 * e), across / (1.6 * e)));
  float fill = smoothstep(0.42, 0.95, level) * (0.3 + 0.7 * stroke) * smoothstep(0.3, 0.75, dust + 0.35 * level) * 0.75;
  float wiped = noise(vec2((p.x + 0.35 * p.y) / (0.6 * s), (p.y - 0.35 * p.x) / (0.07 * s)));
  vec3 board = uBoard * (0.8 + 0.25 * noise(p / (0.4 * s))) + 0.05 * wiped + 0.015 * grain;
  vec3 pastel = mix(vec3(0.95, 0.96, 0.93), clamp(base / max(luma(base), 0.12) * 0.85, 0.0, 1.0), 0.4);
  vec3 drawn = mix(board, pastel, clamp(max(line, fill), 0.0, 1.0));
  fragColor = vec4(mix(base, drawn, uIntensity), 1.0);
}
