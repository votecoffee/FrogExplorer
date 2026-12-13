shader_type spatial;

uniform sampler2D coat_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D coat_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform float coat_roughness = 0.84;

void fragment() {
 vec3 texel = texture(coat_map, UV).rgb;
 // Work in the same color space on Compatibility and Forward+.
 vec3 tone = OUTPUT_IS_SRGB ? texel : pow(texel, vec3(1.0 / 2.2));
 float fur = smoothstep(0.08, 0.36, tone.r - tone.b) *
  smoothstep(0.015, 0.09, tone.g - tone.b);
 float value = dot(tone, vec3(0.2126, 0.7152, 0.0722));
 // A copper-gold back and ears, with lighter guard hairs on the chest,
 // breeches and tail. Keep the texture's highlights and dark facial details.
 vec3 gold = mix(vec3(value), tone, 0.54) * vec3(0.82, 0.79, 0.81);
 vec3 cream = mix(vec3(value), tone, 0.32) * vec3(0.89, 0.87, 0.86);
 vec3 coat = mix(gold, cream, UV2.x) * mix(vec3(1.0), vec3(0.89, 0.80, 0.73), UV2.y);
 vec3 albedo = mix(tone, coat, fur);
 ALBEDO = OUTPUT_IS_SRGB ? albedo : pow(albedo, vec3(2.2));
 NORMAL_MAP = texture(coat_normal, UV).rgb;
 ROUGHNESS = coat_roughness;
}
