shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;

float stroke(float gap, float width) {
 return 1.0 - smoothstep(width, width + max(0.0001, fwidth(gap)), abs(gap));
}

void fragment() {
 float span = UV.x;
 float chord = UV.y;
 float bent = chord - 0.09 * sin(span * PI) + 0.18 * span;
 float main_veins = stroke(bent - 0.32, 0.015) + stroke(bent - 0.50, 0.010) +
  stroke(bent - 0.67, 0.011) + stroke(bent - 0.84, 0.010);
 vec2 cells = vec2(span * 16.0, chord * 6.0);
 float cross_veins = stroke(fract(cells.x + 0.40 * sin(cells.y * 2.9)) - 0.5, 0.025);
 float stigma = stroke(span - 0.83, 0.036) * stroke(chord - 0.22, 0.07);
 float grain = min(1.0, main_veins + 0.39 * cross_veins);
 float edge_flash = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
 ALBEDO = mix(vec3(0.37, 0.48, 0.43), vec3(0.12, 0.14, 0.10), min(1.0, 0.58 * grain + stigma));
 ROUGHNESS = 0.39;
 SPECULAR = 0.32;
 ALPHA = clamp(0.115 + 0.44 * grain + 0.54 * stigma + 0.14 * edge_flash, 0.0, 0.90);
}
