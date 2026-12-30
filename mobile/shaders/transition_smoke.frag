// Smoke: a bank of smoke rolls up over the outgoing clip and thins out over the
// incoming one.
//
// This draws its tile in the video editor's transition picker. The renderers
// draw it natively, with `DivineClipTransitions` on Android, iOS and macOS,
// from the same shader.
//
// The bank is widest halfway up the frame when the transition is halfway, and
// the clips change over inside it, where nothing shows through. Noise that is
// bent by noise of its own gives it billows, which turn over as they rise and
// are lit from above.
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

// How thick the smoke is at x, billow by billow, 0 to 1.
float billows(vec2 x) {
  float sum = 0.0;
  float share = 0.5;
  for (int i = 0; i < 5; i++) {
    sum += share * noise(x);
    x = vec2(1.62 * x.x + 1.21 * x.y, 1.62 * x.y - 1.21 * x.x) + 5.3;
    share *= 0.52;
  }
  return sum;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float k = uProgress;
  vec2 x = p / s;
  // The billows rise with the bank and turn over.
  vec2 y = 2.4 * x - vec2(0.0, 2.2 * k);
  vec2 bend = vec2(billows(y + vec2(0.0, 0.7 * k)), billows(y + vec2(5.2, 1.3 - 0.6 * k))) - 0.5;
  float thick = billows(y + 0.9 * bend);
  float over = billows(y + 0.9 * bend + vec2(-0.13, 0.3));
  // How far below the middle of the bank the pixel lies, in heights.
  float up = p.y / uSize.y + 0.16 * bend.x;
  float below = mix(-0.75, 1.75, k) - up;
  float body = 1.0 - smoothstep(0.16, 0.74, abs(below) + 0.9 * (0.5 - thick));
  float veil = smoothstep(0.0, 0.55, body) * smoothstep(0.0, 0.06, k) * (1.0 - smoothstep(0.94, 1.0, k));
  vec3 smoke = mix(vec3(0.5, 0.52, 0.58), vec3(0.95, 0.95, 0.96), clamp(0.56 + 1.5 * (thick - over) + 1.1 * (thick - 0.5), 0.0, 1.0));
  // It drags the picture along a little where it is thin.
  vec2 pull = 0.05 * s * bend * veil;
  vec3 seen = mix(outgoing(p + pull), incoming(p + pull), smoothstep(-0.07, 0.07, below + 0.2 * (thick - 0.5)) * step(0.001, k));
  if (k >= 0.999) seen = incoming(p);
  fragColor = vec4(mix(seen, smoke, veil), 1.0);
}
