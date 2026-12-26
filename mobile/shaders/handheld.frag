// The handheld screen effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `HandheldVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture on the screen
// of an early handheld console, in chunky pixels and four shades between a
// dark and a light green, with an ordered dither between them and thin gaps
// between the pixels.
//
// The shorter side is cut into 144 pixels, each the average of four taps
// inside it. Its brightness, its contrast raised a little, picks one of four
// shades, the dither mixing neighbouring ones; the shades lie at 0, 0.3, 0.85
// and 1 of the way from the dark colour to the light one, as on the console's
// screen, whose two light shades are close and two dark ones far apart. The
// gaps along each pixel's right and bottom edge let the light colour through.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side, `cell` one screen pixel's size and `w` a gap's width, in texture
// pixels.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the picture turns into the handheld screen, 0 to 1.
uniform float uIntensity;

// How large the pixels are, as a share of the default.
uniform float uPixel;

// How strongly the gaps between the pixels show, as a share of the default.
uniform float uGrid;

// The lightest and the darkest shade.
uniform vec3 uLight;
uniform vec3 uDark;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

float bayer(vec2 a) {
  a = floor(a);
  return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float cell = max(2.0, s / 144.0 * uPixel);
  vec2 index = floor(p / cell);
  vec2 centre = (index + 0.5) * cell;
  float q = 0.25 * cell;
  vec3 color = tap(p);
  vec3 block = 0.25 * (tap(centre + vec2(-q, -q)) + tap(centre + vec2(q, -q)) +
    tap(centre + vec2(-q, q)) + tap(centre + vec2(q, q)));
  float level = clamp(1.2 * (luma(block) - 0.5) + 0.5, 0.0, 1.0);
  float threshold = 0.25 * bayer(0.5 * index) + bayer(index);
  float shade = clamp(floor(3.0 * level + threshold), 0.0, 3.0);
  float t = shade < 0.5 ? 0.0 : (shade < 1.5 ? 0.3 : (shade < 2.5 ? 0.85 : 1.0));
  vec3 lcd = mix(uDark, uLight, t);
  vec2 inCell = p - index * cell;
  float w = max(1.0, 0.12 * cell);
  float gap = max(step(cell - w, inCell.x), step(inCell.y, w));
  lcd = mix(lcd, uLight, min(1.0, 0.35 * uGrid) * gap);
  fragColor = vec4(mix(color, lcd, uIntensity), 1.0);
}
