// The emboss effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `EmbossVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture pressed into
// a grey metal plate, raised where it is bright and sunk where it is dark,
// lit from the top left.
//
// The relief's slope is the brightness's gradient, found with a Sobel
// filter, so the plate rises where the picture brightens. Light falling from
// the top left catches the slopes that face it and leaves those turned away
// in shadow, with a metallic glint where a slope tilts halfway towards it.
// Sunken parts darken a little, as in a stamped plate, and the whole plate
// is a shade lighter at the top left.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side and `r` the Sobel filter's step, 2 pixels of a 540p frame. The light
// comes from the top left, 35° above the plate, and `h` lies halfway between
// it and the viewer.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the picture turns into the plate, 0 to 1.
uniform float uIntensity;

// How steep the relief is, as a share of the default: 0 leaves it flat.
uniform float uDepth;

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
  float r = 2.0 * max(1.0, s / 540.0);
  vec3 color = tap(p);
  float tl = luma(tap(p + vec2(-r, r)));
  float tc = luma(tap(p + vec2(0.0, r)));
  float tr = luma(tap(p + vec2(r, r)));
  float ml = luma(tap(p + vec2(-r, 0.0)));
  float mr = luma(tap(p + vec2(r, 0.0)));
  float bl = luma(tap(p + vec2(-r, -r)));
  float bc = luma(tap(p + vec2(0.0, -r)));
  float br = luma(tap(p + vec2(r, -r)));
  float gx = tr + 2.0 * mr + br - tl - 2.0 * ml - bl;
  float gy = tl + 2.0 * tc + tr - bl - 2.0 * bc - br;
  float height = (luma(color) + tl + tc + tr + ml + mr + bl + bc + br) / 9.0;
  vec3 n = normalize(vec3(-0.5 * uDepth * gx, -0.5 * uDepth * gy, 1.0));
  vec3 l = vec3(-0.57735027, 0.57735027, 0.57735027);
  vec3 h = vec3(-0.32505758, 0.32505758, 0.88807383);
  float lit = max(dot(n, l), 0.0) / l.z;
  float shine = pow(max(dot(n, h), 0.0), 16.0);
  float sheen = 1.0 + 0.14 * dot(p / uSize - 0.5, vec2(-1.0, 1.0));
  vec3 metal = vec3(0.56, 0.58, 0.61) * (0.8 + 0.3 * height) * sheen;
  vec3 plate = metal * (0.1 + 0.9 * lit) + 0.6 * shine;
  fragColor = vec4(mix(color, clamp(plate, 0.0, 1.0), uIntensity), 1.0);
}
