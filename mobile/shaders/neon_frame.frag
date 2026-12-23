// The neon frame on a still, for its tile in the video editor's effects picker.
//
// The renderers draw the effect natively, with `NeonFrameVideoEffect` on
// Android, iOS and macOS. This is the same shader: a glowing neon tube runs
// round the picture, just inside its edge, and lights it.
//
// The tube is a rounded rectangle with a core that is nearly white and a glow
// in two widths, which gets wider and brighter with the intensity, so it swells
// when it follows the sound. Two brighter stretches wander round it by an
// eighth at most, too little to flash. The picture is darkened a little and lit
// in the tube's colour near it.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How brightly the tube glows, 0 to 1.
uniform float uIntensity;

// Seconds since the effect started.
uniform float uTime;

// How thick the tube is, as a share of the default.
uniform float uScale;

// The glow's colour.
uniform vec3 uColor;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

// Signed distance to a box of half-size b around the origin.
float box(vec2 p, vec2 b) {
  vec2 q = abs(p) - b;
  return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  vec2 c = 0.5 * uSize;
  float inset = 0.065 * s;
  float corner = 0.09 * s;
  float d = abs(box(p - c, c - inset - corner) - corner);
  float tube = 0.0065 * s * uScale * (0.7 + 0.6 * k);
  // Two brighter stretches wander round the tube, slowly enough not to flash.
  float a = atan(p.y - c.y, p.x - c.x + 0.0001);
  float run = 0.88 + 0.12 * cos(2.0 * a - 1.4 * uTime);
  float core = clamp(tube + 0.5 - d, 0.0, 1.0);
  float halo = 0.75 * exp(-max(d - tube, 0.0) / (0.016 * s * uScale)) + 0.4 * exp(-max(d - tube, 0.0) / (0.075 * s * uScale * (0.5 + 0.8 * k)));
  vec3 base = tap(p);
  vec3 color = base * (1.0 - 0.3 * k) + uColor * base * 0.5 * k * exp(-d / (0.2 * s));
  vec3 light = clamp(uColor * halo * run * k, 0.0, 1.0);
  color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - light);
  color = mix(color, mix(uColor, vec3(1.0), 0.95 * exp(-0.9 * d * d / (tube * tube))), core * min(3.0 * k, 1.0));
  fragColor = vec4(color, 1.0);
}
