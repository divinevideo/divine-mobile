import CoreImage
import Foundation
import divine_video_player
import pro_video_editor

/// Emoji rain: an emoji the creator picked falling over the picture, or
/// floating up it.
///
/// As the particles, the picture is covered by a grid of cells in three
/// layers, a far one with small, slow emoji and nearer ones with larger,
/// faster ones; each cell holds at most one emoji, swaying and rocking, placed
/// by a hash of the cell. The emoji is the picture the Dart editor drew of it
/// once, in the emoji font of the phone it was picked on, so the preview and
/// the export show the same emoji, and so does a draft opened on an Android
/// phone. It is read into an image of exactly the values its PNG holds, its
/// colours premultiplied, and sampled with four bilinear taps a pixel, as the
/// Android `EmojiRainVideoEffect` and the picker tile's
/// `shaders/emoji_rain.frag` read it.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// many of the cells hold an emoji), `emoji` (a map of the emoji's `text` and
/// its `image`: a square PNG, base64-encoded), `direction` (1 for the emoji to
/// fall, -1 for them to float up), `size` (0.5–2.5), `speed` (0.1–3) and
/// `wind` (-1–1), the last three as the particles read them. Without a
/// picture it leaves the frame as it is.
/// `fadeInUs`, `fadeOutUs` and `durationUs` fade the emoji in and out.
final class EmojiRainVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.emojiRain"

  private let intensity: Double
  private let fade: EffectFade
  private let scale: Double
  private let speed: Double
  private let wind: Double
  private let direction: Double
  private let picture: CIImage?

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2.5)
    speed = Self.readNumber(params, "speed", fallback: 1, in: 0.1...3)
    wind = Self.readNumber(params, "wind", fallback: 0, in: -1...1)
    direction = Self.readDirection(params)
    picture = Self.pictureData(params).flatMap { Self.exactImage(data: $0) }
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in EmojiRainVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in EmojiRainVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  /// The PNG of the emoji's picture in `params`, or `nil` when there is none
  /// or it is not base64.
  static func pictureData(_ params: [String: Any]) -> Data? {
    guard let emoji = params["emoji"] as? [String: Any],
      let image = emoji["image"] as? String, !image.isEmpty
    else { return nil }
    return Data(base64Encoded: image)
  }

  /// Leaves the frame as it is without a picture of the emoji.
  override func values(effectTimeUs: Int64) -> [Double]? {
    let fade = self.fade.at(effectTimeUs)
    guard picture != nil, intensity > 0, fade > 0 else { return nil }
    return [
      intensity, Double(effectTimeUs) / 1_000_000, scale, speed, wind, direction, fade,
    ]
  }

  override func textures() -> [CIImage] {
    picture.map { [$0] } ?? []
  }

  static let function = "divineEmojiRain"

  /// Sizes within a cell are in cells; `s` is the frame's shorter side. The
  /// kernel reads the picture top row first, the emoji's top. The hash is the
  /// particles'.
  static let source = """
    static float3 hash3(float2 p) {
      float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
      q += dot(q, q.yxz + 3.33);
      return fract((q.xxy + q.yzz) * q.zyx);
    }

    static float2 turn(float2 d, float angle) {
      float c = cos(angle);
      float n = sin(angle);
      return float2(c * d.x + n * d.y, c * d.y - n * d.x);
    }

    // The emoji's picture at u, from 0 to 1 across it with y up, transparent
    // outside it.
    static float4 emojiAt(texture2d<float, access::sample> emoji, float2 u) {
      if (u.x < 0.0 || u.x > 1.0 || u.y < 0.0 || u.y > 1.0) return float4(0.0);
      return emoji.sample(linearClamp, float2(u.x, 1.0 - u.y));
    }
    kernel void divineEmojiRain(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> emoji [[texture(2)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 uSize = f.size;
      float uIntensity = u[3].x;
      float uTime = u[3].y;
      float uScale = u[3].z;
      float uSpeed = u[3].w;
      float uWind = u[4].x;
      float uDirection = u[4].y;
      float uFade = u[4].z;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float t = uTime;
      float3 color = tap(frame, f, p);
      float drift = 0.3 * uWind;
      float rise = (uDirection < 0.0 ? 0.09 : -0.16) * uSpeed;
      for (int k = 0; k < 3; k++) {
        float depth = 0.55 + 0.225 * float(k);
        float cell = s * 0.32 * uScale * depth;
        float2 q = (p - float2(drift * depth * t * s, rise * depth * t * s)) / cell + float2(0.37 * float(k), 0.0);
        float2 id = floor(q) + float2(131.0, 71.0) * float(k);
        float3 h = hash3(id);
        if (h.z >= 0.5 * uIntensity) continue;
        float3 g = hash3(id + 17.0);
        float2 d = fract(q) - (0.25 + 0.5 * h.xy);
        d.x -= 0.08 * sin(t * (0.6 + 0.6 * g.x) + 6.2832 * g.y);
        float radius = 0.09 + 0.03 * g.z;
        float2 u = turn(d, 0.35 * sin(t * (0.8 + 0.8 * g.x) + 6.2832 * h.y)) / (2.0 * radius) + 0.5;
        float pixel = 0.25 / (2.0 * radius * cell);
        float4 e = 0.25 * (emojiAt(emoji, u + float2(-pixel, -pixel)) + emojiAt(emoji, u + float2(pixel, -pixel)) +
          emojiAt(emoji, u + float2(-pixel, pixel)) + emojiAt(emoji, u + float2(pixel, pixel)));
        float alpha = (0.7 + 0.3 * depth) * uFade;
        color = color * (1.0 - e.a * alpha) + e.rgb * alpha;
      }
      target.write(float4(color, 1.0), gid);
    }
    """
}
