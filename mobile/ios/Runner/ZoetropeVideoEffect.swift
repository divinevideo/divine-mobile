import Foundation
import divine_video_player
import pro_video_editor

/// Zoetrope: a lacquered drum with slits stands in front of the picture and turns,
/// and inside it runs a strip of pictures of the video, each a moment later than
/// the one beside it.
///
/// The strip has ten pictures, from the current frame back to the fifth earlier
/// one and up again, so it closes to a ring. They lie a tenth of a second apart
/// and are read at about a third of their size, as each is small on the strip. The
/// room behind the drum is the picture, out of focus and dark.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how much
/// of the picture gives way to the drum), `speed` (0–1.5: how fast it turns, as a
/// share of the default; any faster its pictures could flash, and 0 holds it
/// still), `direction` (1 when the pictures run to the right, -1 to the left) and
/// `color` (the lacquer's, as an ARGB integer). `durationUs` is what a whole number
/// of pictures is fitted into; see ``DrumTurn``. `fadeInUs` and `fadeOutUs` fade its
/// strength in and out.
final class ZoetropeVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.zoetrope"

  /// A deep red lacquer.
  static let defaultCoat: Int64 = 0xFF70_0B13

  private let intensity: Double
  private let fade: EffectFade
  private let turn: DrumTurn
  private let coat: [Double]

  override var historyOffsetsUs: [Int64] { (1...5).map { TimeVideoEffects.frameOffsetUs(3 * $0) } }

  override var historyScale: Double { 0.35 }

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    turn = DrumTurn(params: params)
    coat = Self.readColor(params, "color", fallback: Self.defaultCoat)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in ZoetropeVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in ZoetropeVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    guard strength > 0 else { return nil }
    return [strength, turn.at(effectTimeUs)] + coat
  }

  static let function = "divineZoetrope"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is `shaders/zoetrope.frag` line for line, but for where the
  /// earlier frames come from.
  static let source = """
    // The frame n moments ago at q, 0 the current one.
    static float3 earlier(texture2d<float, access::sample> frame, texture2d<float, access::sample> earlier0,
      texture2d<float, access::sample> earlier1, texture2d<float, access::sample> earlier2,
      texture2d<float, access::sample> earlier3, texture2d<float, access::sample> earlier4, Frame f0, float2 q, float n) {
      if (n < 0.5) return tap(frame, f0, q);
      q = clamp(q, float2(0.5), f0.size - 0.5);
      if (n < 1.5) return earlierAt(earlier0, f0, q);
      if (n < 2.5) return earlierAt(earlier1, f0, q);
      if (n < 3.5) return earlierAt(earlier2, f0, q);
      if (n < 4.5) return earlierAt(earlier3, f0, q);
      return earlierAt(earlier4, f0, q);
    }

    // How high the drum is, how high its strip reaches and where its slits start.
    constant float kHigh = 1.3;
    constant float kStrip = 1.08;
    constant float kSlit = 1.12;

    // Where the ray from `from` along `ray` meets the upright cylinder of radius r,
    // first and last; the first is past the last where it misses.
    static float2 cylinder(float3 from, float3 ray, float r) {
      float a = dot(ray.xz, ray.xz);
      float b = dot(from.xz, ray.xz);
      float d = b * b - a * (dot(from.xz, from.xz) - r * r);
      if (d < 0.0) return float2(1.0, -1.0);
      d = sqrt(d);
      return float2(-b - d, -b + d) / a;
    }

    // How open a slit is at the share `along` of a picture and the height y.
    static float slit(float along, float y) {
      float off = abs(fract(along + 0.5) - 0.5);
      return (1.0 - smoothstep(0.055, 0.075, off)) * smoothstep(kSlit, kSlit + 0.012, y) * (1.0 - smoothstep(kHigh - 0.055, kHigh - 0.043, y));
    }

    kernel void divineZoetrope(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> earlier0 [[texture(2)]],
      texture2d<float, access::sample> earlier1 [[texture(3)]],
      texture2d<float, access::sample> earlier2 [[texture(4)]],
      texture2d<float, access::sample> earlier3 [[texture(5)]],
      texture2d<float, access::sample> earlier4 [[texture(6)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uTurn = u[3].y;
      float3 uCoat = float3(u[3].z, u[3].w, u[4].x);
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 c = 0.5 * uSize;
      float3 plain = tap(frame, f0, p);
      // The room behind it: the picture, out of focus and dark.
      float3 room = float3(0.0);
      float2 dir = float2(1.0, 0.0);
      for (int i = 0; i < 16; i++) {
        room += tap(frame, f0, c + (p - c) * 0.8 + 0.2 * s * sqrt((float(i) + 0.5) / 16.0) * dir);
        dir = float2(dir.x * -0.73736888 - dir.y * 0.67549029, dir.x * 0.67549029 + dir.y * -0.73736888);
      }
      float2 q0 = (p - c) / uSize;
      room = room / 16.0 * (0.4 - 0.35 * dot(q0, q0));
      float3 sum = float3(0.0);
      // The eye, 38 degrees above the drum, close enough for its sides to leave an
      // upright frame.
      float3 from = float3(0.0, 0.62, 0.0) + 4.4 * float3(0.0, 0.61566148, 0.78801075);
      float near1 = 0.35 / min(uSize.x, 0.6 * uSize.y);
      for (int i = 0; i < 4; i++) {
        float2 at = i == 0 ? float2(-0.125, -0.375) : (i == 1 ? float2(0.375, -0.125) : (i == 2 ? float2(0.125, 0.375) : float2(-0.375, 0.125)));
        float2 x = near1 * (p + at - c);
        float3 ray = float3(x.x, 0.78801075 * x.y - 0.61566148, -0.61566148 * x.y - 0.78801075);
        float3 seen = room;
        // The table it stands on is only its shadow.
        float down = -from.y / ray.y;
        if (down > 0.0) seen *= 1.0 - 0.8 * exp(-max(length((from + down * ray).xz - float2(0.1, 0.0)) - 1.0, 0.0) / 0.26);
        float2 wall = cylinder(from, ray, 1.0);
        float3 near0 = from + wall.x * ray;
        // Under the drum the ray only meets the table.
        if (wall.x < wall.y && near0.y > 0.0) {
          float3 back = from + wall.y * ray;
          float share = 10.0 / 6.2831853;
          // What the drum shows inside: the strip, the wall above it, the bottom.
          float3 inside = seen;
          float open = 1.0;
          float bottom = (0.03 - from.y) / ray.y;
          float3 low = from + bottom * ray;
          if (back.y < 0.03) {
            float far = length(low.xz);
            inside = float3(0.2, 0.11, 0.06) * (0.35 + 0.65 * smoothstep(1.0, 0.55, far)) + float3(0.75, 0.55, 0.25) * (1.0 - smoothstep(0.05, 0.07, far));
          } else if (back.y < kHigh) {
            float along = (atan2(back.x, -back.z) + uTurn) * share;
            float cell = floor(along);
            float2 on1 = float2(along - cell, (back.y - 0.05) / (kStrip - 0.05));
            // Up to the fifth picture and back down again.
            float n = cell - 10.0 * floor(cell / 10.0);
            n = n > 5.0 ? 10.0 - n : n;
            // The picture fills its place on the strip, cut to its shape.
            float shape = 6.2831853 / 10.0 / (kStrip - 0.05);
            float2 fit = uSize.x / uSize.y > shape ? float2(shape * uSize.y / uSize.x, 1.0) : float2(1.0, uSize.x / uSize.y / shape);
            float2 border = min(on1, 1.0 - on1) * float2(shape, 1.0);
            float3 print = earlier(frame, earlier0, earlier1, earlier2, earlier3, earlier4, f0, (0.5 + (on1 - 0.5) * fit * 1.06) * uSize, n);
            float edge = smoothstep(0.012, 0.018, min(border.x, border.y));
            float3 strip = mix(float3(0.93, 0.89, 0.8), print, edge);
            // Light falls in from above, less towards the bottom and the sides.
            float lit = (0.72 + 0.34 * smoothstep(0.0, kStrip, back.y)) * (0.8 + 0.2 * -back.z);
            float3 lining = float3(0.13, 0.08, 0.07) * (0.8 + 0.5 * back.y);
            inside = mix(strip * lit, lining, step(kStrip, back.y));
            open = slit(along, back.y);
            inside = mix(inside, seen, open);
            inside += float3(0.85, 0.62, 0.28) * 0.5 * exp(-abs(back.y - kStrip) / 0.006);
          }
          if (back.y < kHigh) seen = inside;
          // The rim, seen from above as a thin ring of brass.
          float lip = (kHigh - from.y) / ray.y;
          float ring = length((from + lip * ray).xz);
          // The wall near to the eye.
          if (near0.y < kHigh) {
            float along = (atan2(near0.x, -near0.z) + uTurn) * share;
            float lamp = max(dot(near0.xz, float2(-0.52, 0.85)), 0.0);
            float side = pow(max(dot(near0.xz, float2(-0.34, 0.94)), 0.0), 26.0);
            float3 coat = uCoat * (0.2 + 0.85 * lamp) + 0.32 * side;
            // Gold: a rim, a line under the slits, one at the bottom and a star in
            // a ring under each slit.
            float2 star = float2((fract(along + 0.5) - 0.5) / share, near0.y - 0.54);
            float gold = 1.0 - smoothstep(0.02, 0.028, abs(near0.y - kHigh + 0.02));
            gold = max(gold, 1.0 - smoothstep(0.009, 0.014, abs(near0.y - 1.05)));
            gold = max(gold, 1.0 - smoothstep(0.022, 0.03, abs(near0.y - 0.03)));
            float r = length(star);
            float points = 0.075 + 0.1 * pow(0.5 + 0.5 * cos(5.0 * atan2(star.x, star.y)), 2.2);
            gold = max(gold, 1.0 - smoothstep(points - 0.006, points + 0.006, r));
            gold = max(gold, 1.0 - smoothstep(0.004, 0.009, abs(r - 0.235)));
            coat = mix(coat, float3(0.95, 0.72, 0.34) * (0.28 + 0.8 * lamp) + 0.45 * side, gold);
            seen = mix(coat, seen * 0.85, slit(along, near0.y));
          }
          float brass = 1.0 - smoothstep(0.012, 0.02, abs(ring - 0.985));
          seen = mix(seen, float3(1.0, 0.8, 0.42) * 0.85, brass);
        }
        sum += seen;
      }
      target.write(float4(mix(plain, clamp(0.25 * sum, 0.0, 1.0), uIntensity), 1.0), gid);
    }
    """
}

/// How far the zoetrope's drum has turned: 1.6 pictures a second at the default
/// `speed`, and always a whole number of pictures over the effect's window, at
/// least one, so its slits end where they began. Mirrors the Android `DrumTurn`.
struct DrumTurn {
  /// How many pictures the strip has.
  static let strip = 10.0

  static let picturesPerSecond = 1.6

  private let round: EffectRound
  private let pictures: Double

  init(params: [String: Any]) {
    round = EffectRound(params: params)
    let speed = ShaderVideoEffect.readNumber(params, "speed", fallback: 1, in: 0...1.5)
    let fitting =
      (speed * Self.picturesPerSecond * round.windowUs / 1_000_000 + 0.5).rounded(.down)
    // The pictures on the wall behind run against the angle.
    let way = -ShaderVideoEffect.readDirection(params)
    pictures = speed > 0 ? way * max(1, fitting) : 0
  }

  /// The drum's turn, in radians, `effectTimeUs` after its window started.
  func at(_ effectTimeUs: Int64) -> Double {
    2 * .pi / Self.strip * pictures * round.at(effectTimeUs)
  }
}
