import CoreImage
import Foundation
import divine_video_player
import pro_video_editor

/// Camcorder: the picture as a home video camera recorded it, with a blinking
/// REC in the top left corner and the date stamped in the bottom right one.
///
/// The picture goes slightly soft, its colour smears sideways and turns a
/// little too rich and warm, the blacks lift, fine grain moves over it and the
/// corners darken. The grain changes 24 times a second, stepping through
/// ``noisePatterns`` patterns, as night vision's does. The REC's red dot is
/// lit for half a second and off for the next, once a second; both move with
/// the time since the effect started, so they are the same in the preview and
/// in the export.
///
/// The REC and the date are drawn from the glyph atlas in the Flutter assets,
/// which `tools/generate_date_stamp_glyphs.dart` writes: nineteen cells of
/// 12×16 texels side by side, `0123456789./-RECAM:`, each a 5×7 dot character two
/// texels to a dot, red the character and green its outline, a texel wide. It is uploaded as a second texture and read at its texel centres,
/// blended across a frame pixel at their edges, as the Android
/// `CamcorderVideoEffect` and the picker tile's `shaders/camcorder.frag` read
/// it, so the characters stay blocky at any size. They are dark-outlined, so
/// they read on any picture, and show in full from a quarter of the intensity.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the picture turns into home video), `grain` (0–3: how much grain the tape
/// adds, as a share of the default), `rec` (`false` to leave the REC out),
/// `color` (the REC's and the date's colour, as an ARGB integer: off-white by
/// default) and `stamp` (the glyphs the date stamp writes, as the Dart editor
/// writes its day: none to leave it out).
/// `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
final class CamcorderVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.camcorder"

  /// The glyph atlas in the Flutter assets.
  static let asset = "assets/effects/date_stamp_glyphs.png"

  /// How many grain patterns the effect steps through, 24 a second.
  static let noisePatterns: Int64 = 64

  /// How long the REC's dot stays lit, and then off.
  static let blinkUs: Int64 = 500_000

  /// How many glyphs the atlas holds.
  static let glyphCount = 19

  /// How many glyphs of a date stamp the kernel draws.
  static let slots = 12

  private let intensity: Double
  private let fade: EffectFade
  private let grain: Double
  private let rec: Double
  private let color: [Double]
  private let stamp: [Double]
  private let length: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    grain = Self.readNumber(params, "grain", fallback: 1, in: 0...3)
    rec = (params["rec"] as? Bool) == false ? 0 : 1
    color = Self.readColor(params, "color", fallback: 0xFFF2_F2F2)
    stamp = Self.readStamp(params)
    length = Double(stamp.filter { $0 >= 0 }.count)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in CamcorderVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in CamcorderVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  /// Which grain pattern shows `effectTimeUs` after the effect started.
  static func noiseFrame(effectTimeUs: Int64) -> Double {
    Double(max(0, effectTimeUs) * 24 / 1_000_000 % noisePatterns)
  }

  /// Whether the REC's dot is lit `effectTimeUs` after the effect started.
  static func isLit(effectTimeUs: Int64) -> Bool {
    max(0, effectTimeUs) / blinkUs % 2 == 0
  }

  /// The date stamp's glyphs from `stamp`, ``slots`` of them, -1 after the
  /// last; a stamp with a glyph the atlas does not hold, or too many, is left
  /// out whole rather than drawn garbled.
  static func readStamp(_ params: [String: Any]) -> [Double] {
    var slots = [Double](repeating: -1, count: Self.slots)
    guard let values = params["stamp"] as? [Any] else { return slots }
    let glyphs = values.map { ($0 as? NSNumber)?.intValue }
    guard glyphs.count <= Self.slots,
      glyphs.allSatisfy({ $0 != nil && $0! >= 0 && $0! < glyphCount })
    else { return slots }
    for (slot, glyph) in glyphs.enumerated() { slots[slot] = Double(glyph!) }
    return slots
  }

  /// Leaves the frame as it is when the app does not carry the atlas.
  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0, Self.glyphs() != nil else { return nil }
    let lit: Double = Self.isLit(effectTimeUs: effectTimeUs) ? 1 : 0
    return [intensity, Self.noiseFrame(effectTimeUs: effectTimeUs), grain, rec]
      + [lit, length, 0, 0] + color + [0] + stamp
  }

  override func textures() -> [CIImage] {
    Self.glyphs().map { [$0] } ?? []
  }

  private static let lock = NSLock()
  private static var cached: CIImage?

  /// The glyph atlas, read on first use, or `nil` when the app does not
  /// carry it. The security cam draws its text from it too.
  static func glyphs() -> CIImage? {
    lock.lock()
    defer { lock.unlock() }
    if let cached { return cached }
    guard let image = assetImage(asset) else { return nil }
    cached = image
    return image
  }

  static let function = "divineCamcorder"

  /// `s` is the frame's shorter side, `e` a grain cell, `u` one texel of the
  /// atlas and `m` the stamp's margin, all in pixels. The kernel reads the
  /// atlas top row first, the glyphs' top. A glyph's slot picks its component
  /// of the stamp's three vectors by comparison, as Android's does.
  static let source = """
    constant float kGlyphs = 19.0;
    constant float kCellWidth = 12.0;
    constant float kCellHeight = 16.0;

    static float luma(float3 c) {
      return dot(c, float3(0.299, 0.587, 0.114));
    }

    static float grain(float2 q) {
      return fract(52.9829189 * fract(dot(q, float2(0.06711056, 0.00583715))));
    }

    static float stampGlyph(constant float4 *u, float slot) {
      float4 four = slot < 4.0 ? u[6] : (slot < 8.0 ? u[7] : u[8]);
      float k = slot - 4.0 * floor(slot / 4.0);
      return k < 1.0 ? four.x : (k < 2.0 ? four.y : (k < 3.0 ? four.z : four.w));
    }

    static float2 line(
      texture2d<float, access::sample> glyphs, constant float4 *u, float2 p, float2 o,
      float unit, float count, float rec
    ) {
      float2 t = (p - o) / unit;
      float slot = clamp(floor(t.x / kCellWidth), 0.0, max(count - 1.0, 0.0));
      float glyph = rec > 0.5 ? 13.0 + slot : stampGlyph(u, slot);
      float2 cell = float2(t.x - slot * kCellWidth, kCellHeight - t.y);
      float2 texel = floor(cell) + 0.5 + clamp((fract(cell) - 0.5) * unit, -0.5, 0.5);
      texel = clamp(texel, float2(0.5), float2(kCellWidth, kCellHeight) - 0.5);
      float2 atlas = float2(kGlyphs * kCellWidth, kCellHeight);
      float2 ink = glyphs.sample(linearClamp, (float2(glyph * kCellWidth, 0.0) + texel) / atlas).rg;
      float inside = step(0.0, t.x) * step(t.x, count * kCellWidth) * step(0.0, t.y) *
        step(t.y, kCellHeight) * step(0.0, glyph);
      return ink * inside;
    }

    kernel void divineCamcorder(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> glyphs [[texture(2)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float uNoiseFrame = u[3].y;
      float uGrain = u[3].z;
      float uRec = u[3].w;
      float uBlink = u[4].x;
      float uLength = u[4].y;
      float3 uColor = u[5].xyz;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float e = max(1.0, s / 540.0);
      float3 color = tap(frame, f, p);
      float3 soft = 0.4 * color + 0.15 * (tap(frame, f, p + float2(1.5 * e, 0.0)) +
        tap(frame, f, p - float2(1.5 * e, 0.0)) + tap(frame, f, p + float2(0.0, 1.5 * e)) +
        tap(frame, f, p - float2(0.0, 1.5 * e)));
      float3 smear = 0.5 * (tap(frame, f, p + float2(5.0 * e, 0.0)) + tap(frame, f, p - float2(5.0 * e, 0.0)));
      float3 bleed = 0.5 * (soft + smear);
      float3 video = bleed + (luma(soft) - luma(bleed));
      video = mix(float3(luma(video)), video, 1.25) * float3(1.05, 1.0, 0.92);
      float noise = grain(floor(p / e) + uNoiseFrame * float2(37.0, 17.0)) - 0.5;
      float corner = length(p / uSize - 0.5);
      video = (0.03 + 0.94 * video + 0.08 * uGrain * noise) * (1.0 - 0.3 * smoothstep(0.45, 0.85, corner));
      float3 look = mix(color, clamp(video, 0.0, 1.0), uIntensity);
      float unit = s / 400.0;
      float m = 24.0 * unit;
      float a = min(1.0, 4.0 * uIntensity);
      float2 rec = uRec * line(glyphs, u, p, float2(m + 16.0 * unit, uSize.y - m - kCellHeight * unit), unit, 3.0, 1.0);
      float2 date = line(glyphs, u, p, float2(uSize.x - m - uLength * kCellWidth * unit, m), unit, uLength, 0.0);
      float d = length(p - float2(m + 7.0 * unit, uSize.y - m - 8.0 * unit));
      float lit = uRec * uBlink;
      float spot = lit * clamp(6.0 * unit - d + 0.5, 0.0, 1.0);
      float ring = lit * clamp(7.0 * unit - d + 0.5, 0.0, 1.0);
      float3 drawn = mix(look, float3(0.0), 0.75 * a * max(ring, max(rec.y, date.y)));
      drawn = mix(drawn, float3(0.9, 0.1, 0.08), a * spot);
      drawn = mix(drawn, uColor, a * max(rec.x, date.x));
      target.write(float4(drawn, 1.0), gid);
    }
    """
}
