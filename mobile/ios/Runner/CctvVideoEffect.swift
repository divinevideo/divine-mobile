import CoreImage
import Foundation
import divine_video_player
import pro_video_editor

/// Security cam: the picture as a surveillance camera records it, with CAM 01
/// in the bottom left corner and a running timestamp in the top left one.
///
/// The picture bulges slightly, as through a wide lens, loses its colour to a
/// grey that turns faintly green with `tint`, flattens, picks up sensor noise
/// and darkens towards the corners. The noise changes 24 times a second,
/// stepping through the camcorder's patterns, as its grain does. The timestamp
/// writes the day, then the time of day on a 24-hour clock, which runs on
/// with the time since the effect started, so it reads the same in the
/// preview and in the export.
///
/// The text is drawn from the camcorder's glyph atlas in the Flutter assets
/// (see ``CamcorderVideoEffect``), whose `A`, `M` and `:` it adds to: blocky
/// characters with a dark outline, which read on any picture and show in full
/// from a quarter of the intensity.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// far the picture turns into surveillance footage), `tint` (0–1: how green
/// the grey turns), `grain` (0–3: how much noise the sensor adds, as a share of
/// the default), `stamp` (the glyphs of the day the timestamp writes, as the
/// Dart editor writes it: none for a timestamp without a day) and `time` (the
/// time of day the clock starts at, in seconds since midnight: none to leave
/// the timestamp out). `fadeInUs`, `fadeOutUs` and `durationUs` fade its
/// strength in and out.
final class CctvVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.cctv"

  /// How many glyphs of the timestamp the kernel draws.
  static let slots = 20

  /// The longest day the timestamp writes, leaving room for the clock.
  static let maxDate = slots - 9

  /// How many seconds a day has.
  static let secondsPerDay: Int64 = 86_400

  /// The glyph of `:` in the atlas.
  static let colon = 18.0

  /// A slot that holds a space: drawn as nothing, but counted.
  static let space = -1.0

  /// A slot past the end of the timestamp.
  static let empty = -2.0

  private let intensity: Double
  private let fade: EffectFade
  private let grain: Double
  private let tint: Double
  private let date: [Int]
  private let time: Int64?

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    grain = Self.readNumber(params, "grain", fallback: 1, in: 0...3)
    tint = Self.readNumber(params, "tint", fallback: 0.35, in: 0...1)
    date = Self.readDate(params)
    time = Self.readTime(params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in CctvVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in CctvVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  /// The glyphs of the day from `stamp`, or none when it has none, a glyph
  /// the atlas does not hold, or more than ``maxDate``.
  static func readDate(_ params: [String: Any]) -> [Int] {
    guard let values = params["stamp"] as? [Any] else { return [] }
    let glyphs = values.map { ($0 as? NSNumber)?.intValue }
    guard glyphs.count <= maxDate,
      glyphs.allSatisfy({ $0 != nil && $0! >= 0 && $0! < CamcorderVideoEffect.glyphCount })
    else { return [] }
    return glyphs.map { $0! }
  }

  /// The time of day the clock starts at, from `time`, or `nil` for none.
  static func readTime(_ params: [String: Any]) -> Int64? {
    guard let time = (params["time"] as? NSNumber)?.int64Value, time >= 0, time < secondsPerDay
    else { return nil }
    return time
  }

  /// The timestamp's glyphs `effectTimeUs` after the effect started, in
  /// ``slots`` slots: `date`, a space and the clock as `hh:mm:ss`, started at
  /// `time` and run on by whole seconds; then ``empty``. Without a `time`
  /// there is no timestamp at all, and without a `date` the clock stands
  /// alone.
  static func line(date: [Int], time: Int64?, effectTimeUs: Int64) -> [Double] {
    var slots = [Double](repeating: empty, count: Self.slots)
    guard let time else { return slots }
    var slot = 0
    for glyph in date {
      slots[slot] = Double(glyph)
      slot += 1
    }
    if !date.isEmpty {
      slots[slot] = space
      slot += 1
    }
    let second = (time + max(0, effectTimeUs) / 1_000_000) % secondsPerDay
    for (part, value) in [second / 3600, second / 60 % 60, second % 60].enumerated() {
      if part > 0 {
        slots[slot] = colon
        slot += 1
      }
      slots[slot] = Double(value / 10)
      slots[slot + 1] = Double(value % 10)
      slot += 2
    }
    return slots
  }

  /// Leaves the frame as it is when the app does not carry the atlas.
  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0, CamcorderVideoEffect.glyphs() != nil else { return nil }
    let line = Self.line(date: date, time: time, effectTimeUs: effectTimeUs)
    let length = Double(line.filter { $0 != Self.empty }.count)
    return [
      intensity, CamcorderVideoEffect.noiseFrame(effectTimeUs: effectTimeUs), grain, tint,
    ] + [length, 0, 0, 0] + line
  }

  override func textures() -> [CIImage] {
    CamcorderVideoEffect.glyphs().map { [$0] } ?? []
  }

  static let function = "divineCctv"

  /// `s` is the frame's shorter side, `e` a noise cell, `unit` one texel of
  /// the atlas and `m` the text's margin, all in pixels. The picture is read
  /// at `q`, pulled towards the middle the more the nearer to it, which
  /// bulges it while its corners stay put. Text is drawn as the camcorder's
  /// is; a slot of -1 is a space, and the CAM 01 line picks its fixed glyphs
  /// by comparison, as the timestamp's slots are picked from its five vectors.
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
      float4 four = slot < 4.0 ? u[5] : (slot < 8.0 ? u[6] : (slot < 12.0 ? u[7] :
        (slot < 16.0 ? u[8] : u[9])));
      float k = slot - 4.0 * floor(slot / 4.0);
      return k < 1.0 ? four.x : (k < 2.0 ? four.y : (k < 3.0 ? four.z : four.w));
    }

    static float camGlyph(float slot) {
      return slot < 1.0 ? 15.0 : (slot < 2.0 ? 16.0 : (slot < 3.0 ? 17.0 :
        (slot < 4.0 ? -1.0 : (slot < 5.0 ? 0.0 : 1.0))));
    }

    static float2 line(
      texture2d<float, access::sample> glyphs, constant float4 *u, float2 p, float2 o,
      float unit, float count, float cam
    ) {
      float2 t = (p - o) / unit;
      float slot = clamp(floor(t.x / kCellWidth), 0.0, max(count - 1.0, 0.0));
      float glyph = cam > 0.5 ? camGlyph(slot) : stampGlyph(u, slot);
      float2 cell = float2(t.x - slot * kCellWidth, kCellHeight - t.y);
      float2 texel = floor(cell) + 0.5 + clamp((fract(cell) - 0.5) * unit, -0.5, 0.5);
      texel = clamp(texel, float2(0.5), float2(kCellWidth, kCellHeight) - 0.5);
      float2 atlas = float2(kGlyphs * kCellWidth, kCellHeight);
      float2 ink = glyphs.sample(linearClamp, (float2(max(glyph, 0.0) * kCellWidth, 0.0) + texel) / atlas).rg;
      float inside = step(0.0, t.x) * step(t.x, count * kCellWidth) * step(0.0, t.y) *
        step(t.y, kCellHeight) * step(0.0, glyph);
      return ink * inside;
    }

    kernel void divineCctv(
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
      float uTint = u[3].w;
      float uLength = u[4].x;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float e = max(1.0, s / 540.0);
      float2 centre = 0.5 * uSize;
      float2 r = (p - centre) / (0.5 * length(uSize));
      float k = 0.12 * uIntensity;
      float2 q = centre + (p - centre) * (1.0 + k * dot(r, r)) / (1.0 + k);
      float3 color = tap(frame, f, q);
      float3 soft = 0.5 * color + 0.125 * (tap(frame, f, q + float2(e, 0.0)) + tap(frame, f, q - float2(e, 0.0)) +
        tap(frame, f, q + float2(0.0, e)) + tap(frame, f, q - float2(0.0, e)));
      float grey = 0.05 + 0.88 * clamp(1.15 * (luma(soft) - 0.5) + 0.5, 0.0, 1.0);
      float noise = grain(floor(p / e) + uNoiseFrame * float2(37.0, 17.0)) - 0.5;
      float corner = length(p / uSize - 0.5);
      grey = (grey + 0.1 * uGrain * noise) * (1.0 - 0.35 * smoothstep(0.4, 0.85, corner));
      float3 cctv = clamp(grey * mix(float3(1.0), float3(0.8, 1.04, 0.82), uTint), 0.0, 1.0);
      float3 look = mix(color, cctv, uIntensity);
      float unit = s / 480.0;
      float m = 20.0 * unit;
      float a = min(1.0, 4.0 * uIntensity);
      float2 stamp = line(glyphs, u, p, float2(m, uSize.y - m - kCellHeight * unit), unit, uLength, 0.0);
      float2 cam = line(glyphs, u, p, float2(m, m), unit, 6.0, 1.0);
      float3 drawn = mix(look, float3(0.0), 0.75 * a * max(stamp.y, cam.y));
      drawn = mix(drawn, float3(0.94), a * max(stamp.x, cam.x));
      target.write(float4(drawn, 1.0), gid);
    }
    """
}
