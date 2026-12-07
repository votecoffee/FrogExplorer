shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
uniform vec3 shallow_color : source_color = vec3(0.21, 0.46, 0.34);
uniform vec3 deep_color : source_color = vec3(0.045, 0.24, 0.23);
uniform int pond_ripple_count = 0;
uniform vec4 pond_ripples[12];
varying vec3 world_position;
varying vec2 pond_position;
void vertex() {
 pond_position = VERTEX.xz;
 VERTEX.y += sin(VERTEX.x * 4.3 + TIME * 1.1) * 0.007 + cos(VERTEX.z * 5.1 - TIME * 0.8) * 0.005;
 world_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
 NORMAL = normalize(vec3(-cos(VERTEX.x*4.3+TIME*1.1)*0.0301,1.0,sin(VERTEX.z*5.1-TIME*0.8)*0.0255));
}
void fragment() {
 float wave = sin(world_position.x * 13.0 + TIME) * cos(world_position.z * 9.0 - TIME * 0.7);
 float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
 float crest = 0.0;
 for (int i = 0; i < pond_ripple_count; i++) {
  vec4 ring = pond_ripples[i];
  vec2 offset = pond_position - ring.xy;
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
 ALBEDO = mix(deep_color, shallow_color, 0.63 + wave * 0.08 + fresnel * 0.25)
  + vec3(0.04,0.09,0.07)*smoothstep(0.94,1.0,wave) + vec3(0.20,0.30,0.26)*crest;
 ROUGHNESS = mix(0.24, 0.16, crest);
 METALLIC = 0.1;
 ALPHA = 0.55 + fresnel * 0.15;
}
