shader_type spatial;

uniform sampler2D bark_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bark_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_color : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 bark_tint = vec3(0.62, 0.55, 0.46);
// Columns per material repeat, plates per meter, relief, and broken seams.
uniform vec4 bark_profile = vec4(9.0, 1.8, 0.46, 0.55);
// Species with distinctive bark use dedicated grain patterns.
uniform int hardwood_bark = 0;
uniform bool tube_uv = false;
uniform float tube_moss = 0.0;

// Length, base radius, and tip radius, in the cylinder's local meters.
instance uniform vec3 wood_size = vec3(1.0, 0.15, 0.10);
// Moss concentrated at the foot of a trunk, or spread over exposed roots and logs.
instance uniform vec2 moss_profile = vec2(0.0);
instance uniform bool cut_ends = false;
instance uniform float wood_decay : hint_range(0.0, 1.0) = 0.0;

varying vec3 wood_position;
varying float cap_face;
varying float upward;

void vertex() {
 wood_position = VERTEX;
 cap_face = abs(NORMAL.y);
 upward = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
}

vec3 end_grain(vec2 face) {
 float outer = length(face);
 vec2 growth_center = face - vec2(0.10, -0.08);
 float r = length(growth_center * vec2(1.08, 0.94));
 float distortion = 0.22 * sin(face.x * 11.4 + face.y * 7.3)
  + 0.14 * sin(face.x * 19.5 - face.y * 12.8);
 float annual = r * 10.5 + distortion;
 float band = abs(fract(annual) - 0.38);
 float annual_width = fwidth(annual);
 float rings = (1.0 - smoothstep(0.07, min(0.49, 0.19 + annual_width * 0.45), band))
  * (1.0 - smoothstep(0.16, 0.64, annual_width));
 vec3 grain = mix(vec3(0.35, 0.21, 0.108), vec3(0.68, 0.48, 0.265), smoothstep(0.1, 0.86, r));
 grain *= 0.95 + 0.05 * sin(face.x * 73.0 - face.y * 47.0);
 grain *= 1.0 - 0.22 * rings;
 // Drying checks follow the grain along two short radial splits.
 float check_a = (1.0 - smoothstep(0.008, 0.022, abs(face.y - 0.29 * face.x + 0.019 * sin(face.x * 37.0))))
  * smoothstep(0.20, 0.50, face.x);
 float check_b = (1.0 - smoothstep(0.008, 0.020, abs(face.x - 0.31 * face.y + 0.018 * sin(face.y * 28.0))))
  * smoothstep(0.38, 0.67, -face.y);
 grain *= 1.0 - 0.50 * max(check_a, check_b);
 return mix(grain, vec3(0.17, 0.109, 0.067), smoothstep(0.85, 0.98, outer + distortion * 0.07));
}

float bark_hash(vec2 cell) {
 vec3 p = fract(vec3(cell.xyx) * 0.1031);
 p += dot(p, p.yzx + 33.33);
 return fract((p.x + p.y) * p.z);
}

vec2 sycamore_plates(vec2 uv) {
 // Wrap the scale pattern at the cylindrical seam.
 vec2 point = uv * vec2(10.0, 3.45);
 point += vec2(0.24 * sin(uv.y * 10.3 + uv.x * TAU * 5.0),
  0.29 * cos(uv.y * 7.1 - uv.x * TAU * 7.0));
 point += 0.054 * vec2(sin(uv.x * TAU * 33.0 + uv.y * 39.0),sin(uv.x * TAU * 26.0 - uv.y * 43.0));
 vec2 cell = floor(point);
 vec2 local = fract(point);
 float nearest_distance = 9.0;
 float second = 9.0;
 float shade = 0.0;
 for (int y = -1; y <= 1; y++) {
  for (int x = -1; x <= 1; x++) {
   vec2 offset = vec2(float(x), float(y));
   vec2 id = cell + offset;
   id.x = mod(id.x, 10.0);
   float pattern = bark_hash(id);
   vec2 feature = vec2(pattern, bark_hash(id + 31.3)) * 0.79 + 0.10;
   vec2 delta = offset + feature - local;
   float distance = dot(delta, delta);
   if (distance < nearest_distance) {
    second = nearest_distance;
    nearest_distance = distance;
    shade = pattern;
   } else {
    second = min(second, distance);
   }
  }
 }
 return vec2(shade, second - nearest_distance);
}

void fragment() {
 bool marked_end = cut_ends && UV2.x > -0.55 && UV2.y > -0.55;
 bool end = !tube_uv && (marked_end || cap_face > 0.94);
 if (end && cut_ends) {
  float cap_radius = wood_position.y < 0.0 ? wood_size.y : wood_size.z;
  vec2 face = marked_end ? (UV2 * 2.0 - 1.0) : wood_position.xz / max(0.01, cap_radius);
  vec3 wood = end_grain(face);
  wood = mix(wood, wood * vec3(0.72, 0.77, 0.81), wood_decay);
  ALBEDO = marked_end ? wood * COLOR.rgb : wood;
  ROUGHNESS = 0.91;
 } else {
  // Whole repeats around the circumference hide the UV seam.
  float turns = max(1.0, floor(TAU * wood_size.y + 0.5));
  vec2 bark_uv = tube_uv ? vec2(UV.x, -UV.y)
   : (end ? wood_position.xz * 2.3 : vec2(UV.x * turns, -wood_position.y));
  float bend = sin(bark_uv.y * 7.33) * 0.17 + sin(bark_uv.y * 15.7) * 0.08;
  float column = bark_uv.x * bark_profile.x + bend;
  float track = sin(TAU * (column + 0.19 * sin(TAU * column)));
  float gap = smoothstep(0.64, 0.99, track);
  float split = cos(TAU * (bark_uv.y * bark_profile.y + 0.37 * sin(TAU * bark_uv.x * bark_profile.x)));
  float scales = smoothstep(0.80, 0.99, split + 0.14 * track);
  float ridge = (gap * (1.0 - bark_profile.w * 0.40 * max(0.0, split)) + scales * bark_profile.w * 0.68);
  vec2 displaced = bark_uv + vec2(0.013 * bend + track * 0.004, 0.009 * split);
  vec3 bark = texture(bark_color, displaced).rgb * bark_tint;
  if (tube_uv || wood_decay > 0.0) {
   bark *= mix(vec3(1.0), COLOR.rgb, 0.28);
  }
  bark *= mix(1.08, 0.54, clamp(ridge * bark_profile.z, 0.0, 1.0));
  bark *= 0.94 + 0.13 * sin(TAU * bark_uv.x * 3.0 + bark_uv.y * 4.1);
  float stripped = 0.0;
  if (wood_decay > 0.0) {
   float worn = 0.5 + 0.20 * sin(TAU * bark_uv.x * 1.0 + bark_uv.y * 5.1)
    + 0.17 * sin(TAU * bark_uv.x * 3.0 - bark_uv.y * 7.7)
    + 0.14 * cos(TAU * bark_uv.x * 5.0 + 0.9 * sin(bark_uv.y * 17.0));
   stripped = smoothstep(0.92 - 0.54 * wood_decay, 1.035 - 0.49 * wood_decay, worn);
   float fibers = 0.84 + 0.12 * sin(TAU * bark_uv.x * 47.0 + 0.29 * sin(bark_uv.y * 18.0));
   vec3 sapwood = mix(vec3(0.39, 0.28, 0.168), vec3(0.36, 0.35, 0.29), wood_decay);
   bark = mix(bark * (1.0 - wood_decay * 0.09), sapwood * fibers, stripped);
  }
  float root_height = wood_position.y + wood_size.x * 0.5;
  float region_height = tube_uv ? wood_position.y : root_height;
  vec2 grain_uv = vec2(UV.x, -bark_uv.y);
  float grain_depth = 1.0;
  vec2 grain_normal = vec2(0.0);
  if (hardwood_bark == 1) {
   float bands = sin(grain_uv.y * 21.7 + 0.82 * sin(grain_uv.x * TAU * 4.0));
   float streak = sin(grain_uv.x * TAU * 8.0 + 0.66 * sin(grain_uv.y * 2.81));
   float mottling = 0.5 + 0.31 * streak + 0.073 * bands;
   bark = mix(vec3(0.29, 0.30, 0.27), vec3(0.48, 0.48, 0.44), mottling);
   grain_depth = 0.20;
  } else if (hardwood_bark == 2) {
   float plank = grain_uv.x * 17.0 + 0.15 * sin(grain_uv.y * 7.1);
   float column = mod(floor(plank), 17.0);
   float offset = bark_hash(vec2(column, 53.0));
   float lengthwise = grain_uv.y * (1.18 + 0.77 * offset) + offset * 9.3;
   float widthwise = abs(fract(plank) - 0.5) * 2.0;
   float plate = fract(lengthwise + 0.071 * cos(plank * TAU));
   float lip = smoothstep(0.78, 0.95, plate) * (1.0 - smoothstep(0.73, 0.99, widthwise));
   float furrow = max(smoothstep(0.76, 0.99, widthwise), 1.0 - smoothstep(0.01, 0.105, plate));
   float fiber = 0.5 + 0.5 * sin(plank * TAU * 4.0 + 0.27 * sin(grain_uv.y * 29.1));
   vec3 shell = mix(vec3(0.21, 0.19, 0.16), vec3(0.42, 0.39, 0.33), 0.38 + 0.31 * offset + 0.24 * fiber);
   bark = mix(bark, shell + lip * vec3(0.15, 0.134, 0.10), 0.83);
   bark *= 1.0 - 0.52 * furrow;
   grain_normal = vec2(-0.10 * sign(fract(plank) - 0.5) * furrow, lip * 0.22);
   grain_depth = 0.74;
  } else if (hardwood_bark == 3) {
   vec2 plates = sycamore_plates(grain_uv);
   float old_bark = 1.0 - smoothstep(0.40, 3.1, region_height);
   float shell = smoothstep(0.34 - 0.23 * old_bark, 0.67 - 0.23 * old_bark, plates.x);
   vec3 ivory = mix(vec3(0.52, 0.55, 0.45), vec3(0.75, 0.75, 0.67), smoothstep(0.04, 0.42, plates.x));
   vec3 scale = mix(vec3(0.47, 0.46, 0.37), vec3(0.32, 0.30, 0.23), shell);
   float grain = dot(texture(bark_color, displaced * 2.9).rgb, vec3(0.25, 0.55, 0.20));
   bark = mix(ivory, scale, shell);
   bark *= (1.0 - 0.32 * old_bark) * (0.91 + 0.15 * grain);
   bark *= 0.86 + 0.14 * smoothstep(0.0, 0.055, plates.y);
   grain_depth = 0.27;
  } else if (hardwood_bark == 4) {
   float mature = tube_uv ? smoothstep(0.72, 1.0, COLOR.r) : 1.0;
   float fork = sin(grain_uv.y * 5.3 + TAU * grain_uv.x * 3.0);
   float seam = grain_uv.x * 16.0 + 0.22 * fork + 0.12 * sin(grain_uv.y * 13.1 + TAU * grain_uv.x * 5.0);
   float edge = fract(seam) - 0.5;
   float band = abs(edge) * 2.0;
   float plate = bark_hash(vec2(mod(floor(seam), 16.0), 34.0));
   float offset = 0.19 * sin(TAU * grain_uv.x * 9.0);
   float split_ridge = smoothstep(0.79, 0.995, sin(grain_uv.y * (5.9 + 1.5 * plate) + offset + 8.3 * plate));
   float broken = smoothstep(-0.68, 0.62, sin(grain_uv.y * (3.1 + 2.0 * plate) + 11.1 * plate));
   float furrow = smoothstep(0.67 + 0.13 * plate, 0.97, band + 0.08 * split_ridge) * (0.44 + 0.56 * broken);
   float grain = dot(texture(bark_color, displaced * vec2(1.8, 1.2)).rgb, vec3(0.29, 0.57, 0.14));
   vec3 gray = mix(vec3(0.23, 0.221, 0.198), vec3(0.40, 0.38, 0.33), 0.31 + 0.47 * plate + 0.22 * grain);
   vec3 young = vec3(0.24, 0.247, 0.19) * (0.78 + 0.48 * grain);
   vec3 ridged = mix(gray * (0.82 + 0.35 * grain), bark, 0.24);
   ridged *= 1.0 - 0.42 * furrow - 0.092 * split_ridge;
   bark = mix(young, ridged, mature);
   grain_normal = vec2(-sign(edge) * furrow * 0.12, split_ridge * 0.05) * mature;
   grain_depth = mix(0.19, 0.57, mature);
  }
  float near_ground = 1.0 - smoothstep(0.12, 0.82, root_height);
  float top_cover = 0.22 + 0.78 * smoothstep(-0.22, 0.66, upward);
  float cover = clamp(dot(moss_profile, vec2(near_ground, top_cover)) + tube_moss * top_cover, 0.0, 1.0);
  float moss = 0.0;
  if (cover > 0.015) {
   vec3 growth = texture(moss_color, bark_uv * vec2(3.0, 2.4)).rgb;
   float fringe = sin(TAU * bark_uv.x * 3.0) * sin(bark_uv.y * 13.0);
   float patches = smoothstep(0.017, 0.17, growth.g - 0.77 * growth.r + fringe * 0.10);
   moss = cover * patches;
   bark = mix(bark, growth * vec3(0.49, 0.60, 0.41), moss);
  }
  if (!end) {
   vec3 bumps = texture(bark_normal, displaced).rgb;
   bumps.xy += bark_profile.z * vec2(0.16 * cos(TAU * column), -0.10 * bark_profile.w * split) * (1.0 - moss);
   bumps.xy = mix(vec2(0.5), bumps.xy, grain_depth) + grain_normal * (1.0 - moss);
   NORMAL_MAP = bumps;
   NORMAL_MAP_DEPTH = mix(mix(0.67, 0.25, stripped), 0.24, moss);
  }
  ALBEDO = bark;
  ROUGHNESS = mix(0.87, 0.94, moss);
 }
 SPECULAR = 0.27;
}
