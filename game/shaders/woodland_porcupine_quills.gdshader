shader_type spatial;
render_mode cull_disabled;

uniform float raised;
varying float shaft_height;

void vertex() {
 shaft_height = VERTEX.y+0.5;
 float angle = mix(1.42,0.34,raised);
 float c = cos(angle);
 float s = sin(angle);
 VERTEX.y = shaft_height*mix(0.75,1.0,raised);
 VERTEX.yz = vec2(c*VERTEX.y-s*VERTEX.z,s*VERTEX.y+c*VERTEX.z);
 NORMAL.yz = vec2(c*NORMAL.y-s*NORMAL.z,s*NORMAL.y+c*NORMAL.z);
}

void fragment() {
 float shaft = smoothstep(0.21,0.73,shaft_height);
 float point = smoothstep(0.82,0.98,shaft_height);
 ALBEDO = mix(mix(vec3(0.065,0.052,0.038),vec3(0.66,0.58,0.42),shaft),vec3(0.115,0.089,0.062),point*0.83);
 ROUGHNESS = 0.75;
}
