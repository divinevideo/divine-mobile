import Foundation
import divine_video_player
import pro_video_editor

/// Webcam 2005: the picture as an early webcam sent it. It has 135 soft pixels
/// across the shorter side, noise that is stronger in the dark, flat areas
/// broken into square blocks of one level, colours smeared over those blocks
/// and pale, greyish blacks.
///
/// Each sensor pixel is the mean of four taps, and the picture is drawn between
/// them bilinearly. A block of 8 by 8 pixels falls back to its own level where
/// the picture hardly differs from it, as a hard-compressed video call does, so
/// edges stay readable. The noise changes 12 times a second, too weak to flash.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// much of the webcam shows over the picture), `size` (0.5–2: how large its
/// pixels are, as a share of the default) and `grain` (0–2: how strong the
/// noise is, as a share of the default). `fadeInUs`, `fadeOutUs` and
/// `durationUs` fade its strength in and out.
final class WebcamVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.webcam"

  private let intensity: Double
  private let fade: EffectFade
  private let pixel: Double
  private let noise: Double

  /// How many noise patterns show each second.
  private static let noisePerSecond: Int64 = 12

  /// After how many patterns the noise starts over.
  private static let noisePatterns: Int64 = 240

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    pixel = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    noise = Self.readNumber(params, "grain", fallback: 1, in: 0...2)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in WebcamVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in WebcamVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [
      intensity, pixel, noise,
      Double(effectTimeUs * Self.noisePerSecond / 1_000_000 % Self.noisePatterns),
    ]
  }

  static let function = "divineWebcam"

  /// `p` is in pixels with y up, from the bottom left, and `s` is the shorter
  /// side. The kernel is the Kotlin `WebcamVideoEffect`'s shader line for line.
  static let source = """
    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    static float luma(float3 c) {
      return dot(c, float3(0.299, 0.587, 0.114));
    }

    // The sensor's pixel `id`, `cell` wide: the mean of four taps, with the noise
    // of the moment `clock`, more of it in the dark.
    static float3 sensor(texture2d<float, access::sample> frame, Frame f0, float2 id, float cell, float noise, float clock) {
      float2 q = (id + 0.5) * cell;
      float r = 0.25 * cell;
      float3 c = 0.25 * (tap(frame, f0, q + float2(r, r)) + tap(frame, f0, q + float2(-r, r)) + tap(frame, f0, q + float2(r, -r)) + tap(frame, f0, q - float2(r, r)));
      float3 h = hash3(id + clock * float2(19.0, 7.0)) - 0.5;
      return c + noise * (0.16 - 0.1 * luma(c)) * mix(float3(h.x), h, 0.6);
    }

    kernel void divineWebcam(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uPixel = u[3].y;
      float uNoise = u[3].z;
      float uClock = u[3].w;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float3 base = tap(frame, f0, p);
      float cell = max(1.0, s / 135.0 * uPixel);
      float2 g = p / cell - 0.5;
      float2 id = floor(g);
      float2 f = g - id;
      float3 low = mix(sensor(frame, f0, id, cell, uNoise, uClock), sensor(frame, f0, id + float2(1.0, 0.0), cell, uNoise, uClock), f.x);
      float3 high = mix(sensor(frame, f0, id + float2(0.0, 1.0), cell, uNoise, uClock), sensor(frame, f0, id + float2(1.0, 1.0), cell, uNoise, uClock), f.x);
      float3 soft = mix(low, high, f.y);
      float side = 8.0 * cell;
      float2 block = floor(p / side);
      float2 o = (block + 0.5) * side;
      float r = 0.25 * side;
      float3 mean = 0.25 * (tap(frame, f0, o + float2(r, r)) + tap(frame, f0, o + float2(-r, r)) + tap(frame, f0, o + float2(r, -r)) + tap(frame, f0, o - float2(r, r)));
      float flatness = 1.0 - smoothstep(0.02, 0.12, abs(luma(soft) - luma(mean)));
      float level = mix(luma(soft), floor(luma(mean) * 18.0 + 0.5) / 18.0, 0.7 * flatness);
      float3 chroma = mix(soft - luma(soft), mean - luma(mean), 0.75);
      float3 cam = float3(level) + 0.56 * chroma;
      cam = 1.0 - (1.0 - clamp(cam, 0.0, 1.0)) * (1.0 - 0.32 * clamp(cam, 0.0, 1.0));
      cam = 0.07 + 0.93 * cam + float3(-0.015, 0.012, 0.022);
      target.write(float4(mix(base, clamp(cam, 0.0, 1.0), uIntensity), 1.0), gid);
    }
    """
}
