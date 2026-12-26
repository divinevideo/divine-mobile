package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Frozen window: the picture in the window of an old computer that has hung:
 * the window drifts about a teal desktop and leaves frozen copies of itself
 * behind.
 *
 * The window shrinks from the whole frame, so the picture in it is never
 * stretched, only cropped to fit under the title bar. It follows two slow
 * sines, one across and one up, that keep it within the frame. The copies stand
 * where it was a ninth of a second apart, so each stays put until it is the
 * oldest and vanishes. They show the current picture, dimmed title bars apart,
 * since a frozen one would need an earlier frame for each.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * small the window gets), `length` (0.3–2: how many copies it leaves, as a
 * share of the default eight) and `speed` (0–3: how fast it drifts, as a share
 * of the default; 0 holds it still). `fadeInUs`, `fadeOutUs` and `durationUs`
 * fade its strength in and out.
 */
class FrozenWindowVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val trail = numberOf(params, "length", 1f, 0.3f, 2f)

    private val speed = numberOf(params, "speed", 1f, 0f, 3f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0 * speed).toFloat())
        shader.setFloat("uTrail", trail)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.frozenWindow"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> FrozenWindowVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> FrozenWindowVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/frozen_window.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform float uTrail;

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  vec2 c = 0.5 * uSize;
  vec2 b = c * (1.0 - 0.4 * k);
  float shown = min(4.0 * k, 1.0);
  float rim = 0.007 * s * shown;
  float bar = 0.06 * s * shown;
  vec2 inner = vec2(b.x - rim, b.y - rim - 0.5 * bar);
  float zoom = min(c.x / inner.x, c.y / inner.y);
  float count = floor(8.0 * uTrail + 0.5);
  float beat = floor(uTime * 9.0);
  vec3 color = vec3(0.0, 0.42, 0.44);
  // From the oldest copy to the window itself, which alone moves smoothly.
  for (int i = 0; i <= 16; i++) {
    float age = 16.0 - float(i);
    if (age > count) continue;
    float t = age < 0.5 ? uTime : (beat + 1.0 - age) / 9.0;
    vec2 d = p - c - (c - b) * vec2(sin(1.1 * t), sin(1.63 * t + 0.7));
    float cover = clamp(0.5 - max(abs(d.x) - b.x, abs(d.y) - b.y), 0.0, 1.0);
    if (cover <= 0.0) continue;
    vec3 face = tap(c + (d + vec2(0.0, 0.5 * bar)) * zoom);
    float top = b.y - rim - d.y;
    if (top < bar) {
      face = mix(vec3(0.0, 0.0, 0.5), vec3(0.06, 0.52, 0.82), clamp(0.5 + 0.5 * d.x / b.x, 0.0, 1.0));
      if (age > 0.5) face = vec3(0.5) * (0.75 + 0.5 * face.g);
      vec2 e = vec2(b.x - rim - 0.5 * bar - d.x, top - 0.5 * bar);
      float key = max(abs(e.x), abs(e.y)) - 0.36 * bar;
      float cross = max(abs(abs(e.x) - abs(e.y)) - 0.07 * bar, max(abs(e.x), abs(e.y)) - 0.2 * bar);
      face = mix(face, vec3(0.76), clamp(0.5 - key, 0.0, 1.0));
      face = mix(face, vec3(0.05), clamp(0.5 - cross, 0.0, 1.0));
    }
    float out0 = max(abs(d.x) - b.x, abs(d.y) - b.y) + rim;
    float lit = step(d.x + b.x, rim) + step(b.y - d.y, rim);
    face = mix(face, lit > 0.5 ? vec3(0.9) : vec3(0.38), clamp(out0 + 0.5, 0.0, 1.0) * shown);
    color = mix(color, face, cover);
  }
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
