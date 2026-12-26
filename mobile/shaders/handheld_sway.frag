// The handheld sway effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `HandheldSwayVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture is moved and
// rolled about its middle by where the sway stands, and zoomed in by just
// enough that the furthest the sway goes over its loop never shows an edge
// of the frame. The renderers compute where the sway stands and how far it
// goes on the CPU, as the tile does with `HandheldSway`.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// Where the sway stands: moved to the right and up, as shares of the frame's
// shorter side, and rolled anticlockwise, in radians.
uniform vec3 uSway;

// The furthest the sway moves sideways and up or down, and rolls, over its
// loop, in the same units.
uniform vec3 uBound;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec2 m = uBound.xy * s;
  float lean = sin(uBound.z);
  float zoom = max(
    1.0 + (2.0 * m.x + (uSize.y + 2.0 * m.y) * lean) / uSize.x,
    1.0 + (2.0 * m.y + (uSize.x + 2.0 * m.x) * lean) / uSize.y
  );
  vec2 c = 0.5 * uSize;
  vec2 d = (p - c - uSway.xy * s) / zoom;
  float co = cos(uSway.z);
  float si = sin(uSway.z);
  vec2 q = c + vec2(co * d.x + si * d.y, co * d.y - si * d.x);
  fragColor = vec4(tap(q), 1.0);
}
