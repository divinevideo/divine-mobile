import Foundation
import divine_video_player
import pro_video_editor

/// Cube: the picture draws back, is one side of a block with the video on every
/// side, turns once all the way round and comes back to fill the frame, all
/// over the effect's window, so a video that loops goes on without a jump.
///
/// Behind the block lies the picture itself, out of focus and dark. See
/// ``CubeTurn`` for how it moves.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the block draws back), `direction` (1 to turn to the right, -1 to the left)
/// and `durationUs`, the window it turns in. `fadeInUs`, `fadeOutUs` and
/// `durationUs` fade how far it draws back in and out.
final class VideoCubeVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.videoCube"

  private let turn: CubeTurn

  init(params: [String: Any]) {
    turn = CubeTurn(params: params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in VideoCubeVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in VideoCubeVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let at = turn.at(effectTimeUs)
    return at.back > 0 ? [at.turn, at.tip, at.back] : nil
  }

  static let function = "divineVideoCube"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is `shaders/video_cube.frag` line for line.
  static let source = """
    // How far the eye is from the front of the block, in shorter sides.
    constant float kEye = 2.6;

    kernel void divineVideoCube(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uTurn = u[3].x;
      float uTip = u[3].y;
      float uBack = u[3].z;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 c = 0.5 * uSize;
      if (uBack <= 0.0) {
        target.write(float4(tap(frame, f0, p), 1.0), gid);
        return;
      }
      // The room behind it.
      float3 room = float3(0.0);
      float2 dir = float2(1.0, 0.0);
      for (int i = 0; i < 20; i++) {
        room += tap(frame, f0, c + (p - c) * 0.8 + 0.2 * s * sqrt((float(i) + 0.5) / 20.0) * dir);
        dir = float2(dir.x * -0.73736888 - dir.y * 0.67549029, dir.x * 0.67549029 + dir.y * -0.73736888);
      }
      float2 q0 = (p - c) / uSize;
      room = room / 20.0 * (0.42 - 0.35 * dot(q0, q0));

      float3 half0 = float3(c.x, c.y, c.x);
      float cy = cos(uTurn);
      float sy = sin(uTurn);
      float cx = cos(uTip);
      float sx = sin(uTip);
      float3 from = float3(0.0, 0.0, half0.z + (kEye + uBack) * s);
      // Into the block's axes: undo the tip, then the turn.
      from = float3(from.x, cx * from.y + sx * from.z, cx * from.z - sx * from.y);
      from = float3(cy * from.x - sy * from.z, from.y, cy * from.z + sy * from.x);
      float3 sum = float3(0.0);
      for (int i = 0; i < 4; i++) {
        float2 at = i == 0 ? float2(-0.125, -0.375) : (i == 1 ? float2(0.375, -0.125) : (i == 2 ? float2(0.125, 0.375) : float2(-0.375, 0.125)));
        float3 ray = float3(p + at - c, -kEye * s);
        ray = float3(ray.x, cx * ray.y + sx * ray.z, cx * ray.z - sx * ray.y);
        ray = float3(cy * ray.x - sy * ray.z, ray.y, cy * ray.z + sy * ray.x);
        float3 safe = float3(abs(ray.x) < 0.001 ? 0.001 : ray.x, abs(ray.y) < 0.001 ? 0.001 : ray.y, abs(ray.z) < 0.001 ? 0.001 : ray.z);
        float3 inv = 1.0 / safe;
        float3 t0 = -from * inv - abs(inv) * half0;
        float3 t1 = -from * inv + abs(inv) * half0;
        float enter = max(max(t0.x, t0.y), t0.z);
        float leave = min(min(t1.x, t1.y), t1.z);
        if (enter > leave) {
          sum += room;
          continue;
        }
        float3 hit = from + enter * safe;
        float3 way = -sign(safe) * step(t0.yzx, t0.xyz) * step(t0.zxy, t0.xyz);
        float2 on = abs(way.z) > 0.5 ? float2(hit.x * way.z, hit.y) : (abs(way.x) > 0.5 ? float2(-hit.z * way.x, hit.y) : float2(hit.x, -hit.z * way.y));
        // The way the face looks, turned back towards the eye.
        float3 seen = float3(cy * way.x + sy * way.z, way.y, cy * way.z - sy * way.x);
        seen = float3(seen.x, cx * seen.y - sx * seen.z, cx * seen.z + sx * seen.y);
        float light = mix(1.0, 0.36 + 0.66 * max(seen.z, 0.0) + 0.14 * seen.y - 0.1 * seen.x, min(4.0 * uBack, 1.0));
        float3 face = tap(frame, f0, c + on) * light;
        // A thin bright line where two sides meet.
        float2 rim = abs(way.z) > 0.5 ? half0.xy - abs(hit.xy) : (abs(way.x) > 0.5 ? half0.zy - abs(hit.zy) : half0.xz - abs(hit.xz));
        face += 0.16 * exp(-min(rim.x, rim.y) / (0.006 * s)) * min(4.0 * uBack, 1.0);
        sum += face;
      }
      target.write(float4(clamp(0.25 * sum, 0.0, 1.0), 1.0), gid);
    }
    """
}

/// How the cube turns, tips and draws back over the effect's window. It speeds
/// up and slows down as it goes round once, and draws back over the first 22%
/// of the window and comes back over the last, so it fills the frame at both
/// ends. Mirrors the Android `CubeTurn`.
struct CubeTurn {
  private let round: EffectRound
  private let direction: Double
  private let fade: EffectFade
  private let reach: Double

  init(params: [String: Any]) {
    round = EffectRound(params: params)
    direction = ShaderVideoEffect.readDirection(params)
    // The sound would otherwise pull the block to and fro.
    fade = EffectFade.read(params.filter { $0.key != EffectFade.soundLevelsParam })
    // No intensity leaves the frame whole.
    let intensity = ShaderVideoEffect.readIntensity(params)
    reach = intensity > 0 ? 0.5 + 2 * intensity : 0
  }

  /// Where the block is `effectTimeUs` after its window started: how far it is
  /// turned and tipped, in radians, and how far it has drawn back, in shorter
  /// sides of the frame.
  func at(_ effectTimeUs: Int64) -> (turn: Double, tip: Double, back: Double) {
    let t = round.at(effectTimeUs)
    let eased = t < 0.5 ? 2 * t * t : 1 - 2 * (1 - t) * (1 - t)
    let out = Self.smooth(t / 0.22) * Self.smooth((1 - t) / 0.22)
    return (
      turn: direction * 2 * .pi * (0.35 * eased + 0.65 * t),
      tip: 0.32 * out * sin(2 * .pi * t + 0.6),
      back: reach * out * fade.at(effectTimeUs)
    )
  }

  private static func smooth(_ x: Double) -> Double {
    let x = min(1, max(0, x))
    return x * x * (3 - 2 * x)
  }
}
