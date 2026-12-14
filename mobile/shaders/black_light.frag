// The black light effect on a still, for its tile in the video editor's
// effects picker.
//
// The renderers draw the effect natively, with `BlackLightVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture as under a UV
// lamp at a party. It darkens to a deep violet, while whites and light, vivid
// colours fluoresce, with a soft glow around the brightest parts.
//
// What fluoresces is what is bright, or light and vivid. Whites glow a cool
// violet; colours glow violet and blue, turning neon green or pink where the
// colour leans towards green or yellow, or towards red or magenta. The rest
// of the picture keeps only its brightness, in deep violet, lifted above
// black so dark parts stay visible. The glow is what fluoresces around each
// pixel, read at 32 points spread evenly over a disc, what fluoresces most
// strongly and what lies nearest counting most, and laid over the picture with
// a screen blend. The points lie on a golden-angle spiral that interleaved
// gradient noise turns from pixel to pixel, so they leave a fine grain rather
// than ghost copies of hard edges. It holds still.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side and `reach` the glow's radius, a share of it. `hue` is the colour
// stretched to span 0 to 1, so how far it leans towards pink, green or blue
// does not depend on how bright it is; where there is little colour, as in a
// grey, the colour its hue picks fades back to violet.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the picture turns into the black light, 0 to 1.
uniform float uIntensity;

// How strongly and how far the glow spreads, as a share of the default: 0
// leaves none.
uniform float uGlow;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

// How `c` fluoresces: the colour it glows in, and in `a` how strongly, 0 to 1.
vec4 fluoresce(vec3 c) {
  float hi = max(max(c.r, c.g), c.b);
  float lo = min(min(c.r, c.g), c.b);
  float chroma = hi - lo;
  float white = smoothstep(0.55, 0.95, luma(c));
  float vivid = smoothstep(0.4, 0.9, hi) * smoothstep(0.25, 0.65, chroma);
  vec3 hue = (c - lo) / max(chroma, 0.001);
  float lean = smoothstep(0.1, 0.4, chroma);
  float pink = hue.r * (1.0 - hue.g);
  float green = hue.g * hue.g * (1.0 - hue.b);
  float blue = hue.b * (1.0 - hue.r);
  vec3 violet = vec3(0.55, 0.3, 1.0);
  vec3 neon = (0.15 * violet + pink * vec3(1.0, 0.2, 0.7) +
    green * vec3(0.3, 1.0, 0.25) + blue * vec3(0.25, 0.45, 1.0)) /
    (0.15 + pink + green + blue);
  neon = mix(violet, neon, lean);
  neon = mix(neon, vec3(0.75, 0.75, 1.0), 0.5 * white * (1.0 - lean));
  return vec4(neon, max(white, vivid));
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec3 color = tap(p);
  float l = luma(color);
  vec4 glow = fluoresce(color);
  vec3 dark = vec3(0.06, 0.02, 0.13) + l * (0.3 + 0.7 * l) * vec3(0.22, 0.08, 0.4);
  vec3 lit = 1.0 - (1.0 - dark) * (1.0 - glow.a * glow.rgb);
  float reach = s * (0.035 + 0.025 * uGlow);
  float spin = 6.2832 * fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
  vec3 halo = glow.a * glow.a * glow.rgb;
  float total = 1.0;
  for (int i = 0; i < 32; i++) {
    float n = float(i);
    float r = sqrt((n + 0.5) / 32.0);
    float angle = n * 2.399963 + spin;
    vec4 f = fluoresce(tap(p + reach * r * vec2(cos(angle), sin(angle))));
    float w = exp(-3.0 * r * r);
    halo += w * f.a * f.a * f.rgb;
    total += w;
  }
  vec3 bloom = clamp(0.7 * uGlow * halo / total, 0.0, 1.0);
  vec3 black = 1.0 - (1.0 - lit) * (1.0 - bloom);
  fragColor = vec4(mix(color, black, uIntensity), 1.0);
}
