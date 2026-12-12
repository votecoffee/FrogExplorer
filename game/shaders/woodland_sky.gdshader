shader_type sky;

float sky_hash(vec2 cell) {
 vec3 p = fract(vec3(cell.xyx) * 0.1031);
 p += dot(p, p.yzx + 33.33);
 return fract((p.x + p.y) * p.z);
}

float cloud_noise(vec2 position) {
 vec2 cell = floor(position);
 vec2 f = fract(position);
 f = f * f * (3.0 - 2.0 * f);
 return mix(mix(sky_hash(cell), sky_hash(cell + vec2(1.0, 0.0)), f.x),
  mix(sky_hash(cell + vec2(0.0, 1.0)), sky_hash(cell + vec2(1.0)), f.x), f.y);
}

void sky() {
 vec3 ray = EYEDIR;
 float height = max(0.0, ray.y);
 vec3 horizon = vec3(0.66, 0.76, 0.83);
 vec3 zenith = vec3(0.16, 0.36, 0.62);
 vec3 daylight = mix(horizon, zenith, pow(height, 0.43));
 vec3 color = mix(vec3(0.24, 0.29, 0.25), daylight, smoothstep(-0.32, 0.0, ray.y));
 float sun = 0.0;
 if (LIGHT0_ENABLED) {
  sun = max(0.0, dot(ray, LIGHT0_DIRECTION));
  color += vec3(0.18, 0.13, 0.065) * pow(sun, 13.0);
  color += vec3(0.16, 0.14, 0.09) * pow(sun, 148.0);
 }
 if (height > 0.085) {
  // High clouds follow the wind. The lower cumulus layer can obscure them.
  vec2 high_ray = ray.xz / (height + 0.17);
  vec2 high = mat2(vec2(0.62, -0.78), vec2(0.78, 0.62)) * high_ray;
  high = high * vec2(2.75, 12.5) + vec2(6.3, 14.7);
  high.x += 1.34 * cloud_noise(high * vec2(0.23, 0.14));
  float fibers = 0.66 * cloud_noise(high) + 0.34 * cloud_noise(high * vec2(2.0, 1.52) - 8.4);
  float high_cloud = smoothstep(0.57, 0.86, fibers) * smoothstep(0.085, 0.27, height);
  vec3 high_white = mix(vec3(0.69, 0.79, 0.87), vec3(0.87, 0.89, 0.87), pow(sun, 6.0));
  color = mix(color, high_white, high_cloud * 0.53);
 }
 if (height > 0.045) {
  // Intersect a lower cloud layer seen from below. Distant clouds flatten into haze.
  vec2 cloud = ray.xz / height;
  cloud = mat2(vec2(0.84, -0.54), vec2(0.54, 0.84)) * cloud * vec2(0.75, 1.09);
  vec2 p = cloud * 1.63 + vec2(14.0, -6.0);
  float base = cloud_noise(p);
  float billows = 0.48 * base + 0.25 * cloud_noise(p * 2.13 + 11.8)
   + 0.15 * cloud_noise(p * 4.34 - 4.6) + 0.08 * cloud_noise(p * 9.8 + 15.7)
   + 0.04 * cloud_noise(p * 21.05 + 37.2);
  float cover = 0.50 + 0.101 * cloud_noise(cloud * 0.38 + 5.2);
  float density = smoothstep(cover - 0.031, cover + 0.12, billows);
  float clear_air = smoothstep(0.045, 0.23, height);
  vec2 towards_sun = LIGHT0_ENABLED ? LIGHT0_DIRECTION.xz : vec2(0.50, -0.34);
  float upwind = 0.67 * cloud_noise(p + towards_sun * 0.42)
   + 0.33 * cloud_noise(p * 2.13 + 11.8 + towards_sun * 0.76);
  float self_shadow = upwind - (0.67 * base + 0.33 * cloud_noise(p * 2.13 + 11.8));
  float lit = clamp(0.95 - 0.86 * self_shadow - 0.57 * density + 0.12 * pow(sun, 10.0), 0.0, 1.0);
  vec3 cloud_color = mix(vec3(0.51, 0.61, 0.72), vec3(0.99, 0.98, 0.94), lit);
  color = mix(color, mix(horizon, cloud_color, clear_air), density * clear_air);
 }
 float sun_disc = smoothstep(0.999979, 0.999991, sun);
 COLOR = color + vec3(1.0, 0.86, 0.59) * sun_disc;
}
