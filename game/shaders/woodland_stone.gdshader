shader_type spatial;

uniform int stone_type = 0;
uniform sampler2D surface_scan : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 base_tone : source_color = vec3(0.57, 0.54, 0.50);
uniform float moss_cover : hint_range(0.0, 1.0) = 0.55;
uniform float ground_level = -100.0;
uniform float water_level = 0.0;
varying vec3 stone_position;
varying vec3 stone_normal;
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

vec4 sample_rock(vec3 p, vec3 normal) {
 vec3 weights = pow(abs(normal),vec3(4.0));
 weights /= weights.x + weights.y + weights.z;
 return texture(surface_scan, p.zy + vec2(0.47,0.19)) * weights.x
      + texture(surface_scan, p.xz + vec2(0.13,0.76)) * weights.y
      + texture(surface_scan, p.xy) * weights.z;
}

void vertex() {
 vec3 dimensions = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 stone_position = VERTEX * dimensions;
 stone_normal = normalize(NORMAL / max(dimensions,vec3(0.001)));
 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
 vec3 n = normalize(stone_normal);
 vec3 p = stone_position + vec3(0.27, 0.71, 0.38);
 vec4 scan = sample_rock(p * (stone_type==2 ? 0.91 : 1.34), n);
 float coarse = grain(p * 2.4);
 float grit = grain(p * 68.0);
 float luminance = dot(scan.rgb,vec3(0.25,0.58,0.17));
 vec3 tone = mix(scan.rgb,base_tone * (0.51 + 0.95 * luminance),0.53);
 float relief = (scan.a - 0.5) * (stone_type==2 ? 0.027 : 0.014) + grit * 0.0016;

 if (stone_type == 0) {
  // Small mineral flecks and a partly exposed quartz seam beneath the weathered crust.
  float fleck = grain(p * 83.0 + vec3(scan.a * 0.3));
  float visible = 1.0 - smoothstep(0.35,1.1,length(fwidth(p * 83.0)));
  tone *= 0.91 + 0.19 * coarse + visible * 0.34 * (fleck - 0.5);
  float joint = p.y + .29 * p.x - .24 * p.z + .064 * (coarse - .5);
  float seam = 1.0 - smoothstep(.009,.029,abs(fract(joint * 0.55 + 0.13) - 0.5));
  tone = mix(tone,vec3(0.55,0.51,0.45),seam * smoothstep(.46,.73,coarse) * .53);
 } else {
  // Keep the sediment lines narrow and irregular, with larger breaks between beds.
  float layer = (p.y + .13 * p.x - .055 * p.z + .052 * (coarse - .5)) * (stone_type==1 ? 13.1 : 6.4);
  layer += 0.18 * sin(layer * 0.91) + 0.099 * sin(layer * 2.45);
  float phase = fract(layer);
  float aa = min(fwidth(layer),0.25);
  float bedding = 1.0 - smoothstep(0.05,0.18 + aa,min(phase,1.0 - phase));
  float stratum = hash(vec3(floor(layer),3.0,6.0));
  float exposed = 1.0 - smoothstep(.50,.97,abs(n.y));
  float breakup = mix(.32,1.0,smoothstep(.24,.76,coarse)) * mix(.54,1.0,stratum);
  tone *= 0.88 + 0.23 * stratum * exposed + 0.10 * coarse;
  tone *= 1.0 - bedding * exposed * breakup * (stone_type==1 ? .43 : .36);
  relief -= (stone_type==1 ? .013 : .016) * bedding * exposed * breakup;
  if (stone_type==1) {
   float quartz = 1.0 - smoothstep(0.012,0.036,abs(p.x + p.z * .68 - p.y * .24 - .63 + .045 * coarse));
   tone = mix(tone,vec3(.53,.51,.45),quartz * .49);
  }
 }

 float damp_height = world_position.y - water_level + .045 * (coarse - .5);
 float wet = 1.0 - smoothstep(.008,.127,damp_height);
 float algae = (1.0 - smoothstep(.013,.118,abs(damp_height + .022))) * smoothstep(.35,.66,coarse);
 float dust = (1.0 - smoothstep(.012,.34,world_position.y - ground_level)) * (.29 + .35 * coarse);
 vec3 up = normalize(world_normal);
 float shelf = smoothstep(.02,.85,up.y);
 float colonies = grain(p * 8.4 + vec3(coarse * 1.36,2.5,1.7));
 float lichen = smoothstep(.68,.80,colonies + .12 * (grit - .5)) * (0.62 + 0.38 * shelf) * (1.0 - wet);
 float moss = moss_cover * smoothstep(.43,.68,coarse + .16 * shelf + .12 * (colonies - .5)) * shelf * (1.0 - .95 * wet);
 tone = mix(tone,vec3(.39,.42,.28) * (.83 + .28 * grit),lichen * .78);
 tone = mix(tone,vec3(.16,.125,.082) * (.73 + .42 * scan.a),dust);
 tone = mix(tone,vec3(.102,.141,.051) * (.74 + .46 * scan.a + .19 * grit),moss);
 tone = mix(tone,vec3(.099,.115,.045) * (.62 + .31 * scan.a),algae * .63);
 ALBEDO = tone * mix(1.0,.56,wet);
 ROUGHNESS = mix(.85 + .11 * moss,.48,wet);
 SPECULAR = mix(.24,.39,wet);
 relief += moss * (grit * .004 + colonies * .005);

 // Perturb the view-space normal from the packed scan height, without moving the collision surface.
 vec3 sx = dFdx(VERTEX);
 vec3 sy = dFdy(VERTEX);
 vec3 rx = cross(sy, NORMAL);
 vec3 ry = cross(NORMAL, sx);
 float denominator = dot(sx, rx);
 vec3 gradient = (rx * dFdx(relief) + ry * dFdy(relief)) / max(abs(denominator), 0.00001);
 NORMAL = normalize(NORMAL - sign(denominator) * gradient);
}
