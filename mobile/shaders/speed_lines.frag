// The speed lines effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `SpeedLinesVideoEffect` on
// Android, iOS and macOS. This is the same shader: thin wedges rush in from
// the edges of the frame towards a centre, one in each of `uLines` equal
// slices around it, each at its own angle in its slice, its own thickness and
// reaching its own way in, and fade out. All the time each line rushes in and
// fades over its own cycle, at its own phase; on the beat they all rush in at
// once, a little apart, and fade over half a second. Each new line, a new
// cycle or a new beat, takes new values.
//
// A line's place along its ray is measured from the centre as a share of the
// way to the frame's edge, so the lines start at the edge however far it is,
// and taper to a point where they reach in. The lines cover well under a
// quarter of the picture, so they do not flash.
//
// The hash is Dave Hoskins' "hash without sine" with 3.33 in place of its
// 33.33, as the blasts use it.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How strongly the lines show, 0 to 1.
uniform float uIntensity;

// Where the lines point, as shares of the width from the left and of the
// height from the top.
uniform vec2 uCenter;

// How many lines there are around the centre.
uniform float uLines;

// The lines' colour.
uniform vec3 uColor;

// How thick the lines are, as a share of the default.
uniform float uWidth;

// How far in the longest lines reach, as a share of the way from the edge to
// the centre.
uniform float uReach;

// All the time: how many cycles of the lines have passed in the loop, and
// how many fit into it.
uniform vec2 uClock;

// On the beat: the seconds since the last beat and its number; a negative
// first value all the time.
uniform vec2 uBurst;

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

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  vec3 picture = tap(p);
  vec2 c = vec2(uCenter.x, 1.0 - uCenter.y) * uSize;
  vec2 v = p - c;
  float r = length(v);
  if (uIntensity <= 0.0 || r < 1.0) {
    fragColor = vec4(picture, 1.0);
    return;
  }
  vec2 u = v / r;
  float ex = u.x > 0.0 ? (uSize.x - c.x) / u.x : (u.x < 0.0 ? -c.x / u.x : 1.0e6);
  float ey = u.y > 0.0 ? (uSize.y - c.y) / u.y : (u.y < 0.0 ? -c.y / u.y : 1.0e6);
  float edge = max(min(ex, ey), 1.0);
  float rho = r / edge;
  float slot = 6.2831853 / uLines;
  float a = atan(v.y, v.x) + 3.1415927;
  float k0 = floor(a / slot);
  float cover = 0.0;
  for (int j = -1; j <= 1; j++) {
    float k = k0 + float(j);
    k -= uLines * floor(k / uLines);
    float age;
    float seed;
    if (uBurst.x >= 0.0) {
      age = (uBurst.x - 0.06 * hash(vec2(k, -1.0))) / 0.5;
      seed = uBurst.y;
    } else {
      float tau = uClock.x + hash(vec2(k, -2.0));
      float n = floor(tau);
      age = tau - n;
      seed = n - uClock.y * floor(n / uClock.y);
    }
    if (age >= 0.0 && age < 1.0) {
      float tip = 1.0 - uReach * (0.55 + 0.45 * hash(vec2(k + 157.0, seed)));
      float rush = min(age / 0.25, 1.0);
      rush = 1.0 - (1.0 - rush) * (1.0 - rush);
      float front = mix(1.0, tip, rush);
      float fade = 1.0 - smoothstep(0.25, 1.0, age);
      float hw = 0.15 * uWidth * slot * (0.35 + 0.65 * hash(vec2(k + 313.0, seed)))
        * max(rho - front, 0.0) / (1.0 - tip);
      float d = a - (k + 0.5 + 0.7 * (hash(vec2(k, seed)) - 0.5)) * slot;
      d -= 6.2831853 * floor(d / 6.2831853 + 0.5);
      cover = max(cover, clamp(r * (hw - abs(d)) + 0.5, 0.0, 1.0) * fade
        * clamp((rho - front) * edge, 0.0, 1.0));
    }
  }
  fragColor = vec4(mix(picture, uColor, cover * uIntensity), 1.0);
}
