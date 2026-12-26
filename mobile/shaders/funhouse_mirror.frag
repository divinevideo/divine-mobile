// The funhouse mirror on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `FunhouseMirrorVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture in a wavy mirror
// that makes it thick in one place and thin in another.
//
// Two sines down the frame bend the glass. Where it bulges the picture is drawn
// wider about the middle, where it is hollow narrower, and what is missing at
// the sides there is the picture mirrored. A third sine pulls it up and down,
// and a soft sheen follows the bends.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How bent the mirror is, 0 to 1.
uniform float uIntensity;

// Seconds since the effect started, at the speed set.
uniform float uTime;

// How long the waves are, as a share of the default.
uniform float uScale;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  vec2 c = 0.5 * uSize;
  float k = uIntensity;
  float t = uTime;
  float y = p.y / uSize.y / uScale;
  // How bent the glass is here: bulging at 1, hollow at -1.
  float bend = 0.65 * sin(7.5 * y + 0.7 * t) + 0.35 * sin(12.5 * y - 0.45 * t + 1.3);
  float tall = sin(6.2831853 * y - 0.5 * t);
  vec2 q = vec2(c.x + (p.x - c.x) * (1.0 - 0.62 * k * bend), p.y);
  // Where the glass squeezes the picture, it repeats mirrored beside itself.
  q.x = uSize.x - abs(uSize.x - abs(q.x));
  q.y = c.y + (p.y - c.y) * (1.0 - 0.1 * k * max(uScale, 1.0)) + 0.045 * k * uSize.y * uScale * tall;
  float x = (p.x - c.x) / c.x;
  float sheen = exp(-(x - 0.55 * bend) * (x - 0.55 * bend) / 0.05) * (0.5 + 0.5 * bend);
  vec3 color = tap(q) * (1.0 - 0.18 * k * x * x * (1.0 - bend)) + 0.09 * k * sheen;
  color = min(color, vec3(1.0));
  fragColor = vec4(color, 1.0);
}
