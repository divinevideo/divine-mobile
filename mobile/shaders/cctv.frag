// The security cam effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `CctvVideoEffect` on Android,
// iOS and macOS. This is the same shader: the picture as a surveillance camera
// records it, slightly bulged as through a wide lens, grey turning faintly
// green, flat and noisy with darker corners; a timestamp in the top left
// corner and CAM 01 in the bottom left one.
//
// The text is drawn from the glyph atlas `tools/generate_date_stamp_glyphs.dart`
// writes, as the camcorder's: nineteen cells of 12x16 texels side by side,
// `0123456789./-RECAM:`, each a 5x7 dot character two texels to a dot, red the
// character and green its outline. A cell's texels are read at their centres,
// blended across a frame pixel at their edges, so the characters stay blocky
// at any size.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side, `e` a noise cell, `u` one texel of the atlas and `m` the text's
// margin, all in pixels; the atlas's first row is its top. The picture is
// read at `q`, pulled towards the middle the more the nearer to it, which
// bulges it while its corners stay put.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the picture turns into surveillance footage, 0 to 1. The text
// shows in full from a quarter of the way.
uniform float uIntensity;

// Which of the noise's patterns shows.
uniform float uNoiseFrame;

// How much noise the sensor adds, as a share of the default.
uniform float uGrain;

// How green the grey turns, 0 to 1.
uniform float uTint;

// How many glyphs the timestamp writes, a space between day and clock
// counted.
uniform float uLength;

// The timestamp's glyphs, four to a vector, -1 for a space.
uniform vec4 uStamp0;
uniform vec4 uStamp1;
uniform vec4 uStamp2;
uniform vec4 uStamp3;
uniform vec4 uStamp4;

uniform sampler2D uTexture;

// The glyph atlas, with bilinear filtering.
uniform sampler2D uGlyphs;

out vec4 fragColor;

const float kGlyphs = 19.0;
const float kCellWidth = 12.0;
const float kCellHeight = 16.0;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

float grain(vec2 q) {
  return fract(52.9829189 * fract(dot(q, vec2(0.06711056, 0.00583715))));
}

float stampGlyph(float slot) {
  vec4 four = slot < 4.0 ? uStamp0 : (slot < 8.0 ? uStamp1 : (slot < 12.0 ? uStamp2 :
    (slot < 16.0 ? uStamp3 : uStamp4)));
  float k = slot - 4.0 * floor(slot / 4.0);
  return k < 1.0 ? four.x : (k < 2.0 ? four.y : (k < 3.0 ? four.z : four.w));
}

// C, A, M, a space, 0 and 1.
float camGlyph(float slot) {
  return slot < 1.0 ? 15.0 : (slot < 2.0 ? 16.0 : (slot < 3.0 ? 17.0 :
    (slot < 4.0 ? -1.0 : (slot < 5.0 ? 0.0 : 1.0))));
}

// The character (x) and its outline (y) at p of a line of `count` glyphs
// whose first cell's bottom left corner is at o: CAM 01 when cam is 1, the
// timestamp otherwise.
vec2 line(vec2 p, vec2 o, float u, float count, float cam) {
  vec2 t = (p - o) / u;
  float slot = clamp(floor(t.x / kCellWidth), 0.0, max(count - 1.0, 0.0));
  float glyph = cam > 0.5 ? camGlyph(slot) : stampGlyph(slot);
  vec2 cell = vec2(t.x - slot * kCellWidth, kCellHeight - t.y);
  vec2 texel = floor(cell) + 0.5 + clamp((fract(cell) - 0.5) * u, -0.5, 0.5);
  texel = clamp(texel, vec2(0.5), vec2(kCellWidth, kCellHeight) - 0.5);
  vec2 atlas = vec2(kGlyphs * kCellWidth, kCellHeight);
  vec2 ink = texture(uGlyphs, (vec2(max(glyph, 0.0) * kCellWidth, 0.0) + texel) / atlas).rg;
  float inside = step(0.0, t.x) * step(t.x, count * kCellWidth) * step(0.0, t.y) *
    step(t.y, kCellHeight) * step(0.0, glyph);
  return ink * inside;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float e = max(1.0, s / 540.0);
  vec2 centre = 0.5 * uSize;
  vec2 r = (p - centre) / (0.5 * length(uSize));
  float k = 0.12 * uIntensity;
  vec2 q = centre + (p - centre) * (1.0 + k * dot(r, r)) / (1.0 + k);
  vec3 color = tap(q);
  vec3 soft = 0.5 * color + 0.125 * (tap(q + vec2(e, 0.0)) + tap(q - vec2(e, 0.0)) +
    tap(q + vec2(0.0, e)) + tap(q - vec2(0.0, e)));
  float grey = 0.05 + 0.88 * clamp(1.15 * (luma(soft) - 0.5) + 0.5, 0.0, 1.0);
  float noise = grain(floor(p / e) + uNoiseFrame * vec2(37.0, 17.0)) - 0.5;
  float corner = length(p / uSize - 0.5);
  grey = (grey + 0.1 * uGrain * noise) * (1.0 - 0.35 * smoothstep(0.4, 0.85, corner));
  vec3 cctv = clamp(grey * mix(vec3(1.0), vec3(0.8, 1.04, 0.82), uTint), 0.0, 1.0);
  vec3 look = mix(color, cctv, uIntensity);
  float u = s / 480.0;
  float m = 20.0 * u;
  float a = min(1.0, 4.0 * uIntensity);
  vec2 stamp = line(p, vec2(m, uSize.y - m - kCellHeight * u), u, uLength, 0.0);
  vec2 cam = line(p, vec2(m, m), u, 6.0, 1.0);
  vec3 drawn = mix(look, vec3(0.0), 0.75 * a * max(stamp.y, cam.y));
  drawn = mix(drawn, vec3(0.94), a * max(stamp.x, cam.x));
  fragColor = vec4(drawn, 1.0);
}
