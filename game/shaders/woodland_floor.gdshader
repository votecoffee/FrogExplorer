shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grass_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D floor_regions : filter_linear, repeat_disable;
uniform float terrain_half_extent = 18.0;

varying vec2 floor_position;

void vertex() {
 floor_position = VERTEX.xz;
}

void fragment() {
 vec4 region = texture(floor_regions, floor_position / (2.0 * terrain_half_extent) + 0.5);
 float exposed_soil = region.r;
 float moss_cover = region.g;
 float damp = region.b;
 // Stagger the texture directions so the three tile grids do not line up.
 vec2 mud_uv = mat2(vec2(0.866, 0.5), vec2(-0.5, 0.866)) * floor_position / 2.3;
 vec2 moss_uv = mat2(vec2(0.707, -0.707), vec2(0.707, 0.707)) * floor_position / 1.65;
 vec3 grass = texture(grass_texture, floor_position * 0.5).rgb * vec3(0.58, 0.70, 0.53);
 vec3 soil = texture(mud_texture, mud_uv).rgb * mix(1.25, 0.93, damp);
 vec3 moss = texture(moss_texture, moss_uv).rgb * vec3(0.54, 0.66, 0.44);
 vec3 floor_color = mix(grass, soil, exposed_soil);
 floor_color = mix(floor_color, moss, moss_cover);
 ALBEDO = floor_color * mix(0.79, 1.09, region.a);
 ROUGHNESS = mix(0.96, 0.76, damp * exposed_soil);
 SPECULAR = mix(0.24, 0.34, damp * exposed_soil);
}
