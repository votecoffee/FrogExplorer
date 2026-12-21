shader_type spatial;
render_mode cull_disabled;

instance uniform float curl : hint_range(0.0, 1.0) = 0.0;

void vertex() {
 float side = UV.x * 2.0 - 1.0;
 float along = (UV.y * 2.0 - 1.0) * 0.353 * curl;
 float arch = sqrt(max(0.0004, 1.0 - side * side));
 vec3 radial = vec3(side, arch * cos(along), arch * sin(along));
 // Each plate bends along the same arc as its neighbors. Its trailing
 // edge stays over the next plate through the whole curl.
 float stand_off = mix(VERTEX.y, arch * 0.0176 - 0.011, curl);
 float shell_radius = 0.011 / max(0.001, curl) + stand_off;
 float seat = smoothstep(0.0, 0.15, curl);
 VERTEX = vec3(mix(VERTEX.x, side * 0.0176, curl),
  stand_off + shell_radius * (cos(along) - 1.0),
  mix(VERTEX.z, shell_radius * sin(along), seat));
 NORMAL = normalize(mix(NORMAL, radial, curl));
}

void fragment() {
 float lip = smoothstep(0.67, 0.85, UV.y) * (1.0 - smoothstep(0.9, 1.0, UV.y));
 ALBEDO = COLOR.rgb * (1.0 + 0.22 * lip);
 ROUGHNESS = 0.64 - 0.11 * lip;
}
