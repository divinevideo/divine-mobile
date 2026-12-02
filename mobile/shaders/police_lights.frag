// The police lights effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `PoliceLightsVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture is slightly
// dimmed, and a light just beyond the left edge and one just beyond the
// right edge, each a little above the middle, light it up as far as they are
// lit, with a broad glow and a brighter core, more where the picture is
// bright.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `q` is a pixel's
// distance from a light's centre in shares of the light's reach, which
// grows with the frame's width and height.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How dim the picture gets and how bright the lights are, 0 to 1.
uniform float uIntensity;

// How far the left light and the right one are lit, 0 to 1.
uniform vec2 uPulse;

// The left light's colour and the right one's.
uniform vec3 uLeft;
uniform vec3 uRight;

// How far the lights reach, as a share of the default.
uniform float uSpread;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  vec3 base = tap(p);
  vec2 reach = vec2(0.5, 0.55) * uSize * uSpread;
  float y = (p.y - 0.62 * uSize.y) / reach.y;
  vec2 qLeft = vec2((p.x + 0.1 * uSize.x) / reach.x, y);
  vec2 qRight = vec2((1.1 * uSize.x - p.x) / reach.x, y);
  float left = dot(qLeft, qLeft);
  float right = dot(qRight, qRight);
  vec3 light = uPulse.x * (0.8 * exp(-left) + 0.7 * exp(-5.0 * left)) * uLeft;
  light += uPulse.y * (0.8 * exp(-right) + 0.7 * exp(-5.0 * right)) * uRight;
  vec3 lit = base * (1.0 - 0.3 * uIntensity) + uIntensity * light * (0.4 + 0.8 * base);
  fragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
