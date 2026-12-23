shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grass_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bedrock_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_regions : filter_linear, repeat_disable;
uniform vec4 mountain_duff_bounds = vec4(0.0);
uniform float mountain_duff_level = 0.0;
uniform int mountain_duff_count = 0;
uniform vec4 mountain_duff_patches[8];
uniform sampler2D lake_plant_cover : filter_linear_mipmap, repeat_disable;
uniform vec4 lake_plant_region = vec4(0.0);
uniform float terrain_half_extent = 18.0;
uniform bool exterior_tile = false;
uniform vec2 trail[5];
uniform vec2 wetland_trail[4];
uniform vec4 wetland_region = vec4(0.0);
uniform vec4 fen_region = vec4(0.0);
uniform sampler2D fen_surface_mask : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D fen_moss_cover : filter_linear_mipmap, repeat_disable;
uniform vec4 fen_moss_region = vec4(0.0);
uniform vec4 gorge_region = vec4(0.0);
uniform vec2 oak_position;
uniform vec2 pond_half_extent = vec2(3.45, 2.7);
uniform vec2 lake_center;
uniform vec2 lake_extent;

varying vec2 floor_position;
varying float floor_height;
uniform vec4 creek_region = vec4(0.0);
varying vec4 landform_cover;
varying vec2 sediment_masks;
varying float creek_depth;
varying vec2 wetland_masks;
varying vec2 fen_masks;
varying float cedar_duff;
varying float bog_cover;
varying float gorge_cover;

void vertex() {
 floor_position = exterior_tile ? UV : VERTEX.xz;
 floor_height = VERTEX.y;
 landform_cover = exterior_tile ? COLOR : vec4(0.0, 0.0, UV2.y, 0.0);
 sediment_masks = exterior_tile ? UV2 : vec2(0.0);
 creek_depth = COLOR.r - 0.5;
 wetland_masks = vec2(0.0);
 fen_masks = vec2(0.0);
 cedar_duff = 0.0;
 gorge_cover = 0.0;
 if (exterior_tile && all(greaterThanEqual(floor_position, gorge_region.xy))
     && all(lessThan(floor_position, gorge_region.zw))) {
  gorge_cover = COLOR.a;
  creek_depth = (COLOR.r - 0.5) / 0.15;
  landform_cover = vec4(0.0, COLOR.g, COLOR.b, 0.0);
 }
 if (exterior_tile && all(greaterThanEqual(floor_position, fen_region.xy))
     && all(lessThan(floor_position, fen_region.zw))) {
  fen_masks = COLOR.rg;
  cedar_duff = COLOR.a;
  landform_cover = vec4(0.0, 0.0, COLOR.b, 0.0);
 }
 bog_cover = 0.0;
 if (exterior_tile && all(greaterThanEqual(floor_position, wetland_region.xy))
     && all(lessThanEqual(floor_position, wetland_region.zw))) {
  wetland_masks = COLOR.gb;
  bog_cover = COLOR.a;
  landform_cover = vec4(0.0, 0.0, COLOR.r, 0.0);
 }
 if (exterior_tile && all(greaterThanEqual(floor_position, creek_region.xy))
     && all(lessThanEqual(floor_position, creek_region.zw))) {
  landform_cover = vec4(0.0);
 }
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

vec2 mineral_grains(vec2 position) {
 vec2 cell = floor(position);
 vec2 place = fract(position);
 vec2 closest = vec2(10.0, 0.0);
 for (int y = -1; y <= 1; y++) {
  for (int x = -1; x <= 1; x++) {
   vec2 shift = vec2(float(x), float(y));
   vec2 key = cell + shift;
   float shade = ground_hash(key + vec2(2.6, 14.1));
   vec2 seed = vec2(ground_hash(key), ground_hash(key + vec2(6.4, -3.3)));
   vec2 delta = place - shift - (0.14 + 0.72 * seed);
   delta.x += (0.62 * shade - 0.31) * delta.y;
   float distance = length(delta * vec2(1.0, 1.06 + shade * 0.44)) / (0.61 + 0.57 * seed.x);
   if (distance < closest.x) {
    closest = vec2(distance, shade);
   }
  }
 }
 return closest;
}

vec2 worn_trail(vec2 position, float detail) {
 if (position.x < 4.0 || position.x > 40.0 || position.y < -25.0 || position.y > 4.0) {
  return vec2(0.0);
 }
 float distance_squared = 1000.0;
 for (int i = 1; i < 5; i++) {
  vec2 start = trail[i - 1];
  vec2 segment = trail[i] - start;
  float along = clamp(dot(position - start, segment) / dot(segment, segment), 0.0, 1.0);
  vec2 offset = position - start - segment * along;
  distance_squared = min(distance_squared, dot(offset, offset));
 }
 float along = position.x - trail[0].x;
 float width = 0.96 + 0.18 * sin(along * 0.58 + 0.31) + 0.095 * cos(along * 1.19);
 float scuff = ground_noise(position * 3.3 + vec2(-7.2, 5.1));
 float edge = (sqrt(distance_squared) + 0.33 * (detail - 0.5) + 0.25 * (scuff - 0.5)) / width;
 float ends = smoothstep(5.6, 8.1, position.x) * (1.0 - smoothstep(33.05, 35.25, position.x));
 float tread = 1.0 - smoothstep(0.36, 1.18, edge);
 float verge = smoothstep(0.42, 0.91, edge) * (1.0 - smoothstep(0.98, 1.62, edge));
 vec2 track = ends * vec2(tread, verge);
 if (exterior_tile && position.x > 25.4 && position.x < 31.0 && position.y > -24.6 && position.y < -10.8) {
  float spur = 1000.0;
  for (int i = 1; i < 4; i++) {
   vec2 a = wetland_trail[i - 1];
   vec2 segment = wetland_trail[i] - a;
   float along_spur = clamp(dot(position - a, segment) / max(dot(segment, segment), 0.001), 0.0, 1.0);
   vec2 offset = position - a - segment * along_spur;
   spur = min(spur, dot(offset, offset));
  }
  float edge_spur = sqrt(spur) + 0.22 * (detail - 0.5) + 0.15 * (scuff - 0.5);
  vec2 narrow = vec2(1.0 - smoothstep(0.23, 0.83, edge_spur),
   smoothstep(0.44, 0.68, edge_spur) * (1.0 - smoothstep(0.77, 1.05, edge_spur)));
  track = max(track, narrow * smoothstep(-23.75, -22.55, position.y));
 }
 return track;
}

vec4 woodland_regions(vec2 position, float elevation, float broad, float detail, float lake) {
 float waterline = elevation + (detail - 0.5) * 0.14;
 float bank = lake * (1.0 - smoothstep(0.09, 0.74, waterline));
 float breakup = broad * 0.64 + detail * 0.36;
 float soil = max(bank, 0.93 * smoothstep(0.36, 0.73, breakup));
 float oak_roots = 1.0 - smoothstep(1.55, 4.4, distance(position, oak_position) + detail * 0.64);
 float moss = max(oak_roots * 0.77, smoothstep(0.54, 0.86, 1.04 - breakup) * 0.73) * (1.0 - bank);
 return vec4(soil, moss, 0.0, 0.22 + 0.60 * broad);
}

void fragment() {
 vec2 position = floor_position;
 float broad = ground_noise(position * 0.103 + vec2(6.4, -22.1));
 float detail = ground_noise(position * 0.87);
 float lake = 1.0 - smoothstep(0.94, 1.05, length((position - lake_center) / lake_extent));
 vec4 region = woodland_regions(position, floor_height, broad, detail, lake);
 if (!exterior_tile) {
  vec4 clearing = texture(floor_regions, position / (2.0 * terrain_half_extent) + 0.5);
  float edge = max(abs(position.x), abs(position.y));
  region = mix(clearing, region, smoothstep(11.8, terrain_half_extent - 0.24, edge));
 }
 float meadow = landform_cover.a;
 region.r *= 1.0 - 0.61 * meadow;
 region.g *= 1.0 - 0.77 * meadow;
 vec2 track = worn_trail(position, detail);
 float path = max(track.x, landform_cover.b * (0.81 + 0.19 * detail));
 float pond = 1.0 - smoothstep(1.16, 1.39, length(position / pond_half_extent));
 float shore = max(max(pond, lake), landform_cover.g);
 float elevation = floor_height + 0.10 * (detail - 0.5);
 float bare_bank = shore * (1.0 - smoothstep(0.055, mix(0.21, 0.44, lake), elevation));
 float creek = smoothstep(0.018, 0.78, sediment_masks.x * (0.91 + 0.18 * detail));
 float creek_damp = creek * (1.0 - smoothstep(0.026, 0.21, -creek_depth + 0.055 * (detail - 0.5)));
 float saturation = max(creek_damp * 0.88, shore * (1.0 - smoothstep(-0.035, mix(0.13, 0.23, lake), elevation)));
 float marsh = clamp(wetland_masks.x,0.0,1.0);
 float swamp = clamp(wetland_masks.y,0.0,1.0);
 saturation = max(saturation, marsh * (1.0 - smoothstep(-0.04, 0.18, elevation)));
 saturation = max(saturation, region.b * (1.0 - shore) * 0.73);
 float bank_band = shore * (1.0 - smoothstep(0.045, 0.28, abs(elevation - 0.018)));
 vec3 landscape_normal = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
 float slope = 1.0 - clamp(landscape_normal.y, 0.0, 1.0);
 vec3 sx = dFdx(VERTEX);
 vec3 sy = dFdy(VERTEX);
 vec3 face_normal = mat3(INV_VIEW_MATRIX) * normalize(cross(sx, sy));
 float cliff_slope = max(slope, 1.0 - abs(face_normal.y));
 float steep_face = gorge_cover * smoothstep(0.26, 0.61, cliff_slope) * smoothstep(-0.08, 0.66, -creek_depth);
 float gorge_wall = max(steep_face, smoothstep(0.02, 0.58, -sediment_masks.x)) * (1.0 - path);
 float debris = ground_noise(position * 1.94 + vec2(5.3, 14.1));
 float talus = max(0.0, -sediment_masks.y) * smoothstep(0.08, 0.36, elevation);
 talus *= smoothstep(0.12, 0.61, 0.68 * debris + 0.32 * detail);
 bare_bank = max(bare_bank, max(creek,marsh * 0.95));
 float exposed = max(max(region.r, talus * 0.88), max(path, bare_bank * 0.95));
 exposed = max(exposed, smoothstep(0.13, 0.36, slope + (debris - 0.5) * 0.08));
 float moss_cover = region.g * (1.0 - max(path * 0.93, bare_bank * 0.90));
 // Let patches switch texture alignment and scale without a lattice across the woods.
 vec2 turn = mat2(vec2(0.866, 0.5), vec2(-0.5, 0.866)) * position;
 vec2 grass_uv = position * 0.65;
 vec3 leafy_grass = texture(grass_texture, grass_uv).rgb;
 vec3 scattered_leaves = texture(grass_texture, turn * 0.34 + vec2(0.27, 0.41)).rgb;
 float grass_mix = smoothstep(0.25, 0.71, 0.72 * debris + 0.28 * broad);
 vec3 grass = mix(leafy_grass, scattered_leaves, grass_mix);
 grass *= mix(vec3(0.53, 0.63, 0.48), vec3(0.75, 0.81, 0.64), broad);
 grass *= mix(vec3(1.0), vec3(1.09, 1.15, 0.88), meadow);
 vec3 soil = texture(mud_texture, turn * 0.57 + vec2(0.06, 0.29)).rgb;
 soil *= mix(vec3(1.12, 1.06, 0.94), vec3(0.73, 0.76, 0.73), saturation);
 if (marsh > 0.002) {
  float peat_grit = ground_noise(position * vec2(6.8, 8.6));
  vec3 silt_tone = mix(vec3(0.166, 0.145, 0.101),vec3(0.094, 0.081, 0.052),swamp);
  vec3 peat = (0.72 + 0.34 * peat_grit + 0.29 * debris) * silt_tone;
  soil = mix(soil, peat + 0.29 * soil, marsh * (0.56 + 0.26 * swamp));
 }
 float creek_relief = 0.0;
 if (creek > 0.002) {
  float sediment = smoothstep(0.07, 0.76, sediment_masks.y + 0.20 * (debris - 0.5));
  float visible_grain = 1.0 - smoothstep(0.024, 0.094, length(fwidth(position)));
  float bed_grit = ground_noise(position * vec2(41.0, 35.0));
  vec3 silt_bed = vec3(0.190, 0.156, 0.114) * (0.78 + 0.30 * debris + 0.15 * bed_grit);
  vec3 gravel_bed = vec3(0.280, 0.248, 0.201) * (0.86 + 0.21 * debris);
  if (visible_grain > 0.0 && sediment > 0.025) {
   vec2 warp = vec2(ground_noise(position * 8.1), ground_noise(position * 6.3 + vec2(14.4, -6.7)));
   vec2 shingle = mineral_grains(turn * vec2(23.0, 27.0) + 1.25 * warp);
   float edge = shingle.x + 0.15 * (bed_grit - 0.5);
   float patch = visible_grain * smoothstep(0.22, 0.62, shingle.y + 0.25 * (debris - 0.5));
   float shape = 1.0 - smoothstep(0.29, 0.54, edge);
   float rim = 1.0 - smoothstep(0.33, 0.56, edge);
   vec3 chips = mix(vec3(0.22, 0.25, 0.23), vec3(0.40, 0.35, 0.27), shingle.y);
   chips *= 0.89 + 0.31 * bed_grit + 0.12 * (1.0 - shingle.x);
   gravel_bed = mix(gravel_bed, chips * mix(1.0, 0.79, creek_damp), shape * patch * 0.83);
   gravel_bed *= 1.0 - (rim - shape) * patch * 0.17;
   creek_relief = (0.00165 * shape + 0.00075 * bed_grit) * patch * sediment * creek;
  }
  float wet_rim = creek * (1.0 - smoothstep(0.018, 0.096, abs(creek_depth + 0.016 + 0.046 * (debris - 0.5))));
  vec3 sediment_tone = mix(silt_bed * (1.0 - 0.16 * creek_damp), gravel_bed, sediment);
  float algae = wet_rim * smoothstep(0.37, 0.75, 0.71 * debris + 0.29 * bed_grit);
  sediment_tone = mix(sediment_tone, vec3(0.143, 0.163, 0.085) * (0.82 + 0.23 * bed_grit), algae * 0.61);
  soil = mix(soil, sediment_tone, creek * (0.69 + 0.21 * sediment));
 }
 if (talus > 0.002) {
  float grit = ground_noise(turn * vec2(19.1, 14.3));
  vec3 gravel = mix(vec3(0.275, 0.241, 0.199),vec3(0.389, 0.352, 0.294), grit);
  soil = mix(soil, gravel, 0.74 * talus);
 }
 float trampled = path * (0.72 + 0.28 * detail);
 float trail_relief = 0.0;
 if (path > 0.002) {
  float fine = ground_noise(turn * vec2(38.0, 57.0));
  float scraped = smoothstep(0.16, 0.76, ground_noise(turn * vec2(3.3, 5.1)) + 0.19 * (debris - 0.5));
  vec3 mineral = mix(vec3(0.227, 0.187, 0.135), vec3(0.355, 0.294, 0.219), 0.74 * scraped + 0.26 * fine);
  vec3 tread = mix(soil, mineral, 0.78 + 0.17 * scraped);
  float discernible = 1.0 - smoothstep(0.019, 0.066, length(fwidth(position)));
  if (discernible > 0.0) {
   vec2 warp = vec2(ground_noise(position * 9.2), ground_noise(position * 7.7 + vec2(8.2, -4.8)));
   vec2 gravel = mineral_grains(turn * vec2(27.0, 35.0) + 1.33 * warp);
   float shape = 1.0 - smoothstep(0.27, 0.50, gravel.x + 0.12 * (fine - 0.5));
   float chips = discernible * shape * smoothstep(0.48, 0.89, gravel.y + 0.37 * (scraped - 0.5));
   vec3 stone = mix(vec3(0.204, 0.221, 0.183), vec3(0.413, 0.366, 0.288), gravel.y);
   tread = mix(tread, stone * (0.90 + 0.18 * fine), chips * 0.68);
   trail_relief = trampled * (0.00185 * chips + 0.0009 * fine);
  }
  soil = mix(soil, tread, trampled);
 }
 float silt = shore * smoothstep(-1.65, -0.20, elevation) * (1.0 - smoothstep(-0.08, 0.10, elevation));
 if (silt > 0.002) {
  vec2 streaks = position * vec2(3.1, 6.2) + vec2(4.9, -2.3) * detail;
  float deposit = smoothstep(0.28, 0.81, ground_noise(streaks));
  vec3 sediment = vec3(0.20, 0.164, 0.104) * (0.75 + 0.44 * deposit);
  soil = mix(soil, sediment, silt * (0.27 + 0.29 * deposit));
 }
 vec3 moss = texture(moss_texture, vec2(turn.y, -turn.x) * 0.79).rgb * vec3(0.52, 0.66, 0.47);
 moss_cover *= 0.69 + 0.43 * debris;
 vec3 floor_color = mix(mix(grass, soil, exposed), moss, moss_cover);
 if (swamp > 0.002) {
  float litter_band = smoothstep(-0.085, 0.045, elevation) * (1.0 - smoothstep(0.20, 0.43, elevation));
  float gathered = smoothstep(0.28, 0.63, ground_noise(turn * vec2(2.4, 6.2)) * 0.77 + 0.23 * debris);
  vec3 wet_duff = vec3(0.105, 0.069, 0.040) * (0.75 + 0.43 * detail);
  vec3 wrack = scattered_leaves * vec3(0.40, 0.25, 0.15);
  floor_color = mix(floor_color, mix(wet_duff, wrack, 0.32 + 0.41 * litter_band * gathered),
   swamp * (0.43 + 0.40 * gathered) * (1.0 - path));
 }
 float peat_saturation = 0.0;
 float bog_relief = 0.0;
 if (bog_cover > 0.002) {
  float hummock = ground_noise(turn * 2.13 + vec2(1.72, 8.1));
  float cushion = ground_noise(turn * vec2(7.2, 9.4) + hummock);
  float basin_wetness = 1.0 - smoothstep(-0.05, 0.17, floor_height + 0.08 * (hummock - 0.5));
  float mat = smoothstep(-0.061, 0.081, floor_height + 0.085 * (cushion - 0.5)
   + 0.042 * (hummock - 0.5));
  float cover = smoothstep(0.26, 0.70, 0.59 * cushion + 0.41 * hummock);
  float fibres = ground_noise(turn * vec2(17.0, 63.0) + vec2(3.2, 2.1) * cushion);
  vec3 peat = mix(vec3(0.057, 0.039, 0.026), vec3(0.153, 0.105, 0.058), 0.72 * cushion + 0.28 * fibres);
  peat *= mix(1.0, 0.63, basin_wetness);
  vec3 moss_lawn = mix(vec3(0.135, 0.163, 0.052), vec3(0.291, 0.305, 0.103), cover);
  vec3 hummock_moss = mix(vec3(0.156, 0.105, 0.061), vec3(0.308, 0.196, 0.108), cover);
  float rust = smoothstep(0.37, 0.76, 0.66 * hummock + 0.34 * cushion) * (1.0 - .53 * basin_wetness);
  vec3 sphagnum = mix(moss_lawn, hummock_moss, rust);
  // Centimetre-scale moss heads connect the modeled cushions with the surface between them.
  float detail_weight = 1.0 - smoothstep(0.004, 0.015, length(fwidth(position)));
  if (detail_weight > 0.0 && mat > 0.004) {
   vec2 heads = mineral_grains(position * vec2(87.0, 102.0) + vec2(0.81 * cushion, 0.52 * hummock));
   float crown = 1.0 - smoothstep(0.15, 0.73, heads.x);
   float tips = ground_noise(turn * vec2(170.0, 226.0));
   sphagnum *= 1.0 + detail_weight * (0.27 * crown + 0.19 * (tips - 0.5) - 0.10);
   bog_relief = bog_cover * mat * detail_weight * (0.0021 * crown + 0.00046 * tips);
  }
  float live = mat * (0.61 + 0.39 * cover);
  floor_color = mix(floor_color, mix(peat, sphagnum, live), bog_cover);
  peat_saturation = bog_cover * basin_wetness * (1.0 - 0.61 * live);
 }
 float marl_relief = 0.0;
 float cedar_saturation = 0.0;
 float seep_saturation = 0.0;
 if (fen_masks.x > 0.002) {
  float marl_patch = ground_noise(turn * vec2(2.4, 1.7));
  float grains = ground_noise(position * vec2(23.7, 29.1));
  vec3 damp_earth = vec3(0.126, 0.119, 0.076) * (0.86 + 0.33 * grains);
  float mineral_streak = ground_noise((position + vec2(0.46 * marl_patch,0.0)) * vec2(15.0,2.7));
  vec3 marl = mix(vec3(0.36, 0.35, 0.30), vec3(0.56, 0.54, 0.46), mineral_streak);
  marl *= 0.83 + 0.18 * marl_patch + 0.17 * grains;
  float marl_cover = fen_masks.y * smoothstep(0.21, 0.70, marl_patch + 0.23 * detail);
  float resolved = 1.0 - smoothstep(0.009, 0.036, length(fwidth(position)));
  if (marl_cover > 0.02 && resolved > 0.0) {
   // Small pale aggregates and dark silt pockets interrupt the soft marl.
   vec2 grit = mineral_grains(turn * vec2(56.0, 67.0) + vec2(0.67 * grains, 0.89 * marl_patch));
   float specks = (1.0 - smoothstep(0.19, 0.48, grit.x)) * smoothstep(0.35, 0.85, grit.y);
   vec3 calcite = mix(vec3(0.47, 0.43, 0.34), vec3(0.72, 0.69, 0.57), grit.y);
   marl = mix(marl, calcite * (0.8 + 0.2 * grains), specks * resolved * 0.76);
   marl_relief = fen_masks.x * marl_cover * resolved * (0.0011 * specks + 0.0006 * grains);
  }
  floor_color = mix(floor_color, mix(damp_earth, marl, marl_cover), fen_masks.x * (1.0 - path));
  if (cedar_duff > 0.002) {
   vec2 fibres = vec2(turn.x * 6.7, turn.y * 3.2);
   vec3 grain_scan = texture(moss_texture, fibres + vec2(0.17, 0.37)).rgb;
   float grain_light = dot(grain_scan, vec3(0.28, 0.58, 0.14));
   float litter_edge = smoothstep(0.16, 0.63, 0.69 * cedar_duff + 0.18 * grains + 0.14 * marl_patch);
   vec3 warm_litter = mix(vec3(0.119, 0.084, 0.054), vec3(0.32, 0.221, 0.137),
    smoothstep(0.12, 0.72, 0.74 * grain_light + 0.26 * grains));
   float cover = litter_edge * fen_masks.x * (1.0 - path);
   floor_color = mix(floor_color, warm_litter, cover);
   marl_relief += 0.0016 * cover * grain_light * resolved;
  }
  vec2 fen_uv = (position - fen_region.xy) / (fen_region.zw - fen_region.xy);
  vec4 fen_surface = texture(fen_surface_mask, fen_uv) * (1.0 - path) * fen_masks.x;
  cedar_saturation = fen_surface.g;
  if (cedar_saturation > 0.002) {
   vec3 wet_grains = texture(mud_texture, turn * vec2(3.1, 4.2) + vec2(0.31, 0.76)).rgb;
   float damp_grain = dot(wet_grains, vec3(0.27, 0.59, 0.14));
   float humus = smoothstep(0.20, 0.78, 0.42 * damp_grain + 0.39 * grains + 0.19 * marl_patch);
   vec3 muck = mix(vec3(0.066, 0.051, 0.035), vec3(0.235, 0.184, 0.112), humus);
   floor_color = mix(floor_color, muck, 0.92 * cedar_saturation);
   marl_relief = mix(marl_relief, 0.0012 * damp_grain * resolved, cedar_saturation);
  }
  if (fen_surface.b + fen_surface.a > 0.004) {
   // Thin, irregular carbonate washes run between patches of exposed silt.
   float runs = ground_noise((position + vec2((marl_patch - 0.5) * 0.18, 0.0)) * vec2(15.6, 4.7));
   float cover = smoothstep(0.04, 0.73, fen_surface.b * (0.63 + 0.67 * runs));
   float crust_grain = ground_noise(turn * vec2(96.0, 83.0));
   float pores = smoothstep(0.52, 0.79, crust_grain) * resolved;
   vec3 calcite = mix(vec3(0.48, 0.44, 0.35), vec3(0.74, 0.70, 0.59), 0.42 * runs + 0.58 * grains);
   calcite *= 0.94 + 0.21 * grains - 0.18 * pores;
   seep_saturation = fen_surface.a;
   vec3 washed = mix(floor_color, floor_color * vec3(0.58, 0.65, 0.57), seep_saturation * 0.68);
   floor_color = mix(washed, calcite * mix(1.0, 0.79, seep_saturation), cover);
   marl_relief += cover * resolved * (0.0013 * grains - 0.0010 * pores);
  }
  if (fen_moss_region.z > 0.0) {
   vec2 moss_uv = (position - fen_moss_region.xy) / fen_moss_region.zw;
   if (all(greaterThanEqual(moss_uv, vec2(0.0))) && all(lessThanEqual(moss_uv, vec2(1.0)))) {
    float cover = texture(fen_moss_cover, moss_uv).r * (1.0 - path);
    if (cover > 0.002) {
     vec3 moss = texture(moss_texture, turn * 4.7 + vec2(0.43, 0.19)).rgb;
     vec3 tint = mix(vec3(0.50, 0.47, 0.36), vec3(0.70, 0.78, 0.47), 0.28 + 0.57 * grains);
     moss *= tint;
     floor_color = mix(floor_color, moss, cover);
     marl_relief *= 1.0 - cover;
    }
   }
  }
 }
 float litter_edge = track.y * (1.0 - bare_bank) * smoothstep(0.28, 0.72, 0.62 * detail + 0.38 * debris);
 vec3 duff = mix(scattered_leaves * vec3(0.56, 0.48, 0.36), soil * vec3(0.92, 0.84, 0.75), 0.51);
 floor_color = mix(floor_color, duff, 0.64 * litter_edge);
 if (exterior_tile && mountain_duff_count > 0 && floor_height > mountain_duff_level
     && all(greaterThanEqual(position, mountain_duff_bounds.xy))
     && all(lessThanEqual(position, mountain_duff_bounds.zw))) {
  float shade = 0.0;
  for (int i = 0; i < mountain_duff_count; i++) {
   vec4 pocket = mountain_duff_patches[i];
   float edge = length(position - pocket.xy) / pocket.z;
   shade = max(shade, pocket.w * (1.0 - smoothstep(0.34, 1.0, edge + 0.17 * (detail - 0.5))));
  }
  float raised = smoothstep(0.25, 0.62, floor_height - mountain_duff_level);
  float moss_fringe = smoothstep(0.50, 0.80, 0.56 * detail + 0.44 * broad);
  vec3 needles = mix(duff * vec3(0.69, 0.66, 0.59), moss * vec3(0.65, 0.72, 0.62), moss_fringe * 0.72);
  floor_color = mix(floor_color, needles, shade * raised * (1.0 - path));
 }
 float plants = 0.0;
 if (exterior_tile && lake_plant_region.z > 0.0) {
  vec2 patch_uv = (position - lake_plant_region.xy) / lake_plant_region.zw;
  if (all(greaterThanEqual(patch_uv, vec2(0.0))) && all(lessThanEqual(patch_uv, vec2(1.0)))) {
   plants = texture(lake_plant_cover, patch_uv).r;
   plants *= smoothstep(0.16, 0.43, elevation) * (1.0 - max(path, max(bare_bank, 0.76 * talus)));
   vec3 pockets = mix(soil * vec3(0.72, 0.78, 0.67), grass * vec3(0.68, 0.89, 0.69), 0.72 + 0.18 * debris);
   floor_color = mix(floor_color, pockets, plants * (0.60 + 0.32 * debris));
  }
 }
 floor_color *= mix(0.74, 1.16, 0.66 * region.a + 0.34 * broad);
 floor_color *= 1.0 - bank_band * (0.10 + 0.17 * debris);
 float sand = landform_cover.g * (1.0 - path * 0.30);
 if (sand > 0.001) {
  float grit = ground_noise(position * 13.7);
  float wrack = ground_noise(position * vec2(2.7, 6.1) + detail);
  vec3 beach = mix(vec3(0.36, 0.27, 0.16), vec3(0.64, 0.54, 0.37), 0.23 + 0.48 * detail + 0.19 * grit);
  beach *= mix(0.65, 1.0, smoothstep(-0.14, 0.28, elevation));
  beach = mix(beach, vec3(0.24, 0.186, 0.121), bank_band * smoothstep(0.62, 0.85, wrack) * 0.48);
  floor_color = mix(floor_color, beach, sand);
 }

 float ridge = 1.0 - smoothstep(1.23, 1.84, length((position - lake_center) / lake_extent));
 float rock = smoothstep(0.16, 0.38, slope + 0.19 * (detail - 0.5));
 rock *= smoothstep(0.75, 2.9, elevation) * ridge * (1.0 - max(path, creek));
 float mountain = landform_cover.r * smoothstep(9.0, 24.0, elevation);
 float outcrop = max(smoothstep(0.08, 0.31, slope), smoothstep(25.0, 34.0, elevation));
 rock = max(rock, mountain * outcrop * (1.0 - path * 0.64));
 rock = max(rock, gorge_wall);
 if (rock > 0.001) {
  vec3 projection = pow(abs(landscape_normal), vec3(3.0));
  projection /= max(0.001, projection.x + projection.y + projection.z);
  vec2 rock_z = vec2(position.x * 0.69, floor_height * 1.35 + 0.16 * position.x);
  vec2 rock_x = vec2(position.y * 0.69, floor_height * 1.35 + 0.13 * position.y);
  vec3 ref = texture(bedrock_texture, rock_x).rgb * projection.x
   + texture(bedrock_texture, position * 0.57).rgb * projection.y
   + texture(bedrock_texture, rock_z).rgb * projection.z;
  float fracture = ground_noise(position * 0.41 + vec2(11.7, -2.6));
  float seams = floor_height * 2.37 + dot(position, vec2(0.19, 0.13)) + 0.87 * fracture;
  seams += 0.31 * sin(seams * 2.1);
  float seam_edge = fwidth(seams);
  float bed = 1.0 - smoothstep(0.022, 0.16 + min(seam_edge, 0.24), abs(fract(seams) - 0.5));
  bed *= smoothstep(0.29, 0.79, fracture + 0.12 * detail)
   * (1.0 - smoothstep(0.16, 0.62, seam_edge));
  bed *= 1.0 - mountain * 0.74;
  vec3 stone_tint = mix(vec3(0.75, 0.76, 0.72), vec3(1.00, 0.89, 0.72), broad);
  stone_tint = mix(stone_tint, vec3(0.84, 0.89, 0.95), mountain);
  vec3 weathered = ref * stone_tint * (0.79 + 0.24 * detail - 0.14 * bed);
  if (gorge_wall > 0.001) {
   float strike = dot(position, vec2(0.72, 0.69));
   float bent = floor_height + 0.023 * strike + 0.16 * (fracture - 0.5);
   float courses = bent * 1.56 + 0.42 * sin(bent * 2.32) + 0.28 * sin(bent * 4.19 + 2.3);
   float band = floor(courses);
   float texture_height = fract(courses);
   float band_tone = ground_hash(vec2(band, 4.3));
   float exposed_face = ground_noise(vec2(strike * 1.17, bent * 0.89));
   float seam = 1.0 - smoothstep(0.022, 0.16, min(texture_height, 1.0 - texture_height));
   float shale = smoothstep(0.11, 0.77, band_tone) * (0.48 + 0.52 * exposed_face);
   float joint = abs(fract(strike * 0.89 + 0.32 * band_tone + 0.21 * exposed_face) - 0.5);
   joint = (1.0 - smoothstep(0.005, 0.06, joint))
    * smoothstep(0.49, 0.73, exposed_face) * smoothstep(0.04, 0.20, texture_height);
   // Fine dark shale below the falls and more resistant buff beds toward the rim.
   float caprock = smoothstep(12.5, 15.4, floor_height + .22 * exposed_face);
   float cleavage = smoothstep(0.43, 0.82, ground_noise(vec2(strike * 2.1, bent * 19.7)));
   cleavage *= 1.0 - smoothstep(0.21, 0.65, fwidth(bent * 19.7));
   vec3 shale_tint = mix(vec3(0.66, 0.73, 0.79), vec3(0.93, 0.94, 0.92), band_tone);
   vec3 cap_tint = mix(vec3(0.90, 0.89, 0.79), vec3(1.23, 1.12, 0.94), band_tone);
   vec3 rock_tint = mix(shale_tint, cap_tint, caprock);
   float seepage = ground_noise(vec2(strike * 1.62 + 0.12 * bent, bent * 0.081));
   float damp = max(smoothstep(0.61, 0.88, seepage) * (1.0 - caprock * 0.6),
    (1.0 - smoothstep(-0.13, 0.92, -creek_depth)) * gorge_cover);
   rock_tint *= mix(vec3(1.0), vec3(0.65, 0.75, 0.77), damp);
   vec3 cliff = ref * rock_tint * (0.80 + 0.30 * exposed_face - 0.26 * seam * shale - 0.19 * joint
    - 0.17 * cleavage * (1.0 - caprock));
   weathered = mix(weathered, cliff, gorge_wall);
  }
  float stone_cover = smoothstep(0.26, 0.69, 0.67 * fracture + 0.33 * detail);
  float coverage = 0.33 + 0.57 * max(stone_cover, mountain * 0.72);
  floor_color = mix(floor_color, weathered, rock * mix(coverage, 1.0, gorge_wall));
 }

 // Low relief from the texture rides on the terrain geometry without changing contact.
 float grain = dot(floor_color, vec3(0.28, 0.55, 0.17));
 float relief = (grain + debris * 0.13) * mix(0.037, 0.014, trampled) * (1.0 - 0.25 * creek)
  * (1.0 - 0.55 * fen_masks.x * fen_masks.y) + creek_relief + trail_relief + marl_relief + bog_relief;
 float near_detail = 1.0 - smoothstep(0.018, 0.13, length(fwidth(position)));
 vec3 rx = cross(sy, NORMAL);
 vec3 ry = cross(NORMAL, sx);
 float determinant = dot(sx, rx);
 vec3 gradient = (rx * dFdx(relief) + ry * dFdy(relief)) / max(abs(determinant), 0.000001);
 NORMAL = normalize(NORMAL - sign(determinant) * near_detail * gradient);

 // A weak caustic pattern lives in the shallows. It fades with depth and distance.
 float shallow = shore * smoothstep(-0.84, -0.19, floor_height) * (1.0 - smoothstep(-0.060, 0.0, floor_height));
 if (shallow > 0.002) {
  float a = dot(position, vec2(6.9, -3.8)) + TIME * 1.13;
  float b = dot(position, vec2(-4.4, 6.3)) - TIME * 0.91;
  float weave = abs(sin(a + sin(b * 0.52) * 1.35) + sin(b + sin(a * 0.58) * 1.02));
  float ribbons = 1.0 - smoothstep(0.018, 0.22, weave);
  floor_color *= 1.0 + shallow * near_detail * ribbons * (0.11 + 0.22 * debris);
 }
 ALBEDO = floor_color;
 float wet_skin = saturation * exposed * mix(0.55, 1.0, smoothstep(-0.32, -0.08, elevation));
 wet_skin = max(wet_skin, 0.71 * cedar_saturation);
 wet_skin = max(wet_skin, 0.71 * seep_saturation);
 wet_skin = max(wet_skin, 0.70 * peat_saturation);
 ROUGHNESS = mix(0.97 - trampled * 0.10, 0.43 + 0.14 * detail, wet_skin);
 SPECULAR = mix(0.22, 0.41, wet_skin);
}
