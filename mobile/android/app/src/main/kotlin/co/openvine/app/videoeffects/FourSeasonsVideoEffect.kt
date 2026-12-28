package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.floor
import kotlin.math.max

/**
 * Four seasons: a branch hangs into the picture from the top, and the year
 * goes once round over the effect's window, from blossoms in spring through
 * green summer leaves and red autumn ones to bare twigs under snow, and back
 * to blossoms. The light takes on the season's colour, and petals, motes of
 * light, leaves and snow fall.
 *
 * What falls comes down a whole number of cells of its grids over the window,
 * `uRows`, and the cells repeat after as many, so a video that loops goes on
 * without a jump.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * strongly the seasons show), `speed` (0–3: how fast everything falls, as a
 * share of the default) and `durationUs`, the window the year goes round in;
 * see [EffectRound]. `fadeInUs`, `fadeOutUs` and `durationUs` fade its
 * strength in and out.
 */
class FourSeasonsVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val round = EffectRound(params)

    private val rows = rowsOf(round.windowUs, numberOf(params, "speed", 1f, 0f, 3f))

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uPhase", round.at(effectTimeUs).toFloat())
        shader.setFloat("uRows", rows)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.fourSeasons"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> FourSeasonsVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> FourSeasonsVideoEffect(params) }
        }

        /** How long the default speed takes to fall one cell, in microseconds. */
        private const val ROW_US = 1_050_000.0

        /**
         * How many cells everything falls over a window of [windowUs] at
         * [speed]: a whole number, and at least one.
         */
        fun rowsOf(windowUs: Double, speed: Float): Float =
            max(1.0, floor(windowUs * speed / ROW_US + 0.5)).toFloat()

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/four_seasons.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uPhase;
uniform float uRows;

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash3(i).x, hash3(i + vec2(1.0, 0.0)).x, f.x), mix(hash3(i + vec2(0.0, 1.0)).x, hash3(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

// How far inside a leaf q lies, pointed at both ends, along x from -1 to 1.
float leaf(vec2 q, float wide) {
  float x = clamp(q.x, -1.0, 1.0);
  return min(wide * (1.0 - x * x) * (1.0 - 0.25 * x) - abs(q.y), 1.0 - abs(q.x));
}

// Signed distance to a twig from a to b, as thick as `wide` at a and thinner
// towards b.
float twig(vec2 q, vec2 a, vec2 b, float wide) {
  vec2 d = b - a;
  float along = clamp(dot(q - a, d) / dot(d, d), 0.0, 1.0);
  return length(q - a - d * along) - wide * (1.0 - 0.7 * along);
}

// Signed distance to the twigs in a top corner; q counts from it, inwards and
// down.
float twigs(vec2 q) {
  float d = min(twig(q, vec2(-0.03, 0.2), vec2(0.2, 0.075), 0.011), twig(q, vec2(0.2, 0.075), vec2(0.47, 0.035), 0.0075));
  d = min(d, min(twig(q, vec2(0.05, 0.155), vec2(0.13, 0.27), 0.006), twig(q, vec2(0.17, 0.09), vec2(0.27, 0.185), 0.0055)));
  d = min(d, min(twig(q, vec2(0.27, 0.065), vec2(0.38, 0.125), 0.0045), twig(q, vec2(0.0, 0.185), vec2(0.045, 0.32), 0.0055)));
  d = min(d, min(twig(q, vec2(0.095, 0.22), vec2(0.075, 0.3), 0.0035), twig(q, vec2(0.12, 0.118), vec2(0.17, 0.0), 0.005)));
  return min(d, min(twig(q, vec2(0.22, 0.138), vec2(0.22, 0.215), 0.0032), twig(q, vec2(0.33, 0.056), vec2(0.4, -0.01), 0.004)));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  vec3 plain = tap(p);
  vec4 off = abs(fract(vec4(uPhase) - vec4(0.0, 0.25, 0.5, 0.75) + 0.5) - 0.5) * 4.0;
  vec4 w = 1.0 - smoothstep(vec4(0.2), vec4(0.8), off);
  float turn = 6.2831853 * uPhase;

  // The light of the season.
  float grey = luma(plain);
  vec3 color = plain * (w.x * vec3(1.05, 1.0, 1.03) + w.y * vec3(1.1, 1.04, 0.86) + w.z * vec3(1.1, 0.93, 0.72) + w.w * vec3(0.86, 0.95, 1.1));
  color = mix(vec3(grey), color, 1.0 + 0.12 * w.x + 0.18 * w.y - 0.5 * w.w);
  // Green turns to rust in autumn and pales under snow in winter.
  float green = clamp(3.0 * (plain.g - max(plain.r * 0.92, plain.b)), 0.0, 1.0);
  color = mix(color, vec3(1.25, 0.72, 0.22) * (0.25 + 0.95 * grey), 0.75 * w.z * green);
  color = mix(color, vec3(0.86, 0.92, 1.0) * (0.35 + 0.8 * grey), w.w * (0.22 + 0.5 * green));
  // Summer sun from the top right.
  vec2 sun = (p - uSize * vec2(0.92, 1.0)) / s;
  color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - vec3(1.0, 0.82, 0.42) * 0.55 * w.y * exp(-1.9 * length(sun)));

  // What falls, in three layers from far to near.
  for (int n = 0; n < 3; n++) {
    float l = float(n);
    float cell = (0.2 + 0.075 * l) * s;
    float fallen = uRows * uPhase;
    vec2 g = vec2(p.x / cell + 0.31 * l, p.y / cell + fallen + 0.47 * l);
    vec2 id = floor(g);
    float row = id.y - uRows * floor(id.y / uRows);
    vec3 h = hash3(vec2(id.x + 23.0 * l, row + 5.0));
    vec3 e = hash3(vec2(row + 61.0, id.x + 7.0 * l));
    if (h.z > 0.68 * k) continue;
    float sway = turn * floor(uRows * (0.5 + 0.5 * h.x) + 1.0) + 6.2831853 * h.y;
    vec2 at = 0.5 + 0.34 * vec2(h.x - 0.5, e.x - 0.5) + vec2(0.17 * sin(sway), 0.05 * cos(2.0 * sway));
    vec2 d = (fract(g) - at) * cell / s;
    float spin = 6.2831853 * e.y + 1.1 * sin(sway + 1.0);
    vec2 q = vec2(cos(spin) * d.x + sin(spin) * d.y, cos(spin) * d.y - sin(spin) * d.x);
    float fold = 0.35 + 0.65 * abs(cos(sway * 0.5 + 3.0 * e.z));
    float big = 0.75 + 0.3 * l + 0.4 * e.x;
    float soft = 1.0 / s;
    // A petal, notched at its tip.
    vec2 a = q / (0.017 * big);
    a.y /= fold;
    float petal = (1.0 - length(a * vec2(0.85, 1.15)) - 0.35 * exp(-9.0 * a.y * a.y) * smoothstep(0.55, 1.1, a.x)) * 0.012 * big;
    color = mix(color, mix(vec3(1.0, 0.72, 0.82), vec3(1.0, 0.93, 0.95), 0.5 + 0.5 * a.x) * (0.8 + 0.2 * fold), w.x * clamp(petal / soft + 0.5, 0.0, 1.0));
    // A mote of light.
    float mote = exp(-dot(d, d) / (0.00005 * big * big)) + 0.3 * exp(-dot(d, d) / (0.0006 * big * big));
    color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - vec3(1.0, 0.88, 0.5) * min(0.8 * w.y * mote, 1.0));
    // A leaf, with a rib and a stalk.
    vec2 b = q / (0.034 * big);
    b.y /= fold;
    float blade = leaf(b, 0.46) * 0.034 * big * fold;
    float stalk = max(abs(b.y) - 0.035, max(-b.x - 1.45, b.x + 0.9)) * -0.034 * big;
    vec3 rust = mix(vec3(0.78, 0.17, 0.05), vec3(0.98, 0.66, 0.12), e.z) * (0.72 + 0.28 * fold) * (1.0 - 0.3 * exp(-abs(b.y) / 0.05)) * (0.92 + 0.16 * step(0.0, b.y));
    color = mix(color, rust, w.z * clamp(max(blade, stalk) / soft + 0.5, 0.0, 1.0));
    // A snowflake, soft.
    float flake = 1.0 - smoothstep(0.35, 1.0, length(d) / (0.0095 * big));
    color = mix(color, vec3(0.97, 0.99, 1.0), 0.92 * w.w * flake);
  }
  // Snow is denser than leaves: two more layers of small flakes.
  for (int n = 0; n < 2; n++) {
    float l = float(n);
    float cell = (0.075 + 0.03 * l) * s;
    vec2 g = vec2(p.x / cell + 0.4 * sin(turn * 2.0 + l + p.y / (0.5 * s)), p.y / cell + (2.0 + l) * uRows * uPhase);
    vec2 id = floor(g);
    float rows = (2.0 + l) * uRows;
    vec3 h = hash3(vec2(id.x + 90.0 + 11.0 * l, id.y - rows * floor(id.y / rows) + 3.0));
    float r = length(fract(g) - 0.25 - 0.5 * h.xy) * cell / s;
    color = mix(color, vec3(0.97, 0.99, 1.0), 0.85 * w.w * step(h.z, 0.8 * k) * (1.0 - smoothstep(0.3, 1.0, r / (0.0042 + 0.0035 * h.x))));
  }

  // The branch: leaves in the cells of three grids, over dark twigs.
  vec2 x = p / s;
  float top = uSize.y / s;
  float middle = abs(p.x / uSize.x - 0.5) * 2.0;
  float hang = (0.05 + 0.27 * middle * middle) * smoothstep(0.0, 0.3, k);
  float breeze = 0.006 * sin(turn * 3.0 + 5.0 * x.x);
  // The twigs under the leaves, the same on both sides, with snow on top of
  // them in winter.
  vec2 from0 = vec2((0.5 * uSize.x - abs(p.x - 0.5 * uSize.x)) / s, top - x.y);
  from0 += 0.02 * (vec2(noise(8.0 * x), noise(8.0 * x + 30.0)) - 0.5) + vec2(0.0, 0.4 * breeze);
  float rise = smoothstep(0.0, 0.3, k);
  float white = smoothstep(0.35, 1.0, w.w) * (0.004 + 0.008 * noise(26.0 * x));
  color = mix(color, vec3(0.95, 0.975, 1.0), step(0.0005, white) * rise * clamp((white - twigs(from0 + vec2(0.0, 0.006))) * s + 0.5, 0.0, 1.0));
  color = mix(color, vec3(0.24, 0.17, 0.12) * (0.75 + 0.5 * noise(vec2(40.0 * x.x, 90.0 * x.y))), rise * clamp(0.5 - twigs(from0) * s, 0.0, 1.0));
  for (int n = 0; n < 3; n++) {
    float l = float(n);
    float cell = 0.062 - 0.006 * l;
    vec2 g = vec2(0.8 * (x.x + breeze) + 0.6 * x.y, 0.8 * x.y - 0.6 * (x.x + breeze)) / cell + 9.3 * l;
    if (n == 1) g = vec2(0.96 * (x.x + breeze) - 0.28 * x.y, 0.96 * x.y + 0.28 * (x.x + breeze)) / cell;
    if (n == 2) g = vec2(0.6 * (x.x + breeze) - 0.8 * x.y, 0.6 * x.y + 0.8 * (x.x + breeze)) / cell + 4.1;
    vec2 id = floor(g);
    vec3 h = hash3(id + 3.0 + 40.0 * l);
    vec3 e = hash3(id.yx + 77.0 + 13.0 * l);
    float from = top - x.y + 0.05 * (h.x - 0.5);
    float edge = hang * (0.75 + 0.5 * noise(3.0 * x + 2.0)) - from;
    if (edge < 0.0) continue;
    vec2 d = fract(g) - 0.5 - 0.22 * (h.xy - 0.5);
    float spin = 6.2831853 * h.z + 0.25 * sin(turn * 4.0 + 9.0 * h.y);
    vec2 q = vec2(cos(spin) * d.x + sin(spin) * d.y, cos(spin) * d.y - sin(spin) * d.x);
    float deep = 0.62 + 0.19 * l;
    float soft = 1.0 / (s * cell);
    // Leaves: young in spring, full in summer, turned in autumn, gone in
    // winter, each at a time of its own.
    float grown = clamp(0.55 * w.x + 1.0 * w.y + 1.4 * w.z * step(0.18, e.x) - 1.2 * w.w * (0.4 + e.y), 0.0, 1.0);
    vec2 b = q / (0.52 * max(grown, 0.01));
    float blade = leaf(b, 0.42) * 0.52 * grown;
    vec3 fresh = mix(vec3(0.5, 0.74, 0.24), vec3(0.18, 0.47, 0.13), clamp(w.y * 1.3, 0.0, 1.0));
    vec3 turned = mix(vec3(0.75, 0.13, 0.05), vec3(0.97, 0.62, 0.1), e.z);
    vec3 skin = mix(fresh, turned, clamp(2.0 * w.z - 0.6 * e.x * w.y, 0.0, 1.0)) * deep * (1.0 - 0.28 * exp(-abs(b.y) / 0.04)) * (0.9 + 0.2 * step(0.0, b.y));
    color = mix(color, skin, step(0.02, grown) * clamp(blade / soft + 0.5, 0.0, 1.0));
    // Blossoms of five petals.
    float bloom = clamp(1.7 * w.x - 0.5 * e.y, 0.0, 1.0) * step(e.z, 0.72);
    float r = length(d) / (0.5 * max(bloom, 0.01));
    float round0 = atan(d.y, d.x) + 6.2831853 * h.x;
    float rim = 0.68 + 0.27 * abs(cos(2.5 * round0));
    vec3 pink = mix(vec3(0.99, 0.62, 0.76), vec3(1.0, 0.92, 0.95), clamp(1.2 * r, 0.0, 1.0)) * (0.78 + 0.11 * l);
    pink = mix(pink, vec3(0.98, 0.8, 0.3), 1.0 - smoothstep(0.12, 0.18, r));
    color = mix(color, pink, step(0.02, bloom) * clamp((rim - r) * 0.5 * bloom / soft + 0.5, 0.0, 1.0));
  }
  gl_FragColor = vec4(mix(plain, clamp(color, 0.0, 1.0), min(1.6 * k, 1.0)), 1.0);
}
"""
    }
}
