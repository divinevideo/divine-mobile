// The emoji mosaic on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `EmojiMosaicVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture put together
// from small emoji, each the one whose own colour comes closest to what the
// picture shows there.
//
// The emoji come from an atlas drawn once in the phone's own emoji font: 16 by
// 16 emoji of 48 pixels, and below them a table that names the three closest
// emoji for each of 16 x 16 x 16 colours, blue in 16 squares side by side, red
// across and green down. A pixel of the table holds their numbers in red, green
// and blue, and each cell picks one of the three. Behind its emoji each cell
// keeps the picture's colour, a little darker, which holds the picture
// together. The atlas's colours are premultiplied.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side and `c` a cell's side, in pixels; the atlas's first row is its top.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the picture turns into emoji, 0 to 1.
uniform float uIntensity;

// How large the emoji are, as a share of the default.
uniform float uScale;

uniform sampler2D uTexture;

// The atlas, with its table below the emoji.
uniform sampler2D uEmoji;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

// The atlas at q, in its pixels from its top left.
vec4 atlas(vec2 q) {
  return texture(uEmoji, q / vec2(768.0, 784.0));
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float c = max(8.0, s / 24.0 * uScale);
  // Every other row is shifted by half a cell, so no gaps line up.
  float row = floor(p.y / c);
  float shift = fract(0.5 * row);
  vec2 cell = vec2(floor(p.x / c + shift), row);
  vec2 middle = (cell + 0.5 - vec2(shift, 0.0)) * c;
  vec3 mean = vec3(0.0);
  for (int i = 0; i < 9; i++) {
    float up = floor(float(i) / 3.0);
    mean += tap(middle + 0.33 * c * vec2(float(i) - 3.0 * up - 1.0, up - 1.0));
  }
  mean /= 9.0;
  vec3 step0 = floor(clamp(mean, 0.0, 1.0) * 15.0 + 0.5);
  vec3 names = floor(atlas(vec2(step0.b * 16.0 + step0.r + 0.5, 768.0 + step0.g + 0.5)).rgb * 255.0 + 0.5);
  float lot = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
  float which = lot < 0.45 ? names.r : (lot < 0.75 ? names.g : names.b);
  vec2 name = vec2(which - 16.0 * floor(which / 16.0), floor(which / 16.0));
  vec2 inCell = (p - middle) / c * 0.92 + 0.5;
  vec4 emoji = atlas(48.0 * name + clamp(48.0 * vec2(inCell.x, 1.0 - inCell.y), 0.5, 47.5));
  vec3 back = mean * 0.88;
  // The emoji takes on a little of the cell's own light, so slopes stay smooth.
  vec3 drawn = back * (1.0 - emoji.a) + emoji.rgb * (0.72 + 0.4 * dot(mean, vec3(0.299, 0.587, 0.114)));
  fragColor = vec4(mix(tap(p), clamp(drawn, 0.0, 1.0), uIntensity), 1.0);
}
