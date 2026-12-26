// The frozen window effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `FrozenWindowVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture in the window of
// an old computer that has hung: the window drifts about a teal desktop and
// leaves frozen copies of itself behind.
//
// The window shrinks from the whole frame, so the picture in it is never
// stretched, only cropped to fit under the title bar. It follows two slow
// sines, one across and one up, that keep it within the frame. The copies stand
// where it was a ninth of a second apart, so each stays put until it is the
// oldest and vanishes. They show the current picture, dimmed title bars apart,
// since a frozen one would need an earlier frame for each.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How small the window gets, 0 (the whole frame) to 1.
uniform float uIntensity;

// Seconds since the effect started, at the speed set.
uniform float uTime;

// How many copies trail the window, as a share of the default eight.
uniform float uTrail;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  vec2 c = 0.5 * uSize;
  vec2 b = c * (1.0 - 0.4 * k);
  float shown = min(4.0 * k, 1.0);
  float rim = 0.007 * s * shown;
  float bar = 0.06 * s * shown;
  vec2 inner = vec2(b.x - rim, b.y - rim - 0.5 * bar);
  float zoom = min(c.x / inner.x, c.y / inner.y);
  float count = floor(8.0 * uTrail + 0.5);
  float beat = floor(uTime * 9.0);
  vec3 color = vec3(0.0, 0.42, 0.44);
  // From the oldest copy to the window itself, which alone moves smoothly.
  for (int i = 0; i <= 16; i++) {
    float age = 16.0 - float(i);
    if (age > count) continue;
    float t = age < 0.5 ? uTime : (beat + 1.0 - age) / 9.0;
    vec2 d = p - c - (c - b) * vec2(sin(1.1 * t), sin(1.63 * t + 0.7));
    float cover = clamp(0.5 - max(abs(d.x) - b.x, abs(d.y) - b.y), 0.0, 1.0);
    if (cover <= 0.0) continue;
    vec3 face = tap(c + (d + vec2(0.0, 0.5 * bar)) * zoom);
    float top = b.y - rim - d.y;
    if (top < bar) {
      face = mix(vec3(0.0, 0.0, 0.5), vec3(0.06, 0.52, 0.82), clamp(0.5 + 0.5 * d.x / b.x, 0.0, 1.0));
      if (age > 0.5) face = vec3(0.5) * (0.75 + 0.5 * face.g);
      vec2 e = vec2(b.x - rim - 0.5 * bar - d.x, top - 0.5 * bar);
      float key = max(abs(e.x), abs(e.y)) - 0.36 * bar;
      float cross = max(abs(abs(e.x) - abs(e.y)) - 0.07 * bar, max(abs(e.x), abs(e.y)) - 0.2 * bar);
      face = mix(face, vec3(0.76), clamp(0.5 - key, 0.0, 1.0));
      face = mix(face, vec3(0.05), clamp(0.5 - cross, 0.0, 1.0));
    }
    float out0 = max(abs(d.x) - b.x, abs(d.y) - b.y) + rim;
    float lit = step(d.x + b.x, rim) + step(b.y - d.y, rim);
    face = mix(face, lit > 0.5 ? vec3(0.9) : vec3(0.38), clamp(out0 + 0.5, 0.0, 1.0) * shown);
    color = mix(color, face, cover);
  }
  fragColor = vec4(color, 1.0);
}
