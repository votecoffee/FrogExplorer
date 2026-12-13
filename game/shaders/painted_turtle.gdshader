shader_type spatial;

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D scales : hint_normal, filter_linear_mipmap_anisotropic;

void fragment() {
 // UV2 and COLOR carry bind coordinates so the lines follow the moving skin.
 vec2 p = vec2(abs(UV2.x), UV2.y);
 float height = COLOR.r * 0.1;
 float leg = COLOR.g;
 float neck = COLOR.b;
 vec3 tone = texture(pigment, UV).rgb;
 float warm = smoothstep(0.025, 0.16, tone.r - tone.g);
 float yellow = smoothstep(0.016, 0.14, tone.g - tone.b);
 float shell = (1.0 - max(leg, neck)) * smoothstep(0.020, 0.037, height);
 float grain = texture(scales, UV).g - 0.5;
 vec3 olive = vec3(dot(tone, vec3(0.32, 0.59, 0.09))) * vec3(0.69, 0.79, 0.56);
 tone = mix(tone, olive, shell * (0.20 + 0.55 * warm));
 // Paired, broken reddish loops on the marginal scutes below the lip.
 float around = atan(p.y + 0.017, p.x * 1.30);
 float panel = around * 3.83 + 0.07 * sin(around * 13.0);
 float radius = length(vec2(p.x / 0.127, (p.y + 0.017) / 0.175));
 float band = smoothstep(0.83, 0.97, radius) * (1.0 - max(neck, leg));
 float offset = height - 0.036 - 0.006 * smoothstep(0.04, 0.145, -p.y);
 vec2 cell = vec2(fract(panel) - 0.5, offset * 36.0);
 float variation = sin(5.9 * floor(panel) + 1.3);
 cell.x += 0.21 * cell.y + 0.04 * variation;
 cell.y += 0.13 + 0.067 * sin(panel * 9.4);
 float loop = length(cell * vec2(1.07 + variation * 0.18, 1.43)) + grain * 0.18;
 float mark = smoothstep(0.17, 0.25, loop) * (1.0 - smoothstep(0.31, 0.39, loop));
 vec3 red = vec3(0.50, 0.063, 0.024) * (0.91 + grain);
 float break_up = smoothstep(-0.16, 0.11, cell.y + 0.10 * variation);
 tone = mix(tone, red, band * mark * break_up * (0.64 + 0.14 * variation));
 // Narrow lines run along the forearm and shin, fading before the claws.
 float stripe = p.x - (p.y < 0.0 ? 0.53 : 0.48) * abs(p.y) - 0.035;
 stripe += 0.0028 * sin(p.y * 105.0) + grain * 0.003;
 float skin = leg * smoothstep(0.005, 0.020, height);
 tone = mix(tone, red, 0.91 * skin * (1.0 - smoothstep(0.002, 0.004, abs(stripe))));
 tone = mix(tone, vec3(0.61, 0.41, 0.093), 0.72 * skin *
  (1.0 - smoothstep(0.001, 0.003, abs(stripe + 0.010))));
 tone = mix(tone, vec3(0.84, 0.65, 0.17), neck * yellow * 0.43);
 ALBEDO = tone;
 NORMAL_MAP = texture(scales, UV).rgb;
 NORMAL_MAP_DEPTH = 0.63;
 ROUGHNESS = mix(0.64, 0.43 + 0.08 * grain, shell);
 SPECULAR = 0.35;
}
