import CoreGraphics
import CoreImage
import CoreText
import Foundation
import divine_video_player
import pro_video_editor

/// Emoji mosaic: the picture put together from small emoji, each the one whose
/// own colour comes closest to what the picture shows there.
///
/// Every other row is shifted by half a cell, and each cell picks one of the
/// three closest emoji, so no pattern repeats. Behind its emoji each cell keeps
/// the picture's colour, a little darker, which holds the picture together. The
/// emoji come from ``EmojiAtlas``, in the emoji font of the phone that draws
/// the effect.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
/// the picture turns into emoji) and `size` (0.5–2: how large they are, as a
/// share of the default). `fadeInUs`, `fadeOutUs` and `durationUs` fade its
/// strength in and out.
final class EmojiMosaicVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.emojiMosaic"

  private let intensity: Double
  private let fade: EffectFade
  private let scale: Double

  init(params: [String: Any]) {
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    scale = Self.readNumber(params, "size", fallback: 1, in: 0.5...2)
    super.init(function: Self.function, source: Self.source)
  }

  /// Registers the effect for exports and for the editor preview, and
  /// compiles its shader ahead of the first frame.
  static func register() {
    CustomVideoEffects.register(id) { params in EmojiMosaicVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in EmojiMosaicVideoEffect(params: params) }
    ShaderVideoEffectKernel.prepare(function: function, source: source)
  }

  /// Leaves the frame as it is without an atlas.
  override func values(effectTimeUs: Int64) -> [Double]? {
    let strength = intensity * fade.at(effectTimeUs)
    guard strength > 0, EmojiAtlas.image != nil else { return nil }
    return [strength, scale]
  }

  override func textures() -> [CIImage] {
    EmojiAtlas.image.map { [$0] } ?? []
  }

  static let function = "divineEmojiMosaic"

  /// `p` is in pixels with y up, from the bottom left, `s` is the shorter side
  /// and `c` a cell's side. The kernel is `shaders/emoji_mosaic.frag` line for
  /// line.
  static let source = """
    // The atlas at q, in its pixels from its top left.
    static float4 atlas(texture2d<float, access::sample> emoji, float2 q) {
      return emoji.sample(linearClamp, q / float2(768.0, 784.0));
    }

    kernel void divineEmojiMosaic(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> emoji [[texture(2)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f0 = frameOf(u);
      float2 uSize = f0.size;
      float uIntensity = u[3].x;
      float uScale = u[3].y;
      float2 p = pixelOf(u, gid, target.get_height());
      float s = min(uSize.x, uSize.y);
      float c = max(8.0, s / 24.0 * uScale);
      // Every other row is shifted by half a cell, so no gaps line up.
      float row = floor(p.y / c);
      float shift = fract(0.5 * row);
      float2 cell = float2(floor(p.x / c + shift), row);
      float2 middle = (cell + 0.5 - float2(shift, 0.0)) * c;
      float3 mean = float3(0.0);
      for (int i = 0; i < 9; i++) {
        float up = floor(float(i) / 3.0);
        mean += tap(frame, f0, middle + 0.33 * c * float2(float(i) - 3.0 * up - 1.0, up - 1.0));
      }
      mean /= 9.0;
      float3 step0 = floor(clamp(mean, 0.0, 1.0) * 15.0 + 0.5);
      float3 names = floor(atlas(emoji, float2(step0.b * 16.0 + step0.r + 0.5, 768.0 + step0.g + 0.5)).rgb * 255.0 + 0.5);
      float lot = fract(sin(dot(cell, float2(12.9898, 78.233))) * 43758.5453);
      float which = lot < 0.45 ? names.r : (lot < 0.75 ? names.g : names.b);
      float2 name = float2(which - 16.0 * floor(which / 16.0), floor(which / 16.0));
      float2 inCell = (p - middle) / c * 0.92 + 0.5;
      float4 seen = atlas(emoji, 48.0 * name + clamp(48.0 * float2(inCell.x, 1.0 - inCell.y), 0.5, 47.5));
      float3 back = mean * 0.88;
      // The emoji takes on a little of the cell's own light, so slopes stay smooth.
      float3 drawn = back * (1.0 - seen.a) + seen.rgb * (0.72 + 0.4 * dot(mean, float3(0.299, 0.587, 0.114)));
      target.write(float4(mix(tap(frame, f0, p), clamp(drawn, 0.0, 1.0), uIntensity), 1.0), gid);
    }
    """
}

/// The emoji the mosaic is made of, drawn once in this device's emoji font: 16
/// by 16 of them, and below them a table that names the three closest for each
/// of 16 x 16 x 16 colours, blue in 16 squares side by side, red across and
/// green down. A pixel of the table holds their numbers in red, green and blue.
///
/// Mirrors the Android `EmojiAtlas` and the Dart `emoji_atlas.dart`, which
/// draws the picker tile's.
enum EmojiAtlas {
  /// An emoji's side, in pixels.
  static let glyph = 48

  /// How many emoji lie across the atlas and down it.
  static let side = 16

  /// How many shades of each channel the table tells apart.
  static let shades = 16

  /// The size that draws an emoji 46 pixels wide, so none reaches the next
  /// cell.
  private static let fontSize: CGFloat = 37

  /// The emoji, in the atlas's order.
  static let emoji: [String] = """
    😀 😂 😍 🥳 😎 🤩 😴 🤢 🤮 🥶 🥵 😡 😈 👿 👻 💀
    👽 🤖 💩 🎃 😺 🙈 🐵 🐶 🐺 🦊 🦝 🐱 🦁 🐯 🐴 🦄
    🦓 🦌 🐮 🐷 🐗 🐭 🐹 🐰 🐻 🐨 🐼 🐸 🐲 🐔 🐧 🐦
    🐤 🦆 🦉 🦇 🐝 🐛 🦋 🐌 🐞 🐜 🦗 🕷 🦂 🐢 🐍 🦎
    🐙 🦑 🦐 🦀 🐡 🐠 🐟 🐬 🐳 🐋 🦈 🐊 🐅 🐆 🦍 🐘
    🦏 🐪 🦒 🐃 🐂 🐄 🐎 🐖 🐏 🐑 🐐 🐕 🐩 🐈 🐓 🦃
    🕊 🐇 🐁 🐀 🐿 🦔 🌵 🎄 🌲 🌳 🌴 🌱 🌿 ☘️ 🍀 🍃
    🍂 🍁 🍄 🌾 💐 🌷 🌹 🥀 🌺 🌸 🌼 🌻 🌞 🌝 🌚 🌕
    🌑 🌍 🌎 💫 ⭐️ 🌟 ✨ ⚡️ 🔥 🌪 🌈 ☀️ ⛅️ ☁️ 🌧 ❄️
    ⛄️ 💧 💦 🌊 🍏 🍎 🍐 🍊 🍋 🍌 🍉 🍇 🍓 🍈 🍒 🍑
    🥭 🍍 🥥 🥝 🍅 🍆 🥑 🥦 🥬 🥒 🌶 🌽 🥕 🥔 🍠 🥐
    🍞 🥖 🥨 🧀 🥚 🍳 🥞 🥓 🥩 🍗 🍔 🍟 🍕 🌭 🥪 🌮
    🌯 🥗 🍝 🍜 🍣 🍱 🍚 🍙 🍘 🍡 🍧 🍨 🍦 🥧 🧁 🍰
    🎂 🍮 🍭 🍬 🍫 🍿 🍩 🍪 🌰 🥜 🍯 🥛 ☕️ 🍵 🥤 🍺
    🍷 🍸 🍹 ⚽️ 🏀 🏈 ⚾️ 🎾 🏐 🎱 🏓 🎨 🎬 🎤 🎧 🎹
    🥁 🎷 🎸 🎻 🎲 🎯 🎳 🎮 🚗 🚕 🚙 🚌 🚓 🚑 🚒 🚜
    """.split(whereSeparator: \.isWhitespace).map(String.init)

  /// The atlas and its table as an image of exactly their values, the colours
  /// premultiplied, or `nil` when it could not be drawn.
  static let image: CIImage? = {
    let width = glyph * side
    let height = width + shades
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
      let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
      let data = context.data
    else { return nil }
    let font = CTFontCreateWithName("AppleColorEmoji" as CFString, fontSize, nil)
    for (index, emoji) in emoji.enumerated() {
      let line = CTLineCreateWithAttributedString(
        NSAttributedString(
          string: emoji,
          attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]))
      var ascent: CGFloat = 0
      var descent: CGFloat = 0
      let wide = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, nil))
      let cell = CGRect(
        x: index % side * glyph, y: height - (index / side + 1) * glyph, width: glyph, height: glyph)
      context.saveGState()
      context.clip(to: cell)
      context.textPosition = CGPoint(
        x: cell.midX - wide / 2, y: cell.midY - (ascent + descent) / 2 + descent)
      CTLineDraw(line, context)
      context.restoreGState()
    }
    // The bitmap's first row is its top.
    let pixels = data.bindMemory(to: UInt8.self, capacity: width * height * 4)
    for (index, names) in table(colours(UnsafePointer(pixels))).enumerated() {
      let at = ((width + index / (shades * shades)) * width + index % (shades * shades)) * 4
      for channel in 0..<3 { pixels[at + channel] = UInt8(names[channel]) }
      pixels[at + 3] = 255
    }
    return CIImage(
      bitmapData: Data(bytes: pixels, count: width * height * 4),
      bytesPerRow: width * 4,
      size: CGSize(width: width, height: height),
      format: .RGBA8,
      colorSpace: nil)
  }()

  /// Each emoji's own colour in the atlas's `pixels`, premultiplied RGBA: red,
  /// green and blue, and the share of its cell it covers, all from 0 to 1.
  private static func colours(_ pixels: UnsafePointer<UInt8>) -> [[Float]] {
    (0..<side * side).map { index in
      var sum = [0, 0, 0, 0]
      for y in 0..<glyph {
        let row = (index / side * glyph + y) * glyph * side + index % side * glyph
        for x in 0..<glyph {
          for channel in 0..<4 { sum[channel] += Int(pixels[(row + x) * 4 + channel]) }
        }
      }
      let cover = Float(max(sum[3], 1))
      return [
        Float(sum[0]) / cover, Float(sum[1]) / cover, Float(sum[2]) / cover,
        Float(sum[3]) / Float(255 * glyph * glyph),
      ]
    }
  }

  /// The three numbers each pixel of the table holds, row by row, for emoji of
  /// these `colours`.
  static func table(_ colours: [[Float]]) -> [[Int]] {
    let top = Float(shades - 1)
    return (0..<shades * shades * shades).map { index in
      closest(
        red: Float(index % shades) / top,
        green: Float(index / (shades * shades)) / top,
        blue: Float(index / shades % shades) / top,
        in: colours)
    }
  }

  /// The numbers of the three emoji of `colours` closest to a colour, the
  /// closest first: by how far their channels and their brightness lie from it,
  /// with a small advantage for one that fills more of its cell. One that fills
  /// less than 30% is never taken.
  static func closest(red: Float, green: Float, blue: Float, in colours: [[Float]]) -> [Int] {
    var names = [0, 0, 0]
    var far: [Float] = [.greatestFiniteMagnitude, .greatestFiniteMagnitude, .greatestFiniteMagnitude]
    for (index, colour) in colours.enumerated() where colour[3] > 0.3 {
      let dr = colour[0] - red
      let dg = colour[1] - green
      let db = colour[2] - blue
      let light: Float = 0.3 * dr + 0.59 * dg + 0.11 * db
      let channels: Float = 2 * dr * dr + 3 * dg * dg + 1.5 * db * db
      let distance: Float = channels + 3 * light * light + 0.12 * (1 - colour[3])
      guard let place = far.firstIndex(where: { distance < $0 }) else { continue }
      names.insert(index, at: place)
      names.removeLast()
      far.insert(distance, at: place)
      far.removeLast()
    }
    return names
  }
}
