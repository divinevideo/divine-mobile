// The deep fried effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `DeepFriedVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture as a meme saved
// as a low-quality JPEG over and over, with blown-out colours, a warm
// red-orange cast, bright halos on its edges, posterized tones, blocky
// compression and grain.
//
// The picture is read as one about 360 pixels on its shorter side and cut into
// blocks of 8 × 8 of its pixels, as a JPEG is. Each block keeps the 16
// coarsest frequencies of its brightness, quantized by the JPEG luminance
// table at a quality of about 8 and boosted the more the finer they are, and
// only the mean of its colour; the means round with a dither of the block's
// own. Then the picture is pushed towards the cast colour, its contrast and
// saturation cranked up, given grain and posterized into seven levels.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `j` is one pixel of
// the 360-pixel picture and `cell` the block a point lies in, 8 `j` wide.
// `k[i]` holds 1, cos a, cos 2a and cos 3a for the block's pixel `i` at
// a = (2i + 1)π/16; `m0`–`m3` sum each row's brightness times them, so
// `mv[u]` is the block's coefficient at u across and v up, before its scale.
// `j` never drops below one of the frame's pixels, as no re-save of the video
// could have finer blocks.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the picture turns into the deep fried one, 0 to 1.
uniform float uIntensity;

// The colour the picture is pushed towards.
uniform vec3 uColor;

// How large the blocks are, as a share of the default.
uniform float uBlock;

// How much grain it adds, as a share of the default.
uniform float uGrain;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float hash(vec2 q) {
  vec3 p = fract(q.xyx * 0.1031);
  p += dot(p, p.yzx + 3.33);
  return fract((p.x + p.y) * p.z);
}

vec4 waves(float c) {
  return vec4(1.0, c, 2.0 * c * c - 1.0, c * (4.0 * c * c - 3.0));
}

float band(vec4 sums, float v, vec4 table, vec4 across, float dither) {
  vec4 scale = vec4(0.70710678, 1.0, 1.0, 1.0) * (v == 0.0 ? 0.70710678 : 1.0) * 0.25;
  vec4 boost = 1.0 + 0.8 * (vec4(0.0, 1.0, 2.0, 3.0) + v);
  vec4 quant = table * (6.0 / 255.0);
  vec4 n = floor(sums * scale * boost / quant + vec4(dither, 0.5, 0.5, 0.5));
  return dot(n * quant * scale, across);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float j = max(1.0, s / 360.0 * uBlock);
  vec2 cell = floor(p / (8.0 * j));
  vec2 origin = cell * 8.0 * j;
  vec4 k[8];
  for (int i = 0; i < 8; i++) {
    k[i] = waves(cos((float(i) + 0.5) * 0.39269908));
  }
  vec4 m0 = vec4(0.0);
  vec4 m1 = vec4(0.0);
  vec4 m2 = vec4(0.0);
  vec4 m3 = vec4(0.0);
  vec2 chroma = vec2(0.0);
  for (int y = 0; y < 8; y++) {
    vec4 row = vec4(0.0);
    for (int x = 0; x < 8; x++) {
      vec3 c = tap(origin + (vec2(float(x), float(y)) + 0.5) * j);
      row += dot(c, vec3(0.299, 0.587, 0.114)) * k[x];
      chroma += vec2(
        dot(c, vec3(-0.168736, -0.331264, 0.5)),
        dot(c, vec3(0.5, -0.418688, -0.081312)));
    }
    m0 += row * k[y].x;
    m1 += row * k[y].y;
    m2 += row * k[y].z;
    m3 += row * k[y].w;
  }
  vec2 at = (p - origin) / j * 0.39269908;
  vec4 across = waves(cos(at.x));
  vec4 up = waves(cos(at.y));
  float luma = up.x * band(m0, 0.0, vec4(16.0, 11.0, 10.0, 16.0), across, hash(cell))
    + up.y * band(m1, 1.0, vec4(12.0, 12.0, 14.0, 19.0), across, 0.5)
    + up.z * band(m2, 2.0, vec4(14.0, 13.0, 16.0, 24.0), across, 0.5)
    + up.w * band(m3, 3.0, vec4(14.0, 17.0, 22.0, 29.0), across, 0.5);
  float quant = 17.0 * 6.0 / 255.0 / 8.0;
  vec2 dither = vec2(hash(cell + vec2(37.0, 11.0)), hash(cell + vec2(71.0, 53.0)));
  vec2 cbcr = floor(chroma / 64.0 / quant + dither) * quant;
  vec3 c = luma + vec3(1.402 * cbcr.y, -0.344136 * cbcr.x - 0.714136 * cbcr.y, 1.772 * cbcr.x);
  c *= 0.7 + 0.6 * uColor;
  c = (c - 0.5) * 1.55 + 0.56;
  float l = dot(c, vec3(0.299, 0.587, 0.114));
  c = l + (c - l) * 2.0;
  c += (hash(floor(p / j) + 0.5) - 0.5) * 0.2 * uGrain;
  c = clamp(floor(c * 6.0 + 0.5) / 6.0, 0.0, 1.0);
  fragColor = vec4(mix(tap(p), c, uIntensity), 1.0);
}
