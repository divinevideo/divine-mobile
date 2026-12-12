// The camcorder effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `CamcorderVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture slightly soft,
// its colour smeared sideways and a little too rich, with fine grain and
// darker corners, as a home video camera recorded it; a blinking red dot and
// REC in the top left corner, and the date stamped in the bottom right one.
//
// The REC and the date are drawn from the glyph atlas
// `tools/generate_date_stamp_glyphs.dart` writes: nineteen cells of 12x16
// texels side by side, `0123456789./-RECAM:`, each a 5x7 dot character two
// texels to a dot, red the character and green its outline, a texel wide. A cell's texels are read at their centres, blended across a frame
// pixel at their edges, so the characters stay blocky at any size.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side, `e` a grain cell, `u` one texel of the atlas and `m` the stamp's
// margin, all in pixels; the atlas's first row is its top.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the picture turns into home video, 0 to 1. The REC and the date
// show in full from a quarter of the way.
uniform float uIntensity;

// Which of the grain's patterns shows.
uniform float uNoiseFrame;

// How much grain the tape adds, as a share of the default.
uniform float uGrain;

// 1 to show the REC, 0 not.
uniform float uRec;

// 1 while the REC's dot is lit, 0 while it is off.
uniform float uBlink;

// How many glyphs the date stamp writes: ten, or none.
uniform float uLength;

// The colour of the REC and the date.
uniform vec3 uColor;

// The date stamp's glyphs, four to a vector, -1 where there is none.
uniform vec4 uStamp0;
uniform vec4 uStamp1;
uniform vec4 uStamp2;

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
  vec4 four = slot < 4.0 ? uStamp0 : (slot < 8.0 ? uStamp1 : uStamp2);
  float k = slot - 4.0 * floor(slot / 4.0);
  return k < 1.0 ? four.x : (k < 2.0 ? four.y : (k < 3.0 ? four.z : four.w));
}

// The character (x) and its outline (y) at p of a line of `count` glyphs
// whose first cell's bottom left corner is at o: the REC's when rec is 1,
// the date stamp's otherwise.
vec2 line(vec2 p, vec2 o, float u, float count, float rec) {
  vec2 t = (p - o) / u;
  float slot = clamp(floor(t.x / kCellWidth), 0.0, max(count - 1.0, 0.0));
  float glyph = rec > 0.5 ? 13.0 + slot : stampGlyph(slot);
  vec2 cell = vec2(t.x - slot * kCellWidth, kCellHeight - t.y);
  vec2 texel = floor(cell) + 0.5 + clamp((fract(cell) - 0.5) * u, -0.5, 0.5);
  texel = clamp(texel, vec2(0.5), vec2(kCellWidth, kCellHeight) - 0.5);
  vec2 atlas = vec2(kGlyphs * kCellWidth, kCellHeight);
  vec2 ink = texture(uGlyphs, (vec2(glyph * kCellWidth, 0.0) + texel) / atlas).rg;
  float inside = step(0.0, t.x) * step(t.x, count * kCellWidth) * step(0.0, t.y) *
    step(t.y, kCellHeight) * step(0.0, glyph);
  return ink * inside;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float e = max(1.0, s / 540.0);
  vec3 color = tap(p);
  vec3 soft = 0.4 * color + 0.15 * (tap(p + vec2(1.5 * e, 0.0)) + tap(p - vec2(1.5 * e, 0.0)) +
    tap(p + vec2(0.0, 1.5 * e)) + tap(p - vec2(0.0, 1.5 * e)));
  vec3 smear = 0.5 * (tap(p + vec2(5.0 * e, 0.0)) + tap(p - vec2(5.0 * e, 0.0)));
  vec3 bleed = 0.5 * (soft + smear);
  vec3 video = bleed + (luma(soft) - luma(bleed));
  video = mix(vec3(luma(video)), video, 1.25) * vec3(1.05, 1.0, 0.92);
  float noise = grain(floor(p / e) + uNoiseFrame * vec2(37.0, 17.0)) - 0.5;
  float corner = length(p / uSize - 0.5);
  video = (0.03 + 0.94 * video + 0.08 * uGrain * noise) * (1.0 - 0.3 * smoothstep(0.45, 0.85, corner));
  vec3 look = mix(color, clamp(video, 0.0, 1.0), uIntensity);
  float u = s / 400.0;
  float m = 24.0 * u;
  float a = min(1.0, 4.0 * uIntensity);
  vec2 rec = uRec * line(p, vec2(m + 16.0 * u, uSize.y - m - kCellHeight * u), u, 3.0, 1.0);
  vec2 date = line(p, vec2(uSize.x - m - uLength * kCellWidth * u, m), u, uLength, 0.0);
  float d = length(p - vec2(m + 7.0 * u, uSize.y - m - 8.0 * u));
  float lit = uRec * uBlink;
  float spot = lit * clamp(6.0 * u - d + 0.5, 0.0, 1.0);
  float ring = lit * clamp(7.0 * u - d + 0.5, 0.0, 1.0);
  vec3 drawn = mix(look, vec3(0.0), 0.75 * a * max(ring, max(rec.y, date.y)));
  drawn = mix(drawn, vec3(0.9, 0.1, 0.08), a * spot);
  drawn = mix(drawn, uColor, a * max(rec.x, date.x));
  fragColor = vec4(drawn, 1.0);
}
