shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D bark_photo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

vec2 mirror_bark(vec2 uv) {
	return vec2(1.0) - abs(fract(uv * 0.5) * 2.0 - 1.0);
}

void fragment() {
	float height = UV.y;
	float girth = max(0.0, UV2.x);
	float scaly = smoothstep(0.012, 0.074, girth);
	float turn = TAU * UV.x;
	float skew = 0.031 * sin(3.0 * turn + 4.2 * height) + 0.02 * sin(6.0 * turn - 6.7 * height);
	vec2 drift = vec2(skew, 0.037 * sin(4.0 * turn + 3.9 * height));
	// Sample the clean bark below the needle tufts in the guide photograph.
	vec2 first = vec2(0.083, 0.578) + mirror_bark(UV * vec2(4.0, 5.4) + drift) * vec2(0.48, 0.383);
	vec2 second = vec2(0.147, 0.609) + mirror_bark(UV * vec2(4.0, 5.1) - drift.yx + vec2(0.72, 0.39))
		* vec2(0.47, 0.363);
	vec3 grain = texture(bark_photo, first).rgb;
	vec3 overlay = texture(bark_photo, second).rgb;
	float weather = smoothstep(0.0, 1.0, 0.5 + 0.5 * sin(2.0 * turn - 6.8 * height + 3.7 * skew));
	grain = mix(grain, overlay, 0.14 + 0.24 * weather);
	vec3 bark = grain * vec3(0.63, 0.59, 0.54);
	vec3 twig = COLOR.rgb * (0.43 + 0.073 * weather) * vec3(0.93, 0.87, 0.78);
	ALBEDO = mix(twig, bark, scaly);
	ROUGHNESS = mix(0.75, 0.91 - 0.05 * grain.r, scaly);
	SPECULAR = 0.23;
}
