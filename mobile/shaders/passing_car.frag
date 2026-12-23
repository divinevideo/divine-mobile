// The passing car on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `PassingCarVideoEffect` on
// Android, iOS and macOS. This is the same shader: a dark room that the
// headlights of a car driving by sweep across, through a window.
//
// The picture is dimmed to a blue night. Once every five seconds the light of
// the window's four panes slides over it from left to right, leaning over as
// the car passes, and shows the picture in full where it falls. It comes and
// goes softly, so it does not flash.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How dark the room is, 0 (the plain picture) to 1.
uniform float uIntensity;

// Seconds since the effect started, at the speed set.
uniform float uTime;

// The headlights' colour.
uniform vec3 uColor;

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
  float k = uIntensity;
  vec3 base = tap(p);
  // The car passes once every five seconds, the light quickest when nearest.
  float way = fract(uTime / 5.0 + 0.32);
  float pass = 2.0 * way - 1.0;
  float x = (p.x - 0.5 * uSize.x) / uSize.x;
  float y = p.y / uSize.y;
  float at = 1.15 * (0.55 * pass + 0.45 * pass * pass * pass);
  float lean = 0.42 * (y - 0.5) * pass + 0.1 * (y - 0.5);
  float wide = 0.17 + 0.07 * (1.0 - pass * pass);
  float across = (x - at - lean) / wide;
  // The window's two panes throw the beam in two with a bar between.
  float soft = 0.16 + 0.1 * abs(pass);
  float beam = smoothstep(-1.0 - soft, -1.0 + soft, across) * (1.0 - smoothstep(1.0 - soft, 1.0 + soft, across));
  beam *= 1.0 - 0.75 * exp(-across * across / 0.012);
  float v = (y - 0.55 - 0.04 * pass) / 0.4;
  beam *= smoothstep(-1.12, -0.88, v) * (1.0 - smoothstep(0.88, 1.12, v)) * (1.0 - 0.7 * exp(-v * v / 0.0022));
  float spill = exp(-(x - at) * (x - at) / 0.16);
  float come = smoothstep(0.0, 0.16, way) * (1.0 - smoothstep(0.84, 1.0, way));
  float level = dot(base, vec3(0.299, 0.587, 0.114));
  vec3 night = mix(vec3(level), base, 0.45) * vec3(0.12, 0.15, 0.25);
  vec3 lit = base * uColor * (1.25 * beam + 0.22 * spill) + uColor * 0.07 * beam;
  vec3 color = mix(base, min(night + come * lit, vec3(1.0)), k);
  fragColor = vec4(color, 1.0);
}
