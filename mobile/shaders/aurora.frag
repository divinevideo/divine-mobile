// The aurora effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `AuroraVideoEffect` on
// Android, iOS and macOS. This is the same shader: three curtains of green
// light, violet towards their tops, hang over the upper part of the picture,
// ripple and drift sideways, and are added with a screen blend.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. Across, the curtains
// are measured in the frame's shorter side `s`; down, in shares of its height.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How strong the light is, 0 to 1.
uniform float uIntensity;

// Seconds since the effect started.
uniform float uTime;

// How far the light's colours turn around the colour wheel, as the cosine and
// sine of the angle: (1, 0) keeps them.
uniform vec2 uHue;

// How far down the front curtain hangs, as a share of the height from the
// top.
uniform float uReach;

// How fast the curtains ripple and drift, as a share of the default; 0 holds
// them still.
uniform float uSpeed;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

// c turned around the grey axis of the colour cube by the angle whose cosine
// and sine hue holds.
vec3 turnHue(vec3 c, vec2 hue) {
  vec3 k = vec3(0.57735);
  return c * hue.x + cross(k, c) * hue.y + k * dot(k, c) * (1.0 - hue.x);
}

// One curtain at x across and d down, whose lower edge waves around edge
// down from the top: a bright green rim along that edge, a green glow fading
// up over rise and violet above it fading up more slowly, cut off softly just
// below the edge and combed into upright rays. phase sets it apart from the
// others.
vec3 curtain(float x, float d, float t, float edge, float rise, float phase) {
  float wave = 0.5 * sin(1.3 * x + 0.21 * t + phase) +
    0.32 * sin(3.1 * x - 0.33 * t + 2.0 * phase) +
    0.18 * sin(7.7 * x + 0.57 * t + 3.0 * phase);
  float h = edge * (1.0 + 0.3 * wave) - d;
  float below = max(-h, 0.0) / (0.05 * edge);
  float above = max(h, 0.0) / rise;
  float comb = 0.5 + 0.5 * sin(37.0 * x + 2.5 * sin(5.3 * x + 0.5 * t + phase) + 0.9 * t);
  float fine = 0.5 + 0.5 * sin(83.0 * x - 1.3 * t + 2.0 * phase);
  float rays = 0.35 + 0.45 * comb * comb + 0.2 * fine;
  float along = 0.55 + 0.45 * sin(2.3 * x - 0.29 * t + 4.0 * phase);
  vec3 green = vec3(0.2, 1.0, 0.55) * (exp(-above) * (0.7 + 0.6 * exp(-6.0 * above)));
  vec3 violet = vec3(0.7, 0.3, 1.0) * (0.6 * smoothstep(0.3, 1.6, above) * exp(-0.4 * above));
  return (green + violet) * (exp(-below * below) * rays * along);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float x = p.x / min(uSize.x, uSize.y);
  float d = 1.0 - p.y / uSize.y;
  float t = uTime * uSpeed;
  vec3 light = curtain(x, d, t, uReach, 0.3 * uReach, 0.0) +
    0.75 * curtain(0.83 * x + 0.37, d, t, 0.72 * uReach, 0.26 * uReach, 1.7) +
    0.55 * curtain(1.21 * x - 0.61, d, t, 0.5 * uReach, 0.22 * uReach, 3.9);
  light += vec3(0.28, 0.16, 0.55) * (0.3 * exp(-2.0 * d / uReach));
  vec3 lit = clamp(turnHue(light, uHue) * uIntensity, 0.0, 1.0);
  vec3 base = tap(p);
  fragColor = vec4(1.0 - (1.0 - base) * (1.0 - lit), 1.0);
}
