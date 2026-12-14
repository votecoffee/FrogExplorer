shader_type spatial;

uniform int surface_type = 0;
uniform bool chipmunk_stripes = false;
uniform bool chipmunk_face = false;
uniform bool salamander_spots = false;
uniform int four_toed_skin = 0;
uniform float wood_frog_maturity = -1.0;
uniform float pattern_scale = 1.0;
uniform vec4 breast_tint : source_color = vec4(0.0);
uniform bool feather_bars = false;
uniform float feather_bar_strength = 1.0;
uniform float feather_grain_strength = 1.0;
uniform bool mallard_collar = false;
uniform bool goose_chinstrap = false;
uniform bool loon_back = false;
uniform bool loon_collar = false;
uniform bool harrier_rump = false;
uniform int plover_mark = 0;
uniform bool perch_bars = false;
uniform bool shiner_line = false;
uniform bool painted_turtle_stripes = false;
uniform bool painted_turtle_head = false;
uniform bool opossum_coat = false;
uniform bool opossum_face = false;
uniform bool opossum_leg = false;
uniform bool opossum_tail = false;
uniform bool retriever_coat = false;
uniform bool chickadee_cheeks = false;
uniform bool boreal_head = false;
uniform bool boreal_flanks = false;
uniform float fish_bend = 0.0;

void vertex() {
 if (surface_type == 6) {
  // The marginal scutes form a narrow overhanging lip above the plastron.
  float side = abs(fract(UV.x + 0.5) - 0.5);
  float lip = smoothstep(0.183, 0.235, side) * (1.0 - smoothstep(0.235, 0.296, side));
  VERTEX.xz *= 1.0 + 0.046 * lip;
  VERTEX.y += 0.003 * lip;
 }
 if (abs(fish_bend) > 0.001 && VERTEX.z > -0.06) {
  float bend_radius = 0.30 / fish_bend;
  float angle = (VERTEX.z + 0.06) / bend_radius;
  float c = cos(angle);
  float s = sin(angle);
  VERTEX.xz = vec2(VERTEX.x * c + bend_radius * (1.0 - c),
   -0.06 + (bend_radius - VERTEX.x) * s);
  NORMAL.xz = vec2(NORMAL.x * c + NORMAL.z * s, NORMAL.z * c - NORMAL.x * s);
 }
}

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
  float waviness = (sin(UV.y * 12.0) * 0.009 + sin(UV.y * 6.0) * 0.012);
  float inner = abs(back - 0.108 + waviness);
  float outer = abs(back - 0.215 + waviness * 1.34);
  float center_length = smoothstep(0.12, 0.22, UV.y) * (1.0 - smoothstep(0.78, 0.89, UV.y));
  float side_length = smoothstep(0.24, 0.34, UV.y) * (1.0 - smoothstep(0.69, 0.82, UV.y));
  float middle = (1.0 - smoothstep(0.010, 0.022, back)) * center_length;
  float stripe = max(1.0 - smoothstep(0.014, 0.025, inner), 1.0 - smoothstep(0.010, 0.023, outer));
  float cream = (1.0 - smoothstep(0.028, 0.046, abs(back - 0.161 + waviness))) * side_length;
  float rump = smoothstep(0.72, 0.89, UV.y) * (1.0 - smoothstep(0.28, 0.42, back));
  tone = mix(tone, vec3(0.39, 0.30, 0.22), rump * 0.58);
  tone = mix(tone, vec3(0.69, 0.58, 0.41), cream * 0.69);
  tone = mix(tone, vec3(0.105, 0.072, 0.051), max(middle, stripe * side_length) * 0.90);
 }
 if (chipmunk_face) {
  float side = abs(fract(UV.x + 0.5) - 0.5);
  float path = side - 0.212 + 0.057 * (UV.y - 0.50);
  float length_mask = smoothstep(0.14, 0.27, UV.y) * (1.0 - smoothstep(0.72, 0.93, UV.y));
  float dark = (1.0 - smoothstep(0.013, 0.037, abs(path))) * length_mask;
  float pale_distance = min(abs(path - 0.067), abs(path + 0.058));
  float pale = (1.0 - smoothstep(0.012, 0.032, pale_distance)) * length_mask;
  tone = mix(tone, vec3(0.16, 0.106, 0.074), dark * 0.85);
  tone = mix(tone, vec3(0.76, 0.66, 0.54), pale * 0.88);
 }
 if (surface_type == 0) {
  vec2 hair_uv = UV * vec2(181.0, 39.0) * pattern_scale;
  float strands = fur_grain(hair_uv + vec2(1.55 * sin(UV.y * 14.0), 0.0));
  float tips = fur_grain(UV * vec2(61.0, 73.0) * pattern_scale);
  float fine = 1.0 - smoothstep(0.30, 1.25, length(fwidth(hair_uv)));
  if (retriever_coat) {
   vec2 lay = UV * vec2(152.0, 35.0) * pattern_scale;
   lay.x += 0.86 * sin(UV.y * 19.0 + UV.x * 18.0);
   float guard = fur_grain(lay);
   float locks = fur_grain(UV * vec2(32.0, 17.0) + vec2(0.48 * sin(UV.y * 21.0), 0.0));
   float shine = smoothstep(0.50, 0.92, guard);
   float visible_guard = 1.0 - smoothstep(0.32, 1.30, length(fwidth(lay)));
   tone *= 0.94 + 0.11 * locks + visible_guard * (0.10 * (shine - 0.28) + 0.13 * fine * (strands - 0.49));
   tone += vec3(0.020, 0.013, 0.007) * shine * visible_guard;
   roughness = 0.79 + 0.12 * (1.0 - shine);
  } else if (!opossum_face) {
   tone *= 0.87 + 0.22 * tips + fine * 0.22 * (strands - 0.49);
  }
  if (opossum_coat || opossum_leg) {
   float side = abs(fract(UV.x + 0.5) - 0.5);
   float lay = sin(UV.x * TAU) * (opossum_leg ? 0.045 : 0.32);
   vec2 locks = vec2(UV.x - UV.y * lay, UV.y) * vec2(144.0, 21.0);
   locks.x += 0.92 * sin(locks.y * 0.66 + UV.x * TAU * 11.0);
   float soft = 1.0 - smoothstep(0.32, 1.28, length(fwidth(locks)));
   float guard = fur_grain(locks);
   float mottling = fur_grain(UV * vec2(18.0, 17.0));
   tone *= 0.79 + mottling * 0.30 + soft * (guard - 0.43) * 0.51;
   float soot = opossum_leg ? smoothstep(0.25, 0.91, UV.y) : smoothstep(0.16, 0.40, side);
   tone *= mix(1.0, opossum_leg ? 0.36 : 0.81, soot);
  }
  if (opossum_face) {
   float side = abs(fract(UV.x + 0.5) - 0.5);
   float mottling = fur_grain(UV * vec2(105.0, 27.0));
   vec2 socket = vec2((side - 0.132) / 0.088, (UV.y - 0.270) / 0.134);
   float eye_mask = 1.0 - smoothstep(0.27, 1.08, length(socket) + (mottling - 0.5) * 0.23);
   float crown_width = mix(0.045, 0.142, smoothstep(0.36, 0.83, UV.y));
   float crown = (1.0 - smoothstep(crown_width * 0.47, crown_width, side + 0.027 * (mottling - 0.5))) *
    smoothstep(0.28, 0.56, UV.y);
   tone *= 0.96 + 0.09 * mottling + fine * 0.13 * (strands - 0.5);
   tone = mix(tone, tone * vec3(0.31, 0.26, 0.23), eye_mask * 0.88);
   tone = mix(tone, tone * (0.21 + 0.27 * mottling), crown * 0.89);
   float ruff = smoothstep(0.33, 0.66, UV.y + 0.10 * (mottling - 0.5) + 0.08 * side);
   tone = mix(tone, vec3(0.090, 0.082, 0.074) * (0.6 + mottling), ruff);
  }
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
  if (painted_turtle_stripes) {
   float curve = sin(UV.y * PI) * 0.025;
   float jaw = 1.0 - smoothstep(0.008, 0.021, abs(flank - 0.286 + curve));
   float upper = 1.0 - smoothstep(0.008, 0.021, abs(flank - 0.135 - curve));
   float fade = smoothstep(0.04, 0.17, UV.y) * (1.0 - smoothstep(0.87, 0.99, UV.y));
   if (painted_turtle_head) {
    float post_eye = length(vec2((flank - 0.194) / 0.021, (UV.y - 0.64) / 0.17));
    float nape = 1.0 - smoothstep(0.007, 0.016, abs(flank - 0.114 + 0.014 * sin(UV.y * 8.0)));
    float crown = smoothstep(0.43, 0.63, UV.y) * nape;
    float blotch = 1.0 - smoothstep(0.73, 1.0, post_eye);
    tone = mix(tone, vec3(0.82, 0.63, 0.14), max(blotch, max(jaw * fade, crown * 0.81)));
   } else {
    float pinstripe = 1.0 - smoothstep(0.004, 0.012, abs(flank - 0.195 + 0.012 * sin(UV.y * 10.0)));
    tone = mix(tone, vec3(0.74, 0.51, 0.12), max(upper, pinstripe * 0.76) * fade);
    tone = mix(tone, vec3(0.56, 0.068, 0.021), jaw * fade * 0.91);
    float stripe = abs(flank - 0.412 - 0.014 * sin(UV.y * 13.0));
    tone = mix(tone, vec3(0.41, 0.052, 0.019), (1.0 - smoothstep(0.008, 0.025, stripe)) * fade);
   }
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
  if (loon_back) {
   float flank = abs(fract(UV.x + 0.5) - 0.5);
   vec2 feather = vec2(UV.x * 28.0, UV.y * 16.0);
   feather.x += 0.38 * mod(floor(feather.y), 2.0) + 0.20 * sin(UV.y * 17.0);
   vec2 center = abs(fract(feather) - 0.5);
   float spots = smoothstep(0.14, 0.30, flank);
   vec2 mark = center * vec2(1.74, 2.1);
   float spacing = mix(max(mark.x, mark.y), length(mark), spots);
   spacing *= 1.0 + 0.67 * spots + 0.24 * smoothstep(0.62, 0.89, UV.y);
   float variation = hair_hash(mod(floor(feather), vec2(28.0, 16.0)));
   float size = 0.55 + 0.17 * (variation - 0.5);
   float checkers = 1.0 - smoothstep(size - 0.07, size + min(fwidth(spacing), 0.19), spacing);
   float mantle = smoothstep(0.14, 0.25, UV.y) * (1.0 - smoothstep(0.82, 0.96, UV.y));
   mantle *= 1.0 - smoothstep(0.264, 0.318, flank);
   tone = mix(tone, vec3(0.82, 0.84, 0.79), checkers * mantle * 0.94);
   float breast = (1.0 - smoothstep(0.155, 0.29, UV.y)) * smoothstep(0.13, 0.27, flank);
   tone = mix(tone, vec3(0.83, 0.82, 0.77), breast);
  }
  if (loon_collar) {
   float flank = abs(fract(UV.x + 0.5) - 0.5);
   float panel = smoothstep(0.13, 0.17, flank) * (1.0 - smoothstep(0.37, 0.42, flank));
   float stripe = 1.0 - smoothstep(0.24, 0.43, abs(fract(flank * 30.0) - 0.5));
   float collar = smoothstep(0.27, 0.34, UV.y) * (1.0 - smoothstep(0.48, 0.57, UV.y));
   tone = mix(tone, vec3(0.83, 0.84, 0.78), stripe * collar * panel);
  }
  if (harrier_rump) {
   float flank = abs(fract(UV.x + 0.5) - 0.5);
   float coverts = smoothstep(0.65, 0.76, UV.y + 0.07 * flank);
   coverts *= 1.0 - smoothstep(0.205, 0.319, flank);
   tone = mix(tone, vec3(0.85, 0.86, 0.78), coverts);
  }
  if (plover_mark != 0) {
   float flank = abs(fract(UV.x + 0.5) - 0.5);
   float mark = 0.0;
   if (plover_mark == 1) {
    float band = UV.y + 0.41 * flank;
    mark = smoothstep(0.53, 0.57, band) * (1.0 - smoothstep(0.71, 0.77, band));
    mark *= smoothstep(0.09, 0.16, flank);
   } else {
    float cheek = smoothstep(0.13, 0.24, flank) * (1.0 - smoothstep(0.58, 0.85, UV.y));
    tone = mix(tone, vec3(0.69, 0.66, 0.59), cheek);
    mark = smoothstep(0.17, 0.22, UV.y) * (1.0 - smoothstep(0.30, 0.37, UV.y));
    mark *= 1.0 - smoothstep(0.14, 0.21, flank);
   }
   tone = mix(tone, vec3(0.033, 0.029, 0.025), mark);
  }
  if (chickadee_cheeks) {
   float side = abs(fract(UV.x + 0.5) - 0.5);
   float mask = smoothstep(0.154, 0.198, side) * (1.0 - smoothstep(0.333, 0.397, side)) *
    smoothstep(0.17, 0.28, UV.y) * (1.0 - smoothstep(0.72, 0.94, UV.y));
   if (boreal_head) {
    float collar = smoothstep(0.47, 0.77, UV.y) * smoothstep(0.075, 0.19, side);
    tone = mix(tone, vec3(0.36, 0.35, 0.33), collar * 0.88);
    mask *= 1.0 - smoothstep(0.56, 0.71, UV.y);
   }
   tone = mix(tone, vec3(0.78, 0.76, 0.68), mask);
  }
  if (boreal_flanks) {
   float side = abs(fract(UV.x + 0.5) - 0.5);
   float flank = smoothstep(0.23, 0.30, side) * (1.0 - smoothstep(0.39, 0.46, side)) *
    smoothstep(0.32, 0.54, UV.y) * (1.0 - smoothstep(0.84, 0.98, UV.y));
   tone = mix(tone, vec3(0.55, 0.295, 0.175), flank * 0.90);
  }
  vec2 barb = UV * vec2(102.0, 44.0) * pattern_scale;
  float tuft = fur_grain(vec2(barb.x + sin(barb.y * 0.28), barb.y));
  tone *= mix(1.0, 0.85 + 0.31 * tuft, feather_grain_strength);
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
  if (opossum_tail) {
   vec2 cells = UV * vec2(22.0, 99.0);
   cells.x += 0.5 * mod(floor(cells.y), 2.0);
   vec2 tile = abs(fract(cells) - 0.5);
   float scales = smoothstep(0.53, 0.66, tile.y + 0.48 * tile.x);
   float visible = 1.0 - smoothstep(0.29, 1.25, length(fwidth(cells)));
   float pigment = smoothstep(0.15, 0.39, UV.y + 0.11 * (pore - 0.5));
   vec3 base = mix(tone * vec3(0.27, 0.30, 0.31), tone, pigment);
   tone = base * (0.9 + 0.14 * pore - 0.26 * scales * visible);
   tone = mix(tone, tone * 1.30, smoothstep(0.58, 1.0, UV.y));
   roughness = 0.70 - 0.09 * scales * visible;
  } else {
   tone *= 0.85 + 0.23 * pore + 0.11 * folds;
   roughness = 0.69;
  }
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
  if (four_toed_skin > 0) {
   float back = abs(fract(UV.x + 0.5) - 0.5);
   float venter = smoothstep(0.210, 0.292, back);
   float speckle = fur_grain(UV * vec2(106.0, 87.0));
   float mottling = fur_grain(UV * vec2(29.0, 23.0));
   vec3 russet = mix(tone, vec3(0.29, 0.135, 0.070), 0.52 + 0.37 * mottling);
   vec3 flank = mix(russet, vec3(0.13, 0.12, 0.13), smoothstep(0.12, 0.28, back) * 0.83);
   float pepper = smoothstep(0.70, 0.77, speckle) * (0.52 + 0.48 * mottling);
   flank = mix(flank, vec3(0.060, 0.047, 0.046), pepper * 0.68);
   float costal = (1.0 - smoothstep(0.023, 0.11, abs(fract(UV.y * 15.0 + 0.36 * back) - 0.5)))
    * smoothstep(0.35, 0.43, UV.y) * (1.0 - smoothstep(0.76, 0.89, UV.y))
    * smoothstep(0.095, 0.22, back) * (1.0 - smoothstep(0.28, 0.35, back));
   if (four_toed_skin == 1) {
    flank *= 1.0 - 0.18 * costal;
   }
   vec2 patch = UV * vec2(25.0, 23.0);
   vec2 cell = floor(patch);
   float seed = hair_hash(cell);
   vec2 center = vec2(0.5) + 0.29 * vec2(sin(seed * 21.1), sin(seed * 31.9));
   float d = length((fract(patch) - center) * vec2(0.87, 1.14));
   float spots = (1.0 - smoothstep(0.095 + 0.088 * seed, 0.169 + 0.093 * seed, d))
    * smoothstep(0.27, 0.51, seed);
   vec3 porcelain = mix(vec3(0.81, 0.79, 0.72), vec3(0.017, 0.014, 0.014), spots);
   tone = mix(flank, porcelain, venter);
  }
  if (wood_frog_maturity >= 0.0) {
   float head = smoothstep(0.015, 0.11, UV.y) * (1.0 - smoothstep(0.41, 0.52, UV.y));
   float flank = abs(fract(UV.x + 0.5) - 0.5);
   float eye_line = 0.176 + 0.042 * smoothstep(0.20, 0.48, UV.y);
   float eye_band = (1.0 - smoothstep(0.062, 0.097, abs(flank - eye_line))) * head;
   float lip = (1.0 - smoothstep(0.009,0.025,abs(flank-eye_line-0.082))) * head;
   float ridge = (1.0 - smoothstep(0.009,0.024,abs(flank-0.114))) * smoothstep(0.27,0.37,UV.y)
    * (1.0 - smoothstep(0.78,0.88,UV.y));
   float mottles = fur_grain(UV * vec2(18.0, 23.0));
   tone *= mix(0.41 + 0.27 * mottles, 0.82 + 0.29 * mottles, wood_frog_maturity);
   tone = mix(tone, vec3(0.081, 0.038, 0.031), eye_band * wood_frog_maturity);
   tone = mix(tone, vec3(0.69, 0.56, 0.41), lip * wood_frog_maturity);
   tone *= 1.0 + 0.24 * ridge * wood_frog_maturity;
  }
  tone *= 0.89 + 0.20 * pores;
  roughness = four_toed_skin > 0 ? 0.39 : 0.49;
  specular = 0.37;
 } else if (surface_type == 5) {
  float mottles = fur_grain(UV * vec2(15.0, 21.0));
  float pits = fur_grain(UV * vec2(63.0, 82.0));
  tone *= 0.64 + 0.58 * mottles + 0.11 * pits;
  roughness = 0.48 + 0.17 * pits;
  specular = 0.43;
 } else {
  float side = abs(fract(UV.x + 0.5) - 0.5);
  float row = UV.y * 5.0;
  float shield = 0.073 + 0.022 * (1.0 - abs(fract(row) * 2.0 - 1.0));
  float pleural = row + step(shield, side) * (0.49 + 0.18 * side);
  float cross_seam = abs(fract(pleural + 0.5) - 0.5);
  float groove = min(abs(side - shield) * 8.0, cross_seam);
  float seam = (1.0 - smoothstep(0.013, 0.032, groove)) * (1.0 - smoothstep(0.193, 0.231, side));
  float edge = smoothstep(0.193, 0.218, side) * (1.0 - smoothstep(0.32, 0.35, side));
  float rim_station = UV.y * 12.0 + 0.14 * sin(UV.y * PI);
  float rim_panel = fract(rim_station) - 0.5;
  float rim_variety = hair_hash(vec2(floor(rim_station), 17.0));
  float marginal_seam = (1.0 - smoothstep(0.015, 0.043, abs(abs(rim_panel) - 0.5))) * edge;
  float arc_height = side - 0.275 + 0.019 * sin(rim_station * 7.5);
  float rim_arc = length(vec2((rim_panel + (rim_variety - 0.5) * 0.19) * 2.37, arc_height * 15.0));
  float rim = smoothstep(0.40, 0.56, rim_arc) * (1.0 - smoothstep(0.72, 0.89, rim_arc));
  rim *= smoothstep(0.216, 0.241, side) * (1.0 - smoothstep(0.283, 0.32, side));
  float grain = fur_grain(UV * vec2(38.0, 49.0));
  float scute = length(vec2(fract(pleural) - 0.5, (side - step(shield, side) * 0.155) * 4.1));
  // A fine worn line borders the dark seam. Keep the weathering
  // attached to each plate and fade the close detail with distance.
  float wear = fur_grain(UV * vec2(15.0, 23.0));
  float fine = 1.0 - smoothstep(0.03, 0.14, fwidth(scute));
  float growth = sin(54.0 * scute + 2.9 * wear);
  tone *= 0.79 + 0.32 * grain + 0.069 * fine * growth;
  tone += vec3(0.037, 0.028, 0.012) * smoothstep(0.46, 0.87, wear);
  float bevel = (1.0 - smoothstep(0.010, 0.025, abs(groove - 0.032))) * fine;
  tone += vec3(0.17, 0.13, 0.070) * bevel * (0.17 + 0.64 * wear) * (1.0 - edge);
  tone *= 1.0 - 0.39 * seam - 0.34 * marginal_seam;
  float lip = 1.0 - smoothstep(0.004, 0.011, abs(side - 0.239 - 0.004 * sin(rim_station * 4.6)));
  tone = mix(tone, vec3(0.47, 0.066, 0.018), lip * (0.32 + 0.43 * wear));
  tone = mix(tone, vec3(0.58, 0.124, 0.073), edge * rim * mix(0.46, 0.79, grain));
  float plastron = smoothstep(0.31, 0.375, side);
  float sides = (0.5 - side) / (0.05 + 0.018 * cos(UV.y * 32.0));
  float blotch = 1.0 - smoothstep(0.73, 1.07, length(vec2(sides, (UV.y - 0.51) * 3.1)));
  float bottom_seams = 1.0 - smoothstep(0.016, 0.041, min(abs(fract(UV.y * 6.0 + 0.5) - 0.5), (0.5 - side) * 10.0));
  vec3 below = mix(vec3(0.68, 0.48, 0.22), vec3(0.23, 0.19, 0.13), blotch * 0.84);
  tone = mix(tone, below * (0.82 + 0.21 * grain - 0.18 * bottom_seams), plastron);
  roughness = mix(0.35 + 0.18 * grain + 0.13 * seam, 0.66, plastron);
  specular = 0.39;
 }
 ALBEDO = tone;
 ROUGHNESS = roughness;
 SPECULAR = specular;
}
