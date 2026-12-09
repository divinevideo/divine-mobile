// The tape rewind on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `TapeRewindVideoEffect` on
// Android, iOS and macOS: earlier and earlier frames in quick sweeps, as a
// tape searched backwards, with its tracking bands, wobble and smear. A still
// has no earlier frames, so this shader stands the still in for the one a
// sweep shows, and draws the tape over it as the native shader does, line for
// line, at the moment uTime after the effect starts.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// Seconds since the effect started, which move the bands and the wobble.
uniform float uTime;

// Which of the native noise patterns tears and snows the rows, 0 to 63.
uniform float uNoise;

// How much wider the bands tear as a sweep starts over: 1 on its first frame,
// 0.5 on its second, 0 after.
uniform float uBurst;

uniform sampler2D uTexture;

out vec4 fragColor;

float hash(vec2 q) {
  vec3 r = fract(vec3(q.xyx) * 0.1031);
  r += dot(r, r.yzx + 3.33);
  return fract((r.x + r.y) * r.z);
}

vec3 tape(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

// How much of a tracking band centred at the height c, reaching h above and
// below it, covers the height v, both shares of the frame from its bottom; a
// band that leaves the bottom comes in again at the top.
float band(float v, float c, float h) {
  return 1.0 - smoothstep(0.3 * h, h, abs(fract(v - c + 0.5) - 0.5));
}

// `tracking` is how much of a band covers the row, widened as a sweep starts
// over, and `steady` how much of the band at its usual width does; `head` is
// how close the row lies to the bottom. A band tears the row sideways by its
// own `jitter`, and only at its usual width darkens it and snows on it, so the
// burst moves no brightness.
void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float v = p.y / uSize.y;
  float row = floor(v * 240.0);
  float h = 0.03 + 0.2 * uBurst;
  float tracking = max(band(v, 0.3 - 0.45 * uTime, h), band(v, 0.8 - 0.7 * uTime, 0.6 * h));
  float steady = max(band(v, 0.3 - 0.45 * uTime, 0.03), band(v, 0.8 - 0.7 * uTime, 0.018));
  float head = 1.0 - smoothstep(0.0, 0.05, v);
  float jitter = hash(vec2(row, uNoise)) - 0.5;
  float wobble = 0.004 * sin(6.2831853 * (3.0 * v + 1.3 * uTime))
      + 0.002 * sin(6.2831853 * (11.0 * v - 2.9 * uTime));
  float shift = wobble + 0.003 * jitter + tracking * (0.02 + 0.06 * jitter)
      + head * (0.02 + 0.04 * jitter);
  float x = p.x + shift * uSize.x;
  float smear = 0.0025 * uSize.x;
  vec3 color = 0.25 * (tape(vec2(x - smear, p.y)) + 2.0 * tape(vec2(x, p.y))
      + tape(vec2(x + smear, p.y)));
  color.r = mix(color.r, tape(vec2(x - 3.0 * smear, p.y)).r, 0.5);
  color.b = mix(color.b, tape(vec2(x + 3.0 * smear, p.y)).b, 0.5);
  color = mix(color, vec3(dot(color, vec3(0.299, 0.587, 0.114))), 0.25);
  color = color * 0.9 + 0.05;
  color *= 1.0 - 0.3 * steady;
  float specks = step(0.8, hash(vec2(floor(p.x / uSize.x * 160.0), row + 61.0 * uNoise)));
  color = mix(color, vec3(0.95), 0.85 * specks * max(steady, 0.5 * head));
  fragColor = vec4(color, 1.0);
}
