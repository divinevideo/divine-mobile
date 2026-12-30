package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomClipTransitionFrame
import ch.waio.pro_video_editor.effects.CustomClipTransitionRenderer
import ch.waio.pro_video_editor.effects.CustomClipTransitions
import ch.waio.pro_video_editor.effects.CustomVideoEffectShader

/**
 * Divine's own clip transitions, drawn with one fragment shader over the two
 * clips' frames each. pro_video_editor blends them into the export and into the
 * seams the editor preview plays.
 *
 * Each is registered under the id the Dart `DivineClipTransition` names. The
 * shaders mirror the Swift `DivineClipTransitions`' kernels and the picker's
 * `shaders/transition_*.frag` line for line.
 */
object DivineClipTransitions {
    /** Registers every transition. */
    fun register() {
        for (transition in DivineClipTransition.entries) {
            CustomClipTransitions.register(transition.id) { ShaderClipTransition(transition.shader) }
        }
    }
}

/** A transition's id and the shader that draws it. */
enum class DivineClipTransition(val id: String, val shader: String) {
    /**
     * Ink: the incoming clip runs into the picture like ink on wet paper.
     *
     * Ink runs out from a drop in the middle and five more around it, each a
     * little later than the one before. Noise curls its edge and lets wisps run
     * ahead of it. `inside` is how far behind the edge a pixel lies: close to
     * it the ink is still thick and dark, further in it clears and the incoming
     * clip shows.
     */
    INK("divine.ink", INK_SHADER),

    /**
     * Broken glass: the outgoing clip cracks, and its shards fall away from the
     * incoming one.
     *
     * The shards are the cells around seeds scattered over a grid. For the
     * first fifth cracks run out from where the glass was hit; then the shards
     * come loose, those by the hit first, and fall back and down, turning and
     * shrinking as they go. A pixel is drawn from the shard that has fallen
     * least of those that cover it, which it finds by moving itself back along
     * each shard's way.
     */
    GLASS("divine.glass", GLASS_SHADER),

    /**
     * Water wave: a wave runs out from the middle and leaves the incoming clip
     * behind it.
     *
     * `behind` is how far behind the wave's crest a pixel lies. The picture
     * turns from one clip into the other as the crest passes, and the ripples
     * that trail it bend both, darken where they lean away from the light and
     * glint on their tops. The wave rises from still water and has calmed down
     * again by the end.
     */
    WAVE("divine.wave", WAVE_SHADER),

    /**
     * Smoke: a bank of smoke rolls up over the outgoing clip and thins out over
     * the incoming one.
     *
     * The bank is widest halfway up the frame when the transition is halfway, and
     * the clips change over inside it, where nothing shows through. Noise that is
     * bent by noise of its own gives it billows, which turn over as they rise and
     * are lit from above.
     */
    SMOKE("divine.smoke", SMOKE_SHADER)
}

/**
 * Draws one transition: [fragmentShader] gets the frames as `uOutgoing` and
 * `uIncoming`, their size in pixels as `uSize` and how far the transition is as
 * `uProgress`, from 0, only the outgoing clip, to 1, only the incoming one. A
 * curve that overshoots stops there.
 */
private class ShaderClipTransition(fragmentShader: String) : CustomClipTransitionRenderer() {

    private val shader = CustomVideoEffectShader(fragmentShader)

    override fun render(frame: CustomClipTransitionFrame) {
        shader.use()
        shader.setTexture("uOutgoing", frame.outgoingTextureId, 0)
        shader.setTexture("uIncoming", frame.incomingTextureId, 1)
        shader.setFloats("uSize", floatArrayOf(frame.width.toFloat(), frame.height.toFloat()))
        shader.setFloat("uProgress", frame.progress.coerceIn(0f, 1f))
        shader.draw()
    }

    override fun release() {
        shader.release()
    }
}

private const val PRELUDE = """
precision highp float;
varying vec2 vTexCoord;
uniform sampler2D uOutgoing;
uniform sampler2D uIncoming;
uniform vec2 uSize;
uniform float uProgress;

vec3 outgoing(vec2 q) {
  return texture2D(uOutgoing, clamp(q, vec2(0.5), uSize - 0.5) / uSize).rgb;
}

vec3 incoming(vec2 q) {
  return texture2D(uIncoming, clamp(q, vec2(0.5), uSize - 0.5) / uSize).rgb;
}

"""

// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
// side.

private const val INK_SHADER = PRELUDE + """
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
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec2 c = 0.5 * uSize;
  float unit = length(c);
  float k = uProgress;
  vec2 x = p / s;
  // Ink curls as it spreads.
  vec2 curl = vec2(noise(2.6 * x + 1.1 * k), noise(2.6 * x + 19.0 - 0.9 * k)) - 0.5;
  curl += 0.45 * (vec2(noise(7.0 * x + 3.0 * curl), noise(7.0 * x + 31.0 + 3.0 * curl)) - 0.5);
  vec2 d = p - c + 0.3 * s * curl;
  float reached = length(d) / unit;
  // Where the further drops fall, spread by the golden angle, and when.
  for (int i = 1; i < 6; i++) {
    float n = float(i);
    float a = 2.3999632 * n + 0.4;
    vec2 at = vec2(cos(a), sin(a)) * sqrt(n / 6.0) * 0.9 * c;
    reached = min(reached, 0.06 + 0.055 * n + length(d - at) / unit);
  }
  float ragged = 0.6 * noise(6.0 * x + 4.0 * curl) + 0.28 * noise(17.0 * x + 5.0) + 0.12 * noise(50.0 * x + 9.0);
  // How far inside the ink's edge the pixel lies, as a share of unit.
  float inside = 1.16 * k - reached - 0.3 * max(ragged - 0.22, 0.0) - 0.015;
  float started = min(10.0 * k, 1.0);
  float ending = 1.0 - smoothstep(0.75, 1.0, k);
  float shown = max(smoothstep(-0.006, 0.006, inside) * started, 1.0 - step(k, 0.999));
  float wet = exp(-max(inside, 0.0) / 0.075) * ending;
  float wisp = exp(-max(-inside, 0.0) / 0.05) * smoothstep(0.35, 0.8, ragged) * started * ending;
  vec3 ink = mix(vec3(0.03, 0.03, 0.11), vec3(0.13, 0.07, 0.3), smoothstep(0.02, 0.12, inside));
  vec3 before = outgoing(p);
  before *= mix(vec3(1.0), vec3(0.2, 0.18, 0.42), 0.75 * wisp);
  vec3 after = incoming(p + 0.02 * s * curl * wet);
  vec3 color = mix(before, mix(after, ink, 0.95 * wet), shown);
  gl_FragColor = vec4(color, 1.0);
}
"""

private const val GLASS_SHADER = PRELUDE + """
vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = uProgress;
  float cell = max(s / 4.2, max(uSize.x, uSize.y) / 9.0);
  vec2 hit = vec2(0.46, 0.58) * uSize;
  float span = length(max(hit, uSize - hit));
  float rows = ceil(uSize.y / cell);
  float columns = ceil(uSize.x / cell);
  vec3 color = incoming(p);
  float front = 10.0;
  // Every shard that may hang or fall over the pixel; the one that has fallen
  // least, and so is closest, hides the others.
  for (int j = 0; j < 9; j++) {
    if (float(j) >= rows) break;
    for (int i = 0; i < 9; i++) {
      if (float(i) >= columns) break;
      vec2 id = vec2(float(i), float(j));
      vec3 h = hash3(id + 3.0);
      vec2 seed = (id + 0.12 + 0.76 * h.xy) * cell;
      float near = length(seed - hit) / span;
      float t = max(k - 0.2 - 0.27 * near - 0.12 * h.z, 0.0);
      vec2 out0 = (seed - hit) / span;
      vec2 at = seed + vec2(0.5 * out0.x * t, 0.3 * out0.y * t - 4.2 * uSize.y / s * t * t) * s;
      float grow = 1.0 - 2.6 * t;
      if (grow <= 0.02) continue;
      vec2 d = (p - at) / grow;
      if (dot(d, d) > 2.6 * cell * cell) continue;
      if (t >= front) continue;
      float turn = 5.0 * (h.x - 0.5) * t;
      float tip = cos(min(4.5 * h.y * t, 1.35));
      float cs = cos(turn);
      float sn = sin(turn);
      vec2 q = seed + vec2(cs * d.x + sn * d.y, (cs * d.y - sn * d.x) / tip);
      if (t > 0.0 && (q.x < 0.0 || q.y < 0.0 || q.x > uSize.x || q.y > uSize.y)) continue;
      // The shard is what lies closer to its seed than to any other.
      vec2 home = floor(q / cell);
      float own = dot(q - seed, q - seed);
      float edge = 10.0 * s;
      bool mine = true;
      for (int n = 0; n < 9; n++) {
        vec2 other = home + vec2(float(n) - 3.0 * floor(float(n) / 3.0), floor(float(n) / 3.0)) - 1.0;
        if (other.x == id.x && other.y == id.y) continue;
        if (other.x < 0.0 || other.y < 0.0 || other.x >= columns || other.y >= rows) continue;
        vec2 o = (other + 0.12 + 0.76 * hash3(other + 3.0).xy) * cell;
        float gap = (dot(q - o, q - o) - own) / (2.0 * length(o - seed));
        if (gap < 0.0) {
          mine = false;
          break;
        }
        edge = min(edge, gap * grow);
      }
      if (!mine) continue;
      front = t;
      // Cracks run out from where it was hit, then the pieces shift apart.
      float cracked = smoothstep(0.0, 0.06, k / 0.2 - length(q - hit) / span);
      vec2 bent = 0.012 * s * cracked * (h.yz - 0.5);
      vec3 glass = outgoing(q + bent);
      float glare = 0.5 + 0.5 * sin(9.0 * h.z + 7.0 * t + 2.0 * dot(q - seed, vec2(0.8, 0.6)) / cell);
      glass *= 1.0 + cracked * (0.22 * (h.y - 0.5) - 0.12 * (1.0 - tip));
      glass += 0.2 * min(6.0 * t, 1.0) * glare * glare * glare;
      float line = 0.0035 * s;
      glass = mix(glass, vec3(0.9, 0.97, 1.0), 0.8 * cracked * (1.0 - smoothstep(0.35 * line, line, edge)));
      glass *= 1.0 - 0.35 * cracked * exp(-abs(edge - 2.0 * line) / line);
      color = glass;
    }
  }
  gl_FragColor = vec4(color, 1.0);
}
"""

private const val WAVE_SHADER = PRELUDE + """
void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec2 c = 0.5 * uSize;
  float unit = length(c);
  float k = uProgress;
  vec2 d = p - c;
  float r = length(d);
  vec2 n = d / max(r, 0.001);
  // How far behind the wave's crest the pixel lies, as a share of the way from
  // the middle to a corner.
  float behind = 1.42 * k - 0.14 - r / unit;
  float strength = smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.82, 1.0, k));
  float swell = strength * exp(-4.5 * abs(behind)) * (behind > 0.0 ? 1.0 : exp(-14.0 * abs(behind)));
  float phase = 30.0 * behind * unit / (1.15 * s);
  float slope = cos(phase) * swell;
  vec2 bent = p - 0.085 * s * slope * n;
  float turned = smoothstep(-0.03, 0.05, behind + 0.012 * slope);
  turned = max(turned, 1.0 - step(k, 0.999));
  vec3 before = outgoing(bent);
  vec3 after = incoming(bent);
  vec3 color = mix(before, after, turned * step(0.001, k));
  // Water is darker where it leans away from the light and glints on its
  // crests.
  float light = dot(n, vec2(-0.55, 0.83)) * slope;
  color *= 1.0 + 0.4 * light;
  color = mix(color, color * vec3(0.78, 0.95, 1.06), 0.7 * swell);
  float glint = pow(clamp(0.5 + 0.5 * sin(phase + 0.9), 0.0, 1.0), 14.0) * swell * (0.45 + 0.55 * clamp(dot(n, vec2(-0.55, 0.83)), 0.0, 1.0));
  color += (1.0 - clamp(color, 0.0, 1.0)) * 0.6 * glint;
  gl_FragColor = vec4(color, 1.0);
}
"""

private const val SMOKE_SHADER = PRELUDE + """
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

// How thick the smoke is at x, billow by billow, 0 to 1.
float billows(vec2 x) {
  float sum = 0.0;
  float share = 0.5;
  for (int i = 0; i < 5; i++) {
    sum += share * noise(x);
    x = vec2(1.62 * x.x + 1.21 * x.y, 1.62 * x.y - 1.21 * x.x) + 5.3;
    share *= 0.52;
  }
  return sum;
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = uProgress;
  vec2 x = p / s;
  // The billows rise with the bank and turn over.
  vec2 y = 2.4 * x - vec2(0.0, 2.2 * k);
  vec2 bend = vec2(billows(y + vec2(0.0, 0.7 * k)), billows(y + vec2(5.2, 1.3 - 0.6 * k))) - 0.5;
  float thick = billows(y + 0.9 * bend);
  float over = billows(y + 0.9 * bend + vec2(-0.13, 0.3));
  // How far below the middle of the bank the pixel lies, in heights.
  float up = p.y / uSize.y + 0.16 * bend.x;
  float below = mix(-0.75, 1.75, k) - up;
  float body = 1.0 - smoothstep(0.16, 0.74, abs(below) + 0.9 * (0.5 - thick));
  float veil = smoothstep(0.0, 0.55, body) * smoothstep(0.0, 0.06, k) * (1.0 - smoothstep(0.94, 1.0, k));
  vec3 smoke = mix(vec3(0.5, 0.52, 0.58), vec3(0.95, 0.95, 0.96), clamp(0.56 + 1.5 * (thick - over) + 1.1 * (thick - 0.5), 0.0, 1.0));
  // It drags the picture along a little where it is thin.
  vec2 pull = 0.05 * s * bend * veil;
  vec3 seen = mix(outgoing(p + pull), incoming(p + pull), smoothstep(-0.07, 0.07, below + 0.2 * (thick - 0.5)) * step(0.001, k));
  if (k >= 0.999) seen = incoming(p);
  gl_FragColor = vec4(mix(seen, smoke, veil), 1.0);
}
"""
