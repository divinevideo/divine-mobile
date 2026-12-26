import Foundation
import divine_video_player
import pro_video_editor

/// 3D tilt: the picture floats as a card in front of a dark, blurred copy of
/// itself and slowly tilts back and forth, with a sheen that slides across it.
///
/// The card is a plane that turns about its upright and its level axis, seen in
/// perspective from 2.6 times the shorter side away. Its shadow falls away from
/// the side that comes nearer. See ``Tilt3dSway`` for how it moves.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the card stands off and tilts) and those ``Tilt3dSway`` reads. `fadeInUs`,
/// `fadeOutUs` and `durationUs` fade its strength in and out.
final class Tilt3dVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.tilt3d"

  private let intensity: Double
  private let fade: EffectFade
  private let sway: Tilt3dSway

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    sway = Tilt3dSway(params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in Tilt3dVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in Tilt3dVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity] + sway.at(effectTimeUs, strength: intensity)
  }

  static let function = "divineTilt3d"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `Tilt3dVideoEffect`'s shader line for line.
  static let source = """
    // The picture behind the card: far out of focus and dark.
    static float3 backdrop(texture2d<float, access::sample> frame, Frame f0, float2 p, float2 size, float s) {
      float2 c = 0.5 * size;
      float2 q = c + 0.8 * (p - c);
      float3 sum = float3(0.0);
      float2 dir = float2(1.0, 0.0);
      float jitter = fract(52.9829189 * fract(dot(p, float2(0.06711056, 0.00583715))));
      for (int i = 0; i < 24; i++) {
        sum += tap(frame, f0, q + 0.13 * s * sqrt((float(i) + jitter) / 24.0) * dir);
        dir = float2(-0.73736888 * dir.x - 0.67549029 * dir.y, 0.67549029 * dir.x - 0.73736888 * dir.y);
      }
      return sum / 24.0 * 0.5;
    }

    kernel void divineTilt3d(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float2 uTilt = u[3].yz;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uIntensity;
      float2 c = 0.5 * uSize;
      // The card turns by the angles in uTilt about its upright and its level
      // axis, 2.6 shorter sides away from the eye.
      float far = 2.6 * s;
      float cy = cos(uTilt.x);
      float sy = sin(uTilt.x);
      float cx = cos(uTilt.y);
      float sx = sin(uTilt.y);
      float3 right = float3(cy, 0.0, -sy);
      float3 up = float3(sy * sx, cx, cy * sx);
      float3 facing = float3(sy * cx, -sx, cy * cx);
      float scale = 1.0 - 0.2 * k;
      float3 eye = float3(0.0, 0.0, -far);
      float3 ray = float3(p - c, far);
      float3 hit = eye + ray * (far * facing.z / max(dot(ray, facing), 0.001));
      float2 q = float2(dot(hit, right), dot(hit, up)) / scale;
      float corner = 0.045 * s * k;
      float2 m = abs(q) - c + corner;
      float d = length(max(m, float2(0.0))) + min(max(m.x, m.y), 0.0) - corner;
      float cover = k <= 0.0 ? 1.0 : clamp(0.5 - d * scale, 0.0, 1.0);
      // Its shadow falls away from the side that comes nearer.
      float2 fallen = p - c - s * k * float2(0.09 * sy, -0.035 - 0.09 * sx);
      float2 n = abs(fallen) - scale * c + 0.05 * s;
      float below = length(max(n, float2(0.0))) + min(max(n.x, n.y), 0.0) - 0.05 * s;
      float3 color = float3(0.0);
      if (cover < 1.0) {
        color = backdrop(frame, f0, p, uSize, s) * (1.0 - 0.6 * (1.0 - smoothstep(-0.06 * s, 0.07 * s, below)));
      }
      float3 card = tap(frame, f0, c + q);
      // A sheen slides across as the card turns.
      float sheen = (q.x + 0.5 * q.y) / s + 2.4 * sy - 1.2 * sx;
      card += k * 0.13 * exp(-sheen * sheen / 0.05);
      card *= 1.0 - k * 0.22 * clamp(0.6 * sy + sx, -0.4, 0.8);
      card += k * 0.22 * (1.0 - smoothstep(0.0, 0.006 * s, -d));
      target.write(float4(mix(color, clamp(card, 0.0, 1.0), cover), 1.0), gid);
    }
    """
}

/// How far the 3D tilt's card is turned at a moment of its window: up to
/// `angle` (5-30 degrees) to the left and right and a little less up and down,
/// once around every ``periodUs`` at a `speed` (0-3) of 1. It goes round a
/// whole number of times over its `durationUs` window, so one over the whole
/// video loops without a jump, and leans to one side without moving at a speed
/// of 0. Mirrors the Kotlin `Tilt3dSway`.
struct Tilt3dSway {
  /// How long one round takes at the default speed.
  static let periodUs = 3_200_000.0

  /// The window the rounds spread over when its length is unknown.
  static let naturalWindowUs = 6_400_000.0

  private let reach: Double
  private let speed: Double
  private let windowUs: Double

  init(_ params: [String: Any]) {
    reach = ShaderVideoEffect.readNumber(params, "angle", fallback: 16, in: 5...30) * .pi / 180
    speed = ShaderVideoEffect.readNumber(params, "speed", fallback: 1, in: 0...3)
    let window = (params[EffectFade.durationParam] as? NSNumber)?.doubleValue ?? 0
    windowUs = window.isFinite && window > 0 ? window : Self.naturalWindowUs
  }

  /// The card's turns about its upright and its level axis, in radians,
  /// `effectTimeUs` after its window started, scaled by `strength`.
  func at(_ effectTimeUs: Int64, strength: Double) -> [Double] {
    var phase = Double.pi / 2
    if speed > 0 {
      let rounds = max(1, (windowUs * speed / Self.periodUs + 0.5).rounded(.down))
      phase = 2 * .pi * rounds * Double(effectTimeUs) / windowUs
    }
    return [strength * reach * sin(phase), strength * reach * 0.6 * sin(phase + 1.2)]
  }
}
