shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform sampler2D crown_leaves : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 crown_card_fade = vec2(2.2, 4.1);
varying vec3 crown_point;

void vertex() {
 crown_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
 vec4 spray = texture(crown_leaves, UV);
 float texel_span = dot(fwidth(UV), vec2(textureSize(crown_leaves, 0)));
 float distance_to_eye = distance(crown_point, CAMERA_POSITION_WORLD);
 if (distance_to_eye <= crown_card_fade.x) {
  discard;
 }
 ALBEDO = spray.rgb * COLOR.rgb;
 ROUGHNESS = 0.91;
 ALPHA = spray.a * smoothstep(crown_card_fade.x, crown_card_fade.y, distance_to_eye);
 ALPHA_SCISSOR_THRESHOLD = mix(0.35, 0.16, smoothstep(2.0, 8.0, texel_span));
}
