shader_type spatial;

uniform sampler2D bark_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bark_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_color : source_color, filter_linear_mipmap, repeat_enable;

// Length, base radius, and tip radius, in the cylinder's local meters.
instance uniform vec3 wood_size = vec3(1.0, 0.15, 0.10);
// Moss concentrated at the foot of a trunk, or spread over exposed roots and logs.
instance uniform vec2 moss_profile = vec2(0.0);
instance uniform bool cut_ends = false;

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
 bool end = cap_face > 0.94;
 if (end && cut_ends) {
  float cap_radius = wood_position.y < 0.0 ? wood_size.y : wood_size.z;
  ALBEDO = end_grain(wood_position.xz / max(0.01, cap_radius));
  ROUGHNESS = 0.91;
 } else {
  // Whole repeats around the circumference hide the UV seam.
  float turns = max(1.0, floor(TAU * wood_size.y + 0.5));
  vec2 bark_uv = end ? wood_position.xz * 2.3 : vec2(UV.x * turns, -wood_position.y);
  vec3 bark = texture(bark_color, bark_uv).rgb * vec3(0.62, 0.55, 0.46);
  float root_height = wood_position.y + wood_size.x * 0.5;
  float near_ground = 1.0 - smoothstep(0.12, 0.82, root_height);
  float top_cover = 0.22 + 0.78 * smoothstep(-0.22, 0.66, upward);
  float cover = clamp(dot(moss_profile, vec2(near_ground, top_cover)), 0.0, 1.0);
  float moss = 0.0;
  if (cover > 0.015) {
   vec3 growth = texture(moss_color, bark_uv * vec2(3.0, 2.4)).rgb;
   float fringe = sin(TAU * bark_uv.x * 3.0) * sin(bark_uv.y * 13.0);
   float patches = smoothstep(0.017, 0.17, growth.g - 0.77 * growth.r + fringe * 0.10);
   moss = cover * patches;
   bark = mix(bark, growth * vec3(0.49, 0.60, 0.41), moss);
  }
  if (!end) {
   NORMAL_MAP = texture(bark_normal, bark_uv).rgb;
   NORMAL_MAP_DEPTH = mix(0.67, 0.24, moss);
  }
  ALBEDO = bark;
  ROUGHNESS = mix(0.87, 0.94, moss);
 }
 SPECULAR = 0.27;
}
