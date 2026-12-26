// Water wave: a wave runs out from the middle and leaves the incoming clip
// behind it.
//
// This draws its tile in the video editor's transition picker. The renderers
// draw it natively, with `DivineClipTransitions` on Android, iOS and macOS,
// from the same shader.
//
// `behind` is how far behind the wave's crest a pixel lies. The picture turns
// from one clip into the other as the crest passes, and the ripples that trail
// it bend both, darken where they lean away from the light and glint on their
// tops. The wave rises from still water and has calmed down again by the end.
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

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec2 c = 0.5 * uSize;
  float unit = length(c);
  float k = uProgress;
  vec2 d = p - c;
  float r = length(d);
  vec2 n = d / max(r, 0.001);
  // How far behind the wave's crest the pixel lies, as a share of the way from
  // the middle to a corner.
  float behind = 1.42 * k - 0.14 - r / unit;
  float strength = smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.82, 1.0, k));
  float swell = strength * exp(-4.5 * abs(behind)) * (behind > 0.0 ? 1.0 : exp(-14.0 * abs(behind)));
  float phase = 30.0 * behind * unit / (1.15 * s);
  float slope = cos(phase) * swell;
  vec2 bent = p - 0.085 * s * slope * n;
  float turned = smoothstep(-0.03, 0.05, behind + 0.012 * slope);
  turned = max(turned, 1.0 - step(k, 0.999));
  vec3 before = outgoing(bent);
  vec3 after = incoming(bent);
  vec3 color = mix(before, after, turned * step(0.001, k));
  // Water is darker where it leans away from the light and glints on its
  // crests.
  float light = dot(n, vec2(-0.55, 0.83)) * slope;
  color *= 1.0 + 0.4 * light;
  color = mix(color, color * vec3(0.78, 0.95, 1.06), 0.7 * swell);
  float glint = pow(clamp(0.5 + 0.5 * sin(phase + 0.9), 0.0, 1.0), 14.0) * swell * (0.45 + 0.55 * clamp(dot(n, vec2(-0.55, 0.83)), 0.0, 1.0));
  color += (1.0 - clamp(color, 0.0, 1.0)) * 0.6 * glint;
  fragColor = vec4(color, 1.0);
}
