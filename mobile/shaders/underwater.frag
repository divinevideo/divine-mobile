// The underwater effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `UnderwaterVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture as if filmed
// under water. Red goes first, then green, more of both towards the bottom, a
// net of light dances over the picture, soft rays fall in from above, and
// everything sways gently.
//
// The net is the border between points that wander about in the cells of two
// grids, laid over each other. The rays are noise along slanting lines,
// strongest at the top. The sway shifts each pixel by under 1.5% of the shorter
// side, and the picture is scaled up by up to 5% so its edges stay out of
// sight.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How much of the water shows, 0 to 1.
uniform float uIntensity;

// Seconds since the effect started, at the speed set.
uniform float uTime;

// How much colour the water swallows, as a share of the default.
uniform float uDepth;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

float noise(vec2 x) {
  vec2 i = floor(x);
  vec2 f = fract(x);
  vec2 w = f * f * (3.0 - 2.0 * f);
  float a = hash3(i).x;
  float b = hash3(i + vec2(1.0, 0.0)).x;
  float c = hash3(i + vec2(0.0, 1.0)).x;
  float d = hash3(i + vec2(1.0, 1.0)).x;
  return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
}

// How far x lies from the nearest of the points that wander about in each
// cell of the unit grid at the moment t: 0 at a point, up to about 1 on the
// net between them.
float cells(vec2 x, float t) {
  vec2 id = floor(x);
  vec2 f = x - id;
  float d = 8.0;
  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      vec2 g = vec2(float(i), float(j));
      vec3 h = hash3(id + g);
      vec2 o = g + 0.5 + 0.4 * sin(t * (0.7 + 0.5 * h.z) + 6.2831853 * h.xy) - f;
      d = min(d, dot(o, o));
    }
  }
  return sqrt(d);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  float t = uTime;
  vec2 x = p / s;
  vec2 sway = vec2(sin(7.0 * x.y + 1.1 * t) + 0.5 * sin(15.0 * x.y - 1.7 * t + 1.0), sin(6.0 * x.x + 0.9 * t) + 0.5 * sin(13.0 * x.x + 1.4 * t + 2.0));
  vec2 c = 0.5 * uSize;
  vec2 q = c + (p - c) * (1.0 - 0.05 * k) + 0.009 * s * k * sway;
  vec3 base = tap(q);
  // Water swallows red first, then green, and more of all the deeper.
  float high = p.y / uSize.y;
  float deep = uDepth * (1.25 - 0.5 * high);
  vec3 wet = base * exp(-deep * vec3(1.15, 0.28, 0.12));
  vec3 water = mix(vec3(0.0, 0.16, 0.26), vec3(0.05, 0.5, 0.58), high);
  wet = mix(wet, water, clamp(0.36 * deep, 0.0, 0.8));
  vec2 net = x * 4.2 + 0.25 * sway;
  float web = min(cells(net, t), cells(0.8 * net.yx + 11.0, 1.2 * t));
  web = smoothstep(0.38, 0.8, web);
  web *= web;
  float level = dot(base, vec3(0.299, 0.587, 0.114));
  float fall = (p.x + 0.45 * p.y) / s;
  float rays = smoothstep(0.45, 0.95, 0.65 * noise(vec2(5.0 * fall + 0.12 * t, 0.2 * t)) + 0.35 * noise(vec2(13.0 * fall - 0.1 * t, 0.25 * t + 5.0)));
  vec3 light = vec3(0.55, 0.95, 0.9) * (web * (0.16 + 0.44 * level) * (0.5 + 0.5 * high) + 0.45 * rays * high * high);
  wet = 1.0 - (1.0 - clamp(wet, 0.0, 1.0)) * (1.0 - clamp(light, 0.0, 1.0));
  fragColor = vec4(mix(base, wet, k), 1.0);
}
