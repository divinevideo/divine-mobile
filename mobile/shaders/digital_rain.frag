// The digital rain effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `DigitalRainVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture made of green
// characters that rain down a black screen. Bright parts of the picture glow
// through their characters, and drops with a white head and a fading trail run
// down every column.
//
// Each character is a few strokes picked by its cell, and changes to another
// one now and then. The drops only ever light characters up, two per column at
// their own speeds, so the picture stays readable and nothing flashes.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How much of the rain shows over the picture, 0 to 1.
uniform float uIntensity;

// Seconds since the effect started.
uniform float uTime;

// How large the characters are, as a share of the default.
uniform float uScale;

// How fast the drops fall, as a share of the default.
uniform float uSpeed;

// The characters' colour.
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

// Distance to a made-up character in a unit cell, a few strokes `seed` picks.
float character(vec2 p, vec2 seed) {
  vec3 a = hash3(seed);
  vec3 b = hash3(seed + 31.0);
  vec3 c = hash3(seed + 67.0);
  float d = segment(p, vec2(0.18 + 0.2 * a.x, 0.82), vec2(0.82, 0.82));
  float x = 0.28 + 0.44 * a.z;
  d = min(d, segment(p, vec2(x, 0.86), vec2(x + 0.25 * (b.x - 0.5), 0.14)));
  if (a.y > 0.35) d = min(d, segment(p, vec2(0.2, 0.52), vec2(0.8 - 0.2 * b.y, 0.52)));
  if (b.z > 0.5) d = min(d, segment(p, vec2(0.2, 0.16), vec2(0.82, 0.16)));
  if (c.x > 0.5) d = min(d, segment(p, vec2(0.8, 0.8), vec2(0.8 - 0.3 * c.y, 0.3)));
  if (c.z > 0.55) d = min(d, segment(p, vec2(0.18, 0.62), vec2(0.36, 0.3)));
  return d;
}

// How brightly the drop in column `x` lights row `row` from the top, of
// `rows`, at the moment `t`: 1 at its head, fading along its trail; `slot`
// tells the column's drops apart.
float drop(float x, float row, float rows, float t, float slot) {
  vec3 h = hash3(vec2(x, 3.0 + 11.0 * slot));
  float trail = 9.0 + 16.0 * h.y;
  float way = rows + 2.0 * trail;
  float head = fract(t * (6.0 + 9.0 * h.x) / way + h.z) * way;
  float behind = head - row;
  return behind < 0.0 ? 0.0 : exp(-behind / (0.4 * trail)) * step(behind, 2.0 * trail);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec2 cell = max(vec2(0.026, 0.032) * s * uScale, vec2(4.0));
  vec2 id = floor(p / cell);
  vec2 q = p / cell - id;
  vec2 o = (id + 0.5) * cell;
  vec2 e = 0.25 * cell;
  vec3 mean = 0.25 * (tap(o + e) + tap(o - e) + tap(o + vec2(e.x, -e.y)) + tap(o + vec2(-e.x, e.y)));
  float level = dot(mean, vec3(0.299, 0.587, 0.114));
  float rows = ceil(uSize.y / cell.y);
  float row = rows - 1.0 - id.y;
  float t = uTime * uSpeed;
  float light = max(drop(id.x, row, rows, t, 0.0), drop(id.x, row, rows, t, 1.0));
  vec3 h = hash3(id + 91.0);
  float change = floor(t * (0.8 + 2.2 * h.x) + 9.0 * h.y);
  float d = character(q, id + change * vec2(13.0, 29.0));
  float blur = 1.0 / min(cell.x, cell.y);
  float ink = 1.0 - smoothstep(0.06 - 0.5 * blur, 0.06 + blur, d);
  float shown = smoothstep(0.04, 0.85, level);
  float bright = clamp(shown * (0.5 + 0.75 * light) + 0.35 * light, 0.0, 1.0);
  float head = smoothstep(0.82, 1.0, light);
  vec3 tint = mix(uColor, vec3(1.0), 0.75 * head + 0.35 * shown * shown);
  vec3 rain = uColor * (0.2 * shown * shown + 0.05 * light) + tint * ink * bright;
  fragColor = vec4(mix(tap(p), clamp(rain, 0.0, 1.0), uIntensity), 1.0);
}
