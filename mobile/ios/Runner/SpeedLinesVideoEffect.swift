import Foundation
import divine_video_player
import pro_video_editor

/// Speed lines: comic-style lines rush in from the edges of the frame towards
/// a centre, all the time or in a burst on each beat.
///
/// Each line is a thin wedge in its own slice of the turn around the centre,
/// at its own angle in its slice, its own thickness and reaching its own way
/// in. It rushes in from the edge, its point easing out to where it reaches in
/// over the first quarter of its life, and fades over the rest. A line's place
/// along its ray is measured as a share of the way from the centre to the
/// frame's edge, so every line starts at the edge however far it is. All the
/// time each line lives ``SpeedLines/cycleUs`` at its own phase; on the beat
/// they all rush in at once, up to 60 ms apart, and fade within
/// ``SpeedLines/burstUs``. Each new life of a line, a new cycle or a new beat,
/// takes new values from Dave Hoskins' "hash without sine", with 3.33 in place
/// of its 33.33, as the blasts use it. Even at their thickest and longest the
/// lines cover under a quarter of the picture, so they do not flash.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// strongly the lines show), `color` (an ARGB integer, white by default),
/// `centerX` and `centerY` (0–1: where they point; the middle by default),
/// `count` (16–96: how many lines; 48 by default), `width` (0.4–1.5: how thick
/// they are, as a share of the default), `reach` (0.2–0.9: how far in the
/// longest reach, as a share of the way to the centre; 0.55 by default),
/// `speed` (0.25–2: how fast they rush in all the time, as a share of the
/// default), `durationUs`, how long its window lasts, into which a whole number
/// of cycles fits so the lines loop without a jump, and, for an effect on the
/// beat, `beatsUs`: the beats, in microseconds after the effect's start.
/// `fadeInUs` and `fadeOutUs` fade them in and out; see ``EffectFade``.
/// `centerPath` moves the centre along a followed object; see ``EffectCenter``.
final class SpeedLinesVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.speedLines"

  /// The lines' colour unless the user picked another: white.
  static let defaultColor: Int64 = 0xFFFF_FFFF

  private let intensity: Double
  private let fade: EffectFade
  private let center: EffectCenter
  private let color: [Double]
  private let lines: Double
  private let width: Double
  private let reach: Double
  private let speed: Double
  private let loopUs: Int64
  private let beatsUs: [Int64]?

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    center = EffectCenter.read(params)
    color = Self.readColor(params, "color", fallback: Self.defaultColor)
    lines = (Self.readNumber(params, "count", fallback: 48, in: 16...96) + 0.5).rounded(.down)
    width = Self.readNumber(params, "width", fallback: 1, in: 0.4...1.5)
    reach = Self.readNumber(params, "reach", fallback: 0.55, in: 0.2...0.9)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0.25...2)
    loopUs = (params[EffectFade.durationParam] as? NSNumber)?.int64Value ?? 0
    beatsUs = BlurHits.beats(params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in SpeedLinesVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in SpeedLinesVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let burst = SpeedLines.burst(beatsUs: beatsUs, effectTimeUs: effectTimeUs)
    let shows = beatsUs == nil || (0...SpeedLines.lastBurstSeconds).contains(burst[0])
    let strength = intensity * fade.at(effectTimeUs)
    guard shows, strength > 0 else { return nil }
    // Appended step by step: one long `+` chain of array literals times out
    // the release type checker on macOS.
    var values: [Double] = [strength, lines, width, reach]
    values += center.at(effectTimeUs)
    values += SpeedLines.clock(effectTimeUs: effectTimeUs, loopUs: loopUs, speed: speed)
    values += color
    values.append(0)
    values += burst
    return values
  }

  static let function = "divineSpeedLines"

  /// `rho` is how far a pixel lies from the centre, as a share of the way to
  /// the frame's edge along its ray; `slot` the angle each line has to itself,
  /// and `k` the line of a slot, one either side of the pixel's own checked
  /// too. A line lives from `age` 0 to 1: its point rushes in from the edge to
  /// `tip` over the first quarter and it fades over the rest. `hw` is its half
  /// width, as an angle, at the pixel.
  static let source = """
    static float hash(float2 q) {
      float3 r = fract(float3(q.xyx) * 0.1031);
      r += dot(r, r.yzx + 3.33);
      return fract((r.x + r.y) * r.z);
    }

    kernel void divineSpeedLines(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uLines = u[3].y;
      float uWidth = u[3].z;
      float uReach = u[3].w;
      float2 uCenter = u[4].xy;
      float2 uClock = u[4].zw;
      float3 uColor = u[5].xyz;
      float2 uBurst = u[6].xy;
      float2 p = pixelOf(u, gid, target.get_height());
      float3 picture = tap(frame, f0, p);
      float2 c = float2(uCenter.x, 1.0 - uCenter.y) * uSize;
      float2 v = p - c;
      float r = length(v);
      if (uIntensity <= 0.0 || r < 1.0) {
        target.write(float4(picture, 1.0), gid);
        return;
      }
      float2 n = v / r;
      float ex = n.x > 0.0 ? (uSize.x - c.x) / n.x : (n.x < 0.0 ? -c.x / n.x : 1.0e6);
      float ey = n.y > 0.0 ? (uSize.y - c.y) / n.y : (n.y < 0.0 ? -c.y / n.y : 1.0e6);
      float rho = r / max(min(ex, ey), 1.0);
      float slot = 6.2831853 / uLines;
      float a = atan2(v.y, v.x) + 3.1415927;
      float k0 = floor(a / slot);
      float cover = 0.0;
      for (int j = -1; j <= 1; j++) {
        float k = k0 + float(j);
        k -= uLines * floor(k / uLines);
        float age;
        float seed;
        if (uBurst.x >= 0.0) {
          age = (uBurst.x - 0.06 * hash(float2(k, -1.0))) / 0.5;
          seed = uBurst.y;
        } else {
          float tau = uClock.x + hash(float2(k, -2.0));
          float life = floor(tau);
          age = tau - life;
          seed = life - uClock.y * floor(life / uClock.y);
        }
        if (age >= 0.0 && age < 1.0) {
          float tip = 1.0 - uReach * (0.55 + 0.45 * hash(float2(k + 157.0, seed)));
          float rush = min(age / 0.25, 1.0);
          rush = 1.0 - (1.0 - rush) * (1.0 - rush);
          float front = mix(1.0, tip, rush);
          float fade = 1.0 - smoothstep(0.25, 1.0, age);
          float hw = 0.15 * uWidth * slot * (0.35 + 0.65 * hash(float2(k + 313.0, seed)))
            * max(rho - front, 0.0) / (1.0 - tip);
          float d = a - (k + 0.5 + 0.7 * (hash(float2(k, seed)) - 0.5)) * slot;
          d -= 6.2831853 * floor(d / 6.2831853 + 0.5);
          cover = max(cover, clamp(r * (hw - abs(d)) + 0.5, 0.0, 1.0) * fade);
        }
      }
      target.write(float4(mix(picture, uColor, cover * uIntensity), 1.0), gid);
    }
    """
}

/// When the speed lines rush in. Mirrors the Kotlin `SpeedLines`.
///
/// All the time each line lives ``cycleUs``, at the speed set, and a whole
/// number of lives fits into the effect's window, so one over the whole video
/// loops without a jump; the kernel takes a line's values from its life's
/// number counted around the loop. On the beat every line rushes in on each
/// beat, up to ``staggerUs`` after it, and is gone ``burstUs`` later; before
/// the first beat there are none.
enum SpeedLines {
  /// How long a line lives all the time, at the default speed.
  static let cycleUs: Int64 = 500_000

  /// How long the lines of one beat take to rush in and fade.
  static let burstUs: Int64 = 500_000

  /// How long after a beat the last of its lines starts to rush in, at most.
  static let staggerUs: Int64 = 60_000

  /// The seconds after a beat by which all its lines are gone.
  static let lastBurstSeconds = Double(burstUs + staggerUs) / 1_000_000

  /// The loop of lines whose window is unknown: the longest video.
  static let defaultLoopUs: Int64 = 6_300_000

  /// How many lives of the lines have passed `effectTimeUs` after the effect
  /// started, counted around a loop `loopUs` long, and how many fit into the
  /// loop at `speed`: the whole number nearest to how many would at that
  /// speed, at least one.
  static func clock(effectTimeUs: Int64, loopUs: Int64, speed: Double) -> [Double] {
    let loop = loopUs > 0 ? loopUs : defaultLoopUs
    let cycles = max(1, (Double(loop) * speed / Double(cycleUs)).rounded())
    let share = Double(effectTimeUs) / Double(loop)
    return [(share - share.rounded(.down)) * cycles, cycles]
  }

  /// The seconds since the last of `beatsUs` at or before `effectTimeUs`, and
  /// its number, from 0; -1 and 0 all the time, without beats, or before the
  /// first.
  static func burst(beatsUs: [Int64]?, effectTimeUs: Int64) -> [Double] {
    guard let index = beatsUs?.lastIndex(where: { $0 <= effectTimeUs }) else { return [-1, 0] }
    return [Double(effectTimeUs - beatsUs![index]) / 1_000_000, Double(index)]
  }
}
