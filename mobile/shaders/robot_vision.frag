// The robot vision on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `RobotVisionVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture as a machine
// sees it, in one colour, with a frame on its target and readouts that run down
// the side.
//
// The picture's brightness is drawn in the one colour with fine lines across
// it. The target's frame has four corners, a broken ring that turns, a cross
// and a mark that slides up and down beside it. The readouts are rows of
// characters in seven strokes, which a hash picks; some change twice a second
// as the rows scroll.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How much of the machine's view shows, 0 to 1.
uniform float uIntensity;

// Seconds since the effect started.
uniform float uTime;

// How large the target's frame is, as a share of the default.
uniform float uScale;

// Where the target is, as shares of the width from the left and of the height
// from the top.
uniform vec2 uCenter;

// The picture's one colour.
uniform vec3 uColor;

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

// Distance to the segment from a to b.
float segment(vec2 p, vec2 a, vec2 b) {
  vec2 pa = p - a;
  vec2 ba = b - a;
  float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
  return length(pa - ba * h);
}

// Whether a character whose strokes add up to `strokes` has the stroke `bit`.
bool has(float strokes, float bit) {
  return fract(0.5 * floor(strokes / bit)) > 0.25;
}

// Distance to character `n` of eighteen, the digits and some letters, in a unit
// cell, drawn in seven strokes as on a calculator.
float character(vec2 p, float n) {
  float k = 62.0;
  if (n < 17.0) k = 115.0;
  if (n < 16.0) k = 56.0;
  if (n < 15.0) k = 118.0;
  if (n < 14.0) k = 113.0;
  if (n < 13.0) k = 121.0;
  if (n < 12.0) k = 57.0;
  if (n < 11.0) k = 119.0;
  if (n < 10.0) k = 111.0;
  if (n < 9.0) k = 127.0;
  if (n < 8.0) k = 7.0;
  if (n < 7.0) k = 125.0;
  if (n < 6.0) k = 109.0;
  if (n < 5.0) k = 102.0;
  if (n < 4.0) k = 79.0;
  if (n < 3.0) k = 91.0;
  if (n < 2.0) k = 6.0;
  if (n < 1.0) k = 63.0;
  float d = 1.0;
  if (has(k, 1.0)) d = min(d, segment(p, vec2(0.2, 0.86), vec2(0.72, 0.86)));
  if (has(k, 2.0)) d = min(d, segment(p, vec2(0.72, 0.86), vec2(0.72, 0.5)));
  if (has(k, 4.0)) d = min(d, segment(p, vec2(0.72, 0.5), vec2(0.72, 0.14)));
  if (has(k, 8.0)) d = min(d, segment(p, vec2(0.2, 0.14), vec2(0.72, 0.14)));
  if (has(k, 16.0)) d = min(d, segment(p, vec2(0.2, 0.5), vec2(0.2, 0.14)));
  if (has(k, 32.0)) d = min(d, segment(p, vec2(0.2, 0.86), vec2(0.2, 0.5)));
  if (has(k, 64.0)) d = min(d, segment(p, vec2(0.2, 0.5), vec2(0.72, 0.5)));
  return d;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float t = uTime;
  vec3 base = tap(p);
  float level = dot(base, vec3(0.299, 0.587, 0.114));
  float tone = smoothstep(0.02, 0.95, level);
  float line = 0.86 + 0.14 * cos(6.2831853 * p.y / max(0.011 * s, 3.0));
  vec3 color = uColor * (0.1 + 0.95 * tone) * line + vec3(0.35) * tone * tone * tone;
  float pen = max(0.0035 * s, 0.75);
  vec2 d = p - vec2(uCenter.x, 1.0 - uCenter.y) * uSize;
  float reach = 0.24 * s * uScale;
  vec2 a = abs(d);
  // The frame's four corners, the ring that turns within it and the cross.
  float corner = max(abs(max(a.x, a.y) - reach), 0.62 * reach - min(a.x, a.y));
  float r = length(d);
  float turned = atan(d.y, d.x + 0.0001) / 6.2831853;
  float ring = max(abs(r - 0.6 * reach), 0.6 * reach * (abs(fract(3.0 * turned + 0.12 * t) - 0.5) - 0.32));
  float cross = max(min(a.x, a.y), max(0.1 * reach - r, r - 0.32 * reach));
  float mark = min(min(corner, ring), cross);
  // The bar that slides up and down the frame's right side.
  float slide = reach * 0.8 * sin(0.8 * t);
  mark = min(mark, max(abs(d.x - 1.12 * reach) - 0.02 * reach, abs(d.y - slide) - 0.1 * reach));
  float ink = clamp(pen + 0.5 - mark, 0.0, 1.0);
  // The readouts: rows of characters down the left side that scroll upwards.
  vec2 cell = vec2(0.021, 0.034) * s;
  vec2 q = vec2(p.x - 0.05 * s, uSize.y - 0.07 * s - p.y) / cell;
  float col = floor(q.x);
  float row = floor(q.y);
  if (col >= 0.0 && row >= 0.0 && row < 9.0) {
    float n = row + floor(1.5 * t);
    vec3 h = hash3(vec2(n, 5.0));
    if (col < 4.0 + floor(8.0 * h.x) && hash3(vec2(col, n)).x > 0.15) {
      float change = floor(t * 2.0 * step(0.7, hash3(vec2(col, n + 9.0)).y));
      float glyph = character(vec2(q.x - col, 1.0 - q.y + row), floor(18.0 * hash3(vec2(col + 17.0 * change, n)).z));
      ink = max(ink, 0.9 * clamp((0.08 - glyph) * cell.x + 0.5, 0.0, 1.0));
    }
  }
  color = mix(color, mix(uColor, vec3(1.0), 0.8), ink);
  color = mix(base, color, uIntensity);
  fragColor = vec4(color, 1.0);
}
