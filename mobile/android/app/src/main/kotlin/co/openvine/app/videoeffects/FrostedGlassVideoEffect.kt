package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Frosted glass: the picture is seen through a pane of sandblasted glass,
 * its detail scattered into a soft, grainy, milky haze.
 *
 * Each pixel averages eight reads of the picture, each scattered up to 3% of
 * the frame's shorter side away, unless the user frosts it more or less, in
 * a direction and by a distance a hash picks. Unlike a blur, which smooths,
 * this keeps a fine grain wherever the picture has detail, and a point of
 * light turns into a cloud of sparks. The haze is lifted towards white by up
 * to 14%, loses up to 30% of its colour and gets a faint sparkle of its own,
 * so a plain wall behind the glass still shows its texture. A read reaching
 * past an edge of the frame is mirrored back, rather than smearing the edge
 * pixels.
 *
 * The hash reads nothing but the pixel's place on a grid 540 cells across
 * the frame's shorter side, so the pane holds still while the picture moves
 * behind it, and it looks the same in the preview and the export at any
 * size. Each read shifts the grid by a different fraction of a cell, so its
 * cells never show as blocks. Nothing in it changes over time, so it cannot
 * flash.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * strongly the picture is frosted) and `frost` (0.3–3: how far the glass
 * scatters it, as a share of the default). `fadeInUs`, `fadeOutUs` and
 * `durationUs` fade its strength in and out.
 */
class FrostedGlassVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val frost = numberOf(params, "frost", 1f, 0.3f, 3f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uFrost", frost)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.frostedGlass"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> FrostedGlassVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> FrostedGlassVideoEffect(params) }
        }

        // `g` is the pixel's place on the hash's grid, 540 cells across the
        // shorter side. Read `k` shifts the grid by the steps of the R2
        // sequence, which move independently on each axis so the shifts never
        // line up on one diagonal, and salts the hash by a fraction of a cell,
        // so no two reads hash the same cell, here or anywhere else in the
        // frame. Of each hash, `x` turns the read, `y` picks how far it goes,
        // evenly up to `reach`, so the reads crowd around the pixel and thin
        // out further off, and `z` is the glass's sparkle.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uFrost;

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec2 g = p * (540.0 / s);
  float reach = 0.03 * uFrost * uIntensity * s;
  vec3 sum = vec3(0.0);
  float sparkle = 0.0;
  for (int i = 0; i < 8; i++) {
    float k = float(i);
    vec2 cell = floor(g + fract(k * vec2(0.7548777, 0.5698403)));
    vec3 h = hash3(cell + k * vec2(61.37, 37.61));
    float a = 6.2831853 * h.x;
    vec2 q = abs(p + reach * h.y * vec2(cos(a), sin(a)));
    sum += tap(uSize - abs(uSize - q));
    sparkle += h.z;
  }
  vec3 color = sum / 8.0;
  float luma = dot(color, vec3(0.299, 0.587, 0.114));
  color = mix(color, vec3(luma), 0.3 * uIntensity);
  color += (1.0 - color) * 0.14 * uIntensity;
  color += 0.1 * uIntensity * (sparkle / 8.0 - 0.5);
  gl_FragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
"""
    }
}
