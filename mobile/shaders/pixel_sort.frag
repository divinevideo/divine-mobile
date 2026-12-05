// The pixel sort, for its tile in the video editor's effects picker.
//
// The renderers draw the effect natively, with `PixelSortVideoEffect` on
// Android, iOS and macOS, with the same shader: each column or row is cut
// into segments, about a quarter of the frame long and each starting at its
// own place, and the points of a segment at least as bright as the threshold
// are sorted from dark to bright, so the bright parts run into streaks. A
// still sorts the same way as a frame, so this is the native shader as it is.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How much of the sorted picture shows over the plain one, 0 to 1.
uniform float uIntensity;

// The luma a pixel needs to be sorted.
uniform float uThreshold;

// How long the segments are, as a share of the default quarter of the frame.
uniform float uLength;

// How far a point lies along the streaks, as a share of the frame from the
// edge they start at: dot(uv, uAxis.xy) + uAxis.z for a point uv in shares of
// the frame with y up; (0, -1, 1) when they run down. uAxis.xy is also the way
// along the streaks.
uniform vec3 uAxis;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

float hash(float n) {
  n = fract(n * 0.1031);
  n *= n + 33.33;
  n *= n + n;
  return fract(n);
}

// `t` is how far along the streaks the pixel lies, in pixels; a line is a
// column or row of a 1080p frame, and its hashes move and stretch its
// segments. `u` is where the pixel lies among the segment's points, `q` how
// many bright points lie before it, and `r` which of the sorted bright points
// it shows. A point's rank is how many bright points are darker, or as bright
// and before it.
void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  vec3 weights = vec3(0.299, 0.587, 0.114);
  float extent = abs(dot(uSize, uAxis.xy));
  float t = (dot(p / uSize, uAxis.xy) + uAxis.z) * extent;
  float line = floor(abs(dot(p, uAxis.yx)) * 1080.0 / min(uSize.x, uSize.y));
  float len = uLength * 0.25 * extent * (0.6 + 0.8 * hash(line + 517.5));
  float offset = hash(line + 0.5) * len;
  float start = floor((t + offset) / len) * len - offset;
  float u = (t - start) / len * 32.0;

  vec3 c[32];
  float y[32];
  float bright[32];
  float count = 0.0;
  float q = 0.0;
  for (int m = 0; m < 32; m++) {
    float at = start + (float(m) + 0.5) * len / 32.0;
    c[m] = tap(p + (at - t) * uAxis.xy);
    y[m] = dot(c[m], weights);
    bright[m] = at >= 0.0 && at < extent && y[m] >= uThreshold ? 1.0 : 0.0;
    count += bright[m];
    q += bright[m] * clamp(u - float(m), 0.0, 1.0);
  }

  vec3 own = tap(p);
  vec3 sorted = own;
  if (count > 0.0 && dot(own, weights) >= uThreshold) {
    float r = clamp(q - 0.5, 0.0, count - 1.0);
    float r0 = floor(r);
    float r1 = min(r0 + 1.0, count - 1.0);
    vec3 c0 = own;
    vec3 c1 = own;
    for (int j = 0; j < 32; j++) {
      if (bright[j] > 0.5) {
        float rank = 0.0;
        for (int k = 0; k < 32; k++) {
          rank += bright[k] * (y[k] < y[j] || (y[k] == y[j] && k < j) ? 1.0 : 0.0);
        }
        if (rank == r0) c0 = c[j];
        if (rank == r1) c1 = c[j];
      }
    }
    sorted = mix(c0, c1, r - r0);
  }
  fragColor = vec4(mix(own, sorted, uIntensity), 1.0);
}
