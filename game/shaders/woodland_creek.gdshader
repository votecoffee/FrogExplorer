shader_type spatial;
render_mode cull_disabled;

varying vec2 channel_depth;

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

void vertex() {
 channel_depth = COLOR.rg;
}

void fragment() {
 float time = TIME;
 vec2 flow = vec2(UV.x, UV.y - time * 0.78);
 float quick = riffle(flow);
 float long_wave = sin(UV.x * 13.1 - UV.y * 6.4 + time * 4.5);
 NORMAL = normalize(NORMAL + TANGENT * (0.10 * long_wave + 0.08 * quick)
  + BINORMAL * (0.14 * riffle(flow + vec2(0.12, 0.27))));
 float fresnel = pow(1.0 - abs(dot(NORMAL, VIEW)), 4.0);
 float ledges = max(1.0 - smoothstep(0.32, 1.0, abs(UV.y - 6.05)),
  1.0 - smoothstep(0.25, 0.92, abs(UV.y - 10.47)));
 float flecks = noise(vec2(flow.x * 19.0, flow.y * 6.4));
 float foam = ledges * smoothstep(0.52, 0.88, 0.67 * flecks + 0.33 * (quick * 0.5 + 0.5));
 foam *= smoothstep(0.037, 0.22, channel_depth.x);
 vec3 water = mix(vec3(0.17, 0.24, 0.185), vec3(0.29, 0.40, 0.36), fresnel);
 ALBEDO = mix(water, vec3(0.68, 0.75, 0.70), foam * 0.75);
 ROUGHNESS = mix(0.18, 0.56, foam);
 SPECULAR = 0.55;
 ALPHA = channel_depth.y * smoothstep(0.012, 0.118, channel_depth.x)
  * clamp(0.31 + channel_depth.x * 0.42 + fresnel * 0.31 + foam * 0.28, 0.0, 0.93);
}
