package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Particles over the picture in one of its [Style]s: snow, rain, autumn
 * leaves, cherry blossom petals, confetti, paper streamers and banknotes
 * falling; hearts, balloons, soap bubbles, music notes and embers rising;
 * stars tumbling down; sparkles, bokeh and fireflies glowing where they are;
 * butterflies and bats fluttering by; dandelion seeds and fog drifting
 * across; fireworks bursting; flames licking up from the bottom edge;
 * shooting stars streaking by now and then; paper planes gliding across; stars
 * flying at the viewer; or clouds of colour powder bursting open.
 *
 * The picture is covered by a grid of cells in three layers, a far one with
 * small, slow particles and nearer ones with larger, faster ones. Each grid
 * moves with time, and each cell holds at most one particle, whose place,
 * size, sway, spin and colour come from a hash of the cell. A particle stays
 * inside its cell however it sways or spins, so each pixel only looks at the
 * cell it lies in, in each layer. The fog has no cells: it is value noise in
 * two banks drifting by. Neither have the fireworks: [FireworksShow] says
 * when each rocket rises and bursts, and the shader draws the ones showing.
 * The flames are value noise too, rising from the bottom edge, with the
 * embers' sparks in the cells over them; the shooting stars have three lanes
 * that each send a meteor by now and then, at a moment a hash picks. The
 * paper planes have six lanes that each send one plane after another across
 * on a winding way a hash of the lane and the flight picks. The paper
 * streamers have lanes too, three layers of them, each with one curled
 * streamer after another falling down it. The stars that fly at the viewer lie
 * on six sheets that grow from far to near, and the colour powder is four
 * clouds of noise that each burst over and over, elsewhere each time.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how many
 * of the cells hold a particle), `size` (0.5–2.5: how large the particles are,
 * as a share of the default), `speed` (0.1–3: how fast they fall or rise, as a
 * share of the default) and `wind` (-1–1: how hard the wind blows them
 * sideways, to the left below 0 and to the right above it). The particles move
 * with the time since the effect started, so they follow the same path in the
 * preview and in the export. For the fog `intensity` is how thick it is, for
 * the fireworks how many rockets go up at once, for the flames how high they
 * reach and how many sparks rise off them, for the shooting stars how often
 * one streaks by, and for the paper planes how many of their lanes fly; the
 * fireworks' `beatsUs`, the beats since the effect started, send rockets up
 * on each beat.
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade the particles in and out.
 */
class ParticlesVideoEffect(private val style: Style, params: Map<String, Any?>) :
    ShaderVideoEffect(FRAGMENT_SHADER) {

    /** What the particles are; [shaderValue] is what the shader branches on. */
    enum class Style(val id: String, val shaderValue: Float) {
        SNOW("divine.snow", 0f),
        CONFETTI("divine.confetti", 1f),
        HEARTS("divine.hearts", 2f),
        SPARKLES("divine.sparkles", 3f),
        RAIN("divine.rain", 4f),
        LEAVES("divine.leaves", 5f),
        BLOSSOMS("divine.blossoms", 6f),
        BUBBLES("divine.bubbles", 7f),
        BOKEH("divine.bokeh", 8f),
        NOTES("divine.notes", 9f),
        STARS("divine.stars", 10f),
        FIREFLIES("divine.fireflies", 11f),
        EMBERS("divine.embers", 12f),
        MONEY("divine.money", 13f),
        BALLOONS("divine.balloons", 14f),
        FIREWORKS("divine.fireworks", 15f),
        FOG("divine.fog", 16f),
        BUTTERFLIES("divine.butterflies", 17f),
        FLAMES("divine.flames", 18f),
        SHOOTING_STARS("divine.shootingStars", 19f),
        PAPER_PLANES("divine.paperPlanes", 20f),
        STREAMERS("divine.streamers", 21f),
        DANDELIONS("divine.dandelions", 22f),
        BATS("divine.bats", 23f),
        STAR_FLIGHT("divine.starFlight", 24f),
        COLOR_POWDER("divine.colorPowder", 25f),
    }

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val scale = numberOf(params, "size", 1f, 0.5f, 2.5f)

    private val speed = numberOf(params, "speed", 1f, 0.1f, 3f)

    private val wind = numberOf(params, "wind", 0f, -1f, 1f)

    private val beatsUs = BlurHits.beatsOf(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        val bursts = if (style == Style.FIREWORKS) {
            FireworksShow.at(
                effectTimeUs / 1_000_000.0,
                speed.toDouble(),
                intensity.toDouble(),
                beatsUs,
            )
        } else {
            NO_BURSTS
        }
        shader.setFloats("uBursts0", bursts.copyOfRange(0, 4))
        shader.setFloats("uBursts1", bursts.copyOfRange(4, 8))
        shader.setFloats("uBursts2", bursts.copyOfRange(8, 12))
        shader.setFloats("uBursts3", bursts.copyOfRange(12, 16))
        shader.setFloats("uBursts4", bursts.copyOfRange(16, 20))
        shader.setFloats("uBursts5", bursts.copyOfRange(20, 24))
        shader.setFloat("uIntensity", intensity)
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0).toFloat())
        shader.setFloat("uStyle", style.shaderValue)
        shader.setFloat("uScale", scale)
        shader.setFloat("uSpeed", speed)
        shader.setFloat("uWind", wind)
        shader.setFloat("uFade", fade.at(effectTimeUs))
    }

    companion object {
        /** No bursts, for the styles other than the fireworks. */
        private val NO_BURSTS = FireworksShow.at(0.0, 1.0, 1.0, LongArray(0))

        /** Registers every style, each under its own id, for exports and for the editor preview. */
        fun register() {
            for (style in Style.values()) {
                CustomVideoEffects.register(style.id) { params -> ParticlesVideoEffect(style, params) }
                VideoFrameEffects.register(style.id) { params -> ParticlesVideoEffect(style, params) }
            }
        }

        // Sizes within a cell are in cells; `s` is the frame's shorter side.
        // The hash is Dave Hoskins' "hash without sine" with 3.33 in place of
        // its 33.33, which keeps its values small enough for 32-bit floats to
        // land within a thousandth of the exact result. The heart, the lens
        // and the star are Inigo Quilez's `sdHeart`, `sdVesica` and `sdStar5`.
        // A fade leaves `uIntensity`, which cells hold a particle, as it is and
        // fades every particle by `uFade`, so none pops in or out.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform float uStyle;
uniform float uScale;
uniform float uSpeed;
uniform float uWind;
uniform float uFade;
uniform vec4 uBursts0;
uniform vec4 uBursts1;
uniform vec4 uBursts2;
uniform vec4 uBursts3;
uniform vec4 uBursts4;
uniform vec4 uBursts5;

const float kRocketRise = 0.7;
const float kBurstLife = 1.8;
const float kSparks = 24.0;
const float kMeteorLife = 0.7;

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

// Signed distance to a heart with its tip at the origin, one unit tall.
float heart(vec2 p) {
  p.x = abs(p.x);
  if (p.y + p.x > 1.0) {
    return length(p - vec2(0.25, 0.75)) - 0.353553;
  }
  vec2 a = p - vec2(0.0, 1.0);
  vec2 b = p - 0.5 * max(p.x + p.y, 0.0);
  return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
}

// Signed distance to a box of half-size b around the origin.
float box(vec2 p, vec2 b) {
  vec2 q = abs(p) - b;
  return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
}

// Distance to the segment from a to b.
float segment(vec2 p, vec2 a, vec2 b) {
  vec2 pa = p - a;
  vec2 ba = b - a;
  float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
  return length(pa - ba * h);
}

// Signed distance to a lens around the origin, pointed at y = ±b and w wide
// on either side of its middle.
float lens(vec2 p, float b, float w) {
  float d = 0.5 * (b * b / w - w);
  p = abs(p);
  if ((p.y - b) * d > p.x * b) {
    return length(p - vec2(0.0, b));
  }
  return length(p - vec2(-d, 0.0)) - d - w;
}

// Signed distance to a five-pointed star around the origin with its points r
// out and its inner corners rf of the way there.
float star(vec2 p, float r, float rf) {
  vec2 k1 = vec2(0.809017, -0.587785);
  vec2 k2 = vec2(-0.809017, -0.587785);
  p.x = abs(p.x);
  p -= 2.0 * max(dot(k1, p), 0.0) * k1;
  p -= 2.0 * max(dot(k2, p), 0.0) * k2;
  p.x = abs(p.x);
  p.y -= r;
  vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
  float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
  return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

vec2 turn(vec2 d, float angle) {
  float c = cos(angle);
  float n = sin(angle);
  return vec2(c * d.x + n * d.y, c * d.y - n * d.x);
}

// Light added to the picture the way a screen blend does, so it never goes
// past white.
vec3 glow(vec3 color, vec3 light) {
  return 1.0 - (1.0 - color) * (1.0 - clamp(light, 0.0, 1.0));
}

// The pure hue h of the way round the colour wheel from red.
vec3 hueOf(float h) {
  return clamp(abs(fract(h + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

// Per style: the cell size, how fast and which way the cells move, how far a
// particle sways and how many cells hold one. Snow is the default.
vec4 lookOf(int style) {
  if (style == 1) return vec4(0.13, -0.32, 0.08, 0.6);
  if (style == 2) return vec4(0.17, 0.12, 0.1, 0.35);
  if (style == 3) return vec4(0.15, 0.03, 0.0, 0.45);
  if (style == 4) return vec4(0.2, -1.5, 0.0, 0.7);
  if (style == 5) return vec4(0.2, -0.14, 0.1, 0.4);
  if (style == 6) return vec4(0.15, -0.12, 0.1, 0.45);
  if (style == 7) return vec4(0.18, 0.09, 0.08, 0.35);
  if (style == 8) return vec4(0.32, 0.025, 0.05, 0.45);
  if (style == 9) return vec4(0.2, 0.1, 0.06, 0.35);
  if (style == 10) return vec4(0.15, -0.1, 0.08, 0.45);
  if (style == 11) return vec4(0.18, 0.015, 0.06, 0.4);
  if (style == 12) return vec4(0.13, 0.35, 0.09, 0.55);
  if (style == 13) return vec4(0.2, -0.2, 0.1, 0.45);
  if (style == 14) return vec4(0.3, 0.1, 0.06, 0.35);
  if (style == 17) return vec4(0.22, 0.04, 0.07, 0.8);
  if (style == 18) return vec4(0.14, 0.45, 0.08, 0.25);
  if (style == 22) return vec4(0.4, -0.035, 0.04, 0.7);
  if (style == 23) return vec4(0.4, 0.03, 0.04, 0.8);
  return vec4(0.14, -0.22, 0.1, 0.75);
}

vec3 snowflake(vec3 color, vec2 d, vec3 g, float alpha) {
  float r = 0.07 + 0.05 * g.z;
  return mix(color, vec3(0.97, 0.98, 1.0), alpha * (1.0 - smoothstep(r * 0.3, r, length(d))));
}

vec3 confetti(vec3 color, vec2 d, vec3 h, vec3 g, float alpha, float t) {
  float tumble = cos(t * (3.0 + 3.0 * g.y) + 6.2832 * h.y);
  float edge = box(turn(d, 6.2832 * g.z + t * (1.5 + 2.5 * g.x) * sign(h.x - 0.5)), vec2(0.11 * abs(tumble) + 0.01, 0.05));
  vec3 paper = (0.55 + 0.45 * cos(6.2832 * (fract(g.z * 7.31) + vec3(0.0, 0.33, 0.67)))) * (0.65 + 0.35 * abs(tumble));
  return mix(color, paper, alpha * (1.0 - smoothstep(-0.012, 0.012, edge)));
}

vec3 heartParticle(vec3 color, vec2 d, vec3 g, float alpha, float t) {
  float size = 0.13 + 0.04 * g.z;
  float edge = heart(turn(d, 0.3 * sin(t * (1.0 + g.x) + 6.2832 * g.y)) / size + vec2(0.0, 0.5)) * size;
  vec3 pink = mix(vec3(0.93, 0.13, 0.3), vec3(1.0, 0.45, 0.65), fract(g.z * 7.31));
  return mix(color, pink, alpha * 0.92 * (1.0 - smoothstep(-0.012, 0.012, edge)));
}

vec3 sparkle(vec3 color, vec2 d, vec3 g, float alpha, float t) {
  float twinkle = 0.5 + 0.5 * sin(t * (1.6 + 1.6 * g.x) + 6.2832 * g.y);
  float reach = (0.1 + 0.1 * g.z) * (0.3 + 0.7 * twinkle);
  vec2 m = abs(d);
  float rays = exp(-m.x / 0.016) * max(1.0 - m.y / reach, 0.0) + exp(-m.y / 0.016) * max(1.0 - m.x / reach, 0.0);
  float core = exp(-dot(d, d) / (reach * reach * 0.05));
  return mix(color, vec3(1.0, 0.93, 0.75), alpha * twinkle * min(rays + core, 1.0));
}

// A streak along the way the drops fall, brightest at its leading end.
vec3 raindrop(vec3 color, vec2 d, vec3 g, float alpha, vec2 fall) {
  float along = dot(d, fall);
  float across = abs(fall.x * d.y - fall.y * d.x);
  float reach = 0.14 + 0.08 * g.z;
  float line = 1.0 - smoothstep(0.004, 0.011, length(vec2(across, max(abs(along) - reach, 0.0))));
  return mix(color, vec3(0.82, 0.88, 0.96), alpha * 0.7 * line * (0.25 + 0.75 * smoothstep(-reach, reach, along)));
}

// A lens-shaped leaf on a stalk that rocks with its sway and turns over as it
// falls, in reds, oranges, yellows and the odd brown.
vec3 leaf(vec3 color, vec2 d, vec3 h, vec3 g, float alpha, float t) {
  float tumble = cos(t * (1.2 + 1.2 * g.z) + 6.2832 * h.y);
  vec2 u = turn(d, 2.0 * g.z - 1.0 + 0.6 * cos(t * (0.6 + 0.6 * g.x) + 6.2832 * g.y));
  float blade = lens(u, 0.11, 0.05 * abs(tumble) + 0.006);
  float stalk = segment(u, vec2(0.0, -0.11), vec2(0.0, -0.128)) - 0.006;
  float hue = fract(g.z * 7.31);
  vec3 tone = mix(vec3(0.78, 0.2, 0.08), vec3(0.95, 0.5, 0.1), smoothstep(0.0, 0.5, hue));
  tone = mix(tone, vec3(0.92, 0.72, 0.18), smoothstep(0.5, 1.0, hue));
  tone = mix(tone, vec3(0.5, 0.28, 0.12), step(0.8, fract(g.z * 13.7)));
  tone *= (0.6 + 0.4 * abs(tumble)) * (1.0 - 0.35 * (1.0 - smoothstep(0.003, 0.007, abs(u.x))));
  tone = mix(tone, tone * 0.6, step(stalk, blade));
  return mix(color, tone, alpha * (1.0 - smoothstep(-0.012, 0.012, min(blade, stalk))));
}

// A cherry blossom petal: an egg with a notch in its wide end, fluttering and
// turning as the wind carries it, pale at the tip and pinker at the base.
vec3 petal(vec3 color, vec2 d, vec3 h, vec3 g, float alpha, float t) {
  float flutter = cos(t * (2.0 + 2.0 * g.y) + 6.2832 * h.y);
  vec2 u = turn(d, 6.2832 * g.z + t * (0.8 + 1.2 * g.x) * sign(h.x - 0.5));
  float w = 0.075 * (0.25 + 0.75 * abs(flutter));
  vec2 e = vec2(u.x / (w * (0.8 + 0.25 * clamp(u.y / 0.1, -1.0, 1.0))), u.y / 0.1);
  float edge = max(max((length(e) - 1.0) * w, max(abs(u.y) - 0.1, abs(u.x) - 0.08)), 0.03 - length(u - vec2(0.0, 0.11)));
  vec3 tone = mix(vec3(0.96, 0.55, 0.7), vec3(1.0, 0.87, 0.91), smoothstep(-1.0, 1.0, e.y)) * (0.75 + 0.25 * abs(flutter));
  return mix(color, tone, alpha * 0.95 * (1.0 - smoothstep(-0.012, 0.012, edge)));
}

// A soap bubble: a clear film that shimmers in rainbow colours, more so
// towards its rim, with a highlight up on its left.
vec3 bubble(vec3 color, vec2 d, vec3 g, float alpha, float t) {
  float r = 0.08 + 0.07 * g.z;
  float wobble = 0.04 * sin(t * (2.0 + 2.0 * g.x) + 6.2832 * g.y);
  vec2 u = d * vec2(1.0 + wobble, 1.0 - wobble);
  float l = length(u);
  float film = 1.0 - smoothstep(-0.006, 0.006, l - r);
  float rim = pow(clamp(l / r, 0.0, 1.0), 6.0) * film;
  vec3 iris = 0.6 + 0.4 * cos(6.2832 * (g.x + 0.12 * t + 0.5 * (u.x - 0.6 * u.y) / r + vec3(0.0, 0.33, 0.67)));
  vec2 shine = u - vec2(-0.4, 0.45) * r;
  color = mix(color, iris, alpha * (0.08 * film + 0.6 * rim));
  return glow(color, vec3(alpha * film * 0.8 * exp(-dot(shine, shine) / (0.04 * r * r))));
}

// A soft disc of out-of-focus light, brighter at its edge, slowly brightening
// and dimming.
vec3 bokeh(vec3 color, vec2 d, vec3 g, float alpha, float t) {
  float r = 0.11 + 0.08 * g.z;
  float l = length(d);
  float disc = (1.0 - smoothstep(r - 0.025, r, l)) * (0.6 + 0.4 * smoothstep(0.5 * r, r, l));
  float pulse = 0.5 + 0.5 * sin(t * (0.5 + 0.5 * g.x) + 6.2832 * g.y);
  vec3 tint = 0.75 + 0.25 * cos(6.2832 * (fract(g.z * 7.31) + vec3(0.0, 0.2, 0.45)));
  return glow(color, tint * (alpha * disc * (0.2 + 0.35 * pulse)));
}

// A note, single or two beamed together, rocking as it rises: pale, in a dark
// outline so it shows on light pictures too.
vec3 note(vec3 color, vec2 d, vec3 g, float alpha, float t) {
  float size = 0.155;
  bool pair = fract(g.z * 13.7) > 0.5;
  vec2 u = turn(d, 0.35 * sin(t * (1.0 + g.x) + 6.2832 * g.y)) / size + (pair ? vec2(0.36, 0.48) : vec2(0.14, 0.4));
  float edge = (length(turn(u, 0.4) / vec2(0.3, 0.21)) - 1.0) * 0.21;
  edge = min(edge, segment(u, vec2(0.27, 0.06), vec2(0.27, 1.0)) - 0.045);
  if (pair) {
    vec2 v = u - vec2(0.72, 0.16);
    edge = min(edge, (length(turn(v, 0.4) / vec2(0.3, 0.21)) - 1.0) * 0.21);
    edge = min(edge, segment(v, vec2(0.27, 0.06), vec2(0.27, 1.0)) - 0.045);
    edge = min(edge, segment(u, vec2(0.27, 0.93), vec2(0.99, 1.09)) - 0.075);
  } else {
    edge = min(edge, segment(u, vec2(0.27, 1.0), vec2(0.55, 0.62)) - 0.05);
    edge = min(edge, segment(u, vec2(0.55, 0.62), vec2(0.5, 0.42)) - 0.045);
  }
  edge *= size;
  float fill = 1.0 - smoothstep(-0.012, 0.012, edge);
  float ink = 1.0 - smoothstep(0.0, 0.03, edge);
  vec3 tint = 0.82 + 0.18 * cos(6.2832 * (fract(g.z * 7.31) + vec3(0.0, 0.33, 0.67)));
  color = mix(color, color * 0.35, alpha * 0.6 * max(ink - fill, 0.0));
  return mix(color, tint, alpha * fill);
}

// A spinning five-pointed star, gold or now and then silver, lighter towards
// its middle and glinting.
vec3 starParticle(vec3 color, vec2 d, vec3 h, vec3 g, float alpha, float t) {
  float r = 0.1 + 0.04 * g.z;
  float edge = star(turn(d, 6.2832 * g.z + t * (0.6 + 0.8 * g.x) * sign(h.x - 0.5)), r, 0.45);
  float inner = clamp(-edge / (0.35 * r), 0.0, 1.0);
  float glint = 0.5 + 0.5 * sin(t * (2.0 + 2.0 * g.y) + 6.2832 * h.y);
  vec3 tone = mix(vec3(0.93, 0.6, 0.1), vec3(1.0, 0.95, 0.6), inner);
  tone = mix(tone, vec3(0.72, 0.76, 0.84) + 0.24 * inner, step(0.75, fract(g.z * 7.31)));
  tone = min(tone * (0.85 + 0.25 * glint), vec3(1.0));
  return mix(color, tone, alpha * 0.95 * (1.0 - smoothstep(-0.012, 0.012, edge)));
}

// A firefly: a small yellow-green light wandering about, glowing up and
// fading away again.
vec3 firefly(vec3 color, vec2 d, vec3 g, float alpha, float t) {
  d.y -= 0.06 * sin(t * (0.5 + 0.5 * g.z) + 6.2832 * g.x);
  float blink = smoothstep(0.25, 0.9, 0.5 + 0.5 * sin(t * (0.9 + 0.9 * g.x) + 6.2832 * g.y));
  float r2 = dot(d, d);
  float core = exp(-r2 / 0.0008);
  vec3 tint = mix(vec3(0.75, 1.0, 0.3), vec3(1.0, 1.0, 0.85), core);
  return glow(color, tint * (blink * alpha * (core + 0.55 * exp(-r2 / 0.006))));
}

// An ember: a flickering spark streaked by its rise, dimming the higher it
// gets, height being 0 at the bottom of the picture and 1 at its top.
vec3 ember(vec3 color, vec2 d, vec3 g, float alpha, float t, float height) {
  d.x -= 0.03 * sin(t * (3.0 + 2.0 * g.z) + 6.2832 * g.x);
  float flicker = 0.6 + 0.4 * sin(t * (6.0 + 6.0 * g.x) + 6.2832 * g.y);
  vec2 e = d * vec2(1.0, 0.45);
  float core = exp(-dot(e, e) / 0.0006);
  vec3 tint = mix(mix(vec3(1.0, 0.32, 0.06), vec3(1.0, 0.72, 0.25), fract(g.z * 7.31)), vec3(1.0, 0.92, 0.7), 0.6 * core);
  return glow(color, tint * (alpha * flicker * (1.0 - 0.7 * height) * (1.3 * core + 0.5 * exp(-dot(d, d) / 0.0036))));
}

// A banknote, spinning and turning over as it falls: green paper with a dark
// frame and an oval in the middle.
vec3 banknote(vec3 color, vec2 d, vec3 h, vec3 g, float alpha, float t) {
  float tumble = cos(t * (2.0 + 2.0 * g.y) + 6.2832 * h.y);
  vec2 u = turn(d, 6.2832 * g.z + t * (0.6 + 1.0 * g.x) * sign(h.x - 0.5));
  float breadth = 0.062 * abs(tumble) + 0.004;
  float edge = box(u, vec2(0.12, breadth));
  float frame = box(u, vec2(0.106, breadth - 0.014 * abs(tumble)));
  float oval = length(vec2(u.x / 0.12 / 0.3, u.y / breadth / 0.62));
  vec3 dark = vec3(0.18, 0.42, 0.24);
  vec3 tone = mix(vec3(0.6, 0.8, 0.55), dark, smoothstep(-0.003, 0.003, frame));
  tone = mix(tone, vec3(0.78, 0.9, 0.72), 0.6 * (1.0 - smoothstep(0.8, 0.9, oval)));
  tone = mix(tone, dark, 0.85 * (1.0 - smoothstep(0.08, 0.16, abs(oval - 1.0))));
  tone *= 0.6 + 0.4 * abs(tumble);
  return mix(color, tone, alpha * (1.0 - smoothstep(-0.012, 0.012, edge)));
}

// A shiny balloon swinging on its string as it rises.
vec3 balloon(vec3 color, vec2 d, vec3 g, float alpha, float t) {
  float size = 0.16;
  vec2 u = turn(d, 0.12 * sin(t * (0.6 + 0.6 * g.x) + 6.2832 * g.y)) / size;
  vec2 q = u - vec2(0.0, 0.38);
  vec2 n = vec2(q.x * (1.0 - 0.15 * clamp(q.y / 0.72, -1.0, 1.0)) / 0.6, q.y / 0.72);
  float body = (length(n) - 1.0) * 0.6;
  float knot = length(u - vec2(0.0, -0.41)) - 0.08;
  float line = abs(u.x - 0.06 * sin(6.0 * u.y + 2.0 * t + 6.2832 * g.y)) - 0.02;
  line = max(line, max(-1.12 - u.y, u.y + 0.45));
  vec3 hue = clamp(abs(fract(fract(g.z * 7.31) + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
  vec3 tone = mix(vec3(1.0), hue, 0.8) * 0.92;
  vec2 shine = q - vec2(-0.25, 0.3);
  vec3 skin = tone * (1.0 - 0.35 * smoothstep(0.3, 1.0, length(n)));
  skin = mix(skin, vec3(1.0), 0.7 * exp(-dot(shine, shine) / 0.02));
  color = mix(color, vec3(0.9), alpha * 0.7 * (1.0 - smoothstep(0.0, 0.06, line)));
  color = mix(color, tone * 0.7, alpha * (1.0 - smoothstep(-0.075, 0.075, knot)));
  return mix(color, skin, alpha * 0.95 * (1.0 - smoothstep(-0.075, 0.075, body)));
}

// A butterfly fluttering along with its wings beating, turned towards where
// it is heading, 1 to the right and -1 to the left, in orange, blue, yellow,
// white or pink.
vec3 butterfly(vec3 color, vec2 d, vec3 h, vec3 g, float alpha, float t, float heading) {
  d.y -= 0.05 * sin(t * (2.0 + 2.0 * g.x) + 6.2832 * h.y);
  vec2 u = turn(d, -heading * (0.7 + 0.2 * sin(t * (1.1 + g.z) + 6.2832 * g.x)));
  float beat = abs(cos(t * (9.0 + 5.0 * g.y) + 6.2832 * h.x));
  float open = 0.2 + 0.8 * beat;
  vec2 w = vec2(abs(u.x) / open, u.y);
  float fore = (length(turn(w - vec2(0.07, 0.035), 0.5) / vec2(0.075, 0.048)) - 1.0) * 0.048;
  float hind = (length(turn(w - vec2(0.05, -0.04), -0.45) / vec2(0.05, 0.038)) - 1.0) * 0.038;
  float wing = min(fore, hind) * open;
  float body = segment(u, vec2(0.0, -0.06), vec2(0.0, 0.065)) - 0.011;
  float pick = fract(g.z * 7.31);
  vec3 tone = vec3(1.0, 0.55, 0.1);
  tone = mix(tone, vec3(0.2, 0.55, 1.0), step(0.3, pick));
  tone = mix(tone, vec3(1.0, 0.86, 0.25), step(0.5, pick));
  tone = mix(tone, vec3(0.97, 0.97, 0.95), step(0.7, pick));
  tone = mix(tone, vec3(1.0, 0.5, 0.75), step(0.85, pick));
  vec3 rim = mix(vec3(0.08), vec3(0.45), step(0.7, pick) * (1.0 - step(0.85, pick)));
  tone = mix(tone, rim, smoothstep(-0.018, -0.008, wing));
  float spot = length(w - vec2(0.105, 0.05)) - 0.012;
  tone = mix(tone, vec3(0.98), 1.0 - smoothstep(-0.004, 0.004, spot));
  tone *= 0.65 + 0.35 * beat;
  color = mix(color, tone, alpha * (1.0 - smoothstep(-0.012, 0.012, wing)));
  return mix(color, vec3(0.12, 0.1, 0.08), alpha * (1.0 - smoothstep(-0.006, 0.006, body)));
}

// One firework [age] seconds after its burst, placed and coloured by [seed],
// on a picture of [size] whose shorter side is s, [scale] times the default
// size, in a [wind] from -1 to 1, t seconds into the effect: before the
// burst its rocket rises from
// below the picture, trailing light; after it, its sparks fly out, fall and
// fade and drift with the wind, over a glow that never lights more than the
// middle of the burst.
vec3 firework(vec3 color, vec2 p, vec2 size, float s, float scale, float wind, float t, float age, float seed, float alpha) {
  if (age < -kRocketRise || age >= kBurstLife) return color;
  vec3 h = hash3(vec2(seed, 7.0));
  vec3 k = hash3(vec2(seed, 13.0));
  vec2 center = vec2((0.15 + 0.7 * h.x) * size.x, (0.55 + 0.3 * h.y) * size.y);
  vec3 tint = mix(hueOf(k.x), vec3(1.0), 0.25);
  vec3 second = fract(k.z * 7.31) > 0.5 ? mix(hueOf(k.y), vec3(1.0), 0.25) : tint;
  float w = 0.004 * s * scale;
  if (age < 0.0) {
    float u = 1.0 + age / kRocketRise;
    vec2 launch = vec2(center.x + (k.z - 0.5) * 0.25 * s, -0.05 * s);
    vec2 head = mix(launch, center, 1.0 - (1.0 - u) * (1.0 - u));
    vec2 way = normalize(center - launch);
    float trail = s * (0.02 + 0.1 * (1.0 - u));
    float d = segment(p, head - way * trail, head);
    float back = clamp(dot(head - p, way) / trail, 0.0, 1.0);
    float flicker = 0.75 + 0.25 * sin(t * 40.0 + seed * 3.0);
    vec2 e = p - head;
    float light = exp(-d * d / (w * w)) * (1.0 - back) + exp(-dot(e, e) / (9.0 * w * w));
    return glow(color, vec3(1.0, 0.85, 0.6) * (light * flicker * alpha));
  }
  float spread = 1.0 - exp(-3.2 * age);
  float reach = s * (0.15 + 0.08 * h.z) * scale;
  float fade = 1.0 - age / kBurstLife;
  fade *= fade;
  vec2 q = p - center;
  q += vec2(-0.1 * wind * age, 0.09 * scale * age * age) * s;
  float streak = 0.07 * s * scale;
  float bound = reach + 4.0 * w;
  vec3 light = vec3(0.0);
  if (dot(q, q) < bound * bound) {
    for (int j = 0; j < 24; j++) {
      float n = float(j);
      vec3 r = hash3(vec2(seed * 0.37 + 0.5, n));
      float angle = (n + 0.5 + 0.7 * (r.x - 0.5)) * 6.2832 / kSparks;
      vec2 way = vec2(cos(angle), sin(angle));
      float far = reach * spread * (0.65 + 0.35 * r.y);
      float trail = max(min(streak, far), 0.001);
      float along = dot(q, way);
      float across = abs(q.x * way.y - q.y * way.x);
      float back = clamp((far - along) / trail, 0.0, 1.0);
      float d = length(vec2(across, max(along - far, 0.0) + max(far - trail - along, 0.0)));
      float twinkle = age > 1.1 ? 0.5 + 0.5 * sin(t * 30.0 + n * 2.1 + seed) : 1.0;
      float spark = exp(-d * d / (w * w)) * (1.0 - 0.8 * back) * twinkle;
      light += mix(r.z > 0.5 ? second : tint, vec3(1.0), 0.6 * (1.0 - back)) * spark;
    }
  }
  float bloom = min(reach, 0.2 * s);
  float halo = 0.3 * exp(-6.0 * age) * exp(-dot(q, q) / (bloom * bloom * 0.4));
  return glow(color, (light * fade + tint * halo) * alpha);
}

// Value noise: a random value at each corner of the unit grid, smoothly
// blended between them.
float noise(vec2 x) {
  vec2 i = floor(x);
  vec2 f = fract(x);
  vec2 u = f * f * (3.0 - 2.0 * f);
  float a = hash3(i).x;
  float b = hash3(i + vec2(1.0, 0.0)).x;
  float c = hash3(i + vec2(0.0, 1.0)).x;
  float e = hash3(i + vec2(1.0, 1.0)).x;
  return mix(mix(a, b, u.x), mix(c, e, u.x), u.y);
}

// Three octaves of [noise], from 0 to 1.
float clouds(vec2 x) {
  return 0.5 * noise(x) + 0.3 * noise(2.03 * x + vec2(5.2, 1.3)) + 0.2 * noise(4.01 * x + vec2(1.7, 9.2));
}

// Fog in two banks drifting [drift] shorter sides s a second over a picture
// [height] high, the far one slower, thicker towards the bottom, its swirls
// [scale] times the default size: [thickness] of it at most, and a fifth of
// that where the banks thin out.
vec3 fog(vec3 color, vec2 p, float height, float s, float scale, float t, float drift, float thickness) {
  float unit = s * 0.5 * scale;
  vec2 q = p / unit;
  vec2 shift = vec2(drift, 0.01) * t * s / unit;
  float far = clouds(q - 0.6 * shift);
  float near = clouds(0.6 * (q - shift) + vec2(17.0, 3.0));
  float density = smoothstep(0.35, 0.8, 0.55 * far + 0.45 * near) * (1.0 - 0.45 * p.y / height);
  return mix(color, vec3(0.85, 0.87, 0.9), 0.9 * thickness * (0.2 + 0.8 * density));
}

// Flames licking up from the bottom of a picture [size] large, whose shorter
// side is s: tongues of value noise rising [speed] times as fast as the
// default, [scale] times the default size and leaning with the [wind], on
// average about four fifths as high as [reach] of the picture and never above
// 2.6 times [reach], over a warm glow that fades higher up and brightens and
// dims slowly; [alpha] of them. The glow changes by a tenth of its light at
// most, far too little and too slowly to flash.
vec3 flames(vec3 color, vec2 p, vec2 size, float s, float scale, float speed, float wind, float t, float reach, float alpha) {
  float top = size.y * reach;
  float y = p.y / top;
  float rise = speed * t;
  float warm = 0.42 * exp(-1.6 * max(y - 0.4, 0.0)) * (0.9 + 0.1 * noise(vec2(1.7 * rise, 5.3)));
  color = glow(color, vec3(1.0, 0.45, 0.12) * (warm * alpha));
  if (y >= 2.6) return color;
  float unit = s * 0.09 * scale;
  float x = (p.x - wind * 0.4 * y * y * top) / unit;
  vec2 q = vec2(x, 0.4 * p.y / unit - 1.3 * rise);
  q.x += 0.5 * (noise(0.6 * q + vec2(3.1, 0.0)) - 0.5);
  float n = clamp(clouds(q), 0.2, 0.85);
  float column = 0.7 + 0.5 * noise(vec2(0.3 * x, 0.35 * rise + 9.1));
  float tongue = column * (0.45 + 2.4 * (n - 0.2) * (n - 0.2) / 0.65);
  float heat = (1.0 - y / tongue) * (0.7 + 0.45 * noise(vec2(0.8 * x + 4.7, 1.1 * rise)));
  vec3 fire = mix(vec3(0.75, 0.1, 0.02), vec3(1.0, 0.42, 0.05), smoothstep(0.0, 0.3, heat));
  fire = mix(fire, vec3(1.0, 0.75, 0.22), smoothstep(0.3, 0.7, heat));
  fire = mix(fire, vec3(1.0, 0.93, 0.65), smoothstep(0.75, 1.1, heat));
  return mix(color, fire, alpha * smoothstep(0.0, 0.3, heat) * (0.7 + 0.25 * min(heat, 1.0)));
}

// Shooting stars over a picture [size] large, whose shorter side is s, t
// seconds into the effect. Each of three lanes takes a turn every few
// seconds, [speed] times as often as the default; a hash of the lane and the
// turn says whether a meteor streaks by in it, [chance] of the turns sending
// one, and when, where from and how steeply. It crosses the picture in
// kMeteorLife seconds of its own, down to the right or the left, the [wind]
// tipping which: a bright head trailing a tail [scale] times the default
// length that fades behind it, flaring up and burning out; [alpha] of them.
vec3 meteors(vec3 color, vec2 p, vec2 size, float s, float scale, float speed, float wind, float t, float chance, float alpha) {
  float w = 0.005 * s * scale;
  for (int i = 0; i < 3; i++) {
    float lane = float(i);
    float period = 2.3 + 0.7 * lane;
    float own = t * speed + 0.9 * lane;
    float cycle = floor(own / period);
    vec3 r = hash3(vec2(cycle, 5.0 + 7.0 * lane));
    if (r.z >= chance) continue;
    float age = own - cycle * period - r.x * (period - kMeteorLife);
    if (age < 0.0 || age >= kMeteorLife) continue;
    vec3 k = hash3(vec2(cycle, 11.0 + 7.0 * lane));
    float side = r.y < 0.5 + 0.5 * wind ? 1.0 : -1.0;
    vec2 way = normalize(vec2(side, -0.45 - 0.5 * k.x));
    vec2 start = vec2((0.5 - side * (0.5 - 0.5 * k.y)) * size.x, (0.6 + 0.35 * k.z) * size.y);
    float u = age / kMeteorLife;
    float travelled = 1.1 * s * u;
    vec2 e = p - start - way * travelled;
    float behind = -dot(e, way);
    float across = abs(e.x * way.y - e.y * way.x);
    float back = clamp(behind / max(min(0.4 * s * scale, travelled), 0.001), 0.0, 1.0);
    float width = w * (1.0 - 0.6 * back);
    float d = length(vec2(across, max(-behind, 0.0)));
    float streak = exp(-d * d / (width * width)) * (1.0 - back) * (1.0 - back);
    float r2 = dot(e, e) / (w * w);
    float flare = smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.55, 1.0, u));
    vec3 light = vec3(0.7, 0.82, 1.0) * streak + vec3(1.4) * exp(-r2 / 6.0) + vec3(0.14, 0.16, 0.18) * exp(-r2 / 60.0);
    color = glow(color, light * (flare * alpha));
  }
  return color;
}
// Signed distance to the triangle a, b, c: Inigo Quilez's sdTriangle.
float triangle(vec2 p, vec2 a, vec2 b, vec2 c) {
  vec2 e0 = b - a;
  vec2 e1 = c - b;
  vec2 e2 = a - c;
  vec2 v0 = p - a;
  vec2 v1 = p - b;
  vec2 v2 = p - c;
  vec2 q0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0);
  vec2 q1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0);
  vec2 q2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
  float o = sign(e0.x * e2.y - e0.y * e2.x);
  vec2 d = min(min(vec2(dot(q0, q0), o * (v0.x * e0.y - v0.y * e0.x)), vec2(dot(q1, q1), o * (v1.x * e1.y - v1.y * e1.x))), vec2(dot(q2, q2), o * (v2.x * e2.y - v2.y * e2.x)));
  return -sqrt(d.x) * sign(d.y);
}

// Signed distance to a paper plane one unit long, in its own frame: its nose
// ahead at x = 0.55, its fold along the x axis, its left wing towards y > 0
// and [left] as wide as when level, its right one [right] as wide, and the
// back cut in a shallow notch where the wings meet at the fold.
float paperPlane(vec2 q, float left, float right) {
  vec2 tipLeft = vec2(-0.45, 0.28 * left);
  vec2 tipRight = vec2(-0.45, -0.28 * right);
  return max(triangle(q, vec2(0.55, 0.0), tipLeft, tipRight), -triangle(q, tipLeft, vec2(-0.38, 0.0), tipRight));
}

// Paper planes gliding across a picture [size] large, whose shorter side is
// s, t seconds into the effect. Each of six lanes, the lowest first, sends
// one plane after another across on a gently winding way, [speed] times as
// fast as the default, the more [intensity] the more of the lanes; a hash of
// the lane and the flight picks which way it flies, the [wind] tipping that,
// how high up the picture, how steeply and how it winds. A plane is [scale]
// times the default size, larger the higher its lane, and banks into its
// turns: its wings, folded up from the middle, are lit from the top left, the
// one it lowers wider and the other narrower. Its shadow falls down to the
// right, further and softer the higher it flies, also on the planes below;
// [alpha] of them.
vec3 paperPlanes(vec3 color, vec2 p, vec2 size, float s, float scale, float speed, float wind, float t, float intensity, float alpha) {
  vec3 light = vec3(-0.4056, 0.5070, 0.7605);
  for (int i = 0; i < 6; i++) {
    float lane = float(i);
    // The middle lanes fly first, then the highest and the lowest.
    float rank = lane < 2.0 ? lane + 4.0 : lane - 2.0;
    if (rank > 0.5 && rank >= 6.0 * intensity * intensity) continue;
    float height = (lane + 0.5) / 6.0;
    float len = 0.17 * s * scale * (0.8 + 0.4 * height);
    float lift = len * (0.25 + 0.5 * height);
    float blur = 0.04 + 0.1 * height;
    // Half the way across, from where a plane and its shadow lie wholly
    // outside one side of the picture to where they leave the other.
    float reach = (0.5 * size.x + 0.62 * len + lift + 0.03 * s) / 0.9394;
    float way = 2.0 * reach;
    float travelled = 0.38 * s * (0.85 + 0.3 * fract(0.3 + 0.754877 * lane)) * speed * t + fract(0.5 + 0.381966 * rank) * way;
    float flight = floor(travelled / way);
    float along = travelled - flight * way - reach;
    vec3 k = hash3(vec2(flight, 3.0 + 7.0 * lane));
    vec3 r = hash3(vec2(flight, 5.0 + 7.0 * lane));
    float side = k.x < 0.5 + 0.5 * wind ? 1.0 : -1.0;
    float tilt = 0.7 * (k.y - 0.5);
    vec2 dir = vec2(side * cos(tilt), sin(tilt));
    vec2 across = vec2(-dir.y, dir.x);
    float swing = s * (0.03 + 0.05 * r.x);
    float wave = 6.2832 / (s * (0.8 + 0.7 * r.y));
    float phase = wave * along + 6.2832 * r.z;
    float slope = swing * wave * cos(phase);
    vec2 e = p - vec2(0.5 * size.x, (0.12 + 0.76 * k.z) * size.y) - dir * along - across * (swing * sin(phase));
    float bound = (0.55 + blur) * len + 0.86 * lift;
    if (dot(e, e) > bound * bound) continue;
    vec2 ahead = normalize(dir + across * slope);
    vec2 leftward = vec2(-ahead.y, ahead.x);
    // It rolls into the turn, the more the tighter it turns: left, raising
    // its right wing, where the way bends to the left.
    float turning = -0.3 * s * swing * wave * wave * sin(phase) / pow(1.0 + slope * slope, 1.5);
    float bank = 0.5 * turning / sqrt(1.0 + turning * turning);
    float raiseLeft = 0.3 - bank;
    float raiseRight = 0.3 + bank;
    float wideLeft = cos(raiseLeft);
    float wideRight = cos(raiseRight);
    vec2 g = e - vec2(0.533, -0.667) * lift;
    float shadow = paperPlane(vec2(dot(g, ahead), dot(g, leftward)) / len, wideLeft, wideRight);
    color *= 1.0 - alpha * (0.3 - 0.1 * height) * (1.0 - smoothstep(-blur, blur, shadow));
    vec2 q = vec2(dot(e, ahead), dot(e, leftward)) / len;
    float d = paperPlane(q, wideLeft, wideRight);
    float pixel = 0.8 / len;
    if (d >= pixel) continue;
    // Each wing faces up and in, so the light from the top left falls on it
    // as its rise and the turn tip it.
    float towards = dot(light.xy, leftward);
    float litLeft = max(cos(raiseLeft) * light.z - sin(raiseLeft) * towards, 0.0);
    float litRight = max(cos(raiseRight) * light.z + sin(raiseRight) * towards, 0.0);
    vec3 paper = vec3(0.98, 0.98, 0.96) * (0.62 + 0.4 * mix(litRight, litLeft, smoothstep(-pixel, pixel, q.y)));
    // The fold sinks into a shaded crease, the folded-in nose shows faintly
    // on each wing, and the edges darken a little, so a plane shows on white.
    paper *= 1.0 - 0.22 * exp(-abs(q.y) / 0.02);
    float layer = min(segment(q, vec2(0.55, 0.0), vec2(-0.4, 0.1 * wideLeft)), segment(q, vec2(0.55, 0.0), vec2(-0.4, -0.1 * wideRight)));
    paper *= 1.0 - 0.12 * (1.0 - smoothstep(0.0, 0.012, layer));
    paper *= 1.0 - 0.25 * (1.0 - smoothstep(0.0, 0.035, -d));
    color = mix(color, min(paper, vec3(1.0)), alpha * (1.0 - smoothstep(-pixel, pixel, d)));
  }
  return color;
}

// Paper streamers: narrow bands of paper curled into long loose spirals that
// spin as they fall, in lanes across the frame at three depths. The half of
// each turn that faces away is darker and lies behind.
vec3 streamers(vec3 color, vec2 p, float s, float scale, float speed, float wind, float t, float intensity, float fade) {
  for (int k = 0; k < 3; k++) {
    float depth = 0.55 + 0.225 * float(k);
    vec2 cell = s * scale * depth * vec2(0.2, 0.95);
    float fall = t * s * depth * speed;
    vec2 at = vec2(p.x - 0.3 * wind * fall, p.y + 0.2 * fall);
    float lane = floor(at.x / cell.x);
    for (int i = -1; i <= 1; i++) {
      float x = lane + float(i);
      float lift = hash3(vec2(x, 7.0 + 31.0 * float(k))).x;
      float y = at.y / cell.y + lift;
      vec3 h = hash3(vec2(x, floor(y)) + 113.0 * float(k));
      if (h.z >= 0.2 + 0.6 * intensity) continue;
      vec3 g = hash3(vec2(x, floor(y)) + 113.0 * float(k) + 17.0);
      // How far along the band, 0 at its lower end, and its spiral's reach.
      float v = (fract(y) - 0.1) / (0.45 + 0.35 * h.y);
      if (v <= 0.0 || v >= 1.0) continue;
      float radius = cell.x * (0.13 + 0.09 * g.x) * (0.55 + 0.45 * v);
      float sway = cell.x * (0.22 * sin(2.4 * v + t * (0.7 + 0.6 * g.y) + 6.2832 * g.z) + 0.5 * (h.x - 0.5));
      float across = (at.x - (x + 0.5) * cell.x - sway) / radius;
      if (abs(across) >= 1.0) continue;
      float turns = 5.0 + 4.0 * g.y;
      float spin = v * turns + t * (0.5 + 0.7 * g.x) * (g.z < 0.5 ? -1.0 : 1.0);
      float swing = asin(across) / 6.2831853;
      float front = abs(fract(spin - swing) - 0.5);
      float back = abs(fract(spin + swing + 0.5) - 0.5);
      float pixel = 0.7 * turns / (cell.y * (0.45 + 0.35 * h.y)) * (1.0 + 0.16 / max(1.0 - across * across, 0.02));
      float pick = fract(g.z * 7.31);
      vec3 tone = vec3(1.0, 0.25, 0.35);
      tone = mix(tone, vec3(1.0, 0.8, 0.15), step(0.22, pick));
      tone = mix(tone, vec3(0.2, 0.75, 1.0), step(0.42, pick));
      tone = mix(tone, vec3(0.3, 0.85, 0.4), step(0.62, pick));
      tone = mix(tone, vec3(0.85, 0.4, 1.0), step(0.82, pick));
      float ends = smoothstep(0.0, 0.02, v) * (1.0 - smoothstep(0.98, 1.0, v));
      float alpha = (0.55 + 0.45 * depth) * fade * ends * (1.0 - smoothstep(0.94, 1.0, abs(across)));
      float shade = 0.7 + 0.3 * sqrt(1.0 - across * across);
      color = mix(color, tone * 0.5 * shade, alpha * (1.0 - smoothstep(0.17 - pixel, 0.17 + pixel, back)));
      color = mix(color, min(tone * (0.35 + 0.65 * shade) + 0.12 * exp(-(across + 0.35) * (across + 0.35) / 0.06), vec3(1.0)), alpha * (1.0 - smoothstep(0.17 - pixel, 0.17 + pixel, front)));
    }
  }
  return color;
}

// A dandelion seed: a brown seed on a thin stalk under a parachute of fine
// white hairs, tilted into the wind and rocking.
vec3 dandelion(vec3 color, vec2 d, vec3 h, vec3 g, float alpha, float t, float heading) {
  d.y -= 0.03 * sin(t * (0.8 + 0.6 * g.x) + 6.2832 * h.y);
  vec2 u = turn(d, -heading * (0.35 + 0.25 * sin(t * (0.7 + 0.5 * g.z) + 6.2832 * g.x))) / (0.75 + 0.5 * g.y);
  float stalk = segment(u, vec2(0.0, -0.1), vec2(0.004, 0.02)) - 0.0022;
  float seed = lens(u - vec2(0.0, -0.118), 0.03, 0.0085);
  vec2 v = u - vec2(0.004, 0.02);
  float r = length(v);
  float a = atan(v.x, v.y + 0.0001);
  float count = 9.0;
  float hair = 0.2;
  float n = clamp(floor(a / hair + 0.5), -0.5 * (count - 1.0), 0.5 * (count - 1.0));
  float reach = 0.115 - 0.0035 * n * n * 0.25;
  float off = abs(sin(a - n * hair)) * r;
  float strand = max(off - 0.0016, r - reach);
  vec2 tip = v - reach * vec2(sin(n * hair), cos(n * hair));
  // The hairs fork into a little tuft at their tips.
  float tuft = max(abs(length(tip) - 0.012) - 0.0022, -dot(tip, v));
  tuft = min(tuft, length(tip) - 0.004);
  float down = exp(-r * r / 0.006) * step(0.0, v.y + 0.02);
  color = mix(color, vec3(0.45, 0.33, 0.2), alpha * (1.0 - smoothstep(-0.003, 0.004, min(stalk, seed))));
  color = mix(color, vec3(0.98, 0.98, 0.95), alpha * 0.3 * down);
  return mix(color, vec3(0.99, 0.99, 0.97), alpha * 0.92 * (1.0 - smoothstep(-0.0015, 0.0045, v.y > -0.02 ? min(strand, tuft) : 1.0)));
}

// A bat: a dark silhouette with pointed ears and scalloped wings that beat,
// banking as it goes, with a faint violet rim so it shows at night.
vec3 bat(vec3 color, vec2 d, vec3 h, vec3 g, float alpha, float t, float heading) {
  float beat = sin(t * (11.0 + 6.0 * g.y) + 6.2832 * h.x);
  d.y -= 0.03 * sin(t * (1.6 + g.x) + 6.2832 * h.y) - 0.008 * beat;
  vec2 u = turn(d, -heading * (0.18 + 0.2 * sin(t * (1.3 + g.z) + 6.2832 * g.x)));
  float x = abs(u.x);
  float open = 0.8 + 0.2 * beat;
  float w = x / open;
  float y = u.y - 0.55 * beat * x * (0.6 + 2.0 * w);
  float rise = w < 0.085 ? 0.022 + 0.42 * (w - 0.02) : 0.0493 - 0.3 * (w - 0.085);
  float under = -0.036 + 0.26 * w + 0.026 * abs(sin(w * 53.0));
  float wing = max(max(y - rise, under - y), w - 0.165);
  float body = (length(u / vec2(0.017, 0.036)) - 1.0) * 0.017;
  float head = length(u - vec2(0.0, 0.034)) - 0.0145;
  float ear = max(abs(x - 0.009) * 2.2 + (u.y - 0.063), 0.036 - u.y) * 0.6;
  float shape = min(min(wing, body), min(head, ear));
  vec3 tone = mix(vec3(0.045, 0.035, 0.07), vec3(0.3, 0.24, 0.42), smoothstep(-0.007, -0.001, shape));
  return mix(color, tone, alpha * (1.0 - smoothstep(-0.003, 0.004, shape)));
}

// Stars that fly towards the viewer out of a point the wind moves aside: six
// sheets of them, each growing from far to near and then starting over, drawn
// out along the way they fly.
vec3 starFlight(vec3 color, vec2 p, vec2 size, float s, float scale, float speed, float wind, float t, float intensity, float fade) {
  vec2 x = (p - vec2(0.5 + 0.3 * wind, 0.5) * size) / s;
  color *= 1.0 - 0.4 * intensity * fade;
  for (int k = 0; k < 6; k++) {
    float trip = 0.2 * t * speed + float(k) / 6.0;
    float way = fract(trip);
    float zoom = 11.0 * (1.0 - way) * (1.0 - way) + 1.1;
    vec2 q = x * zoom + 0.37 * float(k);
    vec2 id = floor(q);
    vec3 h = hash3(id + 57.0 * floor(trip) + 13.0 * float(k));
    if (h.z >= 0.15 + 0.7 * intensity) continue;
    vec3 g = hash3(id + 57.0 * floor(trip) + 13.0 * float(k) + 17.0);
    vec2 d = q - id - 0.3 - 0.4 * h.xy;
    vec2 star = q - d - 0.37 * float(k);
    vec2 u = star / max(length(star), 0.05);
    float along = dot(d, u);
    float across = abs(d.x * u.y - d.y * u.x);
    float reach = 0.05 + 0.22 * way * min(length(star), 1.0);
    float body = max(abs(along) - reach, 0.0);
    // Thinner towards its tail, which points back to where it came from.
    float head = clamp(0.5 + 0.5 * along / reach, 0.0, 1.0);
    float thin = (0.012 + 0.016 * g.x) * scale * (0.6 + 0.4 * way) * (0.3 + 0.7 * head);
    float near = sqrt(body * body + across * across);
    float shine = exp(-near * near / (thin * thin)) + 0.22 * exp(-near / (3.0 * thin));
    shine *= smoothstep(0.0, 0.25, way) * (1.0 - smoothstep(0.88, 1.0, way)) * (1.0 - smoothstep(0.2, 0.3, max(abs(d.x), abs(d.y)) - 0.2));
    vec3 tint = mix(vec3(0.6, 0.78, 1.0), vec3(1.0, 0.93, 0.8), g.y);
    color = glow(color, tint * min(shine, 1.0) * fade);
  }
  return color;
}

// Colour powder: four clouds of it that burst open one after another, each in
// a colour and at a place of its own, spread, sink and thin out.
vec3 colorPowder(vec3 color, vec2 p, vec2 size, float s, float scale, float speed, float wind, float t, float intensity, float fade) {
  for (int k = 0; k < 4; k++) {
    float turn0 = 0.3 * t * speed + 0.25 * float(k) + 0.2;
    float age = fract(turn0);
    vec3 h = hash3(vec2(floor(turn0) + 3.0, 19.0 * float(k) + 5.0));
    float spread = 1.0 - exp(-5.0 * age);
    vec2 at = vec2(0.12 + 0.76 * h.x, 0.2 + 0.6 * h.y) * size;
    at += vec2(0.3 * wind, -0.14 * age) * s * age;
    float radius = (0.12 + 0.36 * spread) * s * scale;
    vec2 d = (p - at) / radius;
    float r = length(d);
    if (r > 1.25) continue;
    // The noise rides outwards with the cloud, which billows as it goes.
    vec2 x = d * (1.4 + 1.2 * spread) + 31.0 * h.xy + 7.0 * float(k);
    float puff = clouds(x + 0.6 * clouds(2.1 * x + 0.3 * age));
    float body = smoothstep(0.0, 0.55, 1.05 - r + 1.1 * (puff - 0.5));
    float grain = hash3(floor(p / max(0.004 * s, 1.0)) + 11.0 * float(k)).x;
    float dense = body * (0.45 + 0.55 * puff) + 0.3 * body * (grain - 0.5);
    float life = smoothstep(0.0, 0.14, age) * (1.0 - age * age);
    vec3 tint = hueOf(fract(h.z + 0.27 * float(k)));
    tint = mix(tint, vec3(1.0), 0.12) * (0.45 + 0.95 * puff + 0.16 * d.y);
    color = mix(color, clamp(tint, 0.0, 1.0), clamp(2.1 * dense * life * (0.35 + 0.65 * intensity) * min(4.0 * intensity, 1.0), 0.0, 1.0) * fade);
  }
  return color;
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float t = uTime;
  int style = int(uStyle + 0.5);
  vec3 color = tap(p);
  if (uIntensity <= 0.0 || uFade <= 0.0) {
    gl_FragColor = vec4(color, 1.0);
    return;
  }
  vec4 look = lookOf(style);
  // How fast the cells move sideways: the wind, and the slant of the rain and
  // the petals, the fog's drift, the butterflies' and bats' flight and the
  // dandelion seeds'.
  float base = style == 4 ? 0.22 : (style == 6 ? 0.08 : (style == 16 ? 0.05 : (style == 17 ? 0.12 : (style == 22 ? 0.1 : (style == 23 ? 0.3 : 0.0)))));
  float drift = base * uSpeed + 0.3 * uWind;
  if (style == 15) {
    float alpha = uFade * 1.4;
    color = firework(color, p, uSize, s, uScale, uWind, t, uBursts0.x, uBursts0.y, alpha);
    color = firework(color, p, uSize, s, uScale, uWind, t, uBursts0.z, uBursts0.w, alpha);
    color = firework(color, p, uSize, s, uScale, uWind, t, uBursts1.x, uBursts1.y, alpha);
    color = firework(color, p, uSize, s, uScale, uWind, t, uBursts1.z, uBursts1.w, alpha);
    color = firework(color, p, uSize, s, uScale, uWind, t, uBursts2.x, uBursts2.y, alpha);
    color = firework(color, p, uSize, s, uScale, uWind, t, uBursts2.z, uBursts2.w, alpha);
    color = firework(color, p, uSize, s, uScale, uWind, t, uBursts3.x, uBursts3.y, alpha);
    color = firework(color, p, uSize, s, uScale, uWind, t, uBursts3.z, uBursts3.w, alpha);
    color = firework(color, p, uSize, s, uScale, uWind, t, uBursts4.x, uBursts4.y, alpha);
    color = firework(color, p, uSize, s, uScale, uWind, t, uBursts4.z, uBursts4.w, alpha);
    color = firework(color, p, uSize, s, uScale, uWind, t, uBursts5.x, uBursts5.y, alpha);
    color = firework(color, p, uSize, s, uScale, uWind, t, uBursts5.z, uBursts5.w, alpha);
    gl_FragColor = vec4(color, 1.0);
    return;
  }
  if (style == 16) {
    gl_FragColor = vec4(fog(color, p, uSize.y, s, uScale, t, drift, uIntensity * uFade), 1.0);
    return;
  }
  if (style == 19) {
    gl_FragColor = vec4(meteors(color, p, uSize, s, uScale, uSpeed, uWind, t, 0.9 * uIntensity, uFade), 1.0);
    return;
  }
  if (style == 20) {
    gl_FragColor = vec4(paperPlanes(color, p, uSize, s, uScale, uSpeed, uWind, t, uIntensity, uFade), 1.0);
    return;
  }
  if (style == 21) {
    gl_FragColor = vec4(streamers(color, p, s, uScale, uSpeed, uWind, t, uIntensity, uFade), 1.0);
    return;
  }
  if (style == 24) {
    gl_FragColor = vec4(starFlight(color, p, uSize, s, uScale, uSpeed, uWind, t, uIntensity, uFade), 1.0);
    return;
  }
  if (style == 25) {
    gl_FragColor = vec4(colorPowder(color, p, uSize, s, uScale, uSpeed, uWind, t, uIntensity, uFade), 1.0);
    return;
  }
  // The flames reach higher the more intense, and their sparks die out a
  // little above them.
  float reach = 0.08 + 0.22 * uIntensity;
  float sparks = 1.0;
  if (style == 18) {
    color = flames(color, p, uSize, s, uScale, uSpeed, uWind, t, reach, uFade);
    sparks = 1.0 - smoothstep(0.5, 2.4, p.y / (uSize.y * reach));
  }
  float rise = look.y * uSpeed;
  vec2 fall = normalize(vec2(drift, rise));
  for (int k = 0; k < 3; k++) {
    float depth = 0.55 + 0.225 * float(k);
    vec2 q = (p - vec2(drift * depth * t * s, rise * depth * t * s)) / (s * look.x * uScale * depth) + vec2(0.37 * float(k), 0.0);
    vec2 id = floor(q) + vec2(131.0, 71.0) * float(k);
    vec3 h = hash3(id);
    if (h.z >= look.w * uIntensity) continue;
    vec3 g = hash3(id + 17.0);
    vec2 d = fract(q) - (0.25 + 0.5 * h.xy);
    d.x -= look.z * sin(t * (0.6 + 0.6 * g.x) + 6.2832 * g.y);
    float alpha = (0.55 + 0.45 * depth) * uFade;
    // Two chains rather than one, which SkSL would find nested too deep.
    if (style < 8) {
      if (style == 1) {
        color = confetti(color, d, h, g, alpha, t);
      } else if (style == 2) {
        color = heartParticle(color, d, g, alpha, t);
      } else if (style == 3) {
        color = sparkle(color, d, g, alpha, t);
      } else if (style == 4) {
        color = raindrop(color, d, g, alpha, fall);
      } else if (style == 5) {
        color = leaf(color, d, h, g, alpha, t);
      } else if (style == 6) {
        color = petal(color, d, h, g, alpha, t);
      } else if (style == 7) {
        color = bubble(color, d, g, alpha, t);
      } else {
        color = snowflake(color, d, g, alpha);
      }
    } else if (style == 8) {
      color = bokeh(color, d, g, alpha, t);
    } else if (style == 9) {
      color = note(color, d, g, alpha, t);
    } else if (style == 10) {
      color = starParticle(color, d, h, g, alpha, t);
    } else if (style == 11) {
      color = firefly(color, d, g, alpha, t);
    } else if (style == 12 || style == 18) {
      color = ember(color, d, g, alpha * sparks, t, p.y / uSize.y);
    } else if (style == 13) {
      color = banknote(color, d, h, g, alpha, t);
    } else if (style == 14) {
      color = balloon(color, d, g, alpha, t);
    } else if (style == 17) {
      color = butterfly(color, d, h, g, alpha, t, drift < 0.0 ? -1.0 : 1.0);
    } else if (style == 22) {
      color = dandelion(color, d, h, g, alpha, t, drift < 0.0 ? -1.0 : 1.0);
    } else if (style == 23) {
      color = bat(color, d, h, g, alpha, t, drift < 0.0 ? -1.0 : 1.0);
    } else {
      color = snowflake(color, d, g, alpha);
    }
  }
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
