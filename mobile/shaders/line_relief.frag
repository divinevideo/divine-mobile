// The line relief on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `LineReliefVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture as lines across
// black, which its bright parts lift into a mountain range.
//
// The lines lie 2.4% of the shorter side apart, and the brightness under each
// lifts it by up to nine times that. Each hides what lies behind it, so a pixel
// looks at the twelve lines that can reach it, from the nearest back, until one
// covers it. A steep line is drawn wider, so it keeps its thickness.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How high the bright parts lift the lines, 0 to 1.
uniform float uIntensity;

// How far apart the lines lie, as a share of the default.
uniform float uScale;

// The lines' colour.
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
  float gap = max(0.024 * s * uScale, 5.0);
  float pen = max(0.07 * gap, 0.6);
  float lift = 9.0 * gap * uIntensity;
  float first = floor(p.y / gap) - 10.0;
  float ink = 0.0;
  float open = 1.0;
  // From the nearest line back: each hides what is behind and below it.
  for (int i = 0; i < 12; i++) {
    float y = (first + float(i)) * gap;
    float a = dot(tap(vec2(p.x - gap, y)), vec3(0.299, 0.587, 0.114));
    float m = dot(tap(vec2(p.x, y)), vec3(0.299, 0.587, 0.114));
    float b = dot(tap(vec2(p.x + gap, y)), vec3(0.299, 0.587, 0.114));
    float level = 0.25 * (a + b) + 0.5 * m;
    float d = p.y - y - lift * level * sqrt(level);
    float slope = 0.75 * lift * sqrt(level) * (b - a) / gap;
    float wide = pen * min(sqrt(1.0 + slope * slope), 5.0) + 0.5;
    ink += open * clamp(wide - abs(d), 0.0, 1.0) * (0.45 + 0.55 * level);
    open *= 1.0 - clamp(wide - d, 0.0, 1.0);
  }
  vec3 color = mix(tap(p), uColor * min(ink, 1.0), min(2.0 * uIntensity, 1.0));
  fragColor = vec4(color, 1.0);
}
