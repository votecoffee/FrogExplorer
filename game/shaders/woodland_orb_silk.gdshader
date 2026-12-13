shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float hub_shift;

void vertex() {
 // Leave the rim and the anchor lines still as the hub and radial threads flex.
 VERTEX.z += hub_shift * UV.x;
}

void fragment() {
 ALBEDO = COLOR.rgb;
 ALPHA = COLOR.a;
}
