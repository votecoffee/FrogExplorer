shader_type sky;

const float ATMOSPHERE_RADIUS = 64.0;
const int CLOUD_STEPS = 40;

float sky_hash(vec3 cell) {
 vec3 p = fract(cell * vec3(0.1031, 0.1030, 0.0973));
 p += dot(p, p.yxz + 33.33);
 return fract((p.x + p.y) * p.z);
}

float sky_noise(vec3 position) {
 vec3 cell = floor(position);
 vec3 f = fract(position);
 f = f * f * (3.0 - 2.0 * f);
 float bottom = mix(mix(sky_hash(cell), sky_hash(cell + vec3(1, 0, 0)), f.x),
  mix(sky_hash(cell + vec3(0, 1, 0)), sky_hash(cell + vec3(1, 1, 0)), f.x), f.y);
 float top = mix(mix(sky_hash(cell + vec3(0, 0, 1)), sky_hash(cell + vec3(1, 0, 1)), f.x),
  mix(sky_hash(cell + vec3(0, 1, 1)), sky_hash(cell + vec3(1, 1, 1)), f.x), f.y);
 return mix(bottom, top, f.z);
}

float layer_distance(float elevation, float altitude) {
 float projection = ATMOSPHERE_RADIUS * elevation;
 return sqrt(projection * projection + altitude * (2.0 * ATMOSPHERE_RADIUS + altitude)) - projection;
}

vec3 daylight(vec3 ray, float alignment) {
 float elevation = max(0.0, ray.y);
 float haze = exp(-6.6 * elevation);
 vec3 overhead = mix(vec3(0.30, 0.50, 0.73), vec3(0.116, 0.311, 0.598), pow(elevation, 0.62));
 vec3 horizon = mix(vec3(0.64, 0.74, 0.80), vec3(0.81, 0.79, 0.70), pow(alignment, 4.5));
 vec3 sky_color = mix(overhead, horizon, haze);
 float glow = pow(alignment, 16.0) * 0.11 + pow(alignment, 144.0) * 0.23;
 sky_color += vec3(1.0, 0.82, 0.58) * glow;
 return mix(vec3(0.24, 0.29, 0.25), sky_color, smoothstep(-0.31, 0.0, ray.y));
}

float cirrus(vec3 ray) {
 vec2 plane = ray.xz * layer_distance(ray.y, 1.96);
 vec2 wind = mat2(vec2(0.67, -0.74), vec2(0.74, 0.67)) * plane;
 float bend = sky_noise(vec3(wind * vec2(0.60, 1.23), 13.7));
 vec2 fibers = wind * vec2(1.31, 7.4) + vec2(bend * 0.69, bend * 3.1);
 float vapor = 0.73 * sky_noise(vec3(fibers, 7.29))
  + 0.27 * sky_noise(vec3(fibers * vec2(1.8, 1.54), 4.12));
 float breaks = sky_noise(vec3(wind * vec2(0.58, 1.25) + vec2(4.6, -6.8), 1.96));
 return smoothstep(0.59, 0.85, vapor) * smoothstep(0.38, 0.79, breaks) * smoothstep(0.02, 0.29, ray.y);
}

float cumulus_density(vec3 point) {
 vec3 shape = point * vec3(2.88, 1.06, 3.15) + vec3(9.41, 7.80, -3.75);
 float large = sky_noise(shape);
 float billows = 0.62 * large + 0.23 * sky_noise(shape * 2.13 + 9.8)
  + 0.11 * sky_noise(shape * 4.97 - 7.1) + 0.04 * sky_noise(shape * 11.3 + 14.7);
 // Density rises quickly above the nearly flat base and tapers toward the tops.
 float base = smoothstep(0.012, 0.15, point.y);
 float crown = 0.20 * smoothstep(0.48, 1.05, point.y);
 float clearings = sky_noise(vec3(point.xz * 0.79 + vec2(3.31, -7.72), 4.31));
 float threshold = 0.49 + 0.083 * clearings + crown;
 return 2.60 * base * smoothstep(threshold - 0.018, threshold + 0.114, billows);
}

vec3 cloud_layer(vec3 color, vec3 ray, vec3 sun_direction, float alignment) {
 if (ray.y <= 0.018) {
  return color;
 }
 float bottom = layer_distance(ray.y, 0.61);
 float top = layer_distance(ray.y, 1.13);
 float step_size = (top - bottom) / float(CLOUD_STEPS);
 float transmission = 1.0;
 // Adjacent directions sample different depths so distant cloud layers do not form bands.
 float sample_offset = 0.17 + 0.66 * sky_noise(ray * 211.1);
 vec3 scattered = vec3(0.0);
 vec3 sun_offset = sun_direction * vec3(0.13, 0.26, 0.13);
 vec3 sky_fill = vec3(0.49, 0.57, 0.68);
 vec3 cloud_light = vec3(1.08, 1.04, 0.96);
 for (int step_index = 0; step_index < CLOUD_STEPS; step_index++) {
  float progress = float(step_index) + sample_offset;
  float height = progress / float(CLOUD_STEPS);
  float distance = bottom + progress * step_size;
  vec3 point = vec3(ray.x * distance, height, ray.z * distance);
  float density = cumulus_density(point);
  if (density > 0.008) {
   float shadow = 0.73 * cumulus_density(point + sun_offset)
    + 0.27 * cumulus_density(point + 2.15 * sun_offset);
   float light = exp(-0.88 * shadow - 0.12 * density);
   float edge = exp(-2.6 * density) * (0.49 + 0.51 * pow(alignment, 6.0));
   light = clamp(0.17 + 0.55 * light + 0.19 * height + 0.23 * edge, 0.0, 1.0);
   vec3 tint = mix(sky_fill, cloud_light, light);
   float opacity = 1.0 - exp(-density * step_size * 5.65);
   scattered += tint * opacity * transmission;
   transmission *= 1.0 - opacity;
   if (transmission < 0.019) {
    break;
   }
  }
 }
 float visibility = smoothstep(0.025, 0.18, ray.y) * exp(-max(0.0, bottom - 1.72) * 0.135);
 return mix(color, color * transmission + scattered, visibility);
}

void sky() {
 if (AT_CUBEMAP_PASS) {
  vec3 ray = EYEDIR;
  vec3 sun_direction = LIGHT0_ENABLED ? normalize(LIGHT0_DIRECTION) : vec3(0.0, 1.0, 0.0);
  float alignment = LIGHT0_ENABLED ? max(0.0, dot(ray, sun_direction)) : 0.0;
  vec3 color = daylight(ray, alignment);
  if (ray.y > 0.018) {
   vec3 ice_cloud = mix(vec3(0.70, 0.79, 0.87), vec3(0.94, 0.94, 0.87), pow(alignment, 4.0));
   color = mix(color, ice_cloud, cirrus(ray) * 0.33);
   float sun_disc = smoothstep(0.999975, 0.999992, alignment);
   color += vec3(1.0, 0.86, 0.62) * sun_disc * 1.18;
   color = cloud_layer(color, ray, sun_direction, alignment);
  }
  COLOR = color;
 } else {
  // The daylight sky and the reflected sky use the same baked clouds.
  COLOR = textureLod(RADIANCE, EYEDIR, 0.0).rgb;
 }
}
