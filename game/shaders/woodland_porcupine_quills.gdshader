shader_type spatial;
render_mode cull_disabled;

uniform float raised;
uniform vec2 body_lift;
uniform vec4 tail_fit;
uniform vec2 tail_pose;
varying float shaft_height;

vec2 rotated(vec2 point, float angle) {
 float c = cos(angle);
 float s = sin(angle);
 return vec2(c*point.x-s*point.y,s*point.x+c*point.y);
}

vec3 rotate_axis(vec3 point, vec3 axis, float angle) {
 return point*cos(angle)+cross(axis,point)*sin(angle)+axis*dot(axis,point)*(1.0-cos(angle));
}

void vertex() {
 vec3 root = CUSTOM0.xyz;
 shaft_height = CUSTOM0.w;
 vec3 axis = normalize(CUSTOM1.xyz);
 float front = smoothstep(-0.59,0.46,root.z);
 float rise = smoothstep(0.28*front,0.88+0.12*front,raised);
 float angle = mix(1.43,mix(0.37,0.16,CUSTOM1.w),rise);
 VERTEX = root+rotate_axis(VERTEX-root,axis,angle)*mix(0.71,1.0,rise);
 NORMAL = rotate_axis(NORMAL,axis,angle);
 VERTEX.y += mix(body_lift.y,body_lift.x,smoothstep(-0.14,0.46,root.z))*
  smoothstep(-0.424,-0.189,root.y);
 // Apply the parent coat's tail deformation at each original follicle.
 float tail = (1.0-smoothstep(tail_fit.w,tail_fit.y,root.z))*smoothstep(tail_fit.z,tail_fit.z+0.136,root.y);
 vec2 hinge = tail_fit.xy;
 VERTEX.yz = rotated(VERTEX.yz-hinge,tail_pose.x*tail)+hinge;
 VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,hinge.y),tail_pose.y*tail)+vec2(0.0,hinge.y);
 NORMAL.yz = rotated(NORMAL.yz,tail_pose.x*tail);
 NORMAL.xz = rotated(NORMAL.xz,tail_pose.y*tail);
}

void fragment() {
 float shaft = smoothstep(0.21,0.73,shaft_height);
 float point = smoothstep(0.82,0.98,shaft_height);
 ALBEDO = mix(mix(vec3(0.065,0.052,0.038),vec3(0.66,0.58,0.42),shaft),vec3(0.115,0.089,0.062),point*0.83);
 ROUGHNESS = 0.84;
 SPECULAR = 0.25;
}
