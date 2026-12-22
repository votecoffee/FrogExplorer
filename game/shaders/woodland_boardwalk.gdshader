shader_type spatial;

float hash(vec2 p) {
 return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise_at(vec2 p) {
 vec2 cell = floor(p);
 vec2 f = fract(p);
 vec2 u = f * f * (3.0 - 2.0 * f);
 return mix(mix(hash(cell), hash(cell + vec2(1, 0)), u.x),
  mix(hash(cell + vec2(0, 1)), hash(cell + vec2(1)), u.x), u.y);
}

void fragment() {
 float phase = UV2.x;
 vec2 wood = UV + vec2(phase, phase * 0.13);
 float curl = noise_at(wood * vec2(2.1, 8.5));
 float streak = noise_at(vec2(wood.x * 5.0, wood.y * 106.0 + 1.7 * curl));
 float fiber = noise_at(wood * vec2(15.0, 470.0));
 float split = smoothstep(0.79, 0.94, noise_at(wood * vec2(2.8, 155.0)))
  * smoothstep(0.38, 0.70, curl);
 float mineral = noise_at(wood * vec2(7.0, 18.0));
 float grain = 0.24 * (streak - 0.5) + 0.12 * (fiber - 0.5) - 0.28 * split;
 if (UV2.y > 0.5) {
  vec2 rings = (UV + vec2(0.13, 0.09)) * vec2(1.0, 0.84);
  grain = 0.15 * sin(length(rings) * 193.0 + curl) + 0.06 * (fiber - 0.5);
 }
 vec3 weathered = mix(COLOR.rgb, COLOR.rgb * vec3(0.88, 0.99, 0.89), mineral);
 ALBEDO = weathered * (0.90 + 0.22 * mineral + grain);
 ROUGHNESS = 0.88 + 0.10 * streak;
 SPECULAR = 0.24;
}
