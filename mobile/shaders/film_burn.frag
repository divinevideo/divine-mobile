// The film burn effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `FilmBurnVideoEffect` on
// Android, iOS and macOS. This is the same shader: glowing holes eating
// through the picture, as film melting in a projector's gate. Three spots
// catch one after another and the frame's edges catch in patches; each hole
// grows over the effect's window, its front made ragged by slowly drifting
// noise. The lamp shows white-hot through a hole, an orange rim glows along
// its front, and the picture scorches brown beyond it.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. Lengths are in
// shares of the shorter side `s`; `q` is the pixel there and `size` the
// frame's size. `d0` is how far outside the nearest front the pixel lies,
// negative inside a hole.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the holes reach by the window's end, 0 to 1.
uniform float uIntensity;

// How far into the window the holes have grown, 0 to 1.
uniform float uProgress;

// The seconds since the effect started, which the holes' shapes drift with.
uniform float uTime;

// Which arrangement of the spots shows, 0 to 255.
uniform float uSeed;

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

float fbm(vec2 q) {
  return 0.5 * noise(q) + 0.3 * noise(2.03 * q + 17.0) + 0.2 * noise(4.01 * q + 41.0);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  vec3 color = tap(p);
  if (uIntensity <= 0.0) {
    fragColor = vec4(color, 1.0);
    return;
  }
  float s = min(uSize.x, uSize.y);
  vec2 size = uSize / s;
  vec2 q = p / s;
  vec2 o = uSeed * vec2(0.37, 0.61);
  float drift = 0.2 * uTime;
  vec2 w = vec2(fbm(3.0 * q + o + vec2(0.0, drift)), fbm(3.0 * q + o + vec2(5.2, 1.3 - drift))) - 0.5;
  vec2 r = q + 0.12 * w;
  float rough = noise(14.0 * q + o + vec2(drift, 0.0)) - 0.5;
  float reach = 0.45 * uIntensity;
  float d0 = 1000.0;
  float glow = 0.0;
  float scorch = 0.0;
  for (int k = 0; k < 3; k++) {
    float n = float(k);
    vec2 c = 0.15 + (size - 0.3) * vec2(hash(vec2(n + 1.0, uSeed + 3.0)), hash(vec2(n + 7.0, uSeed + 11.0)));
    float start = n / 3.0;
    float grow = clamp((uProgress - start) / (1.0 - start), 0.0, 1.0);
    float radius = reach * (1.0 - 0.25 * n) * grow * (3.0 - 2.0 * grow) * grow;
    float alive = smoothstep(0.0, 0.03, radius);
    float d = length(r - c) - radius + 0.035 * rough * alive;
    d0 = min(d0, d);
    glow = max(glow, alive * (1.0 - smoothstep(0.0, 0.06, d)));
    scorch = max(scorch, alive * (1.0 - smoothstep(0.0, 0.16, d)));
  }
  float edgeGrow = clamp((uProgress - 0.3) / 0.7, 0.0, 1.0);
  float tongue = smoothstep(0.52, 0.64, fbm(1.3 * r + o + 9.0));
  float edgeReach = 0.6 * reach * edgeGrow * tongue;
  float edgeAlive = smoothstep(0.0, 0.02, edgeReach);
  vec2 inside = min(r, size - r);
  float e = min(inside.x, inside.y) - edgeReach + 0.03 * rough * edgeAlive + 0.1 * (1.0 - edgeAlive);
  d0 = min(d0, e);
  glow = max(glow, edgeAlive * (1.0 - smoothstep(0.0, 0.06, e)));
  scorch = max(scorch, edgeAlive * (1.0 - smoothstep(0.0, 0.16, e)));
  vec3 burnt = color * mix(vec3(1.0), vec3(0.45, 0.28, 0.16), 0.85 * scorch);
  burnt += glow * glow * vec3(1.2, 0.5, 0.1);
  vec3 lamp = mix(vec3(1.0, 0.72, 0.3), vec3(1.0, 0.97, 0.9), smoothstep(0.0, 0.08, -d0));
  float hole = 1.0 - smoothstep(-0.01, 0.0, d0);
  fragColor = vec4(clamp(mix(burnt, lamp, hole), 0.0, 1.0), 1.0);
}
