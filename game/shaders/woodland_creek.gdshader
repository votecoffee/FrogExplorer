shader_type spatial;
render_mode cull_disabled;

uniform int wake_count = 0;
uniform vec4 rock_wakes[9];
uniform vec4 spring_impacts = vec4(0.0);
// Across-stream offset, downstream position and two radii, in channel coordinates.
uniform vec4 plunge = vec4(0.0);
uniform float whitewater_gain = 1.0;
uniform bool seep_film = false;
varying vec3 channel;
varying vec2 current;

float hash(vec2 point) {
 vec3 p = fract(vec3(point.xyx) * 0.1031);
 p += dot(p, p.yzx + 33.33);
 return fract((p.x + p.y) * p.z);
}

float noise(vec2 point) {
 vec2 cell = floor(point);
 vec2 f = fract(point);
 f = f * f * (3.0 - 2.0 * f);
 return mix(mix(hash(cell), hash(cell + vec2(1, 0)), f.x),
  mix(hash(cell + vec2(0, 1)), hash(cell + vec2(1, 1)), f.x), f.y);
}

float crest(vec2 flow) {
 return sin(flow.y * 8.7 + flow.x * 10.4 + 4.3 * noise(flow * vec2(3.6, 0.76)));
}

// Each rock carries its across-stream and downstream radii in the channel coordinates.
vec4 wakes_at(vec2 position) {
 vec4 wakes = vec4(0.0);
 for (int i = 0; i < wake_count; i++) {
  vec4 rock = rock_wakes[i];
  vec2 local = position - rock.xy;
  float radius = rock.z;
  float half_length = rock.w;
  float along = local.y;
  float runout = 1.02 + 1.81 * radius + 0.44 * half_length;
  if (along > -1.43 * half_length && along < runout && abs(local.x) < radius * 1.62 + 0.17) {
   float across = local.x / radius;
   float rim = length(vec2(across, along / half_length));
   float bow = (1.0 - smoothstep(0.047, 0.23, abs(rim - 1.12)))
    * (1.0 - smoothstep(-0.10 * half_length, 0.40 * half_length, along));
   float tail = smoothstep(-0.11 * half_length, 0.87 * half_length, along)
    * (1.0 - smoothstep(runout * 0.38, runout, along));
   float side = clamp(across * 5.0, -1.0, 1.0);
   float spread = radius * (0.91 + 0.44 * max(0.0, along) / runout);
   float forks = 1.0 - smoothstep(0.018, 0.082, abs(abs(local.x) - spread));
   float sheltered = tail * (1.0 - smoothstep(0.16, 1.19, abs(across)));
   wakes.x = max(wakes.x, max(bow, 0.86 * tail * forks));
   wakes.y = max(wakes.y, sheltered);
   wakes.z += side * radius * 0.22 * max(bow, tail * forks);

   // The two sides twist in opposite directions as their wakes join downstream.
   vec2 eddy = vec2(abs(across) - 0.43, (along - half_length * 1.32) / (0.28 + half_length));
   float ring = length(eddy);
   float angle = atan(eddy.y, eddy.x + 0.0001);
   float swirl = sin(2.0 * angle + 7.6 * ring - side * TIME * 3.4);
   wakes.w += sheltered * swirl * (1.0 - smoothstep(0.57, 1.48, ring));
  }
 }
 return wakes;
}

float flow_phase(float travel_time, float downstream, float depth) {
 float phase = travel_time - TIME;
 float bank = 1.0 - smoothstep(0.040, 0.51, depth);
 return phase + bank * (0.22 * sin(downstream * 1.6) + 0.32 * sin(phase * 1.19));
}

void vertex() {
 channel = COLOR.rgb;
 current = UV2;
 float wet = smoothstep(0.035, 0.30, channel.x);
 float phase = flow_phase(current.x, UV.y, channel.x);
 float tremor = sin(phase * 8.7 + UV.x * 10.4) + 0.33 * sin(phase * 15.9 - UV.x * 18.3);
 VERTEX.y += wet * channel.y * tremor * (0.00038 + channel.z * 0.0044);
}

void fragment() {
 vec4 wake = wakes_at(UV);
 float riffles = smoothstep(0.10, 0.74, channel.z);
 float open_water = smoothstep(0.021, 0.24, channel.x);
 float phase = flow_phase(current.x, UV.y, channel.x);
 float drift = (0.020 + 0.023 * current.y) * sin(1.57 * phase + UV.x * 3.9);
 vec2 flow = vec2(UV.x + drift - wake.z, phase + 0.26 * wake.w);
 bool gorge = plunge.w > 0.0;
 if (gorge) {
  // The strongest jets change lanes at each sill and curl around the wakes.
  float crossflow = noise(vec2(0.93 * UV.x, 0.56 * UV.y));
  float wavering = noise(vec2(3.8 * flow.x, 2.7 * phase));
  flow += vec2(0.16 * riffles * (wavering - 0.5), (crossflow - 0.5) * 0.45);
 }
 float short_wave = crest(flow);
 float stretch = sin(flow.x * 12.6 + flow.y * 2.7);
 float visible = 1.0 - smoothstep(0.06, 0.34, length(fwidth(UV)));
 float chop = visible * open_water * (0.10 + 0.59 * riffles + 0.31 * wake.x
  + 0.10 * abs(wake.w)) * (1.0 - 0.20 * wake.y);
 vec2 spring_normal = vec2(0.0);
 float spring_rim = 0.0;
 if (spring_impacts.w > 0.0 && abs(UV.y - spring_impacts.w) < 0.41) {
  for (int i = 0; i < 3; i++) {
   vec2 delta = UV - vec2(spring_impacts[i], spring_impacts.w);
   float radius = length(delta);
   float envelope = smoothstep(0.014, 0.048, radius) * (1.0 - smoothstep(0.10, 0.40, radius));
   float ring = sin(radius * 52.0 - TIME * 11.0 + float(i) * 1.9) * envelope * visible;
   spring_normal += ring * delta / max(radius, 0.001);
   spring_rim += max(ring - 0.27, 0.0);
  }
  spring_normal *= 0.16 * open_water;
 }
 NORMAL = normalize(NORMAL + chop * (TANGENT * (0.085 * stretch + 0.09 * short_wave)
  + BINORMAL * (0.19 * crest(flow + vec2(0.09, 0.15))))
  + TANGENT * spring_normal.x + BINORMAL * spring_normal.y);
 float fresnel = 0.0204 + 0.9796 * pow(1.0 - abs(dot(NORMAL, VIEW)), 5.0);

 // Strand-like patches split around the rock and break into smaller flecks in its lee.
 float lacing = noise(flow * vec2(24.0, 2.24));
 float pores = noise(flow * vec2(51.0, 8.6) + vec2(0.0, 0.49 * wake.w));
 float lattice = smoothstep(0.45, 0.77, 0.68 * lacing + 0.32 * pores);
 float crest_line = smoothstep(0.51, 0.97, short_wave + 0.23 * stretch);
 float shallows = 1.0 - smoothstep(0.27, 0.88, channel.x);
 float whitewater = riffles * crest_line * (0.27 + 0.38 * shallows) * whitewater_gain;
 float eddy_flecks = wake.y * smoothstep(0.22, 0.78, wake.w) * 0.39;
 float foam = clamp((whitewater + 0.94 * wake.x + eddy_flecks) * lattice, 0.0, 1.0) * open_water;
 float basin = 0.0;
 if (gorge) {
  vec2 delta = UV - plunge.xy;
  float downstream = mix(delta.y * 1.90, delta.y, smoothstep(-0.3, 0.8, delta.y));
  float impact = length(vec2(delta.x, downstream) / plunge.zw);
  basin = (1.0 - smoothstep(2.1, 5.65, length(delta * vec2(1.12, 0.73)))) * open_water;
  float turbulence = noise(vec2(flow.x * 6.9, phase * 3.3));
  float churn = noise(vec2(flow.x * 17.4 + turbulence * 0.53, phase * 12.8));
  float boil = 1.0 - smoothstep(0.25, 1.0, impact + (turbulence - 0.5) * 0.38);
  float streak = smoothstep(0.56, 0.82, noise(vec2(flow.x * 4.8, phase * 1.9)));
  foam = max(foam, boil * (0.22 + 0.73 * smoothstep(0.26, 0.72, turbulence * 0.60 + churn * 0.40))
   * open_water);
  foam = max(foam, basin * open_water * streak * (0.07 + 0.18 * lattice));
  foam = max(foam, 0.54 * riffles * open_water * streak * smoothstep(0.32, 0.64, 0.71 * lacing + 0.29 * pores));
 }

 float absorption = 1.0 - exp(-1.79 * channel.x);
 vec3 water = mix(vec3(0.22, 0.30, 0.21), vec3(0.082, 0.171, 0.139), absorption);
 vec3 glint = vec3(0.34, 0.45, 0.47);
 water = mix(water, vec3(0.059, 0.159, 0.154), basin * 0.82 * absorption);
 water = mix(water, glint, fresnel * 0.77);
 ALBEDO = mix(water, vec3(0.75, 0.80, 0.72), foam);
 ROUGHNESS = mix(0.20 + 0.16 * (1.0 - visible) + 0.14 * riffles + 0.07 * wake.x, 0.57, foam);
 SPECULAR = mix(0.38, 0.29, max(riffles, wake.x));
 ALPHA = channel.y * smoothstep(0.018, 0.16, channel.x)
  * min(0.92, 0.09 + absorption * 0.29 + fresnel * 0.60 + foam * 0.94 + 0.19 * spring_rim);
 if (seep_film) {
  float runnels = noise(flow * vec2(54.0, 1.62));
  float glimmer = (0.33 + 0.67 * riffles) * visible * smoothstep(0.26, 0.85, runnels);
  ALBEDO = mix(ALBEDO, glint, 0.60 * glimmer);
  EMISSION = vec3(0.032, 0.041, 0.040) * glimmer;
  ALPHA = min(0.90, ALPHA + channel.y * (0.13 + 0.29 * glimmer));
 }
}
