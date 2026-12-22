shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

void vertex() {
	float distance_to_eye = distance(CAMERA_POSITION_WORLD, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	// Widen subpixel needles at a distance while preserving the close silhouette.
	float coverage = 2.7 * smoothstep(1.7, 6.0, distance_to_eye)
		+ 1.8 * smoothstep(6.0, 16.0, distance_to_eye);
	VERTEX += CUSTOM0.xyz * coverage;
}

void fragment() {
	ALBEDO = COLOR.rgb * vec3(0.54, 0.59, 0.45);
	ROUGHNESS = 0.89;
	SPECULAR = 0.24;
}
