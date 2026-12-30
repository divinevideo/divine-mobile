// The heart bokeh on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `HeartBokehVideoEffect` on
// Android, iOS and macOS. This is the same shader: lights in the picture open
// into soft hearts of their own colour, as through a lens with a heart cut out
// in front of it.
//
// The frame is divided into places, and each has one heart, which lies on the
// light in it and shows as brightly as that stands out from what lies around
// it. So a light that moves takes its heart along and hands it on softly to the
// next place, and a bright sky gets none.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How bright the hearts are, 0 to 1.
uniform float uIntensity;

// Seconds since the effect started, at the speed set.
uniform float uTime;

// How large the hearts are, as a share of the default.
uniform float uScale;

// How bright a light has to be to open into hearts, 0 to 1.
uniform float uThreshold;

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

// Signed distance to a heart around the origin, about two units tall.
float heart(vec2 q) {
  q = vec2(abs(q.x), 0.5 * q.y + 0.56) * vec2(0.5, 1.0);
  if (q.x + q.y > 1.0) return 2.0 * (length(q - vec2(0.25, 0.75)) - 0.35355339);
  float a = length(q - vec2(0.0, 1.0));
  vec2 b = q - 0.5 * max(q.x + q.y, 0.0);
  return 2.0 * min(a, length(b)) * sign(q.x - q.y);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec3 color = tap(p);
  vec3 light = vec3(0.0);
  float cell = 0.088 * s * uScale;
  vec2 x = p / cell;
  vec2 id = floor(x) - 1.0;
  for (int i = 0; i < 9; i++) {
    float row = floor(float(i) / 3.0);
    vec2 at = id + vec2(float(i) - 3.0 * row, row);
    vec2 mid = (at + 0.5) * cell;
    // The light in this place: the brighter of seven points count for more, in
    // its colour and in where it lies.
    vec3 seen = vec3(0.0);
    vec2 spot = vec2(0.0);
    float sum = 0.0;
    vec2 dir = vec2(0.33, 0.0);
    for (int j = 0; j < 7; j++) {
      vec2 off = j == 6 ? vec2(0.0) : dir;
      vec3 part = tap(mid + off * cell);
      float weight = max(max(part.r, part.g), part.b);
      weight = pow(weight, 12.0) + 0.000001;
      seen += part * weight;
      spot += off * weight;
      sum += weight;
      dir = vec2(0.5 * dir.x - 0.8660254 * dir.y, 0.8660254 * dir.x + 0.5 * dir.y);
    }
    seen /= sum;
    spot /= sum;
    vec3 h = hash3(at + 19.0);
    float drift = 6.2831853 * h.z + 0.7 * uTime;
    vec2 q = x - at - 0.5 - spot - 0.04 * vec2(cos(drift), sin(1.3 * drift));
    float big = 0.5 + 0.42 * h.x;
    float lean = 0.5 * (h.y - 0.5) + 0.06 * sin(drift);
    q = vec2(q.x + lean * q.y, q.y - lean * q.x) / big;
    float edge = -heart(q);
    if (edge <= 0.0) continue;
    // How far it stands out from what lies around it.
    vec2 r = vec2(0.13, 0.06) * s;
    float round0 = dot(tap(mid + r) + tap(mid - r) + tap(mid + vec2(-r.y, r.x)) + tap(mid - vec2(-r.y, r.x)), vec3(0.0833333));
    float bright = max(max(seen.r, seen.g), seen.b);
    float glow = smoothstep(uThreshold - 0.16, uThreshold + 0.16, bright) * smoothstep(0.08, 0.36, bright - round0);
    vec3 hue = seen / max(bright, 0.05);
    hue = mix(hue, hue * hue, 0.7);
    // A lens leaves the rim of each a little brighter.
    float body = smoothstep(0.0, 0.09, edge) * (0.56 + 0.5 * exp(-edge / 0.1));
    light = 1.0 - (1.0 - light) * (1.0 - clamp(hue * body * glow * (0.86 + 0.1 * sin(drift)), 0.0, 1.0));
  }
  color = 1.0 - (1.0 - color) * (1.0 - light * uIntensity);
  fragColor = vec4(color, 1.0);
}
