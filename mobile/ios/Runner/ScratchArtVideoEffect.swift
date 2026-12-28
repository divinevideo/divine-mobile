import Foundation
import divine_video_player
import pro_video_editor

/// Scratch art: the picture scratched into black wax, with bands of bright
/// paint showing in every line.
///
/// The needle follows the picture's edges, which a Sobel filter finds, and
/// hatches its bright parts: the brighter they are, the wider the strokes, with
/// a second set across the first where it is brightest. Noise lets the needle
/// shake and press harder in places. The paint runs through the colours across
/// the frame and stands still while the picture moves over it.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// much of the wax covers the picture, all of it from 0.4, and how wide the
/// strokes are) and `size` (0.5–2: how thick and how far apart the lines are,
/// as a share of the default). `fadeInUs`, `fadeOutUs` and `durationUs` fade
/// its strength in and out.
final class ScratchArtVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.scratchArt"

  private let intensity: Double
  private let fade: EffectFade
  private let scale: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in ScratchArtVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in ScratchArtVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity, scale]
  }

  static let function = "divineScratchArt"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `ScratchArtVideoEffect`'s shader line for line.
  static let source = """
    static float hash1(float2 p) {
      float3 q = fract(float3(p.xyx) * 0.1031);
      q += dot(q, q.yzx + 3.33);
      return fract((q.x + q.y) * q.z);
    }

    static float noise(float2 x) {
      float2 i = floor(x);
      float2 f = fract(x);
      float2 w = f * f * (3.0 - 2.0 * f);
      float a = hash1(i);
      float b = hash1(i + float2(1.0, 0.0));
      float c = hash1(i + float2(0.0, 1.0));
      float d = hash1(i + float2(1.0, 1.0));
      return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
    }

    static float bright(float3 c) {
      return dot(c, float3(0.299, 0.587, 0.114));
    }

    kernel void divineScratchArt(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uScale = u[3].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float k = uIntensity;
      float3 now = tap(frame, f0, p);
      // The needle never runs quite straight.
      float2 x = p / s;
      float2 q = p + 0.007 * s * (float2(noise(22.0 * x), noise(22.0 * x + 40.0)) - 0.5);
      float e = 0.0032 * s * uScale;
      float a = bright(tap(frame, f0, q + float2(-e, e)));
      float b = bright(tap(frame, f0, q + float2(0.0, e)));
      float c = bright(tap(frame, f0, q + float2(e, e)));
      float d = bright(tap(frame, f0, q + float2(-e, 0.0)));
      float f = bright(tap(frame, f0, q + float2(e, 0.0)));
      float g = bright(tap(frame, f0, q + float2(-e, -e)));
      float h = bright(tap(frame, f0, q + float2(0.0, -e)));
      float i = bright(tap(frame, f0, q + float2(e, -e)));
      float edge = length(float2(c + 2.0 * f + i - a - 2.0 * d - g, a + 2.0 * b + c - g - 2.0 * h - i));
      float far = 4.0 * e;
      float tone = 0.125 * (a + c + g + i) + 0.125 * (bright(tap(frame, f0, q + float2(far, 0.0))) + bright(tap(frame, f0, q - float2(far, 0.0))) + bright(tap(frame, f0, q + float2(0.0, far))) + bright(tap(frame, f0, q - float2(0.0, far))));
      float grip = noise(float2(140.0 * x.x, 140.0 * x.y));
      float lines = smoothstep(0.24, 0.5, edge * (0.75 + 0.5 * grip) * (0.7 + 0.6 * k));
      // Hatching: the brighter the picture, the wider the strokes, and a second
      // set across the first where it is brightest.
      float pitch = 0.0165 * s * uScale;
      float soft = 1.0 / pitch;
      float shown = 0.55 + 0.6 * k;
      for (int n = 0; n < 2; n++) {
        float2 along = n == 0 ? float2(0.81915, 0.57358) : float2(-0.5, 0.86603);
        float u = dot(q, float2(-along.y, along.x)) / pitch;
        float v = dot(q, along) / (0.13 * s * uScale);
        float stroke = floor(u);
        float press = noise(float2(v + 7.0 * hash1(float2(stroke, 3.0)), 5.0 * stroke));
        float light = n == 0 ? smoothstep(0.2, 0.95, tone) : smoothstep(0.55, 1.05, tone);
        float wide = shown * light * (0.45 + 0.75 * press) * 0.62;
        float off = abs(fract(u) - 0.5);
        lines = max(lines, clamp(0.5 + (0.5 * wide - off) / soft, 0.0, 1.0) * step(0.05, wide));
      }
      // Bands of bright paint under the wax.
      float hue = 0.62 * x.x + 0.5 * x.y + 0.35 * noise(1.7 * x + 3.0);
      float3 paint = 0.56 + 0.5 * cos(6.2831853 * (hue + float3(0.0, 0.34, 0.67)));
      paint = mix(paint, float3(1.0), 0.08) * (0.86 + 0.14 * noise(60.0 * x));
      float3 wax = float3(0.045, 0.042, 0.05) * (0.7 + 0.6 * noise(float2(35.0 * (x.x + x.y), 160.0 * (x.y - x.x))));
      float3 color = mix(now, mix(wax, paint, lines), smoothstep(0.0, 0.4, k));
      target.write(float4(color, 1.0), gid);
    }
    """
}
