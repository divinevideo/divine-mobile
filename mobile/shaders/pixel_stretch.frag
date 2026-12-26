// The pixel stretch, for its tile in the video editor's effects picker.
//
// The renderers draw the effect natively, with `PixelStretchVideoEffect` on
// Android, iOS and macOS, with the same shader: past a cut line across the
// picture, every pixel shows the colour the cut line has in its column (or
// row), so that one line's colours smear in long streaks to the edge of the
// frame. The cut line drifts slowly back and forth with the time since the
// effect started, and blends back to where it began over the effect's window,
// so an effect over the whole video loops without a jump.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How much of the streaks shows over the plain picture, 0 to 1.
uniform float uIntensity;

// Seconds since the effect started.
uniform float uTime;

// How long the effect's window lasts, in seconds.
uniform float uLoop;

// How much of the frame lies past the cut line, before it drifts.
uniform float uReach;

// How fast the cut line drifts, as a share of the default pace.
uniform float uSpeed;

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

// Two slow sine waves at unrelated paces, 7 s and 3.1 s at the default
// speed, from -1 to 1: where the cut line has drifted to `t` seconds in.
float drift(float t) {
  return 0.65 * sin(t * 0.8975979) + 0.35 * sin(t * 2.0268536);
}

// `extent` is how long the frame is along the streaks, `along` how far the
// pixel lies along them and `cut` how far the cut line does, in pixels. The
// cut line drifts up to 5% of the frame either way from where `uReach` puts
// it, less in a window shorter than 3 s; over the window its drift blends
// into the drift a window earlier, which is where it began when the window
// ends. Without a window, as on a tile, it holds still. A streak shows the cut
// line's colours averaged over a little of the frame along the streaks, 2%
// either way and weighted towards the line, so fine detail the line drifts
// over does not flicker across the whole streak. Its taps lie one pixel
// apart, 39 a side in a 1920-pixel frame, since taps further apart would all
// land on the same phase of stripes whose width they divide. Even at the
// fastest drift, stripes of any width then stay within the flash thresholds
// (`test/shaders/pixel_stretch_test.dart`).
void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  vec3 own = tap(p);
  float extent = abs(dot(uSize, uAxis.xy));
  float along = (dot(p / uSize, uAxis.xy) + uAxis.z) * extent;
  float t = uTime * uSpeed;
  float blend = uLoop > 0.0 ? smoothstep(0.0, uLoop, uTime) : 0.0;
  float wander = mix(drift(t), drift(t - uLoop * uSpeed), blend);
  float cut = (1.0 - uReach - 0.05 * clamp(uLoop / 3.0, 0.0, 1.0) * wander) * extent;
  vec3 color = own;
  if (along > cut) {
    vec2 onCut = p + (cut - along) * uAxis.xy;
    float span = extent * 0.02;
    float count = min(ceil(span), 39.0);
    vec2 gap = uAxis.xy * max(1.0, span / 39.0);
    vec3 streak = vec3(0.0);
    for (int i = 0; i <= 78; i++) {
      float k = float(i) - count;
      if (k > count) break;
      streak += (count + 1.0 - abs(k)) * tap(onCut + k * gap);
    }
    color = mix(own, streak / ((count + 1.0) * (count + 1.0)), uIntensity);
  }
  fragColor = vec4(color, 1.0);
}
