import Foundation
import divine_video_player
import pro_video_editor

/// Sand drawing: the picture drawn into wet sand with a finger, while small
/// waves wash over the lower end of the beach.
///
/// The finger follows the outlines of the picture and pushes up a low bank on
/// either side. The sand is lit from the top left, and is damper, and so
/// darker, where the picture is dark.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the picture turns into sand), `size` (0.5–2: how wide the finger is, as a
/// share of the default) and `speed` (0–3: how fast the waves come and go, as a
/// share of the default). `fadeInUs`, `fadeOutUs` and `durationUs` fade its
/// strength in and out.
final class SandDrawingVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.sandDrawing"

  private let intensity: Double
  private let fade: EffectFade
  private let finger: Double
  private let speed: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    finger = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0...3)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in SandDrawingVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in SandDrawingVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    guard strength > 0 else { return nil }
    return [strength, Double(effectTimeUs) / 1_000_000 * speed, finger]
  }

  static let function = "divineSandDrawing"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is `shaders/sand_drawing.frag` line for line.
  static let source = """
    static float luma(float3 c) {
      return dot(c, float3(0.299, 0.587, 0.114));
    }

    static float hash1(float2 p) {
      float3 q = fract(float3(p.xyx) * 0.1031);
      q += dot(q, q.yzx + 3.33);
      return fract((q.x + q.y) * q.z);
    }

    static float noise(float2 p) {
      float2 i = floor(p);
      float2 f = p - i;
      f = f * f * (3.0 - 2.0 * f);
      return mix(mix(hash1(i), hash1(i + float2(1.0, 0.0)), f.x), mix(hash1(i + float2(0.0, 1.0)), hash1(i + float2(1.0, 1.0)), f.x), f.y);
    }

    // How deep the finger went at q, less the bank it pushed up beside it.
    static float depthAt(texture2d<float, access::sample> frame, Frame f0, float2 q, float r) {
      float gx = 0.0;
      float gy = 0.0;
      float wide = 0.0;
      for (int i = 0; i < 8; i++) {
        float a = 0.78539816 * float(i);
        float2 dir = float2(cos(a), sin(a));
        float l = luma(tap(frame, f0, q + r * dir));
        gx += l * dir.x;
        gy += l * dir.y;
        wide += 0.125 * l;
      }
      float edge = 0.25 * length(float2(gx, gy));
      float line = smoothstep(0.034, 0.13, edge);
      float bank = smoothstep(0.014, 0.038, edge) * (1.0 - smoothstep(0.034, 0.075, edge));
      return line - 0.3 * bank;
    }

    kernel void divineSandDrawing(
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
      float uFinger = u[3].z;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float2 x = p / s;
      float r = 0.0085 * uFinger * s;
      // The finger wavers a little.
      float2 q = p + 0.006 * s * (float2(noise(9.0 * x), noise(9.0 * x + 40.0)) - 0.5);
      float here = depthAt(frame, f0, q, r);
      float slope = depthAt(frame, f0, q + float2(-0.7, 0.7) * r * 0.9, r) - depthAt(frame, f0, q - float2(-0.7, 0.7) * r * 0.9, r);
      // The sand: grains, ripples the wind left, and a few shells of light.
      float grain = noise(p / (0.0035 * s)) - 0.5;
      float grit = step(0.93, hash1(floor(p / max(0.0045 * s, 1.0))));
      float dunes = noise(float2(3.0 * x.x + 2.0 * noise(3.0 * x), 13.0 * x.y));
      float3 mean = 0.25 * (tap(frame, f0, p + float2(0.02, 0.0) * s) + tap(frame, f0, p - float2(0.02, 0.0) * s) + tap(frame, f0, p + float2(0.0, 0.02) * s) + tap(frame, f0, p - float2(0.0, 0.02) * s));
      float damp = 1.0 - smoothstep(0.08, 0.72, luma(mean));
      float3 sand = mix(float3(0.91, 0.78, 0.58), float3(0.62, 0.47, 0.31), 0.8 * damp);
      sand *= 1.0 + 0.17 * grain + 0.1 * (dunes - 0.5);
      sand *= 1.0 - 0.22 * grit * hash1(floor(p / max(0.0045 * s, 1.0)) + 9.0);
      sand *= 1.0 - 0.42 * max(here, 0.0);
      sand *= 1.0 + 0.62 * clamp(-slope, -0.8, 0.8);
      // The wave: up and back, never the same way twice in a row.
      float t = uTime;
      float run = 0.5 + 0.5 * sin(1.05 * t - 1.2);
      float shore = 0.035 + 0.15 * run + 0.035 * sin(5.0 * x.x + 0.7 * t) + 0.022 * noise(float2(9.0 * x.x, 0.8 * t));
      float reach = 0.035 + 0.15 + 0.035 * sin(5.0 * x.x + 0.4 * t) + 0.022 * noise(float2(9.0 * x.x, 4.0));
      float wet = smoothstep(0.0, 0.03, reach - x.y);
      sand = mix(sand, sand * float3(0.7, 0.68, 0.7) + float3(0.05, 0.07, 0.1), wet);
      float under = shore - x.y;
      float3 sea = mix(sand * float3(0.8, 0.98, 1.0), float3(0.2, 0.55, 0.62), clamp(4.5 * under, 0.0, 0.8));
      float2 bent = 19.0 * x + float2(1.6 * sin(13.0 * x.y + 0.9 * t), 1.6 * sin(11.0 * x.x - 0.7 * t));
      float net = abs(sin(bent.x + 0.7 * sin(1.7 * bent.y)) + sin(bent.y + 0.7 * sin(1.3 * bent.x)));
      sea += 0.16 * (1.0 - smoothstep(0.0, 0.42, net));
      float3 color = mix(sand, sea, smoothstep(0.0, 0.012, under));
      float lace = noise(float2(38.0 * x.x, 38.0 * x.y - 2.0 * t));
      float foam = exp(-abs(under - 0.006) / 0.007) + 0.75 * smoothstep(0.52, 0.66, lace) * (1.0 - smoothstep(0.0, 0.075, under)) * step(0.0, under);
      color = mix(color, float3(0.98, 0.99, 0.99), clamp(foam, 0.0, 1.0) * 0.94);
      target.write(float4(mix(tap(frame, f0, p), clamp(color, 0.0, 1.0), uIntensity), 1.0), gid);
    }
    """
}
