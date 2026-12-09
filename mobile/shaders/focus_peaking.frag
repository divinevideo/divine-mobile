// Focus peaking for the recorder's manual focus slider.
//
// Paints the edges that are in focus red over the viewfinder while the
// manual focus slider is dragged. Neither platform has a peaking API, so the
// viewfinder runs this edge detector over the picture as drawn on screen;
// the recorder writes the raw camera frames, so the highlight never reaches
// a take.
//
// A Sobel filter over the luma of each pixel's 3x3 neighbourhood measures how
// steep the picture changes there. An edge in focus is steep across a pixel
// or two; the same edge out of focus spreads over many pixels and stays
// below the threshold. Sensor noise in low light stays below it as well.
//
// Flutter composites premultiplied, and the camera frames are opaque, so the
// highlight is blended in premultiplied form against the source alpha.

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;

uniform sampler2D uTexture;

out vec4 fragColor;

// Sobel magnitude where an edge starts to show, and where it shows fully.
const float kEdgeStart = 0.35;
const float kEdgeFull = 0.6;

// The highlight colour: a saturated red, which stands out on skin, foliage
// and sky alike.
const vec3 kPeakColor = vec3(1.0, 0.16, 0.16);

float luma(vec2 uv, vec2 offset, vec2 texel) {
  vec2 coord = clamp(uv + offset * texel, 0.5 * texel, 1.0 - 0.5 * texel);
  vec4 color = texture(uTexture, coord);
  vec3 rgb = color.a > 0.0 ? color.rgb / color.a : vec3(0.0);
  return dot(rgb, vec3(0.299, 0.587, 0.114));
}

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  vec2 texel = 1.0 / uSize;

  float topLeft = luma(uv, vec2(-1.0, -1.0), texel);
  float top = luma(uv, vec2(0.0, -1.0), texel);
  float topRight = luma(uv, vec2(1.0, -1.0), texel);
  float left = luma(uv, vec2(-1.0, 0.0), texel);
  float right = luma(uv, vec2(1.0, 0.0), texel);
  float bottomLeft = luma(uv, vec2(-1.0, 1.0), texel);
  float bottom = luma(uv, vec2(0.0, 1.0), texel);
  float bottomRight = luma(uv, vec2(1.0, 1.0), texel);

  float gx = (topRight + 2.0 * right + bottomRight) -
             (topLeft + 2.0 * left + bottomLeft);
  float gy = (bottomLeft + 2.0 * bottom + bottomRight) -
             (topLeft + 2.0 * top + topRight);
  float edge = smoothstep(kEdgeStart, kEdgeFull, length(vec2(gx, gy)));

  vec4 source = texture(uTexture, uv);
  fragColor = vec4(mix(source.rgb, kPeakColor * source.a, edge), source.a);
}
