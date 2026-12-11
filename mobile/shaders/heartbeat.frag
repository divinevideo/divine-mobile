// The heartbeat effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `HeartbeatVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture is pumped in
// towards its middle by [uPump], and a red vignette darkens and reddens its
// corners, deeper and a little further in as it swells by [uSwell]. Where the
// picture is dark the vignette glows red instead, so it shows on any picture.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How strong the effect is, 0 to 1.
uniform float uIntensity;

// How far the picture is pumped in, 0 to 2: the beat's pump times the punch.
uniform float uPump;

// How far the vignette has swollen, 0 to 1.
uniform float uSwell;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  if (uIntensity <= 0.0) {
    fragColor = vec4(tap(p), 1.0);
    return;
  }
  vec2 m = uSize * 0.5;
  float zoom = 1.0 + 0.04 * uIntensity * uPump;
  vec3 color = tap(m + (p - m) / zoom);
  float d = length(p / uSize * 2.0 - 1.0);
  float mask = smoothstep(0.9 - 0.1 * uSwell, 1.42, d);
  float k = uIntensity * (0.45 + 0.35 * uSwell) * mask * mask;
  float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
  color = color * mix(vec3(1.0), vec3(0.75, 0.08, 0.1), k) +
    vec3(0.3, 0.0, 0.018) * (k * (1.0 - luma));
  fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
