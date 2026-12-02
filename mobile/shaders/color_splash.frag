// The colour splash effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `ColorSplashVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture in black and
// white except for the colours near the picked one.
//
// `wheel` places a colour on the colour wheel: red along x, yellow at 60°,
// green at 120° and so on, as far out as the colour is colourful (1 for a pure
// hue, 0 for a grey). The turn between a pixel and the picked hue is the angle
// between their places on the wheel, the short way round, so the reds on
// either side of 0° are close; the 0.0001 keeps the angle of a grey, which
// `colorful` drops anyway, defined. Greys have no hue, so neither a grey pixel
// nor a grey pick keeps any colour.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the picture turns black and white, 0 to 1.
uniform float uIntensity;

// The picked colour's hue, as the direction of its place on the wheel, and
// how much of it has a hue: `colorSplashKeyOf` in the effects picker.
uniform vec3 uKey;

// How far around the wheel from it, in degrees to either side, colours keep
// theirs in full, and over how many degrees more they fade to grey.
uniform float uRange;
uniform float uSoftness;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

vec2 wheel(vec3 c) {
  return vec2(c.r - 0.5 * (c.g + c.b), 0.8660254 * (c.g - c.b));
}

float ease(float x) {
  x = clamp(x, 0.0, 1.0);
  return x * x * (3.0 - 2.0 * x);
}

// None of a colour below 0.04 from the middle of the wheel has a hue, all of
// one from 0.12 does.
float colorful(vec2 w) {
  return ease((length(w) - 0.04) / 0.08);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  vec3 color = tap(p);
  vec2 w = wheel(color);
  float turn = abs(atan(w.x * uKey.y - w.y * uKey.x, dot(w, uKey.xy) + 0.0001)) *
    57.29577951;
  // Softness 0 is a hard edge that still keeps the hues within Range,
  // the picked hue itself at Range 0.
  float soft = max(uSoftness, 0.01);
  float keep = ease((uRange + soft - turn) / soft) * colorful(w) * uKey.z;
  float grey = dot(color, vec3(0.299, 0.587, 0.114));
  vec3 splash = mix(vec3(grey), color, keep);
  fragColor = vec4(mix(color, splash, uIntensity), 1.0);
}
