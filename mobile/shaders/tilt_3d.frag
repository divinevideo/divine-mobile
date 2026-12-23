// The 3D tilt effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `Tilt3dVideoEffect` on Android,
// iOS and macOS. This is the same shader: the picture floats as a card in front
// of a dark, blurred copy of itself and slowly tilts back and forth, with a
// sheen that slides across it.
//
// The card is a plane that turns about its upright and its level axis, seen in
// perspective from 2.6 times the shorter side away. Its shadow falls away from
// the side that comes nearer.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the card stands off, 0 to 1.
uniform float uIntensity;

// How far the card is turned about its upright and its level axis, in radians.
uniform vec2 uTilt;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

// The picture behind the card: far out of focus and dark.
vec3 backdrop(vec2 p, vec2 size, float s) {
  vec2 c = 0.5 * size;
  vec2 q = c + 0.8 * (p - c);
  vec3 sum = vec3(0.0);
  vec2 dir = vec2(1.0, 0.0);
  float jitter = fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
  for (int i = 0; i < 24; i++) {
    sum += tap(q + 0.13 * s * sqrt((float(i) + jitter) / 24.0) * dir);
    dir = vec2(-0.73736888 * dir.x - 0.67549029 * dir.y, 0.67549029 * dir.x - 0.73736888 * dir.y);
  }
  return sum / 24.0 * 0.5;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  vec2 c = 0.5 * uSize;
  // The card turns by the angles in uTilt about its upright and its level
  // axis, 2.6 shorter sides away from the eye.
  float far = 2.6 * s;
  float cy = cos(uTilt.x);
  float sy = sin(uTilt.x);
  float cx = cos(uTilt.y);
  float sx = sin(uTilt.y);
  vec3 right = vec3(cy, 0.0, -sy);
  vec3 up = vec3(sy * sx, cx, cy * sx);
  vec3 facing = vec3(sy * cx, -sx, cy * cx);
  float scale = 1.0 - 0.2 * k;
  vec3 eye = vec3(0.0, 0.0, -far);
  vec3 ray = vec3(p - c, far);
  vec3 hit = eye + ray * (far * facing.z / max(dot(ray, facing), 0.001));
  vec2 q = vec2(dot(hit, right), dot(hit, up)) / scale;
  float corner = 0.045 * s * k;
  vec2 m = abs(q) - c + corner;
  float d = length(max(m, vec2(0.0))) + min(max(m.x, m.y), 0.0) - corner;
  float cover = k <= 0.0 ? 1.0 : clamp(0.5 - d * scale, 0.0, 1.0);
  // Its shadow falls away from the side that comes nearer.
  vec2 fallen = p - c - s * k * vec2(0.09 * sy, -0.035 - 0.09 * sx);
  vec2 n = abs(fallen) - scale * c + 0.05 * s;
  float below = length(max(n, vec2(0.0))) + min(max(n.x, n.y), 0.0) - 0.05 * s;
  vec3 color = vec3(0.0);
  if (cover < 1.0) {
    color = backdrop(p, uSize, s) * (1.0 - 0.6 * (1.0 - smoothstep(-0.06 * s, 0.07 * s, below)));
  }
  vec3 card = tap(c + q);
  // A sheen slides across as the card turns.
  float sheen = (q.x + 0.5 * q.y) / s + 2.4 * sy - 1.2 * sx;
  card += k * 0.13 * exp(-sheen * sheen / 0.05);
  card *= 1.0 - k * 0.22 * clamp(0.6 * sy + sx, -0.4, 0.8);
  card += k * 0.22 * (1.0 - smoothstep(0.0, 0.006 * s, -d));
  fragColor = vec4(mix(color, clamp(card, 0.0, 1.0), cover), 1.0);
}
