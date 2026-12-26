import CoreImage
import Foundation
import divine_video_player
import pro_video_editor

/// Lets the editor preview limit an effect to a shape (#11692).
///
/// The player hands each masked effect's `shapeMask` here; pro_video_editor's
/// `ShapeMaskMatte` draws it, so the preview limits the effect exactly where
/// the export does.
enum EffectShapeMasks {
  /// Registers the masks with the editor preview's player.
  static func register() {
    VideoFrameEffects.registerMasks { shapeMask in
      ShapeMaskMatte(arguments: shapeMask).map(Mask.init)
    }
  }

  private final class Mask: VideoFrameEffectMask {
    private let matte: ShapeMaskMatte

    init(_ matte: ShapeMaskMatte) {
      self.matte = matte
    }

    func blend(_ effected: CIImage, over image: CIImage, atKeyframeUs keyframeTimeUs: Int64)
      -> CIImage
    {
      let extent = image.extent
      // The matte starts at the origin; the frame need not.
      let alpha = matte.matte(atKeyframeUs: keyframeTimeUs, size: extent.size)
        .transformed(by: CGAffineTransform(translationX: extent.minX, y: extent.minY))
      return ShapeMaskMatte.blend(effected, over: image, matte: alpha)
    }
  }
}
