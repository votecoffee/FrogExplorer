shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
uniform vec3 shallow_color : source_color = vec3(0.27, 0.39, 0.25);
uniform vec3 deep_color : source_color = vec3(0.065, 0.20, 0.22);
uniform sampler2D bed_depth : filter_linear, repeat_disable;
uniform vec2 pond_half_extent = vec2(3.45, 2.7);
uniform float depth_range = 1.2;
uniform vec2 ripple_origin = vec2(0.0);
uniform float wave_scale = 1.0;
uniform int pond_ripple_count = 0;
uniform vec4 pond_ripples[12];
varying vec3 world_position;
varying vec2 pond_position;
void vertex() {
 pond_position = VERTEX.xz;
 VERTEX.y += sin(VERTEX.x * 4.3 * wave_scale + TIME * 1.1) * 0.005 + cos(VERTEX.z * 5.1 * wave_scale - TIME * 0.8) * 0.004;
 world_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
 vec2 pond_uv = pond_position / (2.0 * pond_half_extent) + 0.5;
 float depth = texture(bed_depth, pond_uv).r * depth_range;
 float wet = smoothstep(0.004, 0.045, depth);
 vec2 wave_position = pond_position * wave_scale;
 float wave_a = dot(wave_position, vec2(4.3, 1.7)) + TIME * 1.1;
 float wave_b = dot(wave_position, vec2(-2.8, 5.1)) - TIME * 0.8;
 float wave_c = dot(wave_position, vec2(13.0, -7.4)) + TIME * 1.6;
 vec2 slope = vec2(0.026, 0.010) * cos(wave_a)
  + vec2(-0.013, 0.023) * cos(wave_b) + vec2(0.012, -0.007) * cos(wave_c);
 float above = step(world_position.y, CAMERA_POSITION_WORLD.y);
 vec3 normal_world = normalize(vec3(-slope.x, 1.0, -slope.y)) * mix(-1.0, 1.0, above);
 NORMAL = mat3(VIEW_MATRIX) * normal_world;
 float sight = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
 float fresnel = pow(1.0 - sight, 4.0);
 // Longer sight lines through a shallow bank still absorb more light.
 float submerged = smoothstep(0.045, 1.08, depth / max(0.48, sight));
 float crest = 0.0;
 for (int i = 0; i < pond_ripple_count; i++) {
  vec4 ring = pond_ripples[i];
  vec2 offset = pond_position + ripple_origin - ring.xy;
  float outer = ring.z + 0.035;
  float distance_squared = dot(offset, offset);
  if (distance_squared < outer * outer) {
   float distance_from_crest = sqrt(distance_squared) - ring.z;
   float leading = 1.0 - smoothstep(0.006, 0.035, abs(distance_from_crest));
   float trailing = 1.0 - smoothstep(0.008, 0.024, abs(distance_from_crest + 0.060));
   crest += ring.w * (leading + 0.32 * trailing);
  }
 }
 crest = clamp(crest, 0.0, 1.0);
 vec3 water_color = mix(shallow_color, deep_color, submerged);
 ALBEDO = mix(shallow_color, water_color, above)
  + vec3(0.018, 0.027, 0.020) * (0.5 + 0.5 * sin(wave_a + wave_c))
  + vec3(0.10, 0.17, 0.13) * crest;
 ROUGHNESS = mix(0.24, 0.15, submerged) + 0.06 * crest;
 SPECULAR = mix(0.30, 0.78, above);
 METALLIC = 0.08 * above;
 float surface_opacity = mix(0.10, 0.61, submerged) + 0.27 * fresnel;
 ALPHA = wet * min(0.89, mix(0.31, surface_opacity, above) + 0.10 * crest);
}
