shader_type spatial;

float hash(vec2 p) {
 vec3 q = fract(vec3(p.xyx) * 0.1031);
 q += dot(q, q.yzx + 33.33);
 return fract((q.x + q.y) * q.z);
}

void fragment() {
 vec2 grid = UV * vec2(8.0, 37.0);
 vec2 cell = floor(grid);
 vec2 offset = fract(grid) - 0.5;
 float random_value = hash(cell);
 float pores = length((offset - vec2(0.18 * (random_value - 0.5), 0.19 * sin(cell.x * 8.0)))
  / vec2(0.25 + random_value * 0.23, 0.055 + random_value * random_value * 0.14));
 float gap = (1.0 - smoothstep(0.55, 1.0, pores)) * smoothstep(0.2, 0.5, random_value);
 float peel = sin(UV.y * 94.0 + sin(UV.x * TAU * 4.0) * 0.77);
 float flake = smoothstep(0.81, 0.98, peel) * (0.18 + 0.28 * hash(floor(UV * vec2(17.0, 9.0))));
 float grain = hash(floor(UV * vec2(177.0, 163.0)));
 vec3 parchment = mix(vec3(0.56, 0.54, 0.46), vec3(0.83, 0.82, 0.76), 0.54 + 0.13 * grain);
 ALBEDO = mix(parchment, vec3(0.095, 0.075, 0.063), max(gap * 0.83, flake));
 ROUGHNESS = 0.84;
}
