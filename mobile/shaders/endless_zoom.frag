// The endless zoom on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `EndlessZoomVideoEffect` on
// Android, iOS and macOS. This is the same shader: a print of the picture lies
// in the middle of the picture, with a print of its own in it, and so on, and
// the eye flies into it for ever.
//
// One step of the flight takes the frame onto the print in it: it shrinks by
// `uShare`, turns by `uTwist` and moves to `uCenter`. A flight that is `uPhase`
// of a step in looks at the picture through that share of the step, about the
// one point the step leaves where it is, so a whole step looks as none does and
// the flight goes on without a jump. A point on the print is taken to where it
// lies on the picture, as often as it falls on one; a point off the picture, as
// a turned view has in its corners, lies on the picture this one is a print in.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How much of the picture gives way to the flight, 0 to 1.
uniform float uIntensity;

// How large the print is, as a share of the frame.
uniform float uShare;

// How far into a step the flight is, 0 to 1.
uniform float uPhase;

// How far a print is turned in its picture, in radians.
uniform float uTwist;

// The middle of the print, as shares of the frame from its top left.
uniform vec2 uCenter;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

// q turned by the angle whose cosine and sine are a.
vec2 turned(vec2 q, vec2 a) {
  return vec2(a.x * q.x - a.y * q.y, a.y * q.x + a.x * q.y);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec2 c = 0.5 * uSize;
  vec3 plain = tap(p);
  vec2 a = vec2(cos(uTwist), sin(uTwist));
  vec2 o = vec2(uCenter.x - 0.5, 0.5 - uCenter.y) * uSize;
  // The point a step leaves where it is: x = o + share * turned(x).
  vec2 m = vec2(1.0 - uShare * a.x, uShare * a.y);
  vec2 still = vec2(m.x * o.x - m.y * o.y, m.y * o.x + m.x * o.y) / dot(m, m);
  float near0 = pow(uShare, uPhase);
  vec2 b = vec2(cos(uTwist * uPhase), sin(uTwist * uPhase));
  float rim = 0.011 * s;
  vec3 sum = vec3(0.0);
  for (int i = 0; i < 4; i++) {
    vec2 at = i == 0 ? vec2(-0.125, -0.375) : (i == 1 ? vec2(0.375, -0.125) : (i == 2 ? vec2(0.125, 0.375) : vec2(-0.375, 0.125)));
    vec2 x = still + near0 * turned(p + at - c - still, b);
    // Off the picture: on the one it is a print in.
    for (int n = 0; n < 3; n++) {
      vec2 off = abs(x) - c;
      if (max(off.x, off.y) <= 0.0) break;
      x = o + uShare * turned(x, a);
    }
    float shade = 1.0;
    for (int n = 0; n < 7; n++) {
      vec2 y = turned(x - o, vec2(a.x, -a.y)) / uShare;
      vec2 off = abs(y) - c;
      if (max(off.x, off.y) > 0.0) {
        // The shadow the print casts on the picture it lies on.
        vec2 q = abs(y - vec2(0.0, -0.02 * s)) - c;
        float away = length(max(q, vec2(0.0)));
        shade = 1.0 - 0.5 * exp(-away / (0.05 * s));
        break;
      }
      x = y;
    }
    vec2 inside = c - abs(x);
    float edge = min(inside.x, inside.y);
    // Prints have a white border.
    vec3 seen = tap(x + c) * shade;
    sum += mix(vec3(0.97, 0.96, 0.94), seen, step(rim, edge));
  }
  fragColor = vec4(mix(plain, 0.25 * sum, uIntensity), 1.0);
}
