// The star glint effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `StarGlintVideoEffect` on
// Android, iOS and macOS. This is the same shader: small bright points of the
// picture, such as lamps, sequins and reflections, sparkle as four-pointed
// stars, as through a star filter on the lens.
//
// Each pixel looks out along the four rays for a light that is brighter than
// the sensitivity asks for and brighter than what lies to either side of it, so
// a white wall or the sky makes no star. The rays keep the light's own colour,
// warm near it and cooler towards their tips. Interleaved gradient noise shifts
// the 18 steps of each ray from pixel to pixel, so they leave a fine grain
// rather than dots.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How bright the stars are, 0 to 1.
uniform float uIntensity;

// How long the rays are, as a share of the default.
uniform float uLength;

// How bright a point has to be to make a star, 0 to 1.
uniform float uThreshold;

// The direction of the first ray, as its cosine and sine.
uniform vec2 uTurn;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float glare(vec3 c) {
  return 0.5 * max(max(c.r, c.g), c.b) + 0.5 * dot(c, vec3(0.299, 0.587, 0.114));
}

// How much of the light at q makes a star, in its own colour: none below
// `threshold`, and none of a wide bright area, whose surroundings `e` to
// either side are bright as well.
vec3 spark(vec2 q, float threshold, vec2 e) {
  vec3 c = tap(q);
  float bright = glare(c);
  if (bright <= threshold) return vec3(0.0);
  float around = max(glare(tap(q + e)), glare(tap(q - e)));
  return c * smoothstep(threshold, threshold + 0.1, bright) * smoothstep(0.08, 0.35, bright - around);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float reach = 0.16 * s * uLength;
  float jitter = fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
  vec2 one = uTurn;
  vec2 two = vec2(-uTurn.y, uTurn.x);
  vec2 e = 0.028 * s * vec2(0.8, 0.6);
  vec3 star = vec3(0.0);
  for (int i = 0; i < 18; i++) {
    float t = (float(i) + jitter) / 18.0;
    float far = reach * t;
    float w = (1.0 - t) * (1.0 - t);
    vec3 sum = spark(p + one * far, uThreshold, e) + spark(p - one * far, uThreshold, e);
    sum += spark(p + two * far, uThreshold, e) + spark(p - two * far, uThreshold, e);
    star += sum * w * mix(vec3(1.0, 0.96, 0.88), vec3(0.72, 0.86, 1.0), t);
  }
  star *= uIntensity;
  vec3 color = 1.0 - (1.0 - tap(p)) * (1.0 - clamp(star, 0.0, 1.0));
  fragColor = vec4(color, 1.0);
}
