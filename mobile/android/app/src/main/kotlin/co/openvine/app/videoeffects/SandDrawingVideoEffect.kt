package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Sand drawing: the picture drawn into wet sand with a finger, while small
 * waves wash over the lower end of the beach.
 *
 * The finger follows the outlines of the picture and pushes up a low bank on
 * either side. The sand is lit from the top left, and is damper, and so
 * darker, where the picture is dark.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the picture turns into sand), `size` (0.5–2: how wide the finger is, as a
 * share of the default) and `speed` (0–3: how fast the waves come and go, as a
 * share of the default). `fadeInUs`, `fadeOutUs` and `durationUs` fade its
 * strength in and out.
 */
class SandDrawingVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val finger = numberOf(params, "size", 1f, 0.5f, 2f)

    private val speed = numberOf(params, "speed", 1f, 0f, 3f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0 * speed).toFloat())
        shader.setFloat("uFinger", finger)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.sandDrawing"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> SandDrawingVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> SandDrawingVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/sand_drawing.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform float uFinger;

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

float hash1(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 3.33);
  return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x), mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}

// How deep the finger went at q, less the bank it pushed up beside it.
float depthAt(vec2 q, float r) {
  float gx = 0.0;
  float gy = 0.0;
  float wide = 0.0;
  for (int i = 0; i < 8; i++) {
    float a = 0.78539816 * float(i);
    vec2 dir = vec2(cos(a), sin(a));
    float l = luma(tap(q + r * dir));
    gx += l * dir.x;
    gy += l * dir.y;
    wide += 0.125 * l;
  }
  float edge = 0.25 * length(vec2(gx, gy));
  float line = smoothstep(0.034, 0.13, edge);
  float bank = smoothstep(0.014, 0.038, edge) * (1.0 - smoothstep(0.034, 0.075, edge));
  return line - 0.3 * bank;
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec2 x = p / s;
  float r = 0.0085 * uFinger * s;
  // The finger wavers a little.
  vec2 q = p + 0.006 * s * (vec2(noise(9.0 * x), noise(9.0 * x + 40.0)) - 0.5);
  float here = depthAt(q, r);
  float slope = depthAt(q + vec2(-0.7, 0.7) * r * 0.9, r) - depthAt(q - vec2(-0.7, 0.7) * r * 0.9, r);
  // The sand: grains, ripples the wind left, and a few shells of light.
  float grain = noise(p / (0.0035 * s)) - 0.5;
  float grit = step(0.93, hash1(floor(p / max(0.0045 * s, 1.0))));
  float dunes = noise(vec2(3.0 * x.x + 2.0 * noise(3.0 * x), 13.0 * x.y));
  vec3 mean = 0.25 * (tap(p + vec2(0.02, 0.0) * s) + tap(p - vec2(0.02, 0.0) * s) + tap(p + vec2(0.0, 0.02) * s) + tap(p - vec2(0.0, 0.02) * s));
  float damp = 1.0 - smoothstep(0.08, 0.72, luma(mean));
  vec3 sand = mix(vec3(0.91, 0.78, 0.58), vec3(0.62, 0.47, 0.31), 0.8 * damp);
  sand *= 1.0 + 0.17 * grain + 0.1 * (dunes - 0.5);
  sand *= 1.0 - 0.22 * grit * hash1(floor(p / max(0.0045 * s, 1.0)) + 9.0);
  sand *= 1.0 - 0.42 * max(here, 0.0);
  sand *= 1.0 + 0.62 * clamp(-slope, -0.8, 0.8);
  // The wave: up and back, never the same way twice in a row.
  float t = uTime;
  float run = 0.5 + 0.5 * sin(1.05 * t - 1.2);
  float shore = 0.035 + 0.15 * run + 0.035 * sin(5.0 * x.x + 0.7 * t) + 0.022 * noise(vec2(9.0 * x.x, 0.8 * t));
  float reach = 0.035 + 0.15 + 0.035 * sin(5.0 * x.x + 0.4 * t) + 0.022 * noise(vec2(9.0 * x.x, 4.0));
  float wet = smoothstep(0.0, 0.03, reach - x.y);
  sand = mix(sand, sand * vec3(0.7, 0.68, 0.7) + vec3(0.05, 0.07, 0.1), wet);
  float under = shore - x.y;
  vec3 sea = mix(sand * vec3(0.8, 0.98, 1.0), vec3(0.2, 0.55, 0.62), clamp(4.5 * under, 0.0, 0.8));
  vec2 bent = 19.0 * x + vec2(1.6 * sin(13.0 * x.y + 0.9 * t), 1.6 * sin(11.0 * x.x - 0.7 * t));
  float net = abs(sin(bent.x + 0.7 * sin(1.7 * bent.y)) + sin(bent.y + 0.7 * sin(1.3 * bent.x)));
  sea += 0.16 * (1.0 - smoothstep(0.0, 0.42, net));
  vec3 color = mix(sand, sea, smoothstep(0.0, 0.012, under));
  float lace = noise(vec2(38.0 * x.x, 38.0 * x.y - 2.0 * t));
  float foam = exp(-abs(under - 0.006) / 0.007) + 0.75 * smoothstep(0.52, 0.66, lace) * (1.0 - smoothstep(0.0, 0.075, under)) * step(0.0, under);
  color = mix(color, vec3(0.98, 0.99, 0.99), clamp(foam, 0.0, 1.0) * 0.94);
  gl_FragColor = vec4(mix(tap(p), clamp(color, 0.0, 1.0), uIntensity), 1.0);
}
"""
    }
}
