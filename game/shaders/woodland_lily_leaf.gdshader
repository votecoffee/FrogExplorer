shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

float lily_hash(vec2 cell) {
 vec3 p = fract(vec3(cell.xyx) * 0.1031);
 p += dot(p, p.yzx + 28.18);
 return fract((p.x + p.y) * p.z);
}

float lily_noise(vec2 p) {
 vec2 cell = floor(p);
 vec2 t = fract(p);
 t = t * t * (3.0 - 2.0 * t);
 return mix(mix(lily_hash(cell), lily_hash(cell + vec2(1.0, 0.0)), t.x),
  mix(lily_hash(cell + vec2(0.0, 1.0)), lily_hash(cell + vec2(1.0, 1.0)), t.x), t.y);
}

void fragment() {
 vec2 p = UV * 2.0 - 1.0;
 float radius = UV2.x;
 float azimuth = atan(p.y, p.x + 0.000001);
 float mottling = lily_noise(p * 6.0 + vec2(2.6, -1.3));
 float pigment = lily_noise(p * 23.0 + mottling);
 float contour = azimuth * 1.90986 + 0.075 * sin(radius * 8.0 + azimuth * 4.0);
 float vein_dist = abs(fract(contour + 0.5) - 0.5);
 float width = min(fwidth(vein_dist), 0.16);
 float vein_fade = smoothstep(0.037, 0.15, radius) * (1.0 - smoothstep(0.81, 0.98, radius));
 float main_veins = (1.0 - smoothstep(0.012, 0.051 + width, vein_dist)) * vein_fade;
 float branch = abs(vein_dist - (0.09 + 0.12 * cos(radius * 18.0 + azimuth * 3.0)));
 float faint_veins = (1.0 - smoothstep(0.008, 0.032 + width, branch))
  * vein_fade * smoothstep(0.28, 0.83, radius);
 float bruising = smoothstep(0.73, 0.92, pigment + 0.12 * mottling);
 float rim = smoothstep(0.954, 1.0, radius);
 vec3 upper = COLOR.rgb * (0.85 + 0.21 * mottling);
 upper = mix(upper, vec3(0.35, 0.39, 0.16), main_veins * 0.31 + faint_veins * 0.10);
 upper = mix(upper, vec3(0.35, 0.24, 0.105), bruising * 0.44 + rim * 0.19);
 vec3 lower = mix(vec3(0.23, 0.098, 0.12), vec3(0.36, 0.20, 0.095), mottling * 0.63 + main_veins * 0.31);
 ALBEDO = FRONT_FACING ? upper : lower;
 ROUGHNESS = FRONT_FACING ? 0.39 + 0.21 * pigment : 0.73;
 SPECULAR = 0.37;
}
