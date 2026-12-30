// The confetti cannon on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `ConfettiCannonVideoEffect` on
// Android, iOS and macOS. This is the same shader: a cannon in each bottom
// corner fires a fan of paper up and inwards, which the air brakes hard and
// then lets flutter down.
//
// A piece flies as far as its speed takes it: `reached` of it after a while,
// less and less as the air brakes it, and falls at a speed of its own layer. So
// a pixel, moved back up by the fall and divided by `reached`, is the speed of
// the piece that would be there, and the pieces are a loose grid over all
// speeds, of which only the nearest nine have to be looked at.
//
// Distances are in shorter sides from the bottom left, with y up; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How much confetti there is, 0 to 1.
uniform float uIntensity;

// Seconds since the last shot and since the one before it; below 0 for none.
uniform vec2 uAges;

// How many seconds the pieces of each of these shots show, at most four.
uniform vec2 uLives;

// Which shot the last one is: a whole number that goes up by one with each.
uniform float uShot;

// How large the pieces are, as a share of the default.
uniform float uScale;

// How far the cannons shoot, as a share of the default.
uniform float uReach;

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

vec3 paper(float n) {
  if (n < 1.0) return vec3(0.98, 0.24, 0.36);
  if (n < 2.0) return vec3(1.0, 0.77, 0.14);
  if (n < 3.0) return vec3(0.15, 0.68, 0.96);
  if (n < 4.0) return vec3(0.24, 0.82, 0.5);
  if (n < 5.0) return vec3(0.98, 0.45, 0.78);
  if (n < 6.0) return vec3(0.56, 0.38, 0.95);
  return vec3(1.0, 0.52, 0.18);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec3 color = tap(p);
  vec2 whole = uSize / s;
  float pixel = 1.0 / s;
  // The larger the pieces, the fewer of them.
  float many = 1.15 * uIntensity / max(uScale * uScale, 1.0);
  for (int shot = 0; shot < 2; shot++) {
    float age = shot == 0 ? uAges.y : uAges.x;
    float life = shot == 0 ? uLives.y : uLives.x;
    float turn = uShot - 1.0 + float(shot);
    if (age <= 0.0 || age >= life) continue;
    for (int n = 0; n < 6; n++) {
      float l = floor(float(n) / 2.0);
      float side = float(n) - 2.0 * l;
      // Mirrored for the cannon on the right.
      vec2 x = vec2(side < 0.5 ? p.x / s : whole.x - p.x / s, p.y / s) - vec2(-0.03, -0.03);
      float brake = 2.6 - 0.35 * l;
      float reached = (1.0 - exp(-brake * age)) / brake;
      float sink = (0.42 + 0.1 * l) * (age - reached);
      float cell = 0.5;
      vec2 v = (x + vec2(0.0, sink)) / reached;
      vec2 id = floor(v / cell) - 1.0;
      float size = (0.019 + 0.005 * l) * uScale * min(7.0 * age, 1.0);
      for (int i = 0; i < 9; i++) {
        float row = floor(float(i) / 3.0);
        vec2 at = id + vec2(float(i) - 3.0 * row, row);
        vec3 h = hash3(at + vec2(31.0 * float(n) + 11.0, 47.0 * turn + 5.0));
        vec3 g = hash3(at + vec2(17.0 * float(n) + 3.0, 29.0 * turn + 61.0));
        vec2 speed = (at + 0.5 + 0.8 * (h.xy - 0.5)) * cell;
        float fast = length(speed);
        // A fan that leans inwards, thinner at its sides and its end.
        float lean = dot(speed, vec2(0.36, 0.933)) / max(fast, 0.001);
        float full = 5.6 * uReach * (0.7 + 0.3 * g.y);
        if (h.z > many * smoothstep(0.84, 0.95, lean) || fast > full || fast < 0.5) continue;
        float swing = 6.2831853 * g.x + (3.0 + 3.0 * g.y) * age;
        vec2 q = x - speed * reached + vec2(0.0, sink);
        q += 0.02 * min(age, 1.0) * vec2(sin(swing), 0.4 * cos(1.7 * swing));
        // It spins, and shows its edge as it tumbles.
        float spin = 6.2831853 * g.z + (g.y - 0.5) * 9.0 * age;
        q = vec2(cos(spin) * q.x + sin(spin) * q.y, cos(spin) * q.y - sin(spin) * q.x);
        float tumble = cos(6.2831853 * g.y + (3.4 + 2.6 * g.x) * age);
        vec2 half0 = size * vec2(1.0, 0.62 * max(abs(tumble), 0.12));
        float off = max(abs(q.x) - half0.x, abs(q.y) - half0.y);
        if (g.x > 0.72) off = length(q / vec2(1.0, max(abs(tumble), 0.12))) * max(abs(tumble), 0.35) - 0.72 * size * max(abs(tumble), 0.35);
        float there = clamp(0.5 - off / pixel, 0.0, 1.0) * (1.0 - smoothstep(life - 0.8, life, age));
        vec3 hue = paper(floor(7.0 * g.z)) * (0.84 + 0.18 * tumble) + 0.22 * smoothstep(0.75, 1.0, tumble);
        color = mix(color, clamp(hue, 0.0, 1.0), there);
      }
    }
    // The puff of the shot itself.
    float puff = exp(-7.0 * age) * uIntensity;
    vec2 left0 = p / s;
    vec2 right0 = vec2(whole.x - left0.x, left0.y);
    float cloud = exp(-dot(left0, left0) / (0.012 + 0.25 * age)) + exp(-dot(right0, right0) / (0.012 + 0.25 * age));
    color = mix(color, vec3(0.95, 0.94, 0.92), clamp(0.7 * cloud * puff, 0.0, 1.0));
  }
  fragColor = vec4(color, 1.0);
}
