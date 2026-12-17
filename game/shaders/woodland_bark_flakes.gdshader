shader_type spatial;

uniform sampler2D bark_photo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float photo_relief = 2.1;

void fragment() {
 vec4 bark = texture(bark_photo, UV);
 // The photo's relief darkens narrow fissures without changing the color of the fresh underside.
 float grain = clamp(1.0 + photo_relief * (bark.a - 0.5), 0.60, 1.36);
 ALBEDO = COLOR.rgb * grain;
 ROUGHNESS = 0.90;
 SPECULAR = 0.20;
}
