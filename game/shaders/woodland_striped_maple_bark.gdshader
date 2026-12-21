shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

float stripe_hash(float n) {
 return fract(sin(n * 95.713 + 14.92) * 43758.5453);
}

void fragment() {
 float trunk = smoothstep(0.004, 0.032, UV2.x);
 float height = UV.y;
 float bend = 0.21 * sin(height * 3.2 + UV.x * TAU * 4.0);
 bend += 0.084 * sin(height * 12.9 - UV.x * TAU * 5.0);
 float lane = UV.x * 17.0 + bend;
 float id = mod(floor(lane), 17.0);
 float seed = stripe_hash(id);
 float slow = sin(height * (2.2 + 3.9 * seed) + seed * 13.0);
 float waviness = sin(height * (8.0 + seed * 5.2) + seed * 17.0);
 float center = 0.29 + 0.35 * seed + 0.073 * slow + 0.018 * waviness;
 float width = max(0.008, 0.024 + 0.066 * seed + 0.043 * slow + 0.011 * waviness);
 float gap = abs(fract(lane) - center);
 float antialias = min(fwidth(lane), 0.19);
 float stripe = 1.0 - smoothstep(width * 0.58, width + antialias, gap);
 float broken = smoothstep(0.03, 0.63, slow + 0.29 * waviness);
 float narrow = 1.0 - smoothstep(0.012, 0.031 + antialias, abs(fract(lane) - center + width * 1.7));
 stripe = max(stripe * (0.41 + 0.59 * broken), narrow * 0.29 * seed);

 // Faint crosswise scars and fine mottling interrupt the stripe edges.
 float scar = smoothstep(0.963, 0.998, sin(height * (24.0 + 7.0 * seed) + 15.0 * seed));
 float weather = 0.5 + 0.5 * sin(height * 31.0 + sin(UV.x * TAU * 17.0) * 2.0);
 float grain = sin(height * 261.0 + UV.x * TAU * 29.0) * sin(UV.x * TAU * 73.0 + height * 77.0);
 grain *= 1.0 - smoothstep(0.001, 0.011, fwidth(UV.x));
 stripe *= (1.0 - 0.48 * scar) * trunk;
 vec3 green = COLOR.rgb * (0.85 + 0.14 * seed + 0.058 * weather + 0.031 * grain);
 vec3 olive = green * vec3(1.25, 1.04, 0.87);
 green = mix(green, olive, 0.24 * weather + 0.19 * smoothstep(0.055, 0.090, UV2.x));
 vec3 pale = green * 0.64 + vec3(0.29, 0.30, 0.25);
 ALBEDO = mix(green, pale, stripe * (0.73 + seed * 0.16)) * (1.0 - scar * 0.07 * trunk);
 ROUGHNESS = 0.76 + 0.044 * weather + 0.043 * stripe;
 SPECULAR = 0.24;
}
