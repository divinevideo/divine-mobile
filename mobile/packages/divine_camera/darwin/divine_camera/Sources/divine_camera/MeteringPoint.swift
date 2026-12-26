// ABOUTME: Where the camera meters focus and exposure within its picture
// ABOUTME: Maps a tap on the portrait preview onto the landscape sensor

import CoreGraphics

/// Points of interest for focus and exposure, in the sensor's coordinates:
/// (0, 0) is the top left of the unrotated landscape picture.
public enum MeteringPoint {
    /// The middle of the picture, where a camera meters until a tap moves it.
    public static let center = CGPoint(x: 0.5, y: 0.5)

    /// The sensor point under a tap on the upright portrait picture.
    ///
    /// `isMirrored` tells whether the camera delivers that picture mirrored.
    /// The sensor never is, so x is flipped back first.
    public static func inPortrait(x: CGFloat, y: CGFloat, isMirrored: Bool) -> CGPoint {
        CGPoint(x: y, y: isMirrored ? x : 1 - x)
    }
}
