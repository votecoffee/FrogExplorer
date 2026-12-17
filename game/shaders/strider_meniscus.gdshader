shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

void fragment() {
 vec2 center = UV * 2.0 - 1.0;
 float radius = length(center);
 float rim = smoothstep(0.63, 0.80, radius) * (1.0 - smoothstep(0.85, 0.99, radius));
 float depression = (1.0 - smoothstep(0.25, 0.72, radius)) * 0.15;
 ALBEDO = mix(vec3(0.11, 0.24, 0.24), vec3(0.58, 0.77, 0.76), rim);
 ALPHA = 0.53 * rim + depression;
}
