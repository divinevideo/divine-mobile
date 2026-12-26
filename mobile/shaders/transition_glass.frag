// Broken glass: the outgoing clip cracks, and its shards fall away from the
// incoming one.
//
// This draws its tile in the video editor's transition picker. The renderers
// draw it natively, with `DivineClipTransitions` on Android, iOS and macOS,
// from the same shader.
//
// The shards are the cells around seeds scattered over a grid. For the first
// fifth cracks run out from where the glass was hit; then the shards come
// loose, those by the hit first, and fall back and down, turning and shrinking
// as they go. A pixel is drawn from the shard that has fallen least of those
// that cover it, which it finds by moving itself back along each shard's way.
//
// Distances are in pixels with y up, from the bottom left, as natively; Flutter
// counts y down, so it is flipped on the way in.

#include <flutter/runtime_effect.glsl>

// The size of the frames in pixels. Must be the first uniform.
uniform vec2 uSize;

// How far the transition is, from 0, only the outgoing clip, to 1, only the
// incoming one.
uniform float uProgress;

uniform sampler2D uOutgoing;
uniform sampler2D uIncoming;

out vec4 fragColor;

vec3 outgoing(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uOutgoing, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

vec3 incoming(vec2 q) {
  q = clamp(q, vec2(0.5), uSize - 0.5);
  return texture(uIncoming, vec2(q.x, uSize.y - q.y) / uSize).rgb;
}

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 p = vec2(fragCoord.x, uSize.y - fragCoord.y);
  float s = min(uSize.x, uSize.y);
  float k = uProgress;
  float cell = max(s / 4.2, max(uSize.x, uSize.y) / 9.0);
  vec2 hit = vec2(0.46, 0.58) * uSize;
  float span = length(max(hit, uSize - hit));
  float rows = ceil(uSize.y / cell);
  float columns = ceil(uSize.x / cell);
  vec3 color = incoming(p);
  float front = 10.0;
  // Every shard that may hang or fall over the pixel; the one that has fallen
  // least, and so is closest, hides the others.
  for (int j = 0; j < 9; j++) {
    if (float(j) >= rows) break;
    for (int i = 0; i < 9; i++) {
      if (float(i) >= columns) break;
      vec2 id = vec2(float(i), float(j));
      vec3 h = hash3(id + 3.0);
      vec2 seed = (id + 0.12 + 0.76 * h.xy) * cell;
      float near = length(seed - hit) / span;
      float t = max(k - 0.2 - 0.27 * near - 0.12 * h.z, 0.0);
      vec2 out0 = (seed - hit) / span;
      vec2 at = seed + vec2(0.5 * out0.x * t, 0.3 * out0.y * t - 4.2 * uSize.y / s * t * t) * s;
      float grow = 1.0 - 2.6 * t;
      if (grow <= 0.02) continue;
      vec2 d = (p - at) / grow;
      if (dot(d, d) > 2.6 * cell * cell) continue;
      if (t >= front) continue;
      float turn = 5.0 * (h.x - 0.5) * t;
      float tip = cos(min(4.5 * h.y * t, 1.35));
      float cs = cos(turn);
      float sn = sin(turn);
      vec2 q = seed + vec2(cs * d.x + sn * d.y, (cs * d.y - sn * d.x) / tip);
      if (t > 0.0 && (q.x < 0.0 || q.y < 0.0 || q.x > uSize.x || q.y > uSize.y)) continue;
      // The shard is what lies closer to its seed than to any other.
      vec2 home = floor(q / cell);
      float own = dot(q - seed, q - seed);
      float edge = 10.0 * s;
      bool mine = true;
      for (int n = 0; n < 9; n++) {
        vec2 other = home + vec2(float(n) - 3.0 * floor(float(n) / 3.0), floor(float(n) / 3.0)) - 1.0;
        if (other.x == id.x && other.y == id.y) continue;
        if (other.x < 0.0 || other.y < 0.0 || other.x >= columns || other.y >= rows) continue;
        vec2 o = (other + 0.12 + 0.76 * hash3(other + 3.0).xy) * cell;
        float gap = (dot(q - o, q - o) - own) / (2.0 * length(o - seed));
        if (gap < 0.0) {
          mine = false;
          break;
        }
        edge = min(edge, gap * grow);
      }
      if (!mine) continue;
      front = t;
      // Cracks run out from where it was hit, then the pieces shift apart.
      float cracked = smoothstep(0.0, 0.06, k / 0.2 - length(q - hit) / span);
      vec2 bent = 0.012 * s * cracked * (h.yz - 0.5);
      vec3 glass = outgoing(q + bent);
      float glare = 0.5 + 0.5 * sin(9.0 * h.z + 7.0 * t + 2.0 * dot(q - seed, vec2(0.8, 0.6)) / cell);
      glass *= 1.0 + cracked * (0.22 * (h.y - 0.5) - 0.12 * (1.0 - tip));
      glass += 0.2 * min(6.0 * t, 1.0) * glare * glare * glare;
      float line = 0.0035 * s;
      glass = mix(glass, vec3(0.9, 0.97, 1.0), 0.8 * cracked * (1.0 - smoothstep(0.35 * line, line, edge)));
      glass *= 1.0 - 0.35 * cracked * exp(-abs(edge - 2.0 * line) / line);
      color = glass;
    }
  }
  fragColor = vec4(color, 1.0);
}
