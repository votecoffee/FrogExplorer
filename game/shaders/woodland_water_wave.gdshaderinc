float woodland_water_wave(vec2 point, float scale, float time) {
 return sin(dot(point, vec2(2.24, 0.67)) * scale + time * 1.42) * 0.004
  + sin(dot(point, vec2(-1.41, 2.51)) * scale - time * 1.11) * 0.002;
}
