// The cyberpunk and vaporwave looks on a still, for their tiles in the video
// editor's effects picker.
//
// The renderers draw the looks natively, with `StylizedLookVideoEffect` on
// Android, iOS and macOS. This is the same shader. Each look grades every
// colour by its brightness: it sets the black and white points and the
// contrast, keeps part of the colour, tints it from a ramp of three colours
// running from the shadows to the highlights and saturates or mutes the
// result, all without moving its brightness, then maps it between a floor and
// a ceiling. A soft glow spreads from the brightest parts on top.
//
// Cyberpunk: deep blacks and high contrast, teal shadows, violet mids and hot
// pink highlights, vivid, with a strong pink glow round the lights.
// Vaporwave: lifted lavender blacks and low contrast, lavender shadows, pink
// mids and turquoise highlights, muted to pastel, with a wide, faint haze.
//
// The glow sums 32 taps spread over a disc on a golden-angle spiral, each
// counted by how far it is above the look's glow threshold and less towards
// the edge of the disc. The spiral is turned by a fixed noise per pixel, so a
// small light spreads into a soft, slightly grainy halo rather than a ring of
// copies; the noise depends only on the position, so it holds still.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How much of the look is mixed over the picture, 0 to 1.
uniform float uIntensity;

// Which look: 0 for cyberpunk, 1 for vaporwave.
uniform float uStyle;

uniform sampler2D uTexture;

out vec4 fragColor;

// The cosine and sine of the golden angle, by which each glow tap turns from
// the one before.
const float kTurnCos = -0.7373688;
const float kTurnSin = 0.6754903;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float luma(vec3 c) {
  return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// The cyberpunk value a, or the vaporwave value b.
float pick(float a, float b) {
  return mix(a, b, uStyle);
}

vec3 pick3(vec3 a, vec3 b) {
  return mix(a, b, uStyle);
}

// c graded by the look, before the glow.
vec3 grade(vec3 c) {
  float black = pick(0.07, 0.0);
  float white = pick(0.95, 1.0);
  vec3 x = clamp((c - black) / (white - black), 0.0, 1.0);
  // A positive contrast bends the tones into an S, a negative one flattens
  // them.
  x = clamp(mix(x, x * x * (3.0 - 2.0 * x), pick(0.6, -0.4)), 0.0, 1.0);
  float y = luma(x);
  vec3 tint = mix(
    mix(pick3(vec3(0.0, 0.65, 0.9), vec3(0.55, 0.35, 0.95)),
        pick3(vec3(0.4, 0.3, 1.0), vec3(1.0, 0.5, 0.8)),
        smoothstep(pick(0.2, 0.1), pick(0.5, 0.4), y)),
    pick3(vec3(1.0, 0.2, 0.7), vec3(0.35, 0.95, 0.95)),
    smoothstep(0.5, 0.85, y));
  // Neither the tint nor the saturation moves the brightness; the tint fades
  // out into black, so the blacks stay neutral, and eases off towards white.
  float tinted = smoothstep(0.0, 0.08, y) * (1.0 - 0.5 * smoothstep(0.85, 1.0, y));
  vec3 toned = mix(vec3(y), x, pick(0.8, 0.55)) +
    (tint - luma(tint)) * (pick(0.5, 0.65) * tinted);
  vec3 vivid = clamp(vec3(y) + (toned - y) * pick(1.35, 0.85), 0.0, 1.0);
  return mix(pick3(vec3(0.0, 0.0, 0.015), vec3(0.17, 0.11, 0.25)),
             pick3(vec3(1.0), vec3(0.94, 0.96, 0.98)),
             vivid);
}

// The light glowing round p from the picture's brightest parts, within
// radius pixels: the further a tap's brightness is from threshold towards
// white, the more it adds.
vec3 glowAt(vec2 p, float radius, float threshold) {
  float jitter = fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
  float angle = 6.2831853 * jitter;
  vec2 dir = vec2(cos(angle), sin(angle));
  vec3 sum = vec3(0.0);
  for (int i = 0; i < 32; i++) {
    float t = (float(i) + 0.5) / 32.0;
    vec3 c = tap(p + dir * (radius * sqrt(t)));
    sum += c * (smoothstep(threshold, 1.0, luma(c)) * (1.0 - t));
    dir = vec2(dir.x * kTurnCos - dir.y * kTurnSin, dir.x * kTurnSin + dir.y * kTurnCos);
  }
  // The weights 1 - t add up to 16.
  return sum / 16.0;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec3 base = tap(p);
  vec3 graded = grade(base);
  vec3 light = glowAt(p, pick(0.035, 0.06) * s, pick(0.75, 0.55));
  vec3 glowTint = pick3(vec3(1.0, 0.3, 0.85), vec3(0.92, 0.88, 1.0));
  vec3 glow = mix(light, glowTint * (luma(light) / luma(glowTint)), 0.5) * pick(0.75, 0.45);
  vec3 look = 1.0 - (1.0 - graded) * (1.0 - clamp(glow, 0.0, 1.0));
  fragColor = vec4(mix(base, look, uIntensity), 1.0);
}
