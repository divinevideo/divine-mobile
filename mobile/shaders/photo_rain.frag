// The photo rain on a still, for its tile in the video editor's effects picker.
//
// The renderers draw the effect natively, with `PhotoRainVideoEffect` on
// Android, iOS and macOS. This is the same shader: small instant photos of the
// picture itself flutter down over it, and the video goes on playing in every
// one of them.
//
// The photos fall in lanes, in three layers that get larger and faster from far
// to near, each at a height and an angle of its own. They sway from side to
// side and rock as they fall; about one in five turns over and shows its white
// back. A photo shows the middle of the picture as wide as its shorter side,
// and lays a soft shadow on what is under it.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How many photos fall, 0 (none) to 1.
uniform float uIntensity;

// Seconds since the effect started, at the speed set.
uniform float uTime;

// How large the photos are, as a share of the default.
uniform float uScale;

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

// Signed distance to a box of half-size b around the origin.
float box(vec2 p, vec2 b) {
  vec2 q = abs(p) - b;
  return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec2 c = 0.5 * uSize;
  float k = uIntensity;
  vec3 color = tap(p);
  // Three layers from far to near, each drawn from the photo in the pixel's
  // lane and the one in the lane beside it.
  for (int n = 0; n < 6; n++) {
    float layer = floor(0.5 * float(n));
    float w = s * uScale * (0.2 + 0.08 * layer);
    float wide = 1.5 * w;
    float tall = 2.9 * w;
    float lane = floor((p.x - c.x) / wide + 0.37 * layer - 0.5) + float(n) - 2.0 * layer;
    vec3 a = hash3(vec2(lane + 17.0, 31.0 * layer + 3.0));
    float fallen = 7.0 * a.y + uTime * s * (0.17 + 0.07 * layer) * (0.85 + 0.3 * a.x) / tall;
    float row = floor(p.y / tall + fallen);
    vec3 h = hash3(vec2(lane + 40.0 * layer + 5.0, row + 9.0));
    vec3 g = hash3(vec2(row + 71.0, lane + 13.0 * layer));
    float size = clamp(5.0 * (1.2 * k - h.x), 0.0, 1.0);
    if (size <= 0.0) continue;
    float sway = 1.6 * uTime + 6.2831853 * h.y;
    vec2 at = vec2(c.x + (lane + 0.5 - 0.37 * layer) * wide + 0.3 * w * sin(sway), (row + 0.5 - fallen + 0.24 * (h.z - 0.5)) * tall + 0.1 * w * cos(2.0 * sway));
    // Most rock to and fro as they fall; some turn over and show their back.
    float turn = 0.9 * (g.z - 0.5) + 0.32 * cos(sway);
    float roll = g.x > 0.82 ? 0.9 * sway : 0.95 * sin(0.8 * sway + 20.0 * g.y);
    float fold = cos(roll);
    float thin = max(abs(fold), 0.06);
    vec2 d = p - at;
    float cs = cos(turn);
    float sn = sin(turn);
    vec2 q = vec2(cs * d.x + sn * d.y, (cs * d.y - sn * d.x) / thin) / (w * size);
    vec2 below = vec2(cs * -0.05 + sn * 0.08, (cs * 0.08 + sn * 0.05) / thin);
    float shade = box(q + below, vec2(0.46, 0.55));
    color *= 1.0 - 0.42 * size * exp(-14.0 * max(shade, 0.0));
    float pixel = w * size * thin;
    float edge = box(q, vec2(0.5, 0.6)) * pixel;
    if (edge > 0.5) continue;
    vec3 paper = vec3(0.965, 0.955, 0.93);
    vec3 face = 0.86 * paper;
    if (fold > 0.0) {
      // The whole shorter side of the picture, above a wider white margin.
      vec2 e = (q - vec2(0.0, 0.07)) / 0.43;
      vec2 from = c + 0.5 * s * e;
      float step0 = 0.29 * s / (w * size);
      vec3 seen = tap(from + vec2(step0, step0)) + tap(from + vec2(-step0, step0)) + tap(from + vec2(step0, -step0)) + tap(from - vec2(step0, step0));
      float inner = (max(abs(e.x), abs(e.y)) - 1.0) * 0.43 * pixel;
      face = mix(paper, 0.25 * seen, clamp(0.5 - inner, 0.0, 1.0));
      float gloss = q.x + 0.6 * q.y - 1.7 * sin(roll);
      face += 0.2 * (1.0 - face) * exp(-22.0 * gloss * gloss);
    }
    face *= 0.8 + 0.2 * abs(fold);
    color = mix(color, face, clamp(0.5 - edge, 0.0, 1.0));
  }
  fragColor = vec4(color, 1.0);
}
