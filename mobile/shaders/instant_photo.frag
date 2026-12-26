// The instant photo effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `InstantPhotoVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture as an instant
// photo that is still developing. It sits in a white paper frame, wider at the
// bottom, and comes up out of a pale grey-green haze, first in grey and then in
// the film's faded colours, a little sooner in some patches than in others.
//
// The frame, the haze and the shade along the photo's edge scale with the
// shorter side. The photo is the whole picture, scaled up just enough to fill
// the opening, so nothing stretches. Once it has developed it stands still.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How faded the film is, 0 to 1; below 0.7 the frame and the haze recede too.
uniform float uIntensity;

// How far the photo has developed, 0 (only haze) to 1 (finished).
uniform float uDeveloped;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float hash1(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 3.33);
  return fract((q.x + q.y) * q.z);
}

float noise(vec2 x) {
  vec2 i = floor(x);
  vec2 f = fract(x);
  vec2 w = f * f * (3.0 - 2.0 * f);
  float a = hash1(i);
  float b = hash1(i + vec2(1.0, 0.0));
  float c = hash1(i + vec2(0.0, 1.0));
  float d = hash1(i + vec2(1.0, 1.0));
  return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  // The frame is whole from the default intensity on; beyond it the film
  // only gets more faded.
  float k = min(1.45 * uIntensity, 1.0);
  vec2 low = vec2(0.055, 0.21) * s * k;
  vec2 high = uSize - vec2(0.055, 0.06) * s * k;
  vec2 middle = 0.5 * (low + high);
  vec2 extent = 0.5 * (high - low);
  float zoom = 0.5 * min(uSize.x / extent.x, uSize.y / extent.y);
  vec3 photo = tap(0.5 * uSize + (p - middle) * zoom);
  float level = dot(photo, vec3(0.299, 0.587, 0.114));
  vec3 film = mix(vec3(level), photo, 0.8) * 0.84 + 0.09;
  film += mix(vec3(-0.015, 0.02, 0.035), vec3(0.05, 0.025, -0.05), level);
  vec2 v = vec2(0.8 * p.x + 0.6 * p.y, 0.8 * p.y - 0.6 * p.x) / s;
  float blotch = 0.6 * noise(5.0 * v + 3.0) + 0.28 * noise(11.0 * v.yx) + 0.12 * noise(25.0 * v);
  float ready = smoothstep(0.0, 1.0, clamp(1.35 * uDeveloped - 0.35 * blotch, 0.0, 1.0));
  vec3 milk = vec3(0.56, 0.61, 0.6);
  vec3 developed = mix(vec3(level * 0.84 + 0.09), film, ready);
  float corner = 0.012 * s * k;
  vec2 q = abs(p - middle) - extent + corner;
  float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner;
  photo = mix(photo, mix(milk, mix(photo, developed, uIntensity), ready), k);
  photo *= 1.0 - 0.3 * k * exp(min(d, 0.0) / (0.01 * s));
  float fiber = noise(p / (0.006 * s)) - 0.5;
  vec3 paper = vec3(0.955, 0.945, 0.92) * (1.0 + 0.025 * fiber);
  paper *= 1.0 - 0.16 * exp(-max(d, 0.0) / (0.006 * s));
  fragColor = vec4(mix(paper, photo, clamp(0.5 - d, 0.0, 1.0)), 1.0);
}
