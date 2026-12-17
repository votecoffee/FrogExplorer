shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float hub_shift;
uniform vec2 strand_point;
uniform float strand_pull;

void vertex() {
 // Leave the rim and the anchor lines still as the hub and radial threads flex.
 VERTEX.z += hub_shift * UV.x;
 VERTEX.z += strand_pull * UV.y * (1.0-smoothstep(0.018,0.056,distance(VERTEX.xy,strand_point)));
}

void fragment() {
 ALBEDO = COLOR.rgb;
 ALPHA = COLOR.a;
}
