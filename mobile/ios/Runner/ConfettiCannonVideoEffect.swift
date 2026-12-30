import Foundation
import divine_video_player
import pro_video_editor

/// Confetti cannon: a cannon in each bottom corner fires a fan of paper up and
/// inwards, which the air brakes hard and then lets flutter down.
///
/// They fire as the effect starts and about every three seconds after, or on the
/// beat, and what is still in the air is gone as the effect ends; see
/// ``ConfettiShots``.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how much
/// confetti there is), `size` (0.5–2: how large the pieces are, as a share of the
/// default; the larger, the fewer), `reach` (0.5–1.3: how far the cannons shoot,
/// as a share of the default) and, for an effect on the beat, `beatsUs`: the beats
/// they fire on, in microseconds after the effect's start. `durationUs` is how long
/// the effect lasts. `fadeInUs` and `fadeOutUs` fade its strength in and out.
final class ConfettiCannonVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.confettiCannon"

  private let intensity: Double
  private let fade: EffectFade
  private let shots: ConfettiShots
  private let scale: Double
  private let reach: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    shots = ConfettiShots(params: params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    reach = Self.readNumber(params, "reach", fallback: 1, in: 0.5...1.3)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in ConfettiCannonVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in ConfettiCannonVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    let shown = shots.at(effectTimeUs)
    guard strength > 0, shown.number >= 0 else { return nil }
    return [strength] + shown.ages + shown.lives + [Double(shown.number), scale, reach]
  }

  static let function = "divineConfettiCannon"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is `shaders/confetti_cannon.frag` line for line.
  static let source = """
    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    static float3 paper(float n) {
      if (n < 1.0) return float3(0.98, 0.24, 0.36);
      if (n < 2.0) return float3(1.0, 0.77, 0.14);
      if (n < 3.0) return float3(0.15, 0.68, 0.96);
      if (n < 4.0) return float3(0.24, 0.82, 0.5);
      if (n < 5.0) return float3(0.98, 0.45, 0.78);
      if (n < 6.0) return float3(0.56, 0.38, 0.95);
      return float3(1.0, 0.52, 0.18);
    }

    kernel void divineConfettiCannon(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float2 uAges = float2(u[3].y, u[3].z);
      float2 uLives = float2(u[3].w, u[4].x);
      float uShot = u[4].y;
      float uScale = u[4].z;
      float uReach = u[4].w;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float3 color = tap(frame, f0, p);
      float2 whole = uSize / s;
      float pixel = 1.0 / s;
      // The larger the pieces, the fewer of them.
      float many = 1.15 * uIntensity / max(uScale * uScale, 1.0);
      for (int shot = 0; shot < 2; shot++) {
        float age = shot == 0 ? uAges.y : uAges.x;
        float life = shot == 0 ? uLives.y : uLives.x;
        float turn = uShot - 1.0 + float(shot);
        if (age <= 0.0 || age >= life) continue;
        for (int n = 0; n < 6; n++) {
          float l = floor(float(n) / 2.0);
          float side = float(n) - 2.0 * l;
          // Mirrored for the cannon on the right.
          float2 x = float2(side < 0.5 ? p.x / s : whole.x - p.x / s, p.y / s) - float2(-0.03, -0.03);
          float brake = 2.6 - 0.35 * l;
          float reached = (1.0 - exp(-brake * age)) / brake;
          float sink = (0.42 + 0.1 * l) * (age - reached);
          float cell = 0.5;
          float2 v = (x + float2(0.0, sink)) / reached;
          float2 id = floor(v / cell) - 1.0;
          float size = (0.019 + 0.005 * l) * uScale * min(7.0 * age, 1.0);
          for (int i = 0; i < 9; i++) {
            float row = floor(float(i) / 3.0);
            float2 at = id + float2(float(i) - 3.0 * row, row);
            float3 h = hash3(at + float2(31.0 * float(n) + 11.0, 47.0 * turn + 5.0));
            float3 g = hash3(at + float2(17.0 * float(n) + 3.0, 29.0 * turn + 61.0));
            float2 speed = (at + 0.5 + 0.8 * (h.xy - 0.5)) * cell;
            float fast = length(speed);
            // A fan that leans inwards, thinner at its sides and its end.
            float lean = dot(speed, float2(0.36, 0.933)) / max(fast, 0.001);
            float full = 5.6 * uReach * (0.7 + 0.3 * g.y);
            if (h.z > many * smoothstep(0.84, 0.95, lean) || fast > full || fast < 0.5) continue;
            float swing = 6.2831853 * g.x + (3.0 + 3.0 * g.y) * age;
            float2 q = x - speed * reached + float2(0.0, sink);
            q += 0.02 * min(age, 1.0) * float2(sin(swing), 0.4 * cos(1.7 * swing));
            // It spins, and shows its edge as it tumbles.
            float spin = 6.2831853 * g.z + (g.y - 0.5) * 9.0 * age;
            q = float2(cos(spin) * q.x + sin(spin) * q.y, cos(spin) * q.y - sin(spin) * q.x);
            float tumble = cos(6.2831853 * g.y + (3.4 + 2.6 * g.x) * age);
            float2 half0 = size * float2(1.0, 0.62 * max(abs(tumble), 0.12));
            float off = max(abs(q.x) - half0.x, abs(q.y) - half0.y);
            if (g.x > 0.72) off = length(q / float2(1.0, max(abs(tumble), 0.12))) * max(abs(tumble), 0.35) - 0.72 * size * max(abs(tumble), 0.35);
            float there = clamp(0.5 - off / pixel, 0.0, 1.0) * (1.0 - smoothstep(life - 0.8, life, age));
            float3 hue = paper(floor(7.0 * g.z)) * (0.84 + 0.18 * tumble) + 0.22 * smoothstep(0.75, 1.0, tumble);
            color = mix(color, clamp(hue, 0.0, 1.0), there);
          }
        }
        // The puff of the shot itself.
        float puff = exp(-7.0 * age) * uIntensity;
        float2 left0 = p / s;
        float2 right0 = float2(whole.x - left0.x, left0.y);
        float cloud = exp(-dot(left0, left0) / (0.012 + 0.25 * age)) + exp(-dot(right0, right0) / (0.012 + 0.25 * age));
        color = mix(color, float3(0.95, 0.94, 0.92), clamp(0.7 * cloud * puff, 0.0, 1.0));
      }
      target.write(float4(color, 1.0), gid);
    }
    """
}

/// When the confetti cannons fire: on the beats in `beatsUs`, which the Dart side
/// spaces, or else as the effect starts and again about every three seconds, as
/// often as evenly fits its window.
///
/// The pieces of a shot show for four seconds, or until the window ends, so an
/// effect over the whole video leaves none in the air where it loops. Mirrors the
/// Android `ConfettiShots`.
struct ConfettiShots {
  /// How long after one shot the next comes, about, off the beat.
  static let gapUs = 3_150_000.0

  /// How many seconds the pieces of a shot show at most.
  static let life = 4.0

  private let windowUs: Double
  private let shotsUs: [Double]

  init(params: [String: Any]) {
    let windowUs = EffectRound(params: params).windowUs
    self.windowUs = windowUs
    if let beats = BlurHits.beats(params) {
      shotsUs = beats.map(Double.init)
    } else {
      let count = max(1, Int((windowUs / Self.gapUs + 0.5).rounded(.down)))
      shotsUs = (0..<count).map { Double($0) * windowUs / Double(count) }
    }
  }

  /// The shots to draw `effectTimeUs` after the effect started: how long ago
  /// the last one and the one before it were fired, in seconds, below 0 for
  /// none, how long the pieces of each show, and the number of the last, -1
  /// before the first.
  func at(_ effectTimeUs: Int64) -> (ages: [Double], lives: [Double], number: Int) {
    let time = Double(effectTimeUs)
    let last = shotsUs.lastIndex { $0 <= time } ?? -1
    let shown = [last, last - 1].map { $0 >= 0 ? shotsUs[$0] : nil }
    return (
      ages: shown.map { shot in shot.map { (time - $0) / 1_000_000 } ?? -1 },
      lives: shown.map { shot in shot.map { min(Self.life, (windowUs - $0) / 1_000_000) } ?? 0 },
      number: last
    )
  }
}
