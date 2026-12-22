shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

float speckle(vec2 cell) {
 vec3 p = fract(vec3(cell.xyx) * 0.1031);
 p += dot(p, p.yzx + 33.33);
 return fract((p.x + p.y) * p.z);
}

varying flat float cap_tone;

void vertex() {
 cap_tone = speckle(vec2(float(INSTANCE_ID), 0.71));
}

void fragment() {
 vec3 color = COLOR.rgb;
 if (UV2.x > 2.5) {
  vec2 fibers = UV * vec2(1800.0, 1250.0);
  float visible_detail = 1.0 - smoothstep(0.25, 1.1, length(fwidth(fibers)));
  float angle = atan(UV.x, UV.y);
  float ray = 0.53 + 0.21 * sin(angle * 48.0 + 0.6 * cos(length(UV) * 255.0))
   + 0.13 * sin(angle * 99.0);
  float zonate = 0.5 + 0.5 * sin(length(UV) * 1100.0 + 1.3 * sin(angle * 8.9));
  float weave = speckle(floor(UV * vec2(379.0, 260.0)));
  color = mix(color, color * vec3(0.71, 0.80, 0.94), cap_tone * 0.71);
  color *= 0.92 + 0.18 * weave * (1.0 - smoothstep(0.4, 1.2, length(fwidth(UV * 379.0))));
  color *= 1.0 - visible_detail * (0.018 + zonate * 0.24 * ray + 0.075 * speckle(floor(fibers)));
 } else if (UV2.x > 0.5) {
  bool pores = UV2.x < 1.5;
  vec2 grid = UV * (pores ? 3820.0 : 1470.0);
  vec2 cell = floor(grid);
  float grain = speckle(cell);
  vec2 spot = fract(grid) - vec2(0.5) + (vec2(grain, speckle(cell + vec2(2.0, -3.0))) - 0.5) * 0.30;
  float width = max(length(fwidth(grid)), 0.06);
  float dot_mask = (1.0 - smoothstep(0.12, 0.26 + width * 0.26, length(spot)))
   * (1.0 - smoothstep(0.4, 1.15, width));
  color *= 1.0 - dot_mask * (pores ? 0.32 : 0.19);
 }
 ALBEDO = color;
 ROUGHNESS = 0.83;
 SPECULAR = 0.29;
}
