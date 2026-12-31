import CryptoKit
import Foundation
import Metal
import divine_video_player
import pro_video_editor

/// A shader effect the effect catalog loaded (#12856): the text of its shader
/// is in a file on the device, not in the app.
///
/// The file holds `float3 effect(float2 p)`, the colour of the pixel at `p`,
/// with any functions and constants it needs. ``ShaderFileText`` says what it
/// can read and puts the rest of the kernel around it. The Android
/// `ShaderFileVideoEffect` does the same with the effect's GLSL text.
///
/// Its params, from the Dart `CustomVideoEffect`, are `shaderPath`, the file,
/// `shaderInputs`, the effect's settings as the shader reads them, `intensity`
/// (0–1), `centerX` and `centerY` and the `centerPath` that moves them, and the
/// `fadeInUs`, `fadeOutUs` and `durationUs` that fade its strength in and out.
final class ShaderFileVideoEffect: ShaderVideoEffect {
  /// The id every loaded shader effect is drawn under, as the Dart editor
  /// names it.
  static let id = "divine.shaderFile"

  enum Failure: Error {
    case noFile
    case unreadableInputs
    case noMetal
    case doesNotCompile(Error)
  }

  /// Its kernel, or `nil` for one that cannot be read or does not compile,
  /// which leaves the picture as it is: throwing while a frame is drawn would
  /// stop the whole preview or the export.
  let text: ShaderFileText?

  private let intensity: Double
  private let fade: EffectFade
  private let center: EffectCenter

  init(params: [String: Any]) {
    do {
      text = try Self.compile(params: params)
    } catch {
      NSLog("❌ ShaderFileVideoEffect: a loaded shader effect does not draw: \(error)")
      text = nil
    }
    intensity = Self.readIntensity(params)
    fade = EffectFade.read(params)
    center = EffectCenter.read(params)
    super.init(function: text?.function ?? "", source: text?.source ?? "")
  }

  /// Its kernel, compiled. Throws ``Failure/doesNotCompile(_:)`` for a shader
  /// Metal refuses, and another error when it could not get that far.
  static func compile(params: [String: Any]) throws -> ShaderFileText {
    let text = try ShaderFileText(params: params)
    guard let device = MTLCreateSystemDefaultDevice() else { throw Failure.noMetal }
    do {
      _ = try ShaderVideoEffectKernel.pipeline(
        for: device, function: text.function, source: text.source)
    } catch {
      throw Failure.doesNotCompile(error)
    }
    return text
  }

  /// Registers the effect for exports and for the editor preview.
  static func register() {
    CustomVideoEffects.register(id) { params in ShaderFileVideoEffect(params: params) }
    VideoFrameEffects.register(id) { params in ShaderFileVideoEffect(params: params) }
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let intensity = self.intensity * fade.at(effectTimeUs)
    guard let text, intensity > 0 else { return nil }
    return [intensity, Double(effectTimeUs) / 1_000_000] + center.at(effectTimeUs)
      + text.inputs.flatMap(\.padded)
  }
}

/// A setting of a loaded shader effect as its shader reads it: a number under
/// `name`, or a colour as red, green and blue from 0 to 1.
struct ShaderFileInput {
  let name: String
  let values: [Double]

  /// Its values as one `float4` of the kernel's buffer.
  var padded: [Double] { values + [Double](repeating: 0, count: 4 - values.count) }

  /// `p` and a setting's key, as `inputName` in the Dart `ShaderSetting` writes
  /// it.
  private static let namePattern = #"^p[A-Z][A-Za-z0-9]{0,30}\z"#

  /// The inputs a channel sends: a list of maps of a `name` and its `values`.
  static func list(_ value: Any?) throws -> [ShaderFileInput] {
    try (value as? [Any] ?? []).map { entry in
      guard let map = entry as? [String: Any], let name = map["name"] as? String,
        name.range(of: namePattern, options: .regularExpression) != nil,
        let values = (map["values"] as? [Any])?.compactMap({ ($0 as? NSNumber)?.doubleValue }),
        values.count == 1 || values.count == 3
      else { throw ShaderFileVideoEffect.Failure.unreadableInputs }
      return ShaderFileInput(name: name, values: values)
    }
  }
}

/// The kernel around the text of a loaded shader effect.
///
/// The text defines `float3 effect(float2 p)`, which returns the colour of the
/// pixel at `p`, in pixels of the frame with y up from the bottom left. It can
/// read:
///
/// - `tap(float2 q)`: the frame's colour at a point in pixels, clamped to its
///   edge
/// - `uSize`: the frame's size in pixels
/// - `uCenter`: where the effect sits, in pixels
/// - `uIntensity`: how strong it is, above 0 and up to 1
/// - `uTime`: the seconds since it started
/// - each setting under `p` and its key, so `speed` as `pSpeed`: a `float`, or
///   a `float3` for a colour
///
/// It stands inside a struct whose members those are, so its functions reach
/// them as Android's reach their uniforms, and the names GLSL has for vectors,
/// `mod` and `atan` are there too: an effect's GLSL text usually compiles here
/// as it is.
///
/// At an intensity of 0 the frame is left as it is, without the effect. This is
/// what `kind: "shader1"` of the effect catalog means, so once an effect is
/// published it must not change: installed apps and drafts hold texts written
/// for it. The Kotlin `ShaderFileText` is the same for GLSL, and
/// `tools/check_shader_effect.dart` reads both templates.
struct ShaderFileText {
  /// The name of its kernel, which differs for every text: pipelines are kept
  /// by it.
  let function: String
  let source: String
  let inputs: [ShaderFileInput]

  /// Reads the file and the inputs `params` name.
  init(params: [String: Any]) throws {
    guard let path = params["shaderPath"] as? String else {
      throw ShaderFileVideoEffect.Failure.noFile
    }
    self.init(
      effect: try String(contentsOfFile: path, encoding: .utf8),
      inputs: try ShaderFileInput.list(params["shaderInputs"]))
  }

  init(effect: String, inputs: [ShaderFileInput]) {
    let declarations = inputs.map { input in
      "\(input.values.count == 1 ? "float" : "float3") \(input.name);"
    }
    let arguments = inputs.enumerated().map { index, input in
      "u[\(index + 4)].\(input.values.count == 1 ? "x" : "xyz"),"
    }
    let body = Self.template
      .replacingOccurrences(of: "//INPUTS//", with: declarations.joined(separator: "\n"))
      .replacingOccurrences(of: "//ARGUMENTS//", with: arguments.joined(separator: "\n"))
      .replacingOccurrences(of: "//EFFECT//", with: effect)
    let hash = SHA256.hash(data: Data(body.utf8)).map { String(format: "%02x", $0) }.joined()
    let function = "divineShaderFile_\(hash)"
    self.function = function
    source = body.replacingOccurrences(of: "divineShaderFile_", with: function)
    self.inputs = inputs
  }

  private static let template = """
    using vec2 = float2;
    using vec3 = float3;
    using vec4 = float4;
    using mat2 = float2x2;
    using mat3 = float3x3;

    static float mod(float x, float y) { return x - y * floor(x / y); }
    static float2 mod(float2 x, float y) { return x - y * floor(x / y); }
    static float2 mod(float2 x, float2 y) { return x - y * floor(x / y); }
    static float3 mod(float3 x, float y) { return x - y * floor(x / y); }
    static float3 mod(float3 x, float3 y) { return x - y * floor(x / y); }
    static float atan(float y, float x) { return atan2(y, x); }

    struct ShaderFileEffect {
      texture2d<float, access::sample> uFrame;
      Frame uLayout;
      float2 uSize;
      float2 uCenter;
      float uIntensity;
      float uTime;
      //INPUTS//

      float3 tap(float2 q) { return ::tap(uFrame, uLayout, q); }

      //EFFECT//
    };

    kernel void divineShaderFile_(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      ShaderFileEffect drawn = {
        frame,
        f,
        f.size,
        float2(u[3].z, 1.0 - u[3].w) * f.size,
        u[3].x,
        u[3].y,
        //ARGUMENTS//
      };
      float2 p = pixelOf(u, gid, target.get_height());
      float3 color = drawn.effect(p);
      target.write(float4(clamp(color, 0.0, 1.0), 1.0), gid);
    }
    """
}
