shader_type spatial;

uniform int surface_type = 0;
uniform bool chipmunk_stripes = false;
uniform bool chipmunk_face = false;
uniform bool salamander_spots = false;
uniform float pattern_scale = 1.0;
uniform vec4 breast_tint : source_color = vec4(0.0);
uniform bool feather_bars = false;
uniform float feather_bar_strength = 1.0;
uniform bool mallard_collar = false;
uniform bool goose_chinstrap = false;
uniform bool perch_bars = false;
uniform bool shiner_line = false;

float hair_hash(vec2 cell) {
 vec3 p = fract(vec3(cell.xyx) * 0.1031);
 p += dot(p, p.yzx + 33.33);
 return fract((p.x + p.y) * p.z);
}

float fur_grain(vec2 p) {
 vec2 cell = floor(p);
 vec2 blend = smoothstep(0.0, 1.0, fract(p));
 return mix(mix(hair_hash(cell), hair_hash(cell + vec2(1.0, 0.0)), blend.x),
  mix(hair_hash(cell + vec2(0.0, 1.0)), hair_hash(cell + vec2(1.0, 1.0)), blend.x), blend.y);
}

void fragment() {
 vec3 tone = COLOR.rgb;
 float roughness = 0.86;
 float specular = 0.26;
 if (chipmunk_stripes) {
  float back = abs(fract(UV.x + 0.5) - 0.5);
  float straight = back + 0.015 * sin(UV.y * 11.0) + 0.013 * sin(UV.y * 5.0);
  float black_stripe = min(abs(straight), min(abs(straight - 0.103), abs(straight - 0.202)));
  float pale_stripe = min(abs(straight - 0.054), abs(straight - 0.151));
  float length_mask = smoothstep(0.13, 0.24, UV.y) * (1.0 - smoothstep(0.81, 0.95, UV.y));
  float line = (1.0 - smoothstep(0.012, 0.025, black_stripe)) * length_mask;
  float cream = (1.0 - smoothstep(0.012, 0.024, pale_stripe)) * length_mask;
  tone = mix(tone, vec3(0.12, 0.082, 0.063), line * 0.86);
  tone = mix(tone, vec3(0.57, 0.48, 0.36), cream * 0.80);
 }
 if (chipmunk_face) {
  float side = abs(fract(UV.x + 0.5) - 0.5);
  float path = side - 0.21 + 0.1 * (UV.y - 0.53);
  float length_mask = smoothstep(0.16, 0.38, UV.y) * (1.0 - smoothstep(0.68, 0.93, UV.y));
  float dark = (1.0 - smoothstep(0.022, 0.062, abs(path))) * length_mask;
  float pale = (1.0 - smoothstep(0.008, 0.028, min(abs(path - 0.065), abs(path + 0.056)))) * length_mask;
  tone = mix(tone, vec3(0.20, 0.131, 0.096), dark * 0.7);
  tone = mix(tone, vec3(0.65, 0.54, 0.42), pale * 0.75);
 }
 if (surface_type == 0) {
  vec2 hair_uv = UV * vec2(181.0, 39.0) * pattern_scale;
  float strands = fur_grain(hair_uv + vec2(1.55 * sin(UV.y * 14.0), 0.0));
  float tips = fur_grain(UV * vec2(61.0, 73.0) * pattern_scale);
  float fine = 1.0 - smoothstep(0.30, 1.25, length(fwidth(hair_uv)));
  tone *= 0.87 + 0.22 * tips + fine * 0.22 * (strands - 0.49);
 } else if (surface_type == 1) {
  vec2 tile = UV * vec2(26.0, 106.0) * pattern_scale;
  float row = floor(tile.y);
  tile.x += 0.5 * mod(row, 2.0);
  vec2 scale_uv = abs(fract(tile) - 0.5);
  float seam = smoothstep(0.52, 0.61, scale_uv.x + 0.62 * scale_uv.y);
  float visible = 1.0 - smoothstep(0.30, 1.18, length(fwidth(tile)));
  tone *= 0.97 + visible * (0.24 * (hair_hash(floor(tile)) - 0.5) - 0.29 * seam);
  roughness = 0.54 + 0.17 * seam;
  specular = 0.39;
  float flank = abs(fract(UV.x + 0.5) - 0.5);
  if (perch_bars) {
   float bands = abs(sin((UV.y * 7.25 + flank * 1.18) * PI));
   float mask = smoothstep(0.28, 0.62, bands) * smoothstep(0.24, 0.36, UV.y) *
    (1.0 - smoothstep(0.82, 0.94, UV.y)) * (1.0 - smoothstep(0.24, 0.40, flank));
   tone *= 1.0 - mask * 0.59;
  }
  if (shiner_line) {
   float line = 1.0 - smoothstep(0.017, 0.047, abs(flank - 0.224 - 0.023 * sin(UV.y * PI)));
   tone *= 1.0 - 0.20 * line * smoothstep(0.22, 0.38, UV.y);
  }
 } else if (surface_type == 2) {
  tone = mix(tone, breast_tint.rgb, breast_tint.a * (1.0 - smoothstep(0.20, 0.47, UV.y)));
  if (mallard_collar) {
   float collar = smoothstep(0.36, 0.40, UV.y) * (1.0 - smoothstep(0.45, 0.50, UV.y));
   tone = mix(tone, vec3(0.72, 0.70, 0.62), collar);
  }
  if (goose_chinstrap) {
   float side = abs(fract(UV.x + 0.5) - 0.5);
   float cheek = smoothstep(0.17, 0.23, side) * smoothstep(0.28, 0.38, UV.y) *
    (1.0 - smoothstep(0.68, 0.82, UV.y + (0.50 - side) * 0.33));
   tone = mix(tone, vec3(0.72, 0.70, 0.62), cheek);
  }
  vec2 barb = UV * vec2(102.0, 44.0) * pattern_scale;
  float tuft = fur_grain(vec2(barb.x + sin(barb.y * 0.28), barb.y));
  tone *= 0.85 + 0.31 * tuft;
  if (feather_bars) {
   vec2 covert = UV * vec2(21.0, 18.0) * pattern_scale;
   covert.y += 0.40 * abs(fract(covert.x) - 0.5) + 0.27 * mod(floor(covert.x), 2.0);
   float edge = smoothstep(0.67, 0.94, fract(covert.y));
   tone *= mix(1.0, 0.73 + 0.43 * edge + 0.12 * tuft, feather_bar_strength);
  }
  roughness = 0.74;
 } else if (surface_type == 3) {
  float folds = sin(UV.y * 188.0 + sin(UV.x * TAU * 8.0));
  float pore = fur_grain(UV * vec2(62.0, 110.0));
  tone *= 0.85 + 0.23 * pore + 0.11 * folds;
  roughness = 0.69;
 } else if (surface_type == 4) {
  vec2 cells = UV * vec2(94.0, 106.0);
  float pores = fur_grain(cells);
  if (salamander_spots) {
   float side = step(0.5, UV.x);
   float strip = UV.y * 9.0 + side * 0.55;
   float offset = hair_hash(vec2(floor(strip), side));
   float back = abs(fract(UV.x + 0.5) - 0.5);
   vec2 spot = vec2((back - 0.117 - (offset - 0.5) * 0.058) / (0.031 + offset * 0.01),
    (fract(strip) - 0.5) / (0.24 + 0.10 * offset));
   float mask = (1.0 - smoothstep(0.77, 1.0, length(spot))) * smoothstep(0.02, 0.10, UV.y);
   tone = mix(tone, vec3(0.65, 0.40, 0.039) * (0.82 + 0.24 * offset), mask);
  }
  tone *= 0.89 + 0.20 * pores;
  roughness = 0.49;
  specular = 0.37;
 } else {
  float mottles = fur_grain(UV * vec2(15.0, 21.0));
  float pits = fur_grain(UV * vec2(63.0, 82.0));
  tone *= 0.64 + 0.58 * mottles + 0.11 * pits;
  roughness = 0.48 + 0.17 * pits;
  specular = 0.43;
 }
 ALBEDO = tone;
 ROUGHNESS = roughness;
 SPECULAR = specular;
}
