import Foundation

/// Datamosh: the picture goes without a refresh for a few frames, and only
/// the motion carries it on, as a video does whose keyframe was cut out. So
/// what moves drags its pixels along with it, and where something moved
/// away, what was there before stays behind and smears into what comes next.
/// Mirrors the Android `DatamoshVideoEffect`.
///
/// The effect draws an earlier source frame, the reference, carried along by
/// the motion of every frame since, three steps of it: three passes find how
/// each block of the picture moved between the reference and the two frames
/// between it and now, and between those and the current frame, and each
/// pixel follows those blocks back to the reference. A block whose picture
/// changed beyond recognition, as across a cut, does not move, so the old
/// picture stays where it was. Every block moves as a whole, so the picture
/// tears along the block edges, as a broken video does.
///
/// The passes split the frame into a grid of about square blocks, ``gridSize``
/// along its longer side, and each block into 4 by 4 cells. The first stores
/// each cell's mean luma, of the current frame and the three earlier ones,
/// one frame per channel; the second the same for each block. The third
/// finds, for each block and each step back, where the block's picture came
/// from: it compares the 5 by 5 blocks around it with those up to ``reach``
/// blocks away in the older frame, then the block's 16 cells with those up
/// to 3 cells around the best place found. Each search takes the mean of its
/// candidates, weighed by how well each matches, `e^(-difference / 0.002)`
/// and then `e^(-difference / 0.001)`, so it settles on the best match and
/// still moves smoothly from one to the next. A block stays where it is when
/// its best match is not clearly better than staying, by more than an 8-bit
/// step of brightness, so a still picture does not shimmer; and when its
/// best match still differs by more than a fifth of how much its own cells
/// differ from each other, as across a cut or where it uncovers what was
/// behind something that moved. The passes keep their values in textures of
/// 8-bit channels, the vectors two channels each.
///
/// Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
/// far back the reference lies, from 3 to 12 frames, so how long the smears
/// last) and `fadeInUs`, `fadeOutUs` and `durationUs`, which mix the moshed
/// picture in from the plain one at the start of the effect's window and out
/// at its end; see ``EffectFade``. The reference is drawn, so it is kept
/// whole.
final class DatamoshVideoEffect: ShaderVideoEffect {
  /// The id the Dart `CustomVideoEffect` names.
  static let id = "divine.datamosh"

  /// How many earlier frames the effect reads, the oldest the reference.
  static let frames = 3

  /// How many blocks the grid has along the frame's longer side.
  static let gridSize = 60

  /// How many blocks away, in each direction, the first search looks.
  static let reach = 6

  private let fade: EffectFade
  private let offsets: [Int64]

  override var historyOffsetsUs: [Int64] { offsets }

  /// A point follows the motion block by block, so a point a pixel away can
  /// end up in another block: a smaller picture would show other smears.
  override var drawsSmaller: Bool { false }

  init(params: [String: Any]) {
    fade = EffectFade.read(params)
    offsets = Self.framesBack(Self.readIntensity(params)).map(TimeVideoEffects.frameOffsetUs)
    super.init(function: Self.function, source: Self.source)
  }

  /// How many frames back the earlier frames lie at `intensity`, newest
  /// first: the reference 3 to 12 frames back, and two frames a third and two
  /// thirds of the way there. Mirrors the Android
  /// `DatamoshVideoEffect.framesBackOf`.
  static func framesBack(_ intensity: Double) -> [Int] {
    let reference = Int((3 + 9 * min(1, max(0, intensity))).rounded())
    return (1...frames).map { k in Int((Double(k * reference) / Double(frames)).rounded()) }
  }

  /// How many blocks across and up a frame of `width` by `height` pixels is
  /// split into: ``gridSize`` along its longer side, and along the other as
  /// many as keep the blocks about square. Mirrors the Android
  /// `DatamoshMotion.gridOf`.
  static func grid(width: Int, height: Int) -> (across: Int, up: Int) {
    let longer = max(width, height, 1)
    let shorter = min(
      gridSize,
      max(1, Int((Double(gridSize) * Double(min(width, height)) / Double(longer)).rounded())))
    return width >= height ? (gridSize, shorter) : (shorter, gridSize)
  }

  override func values(effectTimeUs: Int64) -> [Double]? {
    let shown = fade.at(effectTimeUs)
    return shown > 0 ? [shown] : nil
  }

  override func passes(width: Int, height: Int) -> [ShaderVideoEffectKernel.Pass] {
    let (across, up) = Self.grid(width: width, height: height)
    return [
      .init(function: "divineDatamoshCells", width: 4 * across, height: 4 * up),
      .init(function: "divineDatamoshBlocks", width: across, height: up),
      .init(function: "divineDatamoshMotion", width: 3 * across, height: up),
    ]
  }

  static let function = "divineDatamosh"

  // In the motion pass, `top` is the smallest difference so far, and `sum`
  // and `at` add up each candidate's weight, and its offset times its
  // weight, both scaled to `top` as it falls; `still` is the difference if
  // the block stayed put, and `contrast` how much its own cells differ from
  // their mean.
  //
  // The passes' textures hold their first row at the top, while the shaders
  // count rows from the bottom, as Android's do: `row` turns one into the
  // other, and `sampleAt` reads a texture between its texels at a point in
  // texels counted from the bottom left, as Android's texture2D does.
  static let source = """
    static uint2 row(uint2 texel, uint height) {
      return uint2(texel.x, height - 1 - texel.y);
    }

    static float4 sampleAt(texture2d<float, access::sample> t, float2 c) {
      float2 uv = c / float2(t.get_width(), t.get_height());
      return t.sample(linearClamp, float2(uv.x, 1.0 - uv.y));
    }

    static float4 readAt(texture2d<float, access::sample> t, float2 texel) {
      float2 size = float2(t.get_width(), t.get_height());
      float2 c = clamp(texel, float2(0.0), size - 1.0);
      return t.read(row(uint2(c), t.get_height()));
    }

    static float2 pack16(float x) {
      float n = floor(clamp(x, 0.0, 1.0) * 65535.0 + 0.5);
      float high = floor(n / 256.0);
      return float2(high, n - 256.0 * high) / 255.0;
    }

    static float unpack16(float2 c) {
      float2 n = floor(c * 255.0 + 0.5);
      return (256.0 * n.x + n.y) / 65535.0;
    }

    kernel void divineDatamoshCells(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> earlier0 [[texture(2)]],
      texture2d<float, access::sample> earlier1 [[texture(3)]],
      texture2d<float, access::sample> earlier2 [[texture(4)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float2 cells = float2(target.get_width(), target.get_height());
      float2 cell = f.size / cells;
      float2 corner = float2(row(gid, target.get_height())) * cell;
      float3 weights = float3(0.299, 0.587, 0.114);
      float4 sum = float4(0.0);
      for (int b = 0; b < 4; b++) {
        for (int a = 0; a < 4; a++) {
          float2 q = corner + (float2(float(a), float(b)) + 0.5) * 0.25 * cell;
          sum += float4(
              dot(tap(frame, f, q), weights),
              dot(earlierAt(earlier0, f, q), weights),
              dot(earlierAt(earlier1, f, q), weights),
              dot(earlierAt(earlier2, f, q), weights));
        }
      }
      target.write(sum / 16.0, gid);
    }

    kernel void divineDatamoshBlocks(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> cells [[texture(5)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      float2 corner = float2(row(gid, target.get_height())) * 4.0;
      float4 sum = sampleAt(cells, corner + float2(1.0, 1.0));
      sum += sampleAt(cells, corner + float2(3.0, 1.0));
      sum += sampleAt(cells, corner + float2(1.0, 3.0));
      sum += sampleAt(cells, corner + float2(3.0, 3.0));
      target.write(sum / 4.0, gid);
    }

    kernel void divineDatamoshMotion(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> cells [[texture(5)]],
      texture2d<float, access::sample> blocks [[texture(6)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      float2 grid = float2(blocks.get_width(), blocks.get_height());
      float2 texel = float2(row(gid, target.get_height()));
      float pair = floor(texel.x / grid.x);
      float2 b = float2(texel.x - pair * grid.x, texel.y);
      float4 now = float4(float4(pair) == float4(0.0, 1.0, 2.0, 3.0));
      float4 before = float4(float4(pair + 1.0) == float4(0.0, 1.0, 2.0, 3.0));

      float near[25];
      for (int j = 0; j < 5; j++) {
        for (int i = 0; i < 5; i++) {
          near[j * 5 + i] = dot(readAt(blocks, b + float2(float(i - 2), float(j - 2))), now);
        }
      }
      float top = 1000.0;
      float sum = 0.0;
      float2 at = float2(0.0);
      for (int cy = -\(reach); cy <= \(reach); cy++) {
        for (int cx = -\(reach); cx <= \(reach); cx++) {
          float2 c = float2(float(cx), float(cy));
          float d = 0.0;
          for (int j = 0; j < 5; j++) {
            for (int i = 0; i < 5; i++) {
              d += abs(near[j * 5 + i]
                  - dot(readAt(blocks, b + float2(float(i - 2), float(j - 2)) - c), before));
            }
          }
          d /= 25.0;
          float next = min(top, d);
          float keep = exp((next - top) / 0.002);
          float w = exp((next - d) / 0.002);
          sum = sum * keep + w;
          at = at * keep + c * w;
          top = next;
        }
      }
      float2 coarse = 4.0 * at / sum;

      float own[16];
      float mean = 0.0;
      for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
          own[j * 4 + i] = dot(sampleAt(cells, 4.0 * b + float2(float(i), float(j)) + 0.5), now);
          mean += own[j * 4 + i] / 16.0;
        }
      }
      float contrast = 0.0;
      float still = 0.0;
      for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
          float2 c = 4.0 * b + float2(float(i), float(j)) + 0.5;
          contrast += abs(own[j * 4 + i] - mean) / 16.0;
          still += abs(own[j * 4 + i] - dot(sampleAt(cells, c), before)) / 16.0;
        }
      }
      top = 1000.0;
      sum = 0.0;
      at = float2(0.0);
      for (int cy = -3; cy <= 3; cy++) {
        for (int cx = -3; cx <= 3; cx++) {
          float2 c = coarse + float2(float(cx), float(cy));
          float d = 0.0;
          for (int j = 0; j < 4; j++) {
            for (int i = 0; i < 4; i++) {
              d += abs(own[j * 4 + i]
                  - dot(sampleAt(cells, 4.0 * b + float2(float(i), float(j)) + 0.5 - c), before));
            }
          }
          d /= 16.0;
          float next = min(top, d);
          float keep = exp((next - top) / 0.001);
          float w = exp((next - d) / 0.001);
          sum = sum * keep + w;
          at = at * keep + c * w;
          top = next;
        }
      }
      float trust = 1.0 - smoothstep(0.2, 0.4, top / (contrast + 0.005));
      float2 v = at / sum * trust * smoothstep(0.002, 0.006, still - top);
      float2 stored = (clamp(v, -31.0, 31.0) + 32.0) / 64.0;
      target.write(float4(pack16(stored.x), pack16(stored.y)), gid);
    }

    kernel void divineDatamosh(
      texture2d<float, access::sample> frame [[texture(0)]],
      texture2d<float, access::write> target [[texture(1)]],
      texture2d<float, access::sample> reference [[texture(4)]],
      texture2d<float, access::sample> motion [[texture(7)]],
      constant float4 *u [[buffer(0)]],
      uint2 gid [[thread_position_in_grid]]
    ) {
      if (gid.x >= target.get_width() || gid.y >= target.get_height()) return;
      Frame f = frameOf(u);
      float shown = u[3].x;
      float2 p = pixelOf(u, gid, target.get_height());
      float2 grid = float2(motion.get_width() / 3, motion.get_height());
      float2 cell = f.size / (4.0 * grid);
      float2 x = p;
      for (int k = 0; k < 3; k++) {
        float2 b = clamp(floor(x / (4.0 * cell)), float2(0.0), grid - 1.0);
        float4 m = motion.read(row(uint2(b + float2(float(k) * grid.x, 0.0)), motion.get_height()));
        x -= (float2(unpack16(m.rg), unpack16(m.ba)) * 64.0 - 32.0) * cell;
      }
      float3 now = tap(frame, f, p);
      float3 moshed = earlierAt(reference, f, clamp(x, float2(0.5), f.size - 0.5));
      target.write(float4(mix(now, moshed, shown), 1.0), gid);
    }
    """
}
