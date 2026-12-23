shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;

#include "res://shaders/woodland_water_wave.gdshaderinc"

uniform vec3 shallow_color : source_color = vec3(0.27, 0.37, 0.25);
uniform vec3 deep_color : source_color = vec3(0.075, 0.17, 0.19);
uniform sampler2D bed_depth : filter_linear, repeat_disable;
uniform sampler2D bog_bed_depth : hint_default_black, filter_linear, repeat_disable;
uniform vec4 bog_bed_region = vec4(0.0);
uniform sampler2D fen_surface_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec2 pond_half_extent = vec2(3.45, 2.7);
uniform float depth_range = 1.2;
uniform vec2 ripple_origin = vec2(0.0);
uniform float wave_scale = 1.0;
uniform float wind_strength = 0.72;
uniform float absorption_strength = 0.78;
uniform float surface_opacity_boost = 0.0;
uniform vec4 creek_inlet = vec4(0.0);
uniform vec4 sheltered_water = vec4(0.0);
// Wetland depth textures use G and B for peat and shade. The fen uses them
// for lateral position and current heading, with current strength in A.
uniform bool wetland_optics = false;
uniform bool fen_flow = false;
uniform int seep_riffle_count = 0;
uniform vec4 seep_riffle_edges[4];
uniform vec2 seep_riffle_headings[4];
uniform int pond_ripple_count = 0;
uniform vec4 pond_ripples[12];
varying vec3 world_position;
varying vec2 pond_position;

// The radii come from the rock's intersection with the surface of the seep.
// Return the local slope, bright crests and shelter downstream of the stone.
vec4 seep_riffles(vec2 position, float detail) {
 vec4 surface = vec4(0.0);
 for (int i = 0; i < seep_riffle_count; i++) {
  vec4 rock = seep_riffle_edges[i];
  vec2 offset = position - rock.xy;
  float reach = 0.24 + rock.z * 3.5 + rock.w * 0.65;
  if (dot(offset, offset) > reach * reach * 1.4) {
   continue;
  }
  vec2 direction = seep_riffle_headings[i];
  vec2 across = vec2(direction.y, -direction.x);
  vec2 at = vec2(dot(offset, across), dot(offset, direction));
  vec2 rim = at / rock.zw;
  float radius = length(rim);
  float ripple = sin(TIME * 2.2 + rim.x * 1.6);
  float bow = 1.0 - smoothstep(0.055, 0.24, abs(radius - 1.14 - 0.043 * ripple));
  bow *= 1.0 - smoothstep(-0.36, 0.33, rim.y);
  vec2 normal_from_edge = vec2(rim.x * rock.w, rim.y * rock.z);
  normal_from_edge /= max(length(normal_from_edge), 0.0001);
  vec2 bend = across * normal_from_edge.x + direction * normal_from_edge.y;
  surface.xy += bend * bow * (0.062 + 0.017 * ripple);

  float tail = smoothstep(-rock.w * 0.30, rock.w * 1.05, at.y);
  tail *= 1.0 - smoothstep(reach * 0.52, reach, at.y);
  float gust = sin(at.y * 39.0 - TIME * 5.4 + float(i) * 2.6);
  float spread = rock.z * (1.01 + 0.045 * gust) + 0.23 * max(0.0, at.y);
  float flank = tail * (1.0 - smoothstep(0.009, 0.047, abs(abs(at.x) - spread)));
  surface.xy += (across * sign(at.x) * 0.040 + direction * 0.026 * gust) * flank;
  surface.z = max(surface.z, max(bow * (0.58 + 0.18 * ripple),
   flank * (0.35 + 0.39 * smoothstep(0.1, 0.9, gust))));
  float lee = tail * (1.0 - smoothstep(0.26, 0.96, abs(at.x) / spread));
  surface.w = max(surface.w, lee);
 }
 return surface * detail;
}

void vertex() {
 pond_position = VERTEX.xz;
 VERTEX.y += woodland_water_wave(pond_position, wave_scale, TIME);
 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
 vec2 uv = pond_position / (2.0 * pond_half_extent) + 0.5;
 vec4 bed = texture(bed_depth, uv);
 vec4 bog_bed = vec4(0.0);
 if (bog_bed_region.z > 0.0) {
  vec2 bog_uv = (pond_position + ripple_origin - bog_bed_region.xy) / bog_bed_region.zw;
  if (all(greaterThanEqual(bog_uv, vec2(0.0))) && all(lessThan(bog_uv, vec2(1.0)))) {
   bog_bed = texture(bog_bed_depth, bog_uv);
  }
 }
 float encoded_depth = mix(bed.r, bog_bed.r, bog_bed.a);
 if (encoded_depth < 0.001) {
  discard;
 }
 float depth = encoded_depth * encoded_depth * depth_range;
 float wet = smoothstep(mix(0.004, 0.0015, bog_bed.a), mix(0.034, 0.019, bog_bed.a), depth);
 vec2 wetland = wetland_optics && !fen_flow ? bed.gb : vec2(0.0);
 float tannins = mix(wetland.r, bog_bed.g, bog_bed.a);
 float bog_water = bog_bed.a * tannins;
 float swamp = wetland.g;
 float seep = fen_flow ? bed.a : 0.0;
 // The spring run carries its own current through the sheltered basin.
 float cedar = fen_flow ? texture(fen_surface_mask, uv).r * (1.0 - 0.84 * seep) : 0.0;

 vec2 p = pond_position * wave_scale;
 vec2 gusts = vec2(sin(dot(p, vec2(0.31, 0.73)) + TIME * 0.28),
  sin(dot(p, vec2(-0.43, 0.61)) - TIME * 0.43));
 vec2 flow = p + gusts * vec2(0.39, 0.32);
 float breeze = dot(flow, vec2(1.64, -3.14)) + TIME * 1.23;
 float crosswind = dot(flow, vec2(3.87, 2.07)) - TIME * 1.49;
 float patches = 0.74 + 0.17 * sin(dot(p, vec2(0.52, 0.68)) + TIME * 0.31)
  + 0.09 * sin(dot(p, vec2(0.81, -1.03)) - TIME * 0.53);
 float footprint = length(fwidth(p));
 float unresolved = smoothstep(0.067, 0.38, footprint);
 float fine_visible = 1.0 - smoothstep(0.051, 0.16, footprint);
 float capillary = dot(flow, vec2(14.1, -9.8)) + 0.74 * sin(crosswind) + TIME * 3.6;
 float cross_ripple = dot(flow, vec2(-11.7, -16.8)) + 0.52 * sin(breeze) - TIME * 3.1;
 vec2 slope = vec2(0.012, -0.026) * cos(breeze + 0.41 * sin(crosswind))
  + vec2(0.024, 0.011) * cos(crosswind + 0.31 * sin(breeze));
 slope += fine_visible * (vec2(0.010, -0.007) * cos(capillary) + vec2(-0.006, -0.010) * cos(cross_ripple));
 float shelter = 0.0;
 if (sheltered_water.z > 0.0) {
  shelter = 1.0 - smoothstep(0.54, 1.12, length((pond_position - sheltered_water.xy) / sheltered_water.zw));
 }
 float wind = wind_strength * mix(1.0, 0.39, shelter);
 float sheltered_bank = max(max(0.76 * tannins, 0.64 * swamp), 0.79 * cedar);
 slope *= wind * patches * mix(0.62, 0.95, smoothstep(0.03, 0.38, depth)) * (1.0 - sheltered_bank);
 slope *= mix(1.0, 0.16, unresolved);

 float seep_glint = 0.0;
 vec4 riffle = vec4(0.0);
 if (seep > 0.002) {
  float bank = bed.g * 2.0 - 1.0;
  float eastward = bed.b * 2.0 - 1.0;
  vec2 seep_direction = vec2(eastward, sqrt(max(0.0, 1.0 - eastward * eastward)));
  vec2 across_seep = vec2(-seep_direction.y, seep_direction.x);
  float along = pond_position.y;
  float phase = along * 19.5 - TIME * 3.7 + sin(bank * 11.0 + along * 2.0) * 0.54;
  float slip = cos(along * 9.8 - TIME * 1.8 + bank * 12.0);
  float tongues = 0.50 + 0.50 * cos(bank * 14.0 + 0.42 * sin(along * 4.5));
  float current = seep * fine_visible * (0.64 + 0.36 * tongues);
  riffle = seep_riffles(pond_position + ripple_origin,
   fine_visible * smoothstep(0.017, 0.27, seep));
  slope += current * ((seep_direction * 0.040 * sin(phase) + across_seep * 0.011 * slip)
   * (1.0 - 0.72 * riffle.w)) + riffle.xy;
  seep_glint = current * smoothstep(0.71, 0.99, cos(phase)) * smoothstep(0.20, 0.87, tongues);
  seep_glint *= 1.0 - 0.78 * riffle.w;
 }

 float inlet_silt = 0.0;
 if (dot(creek_inlet.zw, creek_inlet.zw) > 0.5) {
  vec2 from_mouth = pond_position - creek_inlet.xy;
  float downstream = dot(from_mouth, creek_inlet.zw);
  vec2 across = vec2(-creek_inlet.w, creek_inlet.z);
  float side = dot(from_mouth, across);
  if (downstream > -0.55 && downstream < 6.1 && abs(side) < 2.65) {
   float width = 0.59 + 0.25 * max(0.0, downstream);
   float meander = 0.19 * sin(downstream * 1.73 - TIME * 0.73) + 0.15 * sin(downstream * 3.6 + TIME * 0.41);
   float jet = (1.0 - smoothstep(0.24, 1.21, abs(side + meander) / width));
   jet *= smoothstep(-0.55, 0.63, downstream) * (1.0 - smoothstep(0.85, 6.1, downstream));
   inlet_silt = jet * (0.77 + 0.23 * sin(downstream * 2.8 - TIME * 0.94 + side * 4.1));
   float current = sin(downstream * 14.8 - TIME * 4.8 + side * 4.1 + 0.8 * sin(side * 5.1 + TIME));
   slope += jet * fine_visible * current * (creek_inlet.zw * 0.041 + across * 0.019);
  }
 }

 float crest = 0.0;
 for (int i = 0; i < pond_ripple_count; i++) {
  vec4 ring = pond_ripples[i];
  vec2 offset = pond_position + ripple_origin - ring.xy;
  float outer = ring.z + 0.042;
  float distance_squared = dot(offset, offset);
  if (distance_squared < outer * outer) {
   float radial = sqrt(distance_squared);
   float from_crest = radial - ring.z;
   float leading = 1.0 - smoothstep(0.006, 0.035, abs(from_crest));
   float trailing = 1.0 - smoothstep(0.009, 0.028, abs(from_crest + 0.060));
   crest += ring.w * (leading + 0.28 * trailing);
   float bend = 0.115 * ring.w * sin(from_crest * 89.0) * max(leading, 0.33 * trailing);
   slope += offset / max(radial, 0.001) * bend;
  }
 }
 crest = clamp(crest, 0.0, 1.0);

 float above = step(world_position.y, CAMERA_POSITION_WORLD.y);
 vec3 normal_world = normalize(vec3(-slope.x, 1.0, -slope.y)) * mix(-1.0, 1.0, above);
 NORMAL = mat3(VIEW_MATRIX) * normal_world;
 vec3 eye = normalize(CAMERA_POSITION_WORLD - world_position);
 float sight = clamp(abs(eye.y), 0.0, 1.0);
 float surface_sight = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
 float reflectance = 0.0204 + 0.9796 * pow(1.0 - surface_sight, 5.0);

 float optical_path = depth / max(0.36, sight);
 float absorption = 1.0 - exp(-(absorption_strength + 2.15 * tannins + 0.42 * swamp + 0.49 * cedar) * optical_path);
 vec3 shallows = mix(shallow_color, vec3(0.26, 0.31, 0.19), swamp);
 vec3 depths = mix(deep_color, vec3(0.10, 0.14, 0.09), swamp);
 shallows = mix(shallows, vec3(0.39, 0.24, 0.105), tannins);
 depths = mix(depths, vec3(0.16, 0.075, 0.028), tannins);
 shallows = mix(shallows, vec3(0.27, 0.31, 0.226), cedar * 0.79);
 depths = mix(depths, vec3(0.113, 0.164, 0.128), cedar);
 vec3 water_color = mix(shallows, depths, absorption);
 // Light travels through less stained water at the very edge of the mat.
 vec3 amber = mix(vec3(0.43, 0.27, 0.108), vec3(0.127, 0.063, 0.024), absorption);
 water_color = mix(water_color, amber, bog_water);
 water_color = mix(water_color, vec3(0.29, 0.27, 0.19), inlet_silt * 0.21);
 float pool = 0.97 + 0.045 * sin(dot(p, vec2(0.74, 0.38)) + 0.48 * sin(crosswind));
 // The short crests catch more sky reflection than the clear water beside them.
 float wake_sheen = above * riffle.z * mix(0.74, 1.0, reflectance);
 vec3 sheen = mix(mix(shallows, water_color * pool, above), vec3(0.60, 0.69, 0.71), 0.72 * wake_sheen);
 float bank_distance = depth / max(0.16, bog_bed.b);
 float bog_contact = bog_water * (1.0 - smoothstep(0.016, 0.057, bank_distance));
 vec3 bank_sheen = vec3(0.049, 0.034, 0.019) * bog_contact * above * reflectance;
 ALBEDO = sheen + bank_sheen + vec3(0.09, 0.108, 0.092) * crest + vec3(0.045, 0.061, 0.051) * seep_glint * above;
 // Preserve sky and bank highlights and let the bed show through the shallows.
 // Blur the reflection before wave slopes or the grazing-angle reflection become subpixel.
 float normal_variance = length(fwidth(slope));
 float rough_water = 0.155 + 0.066 * wind * patches + 0.030 * swamp - 0.033 * tannins
  - 0.043 * cedar + 0.18 * max(unresolved, smoothstep(0.025, 0.064, normal_variance))
  + 0.047 * riffle.z - 0.036 * riffle.w;
 ROUGHNESS = mix(0.23, rough_water, above) + 0.06 * crest;
 SPECULAR = mix(0.42, 0.72, above);
 float surface_opacity = 0.07 + 0.61 * absorption + 0.33 * reflectance + 0.066 * inlet_silt + surface_opacity_boost;
 surface_opacity -= 0.040 * cedar * (1.0 - smoothstep(0.028, 0.139, depth)) * (1.0 - reflectance);
 surface_opacity -= 0.059 * bog_water * (1.0 - smoothstep(0.016, 0.115, depth)) * (1.0 - reflectance);
 surface_opacity += 0.082 * bog_water * absorption * smoothstep(0.070, 0.24, depth);
 surface_opacity += 0.26 * wake_sheen;
 float under_opacity = 0.13 + 0.25 * reflectance;
 float opacity = min(0.91, mix(under_opacity, surface_opacity, above) + 0.074 * crest);
 if (sheltered_water.z > 0.0) {
  // The distant open lake continues past the modeled bed.
  opacity = mix(opacity, 1.0, above * smoothstep(2.6, 5.7, depth));
 }
 ALPHA = wet * opacity;
}
