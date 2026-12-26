import Foundation
import divine_video_player
import pro_video_editor

/// Broken screen: the picture on a display that was dropped. Black ink leaks
/// out where it was hit, with a violet and blue rim, cracks run out from there
/// and shift the picture along them, columns next to it are stuck at one
/// colour, and a band of rows has lost the order of its colours.
///
/// The leak is a disc whose edge three layers of noise fray. The nine cracks
/// each leave in their own direction and bend along noise as they go, thinning
/// out. Which columns are stuck depends only on their place, so nothing moves.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// strongly the damage shows and how large the leak is), `centerX` and
/// `centerY` (0–1: where it was hit, as shares of the width from the left and
/// of the height from the top; the middle by default), `size` (0.5–2: how far
/// the damage reaches, as a share of the default) and `density` (0–2: how many
/// columns are stuck, as a share of the default). `fadeInUs`, `fadeOutUs` and
/// `durationUs` fade its strength in and out. `centerPath` moves the centre
/// along a followed object; see ``EffectCenter``.
final class BrokenScreenVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.brokenScreen"

  private let intensity: Double
  private let fade: EffectFade
  private let center: EffectCenter
  private let scale: Double
  private let density: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    center = EffectCenter.read(params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    density = Self.readNumber(params, "density", fallback: 1, in: 0...2)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in BrokenScreenVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in BrokenScreenVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity] + center.at(effectTimeUs) + [scale, density]
  }

  static let function = "divineBrokenScreen"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `BrokenScreenVideoEffect`'s shader line for line.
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

    // The colour a dead column of the display is stuck at, picked by `h`.
    static float3 stuck(float h) {
      float3 c = float3(1.0, 0.1, 0.75);
      c = mix(c, float3(0.15, 1.0, 0.3), step(0.28, h));
      c = mix(c, float3(0.1, 0.85, 1.0), step(0.5, h));
      c = mix(c, float3(0.95), step(0.72, h));
      return mix(c, float3(0.02), step(0.86, h));
    }

    kernel void divineBrokenScreen(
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
      float uDensity = u[4].x;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uIntensity;
      float2 c = float2(uCenter.x, 1.0 - uCenter.y) * uSize;
      float2 d = p - c;
      float r = length(d);
      float2 q = p;
      // Cracks run out from where it was hit, each a jagged line that shifts the
      // picture on one side of it a little.
      float crack = 0.0;
      float glint = 0.0;
      for (int i = 0; i < 9; i++) {
        float n = float(i);
        float3 h = hash3(float2(n, 41.0));
        float angle = 6.2831853 * (n + 0.8 * h.x) / 9.0;
        float2 way = float2(cos(angle), sin(angle));
        float along = dot(d, way);
        float reach = s * uScale * (0.45 + 0.75 * h.y);
        if (along <= 0.0 || along >= reach) continue;
        float bend = 0.1 * s * (noise(float2(along / (0.11 * s), 7.0 * n)) - 0.5) + 0.02 * s * (noise(float2(along / (0.025 * s), 7.0 * n + 3.0)) - 0.5);
        float across = d.x * way.y - d.y * way.x + bend * smoothstep(0.0, 0.15 * s, along);
        float fade = 1.0 - along / reach;
        float w = max(0.7, 0.0022 * s);
        crack = max(crack, fade * (1.0 - smoothstep(w, w + 1.0, abs(across))));
        glint = max(glint, fade * (1.0 - smoothstep(w, w + 1.0, abs(across - 2.0 * w))));
        q += way.yx * float2(1.0, -1.0) * (0.012 * s * k * fade * exp(-abs(across) / (0.03 * s)) * sign(across));
      }
      float3 color = tap(frame, f0, q);
      // A band of rows that lost its colours' order.
      float row = (p.y - c.y - 0.06 * s * uScale) / (0.055 * s * uScale);
      color = mix(color, color.brg * 0.75 + float3(0.05, 0.0, 0.1), k * step(abs(row), 1.0));
      // Dead columns, thickest around the blot.
      float w = max(1.0, 0.0045 * s);
      float column = floor(p.x / w);
      float3 h = hash3(float2(column, 5.0));
      float3 g = hash3(float2(column, 23.0));
      float near = exp(-abs((column + 0.5) * w - c.x) / (0.12 * s * uScale));
      float dead = step(1.0 - uDensity * (0.02 + 0.3 * near), h.x);
      float whole = step(0.45, g.x);
      float upward = step(0.5, g.y);
      float side = mix(1.0 - step(0.0, d.y), step(0.0, d.y), upward);
      float lit = dead * max(whole, side) * (0.6 + 0.4 * g.z);
      color = mix(color, stuck(h.y), k * lit);
      color = mix(color, float3(0.05), 0.75 * k * crack);
      color = mix(color, float3(0.95), 0.6 * k * glint);
      // The leaked ink: black, with a violet rim where it thins out.
      float ragged = 0.6 * noise(d / (0.09 * s * uScale) + 9.0) + 0.3 * noise(d / (0.035 * s * uScale)) + 0.1 * noise(d / (0.012 * s));
      float size = 0.17 * s * uScale * k;
      float edge = r - size * (0.55 + 0.95 * ragged);
      float rim = exp(-max(edge, 0.0) / (0.022 * s * uScale));
      color = mix(color, mix(float3(0.32, 0.08, 0.6), float3(0.1, 0.35, 0.95), smoothstep(0.35, 0.75, rim)), 0.75 * k * rim);
      color = mix(color, float3(0.012, 0.01, 0.018), clamp(k * 20.0, 0.0, 1.0) * (1.0 - smoothstep(-0.008 * s, 0.002 * s, edge)));
      target.write(float4(color, 1.0), gid);
    }
    """
}
