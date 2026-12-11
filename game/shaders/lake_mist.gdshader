shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

varying vec3 mist_position;

void vertex() {
 mist_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
 float edge = 1.0 - smoothstep(0.29, 1.0, length(UV * 2.0 - 1.0));
 vec2 drift = mist_position.xz + vec2(TIME * 0.33, TIME * -0.12);
 float wisps = 0.64 + 0.24 * sin(dot(drift, vec2(0.32, 0.64)))
  + 0.12 * cos(dot(drift, vec2(0.17, -0.82)));
 ALBEDO = vec3(0.76, 0.85, 0.81);
 float above_water = smoothstep(0.0, 0.30, CAMERA_POSITION_WORLD.y - mist_position.y + 0.65);
 ALPHA = edge * wisps * 0.35 * above_water;
}
