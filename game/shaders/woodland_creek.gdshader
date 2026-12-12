shader_type spatial;
render_mode cull_disabled;

uniform int wake_count = 0;
uniform vec4 rock_wakes[9];
varying vec3 channel;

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

float riffle(vec2 flow) {
 return sin(flow.y * 17.0 + flow.x * 8.2 + 4.7 * noise(flow * vec2(3.4, 1.7)));
}

// The wake coordinates follow the water mesh, with meters across and downstream.
vec2 wakes_at(vec2 position) {
 vec2 wakes = vec2(0.0);
 for (int i = 0; i < wake_count; i++) {
  vec4 rock = rock_wakes[i];
  vec2 local = position - rock.xy;
  float along = local.y;
  if (along > -0.48 && along < rock.w && abs(local.x) < rock.z + 0.29) {
   float distance_to_rock = length(vec2(local.x, along * 1.35));
   float nose = 1.0 - smoothstep(0.026, 0.097, abs(distance_to_rock - rock.z));
   nose *= 1.0 - smoothstep(-0.02, 0.15, along);
   float tail = smoothstep(-0.06, 0.3, along) * (1.0 - smoothstep(rock.w * 0.46, rock.w, along));
   float spread = rock.z * 0.60 + along * 0.15;
   float forks = 1.0 - smoothstep(0.026, 0.116, abs(abs(local.x) - spread));
   wakes.x = max(wakes.x, nose + 0.72 * tail * forks);
   wakes.y = max(wakes.y, tail * (1.0 - smoothstep(0.29, 1.7, abs(local.x) / rock.z)));
  }
 }
 return wakes;
}

void vertex() {
 channel = COLOR.rgb;
}

void fragment() {
 vec2 wake = wakes_at(UV);
 float riffles = smoothstep(0.14, 0.59, channel.z);
 float open_water = smoothstep(0.025, 0.28, channel.x);
 vec2 flow = vec2(UV.x + 0.044 * sin(UV.y * 3.1 - TIME * 1.2), UV.y - TIME * 0.82);
 float short_wave = riffle(flow);
 float long_wave = sin(UV.x * 13.1 - UV.y * 6.4 + TIME * 4.5);
 float visible = 1.0 - smoothstep(0.041, 0.18, length(fwidth(UV)));
 float chop = visible * open_water * (0.45 + 0.37 * riffles + 0.38 * wake.x);
 NORMAL = normalize(NORMAL + chop * (TANGENT * (0.065 * long_wave + 0.11 * short_wave)
  + BINORMAL * (0.18 * riffle(flow + vec2(0.12, 0.27)))));
 float fresnel = 0.0204 + 0.9796 * pow(1.0 - abs(dot(NORMAL, VIEW)), 5.0);
 float flecks = noise(vec2(flow.x * 21.0, flow.y * 6.4) + vec2(0.0, -wake.y));
 float streaks = noise(vec2(flow.x * 11.0, flow.y * 3.8));
 float bubbles = smoothstep(0.49, 0.81, 0.58 * flecks + 0.42 * streaks);
 float foam = bubbles * (0.57 * riffles + 0.59 * wake.x + 0.16 * wake.y) * open_water;
 float depth_tone = smoothstep(0.14, 0.76, channel.x);
 vec3 water = mix(vec3(0.22, 0.27, 0.21), vec3(0.115, 0.208, 0.176), depth_tone);
 water = mix(water, vec3(0.30, 0.39, 0.39), fresnel * 0.80);
 ALBEDO = mix(water, vec3(0.81, 0.84, 0.79), foam);
 ROUGHNESS = mix(0.14 + 0.12 * (1.0 - visible), 0.52, foam);
 SPECULAR = 0.61;
 ALPHA = channel.y * smoothstep(0.018, 0.17, channel.x)
  * min(0.92, 0.21 + channel.x * 0.43 + fresnel * 0.43 + foam * 0.58);
}
