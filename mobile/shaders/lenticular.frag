// The lenticular card on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `LenticularVideoEffect` on
// Android, iOS and macOS: a ribbed postcard that shows the current picture
// tilted one way and the one from a moment ago tilted the other. A still has no
// earlier frames, so this shader stands the still in for them, shifted as if
// the picture had moved to the left, uShift of its width each frame; the rest
// is the same shader.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How strongly the ribs show, 0 to 1.
uniform float uStrength;

// How far the card is tilted: at -1 it shows the current picture, at 1 the
// earlier one.
uniform float uTilt;

// How wide the ribs are, as a share of the default.
uniform float uScale;

// How far the picture moves each frame, as a share of its width.
uniform float uShift;

// How far back the earlier picture lies, as a share of the default twelve
// frames.
uniform float uDelay;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

// The picture a moment ago.
vec3 earlier(vec2 q) {
  return tap(q + vec2(12.0 * uDelay * uShift * uSize.x, 0.0));
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float k = min(2.0 * uStrength, 1.0);
  float pitch = 0.021 * s * uScale;
  float rib = floor(p.x / pitch);
  float lens = p.x / pitch - rib - 0.5;
  float across = p.x / uSize.x - 0.5;
  // Which of the two pictures the ribs show here: the current one below 0,
  // the earlier one above.
  float seen = 1.5 * uTilt + 0.9 * across + 0.42 * lens;
  float turned = smoothstep(-0.14, 0.14, seen);
  // Every rib magnifies the strip under it, and the two pictures lie at
  // different depths, so they slide against each other as the card tilts.
  vec2 q = vec2((rib + 0.5 + lens * (1.0 - 0.55 * k)) * pitch, p.y);
  vec2 slide = vec2(0.012 * s * k * uTilt, 0.0);
  vec3 now = tap(q + slide);
  vec3 late = earlier(q - slide);
  vec3 color = mix(now, late, turned * k);
  float valley = 4.0 * lens * lens;
  color *= 1.0 - 0.3 * uStrength * valley * valley;
  float gleam = lens - 0.3 * uTilt;
  float band = across - 0.55 * uTilt;
  float sheen = exp(-70.0 * gleam * gleam) * (0.35 + 0.65 * exp(-14.0 * band * band));
  vec3 tint = 0.5 + 0.5 * cos(6.2831853 * (1.6 * across - 0.8 * uTilt + vec3(0.0, 0.33, 0.67)));
  float edge = 4.0 * turned * (1.0 - turned);
  color += (1.0 - clamp(color, 0.0, 1.0)) * uStrength * (0.3 * sheen + 0.22 * edge * tint);
  fragColor = vec4(color, 1.0);
}
