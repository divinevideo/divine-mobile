import Foundation
import divine_video_player
import pro_video_editor

/// Vinyl: the picture is pressed on a record that turns under a tone arm, with
/// light on its grooves.
///
/// The record is a circle in pixels with the middle of the picture across it,
/// dark in its grooves and plain on its label. Two beams of light lie across it
/// and stay where they are while it turns, faintly in the colours of a rainbow,
/// brighter on some grooves than on others. Around it the picture is out of
/// focus and dark.
///
/// As the effect fades in, the record shrinks from the whole frame into place,
/// and the arm comes down last.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// brightly the grooves shine), `size` (0.5–2: how large the record is, as a
/// share of the default) and `speed` (0–3: how fast it turns, as a share of the
/// default; 0 holds it still). `fadeInUs`, `fadeOutUs` and `durationUs` fade
/// its strength in and out. `durationUs` is also what a whole number of turns
/// is fitted into; see ``VinylTurn``. Following the sound, only the shine
/// swells and the record stays whole.
final class VinylVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.vinyl"

  private let intensity: Double
  private let fade: EffectFade
  private let formFade: EffectFade
  private let scale: Double
  private let turn: VinylTurn

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    formFade = EffectFade.read(params.filter { $0.key != EffectFade.soundLevelsParam })
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    turn = VinylTurn(params: params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in VinylVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in VinylVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    // The sound would otherwise unroll the record in every quiet stretch.
    let formed = self.intensity > 0 ? formFade.at(effectTimeUs) : 0
    guard formed > 0 else { return nil }
    return [intensity, formed, scale, turn.at(effectTimeUs)]
  }

  static let function = "divineVinyl"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `VinylVideoEffect`'s shader line for line.
  static let source = """
    static float hash1(float2 p) {
      float3 q = fract(float3(p.xyx) * 0.1031);
      q += dot(q, q.yzx + 3.33);
      return fract((q.x + q.y) * q.z);
    }

    // Distance to the segment from a to b.
    static float segment(float2 p, float2 a, float2 b) {
      float2 pa = p - a;
      float2 ba = b - a;
      float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
      return length(pa - ba * h);
    }

    kernel void divineVinyl(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uFormed = u[3].y;
      float uScale = u[3].z;
      float uTurn = u[3].w;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 c = 0.5 * uSize;
      float ready = uFormed * uFormed * (3.0 - 2.0 * uFormed);
      float full = 0.47 * s * uScale;
      float radius = mix(1.06 * length(c), full, ready);
      float2 d = p - c;
      float r = length(d);
      // What lies around the record: the picture, out of focus and dark.
      float3 around = float3(0.0);
      float2 dir = float2(1.0, 0.0);
      for (int i = 0; i < 16; i++) {
        around += tap(frame, f0, p + 0.11 * s * ready * sqrt((float(i) + 0.5) / 16.0) * dir);
        dir = float2(dir.x * -0.73736888 - dir.y * 0.67549029, dir.x * 0.67549029 + dir.y * -0.73736888);
      }
      around *= mix(1.0, 0.3, ready) / 16.0;
      float under = max(length(d + float2(-0.015, 0.03) * s) - radius, 0.0);
      around *= 1.0 - 0.6 * ready * exp(-under / (0.045 * s));
      // The picture on the record, whole across it, turned with it.
      float cs = cos(uTurn * ready);
      float sn = sin(uTurn * ready);
      float zoom = mix(1.0, 0.495 * s / full, ready);
      float3 disc = tap(frame, f0, c + zoom * float2(cs * d.x + sn * d.y, cs * d.y - sn * d.x));
      float q = r / radius;
      float grooved = smoothstep(0.345, 0.355, q) * (1.0 - smoothstep(0.965, 0.975, q));
      // Bare rings between the tracks.
      float gap = exp(-abs(q - 0.52) / 0.004) + exp(-abs(q - 0.67) / 0.004) + exp(-abs(q - 0.84) / 0.004);
      float pitch = 0.0085 * s * uScale;
      float fine = clamp(0.4 * pitch - 0.8, 0.0, 1.0);
      float ring = floor(r / pitch);
      float wave = fine * cos(6.2831853 * r / pitch);
      float press = 0.6 + 0.8 * hash1(float2(ring, 7.0)) * fine + 0.4 * (1.0 - fine);
      float3 pressed = disc * (0.66 + 0.15 * wave) * (1.0 - 0.45 * min(gap, 1.0));
      // The light stays where it is while the record turns under it.
      float2 n = d / max(r, 0.001);
      float lean = 0.03 * sin(uTurn);
      float beam = abs(dot(n, normalize(float2(0.62 + lean, 0.78))));
      float beam2 = abs(dot(n, normalize(float2(-0.93, 0.36 + lean))));
      float sheen = pow(beam, 20.0) + 0.6 * pow(beam2, 44.0) + 0.14 * pow(beam, 4.0);
      float3 tint = 0.82 + 0.18 * cos(6.2831853 * (2.2 * q + float3(0.0, 0.33, 0.67)));
      float lit = uIntensity * sheen * press * (0.8 + 0.3 * wave) * (1.0 - 0.7 * min(gap, 1.0));
      pressed += (1.0 - clamp(pressed, 0.0, 1.0)) * tint * 0.95 * lit;
      // The label in the middle, the hole and the rim.
      float3 label = mix(disc, float3(0.95, 0.94, 0.9), 0.85 * smoothstep(0.315, 0.32, q)) * (1.0 - 0.6 * exp(-abs(q - 0.35) / 0.005));
      float3 record = mix(label, pressed, grooved);
      record *= 1.0 - 0.55 * smoothstep(0.965, 1.0, q);
      float hole = q * radius - 0.028 * full;
      float pin = clamp(0.5 - hole, 0.0, 1.0);
      record = mix(record, float3(0.75, 0.77, 0.8) * (0.7 + 0.5 * n.y), pin);
      record *= 1.0 - 0.8 * exp(-abs(hole) / (0.006 * s));
      record = mix(disc, record, ready);
      float3 color = mix(around, record, clamp(0.5 + radius - r, 0.0, 1.0));
      // The arm, once the record lies there: from its pivot to the needle.
      float arm = smoothstep(0.7, 1.0, ready);
      float2 pivot = c + full * float2(0.88, 1.08);
      float2 bend = c + full * float2(0.71, 0.48);
      float2 head = c + full * float2(0.47 + 0.004 * sin(uTurn), 0.27);
      float2 cast0 = p + float2(-0.012, 0.022) * s;
      float shadow = min(segment(cast0, pivot, bend), segment(cast0, bend, head));
      color *= 1.0 - 0.45 * arm * exp(-max(shadow - 0.008 * s, 0.0) / (0.01 * s));
      float tube = min(segment(p, pivot, bend), segment(p, bend, head)) - 0.0085 * s;
      float3 metal0 = float3(0.82, 0.84, 0.87) * (0.55 + 0.6 * clamp(-tube / (0.0085 * s), 0.0, 1.0));
      color = mix(color, metal0, arm * clamp(0.5 - tube, 0.0, 1.0));
      float2 way = normalize(head - bend);
      float2 e = p - head;
      float2 shell = float2(dot(e, float2(-way.y, way.x)), dot(e, way));
      float cart = max(abs(shell.x) - 0.021 * s, abs(shell.y) - 0.038 * s);
      color = mix(color, float3(0.13, 0.13, 0.15) + 0.25 * exp(-abs(cart + 0.004 * s) / (0.002 * s)), arm * clamp(0.5 - cart, 0.0, 1.0));
      float base = length(p - pivot) - 0.062 * s;
      float3 plate = float3(0.2, 0.2, 0.22) + 0.35 * exp(-abs(base + 0.012 * s) / (0.004 * s));
      color = mix(color, plate, arm * clamp(0.5 - base, 0.0, 1.0));
      target.write(float4(color, 1.0), gid);
    }
    """
}

/// How far the vinyl record has turned: clockwise, one turn every four seconds
/// at the default `speed`, and always a whole number of turns over the effect's
/// window, at least one, so a record over the whole video ends where it began
/// and loops without a jump.
///
/// Mirrors the Android `VinylTurn`.
struct VinylTurn {
  /// How long one turn takes at the default speed.
  static let periodUs = 4_000_000.0

  /// The window the turns spread over when its length is unknown.
  static let naturalWindowUs = 8_000_000.0

  private let speed: Double
  private let windowUs: Double
  private let split: Double

  init(params: [String: Any]) {
    speed = ShaderVideoEffect.readNumber(params, "speed", fallback: 1, in: 0...3)
    let rawDuration = (params[EffectFade.durationParam] as? NSNumber)?.doubleValue
    let hasDuration = rawDuration.map { $0.isFinite && $0 > 0 } ?? false
    windowUs = hasDuration ? rawDuration! : Self.naturalWindowUs
    let rawIn = (params[EffectFade.fadeInParam] as? NSNumber)?.doubleValue ?? 0
    let rawOut = (params[EffectFade.fadeOutParam] as? NSNumber)?.doubleValue ?? 0
    var fadeIn = rawIn.isFinite ? max(0, rawIn) : 0
    var fadeOut = hasDuration && rawOut.isFinite ? max(0, rawOut) : 0
    let total = fadeIn + fadeOut
    if hasDuration, total > windowUs {
      fadeIn *= windowUs / total
      fadeOut *= windowUs / total
    }
    // Switch between winding from the start and winding back to the end in the
    // middle of the stretch where the record is fully formed, so the full-turn
    // shift happens at ready == 1 even when a fade reaches past the midpoint.
    split = min(1, max(0, (fadeIn + (windowUs - fadeOut)) / (2 * windowUs)))
  }

  /// The record's turn, in radians, `effectTimeUs` after its window started.
  ///
  /// It counts from the window's start while fading in and from its end while
  /// fading out, switching where the record is fully formed so a fade that
  /// scales it winds the record up from level and back to it without a jump.
  func at(_ effectTimeUs: Int64) -> Double {
    guard speed > 0 else { return 0 }
    let turns = max(1, (windowUs * speed / Self.periodUs + 0.5).rounded(.down))
    let passed = Double(effectTimeUs) / windowUs
    let share = passed - passed.rounded(.down)
    return -2 * .pi * turns * (share < split ? share : share - 1)
  }
}
