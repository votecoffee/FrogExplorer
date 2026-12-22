shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

varying vec3 wet_position;

float organic_hash(vec2 cell) {
 vec3 p = fract(vec3(cell.xyx) * 0.1031);
 p += dot(p, p.yzx + 33.33);
 return fract((p.x + p.y) * p.z);
}

float organic_noise(vec2 point) {
 vec2 cell = floor(point);
 vec2 f = fract(point);
 f = f * f * (3.0 - 2.0 * f);
 return mix(mix(organic_hash(cell), organic_hash(cell + vec2(1.0, 0.0)), f.x),
  mix(organic_hash(cell + vec2(0.0, 1.0)), organic_hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
 wet_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
 vec2 position = vec2(wet_position.x + 0.51 * wet_position.z, wet_position.y + 0.37 * wet_position.z);
 float clumps = organic_noise(position * vec2(18.0, 24.0));
 vec2 fibre_position = position * vec2(31.0, 141.0) + vec2(2.4, 0.83) * clumps;
 float in_focus = 1.0 - smoothstep(0.56, 1.45, length(fwidth(fibre_position)));
 float fibres = (organic_noise(fibre_position) - 0.5) * in_focus;
 ALBEDO = pow(COLOR.rgb, vec3(1.60)) * (0.64 + 0.58 * clumps + 0.34 * fibres);
 float relief = 0.0011 * clumps + 0.00062 * fibres;
 vec3 dx = dFdx(VERTEX);
 vec3 dy = dFdy(VERTEX);
 vec3 rx = cross(dy, NORMAL);
 vec3 ry = cross(NORMAL, dx);
 float area = dot(dx, rx);
 vec3 slope = (rx * dFdx(relief) + ry * dFdy(relief)) / max(abs(area), 0.000001);
 NORMAL = normalize(NORMAL - sign(area) * slope);
 ROUGHNESS = 0.92 - 0.09 * clumps;
 SPECULAR = 0.23;
}
