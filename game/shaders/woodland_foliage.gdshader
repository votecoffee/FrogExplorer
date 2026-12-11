shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform bool canopy = false;
uniform float wind_strength : hint_range(0.0, 0.25) = 0.14;
uniform sampler2D crown_leaves : source_color, filter_linear_mipmap, repeat_enable;

varying vec3 leaf_position;
varying vec3 leaf_normal;

void vertex() {
 vec3 world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 leaf_position = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
 leaf_normal = NORMAL;
 float gust = sin(dot(world_point.xz, vec2(0.24, 0.19)) - TIME * 1.15);
 float ripple = sin(dot(world_point, vec3(0.71, 0.83, -0.53)) - TIME * 2.37);
 float anchor = smoothstep(0.07, 1.02, VERTEX.y);
 float flutter = 0.0;
 if (canopy) {
  anchor = COLOR.a < 0.9 ? 0.54 : 0.89;
  flutter = 0.17 * sin(dot(world_point, vec3(1.9, 3.1, -2.4)) - TIME * 5.0);
 }
 vec3 breeze = wind_strength * anchor * vec3(0.61 * gust + 0.27 * ripple + flutter,
  (0.12 * gust + flutter) * 0.28, 0.42 * gust - 0.19 * ripple);
 // Convert from a common world breeze to each plant's rotated and scaled mesh.
 vec3 model_x = MODEL_MATRIX[0].xyz;
 vec3 model_y = MODEL_MATRIX[1].xyz;
 vec3 model_z = MODEL_MATRIX[2].xyz;
 VERTEX += vec3(dot(breeze, model_x) / max(0.0001, dot(model_x, model_x)),
  dot(breeze, model_y) / max(0.0001, dot(model_y, model_y)),
  dot(breeze, model_z) / max(0.0001, dot(model_z, model_z)));
}

void fragment() {
 vec3 tone = COLOR.rgb;
 float coverage = 1.0;
 if (canopy && COLOR.a < 0.9) {
  vec3 projection = max(abs(normalize(leaf_normal)) - 0.27, vec3(0.0));
  projection *= projection;
  projection /= max(dot(projection, vec3(1.0)), 0.0001);
  vec3 uvw = leaf_position * 0.83;
  vec4 leaf = texture(crown_leaves, uvw.zy) * projection.x
   + texture(crown_leaves, uvw.xz) * projection.y
   + texture(crown_leaves, uvw.xy) * projection.z;
  tone *= 0.68 + 0.62 * leaf.rgb;
  coverage = leaf.a;
 }
 ALBEDO = tone;
 ROUGHNESS = 0.85;
 SPECULAR = 0.22;
 BACKLIGHT = tone * 0.12;
 ALPHA = coverage;
 ALPHA_SCISSOR_THRESHOLD = 0.47;
}
