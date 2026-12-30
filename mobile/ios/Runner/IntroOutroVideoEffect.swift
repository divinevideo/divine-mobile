import Foundation
import divine_video_player
import pro_video_editor

/// An intro or an outro in one of its ``Style``s: an intro reveals the picture
/// over the effect's window, an outro covers it, always all the way. The fade
/// goes to a colour from black to white, the circle closes on the middle in a
/// shape with a hard to soft edge, black bars close over one to eight bands,
/// red stage curtains with three to twelve folds draw in from the sides, the
/// focus blurs the picture slightly to heavily, the TV switches it off into a
/// glowing line and a dot with a thin to wide glow, the countdown is a film
/// leader counting 3, 2, 1, clean to worn, the glitch breaks it into black
/// blocks, square to thin slices, the pixelate breaks it into fine to coarse
/// pixels, the shutter spins five to twelve dark blades shut on it, like a
/// camera's aperture, the blinds turn six to twenty dark slats shut over it,
/// the top ones first, the eyes fall shut on it like a waking or tired
/// sleeper's, with one more blink on the way and a slight to heavy blur, the
/// ink leaves one to seven shrinking blots of it on white paper, the zipper
/// closes denim over it with fine to chunky teeth, the burn eats it like paper,
/// with a thin to wide glow, where its intro burns a blank sheet off it, the fog
/// mists it over like a cold window, thinly to densely, where its intro wipes it
/// free with a hand, the wiper lets it snow shut in small to large flakes, where
/// its intro wipes the snow off a windshield in one to three passes, the scratch
/// card hides it under silver, which its intro scratches off with a coin in nine
/// fine to four broad strokes, the balloons rise in front of it as a wall, small
/// to large, where its intro lets them rise off it, the clouds close over it,
/// small to large, where its intro lets them drift apart, and the rose petals
/// blow in and lie down on it, small to large, where its intro lets the wind
/// carry them off.
///
/// Each style has an intro id, and all but the countdown an outro id. The
/// kernel knows how far the picture is covered and how far a moving curtain's
/// or the blinds' bottom trails behind its top, which ``IntroOutroProgress``
/// works out from the time since the effect started, the structure of the
/// look, how far through its window the effect is, the seconds since it
/// started, and the shape the circle opens and closes in.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: the
/// structure of the look, which the editor's slider sets), `durationUs` (how
/// long the window lasts, so the intro is open and the outro closed right
/// where it ends) and, for the circle, `iris` (0 circle, 1 heart, 2 star,
/// 3 triangle, 4 diamond, 5 hexagon; a circle when it is missing).
final class IntroOutroVideoEffect: ShaderVideoEffect {
  /// The looks; the raw value is what the kernel branches on.
  enum Style: Double, CaseIterable {
    case fade = 0
    case circle = 1
    case cinema = 2
    case curtain = 3
    case focus = 4
    case tv = 5
    case countdown = 6
    case glitch = 7
    case pixelate = 8
    case shutter = 9
    case blinds = 10
    case eyes = 11
    case ink = 12
    case zipper = 13
    case burn = 14
    case fog = 15
    case wiper = 16
    case scratchCard = 17
    case balloons = 18
    case clouds = 19
    case petals = 20

    /// The id the Dart `CustomVideoEffect` names for the intro.
    var introId: String {
      switch self {
      case .fade: return "divine.introFade"
      case .circle: return "divine.introCircle"
      case .cinema: return "divine.introCinema"
      case .curtain: return "divine.introCurtain"
      case .focus: return "divine.introFocus"
      case .tv: return "divine.introTv"
      case .countdown: return "divine.introCountdown"
      case .glitch: return "divine.introGlitch"
      case .pixelate: return "divine.introPixelate"
      case .shutter: return "divine.introShutter"
      case .blinds: return "divine.introBlinds"
      case .eyes: return "divine.introEyes"
      case .ink: return "divine.introInk"
      case .zipper: return "divine.introZipper"
      case .burn: return "divine.introBurn"
      case .fog: return "divine.introFog"
      case .wiper: return "divine.introWiper"
      case .scratchCard: return "divine.introScratchCard"
      case .balloons: return "divine.introBalloons"
      case .clouds: return "divine.introClouds"
      case .petals: return "divine.introPetals"
      }
    }

    /// The id the Dart `CustomVideoEffect` names for the outro, or `nil` for
    /// a style that is an intro only.
    var outroId: String? {
      switch self {
      case .fade: return "divine.outroFade"
      case .circle: return "divine.outroCircle"
      case .cinema: return "divine.outroCinema"
      case .curtain: return "divine.outroCurtain"
      case .focus: return "divine.outroFocus"
      case .tv: return "divine.outroTv"
      case .countdown: return nil
      case .glitch: return "divine.outroGlitch"
      case .pixelate: return "divine.outroPixelate"
      case .shutter: return "divine.outroShutter"
      case .blinds: return "divine.outroBlinds"
      case .eyes: return "divine.outroEyes"
      case .ink: return "divine.outroInk"
      case .zipper: return "divine.outroZipper"
      case .burn: return "divine.outroBurn"
      case .fog: return "divine.outroFog"
      case .wiper: return "divine.outroWiper"
      case .scratchCard: return "divine.outroScratchCard"
      case .balloons: return "divine.outroBalloons"
      case .clouds: return "divine.outroClouds"
      case .petals: return "divine.outroPetals"
      }
    }

    /// How long a new one's window lasts.
    var defaultDurationUs: Int64 {
      self == .countdown
        ? IntroOutroProgress.countdownDurationUs : IntroOutroProgress.defaultDurationUs
    }
  }

  private let style: Style
  private let ending: Bool
  private let shape: Double
  private let iris: Double
  private let durationUs: Int64

  init(style: Style, ending: Bool, params: [String: Any]) {
    self.style = style
    self.ending = ending
    shape = Self.readIntensity(params)
    iris = Self.readIris(params)
    let duration = (params["durationUs"] as? NSNumber)?.int64Value ?? 0
    durationUs = duration > 0 ? duration : style.defaultDurationUs
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers each style's intro, and its outro if it has one, for exports and
  /// for the editor preview, and compiles the shader ahead of the first frame.
  static func register() {
    for style in Style.allCases {
      var ids = [(style.introId, false)]
      if let outroId = style.outroId { ids.append((outroId, true)) }
      for (id, ending) in ids {
        CustomVideoEffects.register(id) { params in
          IntroOutroVideoEffect(style: style, ending: ending, params: params)
        }
        VideoFrameEffects.register(id) { params in
          IntroOutroVideoEffect(style: style, ending: ending, params: params)
        }
      }
    }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  /// The shape the circle opens and closes in, from `iris`: a whole number
  /// from 0 (circle) to 5 (hexagon), a circle when it is missing, as the Dart
  /// effect settings catalog stores it.
  static func readIris(_ params: [String: Any]) -> Double {
    readNumber(params, "iris", fallback: 0, in: 0...5).rounded()
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let amount = IntroOutroProgress.amount(
      ending: ending, durationUs: durationUs, effectTimeUs: effectTimeUs)
    guard amount > 0 else { return nil }
    let swing = IntroOutroProgress.swing(
      ending: ending, durationUs: durationUs, effectTimeUs: effectTimeUs)
    let progress = IntroOutroProgress.progress(durationUs: durationUs, effectTimeUs: effectTimeUs)
    let seconds = IntroOutroProgress.seconds(durationUs: durationUs, effectTimeUs: effectTimeUs)
    return [amount, shape, style.rawValue, swing, progress, seconds, iris]
  }

  static let function = "divineIntroOutro"

  /// `s` is the frame's shorter side. The kernel is `shaders/intro_outro.frag`
  /// line for line, which describes how each look is drawn.
  static let source = """
    static float hash1(float2 p) {
      float3 q = fract(float3(p.xyx) * 0.1031);
      q += dot(q, q.yzx + 3.33);
      return fract((q.x + q.y) * q.z);
    }

    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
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

    // Signed distance to a box of half-size b around the origin.
    static float box(float2 p, float2 b) {
      float2 q = abs(p) - b;
      return length(max(q, float2(0.0))) + min(max(q.x, q.y), 0.0);
    }

    // Signed distance to a heart with its tip at the origin, one unit tall.
    static float heart(float2 p) {
      p.x = abs(p.x);
      if (p.y + p.x > 1.0) {
        return length(p - float2(0.25, 0.75)) - 0.353553;
      }
      float2 a = p - float2(0.0, 1.0);
      float2 b = p - 0.5 * max(p.x + p.y, 0.0);
      return sqrt(min(dot(a, a), dot(b, b))) * sign(p.x - p.y);
    }

    // Signed distance to a five-pointed star around the origin, a point up, with
    // its points 1 out and its inner corners 0.455 of the way there, as the mask
    // editor's star.
    static float star(float2 p) {
      float2 k1 = float2(0.809017, -0.587785);
      float2 k2 = float2(-0.809017, -0.587785);
      p.x = abs(p.x);
      p -= 2.0 * max(dot(k1, p), 0.0) * k1;
      p -= 2.0 * max(dot(k2, p), 0.0) * k2;
      p.x = abs(p.x);
      p.y -= 1.0;
      float2 ba = 0.455 * float2(-k1.y, k1.x) - float2(0.0, 1.0);
      float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, 1.0);
      return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
    }

    // Signed distance to an equilateral triangle around its middle, a corner up,
    // with sides 2 long.
    static float triangle(float2 p) {
      p.x = abs(p.x) - 1.0;
      p.y = p.y + 0.57735027;
      if (p.x + 1.7320508 * p.y > 0.0) {
        p = float2(p.x - 1.7320508 * p.y, -1.7320508 * p.x - p.y) / 2.0;
      }
      p.x -= clamp(p.x, -2.0, 0.0);
      return -length(p) * sign(p.y);
    }

    // Signed distance to a regular hexagon around the origin, a corner up, its
    // sides 1 from the middle.
    static float hexagon(float2 p) {
      float2 k = float2(-0.8660254, 0.5);
      p = abs(p.yx);
      p -= 2.0 * min(dot(k, p), 0.0) * k;
      p -= float2(clamp(p.x, -0.57735027, 0.57735027), 1.0);
      return length(p) * sign(p.y);
    }

    // Signed distance to the shape `iris` the circle look opens and closes in,
    // around the origin, a unit or so across.
    static float irisShape(float2 q, float iris) {
      if (iris < 0.5) return length(q) - 1.0;
      if (iris < 1.5) return heart(q + float2(0.0, 0.55));
      if (iris < 2.5) return star(q);
      if (iris < 3.5) return triangle(q);
      if (iris < 4.5) return box(float2(q.x + q.y, q.y - q.x) * 0.70710678, float2(0.70710678));
      return hexagon(q);
    }

    // Distance to the segment from a to b.
    static float segment(float2 p, float2 a, float2 b) {
      float2 pa = p - a;
      float2 ba = b - a;
      float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
      return length(pa - ba * h);
    }

    // Distance to an arc of radius r around o, centred on the direction whose
    // cosine and sine are m, reaching as far to either side as the angle whose
    // sine and cosine are e.
    static float arc(float2 p, float2 o, float r, float2 m, float2 e) {
      float2 q = p - o;
      q = float2(abs(q.x * m.y - q.y * m.x), q.x * m.x + q.y * m.y);
      return e.y * q.x > e.x * q.y ? length(q - e * r) : abs(length(q) - r);
    }

    // Signed distance to the digit n, 1 to 3, one unit tall around the origin,
    // drawn in strokes 0.15 wide.
    static float digit(float2 p, float n) {
      float d;
      if (n < 1.5) {
        d = min(
          min(segment(p, float2(0.04, -0.425), float2(0.04, 0.425)),
              segment(p, float2(0.04, 0.425), float2(-0.14, 0.27))),
          segment(p, float2(-0.16, -0.425), float2(0.24, -0.425)));
      } else if (n < 2.5) {
        d = min(
          min(arc(p, float2(0.0, 0.2), 0.225, float2(0.4617486, 0.8870108), float2(0.9990482, -0.0436194)),
              segment(p, float2(0.19485571, 0.0875), float2(-0.22, -0.425))),
          segment(p, float2(-0.22, -0.425), float2(0.24, -0.425)));
      } else {
        d = min(
          min(arc(p, float2(-0.01, 0.235), 0.19, float2(0.8660254, 0.5), float2(0.8660254, -0.5)),
              arc(p, float2(0.0, -0.195), 0.23, float2(0.8660254, -0.5), float2(0.8660254, -0.5))),
          segment(p, float2(-0.07, 0.04), float2(0.0, 0.04)));
      }
      return d - 0.075;
    }

    // A shutter blade laid over `under` at `d` from the middle: a dark plate whose
    // straight edge lies `a` from the middle, square to `n`, under the blade whose
    // edge is square to `above`. `dim` darkens it towards the frame's edge.
    static float3 shutterBlade(float3 under, float2 d, float a, float2 n, float2 above, float s, float dim) {
      float depth = dot(d, n) - a;
      float gap = max(a - dot(d, above), 0.0);
      float lit = dot(n, float2(-0.6, 0.8));
      float glint = 0.5 - 0.5 * lit;
      float tone = (0.085 + 0.055 * lit) * dim;
      float edge = clamp(max(1.0, 0.004 * s) + 0.5 - depth, 0.0, 1.0) + 0.3 * exp(-max(depth, 0.0) / (0.012 * s));
      float3 plate = mix(tone * float3(0.92, 0.95, 1.0), float3(0.86, 0.88, 0.92), min(edge * (0.15 + 0.85 * glint * glint), 1.0));
      plate *= 1.0 - 0.6 * exp(-gap / (0.03 * s));
      return mix(under, plate, clamp(depth + 0.5, 0.0, 1.0));
    }

    // How far slat `i` of the blinds' `count`, counted from the top, is closed
    // when they are closed by `k`, the lower slats trailing behind the top one by
    // `swing`; 0 above the top slat and below the bottom one, where there is none.
    static float blindsClosed(float i, float count, float k, float swing) {
      if (i < 0.0 || i > count - 1.0) return 0.0;
      return clamp(k - 0.3 * swing * i / (count - 1.0), 0.0, 1.0);
    }

    // A slat of the blinds laid over `under`, closed by `closed`, as far either
    // side of its middle as `extent`, for the pixel `y` above its middle: a dark
    // strip lit from above, lighter towards its upper edge, which catches the
    // light as it turns, and darker along its lower one. `dim` darkens it towards
    // the sides of the frame.
    static float3 blindsSlat(float3 under, float y, float extent, float closed, float s, float dim) {
      float cover = clamp(min(y + 0.5, extent) - max(y - 0.5, -extent), 0.0, 1.0);
      float v = clamp(y / max(extent, 0.001), -1.0, 1.0);
      float angle = 1.5707963 * (1.0 - closed) + 0.5 * v;
      float lit = max(0.6 * sin(angle) + 0.8 * cos(angle), 0.0);
      float line = max(1.0, 0.003 * s);
      float top = max(extent - y, 0.0);
      float bottom = max(y + extent, 0.0);
      float glint = (clamp(line + 0.5 - top, 0.0, 1.0) + 0.25 * exp(-top / (0.01 * s))) * clamp(extent / (3.0 * line), 0.0, 1.0);
      float3 slat = float3(0.92, 0.95, 1.0) * (0.06 + 0.16 * lit * lit) * dim;
      slat = mix(slat, float3(0.6, 0.62, 0.66) * dim, min(glint * (0.35 + 0.45 * (1.0 - closed)), 1.0));
      slat *= 1.0 - 0.5 * clamp(line + 0.5 - bottom, 0.0, 1.0);
      return mix(under, slat, cover);
    }

    // How high the snow on the windshield lies at `x`, 0 to 1.
    static float snowHeight(float2 x) {
      float2 a = float2(0.8 * x.x + 0.6 * x.y, 0.8 * x.y - 0.6 * x.x);
      float2 b = float2(0.28 * x.x + 0.96 * x.y, 0.28 * x.y - 0.96 * x.x);
      return 0.55 * noise(3.1 * a) + 0.32 * noise(7.3 * b + 4.0) + 0.13 * noise(17.0 * a + 8.0);
    }

    kernel void divineIntroOutro(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float k = u[3].x;
      float shape = u[3].y;
      float style = u[3].z;
      float swing = u[3].w;
      float progress = u[4].x;
      float time = u[4].y;
      float iris = u[4].z;
      float2 p = pixelOf(u, gid, target.get_height());
      if (k <= 0.0) {
        target.write(float4(tap(frame, f, p), 1.0), gid);
        return;
      }
      float2 c = 0.5 * f.size;
      float s = min(f.size.x, f.size.y);
      float3 color;
      if (style < 0.5) {
        color = mix(tap(frame, f, p), float3(shape), k);
      } else if (style < 1.5) {
        float soft = 1.0 + 0.3 * s * shape;
        float inner = -irisShape(float2(0.0), iris);
        float reach = (length(c) + soft) / inner;
        float r = reach - (reach + soft) * k;
        float size = max(r, 0.001);
        float d = size * irisShape((p - c) / size, iris) - min(r, 0.0);
        color = tap(frame, f, p) * smoothstep(-0.5 * soft, 0.5 * soft, -d);
      } else if (style < 2.5) {
        float band = f.size.y / (1.0 + floor(7.0 * shape + 0.5));
        float y = p.y - band * floor(p.y / band);
        float bar = (0.5 * band + 1.0) * k;
        color = tap(frame, f, p) * clamp(min(y, band - y) - bar + 0.5, 0.0, 1.0);
      } else if (style < 3.5) {
        float yN = p.y / f.size.y;
        float full = c.x + 1.0;
        float reach = max(full * k - swing * 0.18 * c.x * (1.0 - yN) * (1.0 - yN), 0.0);
        float inset = reach - min(p.x, f.size.x - p.x);
        float cloth = clamp(inset + 0.5, 0.0, 1.0);
        float along = clamp(inset, 0.0, reach) / max(reach, 0.001);
        float excess = max(full - reach, 0.0);
        float squeeze = 1.0 + 3.0 * excess * along * along / max(reach, 0.001);
        float folds = 3.0 + 9.0 * shape;
        float width = full / folds;
        float fold = (clamp(inset, 0.0, reach) + excess * along * along * along) / width * (0.92 + 0.08 * yN);
        fold += 0.12 * sin(2.3 * fold + 0.4);
        float a = 6.2831853 * fract(fold);
        float relief = clamp(width / squeeze / (0.012 * s) - 0.5, 0.0, 1.0) * (0.7 + 0.3 * sin(1.7 * fold + 0.6));
        float ridge = 0.5 + 0.5 * relief * (sin(a) + 0.3 * sin(2.0 * a + 1.3)) / 1.3;
        float facing = relief * (cos(a) + 0.6 * cos(2.0 * a + 1.3)) / 1.6;
        float nap = 1.0 + 0.05 * relief * sin(43.982297 * fold + 1.0);
        float stack = 1.0 - 0.35 * clamp((squeeze - 1.0) / 6.0, 0.0, 1.0);
        float diffuse = (0.12 + 0.6 * ridge + 0.4 * (0.5 + 0.5 * facing)) * nap * stack;
        float sheen = facing * facing * (0.5 + 0.5 * facing);
        float light = (0.62 + 0.48 * yN) * (1.0 - 0.45 * exp((yN - 1.0) / 0.06)) * (1.0 - 0.45 * exp(-max(inset, 0.0) / (0.006 * s)));
        float3 velvet = (float3(0.52, 0.03, 0.06) * diffuse + float3(0.4, 0.09, 0.1) * sheen) * light;
        float shade = 1.0 - 0.55 * min(reach / (0.04 * s), 1.0) * exp(min(inset, 0.0) / (0.04 * s));
        color = mix(tap(frame, f, p) * shade * (1.0 - 0.2 * k), velvet, cloth);
      } else if (style < 4.5) {
        float radius = (0.01 + 0.05 * shape) * s * k;
        float3 sum = float3(0.0);
        float2 dir = float2(1.0, 0.0);
        for (int i = 0; i < 48; i++) {
          float r = radius * sqrt((float(i) + 0.5) / 48.0);
          sum += tap(frame, f, p + r * dir);
          dir = float2(dir.x * -0.73736888 - dir.y * 0.67549029, dir.x * 0.67549029 + dir.y * -0.73736888);
        }
        color = sum / 48.0;
      } else if (style < 5.5) {
        float lineHalf = max(1.0, 0.003 * s);
        float dotHalf = max(1.5, 0.012 * s);
        float a = clamp(k / 0.45, 0.0, 1.0);
        float b = clamp((k - 0.45) / 0.35, 0.0, 1.0);
        float gone = clamp((k - 0.8) / 0.2, 0.0, 1.0);
        float tall = (1.0 - a) * (1.0 - a);
        float wide = (1.0 - b) * (1.0 - b);
        float2 extent = float2(dotHalf + (c.x - dotHalf) * wide, lineHalf + (c.y - lineHalf) * tall + (dotHalf - lineHalf) * b) * (1.0 - 0.5 * gone);
        float corner = min(min(extent.x, extent.y), dotHalf * a);
        float d = box(p - c, extent - corner) - corner;
        float inside = clamp(0.5 - d, 0.0, 1.0);
        float heat = (1.0 - tall) * (1.0 - tall);
        heat *= heat;
        heat *= heat;
        float3 picture = tap(frame, f, c + (p - c) * c / extent);
        float3 hot = mix(picture * (1.0 + 1.5 * heat), float3(1.0), heat * heat);
        float glow = 0.7 * heat * exp(-max(d, 0.0) / ((0.01 + 0.09 * shape) * s));
        color = (min(hot, float3(1.0)) * inside + float3(0.8, 0.9, 1.0) * glow * (1.0 - inside)) * (1.0 - gone);
      } else if (style < 6.5) {
        float wear = shape;
        float count = min(floor(progress * 3.0), 2.0);
        float sweep = progress * 3.0 - count;
        float2 d = p - c;
        float r = length(d);
        float turned = atan2(d.x, d.y + 0.0001);
        turned += turned < 0.0 ? 6.2831853 : 0.0;
        float hand = sweep * 6.2831853;
        float swept = clamp((hand - turned) * r + 0.5, 0.0, 1.0) * clamp(turned * r + 0.5, 0.0, 1.0);
        float2 pointer = float2(sin(hand), cos(hand));
        float beam = dot(d, pointer) > 0.0 ? abs(d.x * pointer.y - d.y * pointer.x) : r;
        float tone = 0.58 - 0.08 * swept;
        tone *= 1.0 - 0.35 * (r / length(c)) * (r / length(c));
        tone = mix(tone, 0.12, clamp(0.003 * s + 0.5 - abs(d.x), 0.0, 1.0));
        tone = mix(tone, 0.12, clamp(0.003 * s + 0.5 - abs(d.y), 0.0, 1.0));
        tone = mix(tone, 0.2, clamp(0.004 * s + 0.5 - beam, 0.0, 1.0));
        tone = mix(tone, 0.92, clamp(0.006 * s + 0.5 - abs(r - 0.3 * s), 0.0, 1.0));
        tone = mix(tone, 0.92, clamp(0.006 * s + 0.5 - abs(r - 0.36 * s), 0.0, 1.0));
        float tall = 0.36 * s;
        tone = mix(tone, 0.08, clamp(0.5 - digit(d / tall, 3.0 - count) * tall, 0.0, 1.0));
        float film = floor(time * 24.0);
        float2 cell = floor(p / (0.04 * s));
        float3 speck = hash3(cell + film * float2(7.0, 3.0));
        float2 spot = (cell + 0.2 + 0.6 * speck.xy) * 0.04 * s;
        float dust = speck.z > 1.0 - 0.02 * wear ? clamp(0.004 * s + 0.5 - length(p - spot), 0.0, 1.0) : 0.0;
        tone = mix(tone, 0.05, dust);
        float3 line = hash3(float2(floor(time * 6.0), 5.0));
        float scratch = line.x > 1.0 - 0.6 * wear ? clamp(0.0015 * s + 0.5 - abs(p.x - line.y * f.size.x), 0.0, 1.0) : 0.0;
        tone = mix(tone, 0.85, 0.7 * scratch);
        tone += 0.12 * wear * (hash1(p + film * float2(37.0, 17.0)) - 0.5);
        tone *= 1.0 + 0.04 * wear * (hash1(float2(film, 11.0)) - 0.5);
        color = clamp(tone * mix(float3(1.0), float3(1.07, 0.97, 0.8), wear), 0.0, 1.0);
      } else if (style < 7.5) {
        float2 block = s * float2(0.12 + 0.38 * shape, 0.12 - 0.085 * shape);
        float2 cell = floor(p / block);
        float order = hash1(cell + float2(17.0, 31.0));
        float hit = clamp(1.0 - (order - k) / 0.3, 0.0, 1.0) * clamp(6.0 * k, 0.0, 1.0);
        float jumps = floor(time * 12.0);
        float3 h = hash3(cell * float2(1.0, 7.0) + jumps * float2(13.0, 5.0));
        float shift = step(0.45, h.x) * (h.y - 0.5) * 0.8 * block.x * hit;
        float band = floor(p.y / (0.02 * s));
        float3 tear = hash3(float2(band, jumps + 50.0));
        shift += step(0.9, tear.x) * (tear.y - 0.5) * 0.12 * s * 4.0 * k * (1.0 - k);
        float2 q = p + float2(shift, 0.0);
        float split = 0.02 * s * hit * (h.z + 0.25);
        color = float3(tap(frame, f, q + float2(split, 0.0)).r, tap(frame, f, q).g, tap(frame, f, q - float2(split, 0.0)).b) * step(k, order);
      } else if (style < 8.5) {
        float coarse = floor(10.0 * k + 0.5) / 10.0;
        float size = pow(s / (40.0 - 36.0 * shape), coarse);
        if (size < 1.5) {
          color = tap(frame, f, p);
        } else {
          float2 centre = c + floor((p - c) / size + 0.5) * size;
          float3 sum = float3(0.0);
          for (int i = 0; i < 4; i++) {
            for (int j = 0; j < 4; j++) {
              sum += tap(frame, f, centre + (float2(float(i), float(j)) - 1.5) * 0.25 * size);
            }
          }
          color = sum / 16.0;
        }
      } else if (style < 9.5) {
        float wedge = 6.2831853 / (5.0 + floor(7.0 * shape + 0.5));
        float rim = 0.05 * s;
        float a = (length(c) + rim + 3.0) * (1.0 - k) - 2.0;
        float turn = 0.5 - 1.6 * k;
        float2 d = p - c;
        float r = max(length(d), 0.001);
        float top = floor((atan2(d.y, d.x + 0.0001) + acos(clamp(a / r, -1.0, 1.0)) - turn) / wedge);
        float phi = turn + (top - 1.0) * wedge;
        float2 n0 = float2(cos(phi), sin(phi));
        float2 n1 = float2(cos(phi + wedge), sin(phi + wedge));
        float2 n2 = float2(cos(phi + 2.0 * wedge), sin(phi + 2.0 * wedge));
        float2 n3 = float2(cos(phi + 3.0 * wedge), sin(phi + 3.0 * wedge));
        float near = 1.0 - clamp((a - max(max(dot(d, n0), dot(d, n1)), dot(d, n2))) / rim, 0.0, 1.0);
        float dim = 1.1 - 0.45 * min(r / length(c), 1.0);
        color = tap(frame, f, p) * (1.0 - 0.45 * near * near);
        color = shutterBlade(color, d, a, n0, n1, s, dim);
        color = shutterBlade(color, d, a, n1, n2, s, dim);
        color = shutterBlade(color, d, a, n2, n3, s, dim);
      } else if (style < 10.5) {
        float count = 6.0 + floor(14.0 * shape + 0.5);
        float band = f.size.y / count;
        float u = (f.size.y - p.y) / band - 0.5;
        float i = floor(u);
        float below = (u - i) * band;
        float closedA = blindsClosed(i, count, k, swing);
        float closedB = blindsClosed(i + 1.0, count, k, swing);
        float extentA = 0.5 * (band + 2.0) * sin(1.5707963 * closedA);
        float extentB = 0.5 * (band + 2.0) * sin(1.5707963 * closedB);
        float rim = 0.15 * band;
        float near = 0.4 * closedA * exp(-max(below - extentA, 0.0) / rim) + 0.2 * closedB * exp(-max(band - below - extentB, 0.0) / rim);
        float side = p.x / c.x - 1.0;
        float dim = 1.0 - 0.3 * side * side;
        color = tap(frame, f, p) * (1.0 - min(near, 0.6));
        color = blindsSlat(color, band - below, extentB, closedB, s, dim);
        color = blindsSlat(color, -below, extentA, closedA, s, dim);
      }
      // A new chain: Skia's compiler gives up on one nested any deeper.
      if (style > 10.5 && style < 11.5) {
        float w = 1.0 - k;
        float open = 0.45 * smoothstep(0.0, 0.22, w) - 0.36 * smoothstep(0.22, 0.6, w) + 0.91 * smoothstep(0.6, 1.0, w);
        float x = (p.x - c.x) / c.x;
        float soft = 0.07 * s;
        float tall = (1.0 - 0.42 * x * x) * open * sqrt(open) * 2.2 * (c.y + soft);
        float middle = c.y - 0.04 * f.size.y * (1.0 - open);
        float upper = p.y - middle - tall;
        float lower = middle - 0.8 * tall - p.y;
        float lid = max(upper, lower);
        float radius = 0.045 * s * shape * (1.0 - open);
        float3 sum = float3(0.0);
        float2 dir = float2(1.0, 0.0);
        for (int i = 0; i < 24; i++) {
          sum += tap(frame, f, p + radius * sqrt((float(i) + 0.5) / 24.0) * dir);
          dir = float2(dir.x * -0.73736888 - dir.y * 0.67549029, dir.x * 0.67549029 + dir.y * -0.73736888);
        }
        float seen = 1.0 - smoothstep(-soft, 0.25 * soft, lid);
        float3 skin = float3(0.075, 0.022, 0.016) * exp(-max(lid, 0.0) / (0.12 * s)) * (1.0 - k);
        color = mix(skin, sum / 24.0, seen);
      } else if (style > 11.5 && style < 12.5) {
        float count = 1.0 + floor(6.0 * shape + 0.5);
        float unit = length(c);
        float2 d = p - c;
        float reached = length(d) / unit;
        // Where the further drops fall, spread by the golden angle, and when.
        for (int i = 1; i < 7; i++) {
          float n = float(i);
          if (n >= count) break;
          float a = 2.3999632 * n + 0.6;
          float2 at = float2(cos(a), sin(a)) * sqrt(n / 7.0) * 0.85 * c;
          reached = min(reached, 0.05 + 0.045 * n + length(d - at) / unit);
        }
        float ragged = 0.6 * noise(p / (0.13 * s)) + 0.28 * noise(p / (0.045 * s) + 5.0) + 0.12 * noise(p / (0.015 * s) + 9.0);
        // How far inside the blot's edge the pixel lies, as a share of unit.
        float inside = 1.55 * (1.0 - k) - reached - 0.35 * max(ragged - 0.25, 0.0) - 0.01;
        float pixel = 1.5 / unit;
        float shown = smoothstep(-pixel, pixel, inside);
        float wet = exp(-max(inside, 0.0) / 0.05);
        float bleed = exp(-max(-inside, 0.0) / 0.03);
        float fiber = noise(p / (0.004 * s)) - 0.5;
        float3 paper = float3(0.955, 0.94, 0.905) * (1.0 + 0.03 * fiber);
        paper = mix(paper, float3(0.16, 0.17, 0.32), 0.3 * bleed * (0.6 + 0.8 * ragged) * clamp(8.0 * (1.0 - k), 0.0, 1.0));
        float3 ink = float3(0.05, 0.06, 0.17);
        color = mix(paper, mix(tap(frame, f, p), ink, 0.88 * wet), shown);
      }
      if (style > 12.5 && style < 13.5) {
        float w = 1.0 - k;
        float tooth = (0.028 + 0.034 * shape) * s;
        // The slider runs down past the bottom, and the cloth parts behind it.
        float slider = f.size.y * (1.06 - 2.2 * w);
        float above = max(p.y - slider, 0.0) / f.size.y;
        float gap = 1.22 * c.x * above * sqrt(above);
        float x = p.x - c.x;
        float flank = x < 0.0 ? 0.0 : 0.5;
        float in0 = abs(x) - gap;
        float2 cloth = float2(in0, p.y) / (0.0075 * s);
        float twill = 0.5 + 0.5 * sin(3.1415927 * (cloth.x + cloth.y));
        float3 denim = float3(0.1, 0.17, 0.33) * (0.72 + 0.28 * twill + 0.3 * (noise(cloth * float2(0.9, 0.12)) - 0.5) + 0.35 * (noise(p / (0.16 * s)) - 0.5));
        float tape = 1.9 * tooth;
        denim *= 1.0 - 0.45 * exp(-abs(in0 - tape) / (0.12 * tooth));
        float seam = max(abs(in0 - 1.35 * tape) - 0.05 * tooth, abs(fract(p.y / (0.75 * tooth)) - 0.5) * 0.75 * tooth - 0.24 * tooth);
        denim = mix(denim, float3(0.86, 0.56, 0.2), clamp(0.5 - seam, 0.0, 1.0));
        float3 band = float3(0.045, 0.06, 0.1) * (0.8 + 0.2 * sin(p.y / (0.004 * s)));
        float3 cover = mix(band, denim, clamp(in0 - tape + 0.5, 0.0, 1.0));
        // The teeth of the two sides stand half a tooth apart, so they mesh.
        float v = fract(p.y / tooth + flank) - 0.5;
        float tip = -0.28 * tooth * (1.0 - smoothstep(0.0, 0.4 * tooth, gap));
        float2 b = float2(0.5 * (0.62 * tooth - tip), 0.25 * tooth);
        float metal = box(float2(in0 - tip - b.x, v * tooth), b - 0.08 * tooth) - 0.08 * tooth;
        float3 brass = float3(0.93, 0.76, 0.42) * (0.55 + 0.6 * smoothstep(-0.3, 0.3, v)) + 0.12;
        float pixel = clamp(0.5 - metal, 0.0, 1.0);
        float3 seen = tap(frame, f, p) * (1.0 - 0.55 * exp(-max(-in0, 0.0) / (0.05 * s)) * min(8.0 * k, 1.0));
        color = mix(seen, cover, clamp(in0 + 0.5, 0.0, 1.0));
        color = mix(color, brass, pixel);
        // The slider, a rounded shield, and the tab that hangs from it.
        float2 d = float2(x, p.y - slider) / tooth;
        float shield = max(box(d, float2(1.45 + 0.25 * d.y, 1.5) - 0.4) - 0.4, -box(d - float2(0.0, 1.6), float2(0.18, 0.6)));
        float2 e = d + float2(0.0, 3.0);
        float tab = max(box(e, float2(0.85, 2.3) - 0.5) - 0.5, -(length(e + float2(0.0, 1.35)) - 0.38));
        float shade = exp(-max(min(shield, tab), 0.0) / 0.3);
        color *= 1.0 - 0.7 * shade * clamp(in0 + 0.5, 0.0, 1.0);
        float3 plate = float3(0.95, 0.8, 0.48) * (0.62 + 0.3 * smoothstep(-1.2, 1.2, d.y) + 0.3 * exp(-(d.x + 0.35) * (d.x + 0.35) / 0.06));
        float3 handle = float3(0.95, 0.8, 0.48) * (0.55 + 0.2 * smoothstep(-1.8, 1.8, e.y) + 0.35 * exp(-(e.x + 0.2) * (e.x + 0.2) / 0.03));
        color = mix(color, plate, clamp(0.5 - shield * tooth, 0.0, 1.0));
        color = mix(color, handle, clamp(0.5 - tab * tooth, 0.0, 1.0));
      } else if (style > 13.5 && style < 14.5) {
        // Whether the picture is the paper that burns, at the end of a video, or
        // lies under a blank sheet that does, at its start.
        float ends = step(0.0, (k - 0.5) * (progress - 0.5) + 0.001 * swing);
        float burnt = mix(1.0 - k, k, ends);
        float2 x = p / s;
        float ragged = 0.55 * noise(3.2 * x) + 0.28 * noise(8.0 * x + 5.0) + 0.17 * noise(23.0 * x + 9.0);
        // When the fire gets here, up from the bottom and out from two holes.
        float reached = 0.72 * p.y / f.size.y;
        reached = min(reached, 0.42 + 0.55 * length((p - float2(0.76, 0.66) * f.size) / f.size.y));
        reached = min(reached, 0.56 + 0.5 * length((p - float2(0.2, 0.82) * f.size) / f.size.y));
        float e = (1.16 * burnt - reached - 0.34 * ragged) * f.size.y / s;
        float wide = 0.6 + 1.4 * shape;
        float lively = 0.8 + 0.2 * noise(float2(9.0 * x.x + 2.0 * time, 9.0 * x.y - 3.0 * time));
        float fiber = noise(p / (0.004 * s)) - 0.5;
        float3 sheet = mix(float3(0.93, 0.87, 0.74) * (1.0 + 0.05 * fiber - 0.12 * (noise(4.0 * x + 30.0) - 0.5)), tap(frame, f, p), ends);
        float hot = min(8.0 * burnt, 1.0);
        // Going out from the hole: a rim of embers, charred black, then scorched.
        sheet *= mix(float3(1.0), float3(0.42, 0.24, 0.1), 0.85 * exp(min(e, 0.0) / (0.055 * wide)) * hot);
        sheet *= 1.0 - hot * smoothstep(-0.05 * wide, -0.012, e);
        float pixel = 1.5 / s;
        float3 under = mix(tap(frame, f, p), float3(0.0), ends);
        color = mix(sheet, under, smoothstep(-pixel, pixel, e));
        float rim = exp(-abs(e + 0.004) / (0.0075 * wide)) * hot * min(8.0 * k * (1.0 - ends) + 8.0 * (1.0 - k) * ends, 1.0);
        float halo = exp(-abs(e) / (0.035 * wide)) * hot * min(8.0 * k * (1.0 - ends) + 8.0 * (1.0 - k) * ends, 1.0);
        color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - float3(0.85, 0.27, 0.04) * 0.6 * halo * lively);
        color = mix(color, mix(float3(1.0, 0.42, 0.06), float3(1.0, 0.9, 0.55), rim * lively), clamp(1.15 * rim * lively, 0.0, 1.0));
      }
      if (style > 14.5 && style < 15.5) {
        // Whether the glass fogs up, at the end of a video, or a hand wipes it
        // clear, at its start.
        float ends = step(0.0, (k - 0.5) * (progress - 0.5) + 0.001 * swing);
        float2 x = p / s;
        // Three strokes of the hand clear a square, five a tall frame.
        float count = clamp(1.0 + floor(2.2 * f.size.y / s + 0.5), 3.0, 7.0);
        float hand = 0.62 * f.size.y / count * (1.0 + 0.16 * (noise(6.0 * x) - 0.5));
        // How far the hand has come, a stroke per unit, and how close to its path
        // the pixel lies.
        float stroke = count * (1.0 - k) / 0.8;
        float away = 10.0 * f.size.y;
        float trail = 0.0;
        for (int i = 0; i < 7; i++) {
          float n = float(i);
          if (n >= count || n >= stroke) break;
          float side = fract(0.5 * n) < 0.25 ? 1.0 : -1.0;
          float2 a = float2(c.x - 0.4 * side * f.size.x, f.size.y * (1.0 - (n + 0.25) / count));
          float2 b = float2(c.x + 0.4 * side * f.size.x, f.size.y * (1.0 - (n + 0.75) / count));
          float2 q = p - float2(0.0, 0.07 * s * sin(3.14159265 * p.x / f.size.x)) - a;
          float along = clamp(dot(q, b - a) / dot(b - a, b - a), 0.0, clamp(stroke - n, 0.0, 1.0));
          float2 d = q - (b - a) * along;
          if (length(d) < away) {
            away = length(d);
            trail = d.y;
          }
        }
        float wiped = 1.0 - smoothstep(-0.02 * s, 0.012 * s, away - hand);
        float smear = 0.16 * noise(float2(trail / (0.012 * s), 2.0 * x.x)) * (1.0 - smoothstep(0.6, 1.0, 1.0 - k));
        float left = (1.0 - wiped * (1.0 - smear)) * (1.0 - smoothstep(0.72, 1.0, 1.0 - k));
        // Fog comes in from the edges and in patches.
        float2 m = abs(p - c) / c;
        float reached = 0.62 * (1.0 - max(m.x, m.y)) + 0.5 * noise(2.6 * x) + 0.2 * noise(8.0 * x + 3.0);
        float grown = smoothstep(0.0, 0.55, 1.9 * k - reached) * min(6.0 * k, 1.0);
        float fog = mix(left, grown, ends);
        float3 sum = float3(0.0);
        float2 dir = float2(1.0, 0.0);
        for (int i = 0; i < 24; i++) {
          sum += tap(frame, f, p + (0.04 + 0.12 * shape) * s * fog * sqrt((float(i) + 0.5) / 24.0) * dir);
          dir = float2(dir.x * -0.73736888 - dir.y * 0.67549029, dir.x * 0.67549029 + dir.y * -0.73736888);
        }
        float3 mist = mix(sum / 24.0, float3(0.74, 0.79, 0.82), (0.45 + 0.3 * shape) * fog);
        mist *= 1.0 + 0.07 * fog * (noise(p / (0.005 * s)) - 0.5);
        // Drops that hang in the fog, each a tiny lens.
        color = mist;
        for (int i = 0; i < 2; i++) {
          float n = float(i);
          float2 g = float2(0.8 * x.x + 0.6 * x.y, 0.8 * x.y - 0.6 * x.x) / (0.034 + 0.03 * n) + 5.7 * n;
          if (i == 1) g = float2(0.96 * x.x - 0.28 * x.y, 0.96 * x.y + 0.28 * x.x) / 0.07;
          float2 cell = floor(g);
          float lot = hash1(cell + 3.0 + 9.0 * n);
          float2 bead = g - cell - 0.5 - 0.6 * (float2(hash1(cell + 11.0), hash1(cell + 27.0)) - 0.5);
          float wide = 0.05 + 0.14 * hash1(cell + 41.0);
          float drop = (1.0 - smoothstep(0.75 * wide, wide, length(bead))) * step(0.62, lot) * smoothstep(0.6, 0.95, fog);
          float2 deep = bead / wide;
          float3 lens = mix(mist, tap(frame, f, p - 0.09 * s * deep), 0.55) * (0.86 + 0.3 * deep.y);
          color = mix(color, lens, 0.85 * drop);
        }
        // Water the hand pushed aside stands along its edge.
        float rim = exp(-abs(away - hand) / (0.006 * s)) * (1.0 - ends) * left * min(8.0 * (1.0 - k), 1.0);
        color = mix(color, color * 0.6 + 0.4 * step(0.0, trail) * float3(0.8), 0.7 * rim);
      } else if (style > 15.5 && style < 16.5) {
        // Whether it snows shut, at the end of a video, or is wiped free, at its
        // start.
        float ends = step(0.0, (k - 0.5) * (progress - 0.5) + 0.001 * swing);
        float2 x = p / s;
        float high = snowHeight(x);
        float slope = high - snowHeight(x + float2(0.02, -0.03));
        float3 snow = mix(float3(0.66, 0.75, 0.88), float3(0.98, 0.99, 1.0), clamp(0.66 + 2.6 * slope + 0.4 * (high - 0.5), 0.0, 1.0));
        snow += 0.05 * (noise(p / (0.004 * s)) - 0.5);
        // The wiper turns about a point below the frame, from one side to the
        // other; `way` is where it passes the pixel, 0 to 1, and `gone` how often
        // it has.
        float count = 1.0 + floor(2.0 * shape + 0.5);
        float sweep = count * (1.0 - k);
        float pass = min(floor(sweep), count - 1.0);
        float turned = sweep - pass;
        turned *= turned * (3.0 - 2.0 * turned);
        float2 d = p - float2(c.x, -0.12 * s);
        float r = length(d);
        float angle = atan2(d.y, -d.x) / 3.14159265;
        float way = fract(0.5 * pass) < 0.25 ? angle : 1.0 - angle;
        float ahead = (way - turned) * 3.14159265 * r;
        float gone = pass + step(ahead, 0.0);
        // Each pass but the last leaves arcs of snow behind, fewer every time.
        float arcs = 0.6 * noise(float2(r / (0.034 * s), 4.0 * angle + 3.0 * pass)) + 0.4 * noise(float2(r / (0.009 * s), 9.0 * angle + 9.0));
        float rest = smoothstep(0.6, 0.72, arcs * (0.55 + 0.9 * high) + 0.18 * (1.0 - gone / count)) * 0.85 * step(gone + 0.5, count);
        float swept = gone < 0.5 ? 1.0 : rest;
        // Flakes land one by one and grow together.
        float landed = smoothstep(0.0, 0.09, 1.2 * k - 0.16 - 0.45 * noise(8.0 * float2(0.8 * x.x + 0.6 * x.y, 0.8 * x.y - 0.6 * x.x) + 2.0) - 0.32 * noise(19.0 * float2(0.28 * x.x + 0.96 * x.y, 0.28 * x.y - 0.96 * x.x) + 6.0) - 0.18 * noise(47.0 * float2(0.92 * x.x - 0.39 * x.y, 0.92 * x.y + 0.39 * x.x)));
        for (int i = 0; i < 3; i++) {
          float n = float(i);
          float2 g = float2(cos(1.1 * n + 0.4) * x.x + sin(1.1 * n + 0.4) * x.y, cos(1.1 * n + 0.4) * x.y - sin(1.1 * n + 0.4) * x.x) / ((0.028 + 0.022 * n) * (1.0 + 1.7 * shape)) + 7.3 * n;
          float2 cell = floor(g);
          float when = 0.7 * hash1(cell + 5.0 + 20.0 * n);
          float2 at = 0.5 + 0.44 * (float2(hash1(cell + 13.0), hash1(cell + 31.0)) - 0.5);
          float wide = (0.12 + 0.16 * hash1(cell + 47.0)) * clamp(5.0 * (k - when), 0.0, 1.0);
          float off = length(g - cell - at) * (0.85 + 0.3 * noise(70.0 * x));
          landed = max(landed, 1.0 - smoothstep(0.75 * wide, wide + 0.001, off));
        }
        landed = max(landed, smoothstep(0.9, 1.0, k));
        float cover = mix(swept, landed, ends);
        // The blade pushes a ridge of snow ahead of it.
        float ridge = exp(-max(ahead, 0.0) / (0.035 * s)) * step(0.0, ahead) * (1.0 - ends);
        snow *= 1.0 - 0.22 * ridge * noise(24.0 * x);
        float3 seen = tap(frame, f, p) * (1.0 - 0.3 * cover * (1.0 - cover) * 4.0);
        color = mix(seen, snow, cover);
        float blade = abs(ahead) - s * mix(0.013, 0.0055, smoothstep(0.3, 0.8, r / f.size.y));
        float wiper = clamp(0.5 - blade, 0.0, 1.0) * (1.0 - ends);
        color *= 1.0 - 0.4 * exp(-max(blade, 0.0) / (0.008 * s)) * (1.0 - ends) * step(ahead, 0.0);
        color = mix(color, float3(0.05, 0.05, 0.06) + 0.12 * exp(-abs(ahead - 0.002 * s) / (0.0018 * s)), wiper);
      }
      if (style > 16.5 && style < 17.5) {
        // The coat of a scratch card: silver with a fine print and a sheen.
        float2 x = p / s;
        float2 g = float2(0.94 * x.x + 0.34 * x.y, 0.94 * x.y - 0.34 * x.x);
        float grain = noise(p / (0.0032 * s)) - 0.5;
        float sheen = 0.5 + 0.5 * sin(3.4 * g.x + 1.7 * sin(2.1 * g.y) + 1.2);
        float3 silver = mix(float3(0.55, 0.57, 0.61), float3(0.88, 0.9, 0.93), sheen) * (1.0 + 0.13 * grain);
        float2 tile = float2(g.x / 0.13 + fract(0.5 * floor(g.y / 0.13)), g.y / 0.13);
        float2 inTile = fract(tile) - 0.5;
        silver *= 1.0 - 0.15 * clamp(-star(inTile / 0.3) * 30.0 + 0.5, 0.0, 1.0);
        // The coin goes to and fro down the card, in one stroke that turns back at
        // every side; `away` is how far a pixel lies from its path so far.
        float count = 4.0 + floor(5.0 * (1.0 - shape) + 0.5);
        float coin = 0.8 * f.size.y / count;
        float drawn = count * min((1.0 - k) / 0.86, 1.0);
        float away = 10.0 * f.size.y;
        float along0 = 0.0;
        float2 a = float2(c.x - 0.66 * f.size.x, f.size.y * 1.04);
        for (int i = 0; i < 9; i++) {
          float n = float(i);
          if (n >= count || n >= drawn) break;
          float side = fract(0.5 * n) < 0.25 ? 1.0 : -1.0;
          float2 b = float2(c.x + side * (0.54 + 0.14 * hash1(float2(n, 3.0))) * f.size.x, f.size.y * (1.02 - 1.06 * (n + 1.0) / count + 0.03 * (hash1(float2(n, 8.0)) - 0.5)));
          float2 d = b - a;
          float along = clamp(dot(p - a, d) / dot(d, d), 0.0, clamp(drawn - n, 0.0, 1.0));
          float far = length(p - a - d * along);
          if (far < away) {
            away = far;
            along0 = dot(p, float2(-d.y, d.x)) / length(d);
          }
          a = b;
        }
        // The coin leaves fine lines along its way and a torn edge.
        float lines = noise(float2(along0 / (0.0065 * s), 3.0 * x.x + 2.0 * x.y));
        float torn = 0.5 * noise(17.0 * x) + 0.3 * noise(43.0 * x) + 0.2 * noise(110.0 * x);
        float edge = away - coin * (0.98 - 0.5 * torn + 1.3 * smoothstep(0.62, 1.0, 1.0 - k));
        float bare = 1.0 - smoothstep(-0.004 * s, 0.003 * s, edge);
        float rest = smoothstep(0.62, 0.74, lines + 0.32 * smoothstep(-0.7 * coin, 0.0, edge) - 0.12 - 0.7 * smoothstep(0.4, 0.95, 1.0 - k));
        float coat = 1.0 - bare * (1.0 - rest);
        coat *= 1.0 - smoothstep(0.96, 1.0, 1.0 - k);
        // What is left stands proud of the card, and crumbs lie along its edge.
        float3 seen = tap(frame, f, p) * (1.0 - 0.42 * exp(-max(-edge, 0.0) / (0.007 * s)) * step(0.02, coat + 0.02) * min(8.0 * k, 1.0));
        color = mix(seen, silver, coat);
        color += 0.3 * exp(-abs(edge - 0.003 * s) / (0.0022 * s)) * coat;
        float2 cell = p / (0.017 * s);
        float lot = hash1(floor(cell) + 5.0);
        float2 crumb = fract(cell) - 0.3 - 0.4 * float2(hash1(floor(cell) + 13.0), hash1(floor(cell) + 29.0));
        float bit = (1.0 - smoothstep(0.13, 0.2, length(crumb * float2(1.0, 1.0 + lot)))) * step(1.0 - 0.6 * exp(edge / (0.035 * s)), lot) * step(edge, 0.0) * min(5.0 * k, 1.0);
        color = mix(color, float3(0.6, 0.62, 0.66) * (0.7 + 0.5 * lot), bit);
      } else if (style > 17.5 && style < 18.5) {
        // A wall of balloons, which rises in front of the picture at the end of a
        // video, or off it at its start.
        float ends = step(0.0, (k - 0.5) * (progress - 0.5) + 0.001 * swing);
        float2 x = p / s;
        float high = f.size.y / s;
        float cell = mix(0.2, 0.34, shape);
        color = mix(tap(frame, f, p), float3(0.75, 0.2, 0.42), smoothstep(0.86, 1.0, k));
        for (int n = 0; n < 4; n++) {
          float l = float(n);
          float size = cell * (0.88 + 0.1 * l);
          float tall = 1.12 * size;
          float col0 = floor(x.x / size + 0.37 * l);
          for (int i = 0; i < 3; i++) {
            float col = col0 + float(i) - 1.0;
            float3 lot = hash3(float2(col + 9.0, 61.0 + l));
            float late = 0.12 * (3.0 - l) + 0.14 * lot.x;
            float there = clamp((k - late) / (1.0 - late), 0.0, 1.0);
            float off = (1.0 - there) * (high + 0.7) * (ends > 0.5 ? -1.0 : 1.0);
            float shift = fract(0.5 * col) + 0.3 * lot.y;
            float row0 = floor((x.y - off) / tall + shift);
            for (int j = 0; j < 3; j++) {
              float row = row0 + 1.0 - float(j);
              float3 h = hash3(float2(col + 3.0, row + 19.0 + 31.0 * l));
              float2 rest = float2((col - 0.37 * l + 0.5 + 0.2 * (h.x - 0.5)) * size, (row - shift + 0.5 + 0.16 * (h.y - 0.5)) * tall);
              if (rest.y > high + 0.24 || rest.y < -0.24) continue;
              float2 at = rest + float2(0.012 * sin(1.6 * time + 6.28 * h.z), off);
              float2 q = (x - at) / (0.66 * size * (0.88 + 0.24 * h.z));
              q.y /= 1.17;
              q.x *= 1.0 + 0.2 * max(-q.y, 0.0) - 0.03 * q.y;
              float r = length(q);
              float knot = max(abs(q.x) - 0.09 - 0.6 * max(-1.0 - q.y, 0.0), max(q.y + 0.95, -1.13 - q.y));
              color *= 1.0 - 0.3 * exp(-max(length(q + float2(-0.05, 0.1)) - 1.0, 0.0) / 0.09);
              float hue0 = floor(7.0 * fract((3.0 * col + 2.0 * row + 4.0 * l + floor(2.0 * h.z) + 0.5) / 7.0));
              float3 hue = hue0 < 1.0 ? float3(0.96, 0.2, 0.3) : hue0 < 2.0 ? float3(1.0, 0.72, 0.12) : hue0 < 3.0 ? float3(0.14, 0.62, 0.95) : hue0 < 4.0 ? float3(0.98, 0.42, 0.68) : hue0 < 5.0 ? float3(0.2, 0.76, 0.52) : hue0 < 6.0 ? float3(0.5, 0.33, 0.9) : float3(0.98, 0.5, 0.18);
              float grain = 1.0 / (0.66 * size * s);
              color = mix(color, hue * 0.62, clamp(0.5 - knot / grain, 0.0, 1.0));
              if (r > 1.0 + grain) continue;
              float3 b = float3(q, sqrt(max(1.0 - r * r, 0.0)));
              float lit = clamp(dot(b, float3(-0.42, 0.56, 0.71)), 0.0, 1.0);
              float3 skin = hue * (0.46 + 0.62 * lit) + 0.16 * hue * smoothstep(0.55, 1.0, r) * smoothstep(-0.2, 0.9, q.x - q.y);
              float2 g = q - float2(-0.36, 0.44);
              g = float2(0.8 * g.x + 0.6 * g.y, 0.8 * g.y - 0.6 * g.x);
              skin = 1.0 - (1.0 - clamp(skin, 0.0, 1.0)) * (1.0 - 0.85 * exp(-dot(g * float2(1.0, 2.0), g * float2(1.0, 2.0)) / 0.022));
              skin *= 0.72 + 0.09 * l + 0.05;
              color = mix(color, skin, clamp(0.5 + (1.0 - r) / grain, 0.0, 1.0));
            }
          }
        }
      } else if (style > 18.5 && style < 19.5) {
        float w = 1.0 - k;
        float2 x = (p - c) / s;
        float far = length(x * float2(1.0, 0.62));
        // The banks drift apart from the middle, where they thin out first.
        float thin = clamp(2.1 * w - 0.62 - 0.62 * far, 0.0, 1.0);
        float3 seen = tap(frame, f, p);
        color = mix(seen, float3(0.86, 0.92, 0.99), (1.0 - smoothstep(0.0, 0.3, thin)));
        float ragged = 0.55 * noise(9.0 * x + 4.0) + 0.3 * noise(21.0 * x) + 0.15 * noise(47.0 * x);
        for (int n = 0; n < 4; n++) {
          float l = float(n);
          float cell = mix(0.2, 0.42, shape) * (1.0 - 0.13 * l);
          float2 at = x / (1.0 + (0.5 + 0.22 * l) * w * w) + float2(0.07 * swing * (l + 1.0), 0.0);
          float2 g = at / cell + 7.7 * l;
          float2 id = floor(g);
          for (int j = 0; j < 9; j++) {
            float up0 = floor(float(j) / 3.0);
            float2 other = id + float2(float(j) - 3.0 * up0, 2.0 - up0) - 1.0;
            float3 h = hash3(other + 13.0 + 29.0 * l);
            float2 d = (g - other - 0.5 - 0.6 * (h.xy - 0.5)) * float2(0.86, 1.05);
            float big = (0.62 + 0.3 * h.z) * (1.0 - 1.25 * thin);
            float in0 = big - length(d) - 0.34 * (ragged - 0.42);
            if (in0 <= 0.0) continue;
            // Each puff is a ball lit from above, blue in its own shadow.
            float up = clamp(0.5 + 0.62 * d.y / max(big, 0.1) - 0.12 * d.x + 0.5 * (ragged - 0.5), 0.0, 1.0);
            float3 puff = mix(float3(0.7, 0.785, 0.91), float3(1.0, 1.0, 1.0), up);
            color = mix(color, puff, smoothstep(0.0, 0.2, in0) * (0.72 + 0.09 * l) * smoothstep(0.12, 0.42, big));
          }
        }
        color = mix(color, seen, smoothstep(0.9, 1.0, w));
      } else if (style > 19.5) {
        // Rose petals, which the wind lays down from its side on, or carries off,
        // those on its side first. So they fly over other petals, and hardly any
        // over the bare picture, where they would flicker. A petal that rests at r
        // along the wind has been in it for `u` = a - b * r and has come `gust` * u
        // * u far, so a pixel lies under the petal that rests there, or has just
        // gone, and under one from further up the wind: the two roots of a square,
        // which meet at `turns`, where the first petals of the swarm fly.
        float ends = step(0.0, (k - 0.5) * (progress - 0.5) + 0.001 * swing);
        float2 x = (p - c) / s;
        x.x *= ends > 0.5 ? -1.0 : 1.0;
        x = float2(0.906 * x.x + 0.423 * x.y, 0.906 * x.y - 0.423 * x.x);
        float span = 0.5 * (0.906 * f.size.x + 0.423 * f.size.y) / s;
        float gust = (2.0 * span + 0.4) / 0.23;
        float b = 0.5 / span;
        float turns = 0.5 / (gust * b);
        float cell = mix(0.13, 0.25, shape);
        color = mix(tap(frame, f, p), float3(0.36, 0.09, 0.15), smoothstep(0.88, 1.0, k));
        for (int n = 0; n < 8; n++) {
          float over = n < 4 ? 0.0 : 1.0;
          float l = float(n) - 4.0 * over;
          float row0 = floor(x.y / (0.72 * cell) + 0.31 * l) - 1.0;
          for (int j = 0; j < 3; j++) {
            float row = row0 + float(j);
            float3 lot = hash3(float2(row + 7.0, 41.0 + 13.0 * l));
            float a = 1.86 * (1.0 - k) - 0.74 - 0.2 * lot.x + 0.05 * l;
            float late = a - b * x.x;
            float root = 1.0 - 4.0 * gust * b * late;
            if (root < -3.4 * gust * b * b * cell) continue;
            root = sqrt(max(root, 0.0));
            float rest = late <= 0.0 && over < 0.5 ? x.x : (a - (over < 0.5 ? 1.0 - root : 1.0 + root) * turns) / b;
            // One more towards those that turn round in between the two roots.
            float col0 = floor(rest / cell + lot.y) - 2.0 + over;
            for (int i = 0; i < 4; i++) {
              float col = col0 + float(i);
              float3 h = hash3(float2(col + 3.0, row + 19.0 + 31.0 * l));
              float r = (col - lot.y + 0.5 + 0.4 * (h.x - 0.5)) * cell;
              float u = max(a - b * r, 0.0);
              if (r < -span - 0.6 * cell || (over > 0.5) != (u > turns)) continue;
              float2 q = x - float2(r + gust * u * u, ((row - 0.31 * l + 0.5 + 0.4 * (h.y - 0.5)) * 0.72 + 0.2 * sin(9.0 * u + 6.28 * h.z) * min(4.0 * u, 1.0)) * cell);
              float turn = 6.2831853 * h.z + (h.x - 0.5) * 11.0 * u + 0.05 * sin(1.7 * time + 6.28 * h.y);
              q = float2(cos(turn) * q.x + sin(turn) * q.y, cos(turn) * q.y - sin(turn) * q.x) / (0.74 * cell * (0.86 + 0.28 * h.y));
              // It tumbles in the wind, so its width comes and goes.
              float lie = cos((5.0 + 6.0 * h.y) * u);
              q.x /= max(abs(lie), 0.2);
              color *= 1.0 - 0.34 * exp(-max(length(q + float2(-0.08, 0.1)) - 0.86, 0.0) / 0.1) * (1.0 - smoothstep(0.0, 0.2, u));
              float wide = 0.9 * (1.0 + 0.3 * q.y - 0.12 * q.y * q.y);
              float notch = 0.11 * exp(-q.x * q.x / 0.045) * smoothstep(0.0, 0.7, q.y);
              float in0 = 1.0 - length(float2(q.x / wide, q.y + notch));
              float grain = 1.6 / (cell * s);
              if (in0 < -grain) continue;
              // Dark at its foot, light where its rim curls over, with fine veins.
              float3 hue = mix(float3(0.8, 0.24, 0.38), float3(0.88, 0.36, 0.49), step(0.72, h.x));
              float vein = noise(float2(9.0 * q.x / (1.25 + q.y) + 20.0 * h.x, 1.4 * q.y + 7.0 * h.y));
              float cup = 0.68 + 0.26 * smoothstep(-1.0, 0.7, q.y) + 0.14 * q.x * (h.z > 0.5 ? 1.0 : -1.0) + 0.1 * (vein - 0.5);
              float3 skin = hue * cup * (0.8 + 0.07 * l) * (0.9 + 0.1 * lie);
              skin += float3(0.26, 0.13, 0.16) * exp(-in0 / 0.07) * smoothstep(-0.2, 0.8, q.y);
              color = mix(color, clamp(skin, 0.0, 1.0), clamp(0.5 + in0 / grain, 0.0, 1.0));
            }
          }
        }
      }
      target.write(float4(color, 1.0), gid);
    }
    """
}

/// How an intro or outro moves at a moment. Mirrors the Kotlin
/// `IntroOutroProgress` and the Dart `introOutroCoverage` and
/// `introOutroSwing`.
enum IntroOutroProgress {
  /// How long the window lasts when the params do not say: a new one's length.
  static let defaultDurationUs: Int64 = 1_000_000

  /// How long a new countdown's window lasts: half a second per number.
  static let countdownDurationUs: Int64 = 1_500_000

  /// How far the picture is covered `effectTimeUs` after the effect started:
  /// from covered (1) to open (0) for an intro and the other way round for an
  /// outro, easing in and out with no jolt at either end (smootherstep).
  static func amount(ending: Bool, durationUs: Int64, effectTimeUs: Int64) -> Double {
    let p = progress(durationUs: durationUs, effectTimeUs: effectTimeUs)
    let eased: Double = p * p * p * (p * (6 * p - 15) + 10)
    return ending ? eased : 1 - eased
  }

  /// How far a moving curtain's bottom trails behind its top `effectTimeUs`
  /// after the effect started, 0 at both ends: for an outro it rises to about
  /// 0.8 while the curtain closes, then turns negative about three quarters
  /// of the way through and dips to about -0.2 as the cloth swings past; an
  /// intro is the mirror image. It trails most while the curtain speeds up
  /// and swings a little past as it stops. The blinds' lower slats trail
  /// behind the top one by it too.
  static func swing(ending: Bool, durationUs: Int64, effectTimeUs: Int64) -> Double {
    let p = progress(durationUs: durationUs, effectTimeUs: effectTimeUs)
    let speed: Double = 30 * p * p * (1 - p) * (1 - p) / 1.875
    let pull: Double = 60 * p * (1 - p) * (1 - 2 * p) / 5.7735027
    let trail: Double = 0.6 * speed + 0.4 * pull
    return ending ? trail : -trail
  }

  /// How far through its window the effect is `effectTimeUs` after it
  /// started, 0 to 1, not eased: the countdown's clock, which also tells the
  /// paper, the fog and the snow of an intro from those of an outro.
  static func progress(durationUs: Int64, effectTimeUs: Int64) -> Double {
    min(1, max(0, Double(effectTimeUs) / Double(durationUs)))
  }

  /// The seconds since the effect started, up to the end of its window: the
  /// clock of the countdown's film grain, of the glitch's jumps and of the
  /// burning paper's embers.
  static func seconds(durationUs: Int64, effectTimeUs: Int64) -> Double {
    Double(min(max(effectTimeUs, 0), durationUs)) / 1_000_000
  }
}
