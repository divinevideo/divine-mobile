// The cube on a still, for its tile in the video editor's effects picker.
//
// The renderers draw the effect natively, with `VideoCubeVideoEffect` on
// Android, iOS and macOS. This is the same shader: the picture draws back, is
// one side of a block with the video on every side, turns once all the way
// round and comes back to fill the frame.
//
// The block is as deep as it is wide, `half` its half-size in pixels. The eye
// looks at it from `kEye` shorter sides in front of the front face, so at rest
// that face covers the frame to the pixel; `uBack` moves the block away. A
// ray through each of four points of the pixel is turned into the block's own
// axes and cut with its six planes, which smooths its edges. Behind it lies the
// picture itself, out of focus and dark, under a soft shadow.
//
// Distances are in pixels with y up, from the bottom left, as natively;
// Flutter counts y down, so it is flipped on the way in. `s` is the shorter
// side.

#include <flutter/runtime_effect.glsl>

// Engine-set: the size of the bound texture. Must be the first uniform.
uniform vec2 uSize;

// How far the block is turned about its upright axis, in radians.
uniform float uTurn;

// How far it is tipped towards the eye, in radians.
uniform float uTip;

// How far it has drawn back, in shorter sides; 0 leaves the picture alone.
uniform float uBack;

uniform sampler2D uTexture;

out vec4 fragColor;

vec3 tap(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uTexture, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

// How far the eye is from the front of the block, in shorter sides.
const float kEye = 2.6;

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  vec2 c = 0.5 * uSize;
  if (uBack <= 0.0) {
    fragColor = vec4(tap(p), 1.0);
    return;
  }
  // The room behind it.
  vec3 room = vec3(0.0);
  vec2 dir = vec2(1.0, 0.0);
  for (int i = 0; i < 20; i++) {
    room += tap(c + (p - c) * 0.8 + 0.2 * s * sqrt((float(i) + 0.5) / 20.0) * dir);
    dir = vec2(dir.x * -0.73736888 - dir.y * 0.67549029, dir.x * 0.67549029 + dir.y * -0.73736888);
  }
  vec2 q0 = (p - c) / uSize;
  room = room / 20.0 * (0.42 - 0.35 * dot(q0, q0));

  vec3 half0 = vec3(c.x, c.y, c.x);
  float cy = cos(uTurn);
  float sy = sin(uTurn);
  float cx = cos(uTip);
  float sx = sin(uTip);
  vec3 from = vec3(0.0, 0.0, half0.z + (kEye + uBack) * s);
  // Into the block's axes: undo the tip, then the turn.
  from = vec3(from.x, cx * from.y + sx * from.z, cx * from.z - sx * from.y);
  from = vec3(cy * from.x - sy * from.z, from.y, cy * from.z + sy * from.x);
  vec3 sum = vec3(0.0);
  for (int i = 0; i < 4; i++) {
    vec2 at = i == 0 ? vec2(-0.125, -0.375) : (i == 1 ? vec2(0.375, -0.125) : (i == 2 ? vec2(0.125, 0.375) : vec2(-0.375, 0.125)));
    vec3 ray = vec3(p + at - c, -kEye * s);
    ray = vec3(ray.x, cx * ray.y + sx * ray.z, cx * ray.z - sx * ray.y);
    ray = vec3(cy * ray.x - sy * ray.z, ray.y, cy * ray.z + sy * ray.x);
    vec3 safe = vec3(abs(ray.x) < 0.001 ? 0.001 : ray.x, abs(ray.y) < 0.001 ? 0.001 : ray.y, abs(ray.z) < 0.001 ? 0.001 : ray.z);
    vec3 inv = 1.0 / safe;
    vec3 t0 = -from * inv - abs(inv) * half0;
    vec3 t1 = -from * inv + abs(inv) * half0;
    float enter = max(max(t0.x, t0.y), t0.z);
    float leave = min(min(t1.x, t1.y), t1.z);
    if (enter > leave) {
      sum += room;
      continue;
    }
    vec3 hit = from + enter * safe;
    vec3 way = -sign(safe) * step(t0.yzx, t0.xyz) * step(t0.zxy, t0.xyz);
    vec2 on = abs(way.z) > 0.5 ? vec2(hit.x * way.z, hit.y) : (abs(way.x) > 0.5 ? vec2(-hit.z * way.x, hit.y) : vec2(hit.x, -hit.z * way.y));
    // The way the face looks, turned back towards the eye.
    vec3 seen = vec3(cy * way.x + sy * way.z, way.y, cy * way.z - sy * way.x);
    seen = vec3(seen.x, cx * seen.y - sx * seen.z, cx * seen.z + sx * seen.y);
    float light = mix(1.0, 0.36 + 0.66 * max(seen.z, 0.0) + 0.14 * seen.y - 0.1 * seen.x, min(4.0 * uBack, 1.0));
    vec3 face = tap(c + on) * light;
    // A thin bright line where two sides meet.
    vec2 rim = abs(way.z) > 0.5 ? half0.xy - abs(hit.xy) : (abs(way.x) > 0.5 ? half0.zy - abs(hit.zy) : half0.xz - abs(hit.xz));
    face += 0.16 * exp(-min(rim.x, rim.y) / (0.006 * s)) * min(4.0 * uBack, 1.0);
    sum += face;
  }
  fragColor = vec4(clamp(0.25 * sum, 0.0, 1.0), 1.0);
}
