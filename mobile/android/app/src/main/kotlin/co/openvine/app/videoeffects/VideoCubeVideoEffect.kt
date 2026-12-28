package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.PI
import kotlin.math.sin

/**
 * Cube: the picture draws back, is one side of a block with the video on every
 * side, turns once all the way round and comes back to fill the frame, all
 * over the effect's window, so a video that loops goes on without a jump.
 *
 * Behind the block lies the picture itself, out of focus and dark. See
 * [CubeTurn] for how it moves.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the block draws back), `direction` (1 to turn to the right, -1 to the left)
 * and `durationUs`, the window it turns in. `fadeInUs`, `fadeOutUs` and
 * `durationUs` fade how far it draws back in and out.
 */
class VideoCubeVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val turn = CubeTurn(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        val at = turn.at(effectTimeUs)
        shader.setFloat("uTurn", at.turn.toFloat())
        shader.setFloat("uTip", at.tip.toFloat())
        shader.setFloat("uBack", at.back.toFloat())
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.videoCube"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> VideoCubeVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> VideoCubeVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/video_cube.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uTurn;
uniform float uTip;
uniform float uBack;

// How far the eye is from the front of the block, in shorter sides.
const float kEye = 2.6;

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec2 c = 0.5 * uSize;
  if (uBack <= 0.0) {
    gl_FragColor = vec4(tap(p), 1.0);
    return;
  }
  // The room behind it.
  vec3 room = vec3(0.0);
  vec2 dir = vec2(1.0, 0.0);
  for (int i = 0; i < 20; i++) {
    room += tap(c + (p - c) * 0.8 + 0.2 * s * sqrt((float(i) + 0.5) / 20.0) * dir);
    dir = vec2(dir.x * -0.73736888 - dir.y * 0.67549029, dir.x * 0.67549029 + dir.y * -0.73736888);
  }
  vec2 q0 = (p - c) / uSize;
  room = room / 20.0 * (0.42 - 0.35 * dot(q0, q0));

  vec3 half0 = vec3(c.x, c.y, c.x);
  float cy = cos(uTurn);
  float sy = sin(uTurn);
  float cx = cos(uTip);
  float sx = sin(uTip);
  vec3 from = vec3(0.0, 0.0, half0.z + (kEye + uBack) * s);
  // Into the block's axes: undo the tip, then the turn.
  from = vec3(from.x, cx * from.y + sx * from.z, cx * from.z - sx * from.y);
  from = vec3(cy * from.x - sy * from.z, from.y, cy * from.z + sy * from.x);
  vec3 sum = vec3(0.0);
  for (int i = 0; i < 4; i++) {
    vec2 at = i == 0 ? vec2(-0.125, -0.375) : (i == 1 ? vec2(0.375, -0.125) : (i == 2 ? vec2(0.125, 0.375) : vec2(-0.375, 0.125)));
    vec3 ray = vec3(p + at - c, -kEye * s);
    ray = vec3(ray.x, cx * ray.y + sx * ray.z, cx * ray.z - sx * ray.y);
    ray = vec3(cy * ray.x - sy * ray.z, ray.y, cy * ray.z + sy * ray.x);
    vec3 safe = vec3(abs(ray.x) < 0.001 ? 0.001 : ray.x, abs(ray.y) < 0.001 ? 0.001 : ray.y, abs(ray.z) < 0.001 ? 0.001 : ray.z);
    vec3 inv = 1.0 / safe;
    vec3 t0 = -from * inv - abs(inv) * half0;
    vec3 t1 = -from * inv + abs(inv) * half0;
    float enter = max(max(t0.x, t0.y), t0.z);
    float leave = min(min(t1.x, t1.y), t1.z);
    if (enter > leave) {
      sum += room;
      continue;
    }
    vec3 hit = from + enter * safe;
    vec3 way = -sign(safe) * step(t0.yzx, t0.xyz) * step(t0.zxy, t0.xyz);
    vec2 on = abs(way.z) > 0.5 ? vec2(hit.x * way.z, hit.y) : (abs(way.x) > 0.5 ? vec2(-hit.z * way.x, hit.y) : vec2(hit.x, -hit.z * way.y));
    // The way the face looks, turned back towards the eye.
    vec3 seen = vec3(cy * way.x + sy * way.z, way.y, cy * way.z - sy * way.x);
    seen = vec3(seen.x, cx * seen.y - sx * seen.z, cx * seen.z + sx * seen.y);
    float light = mix(1.0, 0.36 + 0.66 * max(seen.z, 0.0) + 0.14 * seen.y - 0.1 * seen.x, min(4.0 * uBack, 1.0));
    vec3 face = tap(c + on) * light;
    // A thin bright line where two sides meet.
    vec2 rim = abs(way.z) > 0.5 ? half0.xy - abs(hit.xy) : (abs(way.x) > 0.5 ? half0.zy - abs(hit.zy) : half0.xz - abs(hit.xz));
    face += 0.16 * exp(-min(rim.x, rim.y) / (0.006 * s)) * min(4.0 * uBack, 1.0);
    sum += face;
  }
  gl_FragColor = vec4(clamp(0.25 * sum, 0.0, 1.0), 1.0);
}
"""
    }
}

/**
 * How the cube turns, tips and draws back over the effect's window. It speeds
 * up and slows down as it goes round once, and draws back over the first 22%
 * of the window and comes back over the last, so it fills the frame at both
 * ends. Mirrors the Swift `CubeTurn`.
 */
class CubeTurn(params: Map<String, Any?>) {

    /**
     * Where the block is at a moment: how far it is turned and tipped, in
     * radians, and how far it has drawn back, in shorter sides of the frame.
     */
    data class Place(val turn: Double, val tip: Double, val back: Double)

    private val round = EffectRound(params)

    private val direction = ShaderVideoEffect.directionOf(params).toDouble()

    // The sound would otherwise pull the block to and fro.
    private val fade = EffectFade.of(params - EffectFade.SOUND_LEVELS_PARAM)

    // No intensity leaves the frame whole.
    private val reach =
        ShaderVideoEffect.intensityOf(params).toDouble().let { if (it > 0) 0.5 + 2 * it else 0.0 }

    fun at(effectTimeUs: Long): Place {
        val t = round.at(effectTimeUs)
        val eased = if (t < 0.5) 2 * t * t else 1 - 2 * (1 - t) * (1 - t)
        val out = smooth(t / 0.22) * smooth((1 - t) / 0.22)
        return Place(
            turn = direction * 2 * PI * (0.35 * eased + 0.65 * t),
            tip = 0.32 * out * sin(2 * PI * t + 0.6),
            back = reach * out * fade.at(effectTimeUs),
        )
    }

    private fun smooth(x: Double): Double = x.coerceIn(0.0, 1.0).let { it * it * (3 - 2 * it) }
}
