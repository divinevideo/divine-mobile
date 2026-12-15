import Foundation
import divine_video_player
import pro_video_editor

/// Tiny planet: the picture is rolled up into a little planet, its bottom
/// edge squeezed into the middle as the ground and its top edge running round
/// it as the sky.
///
/// Each pixel's distance from the middle picks a row of the picture and its
/// direction a column. The picture wraps the top half of the planet and its
/// mirror image the bottom half, so its left and right edges, which in an
/// ordinary video never match, meet themselves and the planet has no seam:
/// what stands in the middle of the picture stands on top of the planet and
/// hangs upside down below it. The planet is a circle in pixels, half the
/// shorter side across at the default size, so it stays round in a tall or a
/// wide frame. Its radius maps onto the height along a curve that gives the
/// sky more room than the ground, as a photo of a tiny planet does, more so as
/// the intensity rises. Beyond the top edge the sky goes on, mirrored back,
/// the further out the less of the picture's top it shows, up to 40% of it,
/// so a tall frame's corners show sky, never smeared edge pixels.
///
/// As the effect fades in the picture rolls up from flat: its rows bend into
/// ever tighter arcs around a centre that rises from far below the frame to
/// its middle, until the bottom edge closes into the planet's core; fading
/// out unrolls it.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// far the planet squeezes the ground into its middle), `size` (0.5–2: the
/// planet, as a share of half the shorter side), `angle` (-180–180: how far
/// it is turned clockwise, in degrees), `spin` (0–3: how many whole turns it
/// spins through over its window), `direction` (-1 to spin it anticlockwise)
/// and `durationUs`, how long its window lasts, so a spin over the whole
/// video ends where it began and loops without a jump. It turns with the time
/// since the effect started, so it stands at the same angle in the preview and
/// in the export, and nothing in it flashes. `fadeInUs` and `fadeOutUs` roll
/// it up and unroll it; see ``EffectFade``. Following the sound rolls it up
/// and flat, and its angle with it, while its spin keeps turning steadily.
final class TinyPlanetVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.tinyPlanet"

  private let intensity: Double
  private let fade: EffectFade
  // The spin rolls in and out with the fades alone: scaled by the sound, a
  // loud or quiet stretch late in the window would swing it several turns.
  private let spinFade: EffectFade
  private let size: Double
  private let turn: TinyPlanetTurn

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    spinFade = EffectFade.read(params.filter { $0.key != EffectFade.soundLevelsParam })
    size = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    turn = TinyPlanetTurn(params: params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in TinyPlanetVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in TinyPlanetVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    guard intensity > 0 else { return nil }
    let rolled = fade.at(effectTimeUs)
    let angle = turn.at(effectTimeUs, rolled: rolled, spun: spinFade.at(effectTimeUs))
    // Flattened by silence while it spins, the picture keeps turning.
    guard rolled > 0 || angle != 0 else { return nil }
    return [intensity, rolled, size, angle]
  }

  static let function = "divineTinyPlanet"

  /// `f` is how far the picture has rolled up. Its width wraps `span` radians
  /// of a circle around a centre `top` below where its top middle lands,
  /// which rises from the frame's top to the planet's; `band` is how far its
  /// bottom row lies inside its top one. As `f` shrinks towards 0 the circle
  /// grows without bound and both scales go back to 1, so the picture lies
  /// flat. `x` is the pixel's distance out from the centre, 0 at the bottom
  /// row and 1 at the top one, worked out without subtracting two large
  /// radii, which loses the pixel at a small `f`. `g` keeps the picture's own
  /// columns at their width and squeezes its mirrored continuation into the
  /// rest of the turn, so the two always meet without a seam below the
  /// planet. `mirrored` floors, as GLSL's `mod` does, rather than calling
  /// `fmod`, which keeps the sign of a negative row.
  static let source = """
    static float mirrored(float x) {
      return 1.0 - abs(1.0 - (x - 2.0 * floor(0.5 * x)));
    }

    kernel void divineTinyPlanet(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame fr = frameOf(u);
      float2 uSize = fr.size;
      float uIntensity = u[3].x;
      float uFade = u[3].y;
      float uRadius = u[3].z;
      float uAngle = u[3].w;
      float2 p = pixelOf(u, gid, target.get_height());
      float pi = 3.14159265;
      float f = max(uFade, 0.001);
      float radius = 0.5 * uRadius * min(uSize.x, uSize.y);
      float2 middle = 0.5 * uSize;
      float a = uAngle;
      float2 m = p - middle;
      p = middle + float2(cos(a) * m.x - sin(a) * m.y, sin(a) * m.x + cos(a) * m.y);
      float span = pi * f;
      float top = uSize.x * pow(pi * radius / uSize.x, f) / span;
      float band = top * (1.0 - pow(max(1.0 - f, 0.000001), pi * uSize.y / uSize.x));
      float2 e = p - float2(middle.x, mix(uSize.y, middle.y + radius, f));
      float dy = e.y + top;
      float r = length(float2(e.x, dy));
      float x = 1.0 + (dot(e, e) + 2.0 * e.y * top) / ((r + top) * band);
      float phi = abs(e.x) + abs(dy) < 0.0001 ? 0.0 : atan2(e.x, dy);
      float side = abs(phi);
      float halfSpan = 0.5 * span;
      float g = side <= halfSpan ? side / span : 0.5 + 0.5 * (side - halfSpan) / (pi - halfSpan);
      float uu = 0.5 + sign(phi) * g;
      float k = max(2.0 * uIntensity * f, 0.001);
      float v = atan(k * x) / atan(k);
      if (x > 1.0) {
        float slope = k / ((1.0 + k * k) * atan(k));
        v = 1.0 + 0.4 * 0.63662 * atan(1.5708 * slope * (x - 1.0) / 0.4);
      }
      float3 color = tap(frame, fr, float2(mirrored(uu), mirrored(v)) * uSize);
      target.write(float4(color, 1.0), gid);
    }
    """
}

/// How far the tiny planet is turned at a moment of its window, in radians
/// clockwise: its `angle`, plus `spin` whole turns, `direction` -1 the other
/// way, spread evenly over its `durationUs` window, or over
/// ``naturalWindowUs`` when it has none. Mirrors the Kotlin `TinyPlanetTurn`.
struct TinyPlanetTurn {
  /// The window the turns spread over when its length is unknown.
  static let naturalWindowUs: Double = 6_000_000

  private let angle: Double
  private let turns: Int
  private let direction: Double
  private let windowUs: Double

  init(params: [String: Any]) {
    angle = ShaderVideoEffect.readNumber(params, "angle", fallback: 0, in: -180...180) * .pi / 180
    turns = Int(ShaderVideoEffect.readNumber(params, "spin", fallback: 0, in: 0...3).rounded())
    direction = ShaderVideoEffect.readDirection(params)
    let duration = (params[EffectFade.durationParam] as? NSNumber)?.doubleValue ?? 0
    windowUs = duration.isFinite && duration > 0 ? duration : Self.naturalWindowUs
  }

  /// The planet's turn `effectTimeUs` after its window started, its angle
  /// scaled by `rolled` and its spin by `spun`, `rolled` unless given.
  func at(_ effectTimeUs: Int64, rolled: Double = 1, spun: Double? = nil) -> Double {
    if turns == 0 { return angle * rolled }
    let spin = 2 * .pi * direction * Double(turns) * (Double(effectTimeUs) / windowUs)
    let scaled = angle * rolled + spin * (spun ?? rolled)
    // Reduce mod 2*pi after scaling so whole turns never jump below 1.
    let turnsOut = scaled / (2 * .pi)
    return 2 * .pi * (turnsOut - turnsOut.rounded(.down))
  }
}
