shader_type spatial;
uniform bool tube_uv = false;
uniform float root_bark = 0.0;
uniform sampler2D bark_photo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool juvenile_bark = false;
instance uniform float trunk_height = 4.0;
varying vec3 birch_point;
varying flat float bark_phase;

void vertex() {
 birch_point = VERTEX;
 vec2 foot = MODEL_MATRIX[3].xz;
 bark_phase = fract(dot(foot, vec2(0.318, 0.145)));
}

float hash(vec2 p) {
 vec3 q = fract(vec3(p.xyx) * 0.1031);
 q += dot(q, q.yzx + 33.33);
 return fract((q.x + q.y) * q.z);
}

void fragment() {
 float rise = birch_point.y + trunk_height * 0.5;
 float lengthwise = tube_uv ? UV.y : rise;
 float around = fract(UV.x + bark_phase);
 float curve = sin(around * TAU * 3.0 + lengthwise * 2.6);
 // Stagger rows of lenticels and give each mark its own length and thickness.
 float strip = around * 11.0;
 float column = floor(strip);
 vec2 grid = vec2(strip, lengthwise * 13.8 + 5.0 * hash(vec2(column, 17.3)));
 vec2 cell = floor(grid);
 vec2 offset = fract(grid) - 0.5;
 float seed = hash(cell);
 float wobble = hash(cell + vec2(7.0, 5.0));
 float lenticel = length((offset - vec2(0.13 * (wobble - 0.5),
  0.28 * (seed - 0.5) + 0.11 * offset.x * curve)) / vec2(0.20 + seed * 0.31, 0.036 + wobble * 0.14));
 float gap = (1.0 - smoothstep(0.36, 1.02, lenticel)) * smoothstep(0.27, 0.70, seed);
 gap *= 1.0 - smoothstep(0.30, 0.92, fwidth(grid.y) + fwidth(UV.x) * 11.0);
 // Pale peeling edges sit in warm patches of newly exposed paper.
 vec2 sheets = vec2(around * 6.0, lengthwise * 3.1 + bark_phase * 7.0);
 float curl = fract(sheets.y + 0.16 * curve + 0.063 * sin(around * TAU * 13.0));
 float patch = hash(vec2(floor(sheets.x), floor(sheets.y)));
 float taper = sin(fract(sheets.x) * PI);
 float peel = smoothstep(0.51, 0.76, curl) * (1.0 - smoothstep(0.83, 0.97, curl)) * taper;
 float lip = smoothstep(0.80, 0.88, curl) * (1.0 - smoothstep(0.90, 0.95, curl)) * taper;
 float vein = sin(around * TAU * 11.0 + sin(lengthwise * 17.5) * 0.51);
 float grain = sin(lengthwise * 156.0 + 2.0 * curve) * (1.0 - smoothstep(0.015, 0.038, fwidth(lengthwise)));
 float gray_base = 1.0 - smoothstep(0.040, 0.54, rise + vein * 0.085);
 float old_bark = tube_uv ? root_bark : gray_base * 0.94;
 vec3 paper = mix(vec3(0.48, 0.47, 0.42), vec3(0.69, 0.67, 0.60), 0.61 + 0.15 * curve + 0.067 * grain);
 paper = mix(paper, vec3(0.50, 0.36, 0.245), peel * patch * 0.41);
 paper += vec3(0.052, 0.043, 0.032) * lip;
 paper = mix(paper, vec3(0.14, 0.112, 0.086), gap * 0.82);
 if (juvenile_bark) {
  vec3 copper = mix(vec3(0.27, 0.16, 0.125), vec3(0.44, 0.29, 0.224),
   0.49 + 0.18 * curve + 0.10 * grain + 0.08 * vein);
  paper = mix(copper, vec3(0.20, 0.15, 0.13), gap * 0.63) + gap * vec3(0.017, 0.012, 0.008);
  peel = 0.0;
  lip = 0.0;
 }
 vec3 basal = mix(vec3(0.17, 0.15, 0.13), vec3(0.35, 0.32, 0.28), smoothstep(-0.65, 0.74, vein));
 vec4 photo = texture(bark_photo, vec2(around * 2.0, lengthwise * 1.10 + bark_phase));
 paper = mix(paper, photo.rgb, 0.44 * (1.0 - max(gap, peel)));
 basal *= 0.80 + 0.36 * photo.a;
 ALBEDO = mix(paper, basal * (0.94 + 0.11 * grain), old_bark);
 NORMAL_MAP = vec3(0.5 + gap * 0.042 + old_bark * vein * 0.16, 0.5 + lip * 0.15 - old_bark * 0.08, 1.0);
 NORMAL_MAP_DEPTH = 0.38;
 ROUGHNESS = mix(0.81, 0.94, max(gap, peel));
}
