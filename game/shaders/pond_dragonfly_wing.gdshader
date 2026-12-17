shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;

float stroke(float gap, float width) {
 return 1.0 - smoothstep(width, width + max(0.0001, fwidth(gap)), abs(gap));
}

void fragment() {
 float span = UV.x;
 float chord = UV.y;
 float fan = mix(0.15, 1.0, smoothstep(0.02,0.45,span));
 float ribs = (chord - 0.24) / fan - 0.084*sin(span*PI) + 0.085*span;
 float longitudinal = stroke(ribs - 0.02, 0.011) + stroke(ribs - 0.19, 0.009)
  + stroke(ribs - 0.37, 0.008) + stroke(ribs - 0.56, 0.008);
 float cascade = span*17.0 + 0.24*sin(chord*26.0) + 0.58*chord*chord;
 float cross_links = stroke(fract(cascade)-0.5,0.022);
 float vein = min(1.0, longitudinal + 0.38*cross_links*smoothstep(0.07,0.27,span));
 float stigma = stroke(span - 0.83,0.039) * stroke(chord - 0.21,0.038);
 float grazing = pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),1.9);
 float gleam = 0.04*sin(span*17.7+chord*6.7);
 vec3 clear_coat = mix(vec3(0.43,0.52,0.47),vec3(0.53,0.66,0.65),grazing)+gleam;
 ALBEDO = mix(clear_coat,vec3(0.124,0.115,0.083),min(1.0,0.66*vein+stigma));
 ROUGHNESS = 0.42;
 SPECULAR = 0.36;
 ALPHA = clamp(0.095 + 0.46*vein + 0.60*stigma + 0.16*grazing,0.0,0.90);
}
