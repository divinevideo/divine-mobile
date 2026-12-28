// The sparkler on a still, for its tile in the video editor's effects picker.
//
// The renderers draw the effect natively, with `SparklerVideoEffect` on
// Android, iOS and macOS. This is the same shader: a sparkler is swung through the air in front of the picture and draws a
// heart, a loop or a star, `uFigure`, in light: what it passed goes on glowing
// for most of a round, as on a long exposure, and cools from white to orange.
//
// The trail is 56 straight pieces along the way of the sparkler, the newest
// first. The sparks fly off where the sparkler was when each was struck, slow
// down and fall, and split into a small star before they go out.
//
// Distances are in shorter sides from the middle of the figure, with y up;
// Flutter counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How bright the sparkler is, and how dark the picture around it, 0 to 1.
uniform float uIntensity;

// Seconds since the effect started, at the speed set.
uniform float uTime;

// How large the figure is, as a share of the default.
uniform float uScale;

// What the sparkler draws: 0 a heart, 1 a loop, 2 a star.
uniform float uFigure;

// The middle of the figure, as shares of the frame from its top left.
uniform vec2 uCenter;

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

// Where the sparkler is after `turn` rounds of the figure.
vec2 way(float turn, float figure) {
  float a = 6.2831853 * turn;
  vec2 shake = 0.008 * vec2(sin(2.3 * a + 1.0), cos(1.7 * a));
  if (figure < 0.5) {
    float w = sin(a);
    return vec2(16.0 * w * w * w, 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a) + 2.5) / 46.0 + shake;
  }
  if (figure < 1.5) return vec2(0.36 * sin(a), 0.2 * sin(2.0 * a)) + shake;
  float n = 5.0 * fract(turn);
  float i = floor(n);
  float b0 = 1.5707963 + 2.5132741 * i;
  float b1 = b0 + 2.5132741;
  float f = fract(n);
  return 0.36 * mix(vec2(cos(b0), sin(b0)), vec2(cos(b1), sin(b1)), f * f * (3.0 - 2.0 * f)) + shake;
}

// Distance from q to the straight piece from a to b.
float piece(vec2 q, vec2 a, vec2 b) {
  vec2 d = b - a;
  return length(q - a - d * clamp(dot(q - a, d) / max(dot(d, d), 0.000001), 0.0, 1.0));
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec3 plain = tap(p);
  vec2 q = (p - vec2(uCenter.x, 1.0 - uCenter.y) * uSize) / (s * uScale);
  float pace = 0.36;
  float now = pace * uTime;
  vec3 light = vec3(0.0);
  // What it drew, thinner and redder the older it is.
  vec2 a = way(now, uFigure);
  vec2 head = a;
  for (int i = 0; i < 56; i++) {
    float old = (float(i) + 1.0) / 56.0;
    vec2 b = way(now - 0.93 * old, uFigure);
    float d = piece(q, a, b);
    float left = 1.0 - old;
    float wide = 0.0022 + 0.0042 * left;
    vec3 hue = mix(vec3(1.0, 0.34, 0.06), vec3(1.0, 0.86, 0.55), left * left);
    light = max(light, hue * (1.25 * exp(-d * d / (wide * wide)) + 0.34 * exp(-d / (0.012 + 0.012 * left))) * smoothstep(0.0, 0.5, left));
    a = b;
  }
  // The burning tip.
  float r = length(q - head);
  light += vec3(1.0, 0.93, 0.78) * (1.8 * exp(-r * r / 0.0004) + 0.5 * exp(-r / 0.035));
  // The sparks.
  for (int i = 0; i < 72; i++) {
    float n = float(i);
    float life = 0.3 + 0.34 * hash3(vec2(n, 3.0)).x;
    float beat = uTime / life + hash3(vec2(n, 9.0)).y;
    float age = fract(beat);
    vec3 h = hash3(vec2(n + 0.5, floor(beat) + 1.0));
    vec2 from0 = way(now - 0.3 * pace * age * life, uFigure);
    float turn = 6.2831853 * h.x;
    vec2 dir = vec2(cos(turn), sin(turn));
    float reach = 0.045 + 0.2 * h.y * h.y;
    float far = reach * (1.0 - exp(-4.0 * age));
    float tail = reach * (1.0 - exp(-4.0 * max(age - 0.2, 0.0)));
    vec2 drop = vec2(0.0, -0.05 * age * age);
    vec2 tip = from0 + dir * far + drop;
    float d = piece(q, from0 + dir * tail + drop, tip);
    float glow = 1.0 - age;
    float spark = exp(-d * d / 0.0000032) + 0.16 * exp(-d / 0.006);
    // It splits into a star.
    vec2 g = q - tip;
    float ray = exp(-abs(g.x * dir.x + g.y * dir.y) / 0.0014) + exp(-abs(g.x * dir.y - g.y * dir.x) / 0.0014) + 0.8 * exp(-abs(g.x * cos(turn + 0.7854) + g.y * sin(turn + 0.7854)) / 0.0014);
    spark += ray * exp(-length(g) / 0.008) * smoothstep(0.35, 0.6, age) * step(0.45, h.z);
    light += mix(vec3(1.0, 0.55, 0.16), vec3(1.0, 0.92, 0.7), glow) * spark * glow * 1.15;
  }
  // The night around it, lit warm by the light.
  float k = uIntensity;
  vec3 color = plain * mix(vec3(1.0), vec3(0.52, 0.5, 0.58), 0.8 * k);
  color += plain * vec3(1.0, 0.62, 0.3) * 0.55 * k * exp(-r / 0.24);
  color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - clamp(light * k, 0.0, 1.0));
  fragColor = vec4(color, 1.0);
}
