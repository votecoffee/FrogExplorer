shader_type spatial;
uniform bool tube_uv = false;
uniform float root_bark = 0.0;
instance uniform float trunk_height = 4.0;
varying vec3 birch_point;

void vertex() {
 birch_point = VERTEX;
}

float hash(vec2 p) {
 vec3 q = fract(vec3(p.xyx) * 0.1031);
 q += dot(q, q.yzx + 33.33);
 return fract((q.x + q.y) * q.z);
}

void fragment() {
 vec2 grain_uv = vec2(UV.x,tube_uv ? UV.y : birch_point.y * 0.42);
 vec2 grid = grain_uv * vec2(8.0, 37.0);
 vec2 cell = floor(grid);
 vec2 offset = fract(grid) - 0.5;
 float random_value = hash(cell);
 float pores = length((offset - vec2(0.18 * (random_value - 0.5), 0.19 * sin(cell.x * 8.0)))
  / vec2(0.25 + random_value * 0.23, 0.055 + random_value * random_value * 0.14));
 float gap = (1.0 - smoothstep(0.55, 1.0, pores)) * smoothstep(0.2, 0.5, random_value);
 float peel = sin(grain_uv.y * 94.0 + sin(grain_uv.x * TAU * 4.0) * 0.77);
 float flake = smoothstep(0.81, 0.98, peel) * (0.18 + 0.28 * hash(floor(grain_uv * vec2(17.0, 9.0))));
 float grain = hash(floor(grain_uv * vec2(177.0, 163.0)));
 vec3 parchment = mix(vec3(0.56, 0.54, 0.46), vec3(0.83, 0.82, 0.76), 0.54 + 0.13 * grain);
 float rise = birch_point.y + trunk_height * 0.5;
 float seam = sin(grain_uv.x * TAU * 11.0 + 0.5 * sin(grain_uv.y * 61.0));
 float gray_base = 1.0 - smoothstep(0.035, 0.43, rise + seam * 0.055);
 float old_bark = tube_uv ? root_bark : gray_base * 0.90;
 vec3 paper = mix(parchment, vec3(0.095, 0.075, 0.063), max(gap * 0.83, flake));
 vec3 basal = mix(vec3(0.18, 0.16, 0.13), vec3(0.35, 0.32, 0.27), smoothstep(-0.65, 0.74, seam));
 ALBEDO = mix(paper, basal * (0.84 + 0.20 * grain), old_bark);
 NORMAL_MAP = vec3(0.5 + gap * 0.029 + old_bark * seam * 0.16, 0.5 + flake * 0.23 - old_bark * 0.08, 1.0);
 NORMAL_MAP_DEPTH = 0.42;
 ROUGHNESS = mix(0.74, 0.94, max(gap, flake));
}
