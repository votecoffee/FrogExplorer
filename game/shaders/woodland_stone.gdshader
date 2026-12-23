shader_type spatial;

uniform int stone_type = 0;
uniform sampler2D surface_scan : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 base_tone : source_color = vec3(0.57, 0.54, 0.50);
uniform float moss_cover : hint_range(0.0, 1.0) = 0.55;
uniform float ground_level = -100.0;
uniform float water_level = 0.0;
uniform bool pebbles = false;
uniform vec2 water_grade = vec2(0.0);
uniform bool creek_pebbles = false;
uniform bool bedded_outcrop = false;
uniform vec4 bedding_plane = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 ground_grade = vec4(0.0);
uniform vec4 spring_channels = vec4(0.0);
uniform sampler2D fen_surface_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec4 fen_surface_region = vec4(0.0);
uniform vec4 fen_water_profile = vec4(0.0);
uniform vec3 fen_surface_origin = vec3(0.0);
// Center and radii of an exposed lichen colony, in metres on the slab's upper face.
uniform vec4 map_lichen_patch = vec4(0.0);
varying vec3 stone_position;
varying vec3 stone_normal;
varying vec3 world_position;
varying vec3 world_normal;
varying flat vec4 creek_wetness;

float hash(vec3 cell) {
 vec3 p = fract(cell * 0.1031);
 p += dot(p, p.yzx + 31.32);
 return fract((p.x + p.y) * p.z);
}

float grain(vec3 position) {
 vec3 cell = floor(position);
 vec3 f = fract(position);
 f = f * f * (3.0 - 2.0 * f);
 return mix(
  mix(mix(hash(cell), hash(cell + vec3(1, 0, 0)), f.x),
      mix(hash(cell + vec3(0, 1, 0)), hash(cell + vec3(1, 1, 0)), f.x), f.y),
  mix(mix(hash(cell + vec3(0, 0, 1)), hash(cell + vec3(1, 0, 1)), f.x),
      mix(hash(cell + vec3(0, 1, 1)), hash(cell + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec4 sample_rock(vec3 p, vec3 normal) {
 vec3 weights = pow(abs(normal),vec3(4.0));
 weights /= weights.x + weights.y + weights.z;
 return texture(surface_scan, p.zy + vec2(0.47,0.19)) * weights.x
      + texture(surface_scan, p.xz + vec2(0.13,0.76)) * weights.y
      + texture(surface_scan, p.xy) * weights.z;
}

vec4 map_lichen_areoles(vec2 position) {
 vec2 base = floor(position);
 vec2 at = fract(position);
 float nearest = 8.0;
 float next_nearest = 8.0;
 float pigment = 0.0;
 vec2 grain_center = vec2(0.0);
 for (int y = -1; y <= 1; y++) {
  for (int x = -1; x <= 1; x++) {
   vec2 offset = vec2(float(x), float(y));
   vec2 cell = base + offset;
   vec2 seed = vec2(hash(vec3(cell, 5.3)), hash(vec3(cell, 19.7)));
   vec2 relative = offset + mix(vec2(.13), vec2(.87), seed) - at;
   float distance_squared = dot(relative, relative);
   if (distance_squared < nearest) {
    next_nearest = nearest;
    nearest = distance_squared;
    grain_center = relative;
    pigment = hash(vec3(cell, 40.3));
   } else {
    next_nearest = min(next_nearest, distance_squared);
   }
  }
 }
 float gap = sqrt(next_nearest) - sqrt(nearest);
 float apothecium = (1.0 - smoothstep(.10, .18, length(grain_center + vec2(.14, -.09))))
  * step(.72, pigment);
 return vec4(gap, pigment, apothecium, nearest);
}

void vertex() {
 vec3 dimensions = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 stone_position = VERTEX * dimensions;
 stone_normal = normalize(NORMAL / max(dimensions,vec3(0.001)));
 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
 if (creek_pebbles) {
  vec3 origin = MODEL_MATRIX[3].xyz;
  creek_wetness = vec4(origin.x, origin.y + INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.y);
 }
}

void fragment() {
 vec3 n = normalize(stone_normal);
 vec3 p = stone_position + vec3(0.27, 0.71, 0.38);
 float scale = pebbles ? 11.5 : (stone_type==2 ? 0.91 : 1.41);
 vec4 scan = sample_rock(p * scale, n);
 float coarse = grain(p * (pebbles ? 35.0 : 2.4));
 float grit = grain(p * (pebbles ? 145.0 : 68.0));
 float luminance = dot(scan.rgb,vec3(0.25,0.58,0.17));
 vec3 mineral = base_tone;
 if (pebbles) {
  mineral = creek_pebbles ? base_tone * creek_wetness.w : COLOR.rgb;
 }
 vec3 tone = mix(scan.rgb,mineral * (0.59 + 0.92 * luminance),pebbles ? 0.82 : 0.54);
 float relief = (scan.a - 0.5) * (pebbles ? 0.0032 : (stone_type==2 ? 0.026 : 0.022)) + grit * 0.0018;

 if (stone_type == 0) {
  // Small mineral flecks and a partly exposed quartz seam beneath the weathered crust.
  float fleck = grain(p * 83.0 + vec3(scan.a * 0.3));
  float visible = 1.0 - smoothstep(0.35,1.1,length(fwidth(p * 83.0)));
  tone *= 0.91 + 0.19 * coarse + visible * 0.34 * (fleck - 0.5);
  if (!pebbles) {
   float joint = p.y + .35 * p.x - .22 * p.z + .094 * (coarse - .5);
   float seam_dist = abs(fract(joint * 0.96 + 0.19) - 0.5);
   float seam = 1.0 - smoothstep(.009,.025 + min(0.013,fwidth(joint)),seam_dist);
   float exposed_edge = smoothstep(.30,.72,coarse + .22 * scan.a);
   tone = mix(tone,vec3(0.58,0.56,0.50),seam * exposed_edge * .56);
   relief += seam * exposed_edge * .007;
  }
 } else {
  // Keep the sediment lines narrow and irregular, with larger breaks between beds.
  float bed_height = p.y + .13 * p.x - .055 * p.z;
  if (bedded_outcrop) {
   bed_height = dot(world_position, bedding_plane.xyz) - bedding_plane.w;
   bed_height += 0.017 * (grain(world_position * vec3(1.1, 0.2, 1.1)) - 0.5);
  }
  float layer = (bed_height + .052 * (coarse - .5)) * (stone_type==1 ? 13.1 : 6.4);
  layer += 0.18 * sin(layer * 0.91) + 0.099 * sin(layer * 2.45);
  float phase = fract(layer);
  float aa = min(fwidth(layer),0.25);
  float bedding = 1.0 - smoothstep(0.05,0.18 + aa,min(phase,1.0 - phase));
  float stratum = hash(vec3(floor(layer),3.0,6.0));
  float exposed = 1.0 - smoothstep(.50,.97,abs(n.y));
  float breakup = mix(.32,1.0,smoothstep(.24,.76,coarse)) * mix(.54,1.0,stratum);
  tone *= 0.88 + 0.23 * stratum * exposed + 0.10 * coarse;
  tone *= 1.0 - bedding * exposed * breakup * (stone_type==1 ? .43 : .36);
  relief -= (stone_type==1 ? .013 : .016) * bedding * exposed * breakup;
  if (bedded_outcrop) {
   float joint = dot(world_position.xz, vec2(0.64, -0.52));
   joint += 0.075 * sin(world_position.y * 1.86) + 0.052 * (coarse - 0.5);
   float crack = abs(fract(joint + 0.5) - 0.5);
   float split = 1.0 - smoothstep(0.008, 0.029 + min(fwidth(joint), 0.12), crack);
   float breaks = split * exposed * smoothstep(0.24, 0.69, coarse + stratum * 0.16);
   tone *= COLOR.rgb * (1.0 - breaks * 0.36);
   relief -= breaks * 0.012;
  } else if (stone_type==1) {
   float quartz = 1.0 - smoothstep(0.012,0.036,abs(p.x + p.z * .68 - p.y * .24 - .63 + .045 * coarse));
   tone = mix(tone,vec3(.53,.51,.45),quartz * .49);
  }
 }

 float level = water_level + (world_position.x - water_grade.x) * water_grade.y;
 if (creek_pebbles) {
  level = creek_wetness.y + (world_position.x - creek_wetness.x) * creek_wetness.z;
 }
 bool fen_stone = fen_water_profile.w > 0.0;
 vec3 fen_point = world_position - fen_surface_origin;
 vec2 deposit = vec2(0.0);
 if (fen_stone) {
  float along = clamp(fen_point.z - fen_water_profile.x, 0.0, fen_water_profile.w);
  level = fen_surface_origin.y + fen_water_profile.y + along * fen_water_profile.z;
  vec2 fen_uv = (fen_point.xz - fen_surface_region.xy) / fen_surface_region.zw;
  if (all(greaterThanEqual(fen_uv, vec2(0.0))) && all(lessThanEqual(fen_uv, vec2(1.0)))) {
   deposit = texture(fen_surface_mask, fen_uv).ba;
  }
 }
 float damp_height = world_position.y - level + .045 * (coarse - .5);
 float wet = 1.0 - smoothstep(.008,.127,damp_height);
 if (fen_stone) {
  damp_height = world_position.y - level + .018 * (coarse - .5);
  wet = 1.0 - smoothstep(-.009, .057, damp_height);
  wet = max(wet, deposit.y * .68 * (1.0 - smoothstep(.044, .137, damp_height)));
 }
 if (spring_channels.w > 0.0) {
  vec3 channels = abs(vec3(world_position.z + 0.052 * (coarse - 0.5)) - spring_channels.xyz);
  float nearest = min(min(channels.x, channels.y), channels.z);
  float stain = (1.0 - smoothstep(0.057, 0.147, nearest)) * spring_channels.w;
  wet = max(wet, stain);
 }
 float algae = (1.0 - smoothstep(.013,.118,abs(damp_height + .022))) * smoothstep(.35,.66,coarse);
 float bed_ground = ground_level + dot(world_position.xz - ground_grade.xy, ground_grade.zw);
 float dust = (1.0 - smoothstep(.012,.34,world_position.y - bed_ground)) * (.29 + .35 * coarse);
 vec3 up = normalize(world_normal);
 float shelf = smoothstep(.02,.85,up.y);
 float colonies = grain(p * 8.4 + vec3(coarse * 1.36,2.5,1.7));
 float dry = 1.0 - wet;
 float colony_detail = grain(p * 27.0);
 float colonies_edge = .56 * colonies + .28 * colony_detail + .16 * grit + .08 * coarse;
 float lichen = smoothstep(.58,.69,colonies_edge) * (0.55 + 0.45 * shelf) * dry;
 float fringe = smoothstep(.57,.62,colonies_edge) * (1.0 - smoothstep(.62,.67,colonies_edge)) * dry;
 float moss = moss_cover * smoothstep(.43,.69,coarse + .22 * shelf + .17 * (colonies - .5)) * shelf * (1.0 - .95 * wet);
 vec3 gray_lichen = mix(vec3(.34,.38,.32),vec3(.60,.57,.43),.67 * coarse + .33 * colony_detail);
 tone = mix(tone,gray_lichen * (.74 + .37 * grit),lichen * (pebbles ? .16 : .83));
 tone = mix(tone,vec3(.28,.30,.24),fringe * (pebbles ? .08 : .35));
 tone = mix(tone,vec3(.17,.128,.085) * (.73 + .42 * scan.a),dust);
 tone = mix(tone,vec3(.090,.128,.048) * (.65 + .42 * scan.a + .24 * grit),moss);
 tone = mix(tone,vec3(.076,.105,.043) * (.61 + .36 * scan.a),algae * .63);
 float carbonate = 0.0;
 if (deposit.x > 0.004) {
  float flakes = grain(fen_point * vec3(24.0, 31.0, 18.0));
  float mantle = deposit.x * (0.48 + 0.82 * flakes) * (0.62 + 0.38 * shelf);
  carbonate = smoothstep(.10, .72, mantle) * (1.0 - smoothstep(.09, .23, damp_height));
  float grain_fit = 1.0 - smoothstep(.006, .025, length(fwidth(fen_point)));
  float pits = smoothstep(.54,.78,grain(fen_point * 112.0)) * grain_fit;
  vec3 calcite = mix(vec3(.48,.43,.34), vec3(.79,.75,.64), .58 * flakes + .42 * grit);
  calcite *= .92 + .20 * coarse - .18 * pits;
  tone = mix(tone, calcite, carbonate);
  relief += carbonate * grain_fit * (.0021 * flakes - .0016 * pits);
 }
 if (map_lichen_patch.z > 0.0) {
  // A tight crust follows the stone. Its yellow-green plates and black spore discs
  // are distinct from the broader gray patches on the surrounding rock.
  vec2 surface = stone_position.xz + stone_position.y * vec2(.16, -.09);
  vec3 scatter = vec3(surface * 6.8, world_position.y * .34);
  vec2 shape = vec2(grain(scatter), grain(scatter + vec3(8.3, 2.9, 1.5))) - .5;
  vec2 colony_offset = (surface + shape * .16 - map_lichen_patch.xy) / map_lichen_patch.zw;
  float rim = length(colony_offset) + .42 * (colony_detail - .5);
  float lobes = .69 * grain(p * 13.1) + .31 * colony_detail;
  float islands = smoothstep(.37, .62, lobes + .12 * (1.0 - rim));
  float core = 1.0 - smoothstep(.24, .72, rim);
  float crust = max(core, islands) * (1.0 - smoothstep(.87, 1.15, rim));
  crust *= smoothstep(.27, .66, n.y) * dry;
  vec2 cells = (surface + shape * .033) * 128.0;
  vec4 pores = map_lichen_areoles(cells);
  float resolution = 1.0 - smoothstep(.42, 1.28, length(fwidth(cells)));
  float plates = smoothstep(.072, .18, pores.x + .11 * (grit - .50));
  float dark = max(1.0 - plates, pores.z);
  vec3 stained = mix(vec3(.32,.37,.085), vec3(.58,.59,.171), .52 * pores.y + .48 * coarse);
  vec3 crust_tone = mix(stained * (.75 + .31 * grit), vec3(.045,.055,.028), dark * resolution * .85);
  tone = mix(tone, crust_tone, crust * .94);
  relief += crust * plates * resolution * (.00054 + pores.w * .00045);
 }
 float soaked_tone = creek_pebbles ? 0.67 + 0.10 * coarse : 0.57;
 soaked_tone = mix(soaked_tone, .75, carbonate);
 ALBEDO = tone * mix(1.0,soaked_tone,wet);
 float wet_roughness = creek_pebbles ? 0.47 : 0.36;
 ROUGHNESS = mix(.87 + .10 * moss,mix(wet_roughness,.54,carbonate) + .12 * grit,wet);
 SPECULAR = mix(.23,creek_pebbles ? .37 : .43,wet);
 relief += moss * (grit * .004 + colonies * .006) + lichen * .002;

 // Perturb the view-space normal from the packed scan height, without moving the collision surface.
 vec3 sx = dFdx(VERTEX);
 vec3 sy = dFdy(VERTEX);
 vec3 rx = cross(sy, NORMAL);
 vec3 ry = cross(NORMAL, sx);
 float denominator = dot(sx, rx);
 vec3 gradient = (rx * dFdx(relief) + ry * dFdy(relief)) / max(abs(denominator), 0.00001);
 NORMAL = normalize(NORMAL - sign(denominator) * gradient);
}
