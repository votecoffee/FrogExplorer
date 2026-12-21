shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

float cell_hash(vec2 cell) {
 return fract(sin(dot(cell, vec2(127.1, 241.7))) * 43758.5453);
}

void fragment() {
 vec2 grid = vec2(UV.x * 22.0, UV.y * 32.0);
 vec2 cell = floor(grid);
 // Match the circumference seam so the distribution wraps around the stem.
 cell.x = mod(cell.x, 22.0);
 float seed = cell_hash(cell);
 vec2 local = fract(grid) - vec2(0.5, 0.31 + 0.34 * seed);
 float aperture = length(local / vec2(0.23 + 0.18 * seed, 0.051 + 0.027 * seed));
 float lenticel = (1.0 - smoothstep(0.56, 1.14, aperture)) * step(0.47, seed);
 float rim = (1.0 - smoothstep(0.91, 1.59, aperture)) * step(0.47, seed) - lenticel;
 // Fine stems carry their own reddish color and stay smooth at this scale.
 float trunk = smoothstep(0.019, 0.037, UV2.x);
 float waviness = sin(UV.x * TAU * 7.0 + sin(UV.y * 8.0) * 0.21);
 float tint = 1.0 + waviness * 0.052 + sin(UV.y * 29.0 + seed) * 0.018;
 ALBEDO = COLOR.rgb * (tint - 0.38 * trunk * lenticel + 0.14 * trunk * rim);
 ROUGHNESS = 0.82 - 0.09 * trunk + 0.12 * trunk * lenticel;
 SPECULAR = 0.28;
}
