shader_type spatial;

uniform sampler2D bark_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bark_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bark_photo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 bark_photo_scale = vec3(2.0, 1.0, 1.0);
uniform bool use_bark_photo = false;
uniform float bark_photo_strength : hint_range(0.0, 1.0) = 1.0;
uniform vec3 bark_tint = vec3(0.62, 0.55, 0.46);
// Columns per material repeat, plates per meter, relief, and broken seams.
uniform vec4 bark_profile = vec4(9.0, 1.8, 0.46, 0.55);
// Species with distinctive bark use dedicated grain patterns.
uniform int hardwood_bark = 0;
uniform bool cottonwood_sapling = false;
uniform bool tube_uv = false;
uniform float tube_moss = 0.0;

// Length, base radius, and tip radius, in the cylinder's local meters.
instance uniform vec3 wood_size = vec3(1.0, 0.15, 0.10);
// Moss concentrated at the foot of a trunk, or spread over exposed roots and logs.
instance uniform vec2 moss_profile = vec2(0.0);
instance uniform bool cut_ends = false;
instance uniform float wood_decay : hint_range(0.0, 1.0) = 0.0;
// Floodwater height measured upward from the trunk's base.
instance uniform float flood_height = -1.0;
// Water height at the head of a sloping reach, world Z, slope and span.
instance uniform vec4 graded_waterline = vec4(0.0);

varying vec3 wood_position;
varying float cap_face;
varying float upward;
varying flat float photo_phase;
varying vec2 world_yz;

void vertex() {
 wood_position = VERTEX;
 cap_face = abs(NORMAL.y);
 upward = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
 photo_phase = fract(dot(MODEL_MATRIX[3].xz, vec2(0.124, 0.317)));
 world_yz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).yz;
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

float wrapped_bark_noise(vec2 uv, float circumference) {
 vec2 cell = floor(uv);
 vec2 blend = smoothstep(0.0, 1.0, fract(uv));
 float left = mod(cell.x, circumference);
 float right = mod(cell.x + 1.0, circumference);
 return mix(mix(bark_hash(vec2(left, cell.y)), bark_hash(vec2(right, cell.y)), blend.x),
  mix(bark_hash(vec2(left, cell.y + 1.0)), bark_hash(vec2(right, cell.y + 1.0)), blend.x), blend.y);
}

vec2 sycamore_plates(vec2 uv) {
 // Wrap the scale pattern at the cylindrical seam.
 vec2 point = uv * vec2(8.0, 2.85);
 point += vec2(0.32 * sin(uv.y * 7.1 + uv.x * TAU * 4.0),
  0.29 * cos(uv.y * 5.2 - uv.x * TAU * 6.0));
 point += 0.106 * vec2(sin(uv.x * TAU * 15.0 + uv.y * 19.0), sin(uv.x * TAU * 12.0 - uv.y * 20.1));
 point += 0.037 * vec2(sin(uv.x * TAU * 31.0 - uv.y * 32.0), sin(uv.x * TAU * 25.0 + uv.y * 27.4));
 vec2 cell = floor(point);
 vec2 local = fract(point);
 float nearest_distance = 9.0;
 float second = 9.0;
 float shade = 0.0;
 for (int y = -1; y <= 1; y++) {
  for (int x = -1; x <= 1; x++) {
   vec2 offset = vec2(float(x), float(y));
   vec2 id = cell + offset;
   id.x = mod(id.x, 8.0);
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
   float fibers = 0.84 + 0.12 * sin(TAU * bark_uv.x * 47.0 + 0.29 * sin(bark_uv.y * 18.0));
   vec3 sapwood = mix(vec3(0.39, 0.28, 0.168), vec3(0.36, 0.35, 0.29), wood_decay);
   if (flood_height >= 0.0) {
    float fragments = wrapped_bark_noise(vec2(UV.x * 51.0, bark_uv.y * 9.9), 51.0);
    float fibers_along_split = wrapped_bark_noise(vec2(UV.x * 113.0, bark_uv.y * 2.3), 113.0);
    worn += 0.23 * (fragments - 0.57);
    fibers = 0.69 + 0.23 * fibers_along_split + 0.19 * fragments;
    sapwood *= vec3(1.15, 1.07, 0.94);
   }
   stripped = smoothstep(0.92 - 0.54 * wood_decay, 1.035 - 0.49 * wood_decay, worn);
   bark = mix(bark * (1.0 - wood_decay * 0.09), sapwood * fibers, stripped);
  }
  float root_height = wood_position.y + wood_size.x * 0.5;
  float region_height = tube_uv ? wood_position.y : root_height;
  vec2 grain_uv = vec2(UV.x, -bark_uv.y);
  float grain_depth = 1.0;
  vec2 grain_normal = vec2(0.0);
  bool beech = hardwood_bark == 1;
  bool hickory = hardwood_bark == 2;
  bool sycamore = hardwood_bark == 3;
  bool basswood = hardwood_bark == 5;
  bool red_maple = hardwood_bark == 6;
  bool sugar_maple = hardwood_bark == 7;
  bool tulip = hardwood_bark == 8;
  bool white_oak = hardwood_bark == 9;
  bool hemlock = hardwood_bark == 10;
  bool white_pine = hardwood_bark == 11;
  bool white_cedar = hardwood_bark == 12;
  float bole_radius = mix(wood_size.y, wood_size.z, clamp(root_height / wood_size.x, 0.0, 1.0));
  // Tube profiles carry their actual taper. Root meshes without a profile use a mature side root.
  float bark_radius = tube_uv ? (UV2.x >= 0.0 ? UV2.x : 0.18) : bole_radius;
  float bark_maturity = 0.0;
  if (white_cedar) {
   bark_maturity = smoothstep(0.027, 0.21, bark_radius);
   float sway = 0.25 * sin(grain_uv.y * 2.6 + TAU * grain_uv.x * 5.0)
    + 0.12 * sin(grain_uv.y * 8.4 - TAU * grain_uv.x * 8.0);
   float lane = grain_uv.x * 23.0 + sway;
   float strip = bark_hash(vec2(mod(floor(lane), 23.0), 46.0));
   float flank = fract(lane) - 0.5;
   float furrow = smoothstep(0.29 + 0.09 * strip, 0.49, abs(flank));
   float thread = 0.5 + 0.5 * sin(TAU * (grain_uv.x * 118.0 + 0.65 * sway));
   float fibers = 0.83 + 0.17 * smoothstep(0.09, 0.78, thread);
   float wash = wrapped_bark_noise(grain_uv * vec2(13.0, 1.8), 13.0);
   vec3 young = vec3(0.316, 0.241, 0.183) * (0.94 + 0.16 * wash);
   vec3 old = mix(vec3(0.261, 0.201, 0.157), vec3(0.455, 0.426, 0.362), 0.32 + 0.36 * wash + 0.23 * strip);
   old *= fibers * (1.0 - 0.48 * furrow);
   bark = mix(young, old, bark_maturity);
   grain_normal = bark_maturity * vec2(-0.22 * sign(flank) * furrow, 0.025 * (wash - 0.5));
   grain_depth = mix(0.084, 0.71, bark_maturity);
  } else if (white_pine) {
   bark_maturity = smoothstep(0.048, 0.27, bark_radius);
   float wash = wrapped_bark_noise(grain_uv * vec2(10.0, 2.1), 10.0);
   float sway = 0.29 * sin(grain_uv.y * 5.0 + TAU * grain_uv.x * 3.0)
    + 0.16 * sin(grain_uv.y * 12.8 - TAU * grain_uv.x * 7.0);
   float lane = grain_uv.x * 13.0 + sway;
   float strip = bark_hash(vec2(mod(floor(lane), 13.0), 51.0));
   float edge = fract(lane) - 0.5;
   float scale_row = grain_uv.y * (0.94 + 0.42 * strip) + 15.3 * strip + 0.22 * sin(edge * 6.8);
   float tile = fract(scale_row);
   float shade = bark_hash(vec2(mod(floor(lane), 13.0), floor(scale_row)));
   float furrow = smoothstep(0.29 + 0.10 * strip, 0.49, abs(edge));
   float split = 1.0 - smoothstep(0.025, 0.14, min(tile, 1.0 - tile));
   vec3 young = vec3(0.322, 0.326, 0.282) * (0.91 + 0.22 * wash);
   vec3 old = mix(vec3(0.244, 0.172, 0.129), vec3(0.407, 0.358, 0.300), 0.24 + 0.40 * wash + 0.27 * shade);
   old *= 1.0 - 0.50 * furrow - 0.15 * split;
   bark = mix(young, old, bark_maturity);
   grain_normal = bark_maturity * vec2(-0.24 * sign(edge) * furrow, 0.08 * split);
   grain_depth = mix(0.095, 0.87, bark_maturity);
  } else if (hemlock) {
   bark_maturity = smoothstep(0.062, 0.29, bark_radius);
   float wash = wrapped_bark_noise(grain_uv * vec2(9.0, 2.73), 9.0);
   float sway = 0.21 * sin(grain_uv.y * 6.1 + TAU * grain_uv.x * 4.0)
    + 0.11 * sin(grain_uv.y * 19.0 - TAU * grain_uv.x * 5.0);
   float ridge = grain_uv.x * 12.0 + sway;
   float fiber = bark_hash(vec2(mod(floor(ridge), 12.0), 42.0));
   float crest = fract(ridge) - 0.50;
   float wall = smoothstep(0.28 + 0.06 * fiber, 0.49, abs(crest));
   float seam = fract(grain_uv.y * (1.28 + 0.48 * fiber) + 12.3 * fiber + sway * 0.29);
   float split = 1.0 - smoothstep(0.023, 0.143, min(seam, 1.0 - seam));
   float twig = 1.0 - smoothstep(0.0025, 0.013, bark_radius);
   float fine_grain = wrapped_bark_noise(grain_uv * vec2(35.0, 56.0), 35.0);
   vec3 young = mix(vec3(0.312, 0.289, 0.245), vec3(0.411, 0.324, 0.216), twig)
    * (0.88 + 0.20 * wash + 0.09 * fine_grain);
   vec3 old = mix(vec3(0.240, 0.176, 0.136), vec3(0.397, 0.291, 0.221), 0.31 + 0.32 * wash + 0.16 * fiber);
   old *= 1.0 - 0.48 * wall - 0.15 * split;
   bark = mix(young, old, bark_maturity);
   grain_normal = bark_maturity * vec2(-0.17 * sign(crest) * wall, 0.06 * split);
   grain_depth = mix(0.12, 0.77, bark_maturity);
  } else if (white_oak) {
   // Thin gray bark gives way to short overlapping plates on older limbs and trunks.
   bark_maturity = smoothstep(0.06, 0.38, bark_radius);
   float wash = wrapped_bark_noise(grain_uv * vec2(12.0, 3.7), 12.0);
   float sway = 0.31 * sin(grain_uv.y * 7.3 + TAU * grain_uv.x * 5.0)
    + 0.14 * cos(grain_uv.y * 21.0 - TAU * grain_uv.x * 9.0);
   float lane = grain_uv.x * 18.0 + sway;
   float strip = bark_hash(vec2(mod(floor(lane), 18.0), 36.0));
   float edge = fract(lane) - 0.5;
   float stagger = grain_uv.y * (2.25 + 2.17 * strip) + 7.2 * strip + 0.11 * sin(TAU * edge);
   float facet = fract(stagger);
   float age = bark_hash(vec2(mod(floor(lane), 18.0), floor(stagger)));
   float seam = smoothstep(0.34 + 0.061 * age, 0.49, abs(edge));
   float split = 1.0 - smoothstep(0.024, 0.16, min(facet, 1.0 - facet));
   float rim = smoothstep(0.69, 0.94, facet) * (1.0 - seam);
   vec3 plate = mix(vec3(0.225, 0.223, 0.199), vec3(0.411, 0.407, 0.363), 0.27 + 0.51 * age + 0.14 * wash);
   plate *= 0.97 - 0.41 * seam - 0.23 * split + 0.16 * rim;
   vec3 young = vec3(0.338, 0.349, 0.321) * (0.84 + 0.26 * wash);
   bark = mix(young, plate, bark_maturity);
   grain_normal = bark_maturity * vec2(-0.114 * sign(edge) * seam, 0.132 * rim);
   grain_depth = mix(0.11, 0.64, bark_maturity);
  } else if (beech) {
   // Thin gray bark stays smooth. The broad stains and minute pores change color more than height.
   bark_maturity = smoothstep(0.022, 0.205, bark_radius);
   float mottling = 0.69 * wrapped_bark_noise(grain_uv * vec2(7.0, 1.9), 7.0)
    + 0.31 * wrapped_bark_noise(grain_uv * vec2(23.0, 7.8) + vec2(4.2, 7.8), 23.0);
   float lichen = smoothstep(0.54, 0.81, mottling) * bark_maturity;
   vec2 pores = vec2(grain_uv.x * 36.0, grain_uv.y * 21.0);
   vec2 cell = floor(pores);
   float pore_seed = bark_hash(vec2(mod(cell.x, 36.0), cell.y));
   vec2 pore_pos = fract(pores) - vec2(0.35 + pore_seed * 0.31, 0.30 + 0.31 * pore_seed);
   float pore = (1.0 - smoothstep(0.08, 0.23, length(pore_pos * vec2(0.65, 2.27))))
    * smoothstep(0.51, 0.90, pore_seed);
   vec3 gray = mix(vec3(0.315, 0.330, 0.324), vec3(0.247, 0.261, 0.254), bark_maturity);
   gray *= (0.86 + 0.24 * mottling) * (1.0 - 0.20 * pore);
   gray = mix(gray, vec3(0.391, 0.409, 0.336), 0.30 * lichen);
   float slender = 1.0 - smoothstep(0.004, 0.018, bark_radius);
   bark = mix(gray, vec3(0.255, 0.196, 0.141) * (0.91 + 0.25 * mottling), slender);
   grain_depth = 0.052;
  } else if (hickory) {
   bark_maturity = smoothstep(0.052, 0.205, bark_radius);
   float waviness = 0.18 * sin(TAU * grain_uv.x * 4.0 + grain_uv.y * 5.8)
    + 0.091 * cos(TAU * grain_uv.x * 8.0 - grain_uv.y * 13.7);
   float plank = grain_uv.x * 17.0 + waviness;
   float column = mod(floor(plank), 17.0);
   float offset = bark_hash(vec2(column, 53.0));
   float lengthwise = grain_uv.y * (0.89 + 0.61 * offset) + offset * 9.3;
   float widthwise = abs(fract(plank) - 0.5) * 2.0;
   float plate = fract(lengthwise + 0.071 * cos(plank * TAU));
   float lip = smoothstep(0.78, 0.95, plate) * (1.0 - smoothstep(0.73, 0.99, widthwise));
   float furrow = max(smoothstep(0.76, 0.99, widthwise), 1.0 - smoothstep(0.01, 0.105, plate));
   float fiber = 0.5 + 0.5 * sin(plank * TAU * 4.0 + 0.27 * sin(grain_uv.y * 29.1));
   vec3 shell = mix(vec3(0.21, 0.198, 0.18), vec3(0.45, 0.425, 0.386), 0.32 + 0.30 * offset + 0.18 * fiber);
   vec3 aged = (shell + lip * vec3(0.115, 0.104, 0.087)) * (1.0 - 0.51 * furrow);
   float wash = wrapped_bark_noise(grain_uv * vec2(9.0, 3.0), 9.0);
   vec3 young = vec3(0.299, 0.302, 0.261) * (0.86 + 0.24 * wash);
   bark = mix(young, aged, bark_maturity);
   grain_normal = bark_maturity * vec2(-0.106 * sign(fract(plank) - 0.5) * furrow, lip * 0.19);
   grain_depth = mix(0.13, 0.71, bark_maturity);
  } else if (sycamore) {
   vec2 plates = sycamore_plates(grain_uv);
   float wash = wrapped_bark_noise(grain_uv * vec2(11.0, 4.7), 11.0);
   // Rough gray-brown bark persists at the foot. Higher wood splits into overlapping sheets.
   float height_blend = 1.0 - smoothstep(0.44, 3.67, region_height + 0.87 * wash);
   bark_maturity = height_blend * smoothstep(0.18, 0.36, bark_radius);
   float shade = plates.x;
   vec3 cream = vec3(0.680, 0.675, 0.602);
   vec3 olive = vec3(0.464, 0.502, 0.379);
   vec3 tan = vec3(0.479, 0.385, 0.267);
   vec3 crust = vec3(0.287, 0.282, 0.254);
   vec3 patch = mix(cream, olive, smoothstep(0.29, 0.42, shade));
   patch = mix(patch, tan, smoothstep(0.58, 0.68, shade));
   patch = mix(patch, crust, smoothstep(0.78, 0.91, shade));
   float shallow_rim = smoothstep(0.012, 0.063, plates.y);
   float retained = smoothstep(0.28, 0.83, shade);
   patch *= (0.90 + 0.17 * wash) * (1.0 - 0.21 * retained * (1.0 - shallow_rim));
   float ribs = grain_uv.x * 15.0 + 0.27 * sin(grain_uv.y * 4.1 + TAU * grain_uv.x * 3.0);
   float edge = fract(ribs) - 0.50;
   float seam = smoothstep(0.35, 0.50, abs(edge));
   float cracks = smoothstep(0.76, 0.99, sin(grain_uv.y * 9.5 + 3.1 * shade + ribs * 0.67));
   vec3 base = mix(crust, vec3(0.326, 0.280, 0.214), wash) * (0.93 + 0.14 * retained)
    * (1.0 - 0.31 * seam - 0.13 * cracks);
   float twig = 1.0 - smoothstep(0.018, 0.068, bark_radius);
   bark = mix(mix(patch, base, bark_maturity), vec3(0.367, 0.310, 0.225), twig);
   grain_normal = bark_maturity * vec2(-0.111 * sign(edge) * seam, 0.039 * cracks);
   grain_depth = mix(0.21, 0.79, bark_maturity);
  } else if (red_maple) {
   bark_maturity = smoothstep(0.054, 0.220, bark_radius);
   float wobble = 0.29 * sin(grain_uv.y * 5.1 + TAU * grain_uv.x * 3.0)
    + 0.11 * cos(grain_uv.y * 14.3 - TAU * grain_uv.x * 7.0);
   float lane = grain_uv.x * 19.0 + wobble;
   float column = mod(floor(lane), 19.0);
   float phase = bark_hash(vec2(column, 37.0));
   float along = grain_uv.y * (1.77 + phase * 1.38) + phase * 7.1;
   float fleck = bark_hash(vec2(column, floor(along)));
   float edge = fract(lane) - 0.5;
   float seam = smoothstep(0.32 + 0.05 * fleck, 0.49, abs(edge));
   float band = fract(along + 0.12 * cos(edge * TAU + phase));
   float split = 1.0 - smoothstep(0.021, 0.13, min(band, 1.0 - band));
   float rim = smoothstep(0.11, 0.38, edge) * (1.0 - seam) * smoothstep(0.24, 0.84, band);
   float grain = dot(texture(bark_color, displaced * vec2(1.82, 1.74)).rgb, vec3(0.27, 0.60, 0.13));
   vec2 pore_uv = grain_uv * vec2(22.0, 15.0);
   pore_uv.y += 0.29 * sin(grain_uv.x * TAU * 11.0);
   float pore = (1.0 - smoothstep(0.12, 0.44, length((fract(pore_uv) - 0.5) * vec2(0.71, 2.62))))
    * smoothstep(0.60, 0.90, bark_hash(floor(pore_uv)));
   vec3 young = vec3(0.337, 0.344, 0.322) * (0.89 + 0.24 * grain - 0.31 * pore);
   vec3 mature = vec3(0.263, 0.268, 0.256) * (0.79 + 0.22 * grain + 0.23 * fleck + 0.20 * rim
    - 0.35 * seam - 0.21 * split);
   bark = mix(young, mature, bark_maturity);
   grain_normal = bark_maturity * vec2(-0.112 * sign(edge) * seam + 0.092 * rim, 0.071 * split);
   grain_depth = mix(0.10, 0.65, bark_maturity);
  } else if (sugar_maple) {
   bark_maturity = smoothstep(0.047, 0.25, bark_radius);
   float lanes = 12.0;
   float waviness = sin(grain_uv.y * 4.8 + TAU * grain_uv.x * 3.0);
   float column = grain_uv.x * lanes + 0.31 * waviness + 0.12 * sin(grain_uv.y * 13.1);
   float edge = fract(column) - 0.5;
   float phase = bark_hash(vec2(mod(floor(column), lanes), 18.0));
   float band = fract(grain_uv.y * 1.27 * (0.75 + phase * 0.51) + phase * 8.4
    + 0.16 * cos(edge * PI));
   float split = 1.0 - smoothstep(0.017, 0.11, min(band, 1.0 - band));
   float seam = smoothstep(0.33 + phase * 0.06, 0.50, abs(edge));
   float curl = smoothstep(0.12, 0.38, edge) * (1.0 - seam) * smoothstep(0.19, 0.70, band);
   float grain = dot(texture(bark_color, displaced * vec2(1.4, 1.13)).rgb, vec3(0.29, 0.57, 0.14));
   vec2 pores = vec2(grain_uv.x * 26.0, grain_uv.y * 20.0);
   float pore = 1.0 - smoothstep(0.14, 0.41, length((fract(pores) - vec2(0.50, 0.5)) * vec2(0.52, 2.1)));
   pore *= smoothstep(0.60, 0.88, bark_hash(floor(pores)));
   vec3 young = vec3(0.252, 0.222, 0.191)
    * (0.87 + 0.35 * grain - 0.26 * pore);
   vec3 mature = vec3(0.265, 0.227, 0.183)
    * (0.78 + 0.35 * phase + 0.22 * grain + 0.30 * curl - 0.37 * seam - 0.23 * split);
   bark = mix(young, mature, bark_maturity);
   grain_normal = bark_maturity * vec2(-0.118 * sign(edge) * seam + 0.08 * curl, 0.069 * split);
   grain_depth = mix(0.13, 0.68, bark_maturity);
  } else if (tulip) {
   // Furrows fork and meet again around long flat ridges on the mature trunk.
   bark_maturity = smoothstep(0.050, 0.282, bark_radius);
   float sway = 0.24 * sin(grain_uv.y * 5.1 + TAU * grain_uv.x * 3.0)
    + 0.085 * sin(grain_uv.y * 17.0 - TAU * grain_uv.x * 7.0);
   float column = grain_uv.x * 13.0 + sway;
   float plate = bark_hash(vec2(mod(floor(column), 13.0), 41.0));
   float fork = sin(grain_uv.y * (4.7 + 1.38 * plate) + plate * 7.6);
   float inset = smoothstep(-0.32, 0.89, fork) * (0.29 + 0.13 * plate);
   float edge = fract(column) - 0.5;
   float branch_edge = fract(column - inset) - 0.5;
   float primary = 1.0 - smoothstep(0.035, 0.15 + 0.035 * plate, 0.5 - abs(edge));
   float secondary = (1.0 - smoothstep(0.018, 0.092, 0.5 - abs(branch_edge)))
    * smoothstep(0.035, 0.15, inset);
   float furrow = max(primary, 0.78 * secondary);
   float pale = smoothstep(0.18, 0.55, furrow) * (1.0 - 0.46 * smoothstep(0.70, 0.99, furrow));
   float grain = dot(texture(bark_color, displaced * vec2(1.10, 1.43)).rgb, vec3(0.28, 0.59, 0.13));
   vec3 young = vec3(0.256, 0.279, 0.239) * (0.87 + 0.45 * grain);
   vec3 plate_face = vec3(0.269, 0.255, 0.215) * (0.84 + 0.29 * plate + 0.30 * grain);
   vec3 mature = mix(plate_face, vec3(0.400, 0.379, 0.340), 0.47 * pale) * (1.0 - 0.19 * furrow);
   bark = mix(young, mature, bark_maturity);
   grain_normal = bark_maturity * vec2(-0.107 * sign(edge) * primary - 0.06 * sign(branch_edge) * secondary,
    0.040 * fork * secondary);
   grain_depth = mix(0.19, 0.65, bark_maturity);
  } else if (basswood) {
   bark_maturity = smoothstep(0.053, 0.295, bark_radius);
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
   vec3 young = vec3(0.305, 0.331, 0.276) * (0.86 + 0.31 * grain);
   vec3 ridged = mix(gray * (0.82 + 0.35 * grain), bark, 0.24);
   ridged *= 1.0 - 0.42 * furrow - 0.092 * split_ridge;
   bark = mix(young, ridged, bark_maturity);
   grain_normal = vec2(-sign(edge) * furrow * 0.12, split_ridge * 0.05) * bark_maturity;
   grain_depth = mix(0.19, 0.57, bark_maturity);
 } else if (hardwood_bark == 4) {
   // Narrow grooves divide the heavy ash-gray ridges. The upper stems stay pale.
   float twist = 0.28 * sin(grain_uv.y * 2.3) + 0.13 * sin(grain_uv.y * 8.1 + grain_uv.x * TAU * 2.0);
   float ribs = grain_uv.x * 15.0 + twist;
   float lane = mod(floor(ribs), 15.0);
   float variation = bark_hash(vec2(lane, 39.0));
   float width = abs(fract(ribs) - 0.5) * 2.0;
   float furrow = smoothstep(0.66 + variation * 0.16, 0.97, width);
   float drift = grain_uv.y * (1.63 + 0.38 * variation) + variation * 8.32;
   float crack = 1.0 - smoothstep(0.012, 0.065, abs(fract(drift + 0.19 * cos(ribs * TAU)) - 0.5));
   float side_crack = smoothstep(0.70, 0.94, sin(grain_uv.y * 7.61 + 11.0 * variation));
   side_crack *= 1.0 - smoothstep(0.024, 0.092, abs(fract(ribs + 0.093 * sin(drift * 3.6)) - 0.40));
   float old_bark = cottonwood_sapling ? 0.0
    : 1.0 - smoothstep(2.15 + variation * 0.85, 6.9 + variation, region_height);
   float grit = dot(texture(bark_color, displaced * vec2(2.0, 2.2)).rgb, vec3(0.25, 0.55, 0.20));
   vec3 ash = mix(vec3(0.27, 0.265, 0.251), vec3(0.48, 0.462, 0.420), 0.54 * variation + 0.46 * grit);
   ash *= (1.06 - 0.49 * furrow - 0.23 * crack - 0.21 * side_crack) * (0.77 + 0.42 * grit);
   vec3 young = mix(vec3(0.29, 0.33, 0.26), vec3(0.49, 0.51, 0.43), 0.36 + 0.39 * grit);
   bark = mix(young, ash, old_bark);
   grain_normal = old_bark * vec2(-sign(fract(ribs) - 0.5) * furrow * 0.18, crack * 0.08);
   grain_depth = mix(0.16, 0.78, old_bark);
  }
  // The photo tile wraps around the trunk. Sample its relief in the same frame
  // so the dark cracks in the image agree with the direction of the lighting.
  float repeats = tube_uv ? bark_photo_scale.x : max(1.0, round(turns * bark_photo_scale.x * 0.5));
  vec2 photo_uv = vec2(UV.x * repeats, region_height * bark_photo_scale.y) + vec2(photo_phase, photo_phase * 0.71);
  if (tube_uv) {
   photo_uv.y = UV.y * bark_photo_scale.y + photo_phase * 0.71;
  }
  float photo_warp = beech ? 0.021 : 0.105;
  photo_uv += photo_warp * vec2(sin(photo_uv.y * 1.91 + UV.x * TAU),
   sin(UV.x * TAU * 2.0 - photo_uv.y * 0.64));
  vec4 photo = texture(bark_photo, photo_uv);
  float photo_weight = use_bark_photo ? 0.91 * bark_photo_strength * (1.0 - stripped) : 0.0;
  if (white_cedar) {
   photo_weight *= mix(0.026, 0.68, bark_maturity);
  } else if (white_pine) {
   photo_weight *= mix(0.056, 0.72, bark_maturity);
  } else if (hemlock) {
   photo_weight *= mix(0.055, 0.69, bark_maturity);
  } else if (white_oak) {
   photo_weight *= mix(0.053, 0.69, bark_maturity);
  } else if (beech) {
   photo_weight *= mix(0.055, 0.28, bark_maturity);
  } else if (hickory) {
   photo_weight *= mix(0.064, 0.68, bark_maturity);
  } else if (sycamore) {
   photo_weight *= mix(0.225, 0.11, bark_maturity);
  } else if (red_maple) {
   photo_weight *= mix(0.045, 0.65, bark_maturity);
  } else if (sugar_maple) {
   photo_weight *= mix(0.065, 0.76, bark_maturity);
  } else if (tulip) {
   photo_weight *= mix(0.075, 0.67, bark_maturity);
  } else if (basswood) {
   photo_weight *= mix(0.065, 0.72, bark_maturity);
  } else if (hardwood_bark == 4) {
   photo_weight *= cottonwood_sapling ? 0.10 : mix(0.18, 1.0, 1.0 - smoothstep(3.2, 7.6, region_height));
  }
  bark = mix(bark, photo.rgb, photo_weight);
  vec2 texel = 1.0 / vec2(textureSize(bark_photo, 0));
  float height_u = texture(bark_photo, photo_uv + vec2(texel.x, 0.0)).a - photo.a;
  float height_v = texture(bark_photo, photo_uv + vec2(0.0, texel.y)).a - photo.a;
  grain_depth *= 1.0 - 0.69 * photo_weight;
  grain_normal = mix(grain_normal, clamp(vec2(-height_u, height_v) * 2.45 * bark_photo_scale.z,
   vec2(-0.24), vec2(0.24)), photo_weight);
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
  float flooded = 0.0;
  if (flood_height >= 0.0) {
   float waviness = wrapped_bark_noise(vec2(UV.x * 19.0, root_height * 8.0), 19.0) - 0.5;
   float above_water = root_height - flood_height + 0.19 * waviness;
   float stain = 1.0 - smoothstep(0.07, 0.26, above_water);
   flooded = 1.0 - smoothstep(-0.07, 0.072, above_water);
   bark *= mix(vec3(1.0), vec3(0.46, 0.53, 0.48), 0.76 * stain + 0.24 * flooded);
  }
  ALBEDO = bark;
  ROUGHNESS = mix(mix(0.87, 0.94, moss), 0.67, flooded * 0.79);
 }
 if (graded_waterline.w > 0.0) {
  float reach = clamp(world_yz.y - graded_waterline.y, 0.0, graded_waterline.w);
  float level = graded_waterline.x + graded_waterline.z * reach;
  float rough_edge = 0.024 * (bark_hash(floor(wood_position.xy * vec2(33.0, 19.0))) - 0.5);
  float saturated = 1.0 - smoothstep(-0.014, 0.045, world_yz.x - level + rough_edge);
  ALBEDO *= mix(vec3(1.0), vec3(0.48, 0.57, 0.53), saturated * 0.83);
  ROUGHNESS = mix(ROUGHNESS, 0.59, saturated * 0.68);
 }
 SPECULAR = 0.27;
}
