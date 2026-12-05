// The clone trail on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `CloneTrailVideoEffect` on
// Android, iOS and macOS: earlier frames a fixed number of frames apart, each
// drawn where it stands out from the background, the newer over the older and
// the current frame's moving parts over them all. A still has neither earlier
// frames nor a moving subject, so this shader cuts a disc from the middle of
// the still as the subject and has it walk to the right, uShift of the
// picture's width each frame. Its clones stand where it was uInterval,
// 2 * uInterval, ... frames back, over the still as the background. A soft
// shadow sets each one off from what lies behind it, as a real subject's own
// edges would.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How many clones follow the subject, 2 to 6.
uniform float uCopies;

// How far the subject walks each frame, as a share of the picture's width.
uniform float uShift;

// How far apart in time the clones follow, as a share of the default five
// frames.
uniform float uSpacing;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

// Copy k is the subject k intervals back, the subject itself copy 0. The
// subject stands at 72% of the width now, so six clones five frames apart fit
// to its left. The oldest copy is drawn first, so the newer ones cover it.
void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  vec2 middle = 0.5 * uSize;
  float radius = 0.2 * min(uSize.x, uSize.y);
  float interval = clamp(floor(5.0 * uSpacing + 0.5), 2.0, 10.0);
  vec3 color = tap(p);
  for (int i = 0; i <= 6; i++) {
    float k = 6.0 - float(i);
    if (k <= uCopies) {
      vec2 at = vec2((0.72 - k * interval * uShift) * uSize.x, middle.y);
      float d = length(p - at);
      color *= 1.0 - 0.4 * (1.0 - smoothstep(radius, 1.3 * radius, d));
      float inside = 1.0 - smoothstep(radius - 1.0, radius + 1.0, d);
      color = mix(color, tap(middle + p - at), inside);
    }
  }
  fragColor = vec4(color, 1.0);
}
