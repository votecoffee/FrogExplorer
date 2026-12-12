shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

#include "res://shaders/woodland_water_wave.gdshaderinc"

uniform bool canopy = false;
uniform float wind_strength : hint_range(0.0, 0.25) = 0.14;
uniform sampler2D crown_leaves : source_color, filter_linear_mipmap, repeat_disable;
uniform float water_wave_scale = 0.0;
uniform vec2 water_wave_origin = vec2(0.0);
uniform bool free_floating = false;
uniform bool underwater_current = false;
uniform float submerged_stem_depth = 0.0;
uniform bool loose_stems = false;
uniform bool parallel_veins = false;
uniform float leaf_gloss : hint_range(0.0, 1.0) = 0.0;
uniform bool pitcher_veins = false;

void vertex() {
 vec3 world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 float gust = sin(dot(world_point.xz, vec2(0.24, 0.19)) - TIME * 1.15);
 float ripple = sin(dot(world_point, vec3(0.71, 0.83, -0.53)) - TIME * 2.37);
 float anchor = smoothstep(0.07, 1.02, VERTEX.y);
 float flutter = 0.0;
 if (canopy && UV2.y >= 0.0) {
  // The shoot bends slowly, while the outer leaves pivot farther from its axis.
  float along_shoot = UV2.x;
  float across_shoot = 2.0 * UV2.y - 1.0;
  anchor = 0.064 + 0.76 * along_shoot * along_shoot;
  float pulse = dot(world_point, vec3(1.14, 1.9, -1.72)) - TIME * 5.3;
  flutter = 0.24 * across_shoot * sin(pulse + along_shoot * 1.85);
 } else if (canopy) {
  anchor = 0.0;
 }
 vec3 breeze = wind_strength * anchor * vec3(0.61 * gust + 0.27 * ripple + flutter,
  (0.12 * gust + flutter) * 0.28, 0.42 * gust - 0.19 * ripple);
 if (underwater_current) {
  float bend = smoothstep(0.018, 0.53, VERTEX.y + submerged_stem_depth);
  float motion = loose_stems ? mix(0.24, 1.0, bend) : bend * bend;
  float flow = sin(dot(world_point.xz, vec2(0.38, 0.26)) - TIME * 0.63);
  float eddy = sin(dot(world_point.xz, vec2(-0.60, 0.45)) + TIME * 0.39);
  vec3 current = wind_strength * motion * vec3(0.68 * flow + 0.19 * eddy,
   0.09 * eddy, 0.44 * flow - 0.23 * eddy);
  // Stems modeled about the waterline transition from the current to wind above it.
  breeze = submerged_stem_depth > 0.0 ? mix(current, breeze, smoothstep(-0.15, 0.035, VERTEX.y)) : current;
 }
 if (water_wave_scale > 0.0) {
  float surface_motion = free_floating ? 1.0 : smoothstep(-0.45, 0.0, VERTEX.y);
  breeze.y += surface_motion * woodland_water_wave(world_point.xz + breeze.xz - water_wave_origin,
   water_wave_scale, TIME);
 }
 // Convert from a common world breeze to each plant's rotated and scaled mesh.
 vec3 model_x = MODEL_MATRIX[0].xyz;
 vec3 model_y = MODEL_MATRIX[1].xyz;
 vec3 model_z = MODEL_MATRIX[2].xyz;
 VERTEX += vec3(dot(breeze, model_x) / max(0.0001, dot(model_x, model_x)),
  dot(breeze, model_y) / max(0.0001, dot(model_y, model_y)),
  dot(breeze, model_z) / max(0.0001, dot(model_z, model_z)));
}

void fragment() {
 vec3 tone = COLOR.rgb;
 float coverage = 1.0;
 float cutoff = 0.39;
 float leaf_detail = 0.0;
 float transmission = 0.0;
 if (canopy && UV2.y >= 0.0) {
  vec4 spray = texture(crown_leaves, UV);
  tone *= 0.48 + 0.68 * spray.rgb;
  coverage = spray.a;
  // Preserve sparse needles in small mips and retain dark spaces between near leaves.
  float texel_span = dot(fwidth(UV), vec2(textureSize(crown_leaves, 0)));
  cutoff = mix(0.39, 0.16, smoothstep(1.8, 8.0, texel_span));
  leaf_detail = 0.62;
  transmission = 0.38 + 0.32 * spray.g;
 } else if (canopy) {
  // Modeled leaves and bracts in a canopy share the spray material.
  leaf_detail = 0.74;
  transmission = 0.53;
 } else if (pitcher_veins && UV2.y >= 0.0) {
  float tip = UV2.y;
  float main = UV2.x * 9.0 + 0.13 * sin(tip * 9.0 + UV2.x * 13.0);
  float branch = 9.8 * tip + 0.66 * sin(main * TAU + tip * 1.8) + 0.28 * sin(main * 1.9);
  float vein = abs(fract(main + 0.5) - 0.5);
  float cross_vein = abs(fract(branch + 0.5) - 0.5);
  float ribs = 1.0 - smoothstep(0.020, 0.072 + 0.5 * fwidth(main), vein);
  float net = 1.0 - smoothstep(0.013, 0.058 + 0.34 * fwidth(branch), cross_vein);
  float detail = 1.0 - smoothstep(0.18, 0.72, max(fwidth(main), fwidth(branch)));
  vec3 wine = tone * vec3(0.86, 0.36, 0.62) + vec3(0.047, 0.004, 0.018);
  tone = mix(tone * (0.88 + 0.17 * tip), wine, detail * max(0.86 * ribs, 0.49 * net));
  leaf_detail = 0.91;
  transmission = 0.49;
 } else if (UV2.y >= 0.0) {
  float signed_spread = UV2.x - 0.5;
  float spread = abs(signed_spread);
  float tip = clamp(UV2.y, 0.0, 1.0);
  float width = max(fwidth(UV2.x), 0.006);
  float rib = (1.0 - smoothstep(width, width * 2.1 + 0.013 * (1.0 - tip), spread))
   * (1.0 - smoothstep(0.08, 0.23, width));
  float veins = 6.2 * tip - (1.91 + 0.71 * tip) * pow(spread * 2.0, 0.68) + 0.13 * signed_spread;
  float vein_width = fwidth(veins);
  float bars = abs(fract(veins + 0.11 * sin(tip * 26.0)) - 0.5);
  float branches = (1.0 - smoothstep(0.013, 0.060 + min(0.11, vein_width), bars))
   * (1.0 - smoothstep(0.11, 0.36, vein_width)) * (1.0 - smoothstep(0.28, 0.5, spread));
  if (parallel_veins) {
   float lane = spread * 5.96;
   float lane_width = fwidth(lane);
   float rib_line = abs(fract(lane + 0.085 * sin(PI * tip)) - 0.5);
   branches = (1.0 - smoothstep(0.028, 0.097 + 0.60 * lane_width, rib_line))
    * (1.0 - smoothstep(0.13, 0.47, lane_width))
    * smoothstep(0.035, 0.21, tip) * (1.0 - smoothstep(0.79, 0.99, tip))
    * (1.0 - smoothstep(0.35, 0.49, spread));
  }
  float tissue = sin(UV2.x * 28.0 + tip * 12.0) * cos(tip * 27.0 - UV2.x * 21.0);
  float fine_grain = sin(UV2.x * 157.0 + tip * 83.0) * cos(tip * 123.0 - UV2.x * 98.0);
  float detail = 1.0 - smoothstep(0.012, 0.044, max(width, fwidth(tip)));
  float margin = smoothstep(0.31, 0.50, spread);
  tone *= 0.92 + 0.082 * tip + 0.064 * tissue + 0.023 * fine_grain * detail - 0.12 * margin;
  tone *= mix(vec3(1.0), vec3(1.23, 1.20, 1.08), max(0.56 * rib, 0.32 * branches));

  // The raised midrib catches light at close range and fades as leaves become subpixel.
  float relief = (0.00124 * rib + 0.00043 * branches + 0.00022 * tissue) * detail;
  vec3 dx = dFdx(VERTEX);
  vec3 dy = dFdy(VERTEX);
  vec3 rx = cross(dy, NORMAL);
  vec3 ry = cross(NORMAL, dx);
  float area = dot(dx, rx);
  vec3 gradient = (rx * dFdx(relief) + ry * dFdy(relief)) / max(abs(area), 0.000001);
  NORMAL = normalize(NORMAL - sign(area) * gradient);
  leaf_detail = 1.0 - 0.33 * margin - 0.12 * branches;
  transmission = (0.59 + 0.22 * tissue + 0.14 * tip) * (1.0 - 0.55 * rib);
 }
 float underside = smoothstep(0.10, 0.85, -(mat3(INV_VIEW_MATRIX) * NORMAL).y) * leaf_detail;
 ALBEDO = tone * mix(vec3(1.0), vec3(1.08, 1.04, 0.87), underside);
 // Fruit skin uses the unused UV2 row below the default wood and roots.
 bool fruit = UV2.y < -1.5;
 float wax = leaf_detail * leaf_gloss * (1.0 - 0.58 * underside);
 ROUGHNESS = fruit ? 0.34 : mix(mix(0.88, 0.65, leaf_detail) + 0.10 * underside, 0.34, wax);
 SPECULAR = fruit ? 0.47 : (mix(0.19, 0.31, leaf_detail) + 0.14 * wax) * (1.0 - 0.28 * underside);
 BACKLIGHT = tone * vec3(0.91, 1.09, 0.75) * (0.065 + 0.29 * transmission);
 ALPHA = coverage;
 ALPHA_SCISSOR_THRESHOLD = cutoff;
}
