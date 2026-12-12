shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

varying vec3 mist_position;

void vertex() {
 mist_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float mist_hash(vec2 cell) {
 vec3 p = fract(vec3(cell.xyx) * 0.1031);
 p += dot(p, p.yzx + 33.33);
 return fract((p.x + p.y) * p.z);
}

float mist_noise(vec2 position) {
 vec2 cell = floor(position);
 vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(position));
 return mix(mix(mist_hash(cell), mist_hash(cell + vec2(1.0, 0.0)), f.x),
  mix(mist_hash(cell + vec2(0.0, 1.0)), mist_hash(cell + vec2(1.0)), f.x), f.y);
}

void fragment() {
 float edge = 1.0 - smoothstep(0.13, 1.0, length(UV * 2.0 - 1.0));
 vec2 drift = mist_position.xz * vec2(0.22, 0.50) + vec2(TIME * 0.079, TIME * -0.044);
 float wisps = smoothstep(0.33, 0.76, 0.68 * mist_noise(drift) + 0.32 * mist_noise(drift * 2.27));
 float above_water = smoothstep(0.0, 0.32, CAMERA_POSITION_WORLD.y - mist_position.y + 0.62);
 ALBEDO = vec3(0.73, 0.80, 0.81);
 ALPHA = edge * wisps * 0.23 * above_water;
}
