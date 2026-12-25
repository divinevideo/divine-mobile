import Foundation
import divine_video_player
import pro_video_editor

/// Hologram: the picture as a translucent cyan-blue projection from a sci-fi
/// hologram emitter, with drifting scanlines, a slight colour offset, a soft
/// glow on its outlines, a band that rolls down through it and now and then a
/// flicker.
///
/// The brightness becomes the beam's colour over a dark blue, so dark parts
/// turn see-through. Red, green and blue each read the picture a little apart
/// sideways, which fringes its outlines, and the outlines, found where the
/// brightness changes, glow paler on top. Soft scanlines drift slowly upward.
///
/// The band and the flickers move with the time since the effect started,
/// counted around its window, `durationUs` (see
/// ``Hologram/clock(effectTimeUs:loopUs:flicker:)``): the band rolls through a
/// whole number of times and the flickers sit at the same places in each pass,
/// so an effect over the whole video loops without a jump.
///
/// It keeps its flicker and band gentle and slow (WCAG 2.3.1). The band
/// passes any one place at most once every ``Hologram/bandGapUs`` of a longer
/// window, or once a loop in a shorter one. A flicker dims the beam by at
/// most 3 %, jumps it sideways by at most 0.6 % of the shorter side and adds
/// interference stripes whose mean is zero, and flickers are at least
/// ``Hologram/flickerSlotUs`` apart, so even where the jump moves fine detail it
/// flickers at most twice a second. With a bright beam colour on a frame up
/// to 540 pixels on its shorter side, the scanlines are exactly 3 pixels
/// apart and the beam clips at full brightness, so the picture's mean
/// brightness can swing by about a tenth as they drift. That, and a loop
/// under a second, is left to the flash check every video goes through
/// before posting.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the picture turns into the hologram), `color` (the beam's colour, as an ARGB
/// integer: cyan-blue by default), `scanlines` (0–2: how dark the gaps between
/// the scanlines are, as a share of the default), `fringe` (0–2: how far the
/// colours part, as a share of the default) and `flicker` (0–2: how strongly
/// the band and the flickers show, as a share of the default; 0 holds the
/// hologram steady). `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength
/// in and out.
final class HologramVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.hologram"

  /// The beam's colour unless the user picks another, as an ARGB integer.
  private static let defaultColor: Int64 = 0xFF40_D0FF

  private let intensity: Double
  private let fade: EffectFade
  private let color: [Double]
  private let scanlines: Double
  private let fringe: Double
  private let flicker: Double
  private let loopUs: Int64

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    color = Self.readColor(params, "color", fallback: Self.defaultColor)
    scanlines = Self.readNumber(params, "scanlines", fallback: 1, in: 0...2)
    fringe = Self.readNumber(params, "fringe", fallback: 1, in: 0...2)
    flicker = Self.readNumber(params, "flicker", fallback: 1, in: 0...2)
    loopUs = (params[EffectFade.durationParam] as? NSNumber)?.int64Value ?? 0
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in HologramVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in HologramVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard intensity > 0 else { return nil }
    return [intensity] + color + [scanlines, fringe]
      + Hologram.clock(effectTimeUs: effectTimeUs, loopUs: loopUs, flicker: flicker)
  }

  static let function = "divineHologram"

  /// `s` is the frame's shorter side and `e` a pixel of a 540p frame, in
  /// pixels. The band is a bell 0.035 of the height wide either side of its
  /// centre, which shifts the beam sideways and brightens it. Each of red,
  /// green and blue reads the brightness `f` apart; the outlines are where it
  /// changes over `g` either way. The scanlines are 3 `e` apart and the
  /// interference stripes 8 `e`. The brightness is clamped before its power,
  /// which GLSL and Metal leave undefined for a negative base.
  static let source = """
    static float luma(float3 c) {
      return dot(c, float3(0.299, 0.587, 0.114));
    }

    kernel void divineHologram(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float3 uColor = float3(u[3].y, u[3].z, u[3].w);
      float uScanlines = u[4].x;
      float uFringe = u[4].y;
      float uScan = u[4].z;
      float2 uBand = float2(u[4].w, u[5].x);
      float uGain = u[5].y;
      float uJitter = u[5].z;
      float2 uStripes = float2(u[5].w, u[6].x);
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float e = max(1.0, s / 540.0);
      float d = (p.y / uSize.y - uBand.x) / 0.035;
      float band = uBand.y * exp(-d * d);
      float2 q = p + float2((uJitter + 0.02 * band) * s, 0.0);
      float2 f = float2(2.0 * e * uFringe, 0.0);
      float2 g = float2(4.0 * e, 0.0);
      float3 bright = float3(
        luma(tap(frame, f0, q + f)), luma(tap(frame, f0, q)), luma(tap(frame, f0, q - f)));
      float3 level = pow(clamp(bright, 0.0, 1.0), float3(0.8));
      float gx = luma(tap(frame, f0, q + g)) - luma(tap(frame, f0, q - g));
      float gy = luma(tap(frame, f0, q + g.yx)) - luma(tap(frame, f0, q - g.yx));
      float edge = smoothstep(0.04, 0.4, length(float2(gx, gy)));
      float lines = 0.5 + 0.5 * cos(6.2831853 * (p.y / (3.0 * e) + uScan));
      float scan = 1.0 - min(0.4 * uScanlines, 0.8) * lines;
      float stripes = 1.0 + uStripes.x * sin(6.2831853 * (p.y / (8.0 * e) + uStripes.y));
      float3 beam = uColor * (0.1 + level) + mix(uColor, float3(1.0), 0.5) * 0.5 * edge;
      float3 holo =
        float3(0.01, 0.03, 0.06) + beam * scan * stripes * uGain * (1.0 + 0.25 * band);
      target.write(float4(mix(tap(frame, f0, p), clamp(holo, 0.0, 1.0), uIntensity), 1.0), gid);
    }
    """
}

/// When the hologram's band rolls and when it flickers: shared by the export
/// and the editor preview. Mirrors the Kotlin `Hologram`.
enum Hologram {
  /// The loop of a hologram whose window is unknown: the longest video.
  static let defaultLoopUs: Int64 = 6_300_000

  /// How many scanlines drift past a point each second.
  static let scanlinesPerSecond = 2.0

  /// The least time between two passes of the band, unless the window is
  /// shorter: a whole number of passes fits into the window.
  static let bandGapUs: Int64 = 2_400_000

  /// The least time between two flickers: the window is cut into a whole
  /// number of slots at least this long, and a flicker can only start at the
  /// same point of each. A window shorter than one slot never flickers.
  static let flickerSlotUs: Int64 = 500_000

  /// How long a flicker lasts.
  static let flickerUs = 100_000.0

  /// How far into its slot a flicker starts, as a share of the slot.
  static let flickerStart = 0.35

  /// Which slots flicker, eight at a time, and how hard: 0 for none, and for
  /// the others the share of the strongest flicker, its sign the way the beam
  /// jumps sideways. Three in eight, so about one flicker every 1.3 s.
  static let flickers: [Double] = [0.9, 0, 0, -0.6, 0, 1.0, 0, 0]

  /// How far the strongest flicker dims the beam, at a `flicker` of 1.
  static let dip = 0.015

  /// How far the strongest flicker jumps the beam sideways, at a `flicker` of
  /// 1, as a share of the frame's shorter side.
  static let jitter = 0.003

  /// How strong the strongest flicker's interference stripes are, at a
  /// `flicker` of 1.
  static let stripes = 0.12

  /// The hologram `effectTimeUs` after the effect started, counted around a
  /// loop `loopUs` long, with its `flicker` at `flicker`: how far the
  /// scanlines have drifted, as a share of their spacing; where the band's
  /// centre is, as a share of the frame's height from the bottom (above the
  /// top before it rolls in, below the bottom after it rolls out); how
  /// strongly it shows; and, during a flicker, how bright the beam is, how far
  /// it jumps sideways as a share of the shorter side, and how strong its
  /// interference stripes are and where they lie, as a share of their
  /// spacing. Outside a flicker the beam is at full brightness, in place and
  /// without stripes.
  static func clock(effectTimeUs: Int64, loopUs: Int64, flicker: Double) -> [Double] {
    let loop = loopUs > 0 ? loopUs : defaultLoopUs
    let share = fract(Double(effectTimeUs) / Double(loop))
    let scanlines = max(1, (Double(loop) * scanlinesPerSecond / 1_000_000).rounded())
    let bands = Double(max(1, loop / bandGapUs))
    let scan = fract(share * scanlines)
    let band = 1.15 - 1.3 * fract(share * bands)
    var gain = 1.0
    var jump = 0.0
    var stripes = 0.0
    var phase = 0.0
    let slots = loop / flickerSlotUs
    if slots > 0 {
      let slotUs = Double(loop) / Double(slots)
      let at = share * Double(loop)
      let slot = min(Int64((at / slotUs).rounded(.down)), slots - 1)
      let into = at - Double(slot) * slotUs - flickerStart * slotUs
      let strength = flickers[Int(slot % Int64(flickers.count))]
      if strength != 0 && into >= 0 && into < flickerUs {
        gain = 1 - dip * flicker * abs(strength)
        jump = jitter * flicker * strength
        stripes = Self.stripes * flicker * abs(strength)
        phase = fract(0.618 * Double(slot))
      }
    }
    return [scan, band, flicker, gain, jump, stripes, phase]
  }

  private static func fract(_ x: Double) -> Double { x - x.rounded(.down) }
}
