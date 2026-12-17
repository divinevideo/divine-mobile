// The slow zoom effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `SlowZoomVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture is zoomed in
// about the middle of what shows. The renderers work out how far it is zoomed
// and where that middle lies on the CPU, as the tile does with `SlowZoom`, so
// every edge of what shows stays inside the frame.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the picture is zoomed in, 1 or more.
uniform float uZoom;

// The middle of what shows, as shares of the width from the left and of the
// height from the top.
uniform vec2 uFocus;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  vec2 c = vec2(uFocus.x, 1.0 - uFocus.y) * uSize;
  fragColor = vec4(tap(c + (p - 0.5 * uSize) / uZoom), 1.0);
}
