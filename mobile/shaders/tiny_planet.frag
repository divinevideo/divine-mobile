// The tiny planet effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `TinyPlanetVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture is rolled up
// into a little planet, its bottom edge squeezed into the middle as the
// ground and its top edge running round it as the sky. The picture wraps the
// top half of the planet and its mirror image the bottom half, so its left
// and right edges meet themselves and the planet has no seam. Beyond the top
// edge the sky goes on, mirrored back, the further out the less of the
// picture's top it shows, so a tall frame's corners show sky, never smeared
// edge pixels.
//
// The planet is a circle in pixels, half the shorter side across at the
// default size, so it stays round in a tall or a wide frame. Its radius is
// mapped onto the height along a curve that gives the sky more room than the
// ground, as a photo of a tiny planet does, more so as the intensity rises.
// While the effect fades in, the picture rolls up from flat: its rows bend
// into ever tighter arcs around a centre that rises from far below the frame
// to its middle.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the planet squeezes the ground into its middle, 0 to 1.
uniform float uIntensity;

// How far the picture has rolled up, from 0 (flat) to 1 (a planet).
uniform float uFade;

// The planet's size, as a share of half the shorter side.
uniform float uRadius;

// How far the planet is turned clockwise, in radians.
uniform float uAngle;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float mirrored(float x) {
  return 1.0 - abs(1.0 - (x - 2.0 * floor(0.5 * x)));
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float pi = 3.14159265;
  float f = max(uFade, 0.001);
  float radius = 0.5 * uRadius * min(uSize.x, uSize.y);
  vec2 middle = 0.5 * uSize;
  float a = uAngle * f;
  vec2 m = p - middle;
  p = middle + vec2(cos(a) * m.x - sin(a) * m.y, sin(a) * m.x + cos(a) * m.y);
  float span = pi * f;
  float top = uSize.x * pow(pi * radius / uSize.x, f) / span;
  float band = top * (1.0 - pow(max(1.0 - f, 0.000001), pi * uSize.y / uSize.x));
  vec2 e = p - vec2(middle.x, mix(uSize.y, middle.y + radius, f));
  float dy = e.y + top;
  float r = length(vec2(e.x, dy));
  float x = 1.0 + (dot(e, e) + 2.0 * e.y * top) / ((r + top) * band);
  float phi = abs(e.x) + abs(dy) < 0.0001 ? 0.0 : atan(e.x, dy);
  float side = abs(phi);
  float halfSpan = 0.5 * span;
  float g = side <= halfSpan ? side / span : 0.5 + 0.5 * (side - halfSpan) / (pi - halfSpan);
  float u = 0.5 + sign(phi) * g;
  float k = max(2.0 * uIntensity * f, 0.001);
  float v = atan(k * x) / atan(k);
  if (x > 1.0) {
    float slope = k / ((1.0 + k * k) * atan(k));
    v = 1.0 + 0.4 * 0.63662 * atan(1.5708 * slope * (x - 1.0) / 0.4);
  }
  fragColor = vec4(tap(vec2(mirrored(u), mirrored(v)) * uSize), 1.0);
}
