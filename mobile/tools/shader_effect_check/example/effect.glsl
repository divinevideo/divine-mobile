// Honeycomb: the picture in hexagonal cells, each in the colour of its middle,
// between lines a slow glint wanders along.
const float kRow = 1.7320508;

vec3 effect(vec2 p) {
  float cell = 0.07 * pSize * min(uSize.x, uSize.y);
  vec2 q = (p - uCenter) / cell;
  // The nearer of the two rows of middles a honeycomb is made of.
  vec2 s = vec2(1.0, kRow);
  vec2 a = q - s * (floor(q / s) + 0.5);
  vec2 b = q - s * floor(q / s + 0.5);
  vec2 d = dot(a, a) < dot(b, b) ? a : b;
  vec2 middle = p - d * cell;

  float edge = 0.5 - max(abs(d.x), dot(abs(d), 0.5 * s));
  float line = 1.0 - smoothstep(0.03, 0.07, edge);
  float glint = 0.5 + 0.5 * sin(dot(middle, vec2(2.0, 3.0)) / uSize.y + pSpeed * uTime);

  vec3 color = mix(tap(p), tap(middle), uIntensity);
  return mix(color, pColor, line * uIntensity * (0.4 + 0.4 * glint));
}
