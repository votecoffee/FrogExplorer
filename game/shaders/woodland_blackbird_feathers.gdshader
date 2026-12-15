shader_type spatial;

uniform int plumage = 0;

float shaft_streaks(vec2 uv, vec2 grid, float width) {
 vec2 p = uv * grid;
 p.x += 0.45 * mod(floor(p.y), 2.0) + 0.17 * sin(uv.y * 14.0 + uv.x * 29.0);
 vec2 origin = floor(p);
 float seed = fract(sin(dot(origin, vec2(24.381, 78.179))) * 41671.37);
 float drift = fract(sin(dot(origin, vec2(52.71, 8.41))) * 2351.09);
 vec2 cell = fract(p) - vec2(0.32 + 0.30 * seed, 0.35 + 0.28 * drift);
 float length_scale = mix(0.69, 1.22, seed);
 float distance_to_tip = abs(cell.y) / length_scale;
 float taper = (1.0 - smoothstep(0.18, 0.49, distance_to_tip)) * mix(0.65, 1.0, drift);
 float flank = width * (0.75 + 0.48 * seed) * (1.0 - 0.63 * distance_to_tip);
 return taper * (1.0 - smoothstep(flank * 0.51, flank * 1.16, abs(cell.x)));
}

void fragment() {
 vec3 tone = COLOR.rgb;
 float down = -cos(UV.x * TAU);
 if (plumage == 1) {
  // The outer lesser coverts form the red shoulder and narrow yellow border.
  float edge = 0.42 + 0.035 * cos(UV.x * TAU);
  float patch = smoothstep(0.06, 0.17, UV.y) * (1.0 - smoothstep(edge, edge + 0.038, UV.y));
  patch *= 1.0 - smoothstep(0.15, 0.74, down);
  vec3 epaulet = mix(vec3(0.58, 0.022, 0.008), vec3(0.71, 0.44, 0.080),
   smoothstep(edge - 0.062, edge - 0.027, UV.y));
  tone = mix(tone, epaulet, patch);
 } else if (plumage == 2) {
  float marks = shaft_streaks(vec2(UV.x + 0.009 * sin(UV.y * 23.0), UV.y), vec2(28.0, 4.0), 0.28);
  tone = mix(tone, vec3(0.064, 0.040, 0.024), marks * mix(0.51, 0.88, smoothstep(-0.4, 0.25, down)));
 } else if (plumage == 3) {
  float side = min(UV.x, 1.0 - UV.x);
  float arch = 0.209 - 0.049 * sin(UV.y * PI);
  float brow = 1.0 - smoothstep(0.012, 0.025, abs(side - arch));
  brow *= smoothstep(0.10, 0.31, UV.y) * (1.0 - smoothstep(0.74, 0.92, UV.y));
  float throat = smoothstep(0.54, 0.96, down) * (1.0 - smoothstep(0.60, 0.98, UV.y));
  tone = mix(tone, vec3(0.48, 0.32, 0.18), max(brow, throat) * 0.76);
  tone *= 1.0 - 0.42 * shaft_streaks(UV, vec2(31.0, 7.0), 0.16) * (1.0 - brow);
 } else if (plumage == 4) {
  tone = mix(tone, vec3(0.152, 0.088, 0.046), 0.43 * shaft_streaks(UV, vec2(19.0, 7.0), 0.31));
 }
 float barbs = sin(UV.y * 1627.0 + 3.0 * sin(UV.x * 123.0));
 float vane = sin(UV.y * 157.0 + 2.0 * cos(UV.x * 128.0));
 ALBEDO = tone * (1.0 + 0.045 * vane + 0.022 * barbs);
 ROUGHNESS = 0.75;
}
