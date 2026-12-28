// Ink: the incoming clip runs into the picture like ink on wet paper.
//
// This draws its tile in the video editor's transition picker. The renderers
// draw it natively, with `DivineClipTransitions` on Android, iOS and macOS,
// from the same shader.
//
// Ink runs out from a drop in the middle and five more around it, each a little
// later than the one before. Noise curls its edge and lets wisps run ahead of
// it. `inside` is how far behind the edge a pixel lies: close to it the ink is
// still thick and dark, further in it clears and the incoming clip shows.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// The size of the frames in pixels. Must be the first uniform.
uniform vec2 uSize;

// How far the transition is, from 0, only the outgoing clip, to 1, only the
// incoming one.
uniform float uProgress;

uniform sampler2D uOutgoing;
uniform sampler2D uIncoming;

out vec4 fragColor;

vec3 outgoing(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uOutgoing, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

vec3 incoming(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uIncoming, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float hash1(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 3.33);
  return fract((q.x + q.y) * q.z);
}

float noise(vec2 x) {
  vec2 i = floor(x);
  vec2 f = fract(x);
  vec2 w = f * f * (3.0 - 2.0 * f);
  float a = hash1(i);
  float b = hash1(i + vec2(1.0, 0.0));
  float c = hash1(i + vec2(0.0, 1.0));
  float d = hash1(i + vec2(1.0, 1.0));
  return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec2 c = 0.5 * uSize;
  float unit = length(c);
  float k = uProgress;
  vec2 x = p / s;
  // Ink curls as it spreads.
  vec2 curl = vec2(noise(2.6 * x + 1.1 * k), noise(2.6 * x + 19.0 - 0.9 * k)) - 0.5;
  curl += 0.45 * (vec2(noise(7.0 * x + 3.0 * curl), noise(7.0 * x + 31.0 + 3.0 * curl)) - 0.5);
  vec2 d = p - c + 0.3 * s * curl;
  float reached = length(d) / unit;
  // Where the further drops fall, spread by the golden angle, and when.
  for (int i = 1; i < 6; i++) {
    float n = float(i);
    float a = 2.3999632 * n + 0.4;
    vec2 at = vec2(cos(a), sin(a)) * sqrt(n / 6.0) * 0.9 * c;
    reached = min(reached, 0.06 + 0.055 * n + length(d - at) / unit);
  }
  float ragged = 0.6 * noise(6.0 * x + 4.0 * curl) + 0.28 * noise(17.0 * x + 5.0) + 0.12 * noise(50.0 * x + 9.0);
  // How far inside the ink's edge the pixel lies, as a share of unit.
  float inside = 1.16 * k - reached - 0.3 * max(ragged - 0.22, 0.0) - 0.015;
  float started = min(10.0 * k, 1.0);
  float ending = 1.0 - smoothstep(0.75, 1.0, k);
  float shown = max(smoothstep(-0.006, 0.006, inside) * started, 1.0 - step(k, 0.999));
  float wet = exp(-max(inside, 0.0) / 0.075) * ending;
  float wisp = exp(-max(-inside, 0.0) / 0.05) * smoothstep(0.35, 0.8, ragged) * started * ending;
  vec3 ink = mix(vec3(0.03, 0.03, 0.11), vec3(0.13, 0.07, 0.3), smoothstep(0.02, 0.12, inside));
  vec3 before = outgoing(p);
  before *= mix(vec3(1.0), vec3(0.2, 0.18, 0.42), 0.75 * wisp);
  vec3 after = incoming(p + 0.02 * s * curl * wet);
  vec3 color = mix(before, mix(after, ink, 0.95 * wet), shown);
  fragColor = vec4(color, 1.0);
}
