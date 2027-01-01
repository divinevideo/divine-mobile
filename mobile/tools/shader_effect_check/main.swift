// ABOUTME: Draws the two texts of a shader effect on this Mac, the GLSL one
// ABOUTME: with OpenGL and the Metal one with Metal, for check_shader_effect.dart.

import Foundation
import Metal
import OpenGL.GL3

/// What check_shader_effect.dart asks for, as JSON in the file the first
/// argument names.
struct Job: Decodable {
  struct Frame: Decodable {
    /// The kernel's values after the frame's layout: the intensity, the seconds
    /// and the centre, then four per setting.
    let values: [Float]
    /// Which of `pictures` it draws over.
    let picture: Int
  }

  let width: Int
  let height: Int
  /// Files of RGBA pixels, the top row first.
  let pictures: [String]
  let frames: [Frame]
  /// The name of each setting's uniform and how many values it has.
  let inputs: [Input]
  let glsl: String
  let metal: String
  let function: String
  /// Where the drawn frames go, as RGBA pixels one after another.
  let glslOutput: String
  let metalOutput: String

  struct Input: Decodable {
    let name: String
    let count: Int
  }
}

struct Failed: Error, CustomStringConvertible {
  let description: String
  init(_ description: String) { self.description = description }
}

func pixels(of path: String, width: Int, height: Int) throws -> [UInt8] {
  let data = try Data(contentsOf: URL(fileURLWithPath: path))
  guard data.count == width * height * 4 else { throw Failed("\(path): wrong size") }
  return [UInt8](data)
}

func flipped(_ bytes: [UInt8], width: Int, height: Int) -> [UInt8] {
  let row = width * 4
  return (0..<height).reversed().flatMap { bytes[($0 * row)..<(($0 + 1) * row)] }
}

/// Draws every frame with the GLSL text, as Android does.
func drawGlsl(_ job: Job, pictures: [[UInt8]]) throws -> Data {
  var attributes: [CGLPixelFormatAttribute] = [
    kCGLPFAOpenGLProfile, CGLPixelFormatAttribute(kCGLOGLPVersion_GL4_Core.rawValue),
    CGLPixelFormatAttribute(0),
  ]
  var format: CGLPixelFormatObj?
  var count: GLint = 0
  CGLChoosePixelFormat(&attributes, &format, &count)
  var context: CGLContextObj?
  guard let format, CGLCreateContext(format, nil, &context) == kCGLNoError, let context
  else { throw Failed("no OpenGL") }
  CGLSetCurrentContext(context)

  func compile(_ source: String, _ type: Int32) throws -> GLuint {
    let shader = glCreateShader(GLenum(type))
    source.withCString { text in
      var text: UnsafePointer<GLchar>? = text
      glShaderSource(shader, 1, &text, nil)
    }
    glCompileShader(shader)
    var compiled: GLint = 0
    glGetShaderiv(shader, GLenum(GL_COMPILE_STATUS), &compiled)
    if compiled == 0 {
      var log = [GLchar](repeating: 0, count: 8192)
      glGetShaderInfoLog(shader, 8192, nil, &log)
      throw Failed("GLSL: " + String(cString: log))
    }
    return shader
  }

  let program = glCreateProgram()
  glAttachShader(
    program,
    try compile(
      """
      #version 100
      attribute vec4 aFramePosition;
      varying vec2 vTexCoord;
      void main() {
        gl_Position = aFramePosition;
        vTexCoord = aFramePosition.xy * 0.5 + 0.5;
      }
      """, GL_VERTEX_SHADER))
  glAttachShader(program, try compile("#version 100\n" + job.glsl, GL_FRAGMENT_SHADER))
  glBindAttribLocation(program, 0, "aFramePosition")
  glLinkProgram(program)
  var linked: GLint = 0
  glGetProgramiv(program, GLenum(GL_LINK_STATUS), &linked)
  if linked == 0 {
    var log = [GLchar](repeating: 0, count: 8192)
    glGetProgramInfoLog(program, 8192, nil, &log)
    throw Failed("GLSL: " + String(cString: log))
  }
  glUseProgram(program)

  var vertexArray: GLuint = 0
  glGenVertexArrays(1, &vertexArray)
  glBindVertexArray(vertexArray)
  var buffer: GLuint = 0
  glGenBuffers(1, &buffer)
  glBindBuffer(GLenum(GL_ARRAY_BUFFER), buffer)
  let corners: [GLfloat] = [-1, -1, 1, -1, -1, 1, 1, 1]
  glBufferData(GLenum(GL_ARRAY_BUFFER), 32, corners, GLenum(GL_STATIC_DRAW))
  glEnableVertexAttribArray(0)
  glVertexAttribPointer(0, 2, GLenum(GL_FLOAT), 0, 0, nil)

  func texture(_ bytes: [UInt8]?) -> GLuint {
    var id: GLuint = 0
    glGenTextures(1, &id)
    glBindTexture(GLenum(GL_TEXTURE_2D), id)
    for (key, value) in [
      (GL_TEXTURE_MIN_FILTER, GL_LINEAR), (GL_TEXTURE_MAG_FILTER, GL_LINEAR),
      (GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE), (GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE),
    ] {
      glTexParameteri(GLenum(GL_TEXTURE_2D), GLenum(key), value)
    }
    glTexImage2D(
      GLenum(GL_TEXTURE_2D), 0, GL_RGBA8, GLsizei(job.width), GLsizei(job.height), 0,
      GLenum(GL_RGBA), GLenum(GL_UNSIGNED_BYTE), bytes)
    return id
  }
  // OpenGL's first row is the bottom one.
  let sources = pictures.map { texture(flipped($0, width: job.width, height: job.height)) }
  let target = texture(nil)
  var framebuffer: GLuint = 0
  glGenFramebuffers(1, &framebuffer)
  glBindFramebuffer(GLenum(GL_FRAMEBUFFER), framebuffer)
  glFramebufferTexture2D(
    GLenum(GL_FRAMEBUFFER), GLenum(GL_COLOR_ATTACHMENT0), GLenum(GL_TEXTURE_2D), target, 0)
  glViewport(0, 0, GLsizei(job.width), GLsizei(job.height))

  func set(_ name: String, _ values: [Float]) {
    let location = glGetUniformLocation(program, name)
    if location < 0 { return }
    switch values.count {
    case 1: glUniform1f(location, values[0])
    case 2: glUniform2f(location, values[0], values[1])
    default: glUniform3f(location, values[0], values[1], values[2])
    }
  }

  var drawn = Data()
  for frame in job.frames {
    glBindTexture(GLenum(GL_TEXTURE_2D), sources[frame.picture])
    set("uSize", [Float(job.width), Float(job.height)])
    set("uIntensity", [frame.values[0]])
    set("uTime", [frame.values[1]])
    set("uCenterShare", [frame.values[2], frame.values[3]])
    for (index, input) in job.inputs.enumerated() {
      let start = 4 + index * 4
      set(input.name, Array(frame.values[start..<(start + input.count)]))
    }
    glDrawArrays(GLenum(GL_TRIANGLE_STRIP), 0, 4)
    var bytes = [UInt8](repeating: 0, count: job.width * job.height * 4)
    glReadPixels(
      0, 0, GLsizei(job.width), GLsizei(job.height), GLenum(GL_RGBA), GLenum(GL_UNSIGNED_BYTE),
      &bytes)
    drawn.append(contentsOf: flipped(bytes, width: job.width, height: job.height))
  }
  guard glGetError() == GLenum(GL_NO_ERROR) else { throw Failed("GLSL: does not draw") }
  return drawn
}

/// Draws every frame with the Metal text, as iOS and macOS do.
func drawMetal(_ job: Job, pictures: [[UInt8]]) throws -> Data {
  guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue()
  else { throw Failed("no Metal") }
  let pipeline: MTLComputePipelineState
  do {
    let library = try device.makeLibrary(source: job.metal, options: nil)
    guard let function = library.makeFunction(name: job.function) else {
      throw Failed("no kernel \(job.function)")
    }
    pipeline = try device.makeComputePipelineState(function: function)
  } catch {
    throw Failed("Metal: \(error.localizedDescription)")
  }
  let descriptor = MTLTextureDescriptor.texture2DDescriptor(
    pixelFormat: .rgba8Unorm, width: job.width, height: job.height, mipmapped: false)
  descriptor.usage = [.shaderRead, .shaderWrite]
  descriptor.storageMode = .shared
  let region = MTLRegionMake2D(0, 0, job.width, job.height)
  let sources = pictures.map { bytes in
    let texture = device.makeTexture(descriptor: descriptor)!
    texture.replace(
      region: region, mipmapLevel: 0, withBytes: bytes, bytesPerRow: job.width * 4)
    return texture
  }
  let target = device.makeTexture(descriptor: descriptor)!
  let width = Float(job.width)
  let height = Float(job.height)

  var drawn = Data()
  for frame in job.frames {
    let values: [Float] =
      [0, 0, width, height, 0, 0, 0, 0, width, height, 1, 1] + frame.values
    let commands = queue.makeCommandBuffer()!
    let encoder = commands.makeComputeCommandEncoder()!
    encoder.setComputePipelineState(pipeline)
    encoder.setTexture(sources[frame.picture], index: 0)
    encoder.setTexture(target, index: 1)
    encoder.setBytes(values, length: values.count * 4, index: 0)
    encoder.dispatchThreads(
      MTLSize(width: job.width, height: job.height, depth: 1),
      threadsPerThreadgroup: MTLSize(width: pipeline.threadExecutionWidth, height: 1, depth: 1))
    encoder.endEncoding()
    commands.commit()
    commands.waitUntilCompleted()
    if let error = commands.error { throw Failed("Metal: \(error.localizedDescription)") }
    var bytes = [UInt8](repeating: 0, count: job.width * job.height * 4)
    target.getBytes(&bytes, bytesPerRow: job.width * 4, from: region, mipmapLevel: 0)
    drawn.append(contentsOf: bytes)
  }
  return drawn
}

do {
  let job = try JSONDecoder().decode(
    Job.self, from: Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1])))
  let pictures = try job.pictures.map {
    try pixels(of: $0, width: job.width, height: job.height)
  }
  let glsl = try drawGlsl(job, pictures: pictures)
  try glsl.write(to: URL(fileURLWithPath: job.glslOutput))
  let metal = try drawMetal(job, pictures: pictures)
  try metal.write(to: URL(fileURLWithPath: job.metalOutput))
} catch {
  FileHandle.standardError.write(Data("\(error)\n".utf8))
  exit(1)
}
