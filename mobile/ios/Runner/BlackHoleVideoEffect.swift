import Foundation
import divine_video_player
import pro_video_editor

/// Black hole: the picture bends around a black hole, and a thin glowing disc
/// of gas turns around it.
///
/// Distances are measured in radii of the hole. Each pixel samples the picture
/// further in the closer it lies to the hole, so the picture stretches into a
/// ring around it and shows upside down inside that ring. Near the hole each
/// pixel's light is followed back in 48 steps along the way the hole's pull
/// curves it, as it does around one that does not spin. That way meets the
/// disc, seen almost from its edge, up to twice: as a band in front of the
/// hole, and where the light from its far half is bent over the hole and under
/// it. The disc is white hot at its inner edge and brighter on the side that
/// comes towards the viewer.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// large the hole has grown), `centerX` and `centerY` (0–1: where it sits, as
/// shares of the width from the left and of the height from the top; the middle
/// by default), `size` (0.5–2: its size, as a share of the default), `speed`
/// (0–3: how fast the gas turns, as a share of the default; 0 holds it still)
/// and `color` (the gas's). `fadeInUs`, `fadeOutUs` and `durationUs` fade its
/// strength in and out. `centerPath` moves the centre along a followed object;
/// see ``EffectCenter``.
final class BlackHoleVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.blackHole"

  private let intensity: Double
  private let fade: EffectFade
  private let center: EffectCenter
  private let scale: Double
  private let speed: Double
  private let color: [Double]

  /// How fast the gas turns at the default speed.
  private static let radiansPerSecond = 0.9

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    center = EffectCenter.read(params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    color = Self.readColor(params, "color", fallback: 0xFFFF_8C26)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in BlackHoleVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in BlackHoleVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity] + center.at(effectTimeUs)
      + [scale, Double(effectTimeUs) / 1_000_000 * speed * Self.radiansPerSecond] + color
  }

  static let function = "divineBlackHole"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `BlackHoleVideoEffect`'s shader line for line.
  static let source = """
    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    static float noise(float2 x) {
      float2 i = floor(x);
      float2 f = fract(x);
      float2 w = f * f * (3.0 - 2.0 * f);
      float a = hash3(i).x;
      float b = hash3(i + float2(1.0, 0.0)).x;
      float c = hash3(i + float2(0.0, 1.0)).x;
      float d = hash3(i + float2(1.0, 1.0)).x;
      return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
    }

    // The disc of hot gas at `at`, seen from above, in units where light is caught
    // at 1: its colour, white hot at its inner edge and dark at its outer one, and
    // how much of what lies behind it hides. Its streaks turn by `turn`, and the
    // side that comes towards the viewer is brighter.
    static float4 gas(float2 at, float turn, float3 tone) {
      float r = length(at);
      float cover = smoothstep(2.5, 3.3, r) * (1.0 - smoothstep(4.0, 12.0, r));
      if (cover <= 0.0) return float4(0.0);
      float2 way = at / r;
      float a = turn + 2.2 * log(r);
      float2 v = float2(way.x * cos(a) - way.y * sin(a), way.x * sin(a) + way.y * cos(a));
      float streaks = 0.65 * noise(2.2 * v + float2(1.7 * r, 7.0)) + 0.35 * noise(5.0 * v + float2(4.6 * r, 1.0));
      float heat = clamp((12.0 - r) / 9.0, 0.0, 1.0);
      heat *= heat;
      heat *= (0.5 + 0.95 * streaks) * (1.0 - 0.32 * way.x);
      float3 glow = tone * smoothstep(0.0, 0.75, heat) + (float3(1.0) - tone) * smoothstep(0.5, 1.15, heat);
      return float4(glow, cover * smoothstep(0.0, 0.55, heat));
    }

    kernel void divineBlackHole(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float2 uCenter = u[3].yz;
      float uScale = u[3].w;
      float uTurn = u[4].x;
      float3 uColor = u[4].yzw;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float hole = 0.115 * s * uScale * uIntensity;
      float3 base = tap(frame, f0, p);
      if (hole < 0.5) {
        target.write(float4(base, 1.0), gid);
        return;
      }
      float2 c = float2(uCenter.x, 1.0 - uCenter.y) * uSize;
      float2 d = (p - c) / hole;
      float r = max(length(d), 0.001);
      // The picture behind bends around the hole: a ring where it meets itself,
      // inside it the picture upside down, and less and less further out.
      float bend = 3.0 / (r * r) * exp(-0.05 * r * r);
      float pixel = 1.0 / hole;
      float3 color = tap(frame, f0, c + d * (1.0 - bend) * hole) * smoothstep(1.0, 2.2, r);
      color *= smoothstep(1.0 - pixel, 1.0 + pixel, r);
      float3 light = float3(0.0);
      float through = 1.0;
      if (r < 4.8) {
        // The way the light took to this pixel, followed back past the hole, whose
        // pull curves it. It meets the disc in front of the hole, and once more
        // where the far half shows bent up over the hole and under it.
        float2 v = 2.598 * float2(0.9903 * d.x + 0.1392 * d.y, -0.1392 * d.x + 0.9903 * d.y);
        float3 at = float3(v, -15.0);
        float3 way = float3(0.0, 0.0, 1.0);
        float3 up = float3(0.0, 0.9703, -0.2419);
        float spin = dot(v, v);
        float side = dot(at, up);
        float met = 0.0;
        for (int i = 0; i < 48; i++) {
          float far = length(at);
          if (far < 1.0 || met > 1.5 || (far > 15.0 && at.z > 0.0)) break;
          float pace = 0.14 * far;
          way -= 1.5 * spin * at / (far * far * far * far * far) * pace;
          float3 next = at + way * pace;
          float beyond = dot(next, up);
          if (side * beyond < 0.0) {
            float3 hit = mix(at, next, side / (side - beyond));
            float4 seen = gas(float2(hit.x, dot(hit, float3(0.0, 0.2419, 0.9703))), uTurn, uColor);
            light += through * seen.a * seen.rgb;
            through *= 1.0 - seen.a;
            met += 1.0;
          }
          at = next;
          side = beyond;
        }
      }
      // The light caught going round and round leaves a thin ring at the edge.
      float rim = exp(-(r - 1.03) * (r - 1.03) / 0.0009);
      light += through * (uColor * 0.14 * exp(-0.8 * max(r - 1.0, 0.0)) * smoothstep(0.96, 1.1, r) + (0.5 + 0.5 * uColor) * 0.45 * rim);
      target.write(float4(clamp(color * through + light, 0.0, 1.0), 1.0), gid);
    }
    """
}
