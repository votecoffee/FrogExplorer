shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

#include "res://shaders/woodland_water_wave.gdshaderinc"

uniform bool canopy = false;
uniform bool attached_leaf = false;
uniform bool close_crown = false;
uniform bool fade_close_atlas = false;
uniform vec2 crown_card_fade = vec2(2.2, 4.1);
uniform float wind_strength : hint_range(0.0, 0.25) = 0.14;
uniform sampler2D crown_leaves : source_color, filter_linear_mipmap, repeat_disable;
// Sugar maple channels store veins, pigment variation and fine grain.
uniform sampler2D sugar_maple_tissue : filter_linear_mipmap_anisotropic, repeat_disable;
varying float leaf_shimmer;
varying vec3 foliage_point;
uniform float water_wave_scale = 0.0;
uniform vec2 water_wave_origin = vec2(0.0);
uniform bool free_floating = false;
uniform float water_surface_lift = 0.0;
uniform vec4 water_wave_grid = vec4(0.0);
uniform bool underwater_current = false;
uniform float submerged_stem_depth = 0.0;
uniform bool loose_stems = false;
uniform bool parallel_veins = false;
uniform bool christmas_fern = false;
uniform bool glaucous_leaf_underside = false;
uniform bool partridgeberry_leaf = false;
uniform bool hobblebush_leaf = false;
uniform bool striped_maple_leaf = false;
uniform bool mayapple_leaf = false;
uniform bool jack_leaf = false;
uniform bool marigold_leaf = false;
uniform bool ginger_leaf = false;
uniform bool sensitive_fern = false;
uniform bool jewelweed = false;
uniform bool trillium_leaf = false;
uniform bool painted_trillium = false;
uniform bool pickerelweed = false;
uniform bool arrowhead_leaf = false;
uniform bool cardinal_flower = false;
uniform bool spatterdock_leaf = false;
uniform bool watershield_leaf = false;
uniform bool water_stargrass = false;
uniform bool waterweed_leaf = false;
uniform bool coontail_leaf = false;
uniform bool pondweed_leaf = false;
uniform bool bulrush_surface = false;
uniform bool bur_reed = false;
uniform bool water_plantain_leaf = false;
uniform bool water_marigold = false;
uniform bool wild_celery = false;
uniform bool duckweed_frond = false;
uniform bool new_england_aster = false;
uniform int arcuate_vein_pairs : hint_range(0, 5) = 0;
uniform float leaf_gloss : hint_range(0.0, 1.0) = 0.0;
uniform bool harebell = false;
uniform bool pitcher_veins = false;
uniform int bog_evergreen = 0;
uniform bool spotted_joe_pye = false;

float water_mesh_wave(vec2 point) {
 // The lake's coarse PlaneMesh displaces its vertices, then interpolates inside each triangle.
 vec2 cell_size = water_wave_grid.zw;
 vec2 cell = (point - water_wave_grid.xy) / cell_size;
 vec2 corner = water_wave_grid.xy + floor(cell) * cell_size;
 vec2 weights = fract(cell);
 float b = woodland_water_wave(corner + vec2(cell_size.x, 0.0), water_wave_scale, TIME);
 float c = woodland_water_wave(corner + vec2(0.0, cell_size.y), water_wave_scale, TIME);
 if (weights.x + weights.y <= 1.0) {
  float a = woodland_water_wave(corner, water_wave_scale, TIME);
  return a + weights.x * (b - a) + weights.y * (c - a);
 }
 float d = woodland_water_wave(corner + cell_size, water_wave_scale, TIME);
 return d + (1.0 - weights.y) * (b - d) + (1.0 - weights.x) * (c - d);
}

void vertex() {
 vec3 world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 float gust = sin(dot(world_point.xz, vec2(0.24, 0.19)) - TIME * 1.15);
 float ripple = sin(dot(world_point, vec3(0.71, 0.83, -0.53)) - TIME * 2.37);
 float anchor = smoothstep(0.07, 1.02, VERTEX.y);
 float flutter = 0.0;
 leaf_shimmer = 0.0;
 if (canopy && UV2.y >= 0.0 && UV.x == 1.0) {
  // Modeled blades share the canopy surface while their petioles stay on the twig.
  anchor = 0.046 * UV2.y * UV2.y;
  flutter = 0.095 * sin(dot(world_point, vec3(2.1, 3.4, -2.6)) - TIME * 6.4);
 } else if (canopy) {
  // UV2.x runs along the woody shoot. Keep the petiole end near the branch.
  anchor = 0.10 + 0.75 * UV2.x * UV2.x;
  flutter = 0.17 * sin(dot(world_point, vec3(1.9, 3.1, -2.4)) - TIME * 5.0);
  if (UV2.y < -2.5) {
   // The flattened petioles let cottonwood leaves twist rapidly in short gusts.
   float twist = sin(dot(world_point, vec3(5.2, 2.1, -4.7)) - TIME * 12.6);
   flutter += 0.28 * twist;
   leaf_shimmer = 0.11 * twist * (0.55 + 0.45 * gust);
  }
 } else if (attached_leaf) {
  // Here each UV2.y starts at a real petiole or needle base. Leave it fixed.
  float along = clamp(UV2.y, 0.0, 1.0);
  anchor = 0.36 * along * along * UV.x;
  flutter = 0.24 * sin(dot(world_point, vec3(6.1, 3.9, -5.5)) - TIME * 7.7);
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
  vec2 wave_point = world_point.xz + breeze.xz - water_wave_origin;
  float wave = water_wave_grid.z > 0.0 ? water_mesh_wave(wave_point)
   : woodland_water_wave(wave_point, water_wave_scale, TIME);
  if (free_floating) {
   breeze.y += water_surface_lift + wave;
  } else {
   float surface_motion = smoothstep(-0.45, 0.0, VERTEX.y);
   breeze.y += surface_motion * wave;
  }
 }
 foliage_point = world_point + breeze;
 // Convert from a common world breeze to each plant's rotated and scaled mesh.
 vec3 model_x = MODEL_MATRIX[0].xyz;
 vec3 model_y = MODEL_MATRIX[1].xyz;
 vec3 model_z = MODEL_MATRIX[2].xyz;
 VERTEX += vec3(dot(breeze, model_x) / max(0.0001, dot(model_x, model_x)),
  dot(breeze, model_y) / max(0.0001, dot(model_y, model_y)),
  dot(breeze, model_z) / max(0.0001, dot(model_z, model_z)));
}

float leaf_vein(vec2 blade, vec2 tip, float width) {
 float along = clamp(dot(blade, tip) / dot(tip, tip), 0.0, 1.0);
 float gap = length(blade - along * tip);
 float blur = fwidth(gap);
 return (1.0 - smoothstep(width, width + 0.015 + min(0.080, blur), gap))
  * (1.0 - smoothstep(0.04, 0.17, blur)) * (1.0 - 0.67 * smoothstep(0.5, 1.0, along));
}

void fragment() {
 if (close_crown) {
  float distance_to_eye = distance(foliage_point, CAMERA_POSITION_WORLD);
  float visible = 1.0 - smoothstep(mix(crown_card_fade.x, crown_card_fade.y, 0.54), crown_card_fade.y, distance_to_eye);
  float threshold = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
  if (visible <= threshold) {
   discard;
  }
 }
 vec3 tone = COLOR.rgb;
 float coverage = 1.0;
 float cutoff = 0.39;
 float leaf_detail = 0.0;
 float transmission = 0.0;
 bool cardinal_petal = cardinal_flower && UV2.y >= -3.101 && UV2.y <= -2.999;
 bool trillium_petal = trillium_leaf && UV2.y <= -1.799 && UV2.y >= -1.901;
 bool trillium_fruit = trillium_leaf && abs(UV2.y + 1.53) < 0.004;
 bool pickerel_guide = pickerelweed && UV2.y >= -2.101 && UV2.y <= -1.999;
 bool pickerel_lobe = pickerelweed && abs(UV2.y + 1.58) < 0.004;
 bool pickerel_fruit = pickerelweed && abs(UV2.y + 1.55) < 0.004;
 bool tulip_blade = (attached_leaf || canopy) && UV.x >= 0.99 && abs(UV.y - 4.0) < 0.01 && UV2.y >= 0.0;
 bool sugar_blade = attached_leaf && UV.x >= 0.99 && UV.y >= 3.0 && UV.y < 3.5 && UV2.y >= 0.0;
 bool beech_blade = (attached_leaf || canopy) && UV.x >= 0.99 && UV.y >= 5.0 && UV.y < 5.5 && UV2.y >= 0.0;
 bool sycamore_blade = attached_leaf && UV.x >= 0.99 && UV.y >= 6.0 && UV.y < 6.5 && UV2.y >= 0.0;
 bool basswood_blade = (attached_leaf || canopy) && UV.x >= 0.99 && UV.y >= 7.0 && UV.y < 7.5 && UV2.y >= 0.0;
 bool hickory_blade = attached_leaf && UV.x >= 0.99 && UV.y >= 8.0 && UV.y < 8.5 && UV2.y >= 0.0;
 bool oak_blade = attached_leaf && UV.x >= 0.99 && UV.y >= 9.0 && UV.y < 9.5 && UV2.y >= 0.0;
 bool hemlock_needle = (attached_leaf || canopy) && UV.x >= 0.99 && abs(UV.y - 10.0) < 0.01 && UV2.y >= 0.0;
 bool pine_needle = (attached_leaf || canopy) && UV.x >= 0.99 && abs(UV.y - 11.0) < 0.01 && UV2.y >= 0.0;
 bool cedar_scale = (attached_leaf || canopy) && UV.x >= 0.99 && abs(UV.y - 12.0) < 0.01 && UV2.y >= 0.0;
 // The two atlas tags are -2 and -3. Leave room for interpolant rounding.
 if (canopy && UV2.y > -3.25 && UV2.y < -1.75) {
  vec4 spray = texture(crown_leaves, UV);
  float tissue = smoothstep(0.39, 0.87, spray.r);
  tone *= mix(vec3(0.67, 0.72, 0.66), vec3(1.13, 1.15, 1.04), tissue);
  if (!FRONT_FACING) {
   tone = mix(tone, tone * vec3(1.14, 1.14, 1.21), 0.65);
  }
  tone *= 1.0 + leaf_shimmer;
  coverage = spray.a;
  if (fade_close_atlas) {
   // Near the lens, individual blades take the place of broad canopy cards.
   float distance_to_eye = distance(foliage_point, CAMERA_POSITION_WORLD);
   if (distance_to_eye <= crown_card_fade.x) {
    discard;
   }
   coverage *= smoothstep(crown_card_fade.x, crown_card_fade.y, distance_to_eye);
  }
  // Keep individual needles from disappearing as their mask becomes subpixel.
  float texel_span = dot(fwidth(UV), vec2(textureSize(crown_leaves, 0)));
  cutoff = mix(0.39, 0.15, smoothstep(2.0, 8.0, texel_span));
  leaf_detail = 0.64 + 0.17 * tissue;
 } else if (canopy && (UV2.y < 0.0 || UV.x < 0.99)) {
  leaf_detail = 0.74;
  transmission = 0.53;
 } else if (pitcher_veins && UV2.y >= 0.0) {
  bool hood = UV2.y >= 2.0;
  float tip = hood ? UV2.y - 2.0 : UV2.y;
  float width = hood ? mix(12.0, 7.5, tip) : 9.0;
  float main = (UV2.x - (hood ? 0.5 : 0.0)) * width + 0.13 * sin(tip * 9.0 + UV2.x * 13.0);
  float branch = 9.8 * tip + 0.66 * sin(main * TAU + tip * 1.8) + 0.28 * sin(main * 1.9);
  float vein = abs(fract(main + 0.5) - 0.5);
  float cross_vein = abs(fract(branch + 0.5) - 0.5);
  float ribs = 1.0 - smoothstep(0.025, 0.078 + 0.5 * fwidth(main), vein);
  float net = 1.0 - smoothstep(0.013, 0.060 + 0.34 * fwidth(branch), cross_vein);
  float detail = 1.0 - smoothstep(0.18, 0.72, max(fwidth(main), fwidth(branch)));
  vec3 wine = tone * vec3(0.86, 0.36, 0.62) + vec3(0.047, 0.004, 0.018);
  float pigment = max(0.87 * ribs, (hood ? 0.63 : 0.44) * net);
  tone = mix(tone * (0.88 + 0.17 * tip), wine, detail * pigment);
  if (hood) {
   // Short, downward hairs catch the light on the part of the hood facing the cup.
   vec2 bristle = vec2(183.0 * UV2.x, 94.0 * tip);
   float hair = abs(fract(bristle.x + 0.35 * bristle.y + sin(floor(bristle.y) * 4.8)) - 0.5);
   float tip_mask = smoothstep(0.13, 0.40, fract(bristle.y)) * (1.0 - smoothstep(0.6, 0.98, fract(bristle.y)));
   float hair_detail = 1.0 - smoothstep(0.36, 0.93, max(fwidth(bristle.x), fwidth(bristle.y)));
   tone *= 1.0 + hair_detail * tip_mask * (1.0 - smoothstep(0.04, 0.24, hair)) * 0.26;
  }
  leaf_detail = 0.91;
  transmission = 0.49;
 } else if (UV2.y <= -10.0) {
  // The jewelweed's pouch and lower lobes carry red-brown markings, with variable density.
  bool jewel_pouch = jewelweed && UV2.y <= -14.0;
  bool mint_lip = UV2.y <= -12.0 && !jewel_pouch;
  float start = jewel_pouch ? -14.0 : (mint_lip ? -12.0 : -10.0);
  float along = clamp(start - UV2.y, 0.0, 1.0);
  vec2 density = jewel_pouch ? vec2(16.0, 11.0) : (mint_lip ? vec2(3.0, 5.0) : vec2(7.0, 8.0));
  vec2 patch = vec2(UV2.x, along) * density;
  vec2 cell = floor(patch);
  float seed = fract(sin(dot(cell, vec2(52.83, 173.27))) * 10492.57);
  vec2 spot = vec2(0.5) + 0.32 * vec2(sin(seed * 21.4), sin(seed * 33.9));
  vec2 offset = (fract(patch) - spot) * vec2(1.12, 0.87);
  float radius = length(offset);
  float blur = min(0.21, max(fwidth(radius), 0.019));
  if (jewelweed) {
   radius += 0.022 * sin(offset.x * 38.0 + seed * 7.0) * cos(offset.y * 32.0);
  }
  float blotch = jewelweed ? 0.23 : 0.083;
  float pigment = (1.0 - smoothstep(0.072 + blotch * seed, 0.092 + blotch * seed + blur, radius))
   * (jewelweed ? smoothstep(0.29, 0.59, seed) : smoothstep(0.32, 0.66, seed));
  if (jewel_pouch) {
   pigment *= (0.14 + 0.62 * smoothstep(-0.27, 0.77, -sin(UV2.x * TAU)))
    * smoothstep(0.12, 0.42, along) * (1.0 - smoothstep(0.86, 1.0, along));
  } else {
   pigment *= 1.0 - smoothstep(0.57, 0.95, along);
  }
  vec3 spot_color = mint_lip ? vec3(0.37, 0.23, 0.50) : vec3(0.49, 0.076, 0.035);
  tone = mix(tone, spot_color, pigment * (jewelweed ? 0.91 : 0.89));
  leaf_detail = 0.40;
 } else if (UV2.y <= -7.0) {
  // The tightly packed flowers and seeds give cattail spikes a matte, felted surface.
  vec2 grain_uv = vec2(fract(UV2.x) * 121.0, (-7.0 - UV2.y) * 272.0);
  float fleck = fract(sin(dot(floor(grain_uv), vec2(41.63, 289.1))) * 20431.57);
  float grain = sin(grain_uv.x * TAU + 2.1 * sin(grain_uv.y * 1.64)) * cos(grain_uv.y * 3.7);
  float near = 1.0 - smoothstep(0.29, 1.04, max(fwidth(grain_uv.x), fwidth(grain_uv.y)));
  tone *= 0.98 + 0.028 * sin(grain_uv.y * 0.48) + near * (0.22 * (fleck - 0.5) + 0.072 * grain);
 } else if (UV2.y <= -4.0) {
  // Blue flag falls have a white throat with a yellow guide and violet veins.
  float along = clamp(-4.0 - UV2.y, 0.0, 1.0);
  float spread = abs(2.0 * UV2.x - 1.0);
  float throat = smoothstep(0.09, 0.35, along) * (1.0 - smoothstep(0.51, 0.75, along))
   * (1.0 - smoothstep(0.60, 0.98, spread));
  float guide = smoothstep(0.16, 0.36, along) * (1.0 - smoothstep(0.51, 0.66, along))
   * (1.0 - smoothstep(0.13, 0.29, spread));
  float veins = spread * (6.4 + 2.85 * along) - 0.61 * sin(along * 3.0 + spread);
  float feather = fwidth(veins);
  float lines = (1.0 - smoothstep(0.055, 0.13 + 0.28 * feather, abs(fract(veins) - 0.5)))
   * (1.0 - smoothstep(0.36, 0.72, feather)) * smoothstep(0.13, 0.35, along);
  vec3 violet = tone;
  tone = mix(tone, vec3(0.91, 0.85, 0.93), throat * 0.94);
  tone = mix(tone, vec3(1.0, 0.74, 0.19), guide * 0.90);
  tone = mix(tone, violet * 0.56, lines * (0.20 + 0.54 * throat) * (1.0 - 0.70 * guide));
  leaf_detail = 0.47;
 } else if (jack_leaf && UV2.y <= -1.649 && UV2.y >= -1.731) {
  // The green sheath is longitudinally ribbed, with wine-colored bands inside some hoods.
  bool striped = UV2.x > 1.5;
  float u = clamp(UV2.x - (striped ? 2.0 : 0.0), 0.0, 1.0);
  float along = clamp((-1.65 - UV2.y) / 0.08, 0.0, 1.0);
  float lane = 10.0 * u + 0.12 * sin(u * 23.0 + along * 4.0) + 0.09 * along;
  float band = abs(fract(lane + 0.5) - 0.5);
  float blur = min(0.23, fwidth(lane));
  float rib = 1.0 - smoothstep(0.026, 0.087 + blur, band);
  float pigment = (1.0 - smoothstep(0.20, 0.39 + blur, band))
   * smoothstep(0.07, 0.25, along) * (1.0 - 0.68 * smoothstep(0.76, 1.0, along));
  float hem = smoothstep(0.465, 0.50, abs(u - 0.5)) * smoothstep(0.20, 0.50, along);
  if (striped) {
   vec3 wine = FRONT_FACING ? vec3(0.29, 0.12, 0.16) : vec3(0.21, 0.062, 0.105);
   tone = mix(tone, wine, pigment * (FRONT_FACING ? 0.88 : 0.97));
   tone = mix(tone, vec3(0.65, 0.70, 0.39), (0.13 * rib + 0.38 * hem) * (1.0 - pigment));
  } else {
   tone *= (0.89 + 0.14 * rib + 0.075 * cos(lane * TAU) + 0.09 * hem);
   if (!FRONT_FACING) {
    tone *= vec3(0.79, 0.84, 0.72);
   }
  }
  leaf_detail = 0.73;
 } else if ((marigold_leaf || ginger_leaf) && UV2.y >= 0.0) {
  // Fan veins radiate from the notch where the long leaf stalk joins the blade.
  vec2 blade = UV2 - vec2(0.5, 0.41);
  float reach = length(blade);
  float angle = atan(blade.x, blade.y + 0.0001);
  float rays = (ginger_leaf ? 1.32 : 1.76) * angle + 0.14 * sin(angle * 4.1 + reach * 5.7);
  float forks = rays * 1.9 + 0.67 * sqrt(reach);
  float main_gap = abs(fract(rays + 0.5) - 0.5);
  float fork_gap = abs(fract(forks + 0.5) - 0.5);
  float rib = (1.0 - smoothstep(0.023, 0.062 + min(0.10, fwidth(rays)), main_gap))
   * smoothstep(0.009, 0.070, reach) * (1.0 - 0.80 * smoothstep(0.37, 0.56, reach));
  float branch = (1.0 - smoothstep(0.017, 0.043 + min(0.11, fwidth(forks)), fork_gap))
   * smoothstep(0.095, 0.32, reach);
  float tissue = 0.037 * sin(angle * 9.7 + reach * 28.0) * cos(reach * 21.0);
  vec3 veins = FRONT_FACING ? vec3(0.55, 0.67, 0.30) : vec3(0.66, 0.72, 0.43);
  tone = mix(tone * (1.0 + tissue), veins, max(0.38 * rib, 0.16 * branch));
  if (!FRONT_FACING) {
   tone = mix(tone, vec3(0.53, 0.63, 0.40), 0.28);
  }
  if (ginger_leaf) {
   float network = 2.6 * rays + 13.0 * reach + 0.29 * sin(angle * 9.0);
   float cell = abs(fract(network + 0.5) - 0.5);
   float net = (1.0 - smoothstep(0.022, 0.07 + min(0.12, fwidth(network)), cell))
    * (1.0 - smoothstep(0.22, 0.58, fwidth(network))) * smoothstep(0.09, 0.32, reach);
   float pile = cos(blade.x * 715.0 + sin(blade.y * 93.0)) * sin(blade.y * 637.0);
   float close_view = 1.0 - smoothstep(0.0025, 0.0085, max(fwidth(blade.x), fwidth(blade.y)));
   tone = mix(tone, veins, 0.10 * net) * (1.0 + 0.042 * close_view * pile);
  }
  leaf_detail = 1.0;
  transmission = 0.41;
 } else if (sensitive_fern && UV2.y >= 0.0) {
  // The side veins of sterile leaflets join into a fine net between the ribs.
  bool wing = UV2.y >= 2.0;
  float tip = wing ? UV2.y - 2.0 : UV2.y;
  float side = UV2.x - 0.5;
  float span = abs(side) * 2.0;
  float axis_blur = min(0.032, fwidth(UV2.x));
  float rib = 1.0 - smoothstep(0.017, 0.036 + axis_blur, abs(side));
  float row = tip * (wing ? 20.0 : 10.31) - 0.80 * pow(span, 0.80) + 0.13 * sin(tip * 19.0 + 5.6 * side);
  float row_blur = fwidth(row);
  float branch = 1.0 - smoothstep(0.024, 0.076 + min(0.16, row_blur), abs(fract(row + 0.5) - 0.5));
  branch *= (1.0 - smoothstep(0.17, 0.58, row_blur)) * smoothstep(0.055, 0.23, span);
  float along = 4.56 * span + 0.18 * sin(tip * 23.0 + side * 18.0);
  float left = row * 1.52 + along;
  float right = row * 1.52 - along + 0.22 * sin(along * 3.3 + tip * 14.0);
  float gap = min(abs(fract(left + 0.5) - 0.5), abs(fract(right + 0.5) - 0.5));
  float mesh_blur = max(fwidth(left), fwidth(right));
  float net = (1.0 - smoothstep(0.012, 0.056 + min(0.19, mesh_blur), gap))
   * (1.0 - smoothstep(0.20, 0.53, mesh_blur)) * smoothstep(0.16, 0.66, span);
  float tissue = sin(22.0 * tip + side * 15.0) * cos(19.0 * side - tip * 8.0);
  vec3 veins = FRONT_FACING ? vec3(0.53, 0.65, 0.36) : vec3(0.68, 0.75, 0.48);
  float vein_strength = max((wing ? 0.43 : 0.32) * rib, max(0.23 * branch, 0.165 * net));
  tone = mix(tone * (1.0 + 0.039 * tissue), veins, vein_strength);
  if (!FRONT_FACING) {
   tone = mix(tone, vec3(0.58, 0.69, 0.49), 0.19);
  }
  leaf_detail = 1.0;
  transmission = 0.44;
 } else if (new_england_aster && abs(UV2.y + 1.74) < 0.004) {
  vec2 cell_uv = UV * vec2(19.0, 486.0);
  vec2 tile = floor(cell_uv);
  float phase = fract(sin(dot(tile, vec2(47.18, 91.44))) * 10468.43);
  vec2 hair_uv = fract(cell_uv) - vec2(0.5 + (phase - 0.5) * 0.57, 0.48);
  float line = length(vec2((hair_uv.x - 0.24 * hair_uv.y) * 5.0, hair_uv.y));
  float antialias = 1.0 - smoothstep(0.13, 0.80, max(fwidth(cell_uv.x), fwidth(cell_uv.y)));
  float sheen = (1.0 - smoothstep(0.096, 0.27, line)) * antialias;
  tone *= 0.93 + 0.13 * cos(TAU * UV.x * 5.0);
  tone = mix(tone, vec3(0.74, 0.71, 0.49), sheen * (0.31 + 0.35 * phase));
  transmission = 0.34;
 } else if (new_england_aster && UV2.y >= 0.0) {
  if (UV2.y >= 4.0) {
   // Small dark glands stand out on the green bracts under the head.
   float t = UV2.y - 4.0;
   vec2 grid = vec2(UV2.x * 7.0, t * 14.0);
   vec2 cell = floor(grid);
   float jitter = fract(sin(dot(cell, vec2(19.53, 53.41))) * 17439.37);
   vec2 offset = fract(grid) - vec2(0.33 + 0.34 * jitter, 0.48);
   float bead = length(offset * vec2(0.85, 1.25));
   float detail = 1.0 - smoothstep(0.15, 0.69, max(fwidth(grid.x), fwidth(grid.y)));
   float gland = (1.0 - smoothstep(0.076, 0.21, bead)) * detail * smoothstep(0.15, 0.67, jitter);
   float rib = 1.0 - smoothstep(0.028, 0.071, abs(UV2.x - 0.5));
   tone = mix(tone * (0.91 + 0.15 * t + 0.11 * rib), vec3(0.21, 0.15, 0.12), 0.58 * gland);
   leaf_detail = 0.64;
  } else {
   float t = clamp(UV2.y, 0.0, 1.0);
   float spread = abs(UV2.x - 0.5);
   float rib = 1.0 - smoothstep(0.008, 0.019 + min(0.026, fwidth(UV2.x)), spread);
   float arc = abs(spread - 0.285 * sin(PI * clamp(t * 1.06, 0.0, 1.0)));
   float side_rib = (1.0 - smoothstep(0.004, 0.016 + min(0.025, fwidth(arc)), arc))
    * smoothstep(0.01, 0.13, t) * (1.0 - smoothstep(0.83, 1.0, t));
   vec2 pile = UV2 * vec2(211.0, 133.0);
   float grain = sin(pile.x + 2.1 * cos(pile.y * 1.74)) * cos(pile.y * 2.71);
   float fade = 1.0 - smoothstep(0.14, 0.74, max(fwidth(pile.x), fwidth(pile.y)));
   vec3 veins = FRONT_FACING ? vec3(0.58, 0.70, 0.44) : vec3(0.67, 0.75, 0.52);
   tone = mix(tone * (1.0 + 0.072 * grain * fade), veins, max(0.44 * rib, 0.27 * side_rib));
   if (!FRONT_FACING) {
    tone = mix(tone, vec3(0.47, 0.60, 0.41), 0.28);
   }
   leaf_detail = 0.91;
   transmission = 0.43;
  }
 } else if (water_plantain_leaf && UV2.y >= 0.0) {
  // The midrib and a few strong ribs run from the petiole almost to the point.
  float along = UV2.y;
  float spread = abs(UV2.x - 0.5);
  float width = min(0.045, 0.42 * fwidth(spread));
  float midrib = 1.0 - smoothstep(0.010, 0.032 + width, spread);
  float outer = spread + 0.029 * sin(along * PI) * smoothstep(0.06, 0.47, spread);
  float first = 1.0 - smoothstep(0.008, 0.022 + width, abs(outer - 0.168));
  float second = 1.0 - smoothstep(0.005, 0.017 + width, abs(outer - 0.322));
  float third = 1.0 - smoothstep(0.003, 0.011 + width, abs(outer - 0.431));
  vec3 rib = FRONT_FACING ? vec3(0.51, 0.64, 0.37) : vec3(0.63, 0.72, 0.48);
  float cross_vein = along * 14.0 - spread * 2.7 + 0.22 * sin(spread * TAU * 4.0);
  float cross_detail = 1.0 - smoothstep(0.19, 0.48, fwidth(cross_vein));
  float mesh = (1.0 - smoothstep(0.016, 0.10 + 0.28 * fwidth(cross_vein),
   abs(fract(cross_vein + 0.5) - 0.5))) * cross_detail;
  float taper = 1.0 - smoothstep(0.82, 1.0, along);
  float ribs = max(0.42 * midrib, max(0.30 * first, max(0.26 * second, 0.16 * third)));
  tone *= 0.94 + 0.068 * along + 0.035 * sin(along * 25.0 + spread * 17.0);
  tone = mix(tone, rib, taper * max(ribs, 0.073 * mesh));
  if (!FRONT_FACING) {
   tone = mix(tone, vec3(0.53, 0.64, 0.43), 0.29);
  }
  leaf_detail = 0.92;
  transmission = 0.43;
 } else if (water_plantain_leaf && abs(UV2.y + 2.45) < 0.004) {
  // The base of each petal carries a small golden wash.
  float yellow = 1.0 - smoothstep(0.16, 0.41, UV2.x);
  tone = mix(tone, vec3(0.85, 0.65, 0.27), 0.65 * yellow);
 } else if (water_plantain_leaf && abs(UV2.y + 2.48) < 0.004) {
  // Each fruit has one narrow groove on the exposed side of its rounded back.
  float seam = min(UV2.x, 1.0 - UV2.x);
  tone *= 0.67 + 0.33 * smoothstep(0.025, 0.105 + fwidth(seam), seam);
 } else if (duckweed_frond && UV2.y >= 0.0) {
  bool underside = UV2.y >= 2.0;
  float along = UV2.y - (underside ? 2.0 : 0.0);
  float width = abs(UV2.x - 0.5);
  float span = sin(PI * clamp((along - 0.20) / 0.80, 0.0, 1.0));
  float center = 1.0 - smoothstep(0.010, 0.026 + fwidth(width), width);
  float side = 1.0 - smoothstep(0.012, 0.036 + fwidth(width), abs(width - 0.29 * span));
  float fan = smoothstep(0.19, 0.35, along) * (1.0 - smoothstep(0.72, 0.98, along));
  float veins = fan * max(0.34 * center, 0.22 * side);
  float raised = smoothstep(0.50, 0.88, along) * (1.0 - smoothstep(0.08, 0.53, width));
  tone = mix(tone, vec3(0.66, 0.74, 0.39), veins * (underside ? 0.25 : 0.57));
  tone *= 0.96 + 0.07 * raised - 0.14 * smoothstep(0.35, 0.50, width);
  if (underside) {
   tone = mix(tone, vec3(0.57, 0.64, 0.40), 0.22);
  }
  leaf_detail = underside ? 0.49 : 0.86;
  transmission = 0.39;
 } else if (wild_celery && UV2.y >= 0.0) {
  // The translucent middle band is bordered by darker tissue on both sides.
  float along = UV2.y;
  float across = abs(2.0 * UV2.x - 1.0);
  float middle = 1.0 - smoothstep(0.36, 0.53, across);
  float line = across * 6.2 + 0.10 * sin(along * 5.9);
  float thread = 1.0 - smoothstep(0.052, 0.16 + fwidth(line), abs(fract(line + 0.5) - 0.5));
  float lattice = along * 121.0 + 0.75 * across;
  float crossbar = (1.0 - smoothstep(0.069, 0.18 + fwidth(lattice), abs(fract(lattice + 0.5) - 0.5)))
   * (1.0 - smoothstep(0.46, 0.90, fwidth(lattice)));
  float strip = middle * (0.33 + 0.09 * thread - 0.066 * crossbar);
  tone = mix(tone * (0.91 + 0.13 * thread), vec3(0.63, 0.70, 0.37), strip);
  if (!FRONT_FACING) {
   tone = mix(tone, vec3(0.46, 0.58, 0.37), 0.23);
  }
  leaf_detail = 0.92;
  transmission = 0.39;
 } else if (wild_celery && abs(UV2.y + 2.64) < 0.004) {
  float ribs = 0.5 + 0.5 * cos(UV.x * TAU * 9.0);
  tone *= (0.90 + 0.14 * ribs) * (0.91 + 0.08 * smoothstep(0.01, 0.063, UV.y));
 } else if (water_marigold && UV2.y >= 0.0) {
  float along = UV2.y;
  float across = abs(2.0 * UV2.x - 1.0);
  float midrib = 1.0 - smoothstep(0.016, 0.069 + fwidth(across), across);
  float branch = along * 7.8 - across * 1.9 + 0.35 * across * across;
  float ribs = (1.0 - smoothstep(0.065, 0.17 + fwidth(branch), abs(fract(branch + 0.5) - 0.5)))
   * smoothstep(0.08, 0.25, across) * (1.0 - smoothstep(0.79, 1.0, across));
  float taper = 1.0 - smoothstep(0.63, 0.99, along);
  tone = mix(tone, vec3(0.52, 0.62, 0.30), (0.38 * midrib + 0.17 * ribs) * taper);
  if (!FRONT_FACING) {
   tone = mix(tone, vec3(0.53, 0.61, 0.42), 0.25);
  }
  leaf_detail = 0.90;
  transmission = 0.34;
 } else if (water_marigold && abs(UV2.y + 2.49) < 0.004) {
  leaf_detail = 0.52;
  transmission = 0.29;
 } else if (water_marigold && abs(UV2.y + 2.54) < 0.004) {
  float width = abs(2.0 * UV.x - 1.0);
  float vein = width * (5.5 + 0.65 * UV.y);
  float grain = 1.0 - smoothstep(0.048, 0.15 + fwidth(vein), abs(fract(vein + 0.5) - 0.5));
  tone = mix(tone, vec3(0.81, 0.41, 0.055), 0.38 * (1.0 - smoothstep(0.10, 0.58, UV.y)));
  tone *= 1.0 - 0.17 * grain * (1.0 - smoothstep(0.76, 1.0, UV.y));
 } else if (water_marigold && abs(UV2.y + 2.58) < 0.004) {
  float green = smoothstep(0.66, 0.81, UV.y);
  float ridges = cos(UV.x * TAU * 7.0);
  tone = mix(vec3(0.34, 0.24, 0.19), tone, 0.29 + 0.71 * green) * (1.0 + 0.075 * ridges);
 } else if (bur_reed && UV2.y >= 0.0) {
  float across = abs(2.0 * UV2.x - 1.0);
  float along = UV2.y;
  float midrib = 1.0 - smoothstep(0.016, 0.085 + fwidth(across), across);
  float thread = across * 8.3 + 0.07 * sin(along * 23.0);
  float veins = (1.0 - smoothstep(0.050, 0.15 + fwidth(thread), abs(fract(thread + 0.5) - 0.5)))
   * (1.0 - smoothstep(0.45, 0.90, fwidth(thread)));
  float lengthwise = 0.94 + 0.08 * smoothstep(0.05, 0.58, along);
  tone *= lengthwise * (0.97 + 0.11 * veins);
  tone = mix(tone, vec3(0.61, 0.70, 0.40), midrib * (0.49 - 0.28 * smoothstep(0.24, 0.99, along)));
  leaf_detail = 0.87;
  transmission = 0.33;
 } else if (bur_reed && abs(UV2.y + 2.70) < 0.004) {
  // A faint seam follows the fruit shoulder and fades toward the basal scales.
  float ridge = 0.5 + 0.5 * cos(TAU * 5.0 * UV.x);
  float shoulder = smoothstep(0.003, 0.008, UV.y);
  tone *= mix(0.91, 1.08, shoulder) * (0.94 + 0.11 * ridge);
 } else if (bulrush_surface && UV2.y >= 2.0) {
  float along = fract(UV2.y);
  float rib = 1.0 - smoothstep(0.038, 0.15 + fwidth(UV2.x), abs(UV2.x - 0.5));
  vec2 speckle = vec2(UV2.x * 7.0, along * 11.0);
  float seed = fract(sin(dot(floor(speckle), vec2(27.3, 53.1))) * 7415.83);
  vec2 local = fract(speckle) - vec2(0.30 + 0.32 * seed, 0.65 - 0.38 * seed);
  float mark_radius = length(local * vec2(1.71, 0.78));
  float mark = (1.0 - smoothstep(0.068, 0.22 + 0.21 * fwidth(mark_radius), mark_radius))
   * smoothstep(0.20, 0.72, seed);
  float margin = smoothstep(0.76, 1.0, abs(2.0 * UV2.x - 1.0));
  tone = mix(tone, vec3(0.67, 0.60, 0.35), 0.19 * rib + 0.18 * margin);
  tone = mix(tone, vec3(0.39, 0.16, 0.09), 0.48 * mark);
  transmission = 0.25;
 } else if (bulrush_surface && abs(UV2.y + 2.42) < 0.004) {
  // The smaller spikelets use scale seams on the surface of the ovoid core.
  float rows = UV.y / max(0.001, UV2.x) * 5.1;
  float shell = UV.x * 5.0 - floor(rows) * 0.43;
  float sweep = pow(abs(2.0 * fract(shell) - 1.0), 1.7);
  float seam = abs(fract(rows + 0.35 * sweep + 0.5) - 0.5);
  float shade = 1.0 - smoothstep(0.032, 0.13 + fwidth(seam), seam);
  tone *= 1.08 - 0.27 * shade + 0.09 * (1.0 - sweep);
 } else if (bulrush_surface && (abs(UV2.y + 2.36) < 0.004 || abs(UV2.y + 2.38) < 0.004)) {
  float streak = 0.5 + 0.5 * sin(UV.x * TAU * 12.0 + 0.20 * sin(UV.y * 18.0));
  tone = mix(tone, vec3(0.47, 0.61, 0.59), 0.14 + 0.095 * streak);
 } else if (bulrush_surface && abs(UV2.y + 2.37) < 0.004) {
  tone = mix(tone, vec3(0.61, 0.44, 0.30), 0.18 * smoothstep(0.44, 1.0, UV2.x));
  transmission = 0.42;
 } else if (pondweed_leaf && UV2.y >= 0.0) {
  // Longitudinal veins converge at the petiole and tip of both leaf shapes.
  float along = fract(UV2.y);
  bool floating_pondweed = UV2.y >= 2.0;
  float spread = abs(UV2.x - 0.5) * 2.0;
  float spacing = (floating_pondweed ? 20.0 : 17.0) * spread
   + 0.56 * sin(along * PI) * spread * (1.0 - spread);
  float lines = abs(fract(spacing + 0.5) - 0.5);
  float detail = 1.0 - smoothstep(0.23, 0.74, fwidth(spacing));
  float veins = (1.0 - smoothstep(0.046, 0.125 + 0.39 * fwidth(spacing), lines)) * detail;
  float rib = (1.0 - smoothstep(0.023, 0.065 + fwidth(spread), spread));
  float grain = sin(along * 21.0 + UV2.x * 17.0) * sin(along * 31.0 - UV2.x * 22.0);
  tone *= 0.91 + 0.12 * along + 0.065 * grain;
  tone = mix(tone, tone * vec3(1.25, 1.31, 0.90) + vec3(0.022, 0.031, 0.006),
   0.61 * rib + (floating_pondweed ? 0.21 : 0.37) * veins);
  leaf_detail = floating_pondweed ? 0.89 : 0.76;
  transmission = floating_pondweed ? 0.34 : 0.83;
 } else if (pondweed_leaf && abs(UV2.y + 1.0) < 0.004) {
  // Fine rust-colored specks on the stalk break up the green-brown stem.
  vec2 grid = UV * vec2(7.0, 61.0);
  float seed = fract(sin(dot(floor(grid), vec2(31.25, 27.73))) * 4673.39);
  vec2 point = fract(grid) - vec2(0.27 + 0.45 * seed, 0.63 - 0.31 * seed);
  float edge = length(point);
  float fleck = (1.0 - smoothstep(0.066, 0.19 + 0.29 * fwidth(edge), edge))
   * smoothstep(0.29, 0.60, seed);
  tone = mix(tone, vec3(0.30, 0.20, 0.095), 0.39 * fleck);
 } else if (coontail_leaf && UV2.y >= 0.0) {
  // Narrow leaf segments catch light along the spine, leaving the margins olive.
  float width = abs(UV2.x - 0.5);
  float spine = 1.0 - smoothstep(0.025, 0.25 + fwidth(width), width);
  tone *= 0.94 + 0.10 * UV2.y + 0.12 * spine;
  leaf_detail = 0.76;
  transmission = 0.63;
 } else if (waterweed_leaf && UV2.y >= 0.0) {
  // Up close, backlighting shows the blade's faint midline and tiny marginal teeth.
  float along = fract(UV2.y);
  float spread = abs(UV2.x - 0.5) * 2.0;
  float center = 1.0 - smoothstep(0.017, 0.077 + fwidth(spread), spread);
  float tooth_pitch = along * 17.0;
  float teeth = 1.0 - abs(2.0 * fract(tooth_pitch) - 1.0);
  float tooth_scale = 1.0 - smoothstep(0.24, 0.75, fwidth(tooth_pitch));
  float serration = teeth * tooth_scale * smoothstep(0.22, 0.83, along) * 0.057;
  coverage = 1.0 - smoothstep(1.0 - serration, 1.008, spread);
  tone *= 0.90 + 0.15 * along + 0.13 * center + 0.04 * spread;
  leaf_detail = 0.83;
  transmission = (UV2.y >= 2.0 && UV2.y < 3.0) ? 0.40 : 0.76;
 } else if (water_stargrass && UV2.y >= 0.0) {
  // The flat ribbon has faint longitudinal veins without a raised midrib.
  float fibers = 2.4 * UV2.x + 0.10 * sin(UV2.y * PI) + 0.47;
  float edge = abs(fract(fibers) - 0.5);
  float vein = (1.0 - smoothstep(0.030, 0.108 + 0.30 * fwidth(fibers), edge))
   * (1.0 - smoothstep(0.17, 0.58, fwidth(fibers)));
  tone *= 0.90 + 0.16 * smoothstep(0.0, 0.94, UV2.y) + 0.11 * vein;
  leaf_detail = 0.75;
  transmission = 0.81;
 } else if (watershield_leaf && UV2.y >= 0.0) {
  vec2 blade = UV2 * 2.0 - 1.0;
  float radial = length(blade);
  float angle = atan(blade.y + 0.00001, blade.x + 0.00001);
  float vein_field = angle * 1.91 + sin(angle * 2.0 + radial * 3.8) * radial * 0.12;
  float gap = abs(fract(vein_field + 0.5) - 0.5);
  float blur = fwidth(vein_field);
  float vein = (1.0 - smoothstep(0.022, 0.065 + min(0.16, blur), gap))
   * (1.0 - smoothstep(0.22, 0.58, blur)) * (1.0 - smoothstep(0.3, 0.96, radial));
  float grain = sin(blade.x * 49.0 + blade.y * 66.0) * sin(blade.y * 52.0 - blade.x * 31.0);
  float rim = smoothstep(0.87, 1.0, radial);
  vec3 skin = FRONT_FACING ? tone : mix(tone, vec3(0.29, 0.12, 0.16), 0.81);
  vec3 nerve = FRONT_FACING ? vec3(0.53, 0.62, 0.33) : vec3(0.53, 0.31, 0.32);
  tone = mix(skin * (0.97 + 0.037 * grain - rim * 0.08), nerve, vein * 0.39);
  leaf_detail = 0.91;
  transmission = FRONT_FACING ? 0.28 : 0.41;
 } else if (spatterdock_leaf && UV2.y >= 0.0) {
  bool submerged = UV2.y >= 2.0;
  float t = UV2.y - (submerged ? 2.0 : 0.0);
  float side = UV2.x - 0.5;
  float span = abs(side);
  float blur = min(0.045, fwidth(UV2.x));
  float midrib = (1.0 - smoothstep(0.007, 0.023 + blur, span)) * smoothstep(0.32, 0.41, t);
  // Curve the side veins toward the margin. The basal pair turns back into the lobes.
  float side_vein = 8.4 * (t - 0.35) - (0.79 + 1.07 * (t - 0.33)) * pow(2.0 * span, 0.72);
  float cross_gap = abs(fract(side_vein + 0.5) - 0.5);
  float cross_blur = fwidth(side_vein);
  float branch = (1.0 - smoothstep(0.018, 0.077 + min(0.18, cross_blur), cross_gap))
   * smoothstep(0.025, 0.105, span) * (1.0 - smoothstep(0.14, 0.49, cross_blur))
   * smoothstep(0.30, 0.40, t);
  float base_vein = abs(span - 0.54 * max(0.355 - t, 0.0) - 0.023);
  float basal = (1.0 - smoothstep(0.008, 0.021 + blur, base_vein))
   * (1.0 - smoothstep(0.33, 0.44, t));
  float tissue = sin(t * 38.0 + side * 27.0) * cos(t * 48.0 - side * 22.0);
  vec3 rib_color = FRONT_FACING ? vec3(0.56, 0.68, 0.39) : vec3(0.67, 0.72, 0.49);
  tone = mix(tone * (0.99 + tissue * (submerged ? 0.088 : 0.033)), rib_color,
   max(0.51 * midrib, max(0.24 * branch, 0.32 * basal)));
  if (!FRONT_FACING && !submerged) {
   tone = mix(tone, vec3(0.34, 0.29, 0.24), 0.28);
  }
  leaf_detail = submerged ? 0.42 : 0.92;
  transmission = submerged ? 0.69 : 0.31;
 } else if (cardinal_petal) {
  float along = clamp((UV2.y + 3.10) * 10.0, 0.0, 1.0);
  float vein = 6.1 * UV2.x + 0.095 * sin(along * 8.0);
  float narrow = 1.0 - smoothstep(0.022, 0.11 + min(0.20, fwidth(vein)), abs(fract(vein + 0.5) - 0.5));
  float visible = (1.0 - smoothstep(0.13, 0.60, fwidth(vein))) * smoothstep(0.04, 0.27, along);
  tone *= 0.81 + 0.16 * smoothstep(0.0, 0.46, along) + 0.065 * narrow * visible;
  leaf_detail = 0.63;
  transmission = 0.54;
 } else if (arrowhead_leaf && UV2.y >= 0.0) {
  // Three heavy ribs reach the tips, with finer veins fanning out from the petiole.
  vec2 blade = (UV2 - vec2(0.5, 0.386)) / vec2(0.87, 0.61);
  float span = length(blade);
  float arc = atan(abs(blade.x), blade.y + 0.00001);
  float curved = arc + 0.16 * sin(arc * 3.0) * span;
  float midrib = (1.0 - smoothstep(0.006, 0.017 + min(0.024, fwidth(blade.x)), abs(blade.x)))
   * smoothstep(-0.048, 0.03, blade.y) * (1.0 - 0.58 * smoothstep(0.54, 1.0, blade.y));
  float fork = abs(curved - 2.57) * span;
  float lobe_ribs = (1.0 - smoothstep(0.005, 0.014 + min(0.023, fwidth(fork)), fork))
   * (1.0 - 0.45 * smoothstep(0.33, 0.69, span));
  float lane = curved * 2.12 + 0.06 * sin(4.0 * arc) * span;
  float neck = abs(fract(lane + 0.5) - 0.5) * span;
  float rays = (1.0 - smoothstep(0.003, 0.008 + min(0.024, fwidth(neck)), neck))
   * smoothstep(0.028, 0.15, span);
  float rib = max(midrib, lobe_ribs);
  float cross_vein = span * 32.7 + 1.1 * cos(arc * 6.4);
  float cross_gap = abs(fract(cross_vein + 0.5) - 0.5);
  float cross_lines = (1.0 - smoothstep(0.025, 0.102, cross_gap))
   * (1.0 - smoothstep(0.15, 0.64, fwidth(cross_vein))) * smoothstep(0.07, 0.34, span);
  vec3 vein = FRONT_FACING ? vec3(0.57, 0.72, 0.37) : vec3(0.66, 0.76, 0.47);
  tone *= 0.97 + 0.041 * sin(arc * 7.0 + span * 29.0) * cos(span * 18.1);
  tone = mix(tone, vein, max(0.55 * rib, max(0.27 * rays, 0.11 * cross_lines)));
  if (!FRONT_FACING) {
   tone = mix(tone, vec3(0.48, 0.63, 0.45), 0.32);
  }
  leaf_detail = 1.0;
  transmission = 0.47;
 } else if (pickerel_guide) {
  // The banner tepal carries two yellow nectar guides inside a pale central patch.
  float reach = clamp((UV2.y + 2.10) * 10.0, 0.0, 1.0);
  float spread = abs(UV2.x - 0.5);
  vec2 dot_uv = vec2((spread - 0.185) * 9.5, (reach - 0.45) * 7.4);
  float edge = length(dot_uv);
  float dot_mask = 1.0 - smoothstep(0.72, 1.0 + min(0.38, fwidth(edge)), edge);
  float halo = (1.0 - smoothstep(0.25, 0.6, length(vec2(spread, reach - 0.47)))) * 0.49;
  tone = mix(tone, vec3(0.89, 0.84, 0.94), halo);
  tone = mix(tone, vec3(0.94, 0.73, 0.19), dot_mask);
  leaf_detail = 0.50;
  transmission = 0.53;
 } else if (pickerelweed && UV2.y >= 0.0) {
  // Several longitudinal ribs leave the petiole and converge toward the blade tip.
  float spread = abs(UV2.x - 0.5);
  float t = clamp(UV2.y, 0.0, 1.0);
  float width = min(0.08, fwidth(UV2.x));
  float midrib = 1.0 - smoothstep(0.009, 0.023 + width, spread);
  float ribs = 0.0;
  for (int pair = 0; pair < 4; pair++) {
   float lane = float(pair);
   float run = clamp((t + 0.09 - 0.05 * lane) / (1.04 - 0.05 * lane), 0.0, 1.0);
   float curve = (0.44 - 0.091 * lane) * pow(max(sin(PI * run), 0.0), 0.63);
   float gap = abs(spread - curve);
   float band = (1.0 - smoothstep(0.0025, 0.009 + min(0.025, fwidth(gap)), gap))
    * smoothstep(0.024, 0.19, run) * (1.0 - smoothstep(0.85, 1.0, run));
   ribs = max(ribs, band);
  }
  float cross_vein = 12.1 * t + 2.5 * spread + 0.11 * sin(spread * 42.0);
  float thin = (1.0 - smoothstep(0.012, 0.055, abs(fract(cross_vein + 0.5) - 0.5)))
   * (1.0 - smoothstep(0.11, 0.40, fwidth(cross_vein)));
  vec3 vein = FRONT_FACING ? vec3(0.48, 0.61, 0.32) : vec3(0.60, 0.70, 0.47);
  tone *= 0.97 + 0.049 * cos(t * 18.0 + spread * 16.0) * sin(spread * 33.0);
  tone = mix(tone, vein, max(0.43 * midrib, max(0.23 * ribs, 0.11 * thin)));
  if (!FRONT_FACING) {
   tone = mix(tone, vec3(0.49, 0.63, 0.43), 0.36);
  }
  leaf_detail = 1.0;
  transmission = 0.33;
 } else if (trillium_petal) {
  // Fine longitudinal veins follow the cupped petal from its base into the flared rim.
  float tip = clamp((-1.8 - UV2.y) * 10.0, 0.0, 1.0);
  float lane = 9.0 * UV2.x + 0.15 * sin(5.0 * tip + 17.0 * UV2.x);
  float blur = fwidth(lane);
  float vein = (1.0 - smoothstep(0.035, 0.14 + min(0.13, blur), abs(fract(lane + 0.5) - 0.5)))
   * (1.0 - smoothstep(0.17, 0.55, blur)) * smoothstep(0.05, 0.27, tip);
  tone *= 1.0 - 0.041 * vein + 0.010 * cos(TAU * lane) * smoothstep(0.08, 0.38, tip);
  if (painted_trillium) {
   // Rose pigment forms two tapered arms along the main veins near the throat.
   float span = abs(2.0 * UV2.x - 1.0);
   float path = mix(0.05, 0.72, smoothstep(0.03, 0.58, tip));
   path += 0.039 * sin(19.0 * tip + 10.0 * span);
   float gap = abs(span - path);
   float width = mix(0.27, 0.095, smoothstep(0.23, 0.62, tip));
   float soft = min(0.15, max(0.019, fwidth(gap)));
   float arms = (1.0 - smoothstep(width * 0.40, width + soft, gap))
    * (1.0 - smoothstep(0.40, 0.66, tip));
   float throat = (1.0 - smoothstep(0.035, 0.17, tip)) * (1.0 - smoothstep(0.36, 0.94, span));
   float rays = vein * (1.0 - smoothstep(0.26, 0.92, span))
    * smoothstep(0.18, 0.34, tip) * (1.0 - smoothstep(0.43, 0.79, tip));
   float pigment = max(max(arms, 0.91 * throat), 0.57 * rays);
   vec3 rose = mix(vec3(0.48, 0.058, 0.212), vec3(0.62, 0.133, 0.325), smoothstep(0.09, 0.57, tip));
   tone = mix(tone, rose, pigment * (FRONT_FACING ? 0.95 : 0.66));
  }
  leaf_detail = 0.55;
  transmission = 0.58;
 } else if (tulip_blade) {
  // The midrib ends at the notch. Strong lateral veins lead into the four lobes.
  vec2 blade = vec2(abs(UV2.x - 0.5) * 2.0, UV2.y);
  float mid = leaf_vein(blade, vec2(0.0, 0.78), 0.013);
  float basal = leaf_vein(blade, vec2(0.94, 0.51), 0.008);
  float upper = leaf_vein(blade - vec2(0.0, 0.37), vec2(0.72, 0.59), 0.008)
   * smoothstep(0.36, 0.43, blade.y);
  float branch = leaf_vein(blade - vec2(0.34, 0.157), vec2(0.48, 0.23), 0.006)
   * smoothstep(0.33, 0.44, blade.x);
  float tissue = sin(blade.x * 15.1 + blade.y * 12.7) * sin(blade.y * 18.0 - blade.x * 11.0);
  tone *= 0.94 + 0.095 * blade.y + 0.04 * tissue;
  if (!FRONT_FACING) {
   tone = mix(tone, vec3(0.53, 0.60, 0.44), 0.38);
  }
  tone = mix(tone, tone * vec3(1.15, 1.19, 1.07) + vec3(0.019, 0.022, 0.008),
   max(mid * 0.68, max(max(basal, upper) * 0.53, branch * 0.31)));
  leaf_detail = 0.95;
  transmission = 0.46;
 } else if (cedar_scale) {
  float center = abs(UV2.x - 0.5);
  float tissue = smoothstep(0.06, 0.67, UV2.y) * (1.0 - 0.37 * smoothstep(0.22, 0.46, center));
  tone *= mix(vec3(0.76, 0.82, 0.71), vec3(1.14, 1.15, 1.00), tissue);
  if (!FRONT_FACING) {
   tone *= vec3(0.98, 0.95, 0.83);
  }
  leaf_detail = 0.88;
  transmission = 0.32;
 } else if (pine_needle) {
  float t = UV2.y;
  float width = abs(UV2.x - 0.5);
  tone *= (0.89 + 0.19 * t) * vec3(0.88, 1.03, 1.09);
  if (UV.x > 1.05) {
   // The two inner faces of each triangular needle carry fine pale stomatal lines.
   float row = abs(width - 0.17);
   float line = 1.0 - smoothstep(0.065, 0.102 + min(0.10, fwidth(row)), row);
   float fade = smoothstep(0.04, 0.26, t) * (1.0 - smoothstep(0.84, 1.0, t));
   tone = mix(tone, tone + vec3(0.11, 0.14, 0.14), line * fade * 0.61);
  }
  tone = mix(tone, vec3(0.39, 0.40, 0.27), 0.41 * (1.0 - smoothstep(0.02, 0.16, t)));
  leaf_detail = 0.84;
  transmission = 0.34;
 } else if (hemlock_needle) {
  float t = UV2.y;
  float across = abs(UV2.x - 0.5);
  float main_rib = 1.0 - smoothstep(0.028, 0.11, across);
  float midrib_fade = smoothstep(0.15, 0.30, t) * (1.0 - smoothstep(0.84, 1.0, t));
  if (FRONT_FACING) {
   tone *= (0.90 + 0.16 * t) * vec3(0.79, 0.94, 0.80);
   tone = mix(tone, tone * vec3(1.15, 1.22, 1.10), main_rib * midrib_fade * 0.45);
  } else {
   // Two pale stomatal lines run along the lower surface, leaving a green rib and margins.
   float stripe_distance = abs(across - 0.257);
   float soften = min(0.13, fwidth(stripe_distance));
   float lines = (1.0 - smoothstep(0.104, 0.145 + soften, stripe_distance)) * midrib_fade;
   tone = mix(tone, vec3(0.406, 0.524, 0.355), 0.57);
   tone = mix(tone, vec3(0.70, 0.76, 0.68), lines * 0.74);
  }
  tone = mix(tone, vec3(0.437, 0.413, 0.266), 0.70 * (1.0 - smoothstep(0.05, 0.174, t)));
  leaf_detail = 0.87;
  transmission = 0.31;
 } else if (oak_blade) {
  vec2 blade = vec2(abs(UV2.x - 0.5) / 0.49, UV2.y);
  float shallow = step(1.05, UV.x);
  float mid = leaf_vein(blade, vec2(0.0, 1.0), 0.007);
  float ribs = leaf_vein(blade - vec2(0.0, mix(0.18, 0.155, shallow)),
   mix(vec2(0.71, 0.101), vec2(0.54, 0.079), shallow), 0.006);
  ribs = max(ribs, leaf_vein(blade - vec2(0.0, mix(0.39, 0.29, shallow)),
   mix(vec2(0.94, 0.122), vec2(0.77, 0.103), shallow), 0.006));
  ribs = max(ribs, leaf_vein(blade - vec2(0.0, mix(0.62, 0.47, shallow)),
   mix(vec2(0.87, 0.127), vec2(0.94, 0.104), shallow), 0.005));
  ribs = max(ribs, shallow * leaf_vein(blade - vec2(0.0, 0.643), vec2(0.83, 0.11), 0.005));
  float fork = leaf_vein(blade - vec2(0.43, 0.455), vec2(0.31, 0.009), 0.004);
  fork = max(fork, leaf_vein(blade - vec2(0.39, 0.673), vec2(0.33, 0.02), 0.004));
  float vein = max(0.66 * mid, max(0.52 * ribs, 0.20 * fork));
  float wash = sin(dot(UV2, vec2(17.21, 24.8)) + 1.7 * sin(UV2.x * 33.0))
   * cos(dot(UV2, vec2(-23.78, 31.7)) + 0.8 * cos(UV2.y * 19.0));
  float age = clamp((UV.y - 9.0) / 0.4, 0.0, 1.0);
  float color_change = smoothstep(0.47, 0.89, age + 0.048 * wash + 0.087 * blade.x - 0.12 * vein);
  vec3 autumn = mix(vec3(0.56, 0.41, 0.165), vec3(0.47, 0.226, 0.123), smoothstep(0.59, 0.94, age));
  tone = mix(tone * vec3(0.77, 0.91, 0.73), autumn, color_change) * (0.98 + 0.033 * wash);
  if (!FRONT_FACING) {
   tone = mix(tone, mix(vec3(0.59, 0.65, 0.57), vec3(0.52, 0.387, 0.229), color_change), 0.48);
  }
  tone = mix(tone, tone * vec3(1.22, 1.23, 1.09) + vec3(0.025, 0.030, 0.012), vein);
  leaf_detail = 0.95;
  transmission = 0.46;
 } else if (hickory_blade) {
  vec2 blade = vec2(abs(UV2.x - 0.5) / 0.49, UV2.y);
  float mid = leaf_vein(blade, vec2(0.0, 1.0), 0.008);
  float ribs = leaf_vein(blade - vec2(0.0, 0.12), vec2(0.62, 0.165), 0.004);
  ribs = max(ribs, leaf_vein(blade - vec2(0.0, 0.265), vec2(0.86, 0.188), 0.004));
  ribs = max(ribs, leaf_vein(blade - vec2(0.0, 0.43), vec2(0.95, 0.186), 0.004));
  ribs = max(ribs, leaf_vein(blade - vec2(0.0, 0.60), vec2(0.74, 0.193), 0.004));
  ribs = max(ribs, leaf_vein(blade - vec2(0.0, 0.74), vec2(0.41, 0.153), 0.003));
  float vein = max(mid * 0.64, ribs * 0.40);
  float grain = sin(dot(UV2, vec2(17.0, 24.0)) + 1.4 * cos(UV2.y * 21.0))
   * sin(dot(UV2, vec2(-29.0, 36.0)) + cos(UV2.x * 29.0));
  float age = smoothstep(8.18, 8.43, UV.y + 0.021 * grain + 0.068 * blade.x);
  tone = mix(tone * vec3(0.82, 0.94, 0.71), vec3(0.69, 0.53, 0.16), 0.82 * age);
  tone *= 0.979 + 0.022 * grain;
  if (!FRONT_FACING) {
   tone = mix(tone, vec3(0.53, 0.60, 0.41), 0.46);
  }
  tone = mix(tone, tone * vec3(1.20, 1.23, 1.07) + vec3(0.020, 0.026, 0.009), vein);
  leaf_detail = 0.95;
  transmission = 0.50;
 } else if (basswood_blade) {
  vec2 blade = vec2(abs(UV2.x - 0.5) / 0.49, UV2.y);
  vec2 shoulder = blade - vec2(0.0, 0.117);
  float mid = leaf_vein(shoulder, vec2(0.0, 0.88), 0.009);
  float basal = max(leaf_vein(shoulder, vec2(0.73, 0.056), 0.006),
   leaf_vein(shoulder, vec2(0.89, 0.252), 0.008));
  float lateral = leaf_vein(blade - vec2(0.0, 0.28), vec2(0.74, 0.27), 0.007);
  lateral = max(lateral, leaf_vein(blade - vec2(0.0, 0.48), vec2(0.43, 0.27), 0.006));
  lateral = max(lateral, leaf_vein(blade - vec2(0.0, 0.69), vec2(0.21, 0.17), 0.004));
  float fork = leaf_vein(blade - vec2(0.47, 0.25), vec2(0.33, 0.004), 0.005);
  fork = max(fork, leaf_vein(blade - vec2(0.37, 0.415), vec2(0.29, 0.13), 0.003));
  float veins = max(0.69 * mid, max(0.62 * basal, max(0.51 * lateral, 0.28 * fork)));
  float wash = sin(dot(UV2, vec2(21.0, 28.0)) + cos(UV2.x * 51.0))
   * cos(dot(UV2, vec2(-37.0, 42.0)) + sin(UV2.y * 17.0));
  float age = smoothstep(7.21, 7.43, UV.y + 0.053 * wash + 0.044 * blade.x - 0.047 * veins);
  tone = mix(tone * vec3(0.78, 0.92, 0.73), vec3(0.52, 0.49, 0.16), age * 0.78)
   * (0.98 + 0.045 * wash);
  if (!FRONT_FACING) {
   tone = mix(tone, vec3(0.52, 0.62, 0.43), 0.48);
  }
  tone = mix(tone, tone * vec3(1.17, 1.22, 1.09) + vec3(0.025, 0.03, 0.011), veins);
  leaf_detail = 0.94;
  transmission = 0.53;
 } else if (sycamore_blade) {
  // Coarse side veins branch from the palmately veined base and run into the teeth.
  vec2 blade = vec2(abs(UV2.x - 0.5) * 2.0, UV2.y);
  float mid = leaf_vein(blade, vec2(0.0, 1.0), 0.012);
  float outer = leaf_vein(blade, vec2(0.96, 0.415), 0.010);
  float base = leaf_vein(blade, vec2(0.80, 0.16), 0.007);
  float branch = leaf_vein(blade - vec2(0.0, 0.37), vec2(0.55, 0.29), 0.008)
   * smoothstep(0.35, 0.42, blade.y);
  float tertiary = leaf_vein(blade - vec2(0.46, 0.156), vec2(0.35, 0.16), 0.006)
   * smoothstep(0.45, 0.57, blade.x);
  float veins = max(max(mid * 0.70, outer * 0.59), max(base * 0.40, max(branch * 0.47, tertiary * 0.30)));
  vec2 surface = UV2 + vec2(UV.y - 6.0);
  float tissue = (sin(dot(surface, vec2(17.6, 23.8)) + 1.4 * sin(surface.y * 12.3))
   + 0.39 * cos(dot(surface, vec2(-47.3, 37.7)) + 2.1 * cos(surface.x * 19.5))) / 1.39;
  float aging = smoothstep(6.18, 6.49, UV.y + 0.035 * tissue + 0.048 * blade.x);
  tone = mix(tone * vec3(0.85, 0.97, 0.72), vec3(0.57, 0.43, 0.128), 0.72 * aging);
  tone *= 0.98 + 0.028 * tissue;
  if (!FRONT_FACING) {
   tone = mix(tone, vec3(0.49, 0.55, 0.354), 0.37);
  }
  tone = mix(tone, tone * vec3(1.22, 1.23, 1.08) + vec3(0.018, 0.023, 0.008), veins);
  leaf_detail = 0.92;
  transmission = 0.47;
 } else if (beech_blade) {
  // The leaf mesh and crown atlas use the same slant and spacing for twelve pairs of veins.
  float along = UV2.y;
  float width = abs(UV2.x - 0.5) / 0.49;
  float order = (along - 0.117 * width - 0.047) / 0.068;
  float softness = fwidth(order);
  float pairs = 1.0 - smoothstep(0.020, 0.110 + min(0.18, softness), abs(fract(order + 0.5) - 0.5));
  pairs *= smoothstep(-0.16, 0.04, order) * (1.0 - smoothstep(11.0, 11.20, order))
   * (1.0 - smoothstep(0.20, 0.7, softness));
  float midrib = 1.0 - smoothstep(0.012, 0.040 + min(0.10, fwidth(width)), width);
  float grain = sin(width * 29.1 + along * 17.9) * sin(along * 51.3 - width * 17.4);
  float season = smoothstep(5.14, 5.43, UV.y + 0.036 * grain + 0.037 * width);
  vec3 green = tone * vec3(0.77, 0.87, 0.67);
  vec3 copper = mix(vec3(0.57, 0.434, 0.113), vec3(0.51, 0.316, 0.075), width * 0.45);
  tone = mix(green, copper, season) * (0.96 + 0.080 * grain + 0.043 * width);
  if (FRONT_FACING) {
   tone *= 1.0 - pairs * (0.11 + 0.047 * grain);
   tone = mix(tone, tone * vec3(1.26, 1.29, 1.03), midrib * 0.50);
  } else {
   tone = mix(tone, mix(vec3(0.45, 0.53, 0.334), vec3(0.59, 0.476, 0.265), season), 0.34);
   tone = mix(tone, tone * vec3(1.16, 1.18, 1.08), max(midrib * 0.73, pairs * (0.43 + 0.055 * grain)));
  }
  leaf_detail = 0.96;
  transmission = 0.54;
 } else if (sugar_blade) {
  vec3 tissue = texture(sugar_maple_tissue, UV2).rgb;
  float age = clamp((UV.y - 3.0) / 0.4, 0.0, 1.0);
  float vein = tissue.r;
  // Pigment changes unevenly across the blade. The thicker veins keep green longer.
  float ripening = smoothstep(0.43, 0.73, age + 0.58 * (tissue.g - 0.5) + 0.07 * UV2.y
   - 0.28 * vein);
  vec3 green = tone * vec3(0.77, 0.87, 0.64);
  vec3 gold = mix(vec3(0.69, 0.49, 0.092), vec3(0.66, 0.275, 0.047),
   smoothstep(0.57, 0.91, age + 0.25 * (tissue.g - 0.5)));
  tone = mix(green, gold * (0.82 + 0.23 * tone.g), ripening)
   * (0.91 + 0.13 * tissue.g + 0.10 * tissue.b);
  vec3 rib = mix(tone * vec3(1.14, 1.22, 1.09), vec3(0.27, 0.33, 0.125), ripening);
  tone = mix(tone, rib, smoothstep(0.06, 0.72, vein) * mix(0.46, 0.58, ripening));
  if (!FRONT_FACING) {
   tone = mix(tone, mix(vec3(0.41, 0.49, 0.32), vec3(0.64, 0.43, 0.19), ripening), 0.40);
  }
  leaf_detail = 0.96;
  transmission = 0.54;
 } else if ((attached_leaf || canopy) && UV.x >= 0.99 && UV.y >= 2.0 && UV.y < 2.5 && UV2.y >= 0.0) {
  // Strong veins radiate from the leaf stalk and smaller branches run toward the teeth.
  vec2 blade = vec2(abs(UV2.x - 0.5) / 0.49, UV2.y);
  float mid = leaf_vein(blade, vec2(0.0, 1.0), 0.008);
  float fan = max(leaf_vein(blade, vec2(0.98, 0.560), 0.006), leaf_vein(blade, vec2(0.59, 0.19), 0.004));
  float branch = leaf_vein(blade - vec2(0.0, 0.41), vec2(0.37, 0.31), 0.006);
  branch = max(branch, leaf_vein(blade - vec2(0.47, 0.269), vec2(0.33, 0.10), 0.006));
  branch = max(branch, leaf_vein(blade - vec2(0.0, 0.65), vec2(0.25, 0.22), 0.005));
  float veins = max(0.66 * mid, max(0.56 * fan, 0.34 * branch));
  float wash = sin(dot(UV2, vec2(18.0, 17.0)) + 1.7 * cos(UV2.y * 21.0))
   * cos(dot(UV2, vec2(-28.0, 19.5)) + sin(UV2.x * 33.0));
  float age = clamp((UV.y - 2.0) / 0.4, 0.0, 1.0);
  float turning = smoothstep(0.51, 0.93, age + 0.12 * wash + 0.09 * blade.y - 0.09 * veins);
  vec3 autumn = mix(vec3(0.68, 0.37, 0.10), vec3(0.57, 0.103, 0.065), smoothstep(0.58, 0.93, age));
  tone = mix(tone * vec3(0.85, 0.98, 0.75), autumn, turning) * (0.97 + 0.041 * wash);
  if (!FRONT_FACING) {
   tone = mix(tone, mix(vec3(0.59, 0.64, 0.54), vec3(0.59, 0.32, 0.23), turning), 0.58);
  }
  tone = mix(tone, tone * vec3(1.24, 1.24, 1.05) + vec3(0.025, 0.027, 0.012), veins);
  leaf_detail = 0.94;
  transmission = 0.49;
 } else if (UV2.y >= 0.0) {
  float signed_spread = UV2.x - 0.5;
  float spread = abs(signed_spread);
  bool fertile_pinna = christmas_fern && UV2.y >= 2.0;
  bool trillium_sepal = trillium_leaf && UV2.y >= 3.0;
  float tip = clamp(UV2.y - (trillium_sepal ? 3.0 : (fertile_pinna ? 2.0 : 0.0)), 0.0, 1.0);
  float width = max(fwidth(UV2.x), 0.006);
  float rib = (1.0 - smoothstep(width, width * 2.1 + 0.013 * (1.0 - tip), spread))
   * (1.0 - smoothstep(0.08, 0.23, width));
  float veins = 6.2 * tip - (1.91 + 0.71 * tip) * pow(spread * 2.0, 0.68) + 0.13 * signed_spread;
  float vein_width = fwidth(veins);
  float bars = abs(fract(veins + 0.11 * sin(tip * 26.0)) - 0.5);
  float branches = (1.0 - smoothstep(0.013, 0.060 + min(0.11, vein_width), bars))
   * (1.0 - smoothstep(0.11, 0.36, vein_width)) * (1.0 - smoothstep(0.28, 0.5, spread));
  if (hobblebush_leaf) {
   // Hobblebush has closely spaced straight lateral veins that reach the toothed margin.
   float laterals = 8.3 * tip - 1.87 * spread * 2.0;
   float blur = fwidth(laterals);
   float groove = abs(fract(laterals + 0.5) - 0.5);
   branches = (1.0 - smoothstep(0.025, 0.073 + min(0.17, blur), groove))
    * (1.0 - smoothstep(0.17, 0.46, blur)) * (1.0 - smoothstep(0.93, 1.0, tip));
   tone *= 0.90 + 0.10 * smoothstep(0.06, 0.34, groove);
   if (!FRONT_FACING) {
    tone = mix(tone, vec3(0.60, 0.47, 0.32), 0.16 * max(rib, branches));
   }
  } else if (parallel_veins) {
   float lane = spread * 5.96;
   float lane_width = fwidth(lane);
   float rib_line = abs(fract(lane + 0.085 * sin(PI * tip)) - 0.5);
   branches = (1.0 - smoothstep(0.028, 0.097 + 0.60 * lane_width, rib_line))
    * (1.0 - smoothstep(0.13, 0.47, lane_width))
    * smoothstep(0.035, 0.21, tip) * (1.0 - smoothstep(0.79, 0.99, tip))
    * (1.0 - smoothstep(0.35, 0.49, spread));
  } else if (arcuate_vein_pairs > 0) {
   // Dogwood veins leave the midrib low on the blade and bend toward the tip.
   branches = 0.0;
   for (int pair = 0; pair < arcuate_vein_pairs; pair++) {
    float layer = float(pair) / float(max(arcuate_vein_pairs - 1, 1));
    float start = mix(0.07, 0.36, layer);
    float run = clamp((tip - start) / (0.98 - start), 0.0, 1.0);
    float curve = mix(0.385, 0.25, layer) * pow(max(sin(run * PI), 0.0), 0.78);
    float distance_to_vein = abs(spread - curve);
    float blur = min(0.018, fwidth(distance_to_vein));
    float branch = (1.0 - smoothstep(0.0045, 0.013 + blur, distance_to_vein))
     * smoothstep(0.01, 0.10, run) * (1.0 - smoothstep(0.84, 1.0, run));
    branches = max(branches, branch * 1.08);
   }
  }
  float tissue = sin(UV2.x * 28.0 + tip * 12.0) * cos(tip * 27.0 - UV2.x * 21.0);
  float fine_grain = sin(UV2.x * 157.0 + tip * 83.0) * cos(tip * 123.0 - UV2.x * 98.0);
  fine_grain *= 1.0 - smoothstep(0.012, 0.037, width);
  tone *= 0.98 + 0.06 * tip + (trillium_leaf ? 0.033 : 0.070) * tissue + 0.028 * fine_grain
   - 0.13 * smoothstep(0.31, 0.50, spread);
  if (!trillium_leaf) {
   tone *= mix(vec3(1.0), vec3(1.27, 1.22, 1.05), max(0.64 * rib, 0.36 * branches));
  }
  if (striped_maple_leaf) {
   // The three main veins diverge from the petiole into the three pointed lobes.
   float span = 2.0 * spread;
   float main_ray = abs(tip - 0.663 * pow(span, 0.88));
   float softness = min(fwidth(main_ray), 0.07);
   float lateral = (1.0 - smoothstep(0.003, 0.018 + softness, main_ray))
    * (1.0 - smoothstep(0.86, 1.0, span));
   tone = mix(tone, tone * vec3(1.29, 1.22, 1.04),
    max(0.64 * rib, 0.63 * lateral) * (FRONT_FACING ? 1.0 : 0.76));
  }
  if (attached_leaf && !FRONT_FACING) {
   tone *= vec3(1.15, 1.12, 1.22);
  }
  if (mayapple_leaf) {
   // Each lobe carries a stout radial midrib and much finer side veins.
   vec3 veins_tone = FRONT_FACING ? vec3(0.57, 0.66, 0.34) : vec3(0.72, 0.77, 0.48);
   tone = mix(tone, veins_tone, max(rib * (0.47 - 0.26 * tip), branches * 0.16));
   if (!FRONT_FACING) {
    tone = mix(tone, vec3(0.47, 0.57, 0.32), 0.31);
   }
  }
  if (trillium_leaf) {
   // Two long vein pairs arc off the midrib of each broad bract.
   float arcs = 0.0;
   if (!trillium_sepal) {
    for (int pair = 0; pair < 2; pair++) {
     float start = 0.035 + 0.15 * float(pair);
     float run = clamp((tip - start) / (1.0 - start), 0.0, 1.0);
     float curve = (0.34 - 0.13 * float(pair)) * sin(PI * run);
     float gap = abs(spread - curve);
     float arc = (1.0 - smoothstep(0.004, 0.013 + min(0.021, fwidth(gap)), gap))
      * smoothstep(0.015, 0.16, run) * (1.0 - smoothstep(0.87, 1.0, run));
     arcs = max(arcs, arc);
    }
   }
   vec3 vein_tone = FRONT_FACING ? vec3(0.52, 0.65, 0.35) : vec3(0.64, 0.72, 0.43);
   tone = mix(tone, vein_tone, max(0.37 * rib, max(0.24 * arcs, 0.15 * branches)));
   if (!FRONT_FACING) {
    tone = mix(tone, vec3(0.52, 0.63, 0.41), 0.26);
   }
   transmission = 0.46;
  }
  if (jewelweed) {
   vec3 vein = FRONT_FACING ? vec3(0.59, 0.73, 0.49) : vec3(0.68, 0.78, 0.56);
   tone = mix(tone, vein, max(rib * 0.47, branches * 0.26));
   if (!FRONT_FACING) {
    tone = mix(tone, vec3(0.49, 0.65, 0.57), 0.34);
   }
   transmission = 0.43;
  }
  if (jack_leaf) {
   // The lateral veins join a continuous vein just inside the smooth margin.
   float margin = (1.0 - smoothstep(0.004, 0.014 + width, abs(spread - 0.378)))
    * smoothstep(0.06, 0.21, tip) * (1.0 - smoothstep(0.76, 0.97, tip));
   vec3 vein_tone = FRONT_FACING ? vec3(0.52, 0.64, 0.32) : vec3(0.65, 0.71, 0.45);
   tone = mix(tone, vein_tone, max(0.34 * rib, max(0.46 * margin, 0.22 * branches)));
   if (!FRONT_FACING) {
    tone = mix(tone, vec3(0.51, 0.63, 0.38), 0.23);
   }
  }
  if (partridgeberry_leaf) {
   vec3 midrib = vec3(0.69, 0.73, 0.44);
   tone = mix(tone, midrib, rib * mix(0.57, 0.31, tip));
  }
  if (glaucous_leaf_underside && !FRONT_FACING) {
   // The fine net of veins shows through the bilberry's pale lower surface.
   float mesh_veins = 13.0 * signed_spread + 4.9 * tip + 0.24 * sin(veins * TAU);
   float network = abs(fract(mesh_veins) - 0.5);
   float network_width = fwidth(mesh_veins);
   float fine_veins = (1.0 - smoothstep(0.02, 0.075 + 0.28 * network_width, network))
    * (1.0 - smoothstep(0.12, 0.5, network_width));
   vec3 pale = vec3(0.49, 0.62, 0.54) + 0.037 * tissue;
   tone = mix(tone, pale, 0.73) * (1.0 - 0.12 * max(fine_veins * 0.60, branches));
  }
  if (christmas_fern && !FRONT_FACING) {
   tone *= vec3(1.16, 1.19, 1.10);
   if (fertile_pinna) {
    // The crowded, round sori only cover the undersides of the narrowed pinnae.
    float lane = (spread - 0.112) * 6.85;
    float row = floor(lane + 0.5);
    vec2 repeat_uv = vec2(lane, tip * 8.75 + 0.39 * row + 0.13 * signed_spread);
    vec2 cell = fract(repeat_uv + 0.5) - 0.5;
    float disc = length(cell * vec2(1.00, 0.91));
    float edge = min(0.26, max(fwidth(disc), 0.018));
    float extent = smoothstep(0.054, 0.083, spread) * (1.0 - smoothstep(0.315, 0.382, spread));
    extent *= smoothstep(0.13, 0.245, tip) * (1.0 - smoothstep(0.81, 0.95, tip));
    float sori = (1.0 - smoothstep(0.38, 0.43 + edge, disc)) * extent;
    vec3 spore_color = mix(vec3(0.315, 0.129, 0.053), vec3(0.48, 0.253, 0.118),
     smoothstep(0.09, 0.35, disc));
    tone = mix(tone, spore_color, sori);
   }
  }
  leaf_detail = 1.0;
 }
 if (bog_evergreen > 0 && bog_evergreen < 3 && leaf_detail > 0.0 && !FRONT_FACING) {
  if (bog_evergreen == 1) {
   tone = mix(tone, vec3(0.43, 0.51, 0.42), 0.49);
  } else {
   vec2 grid = UV2 * vec2(26.0, 39.0);
   vec2 cell = floor(grid);
   float seed = fract(sin(dot(cell, vec2(41.63, 289.1))) * 20431.57);
   vec2 offset = 0.5 + 0.23 * vec2(sin(seed * 89.2), cos(seed * 64.0));
   float edge = length(fract(grid) - offset);
   float scale = (1.0 - smoothstep(0.12, 0.24 + min(0.13,fwidth(edge)), edge)) * smoothstep(0.15, 0.28, seed);
   tone = mix(tone * vec3(1.20, 1.16, 0.89), vec3(0.29, 0.14, 0.052), scale*0.77);
  }
 }
 if (bog_evergreen == 3 && leaf_detail > 0.0) {
  if (!FRONT_FACING) {
   tone = mix(tone, vec3(0.57, 0.66, 0.60), 0.81);
  }
  float rib = 1.0 - smoothstep(0.025, 0.078, abs(UV2.x - 0.5));
  tone = mix(tone, vec3(0.34, 0.19, 0.25), 0.78 * rib);
 }
 if (spotted_joe_pye && abs(UV2.y + 1.84) < 0.004) {
  vec2 grid = UV * vec2(7.0, 66.0);
  vec2 cell = floor(grid);
  float seed = fract(sin(dot(cell, vec2(17.13, 69.53))) * 13571.93);
  vec2 center = 0.5 + 0.16 * vec2(sin(seed * 71.3), cos(seed * 49.7));
  float spot = length((fract(grid) - center) * vec2(1.20, 0.88));
  float size = mix(0.12, 0.27, seed);
  float blotch = 1.0 - smoothstep(size - 0.037, size + min(0.15, fwidth(spot)), spot);
  tone = mix(tone, vec3(0.34, 0.13, 0.23), blotch * 0.86);
 }
 bool pitcher_water = pitcher_veins && abs(UV2.y + 1.34) < 0.004;
 if (pitcher_water) {
  // The trapped rain has a tea-colored body and a smooth, reflective waterline.
  float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
  float reflection = pow(1.0 - facing, 2.3);
  tone = mix(tone, vec3(0.47, 0.52, 0.44), 0.14 + 0.54 * reflection);
  tone *= 1.0 - 0.32 * smoothstep(0.87, 1.0, UV2.x);
 }
 bool jewel_stem = jewelweed && abs(UV2.y + 1.30) < 0.004;
 bool jewel_capsule = jewelweed && abs(UV2.y + 1.31) < 0.004;
 bool jewel_valve = jewelweed && abs(UV2.y + 1.35) < 0.004;
 if (jewel_stem) {
  float fibers = 0.5 + 0.5 * cos(UV.x * TAU * 7.0);
  tone = mix(tone * (0.95 + 0.08 * fibers), vec3(0.67, 0.73, 0.43), 0.13 * fibers);
  transmission = 0.50;
 } else if (jewel_capsule || jewel_valve) {
  // A darker joining line marks each valve of the intact capsule.
  float edge = smoothstep(0.32, 0.50, abs(UV2.x - 0.5));
  float ridge = (1.0 - smoothstep(0.018, 0.16, abs(UV2.x - 0.5))) * (1.0 - edge);
  tone *= 1.0 - (jewel_capsule ? 0.21 : 0.09) * edge + 0.14 * ridge;
  transmission = 0.27;
 }
 if (pickerel_fruit) {
  tone *= 1.01 - 0.15 * smoothstep(0.44, 1.0, UV2.x);
 }
 bool spatterdock_outer_sepal = spatterdock_leaf && abs(UV2.y + 1.20) < 0.004;
 bool spatterdock_inner_sepal = spatterdock_leaf && abs(UV2.y + 1.22) < 0.004;
 if (spatterdock_outer_sepal) {
  tone = mix(tone, vec3(0.88, 0.74, 0.29), smoothstep(0.14, 0.94, UV2.x));
 } else if (spatterdock_inner_sepal) {
  tone = mix(vec3(0.43, 0.13, 0.18), tone, smoothstep(0.12, 0.61, UV2.x));
 }
 bool spatterdock_capsule = spatterdock_leaf && abs(UV2.y + 1.97) < 0.004;
 if (spatterdock_capsule) {
  // The glossy green ribs surround purplish furrows and meet the green crown.
  float ridge = 0.5 + 0.5 * cos(TAU * 14.0 * UV.x);
  float fading = (0.24 + 0.51 * ridge) * (0.70 + 0.23 * cos(TAU * UV.x + 0.3));
  float neck = smoothstep(0.57, 1.0, UV.y);
  vec3 green = vec3(0.41, 0.57, 0.27);
  tone = mix(tone, green, mix(fading, 0.84, neck));
 }
 float underside = smoothstep(0.10, 0.85, -(mat3(INV_VIEW_MATRIX) * NORMAL).y) * leaf_detail;
 ALBEDO = tone * mix(vec3(1.0), vec3(1.08, 1.04, 0.87), underside);
 // Fruit skin uses reserved UV2 rows below the default wood and roots.
 bool waxy_berry = abs(UV2.y + 1.33) < 0.005;
 bool fruit = (UV2.y < -1.5 && !jack_leaf)
  || (jack_leaf && abs(UV2.y + 1.46) < 0.005)
  || (arcuate_vein_pairs > 0 && abs(UV2.y + 1.42) < 0.012);
 float gloss = tulip_blade ? max(0.24, leaf_gloss) : leaf_gloss;
 if ((hemlock_needle || pine_needle) && FRONT_FACING) {
  gloss = max(gloss, 0.26);
 }
 if (cedar_scale && FRONT_FACING) {
  gloss = max(gloss, 0.29);
 }
 if (FRONT_FACING) {
  if (sugar_blade) {
   gloss = max(gloss, 0.17);
  } else if (beech_blade) {
   gloss = max(gloss, 0.34 * (1.0 - smoothstep(5.20, 5.40, UV.y)));
  }
 }
 float wax = leaf_detail * gloss * (1.0 - 0.58 * underside);
 bool leatherleaf_capsule = bog_evergreen == 2 && abs(UV2.y + 1.25) < 0.02;
 ROUGHNESS = fruit ? 0.34 : mix(mix(0.88, 0.65, leaf_detail) + 0.10 * underside, 0.34, wax);
 if (leatherleaf_capsule) {
  // Young capsules have a waxy skin. The open valves have dried.
  ROUGHNESS = mix(0.61, 0.88, UV2.x);
 }
 SPECULAR = fruit ? 0.47 : (mix(0.19, 0.31, leaf_detail) + 0.14 * wax) * (1.0 - 0.28 * underside);
 if (harebell && UV2.y < -2.305 && UV2.y > -2.345) {
  ROUGHNESS = 0.82;
  SPECULAR = 0.18;
 }
 if (duckweed_frond && UV2.y < -2.735 && UV2.y > -2.775) {
  ROUGHNESS = 0.73;
  SPECULAR = 0.22;
 }
 if (bur_reed && UV2.y < -2.64 && UV2.y > -2.725) {
  ROUGHNESS = 0.78;
  SPECULAR = 0.23;
  if (abs(UV2.y + 2.70) < 0.004) {
   ROUGHNESS = 0.55;
   SPECULAR = 0.34;
  }
 }
 if (wild_celery && UV2.y < -2.58 && UV2.y > -2.645) {
  ROUGHNESS = mix(0.74, 0.58, step(0.004, abs(UV2.y + 2.62)));
  SPECULAR = 0.29;
 }
 if (water_marigold && UV2.y < -2.48 && UV2.y > -2.585) {
  ROUGHNESS = 0.81;
  SPECULAR = 0.24;
 }
 if (pickerel_guide || pickerel_lobe) {
  ROUGHNESS = 0.65;
  SPECULAR = 0.26;
 } else if (pickerel_fruit) {
  ROUGHNESS = 0.62;
  SPECULAR = 0.31;
 }
 if (trillium_petal) {
  ROUGHNESS = 0.66;
  SPECULAR = 0.28;
 } else if (trillium_fruit) {
  ROUGHNESS = 0.49;
  SPECULAR = 0.35;
 }
 if (waxy_berry) {
  // The powdery bloom softens the skin's highlights on ripening berries.
  ROUGHNESS = mix(0.47, 0.75, UV2.x);
  SPECULAR = mix(0.42, 0.24, UV2.x);
 }
 if (abs(UV2.y + 1.37) < 0.004 || abs(UV2.y + 1.41) < 0.004) {
  ROUGHNESS = 0.56;
  SPECULAR = 0.34;
 }
 if (abs(UV2.y + 1.39) < 0.004) {
  float scar = abs(UV2.x);
  ROUGHNESS = mix(0.38, 0.67, scar);
  SPECULAR = mix(0.41, 0.24, scar);
 }
 if (abs(UV2.y + 1.36) < 0.005) {
  // The achenes and their recesses scatter more light than the fleshy surface.
  ROUGHNESS = mix(0.49, 0.78, clamp(UV2.x * 0.65, 0.0, 1.0));
  SPECULAR = mix(0.38, 0.19, clamp(UV2.x * 0.7, 0.0, 1.0));
 }
 if (jewel_stem || jewel_capsule || jewel_valve) {
  ROUGHNESS = jewel_valve ? 0.48 : 0.42;
  SPECULAR = 0.43;
 } else if (jewelweed && (UV2.y <= -10.0 || abs(UV2.y + 1.40) < 0.004)) {
  ROUGHNESS = 0.48;
  SPECULAR = 0.42;
 }
 if (sensitive_fern && abs(UV2.y + 1.23) < 0.004) {
  bool green_pinnule = abs(UV2.x - 1.0) < 0.01;
  ROUGHNESS = green_pinnule ? 0.58 : 0.74;
  SPECULAR = green_pinnule ? 0.37 : 0.28;
 }
 if (ginger_leaf) {
  if (abs(UV2.y + 1.26) < 0.004) {
   ROUGHNESS = 0.64;
   SPECULAR = 0.26;
  } else if (abs(UV2.y + 1.27) < 0.004) {
   ROUGHNESS = mix(0.66, 0.82, UV2.x);
   SPECULAR = mix(0.29, 0.20, UV2.x);
  } else if (abs(UV2.y + 1.28) < 0.004) {
   ROUGHNESS = mix(0.37, 0.66, UV2.x);
   SPECULAR = mix(0.45, 0.31, UV2.x);
  }
 }
 if (marigold_leaf) {
  if (abs(UV2.y + 1.43) < 0.004 || abs(UV2.y + 1.45) < 0.004) {
   // The sepals catch a broad golden highlight, including on the closed buds.
   ROUGHNESS = mix(0.57, 0.36, UV2.x);
   SPECULAR = mix(0.31, 0.53, UV2.x);
  } else if (abs(UV2.y + 1.47) < 0.004) {
   ROUGHNESS = mix(0.49, 0.72, UV2.x);
   SPECULAR = mix(0.42, 0.24, UV2.x);
  } else if (abs(UV2.y + 1.49) < 0.004) {
   ROUGHNESS = 0.46;
   SPECULAR = 0.35;
  }
 }
 if (spatterdock_outer_sepal || spatterdock_inner_sepal) {
  ROUGHNESS = 0.63;
  SPECULAR = 0.29;
 }
 if (water_plantain_leaf && UV2.y < -2.425 && UV2.y > -2.485) {
  bool petal = abs(UV2.y + 2.45) < 0.004;
  bool ripe = abs(UV2.y + 2.48) < 0.004;
  ROUGHNESS = ripe ? 0.55 : 0.68;
  SPECULAR = ripe ? 0.30 : 0.24;
  transmission = petal ? 0.54 : 0.28;
 }
 if (bulrush_surface) {
  bool nutlet = abs(UV2.y + 2.40) < 0.004;
  ROUGHNESS = nutlet ? 0.46 : 0.71;
  SPECULAR = nutlet ? 0.34 : 0.23;
 }
 if (pondweed_leaf && UV2.y >= 2.0) {
  ROUGHNESS = 0.44;
  SPECULAR = 0.36;
 } else if (pondweed_leaf && UV2.y >= -2.334 && UV2.y <= -2.316) {
  ROUGHNESS = 0.70;
  SPECULAR = 0.24;
  transmission = 0.52;
 } else if (pondweed_leaf && abs(UV2.y + 2.34) < 0.004) {
  ROUGHNESS = 0.53;
  SPECULAR = 0.30;
 }
 if (coontail_leaf && UV2.y >= -2.294 && UV2.y <= -2.266) {
  // Fine leaf teeth and the flower parts are softer than the smooth nutlet.
  ROUGHNESS = 0.63;
  SPECULAR = 0.28;
  transmission = 0.42;
 } else if (coontail_leaf && UV2.y >= -2.314 && UV2.y <= -2.296) {
  ROUGHNESS = 0.50;
  SPECULAR = 0.34;
 }
 if (water_stargrass && abs(UV2.y + 2.23) < 0.004) {
  ROUGHNESS = 0.68;
  SPECULAR = 0.27;
  transmission = 0.40;
 } else if (water_stargrass && abs(UV2.y + 2.24) < 0.004) {
  ROUGHNESS = 0.63;
  SPECULAR = 0.28;
 }
 if (new_england_aster && UV2.y <= -1.759 && UV2.y >= -1.791) {
  ROUGHNESS = 0.77;
  SPECULAR = 0.24;
 }
 if (spatterdock_capsule) {
  ROUGHNESS = 0.42;
  SPECULAR = 0.43;
 }
 if (cardinal_petal) {
  ROUGHNESS = 0.63;
  SPECULAR = 0.28;
 } else if (cardinal_flower && UV2.y <= -1.928 && UV2.y >= -1.962) {
  ROUGHNESS = mix(0.79, 0.57, smoothstep(-1.957, -1.94, UV2.y));
  SPECULAR = 0.28;
 }
 if (arrowhead_leaf && UV2.y <= -1.649 && UV2.y >= -1.671) {
  ROUGHNESS = 0.67;
  SPECULAR = 0.28;
 }
 if (pitcher_water) {
  ROUGHNESS = 0.135;
  SPECULAR = 0.7;
 }
 BACKLIGHT = tone * vec3(0.91, 1.09, 0.75) * (0.065 + 0.29 * transmission);
 ALPHA = coverage;
 ALPHA_SCISSOR_THRESHOLD = cutoff;
}
