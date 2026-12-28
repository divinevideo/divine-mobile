import Foundation
import divine_video_player
import pro_video_editor

/// Ghosts: see-through ghosts drift over the picture, which wobbles behind
/// them, and turns a little colder and darker.
///
/// They drift in three layers from far to near, bob, lean into their way,
/// blink, and fade in and out as they go.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// many ghosts there are), `size` (0.5–2: how large they are, as a share of the
/// default) and `speed` (0–3: how fast they drift, as a share of the default).
/// `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
final class GhostsVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.ghosts"

  private let intensity: Double
  private let fade: EffectFade
  private let scale: Double
  private let speed: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in GhostsVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in GhostsVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    guard strength > 0 else { return nil }
    return [strength, Double(effectTimeUs) / 1_000_000 * speed, scale]
  }

  static let function = "divineGhosts"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is `shaders/ghosts.frag` line for line.
  static let source = """
    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    // Distance to two upright eyes around q, below zero outside them, open as far
    // as `shut` says: 1 all the way.
    static float eyes(float2 q, float shut) {
      float2 d = float2(abs(q.x) - 0.17, q.y) + 0.0001;
      float2 r = float2(0.082, 0.125 * shut);
      float k = length(d / r);
      return k * (1.0 - k) / length(d / (r * r));
    }

    kernel void divineGhosts(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uTime = u[3].y;
      float uScale = u[3].z;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uIntensity;
      float3 plain = tap(frame, f0, p);
      // The air turns a little colder and darker.
      float grey = dot(plain, float3(0.299, 0.587, 0.114));
      float3 color = mix(plain, mix(plain, float3(grey), 0.4) * float3(0.74, 0.8, 0.95), 0.6 * min(2.0 * k, 1.0));
      float t = uTime;
      for (int n = 0; n < 3; n++) {
        float l = float(n);
        float wide = (0.105 + 0.05 * l) * uScale * s;
        float2 cell = float2(4.3, 4.4) * wide;
        float way = n == 1 ? -1.0 : 1.0;
        float row = floor(p.y / cell.y + 0.33 * l);
        float3 r0 = hash3(float2(row + 3.0, 19.0 * l));
        float gone = way * t * (0.055 + 0.03 * l) * (0.8 + 0.4 * r0.x) * s / cell.x + 7.0 * r0.y;
        float col = floor(p.x / cell.x - gone);
        float3 h = hash3(float2(col + 5.0, row + 31.0 * l));
        float3 e = hash3(float2(row + 11.0, col + 47.0 * l));
        if (h.z > 0.25 + 0.75 * k || k <= 0.0) continue;
        float bob = 1.1 * t + 6.2831853 * h.x;
        float2 at = float2((col + 0.5 + gone + 0.2 * (h.y - 0.5)) * cell.x, (row + 0.5 - 0.33 * l + 0.2 * (e.x - 0.5)) * cell.y + 0.3 * wide * sin(bob));
        float lean = way * (0.16 + 0.07 * sin(0.8 * bob)) * -1.0;
        float2 d = (p - at) / wide;
        float2 q = float2(cos(lean) * d.x + sin(lean) * d.y, cos(lean) * d.y - sin(lean) * d.x);
        // The sheet trails behind and its hem flutters.
        float low = max(0.15 - q.y, 0.0);
        q.x += way * 0.16 * low * low + 0.05 * low * sin(2.6 * t + 3.0 * q.y + 6.0 * h.y);
        float hem = -1.12 + 0.11 * sin(7.2 * q.x + 2.4 * t + 9.0 * h.x) + 0.05 * sin(13.0 * q.x - 1.7 * t);
        float broad = 0.62 + 0.1 * low;
        float body = q.y > 0.15 ? length((q - float2(0.0, 0.15)) / float2(1.0, 1.08)) - 0.62 : abs(q.x) - broad;
        body = max(body, hem - q.y);
        if (body > 0.35) continue;
        float soft = 1.5 / wide + 0.012;
        float in0 = 1.0 - smoothstep(-soft, soft, body);
        float fade = 0.5 + 0.5 * sin(0.42 * t + 6.2831853 * e.y);
        fade = (0.42 + 0.58 * smoothstep(0.1, 0.7, fade)) * smoothstep(0.0, 0.25, k);
        float rim = exp(body / 0.16);
        float folds = 0.5 + 0.5 * sin(9.0 * q.x + 1.5 * sin(2.0 * q.y + t) + 5.0 * h.y);
        float fall = smoothstep(-1.15, 0.2, q.y);
        float veil = (0.4 + 0.42 * rim + 0.1 * folds * (1.0 - fall)) * (0.55 + 0.45 * fall);
        float3 behind = tap(frame, f0, p + 0.12 * wide * rim * normalize(d + 0.001)) * float3(0.84, 0.92, 1.0);
        float3 sheet = mix(float3(0.72, 0.85, 1.0), float3(0.97, 0.99, 1.0), clamp(0.4 + 0.5 * q.y + 0.3 * rim, 0.0, 1.0));
        float3 ghost = mix(behind, sheet, clamp(veil, 0.0, 1.0));
        color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - float3(0.55, 0.75, 1.0) * 0.3 * fade * exp(-max(body, 0.0) / 0.1) * (1.0 - in0));
        color = mix(color, ghost, in0 * fade);
        // The face, turned the way it drifts.
        float2 f = q - float2(way * 0.12, 0.2);
        float blink = 1.0 - 0.84 * smoothstep(0.96, 0.985, sin(0.9 * t + 20.0 * e.z));
        float look = eyes(f, blink);
        float mouth = (1.0 - length((f + float2(0.0, 0.27)) / float2(0.085, 0.11 + 0.03 * sin(1.7 * bob)))) * 0.085;
        float ink = max(clamp(look / soft + 0.5, 0.0, 1.0), clamp(mouth / soft + 0.5, 0.0, 1.0));
        color = mix(color, float3(0.05, 0.07, 0.15), 0.86 * ink * fade);
        float2 g = float2(abs(f.x) - 0.17, f.y) - float2(0.02, 0.045);
        color = mix(color, float3(1.0), 0.85 * fade * step(0.5, blink) * (1.0 - smoothstep(0.014, 0.03, length(g))));
      }
      target.write(float4(clamp(color, 0.0, 1.0), 1.0), gid);
    }
    """
}
