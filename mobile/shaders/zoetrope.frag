// The zoetrope on a still, for its tile in the video editor's effects picker.
//
// The renderers draw the effect natively, with `ZoetropeVideoEffect` on
// Android, iOS and macOS, from the current frame and five earlier ones. A
// still has none, so this shader shows the still on the whole strip, shifted by
// uShift of its width more for each older one, as if the picture had moved.
//
// A lacquered drum with slits stands in front of the picture and turns. Inside
// runs a strip of ten pictures, each a moment later than the one beside it, up
// to the fifth and back down again, so the strip closes to a ring.
//
// The drum is one unit in radius and stands upright. A ray from the eye, which
// looks down into it, meets the wall near to it first, and through a slit, or
// over the rim, the inside of the wall behind.
//
// Points on the frame are in pixels with y up, from the bottom left, as
// natively; Flutter counts y down, so it is flipped on the way in. `s` is the
// shorter side.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How much of the picture gives way to the drum, 0 to 1.
uniform float uIntensity;

// How far the drum has turned, in radians.
uniform float uTurn;

// The colour of the drum's lacquer.
uniform vec3 uCoat;

// How far the picture moves between two of the earlier frames, as a share of
// its width.
uniform float uShift;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

// The frame n moments ago at q, 0 the current one.
vec3 earlier(vec2 q, float n) {
  return tap(q + vec2(uShift * uSize.x * n, 0.0));
}

// How high the drum is, how high its strip reaches and where its slits start.
const float kHigh = 1.3;
const float kStrip = 1.08;
const float kSlit = 1.12;

// Where the ray from `from` along `ray` meets the upright cylinder of radius r,
// first and last; the first is past the last where it misses.
vec2 cylinder(vec3 from, vec3 ray, float r) {
  float a = dot(ray.xz, ray.xz);
  float b = dot(from.xz, ray.xz);
  float d = b * b - a * (dot(from.xz, from.xz) - r * r);
  if (d < 0.0) return vec2(1.0, -1.0);
  d = sqrt(d);
  return vec2(-b - d, -b + d) / a;
}

// How open a slit is at the share `along` of a picture and the height y.
float slit(float along, float y) {
  float off = abs(fract(along + 0.5) - 0.5);
  return (1.0 - smoothstep(0.055, 0.075, off)) * smoothstep(kSlit, kSlit + 0.012, y) * (1.0 - smoothstep(kHigh - 0.055, kHigh - 0.043, y));
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec2 c = 0.5 * uSize;
  vec3 plain = tap(p);
  // The room behind it: the picture, out of focus and dark.
  vec3 room = vec3(0.0);
  vec2 dir = vec2(1.0, 0.0);
  for (int i = 0; i < 16; i++) {
    room += tap(c + (p - c) * 0.8 + 0.2 * s * sqrt((float(i) + 0.5) / 16.0) * dir);
    dir = vec2(dir.x * -0.73736888 - dir.y * 0.67549029, dir.x * 0.67549029 + dir.y * -0.73736888);
  }
  vec2 q0 = (p - c) / uSize;
  room = room / 16.0 * (0.4 - 0.35 * dot(q0, q0));
  vec3 sum = vec3(0.0);
  // The eye, 38 degrees above the drum, close enough for its sides to leave an
  // upright frame.
  vec3 from = vec3(0.0, 0.62, 0.0) + 4.4 * vec3(0.0, 0.61566148, 0.78801075);
  float near1 = 0.35 / min(uSize.x, 0.6 * uSize.y);
  for (int i = 0; i < 4; i++) {
    vec2 at = i == 0 ? vec2(-0.125, -0.375) : (i == 1 ? vec2(0.375, -0.125) : (i == 2 ? vec2(0.125, 0.375) : vec2(-0.375, 0.125)));
    vec2 x = near1 * (p + at - c);
    vec3 ray = vec3(x.x, 0.78801075 * x.y - 0.61566148, -0.61566148 * x.y - 0.78801075);
    vec3 seen = room;
    // The table it stands on is only its shadow.
    float down = -from.y / ray.y;
    if (down > 0.0) seen *= 1.0 - 0.8 * exp(-max(length((from + down * ray).xz - vec2(0.1, 0.0)) - 1.0, 0.0) / 0.26);
    vec2 wall = cylinder(from, ray, 1.0);
    vec3 near0 = from + wall.x * ray;
    // Under the drum the ray only meets the table.
    if (wall.x < wall.y && near0.y > 0.0) {
      vec3 back = from + wall.y * ray;
      float share = 10.0 / 6.2831853;
      // What the drum shows inside: the strip, the wall above it, the bottom.
      vec3 inside = seen;
      float open = 1.0;
      float bottom = (0.03 - from.y) / ray.y;
      vec3 low = from + bottom * ray;
      if (back.y < 0.03) {
        float far = length(low.xz);
        inside = vec3(0.2, 0.11, 0.06) * (0.35 + 0.65 * smoothstep(1.0, 0.55, far)) + vec3(0.75, 0.55, 0.25) * (1.0 - smoothstep(0.05, 0.07, far));
      } else if (back.y < kHigh) {
        float along = (atan(back.x, -back.z) + uTurn) * share;
        float cell = floor(along);
        vec2 on1 = vec2(along - cell, (back.y - 0.05) / (kStrip - 0.05));
        // Up to the fifth picture and back down again.
        float n = cell - 10.0 * floor(cell / 10.0);
        n = n > 5.0 ? 10.0 - n : n;
        // The picture fills its place on the strip, cut to its shape.
        float shape = 6.2831853 / 10.0 / (kStrip - 0.05);
        vec2 fit = uSize.x / uSize.y > shape ? vec2(shape * uSize.y / uSize.x, 1.0) : vec2(1.0, uSize.x / uSize.y / shape);
        vec2 border = min(on1, 1.0 - on1) * vec2(shape, 1.0);
        vec3 print = earlier((0.5 + (on1 - 0.5) * fit * 1.06) * uSize, n);
        float edge = smoothstep(0.012, 0.018, min(border.x, border.y));
        vec3 strip = mix(vec3(0.93, 0.89, 0.8), print, edge);
        // Light falls in from above, less towards the bottom and the sides.
        float lit = (0.72 + 0.34 * smoothstep(0.0, kStrip, back.y)) * (0.8 + 0.2 * -back.z);
        vec3 lining = vec3(0.13, 0.08, 0.07) * (0.8 + 0.5 * back.y);
        inside = mix(strip * lit, lining, step(kStrip, back.y));
        open = slit(along, back.y);
        inside = mix(inside, seen, open);
        inside += vec3(0.85, 0.62, 0.28) * 0.5 * exp(-abs(back.y - kStrip) / 0.006);
      }
      if (back.y < kHigh) seen = inside;
      // The rim, seen from above as a thin ring of brass.
      float lip = (kHigh - from.y) / ray.y;
      float ring = length((from + lip * ray).xz);
      // The wall near to the eye.
      if (near0.y < kHigh) {
        float along = (atan(near0.x, -near0.z) + uTurn) * share;
        float lamp = max(dot(near0.xz, vec2(-0.52, 0.85)), 0.0);
        float side = pow(max(dot(near0.xz, vec2(-0.34, 0.94)), 0.0), 26.0);
        vec3 coat = uCoat * (0.2 + 0.85 * lamp) + 0.32 * side;
        // Gold: a rim, a line under the slits, one at the bottom and a star in
        // a ring under each slit.
        vec2 star = vec2((fract(along + 0.5) - 0.5) / share, near0.y - 0.54);
        float gold = 1.0 - smoothstep(0.02, 0.028, abs(near0.y - kHigh + 0.02));
        gold = max(gold, 1.0 - smoothstep(0.009, 0.014, abs(near0.y - 1.05)));
        gold = max(gold, 1.0 - smoothstep(0.022, 0.03, abs(near0.y - 0.03)));
        float r = length(star);
        float points = 0.075 + 0.1 * pow(0.5 + 0.5 * cos(5.0 * atan(star.x, star.y)), 2.2);
        gold = max(gold, 1.0 - smoothstep(points - 0.006, points + 0.006, r));
        gold = max(gold, 1.0 - smoothstep(0.004, 0.009, abs(r - 0.235)));
        coat = mix(coat, vec3(0.95, 0.72, 0.34) * (0.28 + 0.8 * lamp) + 0.45 * side, gold);
        seen = mix(coat, seen * 0.85, slit(along, near0.y));
      }
      float brass = 1.0 - smoothstep(0.012, 0.02, abs(ring - 0.985));
      seen = mix(seen, vec3(1.0, 0.8, 0.42) * 0.85, brass);
    }
    sum += seen;
  }
  fragColor = vec4(mix(plain, clamp(0.25 * sum, 0.0, 1.0), uIntensity), 1.0);
}
