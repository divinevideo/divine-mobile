// ABOUTME: Maps the zoom across all back lenses onto one lens's own ratio
// ABOUTME: Used when the lens in use must stay, e.g. mid-take

package co.openvine.divine_camera

/**
 * The native zoom ratio that shows [virtualZoom] on a lens sitting at
 * [lensZoomRatio] times the main camera's view, kept to what that lens
 * offers ([minZoom]..[maxZoom]).
 *
 * [virtualZoom] is the zoom across all back lenses, 1x being the main
 * camera. A zoom that belongs to another lens is shown on the lens in use
 * when its range reaches it, and otherwise holds that lens at the nearer
 * end of its range, rather than taking the other lens's ratio.
 */
internal fun nativeZoomOnLens(
    virtualZoom: Float,
    lensZoomRatio: Float,
    minZoom: Float,
    maxZoom: Float,
): Float = (virtualZoom / lensZoomRatio).coerceIn(minZoom, maxZoom)

/**
 * The zoom across all back lenses that [nativeZoom] shows on a lens sitting
 * at [lensZoomRatio] times the main camera's view. [requestedZoom] comes back
 * unchanged when the lens applied it without clamping, so an exact request
 * is not reported with float noise.
 */
internal fun virtualZoomShown(
    requestedZoom: Float,
    lensZoomRatio: Float,
    nativeZoom: Float,
): Float = if (nativeZoom == requestedZoom / lensZoomRatio) {
    requestedZoom
} else {
    nativeZoom * lensZoomRatio
}
