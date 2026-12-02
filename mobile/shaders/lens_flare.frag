// The lens flare effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `LensFlareVideoEffect` on
// Android, iOS and macOS: two passes read every pixel of the frame to find
// its brightest spot, and their shader draws the flare there. A tile shader
// runs in a single pass, so here every pixel finds the brightest spot by
// itself, the same way, from fewer points. The flare itself is the
// renderers' line for line: a glow, a six-pointed star, a streak, a rainbow
// ring and ghosts along the line through the middle of the frame, added
// with a screen blend.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `l` is the longer
// side and `s` the flare's scale. The search reads 16 by 9 points spread
// evenly over the frame, the 16 along its longer side, and weighs each by
// `e^(48 · (luma - 1))`, a little more the higher up it lies, so the
// brightest of them count by far the most. Around their weighted centre it
// reads 5 by 5 points half a cell apart, weighed by `e^(64 · (luma - 1))`
// and less the further out they lie, and around theirs 3 by 3 points a sixth
// of a cell apart, weighed the same way; their weighted centre is the light,
// and their weighted brightness how bright it is. A light whose glow is much
// smaller than a cell can fall between the points of the first step and be
// missed, which the renderers' search, reading every pixel, cannot; on the
// tile's still that does no harm.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How bright the flare is, 0 to 1.
uniform float uIntensity;

// The colour of the glow, the star and the streak.
uniform vec3 uColor;

// How large the flare is, as a share of the default.
uniform float uFlareSize;

// How dim the brightest spot may be and still flare: 0.5 is the default.
uniform float uSensitivity;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

// Red at 0, through yellow, green and cyan, to blue at 2/3.
vec3 spectrum(float x) {
  return clamp(abs(fract(x + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

// A ghost of the aperture: a soft-edged disc of `radius`, brighter towards
// its rim.
float ghost(vec2 p, vec2 centre, float radius) {
  float x = length(p - centre) / radius;
  return (0.55 + 0.45 * smoothstep(0.3, 0.95, x)) * (1.0 - smoothstep(0.85, 1.0, x));
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  vec3 base = tap(p);
  float l = max(uSize.x, uSize.y);
  float tall = step(uSize.x, uSize.y);
  vec3 found = vec3(0.0);
  for (int a = 0; a < 16; a++) {
    for (int b = 0; b < 9; b++) {
      vec2 g = (vec2(float(a), float(b)) + 0.5) / vec2(16.0, 9.0);
      vec2 q = mix(g, g.yx, tall) * uSize;
      float w = exp(48.0 * (luma(tap(q)) - 1.0) + 1.5 * q.y / uSize.y);
      found += vec3(q * w, w);
    }
  }
  vec2 seed = found.xy / max(found.z, 1e-30);
  float stride = l / 32.0;
  vec3 near = vec3(0.0);
  for (int j = 0; j < 5; j++) {
    for (int i = 0; i < 5; i++) {
      vec2 o = vec2(float(i), float(j)) - 2.0;
      vec2 q = clamp(seed + o * stride, vec2(0.5), uSize - 0.5);
      float w = exp(64.0 * (luma(tap(q)) - 1.0) - 0.3 * dot(o, o));
      near += vec3(q * w, w);
    }
  }
  vec2 rough = near.xy / max(near.z, 1e-30);
  float fine = l / 96.0;
  vec3 spot = vec3(0.0);
  float bright = 0.0;
  for (int j = 0; j < 3; j++) {
    for (int i = 0; i < 3; i++) {
      vec2 o = vec2(float(i), float(j)) - 1.0;
      vec2 q = clamp(rough + o * fine, vec2(0.5), uSize - 0.5);
      float v = luma(tap(q));
      float w = exp(64.0 * (v - 1.0) - 0.3 * dot(o, o));
      spot += vec3(q * w, w);
      bright += v * w;
    }
  }
  vec2 light = spot.xy / max(spot.z, 1e-30);
  float threshold = 1.0 - 0.4 * uSensitivity;
  float shown = uIntensity * smoothstep(threshold - 0.25, threshold, bright / max(spot.z, 1e-30));
  if (shown <= 0.0) {
    fragColor = vec4(base, 1.0);
    return;
  }
  float s = l * uFlareSize;
  vec2 d = p - light;
  float r = length(d);
  float glow = exp(-r * r / (0.0009 * s * s)) + 0.35 * exp(-r / (0.07 * s));
  float c = abs(cos(3.0 * atan(d.y, abs(d.x) + 0.001)));
  float c4 = c * c * c * c;
  float star = 0.45 * c4 * c4 * c4 * exp(-r / (0.06 * s));
  float streak = 0.8 * exp(-abs(d.y) / (0.004 * s)) * exp(-abs(d.x) / (0.28 * s));
  float edge = (r - 0.16 * s) / (0.018 * s);
  float ring = 0.22 * exp(-edge * edge);
  vec2 axis = 0.5 * uSize - light;
  vec3 ghosts = vec3(0.35, 1.0, 0.55) * 0.12 * ghost(p, light + 0.45 * axis, 0.035 * s);
  ghosts += vec3(1.0, 0.75, 0.4) * 0.22 * ghost(p, light + 0.8 * axis, 0.012 * s);
  ghosts += vec3(0.7, 0.45, 1.0) * 0.08 * ghost(p, light + 1.3 * axis, 0.08 * s);
  ghosts += vec3(0.4, 0.65, 1.0) * 0.06 * ghost(p, light + 1.7 * axis, 0.13 * s);
  ghosts += vec3(1.0, 0.5, 0.3) * 0.12 * ghost(p, light + 2.0 * axis, 0.045 * s);
  vec3 flare = uColor * (glow + star + streak) + ring * spectrum(0.33 - 0.33 * clamp(edge, -1.0, 1.0)) + ghosts;
  vec3 lit = clamp(flare * shown, 0.0, 1.0);
  fragColor = vec4(1.0 - (1.0 - base) * (1.0 - lit), 1.0);
}
