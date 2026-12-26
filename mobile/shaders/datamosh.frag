// The datamosh on a still, for its tile in the video editor's effects picker.
//
// The renderers draw the effect natively, with `DatamoshVideoEffect` on
// Android, iOS and macOS: an earlier frame, the reference, is carried along by
// the motion of each block of the picture over three steps to the current
// frame, so moving parts drag their pixels along and what they leave behind
// is not refreshed. A still has neither earlier frames nor motion, so this
// shader stands the still in for the reference and has the middle of the
// picture slide to the right, uShift of its shorter side each step, while the
// edges stay; the blocks in between drag the pixels beside them along, and
// tear along the block edges, as natively.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the middle of the picture slides each step, as a share of its
// shorter side.
uniform float uShift;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

// The grid has 60 blocks along the frame's longer side, and along the other as
// many as keep the blocks about square, as natively. `x` follows the blocks
// back one step at a time, as natively.
void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float shorter = min(uSize.x, uSize.y);
  float longer = max(uSize.x, uSize.y);
  float blocks = clamp(floor(60.0 * shorter / longer + 0.5), 1.0, 60.0);
  vec2 grid = uSize.x >= uSize.y ? vec2(60.0, blocks) : vec2(blocks, 60.0);
  vec2 block = uSize / grid;
  vec2 x = p;
  for (int k = 0; k < 3; k++) {
    vec2 b = clamp(floor(x / block), vec2(0.0), grid - 1.0);
    vec2 centre = (b + 0.5) * block - 0.5 * uSize;
    float moving = 1.0 - smoothstep(0.15, 0.4, length(centre) / shorter);
    x -= vec2(uShift * shorter * moving, 0.0);
  }
  fragColor = vec4(tap(x), 1.0);
}
