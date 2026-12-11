// The hologram effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `HologramVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture as a
// translucent cyan-blue projection from a sci-fi hologram emitter, with
// scanlines, a slight colour offset, a soft glow on its outlines and a band
// rolling down through it.
//
// The brightness becomes the beam's colour over a dark blue, so dark parts
// turn see-through. Red, green and blue each read the picture a little apart
// sideways, which fringes its outlines, and the outlines, found where the
// brightness changes, glow paler on top. The renderers drift the scanlines,
// roll the band and now and then flicker the beam; the tile holds one moment.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side and `e` a pixel of a 540p frame, in pixels. The band is a bell 0.035 of
// the height wide either side of its centre. The scanlines are 3 `e` apart
// and the interference stripes 8 `e`.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the picture turns into the hologram, 0 to 1.
uniform float uIntensity;

// The beam's colour.
uniform vec3 uColor;

// How dark the gaps between the scanlines are, as a share of the default.
uniform float uScanlines;

// How far red, green and blue part, as a share of the default.
uniform float uFringe;

// How far the scanlines have drifted, as a share of their spacing.
uniform float uScan;

// The band's centre, as a share of the height from the bottom, and how
// strongly it shows.
uniform vec2 uBand;

// How bright the beam is, 1 outside a flicker.
uniform float uGain;

// How far the beam jumps sideways in a flicker, as a share of the shorter
// side.
uniform float uJitter;

// How strong a flicker's interference stripes are, and where they lie, as a
// share of their spacing.
uniform vec2 uStripes;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float e = max(1.0, s / 540.0);
  float d = (p.y / uSize.y - uBand.x) / 0.035;
  float band = uBand.y * exp(-d * d);
  vec2 q = p + vec2((uJitter + 0.02 * band) * s, 0.0);
  vec2 f = vec2(2.0 * e * uFringe, 0.0);
  vec2 g = vec2(4.0 * e, 0.0);
  vec3 bright = vec3(luma(tap(q + f)), luma(tap(q)), luma(tap(q - f)));
  vec3 level = pow(clamp(bright, 0.0, 1.0), vec3(0.8));
  float gx = luma(tap(q + g)) - luma(tap(q - g));
  float gy = luma(tap(q + g.yx)) - luma(tap(q - g.yx));
  float edge = smoothstep(0.04, 0.4, length(vec2(gx, gy)));
  float lines = 0.5 + 0.5 * cos(6.2831853 * (p.y / (3.0 * e) + uScan));
  float scan = 1.0 - min(0.4 * uScanlines, 0.8) * lines;
  float stripes = 1.0 + uStripes.x * sin(6.2831853 * (p.y / (8.0 * e) + uStripes.y));
  vec3 beam = uColor * (0.1 + level) + mix(uColor, vec3(1.0), 0.5) * 0.5 * edge;
  vec3 holo = vec3(0.01, 0.03, 0.06) + beam * scan * stripes * uGain * (1.0 + 0.25 * band);
  fragColor = vec4(mix(tap(p), clamp(holo, 0.0, 1.0), uIntensity), 1.0);
}
