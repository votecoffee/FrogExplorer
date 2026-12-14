shader_type spatial;

uniform int plumage = 0;
uniform vec4 buff : source_color = vec4(0.89, 0.83, 0.65, 1.0);
uniform vec4 umber : source_color = vec4(0.26, 0.21, 0.17, 1.0);

float feather_seed(vec2 cell) {
 return fract(sin(dot(cell, vec2(13.271, 57.33))) * 43758.5453);
}

float streaks(vec2 uv, vec2 density, float width) {
 float row = floor(uv.y * density.y);
 vec2 grid = vec2(uv.x * density.x + 0.5 * mod(row, 2.0), uv.y * density.y);
 float seed = feather_seed(floor(grid));
 vec2 cell = fract(grid) - vec2(0.38 + 0.24 * seed, 0.49);
 float feather = length(cell / vec2(width * (0.84 + 0.35 * seed), 0.34));
 return 1.0 - smoothstep(0.78, 1.14, feather);
}

void fragment() {
 vec3 tone = COLOR.rgb;
 float under = -cos(UV.x * TAU);
 if (plumage == 0) {
  float pale = smoothstep(-0.39, 0.15, under);
  tone = mix(tone, buff.rgb, pale * 0.83);
  float marks = streaks(vec2(UV.x + 0.019 * sin(UV.y * 8.5), UV.y), vec2(29.0, 9.0), 0.23);
  float breast = smoothstep(0.03, 0.24, UV.y) * (1.0 - smoothstep(0.76, 0.97, UV.y));
  tone = mix(tone, umber.rgb, pale * marks * breast);
 } else if (plumage == 1) {
  // The eyebrow starts beside the bill and narrows behind the eye.
  float side = min(UV.x, 1.0 - UV.x);
  float brow = 0.196 - 0.038 * sin(UV.y * PI);
  float taper = sin(clamp((UV.y - 0.08) / 0.78, 0.0, 1.0) * PI);
  float stripe = (1.0 - smoothstep(0.010, 0.016 + 0.006 * taper, abs(side - brow))) * taper;
  float throat = smoothstep(0.54, 0.83, under) * (1.0 - smoothstep(0.70, 0.98, UV.y));
  tone = mix(tone, buff.rgb, max(stripe, throat));
  tone = mix(tone, umber.rgb, throat * streaks(UV, vec2(37.0, 7.0), 0.15) * 0.77);
 }
 float barbs = sin(UV.y * 1920.0 + abs(sin(UV.x * 108.0)) * 4.0);
 float feathers = sin(UV.y * 128.0 + cos(UV.x * 119.0) * 1.7);
 ALBEDO = tone * (1.0 + 0.010 * barbs + 0.017 * feathers);
 ROUGHNESS = 0.86;
}
