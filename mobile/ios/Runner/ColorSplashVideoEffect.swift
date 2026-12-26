import Foundation
import divine_video_player
import pro_video_editor

/// Colour splash: the picture in black and white except for one colour the
/// user picks, such as a red dress in a grey street.
///
/// Every colour has a place on a colour wheel (``wheel(of:)``): its hue is the
/// direction, red at 0°, yellow at 60°, green at 120° and so on, and how
/// colourful it is the distance from the middle. A pixel keeps its colour in
/// full within `range` degrees of the picked hue, measured the short way round
/// so the reds on either side of 0° are close, and fades to grey over
/// `softness` degrees more. Greys have no hue: a pixel near the middle of the
/// wheel turns grey whatever its hue, and so does the whole picture for a grey
/// pick (``key(of:)``).
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the rest of the picture turns black and white), `color` (the colour kept,
/// as an ARGB integer: red by default), `range` (0–90: degrees to either side
/// of it that keep their colour in full) and `softness` (0–45: degrees more
/// over which colours fade to grey). `fadeInUs`, `fadeOutUs` and `durationUs`
/// fade its strength in and out.
final class ColorSplashVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.colorSplash"

  /// The colour kept unless the user picks another: a strong red.
  static let defaultColor: Int64 = 0xFFE0_242C

  private let intensity: Double
  private let fade: EffectFade
  private let key: [Double]
  private let range: Double
  private let softness: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    key = Self.key(of: Self.readColor(params, "color", fallback: Self.defaultColor))
    range = Self.readNumber(params, "range", fallback: 15, in: 0...90)
    softness = Self.readNumber(params, "softness", fallback: 10, in: 0...45)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in ColorSplashVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in ColorSplashVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity] + key + [range, softness] : nil
  }

  /// Where `rgb` (red, green and blue from 0 to 1) lies on the colour wheel:
  /// red along x, yellow at 60°, green at 120°, cyan at 180° and so on, 1 out
  /// for a pure hue and 0 for a grey.
  static func wheel(of rgb: [Double]) -> [Double] {
    [rgb[0] - 0.5 * (rgb[1] + rgb[2]), 0.8660254 * (rgb[1] - rgb[2])]
  }

  /// How much of a colour `distance` from the middle of the wheel has a hue:
  /// none below 0.04, all from 0.12, eased between, so noise in the greys of
  /// a video never matches.
  static func colorful(_ distance: Double) -> Double {
    let x = min(1, max(0, (distance - 0.04) / 0.08))
    return x * x * (3 - 2 * x)
  }

  /// The picked colour `rgb` as the kernel's key: the direction of its hue on
  /// the wheel, and how much of it has a hue (``colorful(_:)``). A grey has
  /// none, so it keeps no colour anywhere.
  static func key(of rgb: [Double]) -> [Double] {
    let place = wheel(of: rgb)
    let distance = (place[0] * place[0] + place[1] * place[1]).squareRoot()
    guard distance > 0 else { return [1, 0, 0] }
    return [place[0] / distance, place[1] / distance, colorful(distance)]
  }

  static let function = "divineColorSplash"

  /// `wheel` and `colorful` are ``wheel(of:)`` and ``colorful(_:)``. The turn
  /// between a pixel and the picked hue is the angle between their places on
  /// the wheel, the short way round; the 0.0001 keeps the angle of a grey,
  /// which `colorful` drops anyway, defined as on Android.
  static let source = """
    static float2 wheel(float3 c) {
      return float2(c.r - 0.5 * (c.g + c.b), 0.8660254 * (c.g - c.b));
    }

    static float ease(float x) {
      x = clamp(x, 0.0, 1.0);
      return x * x * (3.0 - 2.0 * x);
    }

    static float colorful(float2 w) {
      return ease((length(w) - 0.04) / 0.08);
    }

    kernel void divineColorSplash(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float uIntensity = u[3].x;
      float3 uKey = u[3].yzw;
      float uRange = u[4].x;
      float uSoftness = u[4].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float3 color = tap(frame, f, p);
      float2 w = wheel(color);
      float turn = abs(atan2(w.x * uKey.y - w.y * uKey.x, dot(w, uKey.xy) + 0.0001)) *
        57.29577951;
      // Softness 0 is a hard edge that still keeps the hues within Range,
      // the picked hue itself at Range 0.
      float soft = max(uSoftness, 0.01);
      float keep = ease((uRange + soft - turn) / soft) * colorful(w) * uKey.z;
      float grey = dot(color, float3(0.299, 0.587, 0.114));
      float3 splash = mix(float3(grey), color, keep);
      target.write(float4(mix(color, splash, uIntensity), 1.0), gid);
    }
    """
}
