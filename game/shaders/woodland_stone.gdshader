shader_type spatial;

uniform int stone_type = 0;
uniform vec3 base_tone : source_color = vec3(0.57, 0.54, 0.50);
uniform float moss_cover : hint_range(0.0, 1.0) = 0.55;
varying vec3 stone_position;
varying vec3 world_position;
varying vec3 world_normal;

float hash(vec3 cell) {
 vec3 p = fract(cell * 0.1031);
 p += dot(p, p.yzx + 31.32);
 return fract((p.x + p.y) * p.z);
}

float grain(vec3 position) {
 vec3 cell = floor(position);
 vec3 f = fract(position);
 f = f * f * (3.0 - 2.0 * f);
 return mix(
  mix(mix(hash(cell), hash(cell + vec3(1, 0, 0)), f.x),
      mix(hash(cell + vec3(0, 1, 0)), hash(cell + vec3(1, 1, 0)), f.x), f.y),
  mix(mix(hash(cell + vec3(0, 0, 1)), hash(cell + vec3(1, 0, 1)), f.x),
      mix(hash(cell + vec3(0, 1, 1)), hash(cell + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
 stone_position = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
 vec3 p = stone_position + vec3(0.27, 0.71, 0.38);
 float coarse = grain(p * 3.2);
 float fine = grain(p * 45.0);
 float mineral = grain(p * 18.7);
 vec3 tone = base_tone;
 float relief = fine * 0.0017;
 if (stone_type == 0) {
  // Dark mica, pale feldspar and translucent quartz in an interlocking matrix.
  float crystals = grain(p * 32.0 + vec3(fine * 0.65));
  float mica = 1.0 - smoothstep(0.25, 0.44, crystals);
  float quartz = smoothstep(0.57, 0.76, crystals + 0.11 * coarse);
  tone = mix(base_tone * (0.86 + 0.31 * mineral), vec3(0.10, 0.11, 0.105), mica * 0.73);
  tone = mix(tone, vec3(0.64, 0.60, 0.55), quartz * 0.61);
  relief += crystals * 0.0021;
 } else if (stone_type == 1) {
  float plane = p.y * 26.0 + 0.83 * p.x + 0.55 * coarse;
  float seam = 1.0 - smoothstep(0.02, 0.25, abs(sin(plane)));
  float vein = 1.0 - smoothstep(0.012, 0.085, abs(fract(p.x * 0.60 + p.z * 0.42 + 0.14 * coarse) - 0.5));
  tone *= (0.77 + coarse * 0.38) * (1.0 - 0.32 * seam);
  tone += vec3(0.20, 0.18, 0.15) * vein * smoothstep(0.38, 0.58, coarse);
  relief += 0.0038 * (1.0 - seam);
 } else {
  float bedding = p.y * 14.0 + 0.61 * coarse;
  float beds = 0.49 + 0.31 * sin(bedding) + 0.16 * sin(2.9 * bedding);
  tone = mix(base_tone * 0.55, base_tone * 1.21, beds) * (0.78 + 0.36 * fine);
  relief += beds * 0.004;
 }
 float upward = smoothstep(-0.09, 0.77, normalize(world_normal).y);
 float lichen_noise = grain(world_position * 2.3 + vec3(0.0, 4.0, 1.0));
 float lichen = smoothstep(0.58, 0.66, lichen_noise + 0.16 * (mineral - 0.5)) * (0.32 + 0.68 * upward);
 float moss = smoothstep(0.31, 0.63, coarse + 0.25 * upward) * upward * moss_cover;
 tone = mix(tone, mix(vec3(0.26, 0.32, 0.21), vec3(0.51, 0.52, 0.37), fine), lichen * 0.63);
 ALBEDO = mix(tone, vec3(0.13, 0.19, 0.073) * (0.86 + 0.36 * fine), moss);
 ROUGHNESS = 0.81 + 0.14 * moss;
 // Use the screen-space surface gradient to reveal grain at frog height.
 vec3 sx = dFdx(VERTEX);
 vec3 sy = dFdy(VERTEX);
 vec3 rx = cross(sy, NORMAL);
 vec3 ry = cross(NORMAL, sx);
 float denominator = dot(sx, rx);
 vec3 gradient = (rx * dFdx(relief) + ry * dFdy(relief)) / max(abs(denominator), 0.00001);
 NORMAL = normalize(NORMAL - sign(denominator) * gradient);
}
