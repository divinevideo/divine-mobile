import Foundation
import divine_video_player
import pro_video_editor

/// Heat haze: the picture shimmers as air does over hot asphalt, most at the
/// bottom.
///
/// Each pixel is pushed sideways by thin bands of noise, 3% of the frame's
/// shorter side high, and up and down by rounder waves 1.6 times as large, both
/// rising; see ``HeatHaze``. The push reaches 1.6% of the shorter side at the
/// bottom and 15% of that at the top. A point pushed past an edge is mirrored
/// back in. The noise is value noise over Dave Hoskins' "hash without sine",
/// with its rows repeating every 256 cells so the bands can rise without end.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the haze pushes the picture), `size` (0.5–2: how large the waves are, as a
/// share of the default) and `speed` (0–2: how fast they rise, as a share of
/// the default; 0 holds them still). The waves move with the time since the
/// effect started, so they are in the same place in the preview and in the
/// export. `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and
/// out; see ``EffectFade``.
final class HeatHazeVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.heatHaze"

  private let intensity: Double
  private let fade: EffectFade
  private let wave: Double
  private let speed: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    wave = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...2)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in HeatHazeVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in HeatHazeVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity] + HeatHaze.rise(speed: speed, effectTimeUs: effectTimeUs) + [wave]
  }

  static let function = "divineHeatHaze"

  /// `s` is the frame's shorter side and `cell` the height of a band, in
  /// pixels.
  static let source = """
    static float hash(float2 q) {
      float3 r = fract(float3(q.xyx) * 0.1031);
      r += dot(r, r.yzx + 3.33);
      return fract((r.x + r.y) * r.z);
    }

    static float rowOf(float y) {
      return y - 256.0 * floor(y / 256.0);
    }

    static float noise(float2 q) {
      float2 i = floor(q);
      float2 f = q - i;
      f = f * f * (3.0 - 2.0 * f);
      float y0 = rowOf(i.y);
      float y1 = rowOf(i.y + 1.0);
      float bottom = mix(hash(float2(i.x, y0)), hash(float2(i.x + 1.0, y0)), f.x);
      float top = mix(hash(float2(i.x, y1)), hash(float2(i.x + 1.0, y1)), f.x);
      return mix(bottom, top, f.y);
    }

    kernel void divineHeatHaze(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float2 uRise = u[3].yz;
      float uWave = u[3].w;
      float2 p = pixelOf(u, gid, target.get_height());
      if (uIntensity <= 0.0) {
        target.write(float4(tap(frame, f0, p), 1.0), gid);
        return;
      }
      float s = min(uSize.x, uSize.y);
      float cell = 0.03 * s * uWave;
      float low = 1.0 - p.y / uSize.y;
      float reach = 0.016 * s * uIntensity * (0.15 + 0.85 * low * low);
      float bands = noise(float2(p.x / (4.0 * cell), p.y / cell - uRise.x)) - 0.5;
      float waves = noise(float2(p.x / (1.6 * cell) + 23.0, p.y / (1.6 * cell) - uRise.y)) - 0.5;
      float2 q = p + reach * float2(1.4 * bands + 0.6 * waves, 0.8 * waves);
      q = uSize - abs(uSize - abs(q));
      target.write(float4(tap(frame, f0, q), 1.0), gid);
    }
    """
}

/// How far the heat haze's bands and round waves have risen at a moment, in
/// rows of their noise. Mirrors the Kotlin `HeatHaze`.
///
/// The bands rise ``bandRowsPerSecond`` rows a second and the waves
/// ``waveRowsPerSecond``, both scaled by the speed set. The shader's noise
/// repeats every ``rows`` rows, so each is kept below that, computed in double
/// precision, where a long video's time stays exact.
enum HeatHaze {
  static let bandRowsPerSecond = 4.0
  static let waveRowsPerSecond = 1.5
  static let rows = 256.0

  /// The bands' and the waves' rise `effectTimeUs` after the effect started.
  static func rise(speed: Double, effectTimeUs: Int64) -> [Double] {
    let seconds = Double(effectTimeUs) / 1_000_000 * speed
    return [wrap(seconds * bandRowsPerSecond), wrap(seconds * waveRowsPerSecond)]
  }

  private static func wrap(_ value: Double) -> Double {
    value - rows * (value / rows).rounded(.down)
  }
}
