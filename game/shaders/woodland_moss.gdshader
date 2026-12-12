shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform sampler2D moss_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

float moss_hash(vec2 cell) {
 vec3 p = fract(vec3(cell.xyx) * 0.1031);
 p += dot(p, p.yzx + 33.33);
 return fract((p.x + p.y) * p.z);
}

float moss_noise(vec2 point) {
 vec2 cell = floor(point);
 vec2 f = fract(point);
 f = f * f * (3.0 - 2.0 * f);
 return mix(mix(moss_hash(cell), moss_hash(cell + vec2(1.0, 0.0)), f.x),
  mix(moss_hash(cell + vec2(0.0, 1.0)), moss_hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
 vec2 position = UV;
 float rim = UV2.x;
 float phase = UV2.y;
 float clumps = moss_noise(position * 44.0 + phase);
 float gaps = moss_noise(position * 92.0 - phase * 0.75);
 float fringe = rim + 0.30 * (clumps - 0.45) + 0.16 * (gaps - 0.50);
 float coverage = (1.0 - smoothstep(0.76, 1.02, fringe)) * (0.85 + 0.15 * clumps);
 vec3 scanned = texture(moss_texture, position * 2.7 + vec2(0.39, 0.23)).rgb;
 float tissue = dot(scanned, vec3(0.23, 0.62, 0.15));
 float near_detail = 1.0 - smoothstep(0.44, 1.38, length(fwidth(position * 92.0)));
 float ribs = (0.64 * clumps + 0.36 * gaps) * near_detail;
 vec3 shoots = COLOR.rgb * (0.55 + 0.32 * tissue + 0.31 * clumps + 0.24 * ribs);
 vec3 thatch = COLOR.rgb * vec3(0.63, 0.58, 0.40);
 ALBEDO = mix(shoots, thatch, 0.53 * smoothstep(0.63, 0.96, fringe));

 float relief = ribs * 0.010 + tissue * near_detail * 0.004;
 vec3 dx = dFdx(VERTEX);
 vec3 dz = dFdy(VERTEX);
 vec3 px = cross(dz, NORMAL);
 vec3 pz = cross(NORMAL, dx);
 float area = dot(dx, px);
 vec3 gradient = (px * dFdx(relief) + pz * dFdy(relief)) / max(abs(area), 0.000001);
 NORMAL = normalize(NORMAL - sign(area) * gradient);
 ALPHA = coverage;
 ALPHA_SCISSOR_THRESHOLD = 0.54;
 ROUGHNESS = 0.91;
 SPECULAR = 0.22;
}
