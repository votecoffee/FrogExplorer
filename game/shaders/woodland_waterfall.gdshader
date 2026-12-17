shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;

float fleck(vec2 point) {
 vec2 cell = floor(point);
 vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(point));
 vec4 seed = dot(cell, vec2(71.72, 39.39)) + vec4(0.0, 71.72, 39.39, 111.11);
 vec4 corners = fract(sin(seed) * 16824.77);
 return mix(mix(corners.x, corners.y, t.x), mix(corners.z, corners.w, t.x), t.y);
}

void fragment() {
 float fall = clamp(UV.y, 0.0, 1.0);
 float travel = pow(fall + 0.035, 0.62) - 0.60 * TIME;
 float shear = fleck(vec2(UV.x * 6.4, travel * 6.1));
 float x = UV.x + (shear - 0.5) * (0.024 + 0.051 * fall);
 float bands = fleck(vec2(x * 23.3, travel * 3.9));
 float threads = fleck(vec2(x * 72.9, travel * 15.2 + bands));
 float droplets = fleck(vec2(x * 146.5, travel * 41.8));
 float aeration = smoothstep(0.02, 0.84, fall);
 float ribbons = smoothstep(0.22, 0.76, 0.55 * bands + 0.30 * threads + 0.15 * droplets);
 float breakup = (shear - 0.5) * 0.17 + (threads - 0.5) * 0.081;
 float edge = 1.0 - smoothstep(0.69, 1.0, abs(x) + breakup * (0.32 + aeration));
 float spray = 1.0 - 0.49 * smoothstep(0.90, 1.0, fall);
 ALBEDO = mix(vec3(0.24, 0.34, 0.38), vec3(0.88, 0.92, 0.93), 0.18 + 0.52 * ribbons + 0.26 * aeration);
 EMISSION = vec3(0.06, 0.068, 0.072) * (0.40 + 0.60 * ribbons);
 ROUGHNESS = 0.37 + 0.35 * aeration;
 SPECULAR = 0.32;
 ALPHA = edge * spray * (0.70 + 0.25 * ribbons + 0.05 * aeration);
}
