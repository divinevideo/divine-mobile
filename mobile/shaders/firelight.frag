// The firelight effect on a still, for its tile in the video editor's effects
// picker.
//
// The renderers draw the effect natively, with `FirelightVideoEffect` on
// Android, iOS and macOS. This is the same shader: a fire just below the
// bottom edge lights the picture warm, brightest near it, while the rest
// falls off darker and cooler towards the corners; its glow flickers in
// brightness and reach, and a soft limit keeps that flicker from swinging any
// pixel's luminance far.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How strong the effect is, 0 to 1.
uniform float uIntensity;

// Seconds since the effect started.
uniform float uTime;

// How long the effect's window lasts, in seconds; 0 when it is not known.
uniform float uLoop;

// Where the fire sits along the bottom edge, as a share of the width from the
// left.
uniform float uCenter;

// The fire's colour.
uniform vec3 uColor;

// How far up its glow rises, as a share of the height.
uniform float uReach;

// How strongly the fire flickers, as a share of the default; 0 holds it
// steady.
uniform float uFlicker;

// How fast it flickers, as a share of the default; 0 holds it still.
uniform float uSpeed;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

// A smooth, irregular wobble between -1 and 1 at t: three waves at unrelated
// paces, each bent by a slower one, so it never settles into a beat. seed
// sets one wobble apart from another.
float wobble(float t, float seed) {
  return 0.5 * sin(3.1 * t + 1.7 * sin(0.83 * t + seed) + seed) +
    0.3 * sin(7.3 * t + 1.1 * sin(1.9 * t + 2.0 * seed) + 3.0 * seed) +
    0.2 * sin(13.1 * t + 0.6 * sin(3.7 * t + 3.0 * seed) + 5.0 * seed);
}

// The wobble seed draws now, ahead by lead: over the last second of the
// window, or its last third when that is shorter, it blends into the wobble
// the window started with, so an effect that loops does not jump.
float flicker(float lead, float seed) {
  float t = uTime * uSpeed + lead;
  float blend = uLoop > 0.0
    ? smoothstep(uLoop - min(1.0, 0.3 * uLoop), uLoop, uTime)
    : 0.0;
  return mix(wobble(t, seed), wobble(t - uLoop * uSpeed, seed), blend);
}

// base lit by the fire, whose glow is q of its radii away and whose light is
// lick times as bright, on top of the ambient light: the glow brightens and
// warms what it falls on, and hangs as a faint haze just above the fire.
vec3 firelit(vec3 base, vec3 ambient, vec2 q, float lick) {
  float glow = exp(-dot(q, q));
  vec3 heat = mix(uColor, vec3(1.0, 0.85, 0.6), 0.4 * glow);
  vec3 lit = clamp(base * (ambient + heat * (0.9 * glow * lick)), 0.0, 1.0);
  vec3 haze = clamp(heat * (0.3 * glow * glow * lick), 0.0, 1.0);
  return 1.0 - (1.0 - lit) * (1.0 - haze);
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

vec3 limitFlicker(vec3 steady, vec3 flickering) {
  vec3 start = linearRgb(steady);
  vec3 end = linearRgb(flickering);
  vec3 delta = end - start;
  float lumaSwing = abs(dot(delta, vec3(0.2126, 0.7152, 0.0722)));
  vec3 redWeights = vec3(1.0, -1.0, -1.0);
  float redStart = dot(start, redWeights);
  float redEnd = dot(end, redWeights);
  float redSwing = max(redStart, redEnd) > 0.0 ? abs(redEnd - redStart) : 0.0;
  // In linear RGB both signals are linear along this blend. Bound the
  // change either way from steady: 2 * 0.035 < 0.1, and
  // 2 * 0.016 * 320 < 20, with room for output quantization.
  vec3 lit = start + delta / (1.0 + max(lumaSwing / 0.035, redSwing / 0.016));
  return vec3(srgbChannel(lit.r), srgbChannel(lit.g), srgbChannel(lit.b));
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  // The glow spreads half as far again sideways as it rises, from a fire a
  // little below the bottom edge.
  vec2 radii = vec2(1.5, 1.0) * (uReach * uSize.y);
  vec2 fire = vec2(uCenter * uSize.x, -0.15 * radii.y);
  vec2 still = (p - fire) / radii;
  vec3 base = tap(p);
  vec3 tint = mix(vec3(1.0), uColor / max(max(uColor.r, uColor.g), max(uColor.b, 0.001)), 0.35);
  float corner = smoothstep(0.5, 1.4, length(p / uSize * 2.0 - 1.0));
  float far = smoothstep(0.6, 1.8, length(still));
  float shade = clamp(0.6 * far + 0.4 * corner, 0.0, 1.0);
  vec3 ambient = mix(vec3(0.8), vec3(0.4, 0.46, 0.6), shade) * tint;
  vec3 steady = firelit(base, ambient, still, 1.0);
  float sway = 0.03 * s * uFlicker * flicker(0.0, 4.1);
  float reach = 1.0 + 0.12 * uFlicker * flicker(0.0, 0.0);
  float lick = 1.0 + 0.1 * uFlicker * flicker(0.4 * p.x / s, 2.3);
  vec3 flickering = firelit(base, ambient, (p - fire - vec2(sway, 0.0)) / (radii * reach), lick);
  fragColor = vec4(limitFlicker(mix(base, steady, uIntensity),
                              mix(base, flickering, uIntensity)), 1.0);
}
