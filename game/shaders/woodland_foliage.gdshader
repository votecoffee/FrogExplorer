shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform bool canopy = false;
uniform bool attached_leaf = false;
uniform bool fade_close_atlas = false;
uniform float wind_strength : hint_range(0.0, 0.25) = 0.14;
uniform sampler2D crown_leaves : source_color, filter_linear_mipmap, repeat_disable;
varying float leaf_shimmer;
varying vec3 foliage_point;

void vertex() {
 vec3 world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 float gust = sin(dot(world_point.xz, vec2(0.24, 0.19)) - TIME * 1.15);
 float ripple = sin(dot(world_point, vec3(0.71, 0.83, -0.53)) - TIME * 2.37);
 float anchor = smoothstep(0.07, 1.02, VERTEX.y);
 float flutter = 0.0;
 leaf_shimmer = 0.0;
 if (canopy) {
  // UV2.x runs along the woody shoot. Keep the petiole end near the branch.
  anchor = 0.10 + 0.75 * UV2.x * UV2.x;
  flutter = 0.17 * sin(dot(world_point, vec3(1.9, 3.1, -2.4)) - TIME * 5.0);
  if (UV2.y < -2.5) {
   // The flattened petioles let cottonwood leaves twist rapidly in short gusts.
   float twist = sin(dot(world_point, vec3(5.2, 2.1, -4.7)) - TIME * 12.6);
   flutter += 0.28 * twist;
   leaf_shimmer = 0.11 * twist * (0.55 + 0.45 * gust);
  }
 } else if (attached_leaf) {
  // Here each UV2.y starts at a real petiole or needle base. Leave it fixed.
  float along = clamp(UV2.y, 0.0, 1.0);
  anchor = 0.36 * along * along * UV.x;
  flutter = 0.24 * sin(dot(world_point, vec3(6.1, 3.9, -5.5)) - TIME * 7.7);
 }
 vec3 breeze = wind_strength * anchor * vec3(0.61 * gust + 0.27 * ripple + flutter,
  (0.12 * gust + flutter) * 0.28, 0.42 * gust - 0.19 * ripple);
 foliage_point = world_point + breeze;
 // Convert from a common world breeze to each plant's rotated and scaled mesh.
 vec3 model_x = MODEL_MATRIX[0].xyz;
 vec3 model_y = MODEL_MATRIX[1].xyz;
 vec3 model_z = MODEL_MATRIX[2].xyz;
 VERTEX += vec3(dot(breeze, model_x) / max(0.0001, dot(model_x, model_x)),
  dot(breeze, model_y) / max(0.0001, dot(model_y, model_y)),
  dot(breeze, model_z) / max(0.0001, dot(model_z, model_z)));
}

void fragment() {
 vec3 tone = COLOR.rgb;
 float coverage = 1.0;
 float cutoff = 0.39;
 float leaf_detail = 0.0;
 if (canopy) {
  vec4 spray = texture(crown_leaves, UV);
  float tissue = smoothstep(0.39, 0.87, spray.r);
  tone *= mix(vec3(0.67, 0.72, 0.66), vec3(1.13, 1.15, 1.04), tissue);
  if (!FRONT_FACING) {
   tone = mix(tone, tone * vec3(1.14, 1.14, 1.21), 0.65);
  }
  tone *= 1.0 + leaf_shimmer;
  coverage = spray.a;
  if (fade_close_atlas) {
   // Near the lens, individual blades take the place of broad canopy cards.
   coverage *= smoothstep(0.54, 1.13, distance(foliage_point, CAMERA_POSITION_WORLD));
  }
  // Keep individual needles from disappearing as their mask becomes subpixel.
  float texel_span = dot(fwidth(UV), vec2(textureSize(crown_leaves, 0)));
  cutoff = mix(0.39, 0.15, smoothstep(2.0, 8.0, texel_span));
  leaf_detail = 0.64 + 0.17 * tissue;
 } else if (UV2.y <= -10.0) {
  // Jewelweed and mountain mint carry different pigments on their lower petals.
  bool mint_lip = UV2.y <= -12.0;
  float along = clamp((mint_lip ? -12.0 : -10.0) - UV2.y, 0.0, 1.0);
  vec2 patch = vec2(UV2.x, along) * (mint_lip ? vec2(3.0, 5.0) : vec2(7.0, 8.0));
  vec2 cell = floor(patch);
  float seed = fract(sin(dot(cell, vec2(52.83, 173.27))) * 10492.57);
  vec2 spot = vec2(0.5) + 0.32 * vec2(sin(seed * 21.4), sin(seed * 33.9));
  float radius = length((fract(patch) - spot) * vec2(1.12, 0.87));
  float blur = min(0.21, max(fwidth(radius), 0.019));
  float pigment = (1.0 - smoothstep(0.072 + 0.083 * seed, 0.092 + 0.083 * seed + blur, radius))
   * smoothstep(0.32, 0.66, seed) * (1.0 - smoothstep(0.57, 0.95, along));
  vec3 spot_color = mint_lip ? vec3(0.37, 0.23, 0.50) : vec3(0.53, 0.115, 0.048);
  tone = mix(tone, spot_color, pigment * 0.89);
  leaf_detail = 0.40;
 } else if (UV2.y <= -7.0) {
  // The tightly packed flowers and seeds give cattail spikes a matte, felted surface.
  vec2 grain_uv = vec2(fract(UV2.x) * 121.0, (-7.0 - UV2.y) * 272.0);
  float fleck = fract(sin(dot(floor(grain_uv), vec2(41.63, 289.1))) * 20431.57);
  float grain = sin(grain_uv.x * TAU + 2.1 * sin(grain_uv.y * 1.64)) * cos(grain_uv.y * 3.7);
  float near = 1.0 - smoothstep(0.29, 1.04, max(fwidth(grain_uv.x), fwidth(grain_uv.y)));
  tone *= 0.98 + 0.028 * sin(grain_uv.y * 0.48) + near * (0.22 * (fleck - 0.5) + 0.072 * grain);
 } else if (UV2.y <= -4.0) {
  // Blue flag falls have a white throat with a yellow guide and violet veins.
  float along = clamp(-4.0 - UV2.y, 0.0, 1.0);
  float spread = abs(2.0 * UV2.x - 1.0);
  float throat = smoothstep(0.09, 0.35, along) * (1.0 - smoothstep(0.51, 0.75, along))
   * (1.0 - smoothstep(0.60, 0.98, spread));
  float guide = smoothstep(0.16, 0.36, along) * (1.0 - smoothstep(0.51, 0.66, along))
   * (1.0 - smoothstep(0.13, 0.29, spread));
  float veins = spread * (6.4 + 2.85 * along) - 0.61 * sin(along * 3.0 + spread);
  float feather = fwidth(veins);
  float lines = (1.0 - smoothstep(0.055, 0.13 + 0.28 * feather, abs(fract(veins) - 0.5)))
   * (1.0 - smoothstep(0.36, 0.72, feather)) * smoothstep(0.13, 0.35, along);
  vec3 violet = tone;
  tone = mix(tone, vec3(0.91, 0.85, 0.93), throat * 0.94);
  tone = mix(tone, vec3(1.0, 0.74, 0.19), guide * 0.90);
  tone = mix(tone, violet * 0.56, lines * (0.20 + 0.54 * throat) * (1.0 - 0.70 * guide));
  leaf_detail = 0.47;
 } else if (UV2.y >= 0.0) {
  float signed_spread = UV2.x - 0.5;
  float spread = abs(signed_spread);
  float tip = clamp(UV2.y, 0.0, 1.0);
  float width = max(fwidth(UV2.x), 0.006);
  float rib = (1.0 - smoothstep(width, width * 2.1 + 0.013 * (1.0 - tip), spread))
   * (1.0 - smoothstep(0.08, 0.23, width));
  float veins = 6.2 * tip - 2.37 * pow(spread * 2.0, 0.67) + 0.15 * signed_spread;
  float vein_width = fwidth(veins);
  float bars = abs(fract(veins + 0.11 * sin(tip * 26.0)) - 0.5);
  float branches = (1.0 - smoothstep(0.013, 0.060 + min(0.11, vein_width), bars))
   * (1.0 - smoothstep(0.11, 0.36, vein_width)) * (1.0 - smoothstep(0.28, 0.5, spread));
  float tissue = sin(UV2.x * 28.0 + tip * 12.0) * cos(tip * 27.0 - UV2.x * 21.0);
  float fine_grain = sin(UV2.x * 157.0 + tip * 83.0) * cos(tip * 123.0 - UV2.x * 98.0);
  fine_grain *= 1.0 - smoothstep(0.012, 0.037, width);
  tone *= 0.98 + 0.06 * tip + 0.070 * tissue + 0.028 * fine_grain
   - 0.13 * smoothstep(0.31, 0.50, spread);
  tone *= mix(vec3(1.0), vec3(1.27, 1.22, 1.05), max(0.64 * rib, 0.36 * branches));
  if (attached_leaf && !FRONT_FACING) {
   tone *= vec3(1.15, 1.12, 1.22);
  }
  leaf_detail = 1.0;
 }
 ALBEDO = tone;
 ROUGHNESS = mix(0.88, 0.66, leaf_detail);
 SPECULAR = mix(0.20, 0.32, leaf_detail);
 BACKLIGHT = tone * mix(0.10, 0.25, leaf_detail);
 ALPHA = coverage;
 ALPHA_SCISSOR_THRESHOLD = cutoff;
}
