shader_type spatial;

uniform sampler2D coat_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D coat_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform float coat_roughness = 0.84;

void fragment() {
 vec3 texel = texture(coat_map, UV).rgb;
 // Regrade the warm fur while retaining the pigment in the nose, eyes and collar.
 float fur = smoothstep(0.08, 0.36, texel.r - texel.b) *
  smoothstep(0.015, 0.09, texel.g - texel.b);
 float brightness = dot(texel, vec3(0.2126, 0.7152, 0.0722));
 vec3 honey = mix(vec3(brightness), texel, 0.57) * vec3(0.94, 1.0, 0.98);
 // Keep the warm saddle while opening the lighter feathering and ruff.
 float fringe = smoothstep(0.32, 0.75, brightness);
 honey = mix(honey, vec3(brightness) * vec3(1.11, 1.04, 0.87), 0.44 * fringe);
 // Preserve the individual strands in the sunlit ruff and pale leg feathers.
 float highlight = smoothstep(0.29, 0.85, brightness);
 ALBEDO = mix(texel, honey, fur) * (1.0 - 0.19 * highlight);
 NORMAL_MAP = texture(coat_normal, UV).rgb;
 ROUGHNESS = coat_roughness;
}
