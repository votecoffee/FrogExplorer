shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grass_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D floor_regions : filter_linear, repeat_disable;
uniform float terrain_half_extent = 18.0;
uniform bool exterior_tile = false;
uniform vec2 trail[5];
uniform vec2 oak_position;
uniform vec2 pond_half_extent = vec2(3.45, 2.7);
uniform vec2 lake_center;
uniform vec2 lake_extent;

varying vec2 floor_position;
varying float floor_height;

void vertex() {
 floor_position = exterior_tile ? UV : VERTEX.xz;
 floor_height = VERTEX.y;
}

float ground_hash(vec2 cell) {
 vec3 p = fract(vec3(cell.xyx) * 0.1031);
 p += dot(p, p.yzx + 33.33);
 return fract((p.x + p.y) * p.z);
}

float ground_noise(vec2 position) {
 vec2 cell = floor(position);
 vec2 f = fract(position);
 f = f * f * (3.0 - 2.0 * f);
 return mix(mix(ground_hash(cell), ground_hash(cell + vec2(1, 0)), f.x),
  mix(ground_hash(cell + vec2(0, 1)), ground_hash(cell + vec2(1, 1)), f.x), f.y);
}

float worn_trail(vec2 position, float detail) {
 if (position.x < 4.0 || position.x > 40.0 || position.y < -22.0 || position.y > 4.0) {
  return 0.0;
 }
 float distance_squared = 1000.0;
 for (int i = 1; i < 5; i++) {
  vec2 start = trail[i - 1];
  vec2 segment = trail[i] - start;
  float along = clamp(dot(position - start, segment) / dot(segment, segment), 0.0, 1.0);
  vec2 offset = position - start - segment * along;
  distance_squared = min(distance_squared, dot(offset, offset));
 }
 return 1.0 - smoothstep(0.55, 1.59, sqrt(distance_squared) + (detail - 0.5) * 0.65);
}

vec4 woodland_regions(vec2 position, float elevation, float broad, float detail, float lake) {
 float waterline = elevation + (detail - 0.5) * 0.14;
 float bank = lake * (1.0 - smoothstep(0.09, 0.74, waterline));
 float breakup = broad * 0.71 + detail * 0.29;
 float soil = max(bank, 0.76 * smoothstep(0.42, 0.77, breakup));
 float oak_roots = 1.0 - smoothstep(1.55, 4.4, distance(position, oak_position) + detail * 0.64);
 float moss = max(oak_roots * 0.77, smoothstep(0.54, 0.86, 1.04 - breakup) * 0.73) * (1.0 - bank);
 return vec4(soil, moss, 0.0, 0.22 + 0.60 * broad);
}

void fragment() {
 float broad = ground_noise(floor_position * 0.103 + vec2(6.4, -22.1));
 float detail = ground_noise(floor_position * 0.87);
 float lake = 1.0 - smoothstep(0.94, 1.05, length((floor_position - lake_center) / lake_extent));
 vec4 region = woodland_regions(floor_position, floor_height, broad, detail, lake);
 if (!exterior_tile) {
  vec4 clearing = texture(floor_regions, floor_position / (2.0 * terrain_half_extent) + 0.5);
  float edge = max(abs(floor_position.x), abs(floor_position.y));
  region = mix(clearing, region, smoothstep(11.8, terrain_half_extent - 0.24, edge));
 }
 float path = worn_trail(floor_position, detail);
 float pond = 1.0 - smoothstep(1.16, 1.39, length(floor_position / pond_half_extent));
 float shore = max(pond, lake);
 float elevation = floor_height + 0.10 * (detail - 0.5);
 float bare_bank = shore * (1.0 - smoothstep(0.055, mix(0.21, 0.44, lake), elevation));
 float saturation = shore * (1.0 - smoothstep(-0.035, mix(0.13, 0.23, lake), elevation));
 float exposed_soil = max(region.r, max(path * 0.97, bare_bank * 0.94));
 float moss_cover = region.g * (1.0 - max(path * 0.95, bare_bank * 0.89));
 // Stagger the texture directions so the three tile grids do not line up.
 vec2 mud_uv = mat2(vec2(0.866, 0.5), vec2(-0.5, 0.866)) * floor_position / 2.3;
 vec2 moss_uv = mat2(vec2(0.707, -0.707), vec2(0.707, 0.707)) * floor_position / 1.65;
 vec3 grass = texture(grass_texture, floor_position * 0.5).rgb * vec3(0.58, 0.70, 0.53);
 vec3 soil = texture(mud_texture, mud_uv).rgb * mix(1.25, 0.88, saturation);
 soil *= mix(vec3(1.0), vec3(1.14, 1.06, 0.94), path);
 float silt = shore * smoothstep(-1.65, -0.27, elevation) * (1.0 - smoothstep(-0.07, 0.09, elevation));
 if (silt > 0.002) {
  vec2 streaks = floor_position * vec2(2.4, 6.9) + vec2(5.9, -3.1) * detail;
  float deposit = smoothstep(0.25, 0.82, ground_noise(streaks));
  vec3 clay = vec3(0.235, 0.184, 0.117) * (0.78 + 0.39 * deposit);
  soil = mix(soil, clay, silt * (0.29 + 0.28 * deposit));
 }
 vec3 moss = texture(moss_texture, moss_uv).rgb * vec3(0.54, 0.66, 0.44);
 vec3 floor_color = mix(grass, soil, exposed_soil);
 floor_color = mix(floor_color, moss, moss_cover);
 ALBEDO = floor_color * mix(0.79, 1.09, region.a);
 float wet_skin = saturation * exposed_soil * mix(0.63, 1.0, smoothstep(-0.32, -0.08, elevation));
 ROUGHNESS = mix(0.96, mix(0.45, 0.65, detail), wet_skin);
 SPECULAR = mix(0.24, 0.38, wet_skin);
}
