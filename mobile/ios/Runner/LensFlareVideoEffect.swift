import Foundation
import divine_video_player
import pro_video_editor

/// Lens flare: a flare with a glow, a six-pointed star, a long streak, a
/// rainbow ring and ghosts sits on the brightest spot of the picture and
/// follows it.
///
/// The spot is found anew in every frame, from that frame alone, so the
/// preview and the export put the flare in the same place: two passes read
/// every pixel of the frame before the kernel runs, and hand it where the
/// light is and how bright, as the Android `LensFlareSearch` does. The flare
/// fades in as that brightness rises past a threshold, so a dull picture
/// gets none.
///
/// The first pass splits the frame into a grid of about square cells,
/// ``gridCells`` along its longer side, and reads each cell at 32 by 32
/// points, close enough together that every pixel counts. A cell keeps how bright its brightest part is, a soft maximum of
/// its points' luma, and where that part lies, the centre of its points
/// weighed by `e^(400 · luma)`. So a light of a few pixels is found wherever
/// it is.
///
/// The second pass weighs every cell by `e^(400 · brightness)`, a little more
/// the higher up it lies, and starts from their weighted centre, the centre
/// of the brightest pixels of the whole frame. Four times it then weighs
/// every cell the same way but less the further it lies from where the
/// search stands, with a sixteenth of the frame's longer side as the
/// standard deviation, and moves to their weighted centre. So it settles on
/// one light, the brightest, largest and highest near where it started, even
/// when it started between two, and finds that light's centre however it
/// straddles the cells; their weighted brightness is how bright it is. Every
/// step is continuous, so the flare follows a light as it moves, and moves
/// over to another once that one outshines it. Between two lights exactly as
/// bright, as large and as high up it stays in the middle.
///
/// Both passes keep their values in textures of 8-bit channels, two channels
/// to a value that needs more precision, as on Android, where every GPU can
/// draw into those, and read them back unfiltered.
///
/// The ghosts lie along the line from the light through the middle of the
/// frame, as a camera's do. The flare is added with a screen blend.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// bright the flare is), `color` (the glow's, the star's and the streak's
/// colour, as an ARGB integer), `size` (0.5–2: how large the flare is, as a
/// share of the default) and `sensitivity` (0–1: how dim the brightest spot
/// may be and still flare; 0.5 by default). The flare follows the picture, so
/// it needs no time. `fadeInUs`, `fadeOutUs` and `durationUs` fade its
/// strength in and out.
final class LensFlareVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.lensFlare"

  /// The flare's colour unless the user picks another, as an ARGB integer.
  static let defaultColor: Int64 = 0xFFFF_D49E

  /// How many cells the first pass splits the frame's longer side into.
  static let gridCells = 32

  private let intensity: Double
  private let fade: EffectFade
  private let color: [Double]
  private let flareSize: Double
  private let sensitivity: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    color = Self.readColor(params, "color", fallback: Self.defaultColor)
    flareSize = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    sensitivity = Self.readNumber(params, "sensitivity", fallback: 0.5, in: 0...1)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shaders ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in LensFlareVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in LensFlareVideoEffect(params: params) }
    for function in [cellsFunction, lightFunction, function] {
      ShaderVideoEffectKernel.prepare(function: function, source: source)
    }
  }

  /// How many cells across and up the first pass splits a frame of `width`
  /// by `height` pixels into: ``gridCells`` along its longer side, and along
  /// the other as many as keep the cells about square. Mirrors the Android
  /// `LensFlareSearch.gridOf`.
  static func grid(width: Int, height: Int) -> (across: Int, up: Int) {
    let longer = Double(max(width, height, 1))
    let share = (Double(gridCells) * Double(min(width, height)) / longer).rounded()
    let shorter = min(gridCells, max(1, Int(share)))
    return width >= height ? (gridCells, shorter) : (shorter, gridCells)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    return intensity > 0 ? [intensity] + color + [flareSize, sensitivity] : nil
  }

  override func passes(width: Int, height: Int) -> [ShaderVideoEffectKernel.Pass] {
    let grid = Self.grid(width: width, height: height)
    return [
      ShaderVideoEffectKernel.Pass(
        function: Self.cellsFunction, width: grid.across, height: grid.up),
      ShaderVideoEffectKernel.Pass(function: Self.lightFunction, width: 2, height: 1),
    ]
  }

  static let function = "divineLensFlare"
  static let cellsFunction = "divineLensFlareCells"
  static let lightFunction = "divineLensFlareLight"

  /// `pack16` keeps a value from 0 to 1 in two 8-bit channels, the high byte
  /// first, and `pack8` in one; every stored value is a whole number of
  /// 255ths, which the channels hold exactly.
  ///
  /// The cells kernel runs once per cell. `top` is the brightest luma read
  /// so far, and `sum` and `at` add up each point's weight, and its place in
  /// the cell times its weight, both scaled to `top` as it rises. `peak` is
  /// the soft maximum: the mean of the points' `e^(400 · luma)`, as a luma.
  ///
  /// The light kernel runs twice, and both find the same light: the first
  /// stores where it is, the second how bright. `top`, `picked` and `seed`
  /// weigh the cells as the cells kernel weighs its points, by a `score`
  /// that rises a little the higher up a cell lies. Each round, `near`,
  /// `shift` and `shine` add up each cell's weight around the light, and its
  /// offset from the light and its brightness times its weight. Should no
  /// cell lie near the light, it stays where it is.
  ///
  /// In the flare kernel `l` is the frame's longer side and `s` the flare's
  /// scale.
  static let source = """
    static float2 pack16(float x) {
      float n = floor(clamp(x, 0.0, 1.0) * 65535.0 + 0.5);
      float high = floor(n / 256.0);
      return float2(high, n - 256.0 * high) / 255.0;
    }

    static float unpack16(float2 c) {
      float2 n = floor(c * 255.0 + 0.5);
      return (256.0 * n.x + n.y) / 65535.0;
    }

    static float pack8(float x) {
      return floor(clamp(x, 0.0, 1.0) * 255.0 + 0.5) / 255.0;
    }

    static float unpack8(float c) {
      return floor(c * 255.0 + 0.5) / 255.0;
    }

    static float luma(float3 c) {
      return dot(c, float3(0.299, 0.587, 0.114));
    }

    kernel void divineLensFlareCells(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> cells [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= cells.get_width() || gid.y >= cells.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float2 uGrid = float2(cells.get_width(), cells.get_height());
      float2 cell = uSize / uGrid;
      float2 corner = float2(gid) * cell;
      float top = -1.0;
      float sum = 0.0;
      float2 at = float2(0.0);
      for (int b = 0; b < 32; b++) {
        for (int a = 0; a < 32; a++) {
          float2 o = (float2(float(a), float(b)) + 0.5) / 32.0;
          float v = luma(tap(frame, f, corner + o * cell));
          float next = max(top, v);
          float keep = exp(400.0 * (top - next));
          float w = exp(400.0 * (v - next));
          sum = sum * keep + w;
          at = at * keep + o * w;
          top = next;
        }
      }
      float2 spot = at / sum;
      float peak = top + log(sum / 1024.0) / 400.0;
      cells.write(float4(pack16(peak), pack8(spot.x), pack8(spot.y)), gid);
    }

    kernel void divineLensFlareLight(
      texture2d<float, access::write> spot [[texture(1)]],
      texture2d<float, access::read> cells [[texture(2)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= spot.get_width() || gid.y >= spot.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float2 uGrid = float2(cells.get_width(), cells.get_height());
      float2 cell = uSize / uGrid;
      float best = 0.0;
      float top = -1.0;
      float picked = 0.0;
      float2 seed = float2(0.0);
      for (int j = 0; j < 32; j++) {
        if (float(j) >= uGrid.y) break;
        for (int i = 0; i < 32; i++) {
          if (float(i) >= uGrid.x) break;
          float2 c = float2(float(i), float(j));
          float4 v = cells.read(uint2(i, j));
          float peak = unpack16(v.rg);
          float2 q = (c + float2(unpack8(v.b), unpack8(v.a))) * cell;
          float score = peak + 0.005 * q.y / uSize.y;
          float next = max(top, score);
          float keep = exp(400.0 * (top - next));
          float w = exp(400.0 * (score - next));
          picked = picked * keep + w;
          seed = seed * keep + q * w;
          top = next;
          best = max(best, peak);
        }
      }
      float reach = max(uSize.x, uSize.y) / 16.0;
      float2 light = seed / picked;
      float bright = best;
      for (int k = 0; k < 4; k++) {
        float near = 0.0;
        float2 shift = float2(0.0);
        float shine = 0.0;
        for (int j = 0; j < 32; j++) {
          if (float(j) >= uGrid.y) break;
          for (int i = 0; i < 32; i++) {
            if (float(i) >= uGrid.x) break;
            float2 c = float2(float(i), float(j));
            float4 v = cells.read(uint2(i, j));
            float peak = unpack16(v.rg);
            float2 d = (c + float2(unpack8(v.b), unpack8(v.a))) * cell - light;
            float w = exp(400.0 * (peak - best) - 0.5 * dot(d, d) / (reach * reach));
            near += w;
            shift += d * w;
            shine += peak * w;
          }
        }
        light += shift / (near + 1e-20);
        bright = (shine + bright * 1e-20) / (near + 1e-20);
      }
      spot.write(
        gid.x == 0
          ? float4(pack16(light.x / uSize.x), pack16(light.y / uSize.y))
          : float4(pack16(bright), 0.0, 0.0),
        gid);
    }

    static float3 spectrum(float x) {
      return clamp(abs(fract(x + float3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
    }

    static float ghost(float2 p, float2 centre, float radius) {
      float x = length(p - centre) / radius;
      return (0.55 + 0.45 * smoothstep(0.3, 0.95, x)) * (1.0 - smoothstep(0.85, 1.0, x));
    }

    kernel void divineLensFlare(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::read> spot [[texture(3)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float3 uColor = u[3].yzw;
      float uFlareSize = u[4].x;
      float uSensitivity = u[4].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float3 base = tap(frame, f, p);
      float4 at = spot.read(uint2(0, 0));
      float2 light = float2(unpack16(at.rg), unpack16(at.ba)) * uSize;
      float bright = unpack16(spot.read(uint2(1, 0)).rg);
      float threshold = 1.0 - 0.4 * uSensitivity;
      float shown = uIntensity * smoothstep(threshold - 0.25, threshold, bright);
      if (shown <= 0.0) {
        target.write(float4(base, 1.0), gid);
        return;
      }
      float l = max(uSize.x, uSize.y);
      float s = l * uFlareSize;
      float2 d = p - light;
      float r = length(d);
      float glow = exp(-r * r / (0.0009 * s * s)) + 0.35 * exp(-r / (0.07 * s));
      float c = abs(cos(3.0 * atan2(d.y, abs(d.x) + 0.001)));
      float c4 = c * c * c * c;
      float star = 0.45 * c4 * c4 * c4 * exp(-r / (0.06 * s));
      float streak = 0.8 * exp(-abs(d.y) / (0.004 * s)) * exp(-abs(d.x) / (0.28 * s));
      float edge = (r - 0.16 * s) / (0.018 * s);
      float ring = 0.22 * exp(-edge * edge);
      float2 axis = 0.5 * uSize - light;
      float3 ghosts = float3(0.35, 1.0, 0.55) * 0.12 * ghost(p, light + 0.45 * axis, 0.035 * s);
      ghosts += float3(1.0, 0.75, 0.4) * 0.22 * ghost(p, light + 0.8 * axis, 0.012 * s);
      ghosts += float3(0.7, 0.45, 1.0) * 0.08 * ghost(p, light + 1.3 * axis, 0.08 * s);
      ghosts += float3(0.4, 0.65, 1.0) * 0.06 * ghost(p, light + 1.7 * axis, 0.13 * s);
      ghosts += float3(1.0, 0.5, 0.3) * 0.12 * ghost(p, light + 2.0 * axis, 0.045 * s);
      float3 flare = uColor * (glow + star + streak) + ring * spectrum(0.33 - 0.33 * clamp(edge, -1.0, 1.0)) + ghosts;
      float3 lit = clamp(flare * shown, 0.0, 1.0);
      target.write(float4(1.0 - (1.0 - base) * (1.0 - lit), 1.0), gid);
    }
    """
}
