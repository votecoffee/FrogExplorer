shader_type spatial;

uniform sampler2D bark_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bark_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_color : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 bark_tint = vec3(0.62, 0.55, 0.46);
// Columns per material repeat, plates per meter, relief, and broken seams.
uniform vec4 bark_profile = vec4(9.0, 1.8, 0.46, 0.55);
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
   NORMAL_MAP = bumps;
   NORMAL_MAP_DEPTH = mix(mix(0.67, 0.25, stripped), 0.24, moss);
  }
  ALBEDO = bark;
  ROUGHNESS = mix(0.87, 0.94, moss);
 }
 SPECULAR = 0.27;
}
