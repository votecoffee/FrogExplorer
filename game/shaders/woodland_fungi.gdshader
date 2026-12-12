shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

float speckle(vec2 cell) {
 vec3 p = fract(vec3(cell.xyx) * 0.1031);
 p += dot(p, p.yzx + 33.33);
 return fract((p.x + p.y) * p.z);
}

void fragment() {
 vec3 color = COLOR.rgb;
 if (UV2.x > 2.5) {
  vec2 fibers = UV * vec2(1800.0, 1250.0);
  float visible_detail = 1.0 - smoothstep(0.25, 1.1, length(fwidth(fibers)));
  color *= 1.0 - visible_detail * (0.03 + 0.12 * speckle(floor(fibers)));
 } else if (UV2.x > 0.5) {
  bool pores = UV2.x < 1.5;
  vec2 grid = UV * 1470.0;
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
