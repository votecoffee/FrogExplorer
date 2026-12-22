shader_type spatial;

// A rough coat scatters light around the cheek and ruff at grazing angles.
// The scanned coat has a few open borders, so the far side needs to remain visible.
render_mode diffuse_lambert_wrap, cull_disabled;

uniform sampler2D coat_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D coat_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform float coat_roughness = 0.84;

varying vec3 ruff_repair;

void vertex() {
 ruff_repair = CUSTOM0.xyz;
}

void fragment() {
 vec3 texel = texture(coat_map, UV).rgb;
 // Work in the same color space on Compatibility and Forward+.
 vec3 tone = OUTPUT_IS_SRGB ? texel : pow(texel, vec3(1.0 / 2.2));
 vec3 normal = texture(coat_normal, UV).rgb;
 if (ruff_repair.x > 0.0) {
  float restore = smoothstep(0.04, 0.92, ruff_repair.x);
  vec3 sampled_fur = texture(coat_map, ruff_repair.yz).rgb;
  sampled_fur = OUTPUT_IS_SRGB ? sampled_fur : pow(sampled_fur, vec3(1.0 / 2.2));
  vec3 fur_tone = vec3(0.841, 0.479, 0.037) + 0.47 * (sampled_fur - vec3(0.952, 0.679, 0.237));
  tone = mix(tone, clamp(fur_tone, 0.0, 1.0), restore);
  normal = mix(normal, texture(coat_normal, ruff_repair.yz).rgb, restore);
 }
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
 NORMAL_MAP = normal;
 ROUGHNESS = coat_roughness;
}
