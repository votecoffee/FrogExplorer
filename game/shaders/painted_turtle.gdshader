shader_type spatial;

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D scales : hint_normal, filter_linear_mipmap_anisotropic;

// Measurements below are millimetres in the fitted mesh's bind pose.
// Widen the feather at distance so fine lines don't flash while swimming.
float stroke(float distance_to_line, float width) {
 float aa = max(0.32, 0.55 * fwidth(distance_to_line));
 return 1.0 - smoothstep(width - aa, width + aa, abs(distance_to_line));
}

float freckle(vec2 at) {
 vec3 h = fract(at.xyx * vec3(0.1031, 0.1030, 0.0973));
 h += dot(h, h.yzx + 33.33);
 return fract((h.x + h.y) * h.z);
}

// Offset rows of small, irregular scales. In the distance they merge
// into the pigment instead of producing a grid on the moving feet.
float pebbles(vec2 uv, float wear) {
 uv += vec2(0.17, 0.11) * sin(uv.yx * vec2(0.87, 1.34)) + 0.11 * wear;
 uv.x += 0.5 * mod(floor(uv.y), 2.0);
 vec2 cell = fract(uv) - 0.5;
 float shade = freckle(floor(uv));
 float edge = smoothstep(0.33, 0.57, length(cell) + 0.09 * shade);
 return 0.56 * shade - 0.14 - edge * 0.54;
}

vec3 face(vec3 p, vec3 charcoal, vec3 red, float grain) {
 // Follow the changing cross-section from throat to the upturned beak.
 float f = -p.z;
 float center = 48.0 + 18.0 * smoothstep(142.0, 200.0, f) + 11.0 * smoothstep(204.0, 238.0, f);
 float side = atan(p.y - center, max(0.01, p.x)) * 27.0;
 float wave = 0.73 * sin(f * 0.23) + 0.43 * sin(f * 0.41) + grain;
 // Across the beak, fade to height contours before the two sides meet.
 float nose = smoothstep(221.0, 236.0, f);
 float temple = mix(side, (p.y - 74.0) * 2.55, nose) + wave;
 float to_eye = smoothstep(185.0, 216.0, f);
 float cheek = temple + 10.0 - 13.0 * to_eye;
 float nape = 1.0 - smoothstep(175.0, 195.0, f + wave * 2.1);
 vec3 ivory = vec3(0.98, 0.89, 0.56);
 vec3 straw = vec3(0.95, 0.79, 0.31);
 // A short dash behind each eye and a separate oval on either side of the crown.
 float dash = length(vec2((f - 201.0) * 0.23, temple - 11.8 + 0.18 * (f - 201.0)));
 float spot = length(vec2((f - 181.0) * 0.59, temple - 24.5 - 0.17 * (f - 181.0)));
 vec3 tone = mix(charcoal, straw, max(stroke(dash, 1.55), stroke(spot, 4.18)));
 float taper = 1.0 - smoothstep(209.0, 215.0, f);
 float jaw = stroke(cheek, 1.85 + 0.93 * sin(0.19 * f)) * taper;
 float neck = stroke(temple - 3.8 + 0.08 * (f - 175.0), 1.48) * (1.0 - smoothstep(187.0, 199.0, f));
 neck = max(neck, stroke(temple - 14.2, 1.13) * (1.0 - smoothstep(169.0, 183.0, f)));
 float lower = stroke(cheek + 8.3 + 1.7 * sin(0.13 * f), 1.07 + 0.31 * cos(f * 0.32));
 float throat = stroke(cheek + 15.6 - 0.055 * (f - 180.0), 0.90);
 float mouth = stroke(cheek + 5.6 - 0.13 * (f - 209.0), 0.77) * smoothstep(208.0, 214.0, f);
 tone = mix(tone, mix(ivory, red, nape), max(max(jaw, neck), max(lower, throat)));
 float chin = stroke(temple + 32.0 + 1.3 * sin(f * 0.18), 1.21) * smoothstep(160.0, 195.0, f);
 tone = mix(tone, ivory, max(mouth, chin));
 float filament = stroke(temple - 7.4 - 0.04 * (f - 190.0), 0.51);
 tone = mix(tone, straw, filament * taper * 0.68);
 float brow = stroke(temple - 13.0, 1.0) * smoothstep(218.0, 227.0, f);
 tone = mix(tone, straw, brow * (1.0 - nose));
 float nostril = length((p.xy - vec2(4.3, 80.8)) * vec2(1.0, 1.39));
 return mix(tone, vec3(0.028), stroke(nostril, 1.46) * nose);
}

// Five vertebral plates interlock with four pairs of costals. Offset the
// cross seams by half a plate and follow the ridges of the original shell.
float shell_lines(vec3 p, float wear) {
 float z = p.z + 0.85 * wear + 0.48 * sin(0.21 * p.x);
 float course = (z + 100.0) / 55.0 - 0.16 * smoothstep(-35.0, 83.0, z);
 float split = abs(fract(course) - 0.5);
 float border = 32.5 + 14.0 * (1.0 - 2.0 * split);
 border += 1.7 * sin(0.058 * z) + 0.86 * wear;
 float x = p.x - border;
 float arc = 0.0014 * min(x, 0.0) * min(x, 0.0);
 float middle = abs(fract(course + 0.5 + arc / 58.9) - 0.5) * 58.9;
 float outer = abs(fract(course - 0.0045 * x * (1.0 - smoothstep(-69.0, 13.0, z))) - 0.5) * 58.9;
 float lines = min(abs(x), mix(middle, outer, smoothstep(-0.65, 0.65, x)));
 float end = 1.0 - smoothstep(97.0, 128.0, abs(z + 9.0));
 float growth = sin(1.88 * lines + wear * 2.6) * (1.0 - smoothstep(0.32, 1.22, fwidth(lines)));
 return (0.35 * stroke(lines, 0.76) + 0.07 * stroke(lines, 1.85) + 0.038 * growth) * end;
}

vec3 carapace(vec3 p, vec3 base, vec3 red, float grain) {
 // Twelve marginal scutes on each side. The rim climbs at the shoulders.
 float angle = atan(p.z + 17.0, max(0.01, p.x * 1.30));
 float along = 3.81972 * angle + 0.051 * sin(angle * 13.0);
 float vary = sin(floor(along) * 7.7 + 2.8);
 float rim = 37.9 + 11.1 * smoothstep(17.0, 145.0, -p.z);
 float h = p.y - rim;
 // The back scutes fall below the crown. Keep the red flecks clear
 // of the central plates and away from the plastron.
 float outside = smoothstep(0.68, 0.84, length(vec2(p.x / 128.0, (p.z + 16.0) / 174.0)));
 float broad = outside * smoothstep(-9.0, -2.0, h) * (1.0 - smoothstep(9.0, 22.0, h));
 float panel = (fract(along) - 0.5) * 36.0;
 float mark = panel - 0.15 * h + 2.6 * vary + grain + 0.43 * sin(h * 0.43 + vary);
 vec3 ink = vec3(0.079, 0.076, 0.087);
 vec3 upper = mix(base, vec3(0.56, 0.38, 0.24), shell_lines(p, grain) * smoothstep(11.5, 21.0, h));
 vec3 tone = mix(upper, ink, broad * 0.76);
 // Red wedges on the lower edge, with broken curved strokes on the upper lip.
 float tip = 4.7 + 2.1 * vary;
 float wedge = stroke(mark, 2.3 + 2.3 * smoothstep(-4.0, 7.5, -h));
 wedge *= 1.0 - smoothstep(tip - 1.6, tip, h + 0.26 * abs(mark));
 wedge *= smoothstep(-16.0, -9.5, h);
 float loop = length(vec2(mark * (0.65 + 0.12 * vary), h - 6.6 + 1.1 * sin(panel * 0.42 + vary)));
 float trace = stroke(loop - 6.1, 0.78 + 0.25 * vary) * smoothstep(2.6, 5.5, h + 1.9 * vary);
 trace *= smoothstep(-5.0, 3.0, mark * vary + 2.3 * sin(along * 25.0));
 tone = mix(tone, red, outside * max(wedge, 0.60 * trace) * (0.88 + 0.11 * vary));
 float seams = max(stroke(18.0 - abs(panel), 0.62), stroke(h - 15.0 - 1.6 * sin(angle * 8.0), 0.56));
 return mix(tone, vec3(0.57, 0.37, 0.23), seams * broad * 0.46);
}

vec3 belly(vec3 p, float noise) {
 // Warm plastron with a faded central, bilaterally lobed figure.
 float width = 39.0 + 5.0 * cos(0.11 * p.z) - 0.14 * abs(p.z);
 float figure = length(vec2(p.x / max(1.0, width), (p.z - 5.0) / 79.0)) + 0.18 * noise + 0.045 * sin(p.z * 0.64 + p.x * 0.18);
 float blotch = (1.0 - smoothstep(0.74, 1.15, figure)) * smoothstep(-3.0, 29.0, p.x);
 vec3 tone = mix(vec3(0.93, 0.68, 0.37), vec3(0.31, 0.27, 0.20), blotch * 0.73);
 float cross_line = abs(fract((p.z + 0.002 * p.x * p.x) / 49.0 + 0.46) - 0.5) * 49.0;
 return tone * (1.0 - 0.35 * stroke(min(p.x, cross_line), 0.62));
}

void fragment() {
 vec3 p = vec3(abs(UV2.x), COLOR.r * 0.10, UV2.y) * 1000.0;
 float leg = COLOR.g;
 float neck = COLOR.b;
 vec3 original = texture(pigment, UV).rgb;
 vec3 normal = texture(scales, UV).rgb;
 if (!OUTPUT_IS_SRGB) {
  original = pow(original, vec3(1.0 / 2.2));
 }
 float grain = (normal.g - 0.5) * 2.0;
 float fine = 1.0 - smoothstep(0.55, 1.65, length(fwidth(p)));
 float fleck = (freckle(floor(UV * 950.0)) - 0.5) * fine;
 float wear = grain + 0.41 * fleck;
 float mottling = sin(0.32 * p.x + sin(0.29 * p.z)) * sin(0.41 * p.z + 0.18 * p.y);
 wear += 0.15 * mottling + 0.15 * sin(2.6 * mottling + 0.54 * p.x);
 vec3 charcoal = vec3(0.106, 0.118, 0.136) + 0.102 * original;
 vec3 red = vec3(0.83, 0.20, 0.105);
 float value = dot(original, vec3(0.27, 0.59, 0.14));
 vec3 upper = vec3(0.194, 0.187, 0.147) + (value - 0.24) * 0.67;
 upper = max(upper, vec3(0.055));
 vec3 tone = carapace(p, upper, red, wear);
 float underside = 1.0 - smoothstep(20.0, 26.0, p.y);
 tone = mix(tone, belly(p, wear), underside);
 float rear = step(0.0, p.z);
 // The upper arms turn inside the rim. They carry little bone weight,
 // but the shell seams must stop at the skin even when the foot extends.
 float shoulder = smoothstep(76.0, 111.0, abs(p.z)) * smoothstep(62.0, 90.0, p.x);
 float cutoff = mix(36.5, 27.0, rear);
 leg = max(leg, shoulder * (1.0 - smoothstep(cutoff - 4.0, cutoff + 3.0, p.y)));
 float path = p.x - mix(0.53, 0.48, rear) * abs(p.z) - mix(38.0, 42.0, rear);
 path += 2.2 * sin(p.z * 0.105) + 1.5 * wear;
 float bars = max(stroke(path, 2.08), stroke(path + 13.3 + 0.13 * p.y, 1.23));
 float foot_grain = pebbles(vec2(p.x + 0.72 * p.y, p.z - 0.53 * p.y) / 3.65, wear);
 float scales_on_foot = smoothstep(0.21, 0.54, foot_grain + wear * 0.22) * fine;
 vec3 limb = mix(charcoal, red, max(bars, 0.43 * scales_on_foot) * smoothstep(1.6, 6.8, p.y));
 limb *= 1.0 + 0.61 * foot_grain * fine;
 tone = mix(tone, limb, smoothstep(0.03, 0.50, leg));
 tone = mix(tone, face(p, charcoal, red, wear), smoothstep(0.03, 0.50, neck));
 float face_grain = pebbles(vec2(p.x + 1.15 * p.y, p.z + 0.23 * p.y) / 2.18, wear);
 tone *= 1.0 + 0.23 * wear + 0.32 * neck * fine * face_grain;
 ALBEDO = OUTPUT_IS_SRGB ? tone : pow(max(tone, vec3(0.0)), vec3(2.2));
 NORMAL_MAP = normal;
 NORMAL_MAP_DEPTH = 0.71;
 ROUGHNESS = mix(0.52 + 0.10 * grain, 0.65, max(leg, neck));
 SPECULAR = 0.28;
}
