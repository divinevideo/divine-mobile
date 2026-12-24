// The time mirror on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `TimeMirrorVideoEffect` on
// Android, iOS and macOS: the right half is the left half mirrored, as it was
// 0.4 seconds earlier. A still has no earlier frames, so this shader stands the
// still in for them, shifted as if the picture had moved to the right, uShift
// of its width each frame.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the mirrored half shows over the picture's own, 0 to 1.
uniform float uStrength;

// How far the picture moves each frame, as a share of its width.
uniform float uShift;

// How far back the mirrored half lags, as a share of the default twelve
// frames.
uniform float uDelay;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  vec3 now = tap(p);
  vec3 late = tap(vec2(uSize.x - p.x + 12.0 * uDelay * uShift * uSize.x, p.y));
  float right = clamp(p.x - 0.5 * uSize.x + 0.5, 0.0, 1.0);
  fragColor = vec4(mix(now, late, right * uStrength), 1.0);
}
