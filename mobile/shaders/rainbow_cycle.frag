// The rainbow cycle effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `RainbowCycleVideoEffect` on
// Android, iOS and macOS. This is the same shader: every colour of the
// picture is turned round the colour wheel by the same angle, red through
// yellow, green, cyan, blue and magenta back to red, while its luminance
// stays exactly where it was.
//
// It works in linear light. A colour is its luminance, as grey, plus a
// colour part that adds no luminance; the colour part is turned round the
// axis of the luminance weights, which keeps it adding none. A turned colour
// that leaves the range a screen can show is pulled towards the grey of its
// luminance until it fits, so it loses some colour but never brightens or
// darkens. The intensity mixes the turned colours over the picture, in linear
// light too, so it does not move the luminance either: the only thing that
// changes over time is the hue, which keeps the general flash rule out of
// reach. How fast it may turn is capped natively; see
// `RainbowCycleVideoEffect`.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How much of the turned colours is mixed over the picture, 0 to 1.
uniform float uIntensity;

// How far round the colour wheel the colours are turned, in radians.
uniform float uAngle;

uniform sampler2D uTexture;

out vec4 fragColor;

const vec3 kLuma = vec3(0.2126, 0.7152, 0.0722);

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float linearChannel(float c) {
  return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
}

vec3 linearRgb(vec3 c) {
  return vec3(linearChannel(c.r), linearChannel(c.g), linearChannel(c.b));
}

float srgbChannel(float c) {
  return c <= 0.0031308 ? 12.92 * c : 1.055 * pow(c, 1.0 / 2.4) - 0.055;
}

// How many times the colour part d fits onto the grey y before the channel
// leaves 0 to 1: 1 or more when all of it stays inside, which main caps at 1.
float room(float y, float d) {
  return d > 0.0 ? (1.0 - y) / d : (d < 0.0 ? y / -d : 1.0);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  vec3 c = linearRgb(tap(p));
  float y = dot(c, kLuma);
  vec3 d = c - y;
  vec3 axis = normalize(kLuma);
  vec3 turned = d * cos(uAngle) + cross(axis, d) * sin(uAngle);
  float fit = min(1.0, min(room(y, turned.r), min(room(y, turned.g), room(y, turned.b))));
  vec3 cycled = clamp(y + turned * fit, 0.0, 1.0);
  vec3 lit = mix(c, cycled, uIntensity);
  fragColor = vec4(srgbChannel(lit.r), srgbChannel(lit.g), srgbChannel(lit.b), 1.0);
}
