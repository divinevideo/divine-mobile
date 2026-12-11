import Foundation
import divine_video_player
import pro_video_editor

/// Heartbeat: the picture pumps in a double pulse, a strong beat and a weaker
/// one, like a pounding heart in a tense moment, while a red vignette swells
/// in its corners with each.
///
/// How far it pumps and swells comes from ``HeartbeatPulse``, on the CPU. The
/// kernel zooms the picture in towards its middle by up to 4% on the lub at
/// the default punch, and darkens and reddens its corners: always a little
/// while the effect plays, deeper and slightly further in as the vignette
/// swells. Where the picture is dark the vignette glows red instead, so it
/// shows on any picture. The swell stays in the corners, so even at full
/// strength on the fastest beat it changes too little of the picture to
/// count as a flash.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// strong it is), `strikesUs`, when each beat starts, in microseconds after
/// the effect's start, `hitUs`, how long one beat lasts, and `punch` (0–2: how
/// far the picture pumps, as a share of the default). The Dart side times the
/// beats, on the beat of the music, once or again and again, as it does the
/// bass hits; see ``BassHits``. `fadeInUs`, `fadeOutUs` and `durationUs` soften
/// it towards the ends of the effect's window; see ``EffectFade``.
final class HeartbeatVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.heartbeat"

  private let intensity: Double
  private let punch: Double
  private let beatsUs: [Int64]
  private let beatUs: Int64
  private let fade: EffectFade

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    punch = HitLook(params, defaultColor: 0).punch
    beatsUs = LightningStrikes.strikes(params)
    beatUs = BassHits.hit(params, fallbackUs: HeartbeatPulse.beatUs)
    fade = EffectFade.read(params)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in HeartbeatVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in HeartbeatVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    guard strength > 0 else { return nil }
    guard
      let age = BassHits.age(
        hitsUs: beatsUs, hitUs: beatUs, animationUs: HeartbeatPulse.beatUs,
        effectTimeUs: effectTimeUs, fitToNextHit: true)
    else { return [strength, 0, 0] }
    return [strength, punch * HeartbeatPulse.pump(at: age), HeartbeatPulse.swell(at: age)]
  }

  static let function = "divineHeartbeat"

  /// `d` is 1 at the middle of each edge and about 1.41 in the corners,
  /// whatever the frame's shape. `k` is how far a pixel turns towards the
  /// vignette's red, and `luma` lets the red glow where the picture is dark.
  static let source = """
    kernel void divineHeartbeat(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float uPump = u[3].y;
      float uSwell = u[3].z;
      float2 p = pixelOf(u, gid, target.get_height());
      float2 m = uSize * 0.5;
      float zoom = 1.0 + 0.04 * uIntensity * uPump;
      float3 color = tap(frame, f, m + (p - m) / zoom);
      float d = length(p / uSize * 2.0 - 1.0);
      float mask = smoothstep(0.9 - 0.1 * uSwell, 1.42, d);
      float k = uIntensity * (0.45 + 0.35 * uSwell) * mask * mask;
      float luma = dot(color, float3(0.2126, 0.7152, 0.0722));
      color = color * mix(float3(1.0), float3(0.75, 0.08, 0.1), k) +
        float3(0.3, 0.0, 0.018) * (k * (1.0 - luma));
      target.write(float4(clamp(color, 0.0, 1.0), 1.0), gid);
    }
    """
}

/// How one beat of the heartbeat plays out. Mirrors the Android and Dart
/// `HeartbeatPulse`.
///
/// A beat is a lub-dub: a strong pulse, then, `dubSeconds` later, a weaker
/// one. Each pulse rises within a few hundredths of a second and dies away
/// over the next tenths. The picture pumps in with each (``pump(at:)``), the
/// dub `dubPump` as far as the lub, and the red vignette swells with each,
/// more slowly (``swell(at:)``). Both ease to nothing over the last fifth of a
/// second of the beat's `beatUs`, so one beat ends where the next starts.
enum HeartbeatPulse {
  /// How long one beat's own animation lasts: about 86 beats a minute.
  static let beatUs: Int64 = 700_000

  /// How long after the lub the dub comes.
  static let dubSeconds = 0.24

  /// How long each pulse takes to pump the picture in, and to swell the
  /// vignette, all the way.
  static let pumpRiseSeconds = 0.045
  static let swellRiseSeconds = 0.07

  /// How far the dub pumps the picture in, and swells the vignette, as shares
  /// of the lub.
  static let dubPump = 0.65
  static let dubSwell = 0.8

  /// When the beat starts easing to nothing.
  static let easeOutSeconds = 0.5

  /// How far the picture is pumped in `seconds` into the beat, 0 to 1.
  static func pump(at seconds: Double) -> Double {
    (pulse(seconds, rise: pumpRiseSeconds)
      + dubPump * pulse(seconds - dubSeconds, rise: pumpRiseSeconds)) * easeOut(seconds)
  }

  /// How far the vignette has swollen `seconds` into the beat, 0 to 1.
  static func swell(at seconds: Double) -> Double {
    min(
      1,
      pulse(seconds, rise: swellRiseSeconds)
        + dubSwell * pulse(seconds - dubSeconds, rise: swellRiseSeconds)) * easeOut(seconds)
  }

  /// A pulse `seconds` after it started that peaks at 1 after `rise` and dies
  /// away: none before it starts.
  private static func pulse(_ seconds: Double, rise: Double) -> Double {
    guard seconds > 0 else { return 0 }
    let x = seconds / rise
    return x * exp(1 - x)
  }

  /// 1 until `easeOutSeconds`, then down to 0 along a smoothstep by the end
  /// of the beat.
  private static func easeOut(_ seconds: Double) -> Double {
    let beatSeconds = Double(beatUs) / 1_000_000
    let t = min(1, max(0, (seconds - easeOutSeconds) / (beatSeconds - easeOutSeconds)))
    return 1 - t * t * (3 - 2 * t)
  }
}
