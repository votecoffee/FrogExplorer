shader_type spatial;

uniform sampler2D color_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_disable;
uniform float albedo_gain = 1.0;
uniform int motion;
uniform float amount;
uniform float second;
uniform float floor_y;
uniform bool rear_wing_mask;
uniform bool red_headed_plumage;
uniform bool webbed_feet;
uniform vec3 web_ankle;
uniform vec4 web_mask;
uniform vec4 web_foot_near;
uniform vec4 web_foot_far;
uniform float web_shine;
uniform bool web_dark;
varying float web_texture;
uniform vec3 mallard_preen;
uniform vec3 mallard_preen_shift;
uniform vec4 goose_warning;
uniform float forage_bend;
uniform vec2 forage_joint;
uniform vec4 forage_mask;
uniform int owl_kind;
uniform vec3 owl_sole;
uniform vec2 owl_ankle;
uniform vec2 owl_hip;
uniform vec4 owl_face;
uniform vec3 owl_bill;
uniform vec2 owl_tail;
uniform vec4 owl_head;
uniform vec4 owl_torso;
uniform vec3 owl_left;
uniform vec3 owl_right;
uniform float owl_tufts;
uniform vec3 owl_conceal;
uniform bool crane_fit;
uniform vec2 crane_display_wings;
uniform vec4 crane_spine;
uniform vec4 crane_head;
uniform vec4 crane_leg_l;
uniform vec4 crane_leg_r;
uniform vec2 crane_toes;
uniform bool beaver_fit;
uniform vec4 beaver_body;
uniform vec2 beaver_tail;
uniform float beaver_water;
uniform vec3 beaver_fore_l;
uniform vec3 beaver_fore_r;
uniform vec3 beaver_hind_l;
uniform vec3 beaver_hind_r;
uniform vec4 nibble_head;
uniform vec2 nibble_joint;
uniform vec2 nibble_muzzle;
uniform float lift_forepaws;
uniform bool cone_feeder;
uniform bool squirrel_fit;
uniform vec4 squirrel_status;
uniform vec4 squirrel_reach;
uniform vec4 squirrel_lift;
uniform vec2 squirrel_tail;
uniform vec3 squirrel_rump;
uniform float idle_time;
uniform float motion_weight = 1.0;
uniform float alert_turn;
uniform float call_lift;
uniform vec3 call_neck;
uniform vec2 call_muzzle_range;
uniform float call_pitch = 0.21;
uniform bool lower_call_jaw;
uniform float stridulation;
uniform float weevil_probe;
uniform float aphid_kick;
uniform vec4 plant_feeder_pose;
uniform vec4 snake_state;
uniform vec4 snake_action;
uniform vec2 snake_shake;
uniform bool snake_travel;
uniform float snake_dissolve;
uniform vec4 worm_fitted;
uniform vec4 snail_fitted;
uniform vec2 snail_feelers;
uniform float snail_graze;
uniform float snail_retract;
uniform float wing_tuck;
uniform int insect_profile;
uniform vec3 insect_hinge;
uniform vec2 insect_wing_span;
uniform vec3 insect_wing_tint = vec3(1.0);
uniform vec4 insect_left;
uniform vec3 luna_tail_motion;
uniform vec4 insect_right;
uniform vec4 insect_limbs;
uniform float fly_groom;
uniform vec3 fly_hip;
uniform vec3 fly_knee;
uniform vec3 fly_fold_left;
uniform vec3 fly_fold_right;
uniform mat3 fly_thigh_left;
uniform mat3 fly_thigh_right;
uniform mat3 fly_shin_left;
uniform mat3 fly_shin_right;
uniform vec2 insect_step;
uniform vec3 bee_hind_knee;
uniform vec2 bee_pollen_press;
varying float insect_membrane;
uniform bool checkerspot_fit = false;
varying float monarch_hind;
varying float monarch_top;
uniform int arthropod_kind;
uniform float beetle_tuck = 0.0;
uniform float beetle_feeler_tuck = 0.0;
uniform float arthropod_reach[8];
uniform float arthropod_lift[8];
uniform vec4 arthropod_action;
uniform vec4 mantis_joint;
uniform vec4 mantis_pose;
uniform vec4 mantis_groom;
uniform float mantis_mouth;
uniform int orb_foot = -1;
uniform vec3 orb_action;
uniform vec3 orb_displacement;
uniform vec4 cicada_pose;
uniform float arthropod_forward = 1.0;
uniform vec4 orthoptera_joint;
uniform vec4 orthoptera_spring;
uniform vec2 orthoptera_wings;
uniform float forepaw_stamp;
uniform vec4 coyote_pose;
uniform bool red_fox;
uniform vec4 fox_pounce;
uniform vec4 fox_attention;
uniform float pectoral_sweep;
uniform bool fish_swim;
uniform vec4 fish_spine[9];
uniform vec4 fish_pectoral;
uniform vec4 fish_fin_mask;
uniform vec2 fish_fin_angles;
uniform float fish_gill_z;
uniform float fish_breath;
uniform vec4 fish_jaw;
uniform float fish_gape;
uniform vec2 bass_suction;
uniform vec2 pike_fins;
uniform bool sturgeon_fit;
uniform vec3 sturgeon_sift;
uniform bool fish_whiskers;
uniform float fish_barbel_motion;
uniform sampler2D fish_roughness : filter_linear_mipmap, repeat_disable;
uniform int fish_roughness_channel = -1;
uniform float fish_skin_gain = 1.0;
uniform vec2 player_head;
uniform float player_tail;
uniform bool raptor_native_wings;
uniform vec4 raptor_wing;
uniform vec3 raptor_ankle;
uniform vec2 raptor_talons;
uniform vec2 raptor_head;
uniform vec2 raptor_tail;
uniform int kingfisher;
uniform vec4 kingfisher_head;
uniform vec3 kingfisher_flight;
uniform float kingfisher_bow;
uniform vec2 kingfisher_step;
uniform vec4 falcon_face;
uniform vec4 falcon_pose;
uniform vec3 falcon_body;
uniform vec2 falcon_foot;
uniform float flight_neck;
uniform float bird_tuck;
uniform bool canid;
uniform sampler2D canid_roughness_map : filter_linear_mipmap, repeat_disable;
uniform int canid_roughness_channel = -1;
uniform vec2 front_paw;
uniform vec2 hind_paw;
uniform float shoulder_height;
uniform float tail_root;
uniform vec4 canid_reach;
uniform vec4 canid_lift;
uniform vec4 canid_toe_roll;
uniform float canid_tail;
uniform float canid_tail_drop;
uniform float canid_chest;
uniform int mustelid_kind;
uniform vec4 mustelid_front;
uniform vec4 mustelid_hind;
uniform vec4 mustelid_reach;
uniform vec4 mustelid_lift;
uniform vec4 mustelid_curl;
uniform vec4 mustelid_trunk;
uniform vec4 mustelid_tail;
uniform float mustelid_tail_root;
uniform float mustelid_wet;
uniform vec2 mustelid_trim;
uniform vec3 mink_probe_head;
uniform vec4 marten_hunt_head;
uniform vec2 marten_hunt_ears;
uniform vec4 otter_roll;
uniform int feline_kind;
uniform vec4 feline_front;
uniform vec4 feline_hind;
uniform vec3 feline_ear;
uniform vec4 feline_reach;
uniform vec4 feline_lift;
uniform vec4 feline_curl;
uniform vec4 feline_trunk;
uniform vec2 feline_shoulders;
uniform vec2 feline_ears;
uniform vec4 lynx_ear_swivel;
uniform vec3 lynx_face;
uniform float feline_tail_root;
uniform float feline_tail;
uniform bool cervid_fit;
uniform vec4 cervid_fore;
uniform vec4 cervid_hind;
uniform vec4 cervid_neck;
uniform vec2 cervid_muzzle;
uniform vec4 cervid_reach;
uniform vec4 cervid_lift;
uniform vec4 cervid_curl;
uniform vec4 cervid_load;
uniform bool caribou_fit;
uniform bool elk_bugle_fit;
uniform vec4 elk_bugle_pose;
uniform vec4 cervid_head;
uniform vec2 cervid_trunk;
uniform bool forager_fit;
uniform bool mouse_fit;
uniform vec4 mouse_paws;
uniform vec4 mouse_reach;
uniform vec4 mouse_lift;
uniform vec4 mouse_look;
uniform vec2 mouse_tail;
uniform vec3 mouse_neck;
uniform vec2 mouse_arm_root;
uniform bool bear_fit;
uniform vec3 bear_pose;
uniform vec4 bear_stand;
uniform vec4 forager_front;
uniform vec4 forager_rear;
uniform vec4 forager_neck;
uniform vec4 forager_tail;
uniform vec4 forager_reach;
uniform vec4 forager_lift;
uniform vec4 forager_curl;
uniform bool raccoon_fit;
uniform vec4 raccoon_paws;
uniform vec2 forager_chest;
uniform vec2 forager_head;
uniform float skunk_grub_drop;
uniform vec2 forager_tail_pose;
uniform int rodent_form;
uniform float groundhog_sit;
uniform vec2 groundhog_watch;
uniform vec2 groundhog_paw_sit;
uniform vec3 forager_mouth;
uniform float forager_chew;
uniform vec4 woodpecker_neck;
uniform vec4 woodpecker_foot;
uniform vec4 woodpecker_tail;
uniform vec4 woodpecker_head;
uniform vec4 woodpecker_grip;
uniform float woodpecker_tail_angle;
uniform int small_bird_kind;
uniform vec3 small_bird_hinge;
uniform vec3 small_bird_wrist;
uniform vec3 small_bird_axis;
uniform vec2 small_bird_span;
uniform vec4 small_bird_tail;
uniform vec3 small_bird_feet;
uniform vec4 small_bird_bill;
uniform vec4 small_bird_left;
uniform vec4 small_bird_right;
uniform vec3 small_bird_tail_pose;
uniform vec4 small_bird_action;
uniform int ground_bird_kind;
uniform float robin_head_tilt;
uniform vec3 ground_bird_sole;
uniform vec2 ground_bird_ankle;
uniform vec2 ground_bird_knee;
uniform vec2 ground_bird_hip;
uniform vec4 ground_bird_neck;
uniform vec4 ground_bird_bill;
uniform vec4 ground_bird_crest;
uniform vec2 ground_bird_tail;
uniform float ground_bird_toe_curl;
uniform float ground_bird_leg_width = 1.0;
uniform float ground_bird_ruffle;
uniform vec4 quail_dust;
uniform float ground_bird_torso_lean = 1.0;
uniform vec4 ground_bird_head;
uniform vec3 bluebird_preen;
uniform vec3 bluebird_preen_shift;
uniform vec3 ground_bird_left;
uniform vec3 ground_bird_right;
uniform vec4 ground_bird_action;
varying vec3 source_position;

vec2 rotated(vec2 point, float angle) {
 float c = cos(angle);
 float s = sin(angle);
 return vec2(c * point.x - s * point.y, s * point.x + c * point.y);
}

float lynx_lip_opening(vec3 point) {
 float side = abs(point.x);
 float lip_line = point.y-(0.230+0.051*side);
 return smoothstep(-0.012,-0.007,lip_line) *
  (1.0-smoothstep(-0.0005,0.005,lip_line)) *
  smoothstep(0.829,0.873,point.z) *
  (1.0-smoothstep(0.061,0.100,side));
}

float goose_bill_seam(float depth) {
 return 0.733-0.160*(depth-0.796);
}

vec3 small_bird_rotate(vec3 point, vec3 axis, float angle) {
 float c = cos(angle);
 float s = sin(angle);
 return point*c+cross(axis,point)*s+axis*dot(axis,point)*(1.0-c);
}

// Rotate a leg segment and extend its long axis to the solved joint.
vec2 crane_segment(vec2 point, vec2 root, vec2 new_root, vec2 original, vec2 posed) {
 vec2 axis = normalize(original);
 vec2 local = point-root;
 local += axis*dot(local,axis)*(length(posed)/length(original)-1.0);
 float pitch = atan(original.x*posed.y-original.y*posed.x,dot(original,posed));
 return rotated(local,pitch)+new_root;
}

void vertex() {
 source_position = VERTEX;
 insect_membrane = 0.0;
 monarch_hind = 0.0;
 monarch_top = NORMAL.z;
 web_texture = 0.0;
 // Local +Z points toward the muzzle on the mammal and hawk scans.
 if (player_head != vec2(0.0)) {
  float mask = smoothstep(0.29, 0.71, VERTEX.z) * smoothstep(0.22, 0.62, VERTEX.y - floor_y);
  vec2 angle = player_head * mask;
  vec3 pivot = vec3(0.0, floor_y + 0.58, 0.37);
  VERTEX.yz = rotated(VERTEX.yz - pivot.yz, angle.x) + pivot.yz;
  VERTEX.xz = rotated(VERTEX.xz - pivot.xz, angle.y) + pivot.xz;
  NORMAL.yz = rotated(NORMAL.yz, angle.x);
  NORMAL.xz = rotated(NORMAL.xz, angle.y);
  TANGENT.yz = rotated(TANGENT.yz, angle.x);
  TANGENT.xz = rotated(TANGENT.xz, angle.y);
  BINORMAL.yz = rotated(BINORMAL.yz, angle.x);
  BINORMAL.xz = rotated(BINORMAL.xz, angle.y);
 }
 if (player_tail != 0.0) {
  float sway = player_tail * (1.0 - smoothstep(-0.70, -0.23, VERTEX.z));
  VERTEX.xz = rotated(VERTEX.xz, sway);
  NORMAL.xz = rotated(NORMAL.xz, sway);
  TANGENT.xz = rotated(TANGENT.xz, sway);
  BINORMAL.xz = rotated(BINORMAL.xz, sway);
 }
 if (bird_tuck > 0.0) {
  // Bring the toes up behind the belly while keeping the eyes on the horizon.
  float feet = 1.0 - smoothstep(0.06, 0.40, VERTEX.y - floor_y);
  VERTEX.yz += vec2(0.24, -0.24) * feet * bird_tuck;
  float angle = -flight_neck * smoothstep(0.20, 0.60, VERTEX.y);
  vec2 neck = vec2(0.38, 0.18);
  VERTEX.yz = rotated(VERTEX.yz - neck, angle) + neck;
  NORMAL.yz = rotated(NORMAL.yz, angle);
  TANGENT.yz = rotated(TANGENT.yz, angle);
  BINORMAL.yz = rotated(BINORMAL.yz, angle);
 }
 if (raptor_native_wings) {
  float side = sign(source_position.x);
  float span = abs(source_position.x);
  float root_blend = smoothstep(0.105, 0.31, span);
  float outside = smoothstep(0.43, 0.72, span);
  float wrist = side * raptor_wing.y * outside;
  float fold_at_wrist = side * 1.68 * raptor_wing.w * outside;
  vec2 wrist_center = vec2(side * 0.49, 0.052);
  VERTEX.xz = rotated(VERTEX.xz - wrist_center, fold_at_wrist) + wrist_center;
  vec2 outer_hinge = vec2(side * 0.48, 0.055);
  VERTEX.xy = rotated(VERTEX.xy - outer_hinge, wrist) + outer_hinge;
  float stroke = side * raptor_wing.x * root_blend;
  vec2 shoulder = vec2(side * 0.115, 0.022);
  VERTEX.xy = rotated(VERTEX.xy - shoulder, stroke) + shoulder;
  float sweep = -side * raptor_wing.z * root_blend;
  vec2 wing_base = vec2(shoulder.x, 0.068);
  VERTEX.xz = rotated(VERTEX.xz - wing_base, sweep) + wing_base;
  // The scan depicts spread wings. Draw the outer feathers back against
  // the flank as the bird settles, keeping the feather silhouette intact.
  VERTEX.x *= 1.0 - raptor_wing.w * root_blend * 0.68;
  float wing_floor = mix(floor_y, floor_y + 0.06, root_blend);
  VERTEX.y = mix(VERTEX.y, max(VERTEX.y, wing_floor), raptor_wing.w * root_blend);
  NORMAL.xy = rotated(NORMAL.xy, wrist + stroke);
  TANGENT.xy = rotated(TANGENT.xy, wrist + stroke);
  BINORMAL.xy = rotated(BINORMAL.xy, wrist + stroke);
  NORMAL.xz = rotated(NORMAL.xz, sweep + fold_at_wrist);
  TANGENT.xz = rotated(TANGENT.xz, sweep + fold_at_wrist);
  BINORMAL.xz = rotated(BINORMAL.xz, sweep + fold_at_wrist);
 }
 if (owl_kind==0 && raptor_talons != vec2(0.0)) {
  float low = 1.0 - smoothstep(raptor_ankle.x - 0.14, raptor_ankle.x, source_position.y);
  float toes = low * smoothstep(raptor_ankle.y, raptor_ankle.y + 0.13, source_position.z);
  vec2 hock = raptor_ankle.zy;
  float roll = toes * (0.81 * raptor_talons.x - 0.18 * raptor_talons.y);
  VERTEX.yz = rotated(VERTEX.yz - hock, roll) + hock;
  VERTEX.yz += toes * vec2(-0.054, 0.108) * raptor_talons.y;
  NORMAL.yz = rotated(NORMAL.yz, roll);
  TANGENT.yz = rotated(TANGENT.yz, roll);
  BINORMAL.yz = rotated(BINORMAL.yz, roll);
 }
 if (owl_kind==0 && raptor_head != vec2(0.0)) {
  float low = raptor_native_wings ? -0.055 : 0.29;
  float high = raptor_native_wings ? 0.10 : 0.55;
  float neck = smoothstep(low, high, source_position.y)
   * smoothstep(0.11, raptor_native_wings ? 0.27 : 0.43, source_position.z);
  neck *= 1.0 - smoothstep(0.18, 0.42, abs(source_position.x));
  vec2 angle = raptor_head * neck * (1.0 - falcon_pose.w);
  vec3 joint = vec3(0.0, low + 0.06, 0.26);
  VERTEX.yz = rotated(VERTEX.yz - joint.yz, angle.x) + joint.yz;
  VERTEX.xz = rotated(VERTEX.xz - joint.xz, angle.y) + joint.xz;
  NORMAL.yz = rotated(NORMAL.yz, angle.x);
  NORMAL.xz = rotated(NORMAL.xz, angle.y);
  TANGENT.yz = rotated(TANGENT.yz, angle.x);
  TANGENT.xz = rotated(TANGENT.xz, angle.y);
  BINORMAL.yz = rotated(BINORMAL.yz, angle.x);
  BINORMAL.xz = rotated(BINORMAL.xz, angle.y);
 }


 if (kingfisher > 0) {
  float neck = smoothstep(0.29, 0.55, source_position.y + 0.14 * source_position.z);
  float shoulder = smoothstep(-0.18, 0.56, source_position.y);
  float nod = kingfisher_head.x * neck;
  float turn = kingfisher_head.y * neck;
  vec2 hinge = vec2(0.47, 0.20);
  float bill = smoothstep(0.34, 0.59, source_position.z)
   * (1.0-smoothstep(0.594,0.638,source_position.y));
  float jaw = 0.36 * kingfisher_head.w * bill;
  vec2 lip = vec2(0.61, 0.40);
  VERTEX.yz = rotated(VERTEX.yz - lip, jaw) + lip;
  VERTEX.yz = rotated(VERTEX.yz - hinge, nod) + hinge;
  VERTEX.xz = rotated(VERTEX.xz - vec2(0.0, hinge.y), turn) + vec2(0.0, hinge.y);
  VERTEX.y -= kingfisher_bow * shoulder;
  float toe = (1.0 - smoothstep(-0.62, -0.48, source_position.y))
   * smoothstep(-0.35, -0.22, source_position.z) * smoothstep(0.06,0.115,abs(source_position.x));
  float curl = toe * (0.87*kingfisher_flight.x - 0.28*kingfisher_flight.y);
  vec2 hock = vec2(-0.54, -0.073);
  VERTEX.yz = rotated(VERTEX.yz - hock, curl) + hock;
  float foot_side = sign(source_position.x);
  VERTEX.y += toe * (0.103 * kingfisher_flight.x + max(0.0, foot_side * kingfisher_step.y));
  VERTEX.z += toe * foot_side * kingfisher_step.x;
  float tail = 1.0 - smoothstep(-0.71, -0.59, source_position.z);
  float tail_lift = (0.57*kingfisher_flight.z + 0.09*kingfisher_flight.x)*tail;
  vec2 rump = vec2(-0.50,-0.62);
  VERTEX.yz = rotated(VERTEX.yz - rump, tail_lift) + rump;
  NORMAL.yz = rotated(NORMAL.yz, jaw + nod + curl + tail_lift);
  TANGENT.yz = rotated(TANGENT.yz, jaw + nod + curl + tail_lift);
  BINORMAL.yz = rotated(BINORMAL.yz, jaw + nod + curl + tail_lift);
  NORMAL.xz = rotated(NORMAL.xz, turn);
  TANGENT.xz = rotated(TANGENT.xz, turn);
  BINORMAL.xz = rotated(BINORMAL.xz, turn);
 }
 if (falcon_pose.w > 0.0) {
  vec2 hinge = falcon_face.xy;
  // The diagonal base of the neck keeps the shoulder feathers out of the bill turn.
  float neck = smoothstep(hinge.x + 0.235, hinge.x + 0.47,
   source_position.y + 0.51 * source_position.z);
  float breast = smoothstep(-0.46, hinge.x + 0.04, source_position.y);
  float toe = (1.0 - smoothstep(-0.555, -0.33, source_position.y))
   * smoothstep(0.02, 0.115, source_position.x) * smoothstep(0.08, 0.27, source_position.z);
  float jaw = smoothstep(falcon_face.w - 0.15, falcon_face.w - 0.045, source_position.z)
   * (1.0 - smoothstep(falcon_face.z + 0.005, falcon_face.z + 0.060, source_position.y));
  VERTEX.y -= jaw * falcon_pose.z;
  vec2 angle = falcon_pose.xy * neck;
  VERTEX.xz = rotated(VERTEX.xz - vec2(0.0, hinge.y), angle.y) + vec2(0.0, hinge.y);
  VERTEX.yz = rotated(VERTEX.yz - hinge, angle.x) + hinge;
  VERTEX.yz += breast * falcon_body.xy;
  VERTEX.yz += toe * falcon_foot;
  float feather = smoothstep(0.48, 0.68, -source_position.z)
   * (1.0 - smoothstep(0.12, 0.20, abs(source_position.x)));
  float pump = feather * falcon_body.z;
  vec2 rump = vec2(-0.45, -0.50);
  VERTEX.yz = rotated(VERTEX.yz - rump, pump) + rump;
  NORMAL.xz = rotated(NORMAL.xz, angle.y);
  TANGENT.xz = rotated(TANGENT.xz, angle.y);
  BINORMAL.xz = rotated(BINORMAL.xz, angle.y);
  NORMAL.yz = rotated(NORMAL.yz, angle.x + pump);
  TANGENT.yz = rotated(TANGENT.yz, angle.x + pump);
  BINORMAL.yz = rotated(BINORMAL.yz, angle.x + pump);
 }

 if (raptor_tail != vec2(0.0)) {
  float rear = smoothstep(raptor_native_wings ? 0.14 : 0.35,
   raptor_native_wings ? 0.35 : 0.79, -source_position.z);
  float tail = rear * (1.0 - smoothstep(0.14, 0.29, abs(source_position.x)));
  float turn = tail * raptor_tail.x;
  VERTEX.xz = rotated(VERTEX.xz, turn);
  VERTEX.x *= 1.0 + tail * raptor_tail.y;
  NORMAL.xz = rotated(NORMAL.xz, turn);
  TANGENT.xz = rotated(TANGENT.xz, turn);
  BINORMAL.xz = rotated(BINORMAL.xz, turn);
 }
 if (call_lift > 0.0 && !cervid_fit && !bear_fit && !beaver_fit && !crane_fit && owl_kind==0 && rodent_form!=1 && ground_bird_kind==0 && feline_kind!=2) {
  // Raise the bill or muzzle in time with the call while the feet stay planted.
  float head = smoothstep(call_neck.x, call_neck.y, VERTEX.y);
  if (lower_call_jaw) {
   // The porcupine moves its lower muzzle before each tooth contact.
   head = (1.0 - head) * smoothstep(0.24, 0.43, VERTEX.y - floor_y);
  }
  if (call_muzzle_range.x < call_muzzle_range.y) {
   head *= smoothstep(call_muzzle_range.x, call_muzzle_range.y, VERTEX.z);
  }
  float pitch = -call_pitch * call_lift * head * (1.0 - falcon_pose.w);
  vec2 neck = call_neck.xz;
  VERTEX.yz = rotated(VERTEX.yz - neck, pitch) + neck;
  NORMAL.yz = rotated(NORMAL.yz, pitch);
  TANGENT.yz = rotated(TANGENT.yz, pitch);
  BINORMAL.yz = rotated(BINORMAL.yz, pitch);
 }
 if (insect_profile > 0) {
  float side = sign(source_position.x);
  float span = abs(source_position.x);
  float wing = smoothstep(insect_wing_span.x, insect_wing_span.y, span);
  float stroke = 0.0;
  float sweep = 0.0;
  float feather = 0.0;
  vec3 hinge = vec3(side * insect_hinge.x,insect_hinge.yz);
  vec4 pose = mix(insect_left,insect_right,step(0.0,side));
  if (insect_profile < 4) {
   // The three scans have different wing planes. A fitted mask protects
   // the eyes, thorax and long legs while the translucent wing deforms.
   if (insect_profile == 1) {
    wing *= smoothstep(-0.191,-0.023,source_position.y)
     * (1.0 - smoothstep(0.065,0.284,source_position.z));
   } else if (insect_profile == 2) {
    float plane = abs(source_position.y - 0.351);
    wing *= (1.0 - smoothstep(0.028,0.067,plane))
     * (1.0 - smoothstep(-0.049,0.155,source_position.z));
   } else {
    float plane = 0.432 + 0.144 * source_position.z;
    wing *= (1.0 - smoothstep(0.045,0.097,abs(source_position.y-plane)))
     * smoothstep(0.249,0.330,source_position.y)
     * (1.0 - smoothstep(-0.170,0.023,source_position.z));
   }
   stroke = side * pose.x * wing;
   sweep = side * pose.z * wing;
   feather = pose.w * wing * smoothstep(0.20,0.58,span);
   float grounded = (1.0-insect_limbs.x) * wing;
   if (insect_profile==1) {
    // The bee scan starts with its wings lifted. Rotate them down and
    // back at rest so they stack above the abdomen.
    feather -= .73 * grounded;
   }
   // Feather about the wing's span after orienting the wing chord.
   VERTEX.yz = rotated(VERTEX.yz - hinge.yz, feather) + hinge.yz;
   VERTEX.xz = rotated(VERTEX.xz - hinge.xz, sweep) + hinge.xz;
   VERTEX.xy = rotated(VERTEX.xy - hinge.xy, stroke) + hinge.xy;
   if (insect_profile==1) {
    VERTEX.z = mix(VERTEX.z,hinge.z + (VERTEX.z-hinge.z)*0.88,grounded);
   }
   NORMAL.yz = rotated(NORMAL.yz, feather);
   TANGENT.yz = rotated(TANGENT.yz, feather);
   BINORMAL.yz = rotated(BINORMAL.yz, feather);
   NORMAL.xz = rotated(NORMAL.xz, sweep);
   TANGENT.xz = rotated(TANGENT.xz, sweep);
   BINORMAL.xz = rotated(BINORMAL.xz, sweep);
   NORMAL.xy = rotated(NORMAL.xy, stroke);
   TANGENT.xy = rotated(TANGENT.xy, stroke);
   BINORMAL.xy = rotated(BINORMAL.xy, stroke);

   float lower_y = insect_profile == 1 ? -0.28 : -0.10;
   float leg_width = insect_profile == 1 ? 0.28 : 0.21;
   float legs = smoothstep(leg_width,leg_width + 0.15,span)
    * (1.0 - smoothstep(lower_y - 0.12,lower_y,source_position.y)) * (1.0 - wing);
   float front_leg = smoothstep(0.04,0.49,source_position.z);
   VERTEX.x *= 1.0 - legs * (0.19*insect_limbs.x - 0.052*insect_limbs.y);
   VERTEX.y += legs * (0.16*insect_limbs.x - 0.23*insect_limbs.y);
   VERTEX.z += legs * 0.13*insect_limbs.y * (0.39 + 0.61*front_leg);
   if (insect_profile==2 && fly_groom>0.0) {
    // Fold the original front legs around two fitted joints. Reflect the
    // calculation across the centerline and leave the four planted feet alone.
    vec3 original = vec3(abs(source_position.x),source_position.yz);
    float foreleg = smoothstep(0.383,0.532,original.z)*smoothstep(0.124,0.179,original.x)
     *(1.0-smoothstep(-0.101,0.112,original.y));
    float shin = 1.0-smoothstep(fly_knee.y-0.054,fly_knee.y+0.043,original.y);
    mat3 thigh_rotation = side<0.0 ? fly_thigh_left : fly_thigh_right;
    mat3 shin_rotation = side<0.0 ? fly_shin_left : fly_shin_right;
    vec3 bent = side<0.0 ? fly_fold_left : fly_fold_right;
    vec3 upper = fly_hip + thigh_rotation*(original-fly_hip);
    vec3 lower = bent + shin_rotation*(original-fly_knee);
    vec3 folded = mix(upper,lower,shin);
    folded.x *= side;
    float weight = foreleg*fly_groom;
    VERTEX = mix(VERTEX,folded,weight);
    vec3 reflection = vec3(side,1.0,1.0);
    vec3 across = NORMAL*reflection;
    NORMAL = normalize(mix(NORMAL,mix(thigh_rotation*across,shin_rotation*across,shin)*reflection,weight));
    across = TANGENT*reflection;
    TANGENT = normalize(mix(TANGENT,mix(thigh_rotation*across,shin_rotation*across,shin)*reflection,weight));
    BINORMAL = normalize(cross(NORMAL,TANGENT))*sign(dot(BINORMAL,cross(NORMAL,TANGENT)));
   }
   // Fore and hind legs on one side recover with the middle leg on the
   // other side. The step weight is zero until the player moves on land.
   float middle = step(-0.095,source_position.z)*(1.0-step(0.255,source_position.z));
   float beat = insect_step.x + PI*abs(step(0.0,side)-middle);
   VERTEX.z += legs*insect_step.y*0.097*sin(beat);
   VERTEX.y += legs*insect_step.y*0.073*max(0.0,cos(beat));
   if (insect_profile==1) {
    // The pollen press flexes the lower hind leg, with the abdomen and other legs still driven by flight.
    float hind = smoothstep(0.247,0.401,span)*(1.0-smoothstep(-0.126,-0.043,source_position.z)) *
     (1.0-smoothstep(-0.315,-0.258,source_position.y));
    float compression = mix(bee_pollen_press.x,bee_pollen_press.y,step(0.0,side))*hind;
    vec3 knee = vec3(side*bee_hind_knee.x,bee_hind_knee.yz);
    float pitch = -0.13*compression;
    float curl = -side*compression;
    VERTEX.yz = rotated(VERTEX.yz-knee.yz,pitch)+knee.yz;
    VERTEX.xy = rotated(VERTEX.xy-knee.xy,curl)+knee.xy;
    NORMAL.yz = rotated(NORMAL.yz,pitch);
    TANGENT.yz = rotated(TANGENT.yz,pitch);
    BINORMAL.yz = rotated(BINORMAL.yz,pitch);
    NORMAL.xy = rotated(NORMAL.xy,curl);
    TANGENT.xy = rotated(TANGENT.xy,curl);
    BINORMAL.xy = rotated(BINORMAL.xy,curl);
    float signal = smoothstep(0.39,0.88,-source_position.z) * (1.0-wing);
    VERTEX.x += (1.0-insect_limbs.x)*insect_limbs.w*0.17*signal;
   } else {
    float probe = smoothstep(0.70,0.89,source_position.z) * (1.0-smoothstep(-0.12,0.035,source_position.y));
    VERTEX.y -= insect_limbs.z * 0.092 * probe;
   }
  } else {
   // The moth and swallowtail wings use the XY plane. The hindwing lags
   // the forewing, so the tails follow a softer arc than the leading edge.
   float rear = 1.0 - smoothstep(-0.12,0.24,source_position.y);
   float trailing_tip = smoothstep(0.24,0.68,-source_position.y);
   wing = max(wing,trailing_tip*rear*smoothstep(0.024,0.123,span)*.88);
   wing *= 1.0-smoothstep(0.44,0.63,source_position.y)*(1.0-smoothstep(0.21,0.39,span));
   if (insect_profile == 4) {
    // The narrow textured hindwing tails run alongside the abdomen in bind space.
    // Twist along each curved tail's own axis before moving it with the hindwing.
    float lengthwise = smoothstep(0.161,0.608,-source_position.y);
    float tail = lengthwise*smoothstep(0.035,0.073,span)*(1.0-smoothstep(0.142,0.193,span));
    float trailing = pow(tail,1.21)*luna_tail_motion.y;
    float local_cycle = luna_tail_motion.x-2.20*lengthwise+side*(0.39+0.29*luna_tail_motion.z);
    vec2 tail_axis = vec2(side*mix(0.109,0.093,lengthwise),mix(0.036,0.041,lengthwise));
    float roll = side*1.07*sin(local_cycle)*trailing;
    VERTEX.xz = rotated(VERTEX.xz-tail_axis,roll)+tail_axis;
    VERTEX.x += side*0.029*sin(local_cycle-0.71)*trailing;
    VERTEX.z += 0.098*cos(local_cycle)*trailing;
    NORMAL.xz = rotated(NORMAL.xz,roll);
    TANGENT.xz = rotated(TANGENT.xz,roll);
    BINORMAL.xz = rotated(BINORMAL.xz,roll);
    wing = max(wing,0.88*tail);
    rear = max(rear,tail);
   }
   if (insect_profile == 7) {
    wing = CUSTOM0.y;
    rear = CUSTOM0.x;
    monarch_hind = rear;
    if (checkerspot_fit) {
     float front = smoothstep(0.37,0.86,span) * (1.0 - rear);
     float apex = front * smoothstep(0.16,0.54,source_position.y);
     VERTEX.x -= side * (0.081 * apex + 0.024 * front);
     VERTEX.y -= 0.070 * apex;
     VERTEX.y += 0.037 * rear * smoothstep(0.21,0.66,span);
    }
   }
   if (insect_profile == 6) {
    // Trim the long hook at the atlas forewing tip and retain the original wing membrane.
    float auricle = smoothstep(0.298,0.422,source_position.y) *
     (1.0-smoothstep(-0.025,0.077,source_position.z)) * (1.0-smoothstep(0.11,0.202,span));
    wing *= 1.0-auricle;
    float tip = smoothstep(0.60,0.94,span)*smoothstep(0.112,0.258,source_position.y);
    VERTEX.x -= side*0.060*tip;
    VERTEX.y += 0.040*tip - 0.019*rear*wing;
   }
   stroke = side*mix(pose.x,pose.y,rear)*wing;
   sweep = -side*pose.z*wing;
   feather = pose.w*wing*(smoothstep(0.31,0.85,span)*0.62+trailing_tip*0.53);
   VERTEX.xy = rotated(VERTEX.xy - hinge.xy,sweep) + hinge.xy;
   VERTEX.yz = rotated(VERTEX.yz - hinge.yz,feather) + hinge.yz;
   VERTEX.xz = rotated(VERTEX.xz - hinge.xz,stroke) + hinge.xz;
   NORMAL.xy = rotated(NORMAL.xy,sweep);
   TANGENT.xy = rotated(TANGENT.xy,sweep);
   BINORMAL.xy = rotated(BINORMAL.xy,sweep);
   NORMAL.yz = rotated(NORMAL.yz,feather);
   TANGENT.yz = rotated(TANGENT.yz,feather);
   BINORMAL.yz = rotated(BINORMAL.yz,feather);
   NORMAL.xz = rotated(NORMAL.xz,stroke);
   TANGENT.xz = rotated(TANGENT.xz,stroke);
   BINORMAL.xz = rotated(BINORMAL.xz,stroke);
   if (insect_profile == 4) {
    // Articulate the stock feet on the underside without deforming the wing membrane.
    float tarsi = (1.0-smoothstep(-0.152,-0.064,source_position.z))*
     smoothstep(0.059,0.102,span)*(1.0-smoothstep(0.20,0.27,span))*
     smoothstep(-0.103,-0.042,source_position.y)*(1.0-smoothstep(0.27,0.39,source_position.y));
    float tuck = insect_limbs.x*(1.0-insect_limbs.y);
    float footfall = insect_step.x+PI*abs(step(0.0,side)-step(0.093,source_position.y));
    VERTEX.x *= 1.0-0.29*tarsi*tuck;
    VERTEX.y += tarsi*(0.073*insect_limbs.y-0.035*tuck+0.063*insect_step.y*sin(footfall));
    VERTEX.z += tarsi*(0.075*tuck-0.027*insect_limbs.y+0.058*insect_step.y*max(0.0,cos(footfall)));
   }
   float antenna = smoothstep(0.391,0.605,source_position.y)
    * (1.0-smoothstep(0.15,0.26,span));
   VERTEX.x += side*insect_limbs.z*antenna*.16;
   VERTEX.z -= insect_limbs.z*antenna*.094;
  }
  insect_membrane = wing;
 } else if (motion == 1 && fish_swim) {
  // Rotate only the membrane outside the pectoral root. The fin on the
  // inside of a turn can brake while the other fin stays closer to neutral.
  float side = sign(source_position.x);
  float outward = smoothstep(fish_pectoral.x, fish_pectoral.x + fish_pectoral.w, abs(source_position.x));
  float fore_aft = smoothstep(fish_fin_mask.x, fish_fin_mask.x + 0.087, source_position.z)
   * (1.0 - smoothstep(fish_fin_mask.y - 0.045, fish_fin_mask.y, source_position.z));
  float membrane = outward * fore_aft * (1.0 - smoothstep(fish_fin_mask.z - 0.045, fish_fin_mask.z, source_position.y));
  float spine_scrape = max(0.0, pectoral_sweep * side);
  float fin = mix(fish_fin_angles.x, fish_fin_angles.y, step(0.0, side));
  if (fish_whiskers) {
   // The fin blade lies outside the original pectoral root and below the gills.
   membrane = smoothstep(0.195,0.247,abs(source_position.x)) *
    smoothstep(0.214,0.242,source_position.z) *
    (1.0-smoothstep(0.416,0.451,source_position.z)) *
    (1.0-smoothstep(-0.130,-0.082,source_position.y));
   fin *= 1.0-smoothstep(0.03,0.27,spine_scrape);
  }
  float sweep = side * membrane * (fin + 0.88 * spine_scrape);
  vec2 fin_root = vec2(side * fish_pectoral.x, fish_pectoral.z);
  VERTEX.xz = rotated(VERTEX.xz - fin_root, sweep) + fin_root;
  float trim = side * membrane * fin * 0.34;
  vec2 joint = vec2(fin_root.x, fish_pectoral.y);
  VERTEX.xy = rotated(VERTEX.xy - joint, trim) + joint;
  NORMAL.xz = rotated(NORMAL.xz, sweep);
  TANGENT.xz = rotated(TANGENT.xz, sweep);
  BINORMAL.xz = rotated(BINORMAL.xz, sweep);
  NORMAL.xy = rotated(NORMAL.xy, trim);
  TANGENT.xy = rotated(TANGENT.xy, trim);
  BINORMAL.xy = rotated(BINORMAL.xy, trim);

  // The bass and pike scans have open mouths. Move the lower jaw
  // around its scanned hinge while leaving the upper lip and eyes still.
  if (fish_jaw.w != 0.0) {
   float chin = 1.0 - smoothstep(fish_jaw.z - 0.015, fish_jaw.z + 0.006, source_position.y);
   float hinge = smoothstep(fish_jaw.y - 0.025, fish_jaw.y + 0.098, source_position.z);
   float angle = fish_jaw.w * chin * hinge * (1.0 - fish_gape);
   VERTEX.yz = rotated(VERTEX.yz - fish_jaw.xy, angle) + fish_jaw.xy;
   NORMAL.yz = rotated(NORMAL.yz, angle);
   TANGENT.yz = rotated(TANGENT.yz, angle);
   BINORMAL.yz = rotated(BINORMAL.yz, angle);
  }
  // Associate each vertex with a cross-section of the swimming fish.
  // The section axes follow the integrated spine so that the tail bends
  // without extending the model length or pulling the snout off its mark.
  float section = clamp((0.69 - source_position.z) / 0.21, 0.0, 8.0);
  int a = int(floor(section));
  int b = min(a + 1, 8);
  vec4 frame = mix(fish_spine[a], fish_spine[b], fract(section));
  float tilt = atan(frame.z, frame.w);
  float gill = 1.0 - smoothstep(0.028, 0.148, abs(source_position.z - fish_gill_z));
  gill *= (1.0 - smoothstep(0.12, 0.24, abs(source_position.y + 0.048))) * smoothstep(0.041, 0.118, abs(source_position.x));
  VERTEX.x += side * fish_breath * gill * 0.026;
  if (bass_suction.x > 0.0 || bass_suction.y > 0.0) {
   // Expand the fitted throat and opercula behind the opening lip. The
   // upper lip moves forward, while the eyes and the crown stay in place.
   float lip = smoothstep(0.746,0.935,source_position.z);
   float upper = lip * smoothstep(-0.077,0.027,source_position.y);
   VERTEX.z += upper*fish_gape*0.045;
   VERTEX.y += upper*fish_gape*0.025;
   float throat = smoothstep(0.392,0.559,source_position.z) *
    (1.0-smoothstep(0.714,0.885,source_position.z)) *
    (1.0-smoothstep(-0.156,-0.055,source_position.y));
   VERTEX.y -= throat*bass_suction.x*0.072;
   VERTEX.x += side*(throat*bass_suction.x*0.025+gill*bass_suction.y*0.067);
   VERTEX.z -= gill*bass_suction.y*0.023;
  }
  if (sturgeon_fit) {
   // The four original barbels hang between the snout and the mouth.
   float barbel = smoothstep(0.679,0.704,source_position.z)*(1.0-smoothstep(0.744,0.769,source_position.z));
   barbel *= 1.0-smoothstep(-0.246,-0.139,source_position.y);
   VERTEX.x += barbel*(0.055*sturgeon_sift.z+0.14*fish_barbel_motion);
   VERTEX.z -= barbel*(0.069*sturgeon_sift.x+0.19*abs(fish_barbel_motion));
   VERTEX.y += barbel*0.023*sturgeon_sift.x;
   float ventral = 1.0-smoothstep(-0.136,-0.074,source_position.y);
   float oval = length(vec2(source_position.x/0.090,(source_position.z-0.612)/0.072));
   float lip = ventral*(1.0-smoothstep(0.66,1.25,oval));
   VERTEX.y -= sturgeon_sift.y*lip*mix(0.078,0.106,smoothstep(0.12,0.67,oval));
   VERTEX.z += sturgeon_sift.y*lip*0.039;
  }
  if (pike_fins.x > 0.0 || pike_fins.y > 0.0) {
   // The original dorsal and anal fins stand above and below the rear flank.
   float rear = smoothstep(-0.632,-0.541,source_position.z)*(1.0-smoothstep(-0.365,-0.261,source_position.z));
   float spine = mix(0.112,0.199,smoothstep(-0.59,-0.35,source_position.z));
   float ray_height = max(0.0,abs(source_position.y)-spine);
   float rise = rear*ray_height*(0.31*pike_fins.x+0.17*pike_fins.y);
   VERTEX.y += sign(source_position.y)*rise;
   VERTEX.z -= rise*0.24;
   float tail_lobe = smoothstep(0.036,0.175,abs(source_position.y))*smoothstep(0.735,0.935,-source_position.z);
   VERTEX.y += source_position.y*0.11*tail_lobe*pike_fins.y;
  }
  if (fish_whiskers) {
   float whisker = smoothstep(0.19, 0.35, abs(source_position.x)) * smoothstep(0.59, 0.84, source_position.z);
   VERTEX.z -= abs(fish_barbel_motion) * whisker * 0.39;
   VERTEX.y += fish_barbel_motion * whisker * side * 0.49;
  }
  // Pectoral sweeps have already changed local z. Retain that movement
  // in the cross-section instead of flattening the fins into its plane.
  vec2 offset = vec2(VERTEX.x,VERTEX.z - source_position.z);
  VERTEX.xz = frame.xy + rotated(offset, tilt) + vec2(0.0, max(0.0, source_position.z - 0.69));
  NORMAL.xz = rotated(NORMAL.xz, tilt);
  TANGENT.xz = rotated(TANGENT.xz, tilt);
  BINORMAL.xz = rotated(BINORMAL.xz, tilt);
 } else if (motion == 1) {
  // The fish face +Z in their source meshes, with flex increasing toward the tail.
  float tail = max(0.0, 0.25 - VERTEX.z);
  VERTEX.x += amount * tail * tail;
  float turn = atan(2.0 * amount * tail);
  NORMAL.xz = rotated(NORMAL.xz, turn);
  TANGENT.xz = rotated(TANGENT.xz, turn);
  BINORMAL.xz = rotated(BINORMAL.xz, turn);
 } else if (motion == 2) {
  // Wings are authored in the XY plane with the backs toward +Z.
  float side = sign(VERTEX.x);
  float hinge = side * 0.078;
  float angle = side * amount * smoothstep(0.055, 0.16, abs(VERTEX.x));
  VERTEX.xz = rotated(VERTEX.xz - vec2(hinge, 0.0), angle) + vec2(hinge, 0.0);
  NORMAL.xz = rotated(NORMAL.xz, angle);
  TANGENT.xz = rotated(TANGENT.xz, angle);
  BINORMAL.xz = rotated(BINORMAL.xz, angle);
 } else if (motion == 3) {
  // The straightened source keeps its ring UVs. Scale the radius by the local axial strain.
  float u = clamp(source_position.z/1.895+0.5,0.0,1.0);
  float wave = worm_fitted.x + 8.230973*u;
  float strain = 1.0+0.378*worm_fitted.y*cos(wave);
  float radius = inversesqrt(strain)*(1.0+0.15*worm_fitted.z);
  float nose = smoothstep(0.70,1.0,u);
  float side = 0.069*sin(5.6*u+worm_fitted.x)*worm_fitted.y+
   0.15*sin(4.2*u)*worm_fitted.z+0.085*nose*worm_fitted.w;
  VERTEX.x = radius*source_position.x+side;
  VERTEX.z = source_position.z*(1.0-0.31*worm_fitted.z)+0.087*worm_fitted.y*sin(wave)+0.098*nose*worm_fitted.w;
  float above = max(0.0,source_position.y-floor_y);
  VERTEX.y = floor_y+radius*above+0.046*nose*worm_fitted.w;
  float turn = atan(0.203*cos(5.6*u+worm_fitted.x)*worm_fitted.y+0.332*cos(4.2*u)*worm_fitted.z);
  NORMAL.xz = rotated(NORMAL.xz,-turn);
  TANGENT.xz = rotated(TANGENT.xz,-turn);
  BINORMAL.xz = rotated(BINORMAL.xz,-turn);
 } else if (motion == 4) {
  // The head follows the feeding motion, with the blend ending at the chest.
  float neck = smoothstep(0.06, 0.51, VERTEX.y) * smoothstep(-0.22, 0.24, VERTEX.z);
  neck *= 1.0-max(mallard_preen.z,smoothstep(0.02,0.46,goose_warning.x));
  float nod = amount * neck;
  vec2 neck_root = vec2(0.10, 0.34);
  VERTEX.yz = rotated(VERTEX.yz - neck_root, nod) + neck_root;
  VERTEX.xz = rotated(VERTEX.xz, second * neck);
  NORMAL.yz = rotated(NORMAL.yz, nod);
  NORMAL.xz = rotated(NORMAL.xz, second * neck);
  TANGENT.yz = rotated(TANGENT.yz, nod);
  TANGENT.xz = rotated(TANGENT.xz, second * neck);
  BINORMAL.yz = rotated(BINORMAL.yz, nod);
  BINORMAL.xz = rotated(BINORMAL.xz, second * neck);
  if (forage_bend > 0.0) {
   float reach = forage_bend *
    smoothstep(forage_mask.x, forage_mask.y, source_position.y) *
    smoothstep(forage_mask.z, forage_mask.w, source_position.z);
   VERTEX.yz = rotated(VERTEX.yz - forage_joint, reach) + forage_joint;
   NORMAL.yz = rotated(NORMAL.yz, reach);
   TANGENT.yz = rotated(TANGENT.yz, reach);
   BINORMAL.yz = rotated(BINORMAL.yz, reach);
  }
  if (mallard_preen.z > 0.0) {
   // Preserve the whole skull and bill while the twist blends down the neck.
   float bend = smoothstep(0.196, 0.428, source_position.y) *
    smoothstep(0.050, 0.225, source_position.z);
   vec3 hinge = vec3(0.0, 0.570, 0.460);
   vec3 head = VERTEX-hinge;
   head.yz = rotated(head.yz,mallard_preen.x);
   head.xz = rotated(head.xz,mallard_preen.y);
   VERTEX = mix(VERTEX,head+hinge+mallard_preen_shift,bend);
   NORMAL.yz = rotated(NORMAL.yz,mallard_preen.x*bend);
   NORMAL.xz = rotated(NORMAL.xz,mallard_preen.y*bend);
   TANGENT.yz = rotated(TANGENT.yz,mallard_preen.x*bend);
   TANGENT.xz = rotated(TANGENT.xz,mallard_preen.y*bend);
   BINORMAL.yz = rotated(BINORMAL.yz,mallard_preen.x*bend);
   BINORMAL.xz = rotated(BINORMAL.xz,mallard_preen.y*bend);
  }
  if (goose_warning.x > 0.0) {
   // Fold the long neck forward. Counter-rotate the skull to keep the bill aimed.
   vec2 neck_base = vec2(0.154,0.439);
   vec2 skull = vec2(0.749,0.659);
   vec2 bill_hinge = vec2(0.699,0.777);
   float seam = goose_bill_seam(source_position.z);
   float lower_bill = smoothstep(0.768,0.826,source_position.z) *
    (1.0-smoothstep(seam-0.006,seam+0.006,source_position.y));
   float jaw = goose_warning.z*lower_bill;
   VERTEX.yz = rotated(VERTEX.yz-bill_hinge,jaw)+bill_hinge;
   float neck_bend = smoothstep(0.155,0.632,source_position.y)*smoothstep(0.246,0.419,source_position.z);
   float pitch = goose_warning.x*neck_bend;
   float level = goose_warning.y*smoothstep(0.596,0.697,source_position.y)*smoothstep(0.432,0.574,source_position.z);
   vec2 head_center = rotated(skull-neck_base,goose_warning.x)+neck_base;
   VERTEX.yz = rotated(VERTEX.yz-neck_base,pitch)+neck_base;
   VERTEX.yz = rotated(VERTEX.yz-head_center,level)+head_center;
   float aim = goose_warning.w*neck_bend;
   VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,neck_base.y),aim)+vec2(0.0,neck_base.y);
   NORMAL.yz = rotated(NORMAL.yz,pitch+level+jaw);
   TANGENT.yz = rotated(TANGENT.yz,pitch+level+jaw);
   BINORMAL.yz = rotated(BINORMAL.yz,pitch+level+jaw);
   NORMAL.xz = rotated(NORMAL.xz,aim);
   TANGENT.xz = rotated(TANGENT.xz,aim);
   BINORMAL.xz = rotated(BINORMAL.xz,aim);
  }
  if (webbed_feet) {
   float side = sign(source_position.x);
   vec4 step_pose = side>0.0 ? web_foot_near : web_foot_far;
   float leg = (1.0-smoothstep(web_mask.x,web_mask.y,source_position.y)) *
    smoothstep(web_mask.z,web_mask.z+0.069,abs(source_position.x)) *
    (1.0-smoothstep(web_mask.w*0.76,web_mask.w,abs(source_position.z-web_ankle.z)));
   float toes = leg*(1.0-smoothstep(web_ankle.y-0.013,web_ankle.y+0.073,source_position.y));
   web_texture = toes;
   float toe_angle = step_pose.z*toes;
   VERTEX.yz = rotated(VERTEX.yz-web_ankle.yz,toe_angle)+web_ankle.yz+step_pose.yx*leg;
   VERTEX.x = mix(VERTEX.x,side*web_ankle.x,step_pose.w*toes);
   NORMAL.yz = rotated(NORMAL.yz,toe_angle);
   TANGENT.yz = rotated(TANGENT.yz,toe_angle);
   BINORMAL.yz = rotated(BINORMAL.yz,toe_angle);
  }
 } else if (owl_kind>0) {
  vec3 rests = source_position;
  vec3 track = mix(owl_left,owl_right,step(0.0,rests.x));
  float z_step = abs(rests.z-owl_sole.z);
  float legs = (1.0-smoothstep(owl_ankle.x+0.047,owl_ankle.x+0.206,rests.y))*
   (1.0-smoothstep(0.123,0.245,z_step))*smoothstep(0.020,0.079,abs(rests.x));
  float claws = (1.0-smoothstep(owl_ankle.x-0.036,owl_ankle.x+0.033,rests.y))*legs;
  vec2 talon = rotated(rests.yz-owl_ankle,track.z)+owl_ankle+track.yx;
  vec2 shin = rests.yz+track.yx*legs;
  float lower = owl_face.z;
  float full = owl_face.w;
  float mask = smoothstep(lower,full,rests.y+0.33*(rests.z-owl_face.y));
  float cheek = smoothstep(owl_bill.y,owl_bill.z-0.023,rests.z)*
   (1.0-smoothstep(owl_bill.x,owl_bill.x+0.066,rests.y))*
   smoothstep(owl_bill.x-0.137,owl_bill.x-0.049,rests.y)*
   (1.0-smoothstep(0.033,0.092,abs(rests.x)));
  float tuft = float(owl_kind==2)*smoothstep(0.752,0.912,rests.y)*
   smoothstep(0.131,0.251,abs(rests.x));
  VERTEX.y += 0.143*owl_tufts*tuft-0.086*owl_head.w*cheek;
  VERTEX.x += sign(rests.x)*0.038*owl_tufts*tuft;
  if (owl_kind==2 && owl_conceal.y>0.0) {
   // Fold the surrounding face into a slit, preserving the source iris and feathers.
   float eye_level = mix(0.478,0.485,step(0.0,rests.x));
   vec2 eye = vec2((abs(rests.x)-0.145)/0.081,(rests.y-eye_level)/0.083);
   float lids = (1.0-smoothstep(0.79,1.62,length(eye))) *
    smoothstep(0.450,0.510,rests.z)*smoothstep(0.039,0.081,abs(rests.x));
   VERTEX.y -= (0.89*(rests.y-eye_level)+0.013)*lids*owl_conceal.y;
  }
  vec2 hinge = owl_face.xy;
  VERTEX.yz = rotated(VERTEX.yz-hinge,owl_head.x*mask)+hinge;
  VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,hinge.y),owl_head.y*mask)+vec2(0.0,hinge.y);
  VERTEX.xy = rotated(VERTEX.xy-vec2(0.0,hinge.x),owl_head.z*mask)+vec2(0.0,hinge.x);
  float core = smoothstep(owl_sole.y+0.092,owl_hip.x+0.141,rests.y);
  VERTEX.yz = rotated(VERTEX.yz-owl_hip,owl_torso.x*core)+owl_hip;
  VERTEX.y += owl_torso.y*core-owl_torso.z*mask;
  VERTEX.yz = mix(VERTEX.yz,mix(shin,talon,claws),legs);

  float feathers = (1.0-smoothstep(owl_tail.y-0.198,owl_tail.y+0.040,rests.z))*
   (1.0-smoothstep(owl_tail.x-0.095,owl_tail.x+0.081,rests.y));
  float tail_pitch = owl_torso.w*feathers;
  VERTEX.yz = rotated(VERTEX.yz-owl_tail,tail_pitch)+owl_tail;
  float bend = mix(owl_head.x*mask+owl_torso.x*core,track.z,claws)+tail_pitch;
  NORMAL.yz = rotated(NORMAL.yz,bend);
  TANGENT.yz = rotated(TANGENT.yz,bend);
  BINORMAL.yz = rotated(BINORMAL.yz,bend);
  NORMAL.xz = rotated(NORMAL.xz,owl_head.y*mask);
  TANGENT.xz = rotated(TANGENT.xz,owl_head.y*mask);
  BINORMAL.xz = rotated(BINORMAL.xz,owl_head.y*mask);
  NORMAL.xy = rotated(NORMAL.xy,owl_head.z*mask);
  TANGENT.xy = rotated(TANGENT.xy,owl_head.z*mask);
  BINORMAL.xy = rotated(BINORMAL.xy,owl_head.z*mask);
  if (owl_kind==2 && owl_conceal.x>0.0) {
   // Taper the feathered body above the feet. The talons stay on their contact points.
   float posture = smoothstep(owl_ankle.x+0.074,-0.338,rests.y)*(1.0-legs)*owl_conceal.x;
   float crown = smoothstep(0.060,0.49,rests.y);
   VERTEX.x *= 1.0-posture*mix(0.30,0.13,crown);
   VERTEX.z = mix(VERTEX.z,0.045+(VERTEX.z-0.045)*0.82,posture*(1.0-0.62*crown));
   VERTEX.y += mix(0.087,0.179,crown)*posture;
   float angle = owl_conceal.z*smoothstep(owl_ankle.x+0.075,-0.338,rests.y)*(1.0-legs);
   vec2 pivot = vec2(0.0,0.045);
   VERTEX.xz = rotated(VERTEX.xz-pivot,angle)+pivot;
   NORMAL.xz = rotated(NORMAL.xz,angle);
   TANGENT.xz = rotated(TANGENT.xz,angle);
   BINORMAL.xz = rotated(BINORMAL.xz,angle);
  }
 } else if (ground_bird_kind>0) {
  float side = sign(source_position.x);
  vec3 track = mix(ground_bird_left,ground_bird_right,step(0.0,side));
  vec2 foot = ground_bird_sole.yz;
  vec2 knee = ground_bird_knee;
  float leg_center = mix(knee.y,ground_bird_ankle.y,1.0-smoothstep(foot.x,foot.x+0.25,source_position.y));
  float toes = 1.0-smoothstep(foot.x+0.04,foot.x+0.155,source_position.y);
  float fore_aft = abs(source_position.z-mix(leg_center,foot.y,toes))/ground_bird_leg_width;
  float along = 1.0-smoothstep(mix(0.127,0.262,toes),mix(0.245,0.360,toes),fore_aft);
  float influence = along*smoothstep(0.039,0.098,abs(source_position.x))*
   (1.0-smoothstep(knee.x+0.018,knee.x+0.154,source_position.y));
  vec2 leg = foot-knee;
  vec2 target = leg+track.yx;
  vec2 direction = normalize(leg);
  float leg_turn = atan(leg.x*target.y-leg.y*target.x,dot(leg,target));
  vec2 limb = VERTEX.yz-knee;
  limb += direction*dot(limb,direction)*(length(target)/length(leg)-1.0);
  VERTEX.yz = mix(VERTEX.yz,rotated(limb,leg_turn)+knee,influence);
  float curl = track.z+ground_bird_toe_curl;
  vec2 claws = rotated(source_position.yz-ground_bird_ankle,curl)+ground_bird_ankle+track.yx;
  VERTEX.yz = mix(VERTEX.yz,claws,toes*influence);

  float crown = smoothstep(ground_bird_crest.z,ground_bird_crest.w,source_position.y)*
   (1.0-smoothstep(ground_bird_crest.y,ground_bird_crest.y+0.22,source_position.z));
  float crest_lift = ground_bird_action.y*crown;
  if (ground_bird_kind == 3) {
   // Raise the original feather tips or lay them back against the crown.
   // The forehead and cheek retain their source silhouette.
   float tuft = smoothstep(ground_bird_crest.z,ground_bird_crest.w,source_position.y)*
    (1.0-smoothstep(0.525,0.647,source_position.z))*
    (1.0-smoothstep(0.043,0.120,abs(source_position.x)));
   float raised = clamp(ground_bird_action.y,0.0,1.0);
   float fold = tuft*(1.0-raised);
   float length_above_root = max(0.0,source_position.y-ground_bird_crest.x);
   float lift = 0.10*raised*tuft;
   VERTEX.x *= 1.0-0.12*fold;
   VERTEX.yz = rotated(VERTEX.yz-ground_bird_crest.xy,lift)+ground_bird_crest.xy;
   float flat_top = ground_bird_crest.x+0.046+0.185*length_above_root;
   VERTEX.y = mix(VERTEX.y,min(VERTEX.y,flat_top),fold);
   VERTEX.z -= (0.59*length_above_root+0.018)*fold;
   crest_lift = lift-0.62*fold;
  } else {
   VERTEX.yz = rotated(VERTEX.yz-ground_bird_crest.xy,crest_lift)+ground_bird_crest.xy;
  }
  float mandible = (1.0-smoothstep(ground_bird_bill.x,ground_bird_bill.y,source_position.y))*
   smoothstep(ground_bird_bill.z,ground_bird_bill.w-0.09,source_position.z);
  float open = ground_bird_action.x*mandible;
  vec2 jaw = vec2(ground_bird_bill.x,ground_bird_bill.z);
  VERTEX.yz = rotated(VERTEX.yz-jaw,open)+jaw;

  vec2 neck = ground_bird_neck.xy;
  float peak = smoothstep(ground_bird_neck.z,ground_bird_neck.w,source_position.y);
  float nod = ground_bird_head.x*peak;
  float turn = ground_bird_head.z*peak;
  VERTEX.yz = rotated(VERTEX.yz-neck,nod)+neck;
  VERTEX.z += ground_bird_head.y*peak;
  VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,neck.y),turn)+vec2(0.0,neck.y);
  float listening = robin_head_tilt*peak;
  VERTEX.xy = rotated(VERTEX.xy-vec2(0.0,neck.x),listening)+vec2(0.0,neck.x);
  NORMAL.xy = rotated(NORMAL.xy,listening);
  TANGENT.xy = rotated(TANGENT.xy,listening);
  BINORMAL.xy = rotated(BINORMAL.xy,listening);
  float rectrices = (1.0-smoothstep(ground_bird_tail.y-0.26,ground_bird_tail.y,source_position.z))*
   (1.0-smoothstep(ground_bird_tail.x-0.019,ground_bird_tail.x+0.072,source_position.y));
  float lift_tail = ground_bird_action.z*rectrices;
  VERTEX.yz = rotated(VERTEX.yz-ground_bird_tail,lift_tail)+ground_bird_tail;
  float breast = smoothstep(ground_bird_hip.x-0.066,ground_bird_hip.x+0.24,source_position.y);
  float mantle = breast*(1.0-peak)*(1.0-rectrices);
  VERTEX.x *= 1.0 + ground_bird_ruffle*mantle;
  VERTEX.y += 0.32*ground_bird_ruffle*mantle;
  float neck_reach = mix(ground_bird_torso_lean,1.0,smoothstep(-0.34,0.631,source_position.y));
  float tip_body = ground_bird_head.w*breast*neck_reach;
  VERTEX.yz = rotated(VERTEX.yz-ground_bird_hip,tip_body)+ground_bird_hip;
  VERTEX.y -= ground_bird_action.w*peak;
  float bend = mix(leg_turn,curl,toes)*influence+crest_lift+open+nod+lift_tail+tip_body;
  NORMAL.yz = rotated(NORMAL.yz,bend);
  TANGENT.yz = rotated(TANGENT.yz,bend);
  BINORMAL.yz = rotated(BINORMAL.yz,bend);
  NORMAL.xz = rotated(NORMAL.xz,turn);
  TANGENT.xz = rotated(TANGENT.xz,turn);
  BINORMAL.xz = rotated(BINORMAL.xz,turn);
  if (ground_bird_kind==4 && bluebird_preen.z>0.0) {
   // Keep the shoulder in place. The crown and bill follow the neck turn.
   vec3 hinge = vec3(0.0,0.480,0.507);
   float face = smoothstep(0.332,0.607,source_position.y) *
    mix(smoothstep(0.185,0.498,source_position.z),1.0,smoothstep(0.55,0.67,source_position.y));
   vec2 preen = bluebird_preen.xy*face;
   VERTEX.yz = rotated(VERTEX.yz-hinge.yz,preen.x)+hinge.yz;
   VERTEX.xz = rotated(VERTEX.xz-hinge.xz,preen.y)+hinge.xz;
   VERTEX += bluebird_preen_shift*face;
   NORMAL.yz = rotated(NORMAL.yz,preen.x);
   TANGENT.yz = rotated(TANGENT.yz,preen.x);
   BINORMAL.yz = rotated(BINORMAL.yz,preen.x);
   NORMAL.xz = rotated(NORMAL.xz,preen.y);
   TANGENT.xz = rotated(TANGENT.xz,preen.y);
   BINORMAL.xz = rotated(BINORMAL.xz,preen.y);
  }
  if (ground_bird_kind==6) {
   // Keep the claws where the stride places them as the rump drops.
   float torso = smoothstep(-0.844,-0.25,source_position.y);
   float bank = torso*quail_dust.y;
   vec2 balance = vec2(0.0,-0.36);
   VERTEX.xy = rotated(VERTEX.xy-balance,bank)+balance;
   VERTEX.y -= 0.31*quail_dust.x*torso;
   // Open the outer edge of the folded wing along the original flank.
   float flank = mantle*smoothstep(0.19,0.49,abs(source_position.x))*
    (1.0-smoothstep(0.19,0.53,source_position.z));
   float fan = mix(quail_dust.z,quail_dust.w,step(0.0,side))*flank;
   vec2 wing = vec2(side*0.23,0.09);
   float spread = -side*fan*0.60;
   VERTEX.xy = rotated(VERTEX.xy-wing,spread)+wing;
   NORMAL.xy = rotated(NORMAL.xy,bank+spread);
   TANGENT.xy = rotated(TANGENT.xy,bank+spread);
   BINORMAL.xy = rotated(BINORMAL.xy,bank+spread);
  }
 } else if (motion == 5) {
  // A shallow body turn keeps the planted feet in place during a lookout.
  float tilt = amount * smoothstep(-0.37, 0.43, VERTEX.y) +
   alert_turn * smoothstep(0.25, 0.59, VERTEX.y) * (1.0 - falcon_pose.w);
  VERTEX.xz = rotated(VERTEX.xz, tilt);
  NORMAL.xz = rotated(NORMAL.xz, tilt);
  TANGENT.xz = rotated(TANGENT.xz, tilt);
  BINORMAL.xz = rotated(BINORMAL.xz, tilt);

 } else if (arthropod_kind > 0) {
  // The fitted skin carries a discrete leg index and the influence from hip to toe.
  int leg_id = int(CUSTOM0.x);
  float weight = CUSTOM0.y;
  float reach = arthropod_reach[leg_id] * weight;
  float lift = arthropod_lift[leg_id] * weight;
  if (arthropod_kind == 11) {
   bool web = abs(orb_action.x)>0.5;
   float pinned = float(leg_id==orb_foot);
   vec3 stroke = web ? vec3(reach*orb_action.x,lift,0.0) : vec3(0.0,lift,reach);
   VERTEX += stroke*(1.0-orb_action.y*pinned)+orb_displacement*weight*pinned;
  } else {
   VERTEX.zy += vec2(reach*arthropod_forward,lift);
  }
  if (arthropod_kind == 2) {
   float toes = (1.0-smoothstep(-0.50,-0.15,source_position.y))*weight*beetle_tuck;
   VERTEX.x -= source_position.x*0.33*toes;
   VERTEX.y += 0.24*toes;
   VERTEX.z -= 0.075*toes;
  } else if (arthropod_kind == 3) {
   float toes = (1.0-smoothstep(-0.346,-0.085,source_position.y))*weight*beetle_tuck;
   float stowed_x = sign(source_position.x)*0.245;
   VERTEX.x = mix(VERTEX.x,stowed_x,toes*0.93);
   VERTEX.y += 0.205*toes;
   VERTEX.z = mix(VERTEX.z,clamp(source_position.z,-0.62,0.40),toes*0.87);
  }
  float flex = lift * 0.78;
  NORMAL.yz = rotated(NORMAL.yz,flex);
  TANGENT.yz = rotated(TANGENT.yz,flex);
  BINORMAL.yz = rotated(BINORMAL.yz,flex);
  float head = smoothstep(0.47,0.76,source_position.z) * (1.0-smoothstep(0.12,0.28,abs(source_position.x)));
  if (arthropod_kind == 12) {
   float side = sign(source_position.x);
   float abdomen = (1.0-smoothstep(-0.31,0.18,source_position.z))*(1.0-weight);
   float flank = smoothstep(0.068,0.247,abs(source_position.x))*abdomen;
   VERTEX.x += side*0.044*flank*cicada_pose.x;
   VERTEX.y += abdomen*(0.083*cicada_pose.x+0.034*cicada_pose.z);
   VERTEX.z -= 0.028*abdomen*cicada_pose.x;
   float mouth = smoothstep(0.64,0.98,source_position.z)*(1.0-weight)*
    (1.0-smoothstep(0.026,0.20,abs(source_position.x)));
   VERTEX.y -= 0.029*mouth*cicada_pose.y;
   VERTEX.z += 0.018*mouth*cicada_pose.y;
   VERTEX.x -= 0.131*side*weight*cicada_pose.z;
   VERTEX.y += 0.244*weight*cicada_pose.z;
   // The wing casing is fused to the source abdomen. Pull the casing
   // into a tapered dorsal surface as the separate flying panels unfold.
   float roof = (1.0-smoothstep(-0.38,0.19,source_position.z))*
    smoothstep(-0.16,0.11,source_position.y+0.54*abs(source_position.x));
   float tail = max(0.0,-0.22-source_position.z);
   float taper = smoothstep(0.29,1.06,tail);
   float flatten = max(roof,smoothstep(0.47,0.79,tail))*cicada_pose.w;
   VERTEX.x *= 1.0-(0.13+0.78*taper)*flatten;
   VERTEX.y = mix(VERTEX.y,0.17-0.21*taper,flatten*0.87);
   VERTEX.z += (0.42*tail+0.11*tail*tail)*flatten;
  } else if (arthropod_kind == 11) {
   // The two short pedipalps work independently of the long, weight-bearing legs.
   float palp = smoothstep(0.136,0.228,source_position.z)*
    smoothstep(0.029,0.052,abs(source_position.x))*(1.0-smoothstep(0.105,0.146,abs(source_position.x)))*
    (1.0-smoothstep(-0.047,0.038,source_position.y))*(1.0-weight);
   VERTEX.x -= sign(source_position.x)*0.062*orb_action.z*palp;
   VERTEX.y += 0.025*orb_action.z*palp;
  } else if (arthropod_kind == 10) {
   if (leg_id%4 == 0) {
    float side = sign(source_position.x);
    float grooming = float(mantis_groom.x == side);
    float elbow = (mantis_pose.y+grooming*mantis_groom.z)*CUSTOM0.z*smoothstep(0.0,0.65,weight);
    float shoulder_weight = smoothstep(0.0,0.53,weight);
    float shoulder = (mantis_pose.x+grooming*mantis_groom.y)*shoulder_weight;
    VERTEX.yz = rotated(VERTEX.yz-mantis_joint.zw,elbow)+mantis_joint.zw;
    VERTEX.yz = rotated(VERTEX.yz-mantis_joint.xy,shoulder)+mantis_joint.xy;
    VERTEX.x -= side*0.145*weight*clamp(-mantis_pose.x*1.35,0.0,1.0);
    NORMAL.yz = rotated(NORMAL.yz,elbow+shoulder);
    TANGENT.yz = rotated(TANGENT.yz,elbow+shoulder);
    BINORMAL.yz = rotated(BINORMAL.yz,elbow+shoulder);
    float inward = grooming*side*mantis_groom.w*shoulder_weight;
    vec2 hip = vec2(side*0.103,mantis_joint.y);
    VERTEX.xz = rotated(VERTEX.xz-hip,inward)+hip;
    NORMAL.xz = rotated(NORMAL.xz,inward);
    TANGENT.xz = rotated(TANGENT.xz,inward);
    BINORMAL.xz = rotated(BINORMAL.xz,inward);
   }
   float face = smoothstep(0.48,0.63,source_position.y)*
    (1.0-smoothstep(0.136,0.202,abs(source_position.x)))*(1.0-weight);
   float yaw = mantis_pose.z*face;
   float nod = mantis_pose.w*face;
   VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,0.303),yaw)+vec2(0.0,0.303);
   VERTEX.yz = rotated(VERTEX.yz-vec2(0.595,0.303),nod)+vec2(0.595,0.303);
   float mandible = smoothstep(0.402,0.512,source_position.z)*face;
   VERTEX.y -= 0.046*mantis_mouth*mandible;
   NORMAL.xz = rotated(NORMAL.xz,yaw);
   TANGENT.xz = rotated(TANGENT.xz,yaw);
   BINORMAL.xz = rotated(BINORMAL.xz,yaw);
   NORMAL.yz = rotated(NORMAL.yz,nod);
   TANGENT.yz = rotated(TANGENT.yz,nod);
   BINORMAL.yz = rotated(BINORMAL.yz,nod);
  } else if (arthropod_kind==8 || arthropod_kind==9) {
   bool weevil = arthropod_kind==8;
   vec2 joint = weevil ? vec2(0.113,0.438) : vec2(0.063,0.565);
   float side = sign(source_position.x);
   float face = smoothstep(weevil ? 0.37 : 0.48,weevil ? 0.66 : 0.75,source_position.z)*(1.0-weight);
   float sweep = side<0.0 ? arthropod_action.x : arthropod_action.y;
   vec2 palp_root = vec2(side*(weevil ? 0.084 : 0.14),weevil ? 0.465 : 0.716);
   float feeler = smoothstep(weevil ? 0.10 : 0.174,weevil ? 0.228 : 0.34,abs(source_position.x))*
    smoothstep(weevil ? 0.49 : 0.77,weevil ? 0.74 : 1.05,source_position.z)*(1.0-weight);
   VERTEX.xz = rotated(VERTEX.xz-palp_root,0.33*sweep*feeler)+palp_root;
   float pitch = plant_feeder_pose.x*face;
   float turn = plant_feeder_pose.y*face;
   VERTEX.yz = rotated(VERTEX.yz-joint,pitch)+joint;
   VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,joint.y),turn)+vec2(0.0,joint.y);
   if (!weevil) {
    float rear = (1.0-smoothstep(-0.43,0.07,source_position.z))*(1.0-weight);
    float twist = aphid_kick*rear*0.124;
    VERTEX.xy = rotated(VERTEX.xy-vec2(0.0,0.06),twist)+vec2(0.0,0.06);
    float striking_foot = float(leg_id%4==2)*step(0.0,side*aphid_kick)*weight;
    VERTEX.x += striking_foot*0.144*aphid_kick;
    NORMAL.xy = rotated(NORMAL.xy,twist);
    TANGENT.xy = rotated(TANGENT.xy,twist);
    BINORMAL.xy = rotated(BINORMAL.xy,twist);
   }
   NORMAL.yz = rotated(NORMAL.yz,pitch);
   TANGENT.yz = rotated(TANGENT.yz,pitch);
   BINORMAL.yz = rotated(BINORMAL.yz,pitch);
   NORMAL.xz = rotated(NORMAL.xz,turn);
   TANGENT.xz = rotated(TANGENT.xz,turn);
   BINORMAL.xz = rotated(BINORMAL.xz,turn);
  } else if (arthropod_kind >= 5) {
   float forward = arthropod_forward;
   float along = source_position.z*forward;
   float angle = 0.0;
   int pair = leg_id%4;
   if (pair == 2) {
    vec2 hinge = orthoptera_joint.zw*vec2(1.0,forward);
    float knee = orthoptera_spring.y*CUSTOM0.z*weight*forward;
    VERTEX.yz = rotated(VERTEX.yz-hinge,knee)+hinge;
    vec2 hip = orthoptera_joint.xy*vec2(1.0,forward);
    float thigh = orthoptera_spring.x*smoothstep(0.0,0.55,weight)*forward;
    VERTEX.yz = rotated(VERTEX.yz-hip,thigh)+hip;
    angle = knee+thigh;
   } else {
    VERTEX.z += 0.16*orthoptera_spring.z*weight*forward;
    VERTEX.y += 0.13*orthoptera_spring.z*weight;
   }
   VERTEX.y -= orthoptera_spring.w*(1.0-weight);
   if (orthoptera_wings.x > 0.0 || orthoptera_wings.y > 0.0) {
    float cricket = float(arthropod_kind==7);
    float center = mix(-0.075,-0.215,cricket);
    float shield = smoothstep(center-0.08,center+0.04,source_position.y) *
     (1.0-smoothstep(0.06,0.28,along))*(1.0-weight);
    float open = shield*(mix(0.23,0.44,cricket)*orthoptera_wings.x -
     (0.045+0.055*step(0.0,source_position.x))*orthoptera_wings.y)*forward;
    vec2 hinge = vec2(center,0.175*forward);
    VERTEX.yz = rotated(VERTEX.yz-hinge,open)+hinge;
    angle += open;
   }
   NORMAL.yz = rotated(NORMAL.yz,angle);
   TANGENT.yz = rotated(TANGENT.yz,angle);
   BINORMAL.yz = rotated(BINORMAL.yz,angle);
   float feeler = smoothstep(0.22,0.59,source_position.y)*(1.0-weight);
   if (arthropod_kind==5) feeler *= smoothstep(0.66,0.91,along);
   if (arthropod_kind==6) feeler *= smoothstep(0.34,0.60,along);
   float sweep = source_position.x<0.0 ? arthropod_action.x : arthropod_action.y;
   VERTEX.x += sweep*feeler*(arthropod_kind==5 ? 0.09 : 0.21);
   VERTEX.y += feeler*abs(sweep)*0.05;
   float muzzle = smoothstep(0.26,0.48,along+float(arthropod_kind==5)*-0.23) *
    (1.0-feeler)*(1.0-weight)*(1.0-smoothstep(0.13,0.22,abs(source_position.x)));
   VERTEX.y -= 0.048*muzzle*arthropod_action.z;
  } else if (arthropod_kind == 4) {
   // The short pedipalps work near the mouth during a feed, below the eyes.
   float palp = head * (1.0-smoothstep(-0.11,0.01,source_position.y));
   VERTEX.x -= sign(source_position.x) * palp * arthropod_action.z * 0.075;
   VERTEX.y += palp * arthropod_action.z * 0.058;
  } else {
   float base_z = arthropod_kind == 1 ? 0.63 : (arthropod_kind == 2 ? 0.85 : 0.77);
   float antenna_y = arthropod_kind == 1 ? 0.22 : (arthropod_kind == 2 ? -0.19 : 0.04);
   float feeler = smoothstep(base_z,0.94,source_position.z) *
    smoothstep(antenna_y,antenna_y+0.09,source_position.y)*(1.0-weight);
   float sweep = source_position.x<0.0 ? arthropod_action.x : arthropod_action.y;
   VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,base_z),feeler*sweep*0.56)+vec2(0.0,base_z);
   if (arthropod_kind == 3) {
    float tip = smoothstep(0.63,0.89,source_position.z)*smoothstep(-0.065,0.105,source_position.y);
    VERTEX.x = mix(VERTEX.x,source_position.x*0.51,tip*beetle_feeler_tuck);
    VERTEX.y -= 0.105*tip*beetle_feeler_tuck;
    VERTEX.z -= 0.19*tip*beetle_feeler_tuck;
   }
   VERTEX.y -= arthropod_action.z * head * (1.0-weight) * 0.058;
   if (arthropod_kind > 1) {
    float shield = smoothstep(-0.17,0.04,source_position.y) *
     (1.0-smoothstep(0.25,0.57,source_position.z));
    float tilt = 0.14*arthropod_action.w*shield;
    VERTEX.xy = rotated(VERTEX.xy,tilt);
    NORMAL.xy = rotated(NORMAL.xy,tilt);
    TANGENT.xy = rotated(TANGENT.xy,tilt);
    BINORMAL.xy = rotated(BINORMAL.xy,tilt);
   }
  }
 } else if (motion == 6) {
  // A low amplitude alternating stride is restricted to the outside of the legs.
  float leg = smoothstep(0.17, 0.64, abs(VERTEX.x)) * (1.0 - smoothstep(-0.38, 0.02, VERTEX.y));
  float stride = amount + VERTEX.z * 7.0 + step(0.0, VERTEX.x) * 3.14159;
  VERTEX.z += 0.085 * motion_weight * leg * sin(stride);
  VERTEX.y += 0.075 * motion_weight * leg * max(0.0, cos(stride));
  if (stridulation > 0.0) {
   // The katydid works the raised forewings while standing still.
   float cover = smoothstep(0.015, 0.15, VERTEX.y) * (1.0 - smoothstep(-0.18, 0.08, VERTEX.z));
   float twist = sign(VERTEX.x) * 0.075 * stridulation * cover;
   VERTEX.xy = rotated(VERTEX.xy, twist);
   NORMAL.xy = rotated(NORMAL.xy, twist);
   TANGENT.xy = rotated(TANGENT.xy, twist);
   BINORMAL.xy = rotated(BINORMAL.xy, twist);
  }
 } else if (mouse_fit) {
  // The baked quadruped pose carries the paws. The source seated pose
  // shares its hind sole, so the mouse can rise without lifting the root.
  float sit = mouse_paws.x;
  float grip = mouse_paws.y;
  int foot = int(CUSTOM2.x);
  float limb = CUSTOM2.y;
  float sole = CUSTOM2.z;
  float head = CUSTOM2.w;
  float side = sign(source_position.x);
  float tail_u = CUSTOM0.w;
  float tail_mask = CUSTOM1.w;
  float fore = float(foot<2);
  vec3 planted = VERTEX;
  planted.y += limb*mouse_lift[foot]+(1.0-limb)*(1.0-tail_mask)*
    smoothstep(-0.844,-0.55,source_position.y)*mouse_paws.z;
  planted.z += limb*mouse_reach[foot];
  planted.x += tail_mask*pow(tail_u,1.25)*mouse_tail.y;
  planted.y += tail_mask*tail_u*mouse_tail.x;
  vec3 seated = CUSTOM0.xyz;
  vec2 held = rotated(seated.yz-mouse_arm_root,-0.92*grip)+mouse_arm_root;
  held += vec2(0.063+0.014*mouse_look.z*sole,0.133)*grip;
  float arm = fore*smoothstep(0.10,0.77,limb);
  seated.yz = mix(seated.yz,held,arm);
  seated.x -= 0.087*side*arm*grip;
  VERTEX = mix(planted,seated,sit);
  NORMAL = normalize(mix(NORMAL,CUSTOM1.xyz,sit));
  float tilt = mouse_look.x*head;
  float yaw = mouse_look.y*head;
  VERTEX.yz = rotated(VERTEX.yz-mouse_neck.yz,tilt)+mouse_neck.yz;
  VERTEX.xz = rotated(VERTEX.xz-mouse_neck.xz,yaw)+mouse_neck.xz;
  float muzzle = smoothstep(mouse_neck.z+0.20,mouse_neck.z+0.41,VERTEX.z)*head;
  float lower_lip = (1.0-smoothstep(mouse_neck.y+0.035,mouse_neck.y+0.14,VERTEX.y))*muzzle;
  VERTEX.y -= 0.037*mouse_look.z*lower_lip;
  VERTEX.z += 0.014*mouse_look.w*muzzle*(0.16+0.84*sit);
  NORMAL.yz = rotated(NORMAL.yz,tilt);
  NORMAL.xz = rotated(NORMAL.xz,yaw);
  TANGENT.yz = rotated(TANGENT.yz,tilt);
  TANGENT.xz = rotated(TANGENT.xz,yaw);
  TANGENT = normalize(TANGENT-NORMAL*dot(TANGENT,NORMAL));
  BINORMAL = normalize(cross(NORMAL,TANGENT));

 } else if (forager_fit) {
  float fore = step(bear_fit ? -0.16 : 0.23,source_position.z);
  int foot = int(step(0.0,source_position.x))+2*int(1.0-fore);
  vec4 joint = mix(forager_rear,forager_front,fore);
  float h = source_position.y-floor_y;
  float paw = 1.0-smoothstep(0.060,0.172,h);
  float center = mix(joint.w,joint.y,paw);
  float pad_width = bear_fit ? 1.73 : 1.0;
  float along = 1.0-smoothstep(0.108,0.245,abs(source_position.z-center)/pad_width);
  float weight = smoothstep(0.045,0.090,abs(source_position.x))*along*
   (1.0-smoothstep(joint.z+0.012,joint.z+0.248,source_position.y));
  vec2 hinge = joint.zw;
  vec2 sole = vec2(floor_y,joint.y);
  vec2 leg = sole-hinge;
  vec2 shift = vec2(forager_lift[foot],forager_reach[foot]);
  vec2 axis = normalize(leg);
  vec2 target = leg+shift;
  float angle = atan(leg.x*target.y-leg.y*target.x,dot(leg,target));
  vec2 limb = VERTEX.yz-hinge;
  limb += axis*dot(limb,axis)*(length(target)/length(leg)-1.0);
  VERTEX.yz = mix(VERTEX.yz,rotated(limb,angle)+hinge,weight);
  float curl = forager_curl[foot];
  vec2 pad = rotated(source_position.yz-sole,curl)+sole+shift;
  VERTEX.yz = mix(VERTEX.yz,pad,paw*weight);
  if (raccoon_fit && fore>0.5) {
   float side = sign(source_position.x);
   float digit = smoothstep(joint.y-0.021,joint.y+0.069,source_position.z)*paw;
   VERTEX.x += side*raccoon_paws[foot]*weight;
   VERTEX.x += (source_position.x-side*joint.x)*raccoon_paws[foot+2]*0.30*digit*weight;
  }
  float trunk = mix(forager_chest.y,forager_chest.x,smoothstep(-0.14,0.46,source_position.z));
  float upper = smoothstep(joint.z-0.015,joint.z+0.22,source_position.y);
  VERTEX.y += upper*trunk;
  VERTEX.x += upper*bear_pose.x;

  vec2 neck = forager_neck.xy;
  float muzzle_plane = source_position.z;
  if (bear_fit) {
   // The ear and forehead move with the muzzle. The sloped seam runs down to the throat.
   muzzle_plane += 0.36*(source_position.y-0.28);
  }
  float muzzle = smoothstep(forager_neck.z,forager_neck.w,muzzle_plane)*smoothstep(0.20,0.40,h);
  if (rodent_form>0 || bear_fit) {
   float lip = (1.0-smoothstep(0.055,0.145,length(source_position.yz-forager_mouth.yz)))*
    (1.0-smoothstep(forager_mouth.y,forager_mouth.y+0.055,source_position.y));
   float jaw = bear_fit ? 0.088*bear_pose.z : 0.043*forager_chew;
   VERTEX.y -= jaw*lip;
  }
  float tilt = (forager_head.x-0.17*call_lift*float(rodent_form==1))*muzzle;
  float glance = (forager_head.y+0.39*alert_turn)*muzzle;
  VERTEX.yz = rotated(VERTEX.yz-neck,tilt)+neck;
  VERTEX.y -= (bear_pose.y+skunk_grub_drop)*muzzle;
  VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,neck.y),glance)+vec2(0.0,neck.y);

  // Lower the skunk's already-raised source plume at ease. The tail blend
  // ends above the rear legs and carries the original fur markings.
  vec2 rump = forager_tail.xy;
  float tail = (1.0-smoothstep(forager_tail.w,rump.y,source_position.z))*
   smoothstep(forager_tail.z,forager_tail.z+0.136,source_position.y);
  float pitch = forager_tail_pose.x*tail;
  float sweep = forager_tail_pose.y*tail;
  VERTEX.yz = rotated(VERTEX.yz-rump,pitch)+rump;
  VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,rump.y),sweep)+vec2(0.0,rump.y);
  float bend = mix(angle,curl,paw)*weight+tilt+pitch;
  NORMAL.yz = rotated(NORMAL.yz,bend);
  TANGENT.yz = rotated(TANGENT.yz,bend);
  BINORMAL.yz = rotated(BINORMAL.yz,bend);
  NORMAL.xz = rotated(NORMAL.xz,glance+sweep);
  TANGENT.xz = rotated(TANGENT.xz,glance+sweep);
  BINORMAL.xz = rotated(BINORMAL.xz,glance+sweep);
  if (bear_fit && bear_stand.x > 0.0) {
   // Keep the hind soles on their source contacts while the upper haunch follows the pelvis.
   vec2 pelvis = vec2(0.050,-0.573);
   vec2 shoulder = vec2(0.222,0.273);
   vec2 head_hinge = vec2(0.241,0.497);
   float rise = bear_stand.x/1.31;
   vec2 shift = vec2(0.109,-0.038)*rise;
   float torso = max(smoothstep(-0.547,-0.167,source_position.y),smoothstep(-0.370,-0.020,source_position.z));
   float arm = (1.0-smoothstep(-0.277,0.222,source_position.y))*
    smoothstep(-0.045,0.216,source_position.z)*smoothstep(0.10,0.21,abs(source_position.x));
   // Let the heavy paws hang from the wrists as the forearms fold.
   float wrist_weight = arm*(1.0-smoothstep(-0.628,-0.492,source_position.y));
   float wrist_roll = 1.06*rise*wrist_weight;
   vec2 wrist = vec2(-0.583,0.331);
   VERTEX.yz = rotated(VERTEX.yz-wrist,wrist_roll)+wrist;
   float fold_arm = bear_stand.y*arm;
   VERTEX.yz = rotated(VERTEX.yz-shoulder,fold_arm)+shoulder;
   VERTEX.x += sign(source_position.x)*0.025*arm*rise;
   float rear = -bear_stand.x*torso;
   VERTEX.yz = rotated(VERTEX.yz-pelvis,rear)+pelvis+shift*torso;
   float skull = smoothstep(0.36,0.67,source_position.z+0.28*(source_position.y-0.28));
   vec2 raised_hinge = rotated(head_hinge-pelvis,-bear_stand.x)+pelvis+shift;
   float level = bear_stand.z*skull;
   float watch = bear_stand.w*skull;
   VERTEX.yz = rotated(VERTEX.yz-raised_hinge,level)+raised_hinge;
   VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,raised_hinge.y),watch)+vec2(0.0,raised_hinge.y);
   NORMAL.yz = rotated(NORMAL.yz,wrist_roll+fold_arm+rear+level);
   TANGENT.yz = rotated(TANGENT.yz,wrist_roll+fold_arm+rear+level);
   BINORMAL.yz = rotated(BINORMAL.yz,wrist_roll+fold_arm+rear+level);
   NORMAL.xz = rotated(NORMAL.xz,watch);
   TANGENT.xz = rotated(TANGENT.xz,watch);
   BINORMAL.xz = rotated(BINORMAL.xz,watch);
  }
  if (rodent_form==1 && groundhog_sit>0.0) {
   vec3 upright = CUSTOM0.xyz;
   vec3 up_normal = CUSTOM1.xyz;
   float watch = smoothstep(0.23,0.61,upright.y);
   float flick = (groundhog_watch.y-0.18*call_lift)*watch;
   float scan = groundhog_watch.x*watch;
   vec2 snout = vec2(0.59,-0.039);
   upright.yz = rotated(upright.yz-snout,flick)+snout;
   up_normal.yz = rotated(up_normal.yz,flick);
   upright.xz = rotated(upright.xz-vec2(0.0,snout.y),scan)+vec2(0.0,snout.y);
   up_normal.xz = rotated(up_normal.xz,scan);
   float paw_mask = smoothstep(0.197,0.254,abs(CUSTOM0.x))*smoothstep(-0.045,0.010,CUSTOM0.z)*
    (1.0-smoothstep(0.167,0.317,CUSTOM0.y))*smoothstep(-0.20,-0.06,CUSTOM0.y);
   float paw_sit = mix(groundhog_paw_sit.x,groundhog_paw_sit.y,step(0.0,CUSTOM0.x));
   // Blend each original wrist as its paw comes down onto the walking sole.
   vec2 wrist = vec2(0.111,-0.038);
   upright.yz = rotated(upright.yz-wrist,-0.37*paw_mask*paw_sit)+wrist;
   up_normal.yz = rotated(up_normal.yz,-0.37*paw_mask*paw_sit);
   float upright_mix = mix(groundhog_sit,paw_sit,paw_mask);
   VERTEX = mix(VERTEX,upright,upright_mix);
   NORMAL = normalize(mix(NORMAL,up_normal,upright_mix));
   TANGENT = normalize(TANGENT-NORMAL*dot(TANGENT,NORMAL));
   BINORMAL = normalize(cross(NORMAL,TANGENT));
  }
 } else if (cervid_fit) {
  float fore = step(-0.215,source_position.z);
  int foot = int(step(0.0,source_position.x))+int(1.0-fore)*2;
  vec4 joint = mix(cervid_hind,cervid_fore,fore);
  float y = source_position.y;
  float h = y-floor_y;
  float lateral = smoothstep(0.025,0.048,abs(source_position.x));
  float low = 1.0-smoothstep(0.12,0.31,h);
  float center_z = mix(joint.w,joint.y,low);
  float along = 1.0-smoothstep(mix(0.135,0.103,low),mix(0.29,0.169,low),abs(source_position.z-center_z));
  float leg = lateral*along*(1.0-smoothstep(joint.z+0.095,joint.z+0.37,y));
  vec2 sole = vec2(floor_y,joint.y);
  vec2 hinge = joint.zw;
  vec2 span = sole-hinge;
  vec2 offset = vec2(cervid_lift[foot],cervid_reach[foot]);
  vec2 axis = normalize(span);
  vec2 bent = span+offset;
  float angle = atan(span.x*bent.y-span.y*bent.x,dot(span,bent));
  vec2 segment = VERTEX.yz-hinge;
  segment += axis*dot(segment,axis)*(length(bent)/length(span)-1.0);
  VERTEX.yz = mix(VERTEX.yz,rotated(segment,angle)+hinge,leg);
  // Keep the hoof block rigid and level through stance, with flex on recovery.
  float toe = 1.0-smoothstep(0.067,0.178,h);
  float roll = cervid_curl[foot];
  vec2 planted = rotated(source_position.yz-sole,roll)+sole+offset;
  VERTEX.yz = mix(VERTEX.yz,planted,toe*leg);
  // Spread the broad hoof tip under load while leaving the ankle and dewclaws in place.
  if (caribou_fit) {
   float hoof_axis = sign(source_position.x)*joint.x;
   float hoof_tip = toe*leg*smoothstep(joint.y-0.072,joint.y+0.046,source_position.z);
   VERTEX.x += (source_position.x-hoof_axis)*0.24*cervid_load[foot]*hoof_tip;
  }
  float twist = mix(angle,roll,toe)*leg;
  float torso = smoothstep(joint.z-0.055,joint.z+0.33,y);
  VERTEX.y += mix(cervid_trunk.y,cervid_trunk.x,smoothstep(-0.50,0.30,source_position.z))*torso;

  vec2 neck = cervid_neck.xy;
  float throat = smoothstep(cervid_neck.z,cervid_neck.w,y)*
   smoothstep(neck.y-0.21,neck.y+0.07,source_position.z);
  float crown = smoothstep(cervid_neck.w-0.035,cervid_neck.w+0.027,y);
  // The head, ears and antlers follow one rotation above the neck.
  float neck_weight = max(throat,crown);
  float tip = neck_weight*(cervid_head.x-call_lift*call_pitch*float(!elk_bugle_fit));
  float glance = (0.49*alert_turn+cervid_head.y)*neck_weight;
  float lips = (1.0-smoothstep(0.055,0.171,abs(source_position.z-cervid_muzzle.x)))*
   (1.0-smoothstep(cervid_muzzle.y,cervid_muzzle.y+0.040,y));
  VERTEX.y -= cervid_head.z*lips;
  float bugle_weight = 0.0;
  float jaw_angle = 0.0;
  if (elk_bugle_fit) {
   // Carry the rack with the skull while the neck extends from the shoulder.
   float face = smoothstep(0.492,0.639,source_position.z)*smoothstep(0.104,0.166,y);
   bugle_weight = max(neck_weight,face);
   tip += elk_bugle_pose.x*bugle_weight;
   float lower = smoothstep(0.578,0.666,source_position.z)*(1.0-smoothstep(0.166,0.198,y));
   jaw_angle = elk_bugle_pose.z*lower;
   vec2 jaw = vec2(0.208,0.553);
   VERTEX.yz = rotated(VERTEX.yz-jaw,jaw_angle)+jaw;
   float throat_fur = smoothstep(0.179,0.314,source_position.z)*
    (1.0-smoothstep(0.487,0.611,source_position.z))*smoothstep(-0.156,-0.035,y)*
    (1.0-smoothstep(0.251,0.397,y));
   VERTEX.x *= 1.0+0.28*elk_bugle_pose.w*throat_fur;
  }
  VERTEX.yz = rotated(VERTEX.yz-neck,tip)+neck;
  VERTEX.yz += vec2(-1.0,0.43)*cervid_head.w*neck_weight*neck_weight;
  VERTEX.yz += vec2(0.84,0.52)*elk_bugle_pose.y*bugle_weight*bugle_weight;
  vec2 swivel = vec2(0.0,neck.y);
  VERTEX.xz = rotated(VERTEX.xz-swivel,glance)+swivel;
  NORMAL.yz = rotated(NORMAL.yz,tip+twist+jaw_angle);
  TANGENT.yz = rotated(TANGENT.yz,tip+twist+jaw_angle);
  BINORMAL.yz = rotated(BINORMAL.yz,tip+twist+jaw_angle);
  NORMAL.xz = rotated(NORMAL.xz,glance);
  TANGENT.xz = rotated(TANGENT.xz,glance);
  BINORMAL.xz = rotated(BINORMAL.xz,glance);
 } else if (feline_kind > 0) {
  float fore = step(0.0,source_position.z);
  int side = int(step(0.0,source_position.x));
  int foot = side+int(1.0-fore)*2;
  vec4 joint = mix(feline_hind,feline_front,fore);
  float height = 1.0-smoothstep(joint.z,joint.z+0.36,source_position.y);
  float lateral = smoothstep(0.024,0.071,abs(source_position.x));
  float along = 1.0-smoothstep(joint.w*0.65,joint.w,abs(source_position.z-joint.y));
  float pad = height*lateral*along;
  float toes = pad*(1.0-smoothstep(floor_y+0.055,joint.z+0.04,source_position.y));
  vec2 sole = vec2(floor_y,joint.y);
  vec2 upper = vec2(joint.z+0.49,joint.y-mix(0.0,0.058,fore));
  vec2 span = sole-upper;
  vec2 offset = vec2(feline_lift[foot],feline_reach[foot]);
  vec2 desired_axis = span+offset;
  float hinge_angle = atan(span.x*desired_axis.y-span.y*desired_axis.x,dot(span,desired_axis));
  vec2 axis = normalize(span);
  vec2 limb = VERTEX.yz-upper;
  limb += axis*dot(limb,axis)*(length(desired_axis)/length(span)-1.0);
  VERTEX.yz = mix(VERTEX.yz,rotated(limb,hinge_angle)+upper,pad);
  // Keep the pads level under load while the shank pivots above the wrist.
  float roll = (feline_curl[foot]*0.76-hinge_angle)*toes;
  vec2 contact = sole+offset;
  VERTEX.yz = rotated(VERTEX.yz-contact,roll)+contact;
  if (feline_kind==2) {
   float relaxed_toes = 1.0-smoothstep(0.012,0.11,feline_lift[foot]);
   VERTEX.x += (source_position.x-mix(-joint.x,joint.x,float(side)))*0.15*toes*relaxed_toes;
  }
  float bob = smoothstep(-0.51,0.48,source_position.z);
  float trunk = mix(feline_trunk.y,feline_trunk.x,bob)+feline_trunk.z*sin(PI*bob);
  float shoulder = (1.0-smoothstep(0.04,0.28,abs(source_position.z-0.38))) *
   smoothstep(-0.10,0.21,source_position.y)*lateral;
  VERTEX.y += trunk*(1.0-pad)+feline_shoulders[side]*shoulder;
  VERTEX.y += feline_trunk.w*smoothstep(0.41,0.79,source_position.z);
  float ear_tip = smoothstep(feline_ear.x,feline_ear.y,source_position.y)*
   (1.0-smoothstep(0.11,0.21,abs(source_position.z-feline_ear.z)))*lateral;
  float ear_turn = -feline_ears[side]*ear_tip;
  vec2 ear_hinge = feline_ear.xz;
  VERTEX.yz = rotated(VERTEX.yz-ear_hinge,ear_turn)+ear_hinge;
  float twist = roll+hinge_angle*pad+ear_turn;
  NORMAL.yz = rotated(NORMAL.yz,twist);
  TANGENT.yz = rotated(TANGENT.yz,twist);
  BINORMAL.yz = rotated(BINORMAL.yz,twist);
  if (feline_kind==2) {
   // Keep the base attached to the skull while the pinna and tuft swivel as one.
   float pinna = smoothstep(0.49,0.623,source_position.y) *
    smoothstep(0.070,0.130,abs(source_position.x)) *
    smoothstep(0.642,0.710,source_position.z) *
    (1.0-smoothstep(0.826,0.892,source_position.z));
   float ear_yaw = lynx_ear_swivel[side]*pinna;
   float ear_lean = lynx_ear_swivel[side+2]*pinna;
   vec3 ear_root = vec3(mix(-0.140,0.140,float(side)),0.520+feline_trunk.x,0.736);
   VERTEX.xz = rotated(VERTEX.xz-ear_root.xz,ear_yaw)+ear_root.xz;
   VERTEX.xy = rotated(VERTEX.xy-ear_root.xy,ear_lean)+ear_root.xy;
   NORMAL.xz = rotated(NORMAL.xz,ear_yaw);
   TANGENT.xz = rotated(TANGENT.xz,ear_yaw);
   BINORMAL.xz = rotated(BINORMAL.xz,ear_yaw);
   NORMAL.xy = rotated(NORMAL.xy,ear_lean);
   TANGENT.xy = rotated(TANGENT.xy,ear_lean);
   BINORMAL.xy = rotated(BINORMAL.xy,ear_lean);
   // The closed scan has a lip line. Follow it with a short lower-jaw hinge.
   float jaw = lynx_face.z*smoothstep(0.737,0.855,source_position.z) *
    (1.0-smoothstep(0.215,0.239,source_position.y)) *
    (1.0-smoothstep(0.087,0.154,abs(source_position.x)));
   vec2 jaw_root = vec2(0.244,0.745);
   VERTEX.yz = rotated(VERTEX.yz-jaw_root,jaw)+jaw_root;
   float opening = lynx_lip_opening(source_position)*smoothstep(0.02,0.20,lynx_face.z);
   VERTEX.x *= 1.0-0.15*opening;
   VERTEX.z -= 0.033*opening;
   float head_weight = smoothstep(0.500,0.706,source_position.z) *
    smoothstep(0.088,0.247,source_position.y);
   float nod = lynx_face.y*head_weight;
   float turn = lynx_face.x*head_weight;
   vec3 neck = vec3(0.0,0.365+feline_trunk.x,0.606);
   VERTEX.yz = rotated(VERTEX.yz-neck.yz,nod)+neck.yz;
   VERTEX.xz = rotated(VERTEX.xz-neck.xz,turn)+neck.xz;
   NORMAL.yz = rotated(NORMAL.yz,jaw+nod);
   TANGENT.yz = rotated(TANGENT.yz,jaw+nod);
   BINORMAL.yz = rotated(BINORMAL.yz,jaw+nod);
   NORMAL.xz = rotated(NORMAL.xz,turn);
   TANGENT.xz = rotated(TANGENT.xz,turn);
   BINORMAL.xz = rotated(BINORMAL.xz,turn);
  }
  float stub = smoothstep(-feline_tail_root,0.93,-source_position.z)*smoothstep(-0.41,-0.05,source_position.y);
  float sway = feline_tail*stub;
  float look = alert_turn*0.45*smoothstep(0.40,0.80,source_position.z);
  vec2 tail_pivot = vec2(0.0,feline_tail_root);
  VERTEX.xz = rotated(VERTEX.xz-tail_pivot,sway)+tail_pivot;
  VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,0.49),look)+vec2(0.0,0.49);
  NORMAL.xz = rotated(NORMAL.xz,sway+look);
  TANGENT.xz = rotated(TANGENT.xz,sway+look);
  BINORMAL.xz = rotated(BINORMAL.xz,sway+look);
 } else if (mustelid_kind > 0) {
  float fore = step(0.13,source_position.z);
  int foot = int(step(0.0,source_position.x))+int(1.0-fore)*2;
  vec4 fit = mix(mustelid_hind,mustelid_front,fore);
  float side = smoothstep(fit.x*0.20,fit.x*0.52,abs(source_position.x));
  float height = 1.0-smoothstep(fit.z,fit.z+0.154,source_position.y);
  float along = 1.0-smoothstep(fit.w*0.70,fit.w,abs(source_position.z-fit.y));
  float paw = side*height*along;
  float pads = paw*(1.0-smoothstep(floor_y+0.045,fit.z+0.021,source_position.y));
  float roll = mustelid_curl[foot]*pads*0.74;
  vec2 ankle = fit.zy;
  VERTEX.yz = rotated(VERTEX.yz-ankle,roll)+ankle+vec2(mustelid_lift[foot],mustelid_reach[foot])*paw;
  float body_progress = smoothstep(-0.40,0.52,source_position.z);
  float core = (1.0-smoothstep(0.42,0.76,source_position.z)) *
   smoothstep(mustelid_tail_root-0.13,mustelid_tail_root+0.08,source_position.z);
  float spine = mix(mustelid_trunk.y,mustelid_trunk.x,body_progress)+
   mustelid_trunk.z*sin(PI*body_progress);
  VERTEX.y += spine*core*(1.0-paw)+mustelid_trunk.w*smoothstep(0.44,0.83,source_position.z);
  float back = smoothstep(-mustelid_tail_root,0.98,-source_position.z);
  float tail_phase = mustelid_tail.x-2.7*back;
  float tail_flex = mustelid_tail.y*sin(tail_phase)*back;
  VERTEX.y += tail_flex;
  float sway = (mustelid_tail.z+mustelid_tail.w)*back;
  vec2 pelvis = vec2(0.0,mustelid_tail_root);
  VERTEX.xz = rotated(VERTEX.xz-pelvis,sway)+pelvis;
  float twist = roll+0.63*mustelid_reach[foot]*paw*(1.0-pads)-tail_flex*0.81;
  NORMAL.yz = rotated(NORMAL.yz,twist);
  TANGENT.yz = rotated(TANGENT.yz,twist);
  BINORMAL.yz = rotated(BINORMAL.yz,twist);
  NORMAL.xz = rotated(NORMAL.xz,sway);
  TANGENT.xz = rotated(TANGENT.xz,sway);
  BINORMAL.xz = rotated(BINORMAL.xz,sway);
  float glance = alert_turn*0.34*smoothstep(0.39,0.79,source_position.z);
  VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,0.52),glance)+vec2(0.0,0.52);
  NORMAL.xz = rotated(NORMAL.xz,glance);
  TANGENT.xz = rotated(TANGENT.xz,glance);
  BINORMAL.xz = rotated(BINORMAL.xz,glance);
  vec2 swim_pivot = vec2(0.0,0.18);
  VERTEX.yz = rotated(VERTEX.yz-swim_pivot,mustelid_trim.x)+swim_pivot+vec2(mustelid_trim.y,0.0);
  NORMAL.yz = rotated(NORMAL.yz,mustelid_trim.x);
  TANGENT.yz = rotated(TANGENT.yz,mustelid_trim.x);
  BINORMAL.yz = rotated(BINORMAL.yz,mustelid_trim.x);
  if (mustelid_kind == 1) {
   // Turn the source ears above their roots, then carry them with the head.
   float ear_side = sign(source_position.x);
   vec2 ear_root = vec2(ear_side*0.148,0.713);
   float pinna = smoothstep(0.289,0.418,source_position.y)*
    (1.0-smoothstep(0.047,0.096,length(source_position.xz-ear_root)));
   float ear_turn = (ear_side<0.0 ? marten_hunt_ears.x : marten_hunt_ears.y)*pinna;
   VERTEX.xz = rotated(VERTEX.xz-ear_root,ear_turn)+ear_root;
   vec2 head_pivot = vec2(0.104,0.548);
   float head_weight = smoothstep(0.405,0.824,source_position.z)*smoothstep(-0.24,0.08,source_position.y);
   float nod = marten_hunt_head.x*head_weight;
   float turn = marten_hunt_head.y*head_weight;
   VERTEX.yz = rotated(VERTEX.yz-head_pivot,nod)+head_pivot;
   VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,head_pivot.y),turn)+vec2(0.0,head_pivot.y);
   VERTEX.y -= marten_hunt_head.w*head_weight;
   VERTEX.z += marten_hunt_head.z*smoothstep(0.12,0.62,source_position.z)*(1.0-paw);
   NORMAL.yz = rotated(NORMAL.yz,nod);
   TANGENT.yz = rotated(TANGENT.yz,nod);
   BINORMAL.yz = rotated(BINORMAL.yz,nod);
   NORMAL.xz = rotated(NORMAL.xz,turn+ear_turn);
   TANGENT.xz = rotated(TANGENT.xz,turn+ear_turn);
   BINORMAL.xz = rotated(BINORMAL.xz,turn+ear_turn);
  }
  if (mustelid_kind == 2) {
   // Blend the rooted shoulders into the flexible neck and preserve the muzzle shape.
   vec2 mink_neck = vec2(0.075,0.430);
   float neck_weight = smoothstep(0.388,0.724,source_position.z);
   float nose_pitch = mink_probe_head.x*neck_weight;
   float nose_turn = mink_probe_head.y*neck_weight;
   VERTEX.yz = rotated(VERTEX.yz-mink_neck,nose_pitch)+mink_neck;
   VERTEX.z += mink_probe_head.z*neck_weight;
   VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,mink_neck.y),nose_turn)+vec2(0.0,mink_neck.y);
   NORMAL.yz = rotated(NORMAL.yz,nose_pitch);
   TANGENT.yz = rotated(TANGENT.yz,nose_pitch);
   BINORMAL.yz = rotated(BINORMAL.yz,nose_pitch);
   NORMAL.xz = rotated(NORMAL.xz,nose_turn);
   TANGENT.xz = rotated(TANGENT.xz,nose_turn);
   BINORMAL.xz = rotated(BINORMAL.xz,nose_turn);
  }
  if (mustelid_kind == 3) {
   float shoulder = smoothstep(-0.43,0.46,source_position.z);
   float bank = mix(mix(otter_roll.y,otter_roll.x,shoulder),otter_roll.z,back);
   vec2 roll_pivot = vec2(0.0,-0.064);
   VERTEX.xy = rotated(VERTEX.xy-roll_pivot,bank)+roll_pivot+vec2(0.0,otter_roll.w);
   NORMAL.xy = rotated(NORMAL.xy,bank);
   TANGENT.xy = rotated(TANGENT.xy,bank);
   BINORMAL.xy = rotated(BINORMAL.xy,bank);
  }
 } else if (motion == 7) {
  // Advance the feet in a four-beat walk, blending the stroke to zero above each leg.
  float leg = (1.0 - smoothstep(0.08, 0.42, VERTEX.y - floor_y)) *
   smoothstep(0.025, 0.11, abs(VERTEX.x));
  float fore = step(0.0, VERTEX.z);
  float stride = amount + step(0.0, VERTEX.x) * PI + fore * mix(PI * 0.5, PI, coyote_pose.x);
  if (canid) {
   // Taper the displacement above the wrist and hock. The toe pad moves
   // rigidly at the bottom of the scan, including its contact surface.
   float h = source_position.y - floor_y;
   int side = int(step(0.0, source_position.x));
   int foot = side + int(1.0 - fore) * 2;
   vec2 joint = mix(hind_paw, front_paw, fore);
   float leg_width = smoothstep(0.025, 0.080, abs(source_position.x));
   float underbody = (1.0 - smoothstep(0.09, shoulder_height, h)) * leg_width;
   float haunch = mix(-0.22, 0.21, fore);
   float joint_z = mix(joint.y, haunch, smoothstep(0.10, shoulder_height, h));
   float near_leg = 1.0 - smoothstep(0.16, 0.36, abs(source_position.z - joint_z));
   float paw = underbody * near_leg;
   float roll = canid_toe_roll[foot] * paw * (1.0 - smoothstep(0.06, 0.26, h));
   vec2 ankle = vec2(floor_y + joint.x, joint.y);
   VERTEX.yz = rotated(VERTEX.yz - ankle, roll) + ankle;
   VERTEX.yz += vec2(canid_lift[foot], canid_reach[foot]) * paw;
   // Transport normals with the ankle and the flex above it.
   float bend = roll + 2.0 * canid_reach[foot] * paw * smoothstep(0.055, 0.24, h);
   NORMAL.yz = rotated(NORMAL.yz, bend);
   TANGENT.yz = rotated(TANGENT.yz, bend);
   BINORMAL.yz = rotated(BINORMAL.yz, bend);

   float tail = 1.0 - smoothstep(tail_root - 0.24, tail_root, source_position.z);
   float sag = clamp((-source_position.z - 0.60) / 0.35, 0.0, 1.0);
   VERTEX.y -= canid_tail_drop * sag * sag * (3.0 - 2.0 * sag);
   float tail_pitch = -atan(canid_tail_drop * 6.0 * sag * (1.0 - sag) / 0.35);
   NORMAL.yz = rotated(NORMAL.yz, tail_pitch);
   TANGENT.yz = rotated(TANGENT.yz, tail_pitch);
   BINORMAL.yz = rotated(BINORMAL.yz, tail_pitch);
   float sway = canid_tail * tail;
   vec2 pelvis = vec2(0.0, tail_root);
   VERTEX.xz = rotated(VERTEX.xz - pelvis, sway) + pelvis;
   NORMAL.xz = rotated(NORMAL.xz, sway);
   TANGENT.xz = rotated(TANGENT.xz, sway);
   BINORMAL.xz = rotated(BINORMAL.xz, sway);
   float ribs = smoothstep(0.34, 0.70, h) * (1.0 - smoothstep(0.32, 0.53, abs(source_position.z)));
   VERTEX.y += canid_chest * ribs;
   if (red_fox) {
    // Preserve the original pads and ears while folding the forelegs and
    // then extending their wrists toward the landing point.
    float fold = mix(-0.83*fox_pounce.w,0.92*fox_pounce.y-0.47*fox_pounce.z,fore)*paw;
    vec2 joint_center = vec2(-0.16,mix(-0.366,0.386,fore));
    VERTEX.yz = rotated(VERTEX.yz-joint_center,fold)+joint_center;
    NORMAL.yz = rotated(NORMAL.yz,fold);
    TANGENT.yz = rotated(TANGENT.yz,fold);
    BINORMAL.yz = rotated(BINORMAL.yz,fold);
    float crouch = smoothstep(0.12,0.77,h)*(1.0-0.42*tail);
    VERTEX.y -= 0.19*fox_attention.w*crouch;
    float neck = smoothstep(0.347,0.633,source_position.z)*smoothstep(0.01,0.31,source_position.y);
    float head_dip = fox_attention.x*neck;
    vec2 neck_hinge = vec2(0.206,0.438);
    VERTEX.yz = rotated(VERTEX.yz-neck_hinge,head_dip)+neck_hinge;
    float head_tilt = fox_attention.y*neck;
    vec2 brow = vec2(0.0,0.329);
    VERTEX.xy = rotated(VERTEX.xy-brow,head_tilt)+brow;
    float ear_tip = smoothstep(0.471,0.701,source_position.y)*
     (1.0-smoothstep(0.083,0.179,abs(source_position.z-0.642)))*smoothstep(0.043,0.165,abs(source_position.x));
    float ear = -fox_attention.z*0.20*ear_tip*(0.8+0.2*sign(source_position.x));
    vec2 ear_hinge = vec2(0.479,0.639);
    VERTEX.yz = rotated(VERTEX.yz-ear_hinge,ear)+ear_hinge;
    float tail_lift = fox_pounce.w*0.27*tail;
    vec2 tail_hinge = vec2(-0.021,tail_root);
    VERTEX.yz = rotated(VERTEX.yz-tail_hinge,tail_lift)+tail_hinge;
    vec2 center = vec2(-0.10,0.0);
    VERTEX.yz = rotated(VERTEX.yz-center,fox_pounce.x)+center;
    float pitch = head_dip+ear+tail_lift+fox_pounce.x;
    NORMAL.yz = rotated(NORMAL.yz,pitch);
    TANGENT.yz = rotated(TANGENT.yz,pitch);
    BINORMAL.yz = rotated(BINORMAL.yz,pitch);
    NORMAL.xy = rotated(NORMAL.xy,head_tilt);
    TANGENT.xy = rotated(TANGENT.xy,head_tilt);
    BINORMAL.xy = rotated(BINORMAL.xy,head_tilt);
   }
  } else {
   VERTEX.z += second * motion_weight * leg * sin(stride);
   VERTEX.y += 0.10 * motion_weight * leg * max(0.0, cos(stride));
  }
  VERTEX.y += 0.18 * forepaw_stamp * leg * smoothstep(-0.11, 0.33, source_position.z);
  if (coyote_pose.y > 0.0) {
   // Rotate the lower legs around the elbow and hock while the body is airborne.
   float limb = (1.0 - smoothstep(-0.29, -0.02, source_position.y)) *
    smoothstep(0.062, 0.122, abs(source_position.x));
   float angle = mix(-0.55, 0.63, fore) * coyote_pose.y * limb;
   vec2 joint = vec2(-0.23, mix(-0.51, 0.29, fore));
   VERTEX.yz = rotated(VERTEX.yz - joint, angle) + joint;
   NORMAL.yz = rotated(NORMAL.yz, angle);
   TANGENT.yz = rotated(TANGENT.yz, angle);
   BINORMAL.yz = rotated(BINORMAL.yz, angle);
  }
  if (coyote_pose.z > 0.0) {
   float neck = smoothstep(0.19, 0.36, source_position.y) * smoothstep(0.37, 0.70, source_position.z);
   float angle = coyote_pose.z * neck;
   vec2 joint = vec2(0.23, 0.48);
   VERTEX.yz = rotated(VERTEX.yz - joint, angle) + joint;
   NORMAL.yz = rotated(NORMAL.yz, angle);
   TANGENT.yz = rotated(TANGENT.yz, angle);
   BINORMAL.yz = rotated(BINORMAL.yz, angle);
  }
  if (abs(coyote_pose.w) > 0.0) {
   float pitch = -coyote_pose.w;
   vec2 pivot = vec2(-0.15, 0.0);
   VERTEX.yz = rotated(VERTEX.yz - pivot, pitch) + pivot;
   NORMAL.yz = rotated(NORMAL.yz, pitch);
   TANGENT.yz = rotated(TANGENT.yz, pitch);
   BINORMAL.yz = rotated(BINORMAL.yz, pitch);
  }
 } else if (small_bird_kind>0) {
  float side = sign(source_position.x);
  float width = abs(source_position.x);
  float wing = smoothstep(small_bird_span.x,small_bird_span.y,width)*
   smoothstep(-0.072,0.072,source_position.y);
  float span = smoothstep(small_bird_span.x,0.942,width);
  float shoulder = 1.0-smoothstep(0.11+span*0.48,0.24+span*0.48,source_position.z);
  wing *= mix(shoulder,1.0,smoothstep(0.175,0.291,width));
  vec3 hinge = small_bird_hinge*vec3(side,1.0,1.0);
  vec3 wrist = small_bird_wrist*vec3(side,1.0,1.0);
  vec4 pose = mix(small_bird_left,small_bird_right,step(0.0,side));
  vec3 shaft = normalize(small_bird_axis*vec3(side,1.0,1.0));
  float feather = side*pose.w*wing;
  vec3 feathers = small_bird_rotate(VERTEX-hinge,shaft,feather)+hinge;
  float bend = side*pose.z*smoothstep(small_bird_wrist.x-0.12,0.87,width)*wing;
  float down = side*pose.x*wing;
  float sweep = side*pose.y*wing;
  feathers.xz = rotated(feathers.xz-wrist.xz,bend)+wrist.xz;
  feathers.xy = rotated(feathers.xy-hinge.xy,down)+hinge.xy;
  feathers.xz = rotated(feathers.xz-hinge.xz,sweep)+hinge.xz;
  // Carry the chord along the flank as the shoulder sweeps aft.
  vec3 original_wing = source_position-hinge;
  vec3 web = original_wing-shaft*dot(original_wing,shaft);
  vec3 folded = hinge+vec3(side*(0.041*span+0.24*web.z+0.035),-0.326*span+0.69*web.z+0.18*web.y,
   -0.548*span+0.46*web.z-0.13*web.y);
  VERTEX = mix(feathers,folded,small_bird_action.x*wing);

  vec2 small_bird_tail_hinge = small_bird_tail.xy;
  float tips = 1.0-smoothstep(small_bird_tail.z,small_bird_tail.w,source_position.z);
  tips *= 1.0-smoothstep(-0.135,0.012,source_position.y);
  float pitch = small_bird_tail_pose.y*tips;
  float rudder = small_bird_tail_pose.z*tips;
  VERTEX.x *= 1.0+0.37*tips*small_bird_tail_pose.x;
  VERTEX.yz = rotated(VERTEX.yz-small_bird_tail_hinge,pitch)+small_bird_tail_hinge;
  VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,small_bird_tail_hinge.y),rudder)+vec2(0.0,small_bird_tail_hinge.y);

  vec3 claws = small_bird_feet*vec3(side,1.0,1.0);
  float feet = 1.0-smoothstep(0.049,0.147,length(source_position-claws));
  VERTEX.yz += vec2(0.138,-0.103)*feet*small_bird_action.y;
  vec4 bill = small_bird_bill;
  float mouth = smoothstep(bill.y,bill.z+0.037,source_position.z)*
   (1.0-smoothstep(0.056,0.121,width))*smoothstep(bill.x-0.139,bill.x-0.048,source_position.y)*
   (1.0-smoothstep(bill.w+0.011,bill.w+0.067,source_position.z));
  float lip = mouth*(1.0-smoothstep(bill.x,bill.x+0.044,source_position.y));
  VERTEX.z += 0.091*small_bird_action.z*mouth;
  VERTEX.y -= small_bird_action.w*lip;

  NORMAL = small_bird_rotate(NORMAL,shaft,feather);
  TANGENT = small_bird_rotate(TANGENT,shaft,feather);
  BINORMAL = small_bird_rotate(BINORMAL,shaft,feather);
  NORMAL.xy = rotated(NORMAL.xy,down);
  TANGENT.xy = rotated(TANGENT.xy,down);
  BINORMAL.xy = rotated(BINORMAL.xy,down);
  NORMAL.xz = rotated(NORMAL.xz,bend+sweep+rudder);
  TANGENT.xz = rotated(TANGENT.xz,bend+sweep+rudder);
  BINORMAL.xz = rotated(BINORMAL.xz,bend+sweep+rudder);
  NORMAL.yz = rotated(NORMAL.yz,pitch);
  TANGENT.yz = rotated(TANGENT.yz,pitch);
  BINORMAL.yz = rotated(BINORMAL.yz,pitch);
  NORMAL = normalize(mix(NORMAL,normalize(vec3(side,0.28,0.11)),0.72*small_bird_action.x*wing));
 } else if (motion == 8) {
  // Flying poses face +Z. The wings pivot at either side of the upper body.
  float side = sign(VERTEX.x);
  float wing = smoothstep(0.12, 0.38, abs(VERTEX.x)) * smoothstep(-0.27, 0.04, VERTEX.y);
  if (rear_wing_mask) {
   // Keep the head and compound eyes out of the housefly's wing pose.
   wing *= 1.0 - smoothstep(-0.10, 0.24, VERTEX.z);
  }
  float flap = side * amount * wing;
  float sweep = -side * second * wing;
  vec2 hinge = vec2(side * 0.13, 0.02);
  VERTEX.xy = rotated(VERTEX.xy - hinge, flap) + hinge;
  VERTEX.xz = rotated(VERTEX.xz - vec2(hinge.x, 0.0), sweep) + vec2(hinge.x, 0.0);
  if (wing_tuck > 0.0) {
   // Bring the outer flight feathers against the body of the perched hummingbird.
   vec3 tucked = vec3(mix(hinge.x, VERTEX.x, 0.40), 0.025 + 0.46 * VERTEX.z, 0.85 * VERTEX.z);
   VERTEX = mix(VERTEX, tucked, 0.83 * wing_tuck * wing);
  }
  NORMAL.xy = rotated(NORMAL.xy, flap);
  NORMAL.xz = rotated(NORMAL.xz, sweep);
  TANGENT.xy = rotated(TANGENT.xy, flap);
  TANGENT.xz = rotated(TANGENT.xz, sweep);
  BINORMAL.xy = rotated(BINORMAL.xy, flap);
  BINORMAL.xz = rotated(BINORMAL.xz, sweep);
 } else if (motion == 9) {
  float head = smoothstep(woodpecker_neck.z,woodpecker_neck.w,source_position.y);
  vec2 neck = woodpecker_neck.xy;
  float nod = woodpecker_head.x*head;
  float glance = woodpecker_head.z*head;
  VERTEX.yz = rotated(VERTEX.yz-neck,nod)+neck;
  VERTEX.z += woodpecker_head.y*head;
  VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,neck.y),glance)+vec2(0.0,neck.y);
  // Alternating claws only release near their fitted grip. The tail shafts
  // bend against the bark below the wing tips.
  vec3 claw = vec3(sign(source_position.x)*woodpecker_foot.x,woodpecker_foot.yz);
  float grip = (1.0-smoothstep(woodpecker_foot.w*0.59,woodpecker_foot.w*1.52,length(source_position-claw)))*
   smoothstep(0.102,0.198,source_position.z);
  vec2 paw = mix(woodpecker_grip.xy,woodpecker_grip.zw,step(0.0,source_position.x));
  VERTEX.yz += paw*grip;
  float rectrices = 1.0-smoothstep(woodpecker_tail.z,woodpecker_tail.w,source_position.y);
  float tail = rectrices*woodpecker_tail_angle;
  VERTEX.yz = rotated(VERTEX.yz-woodpecker_tail.xy,tail)+woodpecker_tail.xy;
  float breast = smoothstep(0.04,0.21,source_position.y)*(1.0-head);
  VERTEX.z -= woodpecker_head.w*breast;
  NORMAL.yz = rotated(NORMAL.yz,nod+tail);
  TANGENT.yz = rotated(TANGENT.yz,nod+tail);
  BINORMAL.yz = rotated(BINORMAL.yz,nod+tail);
  NORMAL.xz = rotated(NORMAL.xz,glance);
  TANGENT.xz = rotated(TANGENT.xz,glance);
  BINORMAL.xz = rotated(BINORMAL.xz,glance);
 } else if (motion == 10) {
  // Tuck the paws as a wave travels down the spine and tail.
  float tail = smoothstep(-0.14, 1.0, -VERTEX.z);
  float stroke = sin(amount - 3.7 * (0.8 - VERTEX.z));
  float legs = (1.0 - smoothstep(0.095, 0.31, VERTEX.y - floor_y)) *
   smoothstep(0.07, 0.19, abs(VERTEX.x));
  VERTEX.y += stroke * tail * (0.105 + 0.105 * second);
  VERTEX.y += legs * (0.12 + second * 0.095);
  VERTEX.z -= legs * (0.11 + 0.060 * sin(amount + VERTEX.z * 4.0));
  float twist = -stroke * tail * (0.17 + 0.18 * second);
  NORMAL.yz = rotated(NORMAL.yz, twist);
  TANGENT.yz = rotated(TANGENT.yz, twist);
  BINORMAL.yz = rotated(BINORMAL.yz, twist);
 } else if (crane_fit) {
  vec3 original = source_position;
  vec2 hip_base = vec2(-0.140,-0.057);
  vec2 hock_base = vec2(-0.414,-0.081);
  vec2 ankle_base = vec2(-0.861,-0.051);
  vec2 throat_base = vec2(0.327,0.251);
  vec2 throat_mid = vec2(0.569,0.340);
  vec2 cranium = vec2(0.793,0.305);
  float side = step(0.0,original.x);
  vec4 leg = mix(crane_leg_l,crane_leg_r,side);
  float curl = mix(crane_toes.x,crane_toes.y,side);
  vec2 hip_now = hip_base+vec2(crane_spine.w,0.0);
  vec2 thigh = leg.xy-hip_now;
  vec2 shank = leg.zw-leg.xy;
  float knee_blend = smoothstep(-0.462,-0.353,original.y);
  float foot_blend = 1.0-smoothstep(-0.854,-0.791,original.y);
  float leg_mask = (1.0-smoothstep(-0.254,-0.098,original.y))*smoothstep(-0.266,-0.126,original.z);
  vec2 upper = crane_segment(original.yz,hip_base,hip_now,hock_base-hip_base,thigh);
  vec2 lower = crane_segment(original.yz,hock_base,leg.xy,ankle_base-hock_base,shank);
  vec2 toes = rotated(original.yz-ankle_base,curl)+leg.zw;
  vec2 foot = mix(mix(lower,upper,knee_blend),toes,foot_blend);

  float skull_mask = smoothstep(0.629,0.732,original.y);
  float middle_mask = smoothstep(0.449,0.713,original.y);
  float throat_mask = smoothstep(0.218,0.529,original.y)*smoothstep(0.075,0.251,original.z);
  float mandible = smoothstep(0.388,0.576,original.z)*(1.0-smoothstep(0.761,0.801,original.y));
  float gape_pitch = mandible*crane_head.z;
  // Unfold the outer feather tract of the source wing from its shoulder.
  float wing_side = side*2.0-1.0;
  float wing_mask = smoothstep(0.117,0.247,abs(original.x))*
   smoothstep(-0.188,-0.004,original.y)*(1.0-smoothstep(0.236,0.409,original.y))*
   smoothstep(-0.875,-0.571,original.z)*(1.0-smoothstep(-0.045,0.224,original.z));
  float fan = mix(crane_display_wings.x,crane_display_wings.y,side)*wing_mask;
  float fan_yaw = wing_side*fan*1.08;
  vec2 wing_root = vec2(wing_side*0.139,-0.037);
  VERTEX.xz = rotated(VERTEX.xz-wing_root,fan_yaw)+wing_root;
  VERTEX.y += 0.315*fan;
  NORMAL.xz = rotated(NORMAL.xz,fan_yaw);
  TANGENT.xz = rotated(TANGENT.xz,fan_yaw);
  BINORMAL.xz = rotated(BINORMAL.xz,fan_yaw);
  VERTEX.yz = rotated(VERTEX.yz-vec2(0.778,0.396),gape_pitch)+vec2(0.778,0.396);
  VERTEX.yz = rotated(VERTEX.yz-cranium,crane_head.x*skull_mask)+cranium;
  VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,cranium.y),crane_head.y*skull_mask)+vec2(0.0,cranium.y);
  VERTEX.yz = rotated(VERTEX.yz-throat_mid,crane_spine.z*middle_mask)+throat_mid;
  VERTEX.yz = rotated(VERTEX.yz-throat_base,crane_spine.y*throat_mask)+throat_base;
  VERTEX.yz = rotated(VERTEX.yz-hip_base,crane_spine.x)+hip_base+vec2(crane_spine.w,crane_head.w);
  VERTEX.yz = mix(VERTEX.yz,foot,leg_mask);

  vec2 thigh_rest = hock_base-hip_base;
  vec2 shank_rest = ankle_base-hock_base;
  float upper_pitch = atan(thigh_rest.x*thigh.y-thigh_rest.y*thigh.x,dot(thigh_rest,thigh));
  float lower_pitch = atan(shank_rest.x*shank.y-shank_rest.y*shank.x,dot(shank_rest,shank));
  float leg_pitch = mix(mix(lower_pitch,upper_pitch,knee_blend),curl,foot_blend);
  float bend = mix(crane_spine.x+crane_spine.y*throat_mask+crane_spine.z*middle_mask+
   crane_head.x*skull_mask+gape_pitch,leg_pitch,leg_mask);
  NORMAL.yz = rotated(NORMAL.yz,bend);
  TANGENT.yz = rotated(TANGENT.yz,bend);
  BINORMAL.yz = rotated(BINORMAL.yz,bend);
  NORMAL.xz = rotated(NORMAL.xz,crane_head.y*skull_mask);
  TANGENT.xz = rotated(TANGENT.xz,crane_head.y*skull_mask);
  BINORMAL.xz = rotated(BINORMAL.xz,crane_head.y*skull_mask);
 } else if (beaver_fit) {
  vec2 hip = vec2(-0.44,-0.30);
  vec2 neck = vec2(0.48,0.46);
  vec2 paddle_root = vec2(-0.52,-0.425);
  vec3 rest = source_position;
  float side = step(0.0,rest.x);
  float rear = smoothstep(0.13,0.32,abs(rest.x))*
   (1.0-smoothstep(-0.478,-0.375,rest.y))*smoothstep(-0.245,0.008,rest.z);
  float fore = smoothstep(0.08,0.17,abs(rest.x))*smoothstep(0.397,0.593,rest.z)*
   smoothstep(-0.16,-0.026,rest.y)*(1.0-smoothstep(0.124,0.286,rest.y));
  float tail_mask = (1.0-smoothstep(-0.648,-0.356,rest.z))*
   (1.0-smoothstep(-0.466,-0.309,rest.y));
  // Keep the ears, forehead, cheeks and snout on the same head transform.
  float skull_plane = rest.z+0.75*(rest.y-0.44);
  float head = smoothstep(0.217,0.659,skull_plane);
  float jaw = smoothstep(0.710,0.854,rest.z)*smoothstep(0.22,0.376,rest.y)*
   (1.0-smoothstep(0.419,0.488,rest.y));
  float nod = beaver_body.y*head;
  float lean = beaver_body.x;
  VERTEX.y -= 0.088*beaver_body.w*jaw;
  VERTEX.yz = rotated(VERTEX.yz-neck,nod)+neck;
  VERTEX.yz = rotated(VERTEX.yz-hip,lean)+hip;
  VERTEX.y += beaver_body.z*head;
  VERTEX += fore*mix(beaver_fore_l,beaver_fore_r,side);
  vec3 hind_foot = mix(rest,VERTEX,beaver_water)+mix(beaver_hind_l,beaver_hind_r,side);
  VERTEX = mix(VERTEX,hind_foot,rear);
  vec3 paddle = rest;
  paddle.yz = rotated(paddle.yz-paddle_root,beaver_tail.x)+paddle_root;
  paddle.xz = rotated(paddle.xz-vec2(0.0,paddle_root.y),beaver_tail.y)+vec2(0.0,paddle_root.y);
  VERTEX = mix(VERTEX,paddle,tail_mask);
  float flex = mix(nod+lean,beaver_tail.x,tail_mask)-lean*rear*(1.0-beaver_water);
  NORMAL.yz = rotated(NORMAL.yz,flex);
  TANGENT.yz = rotated(TANGENT.yz,flex);
  BINORMAL.yz = rotated(BINORMAL.yz,flex);
  NORMAL.xz = rotated(NORMAL.xz,tail_mask*beaver_tail.y);
  TANGENT.xz = rotated(TANGENT.xz,tail_mask*beaver_tail.y);
  BINORMAL.xz = rotated(BINORMAL.xz,tail_mask*beaver_tail.y);
 } else if (motion == 12) {
  float head = smoothstep(nibble_head.x, nibble_head.y, VERTEX.y) *
   smoothstep(nibble_head.z, nibble_head.w, VERTEX.z);
  float angle = amount * head;
  float jaw = (1.0 - smoothstep(0.035, 0.15, length(VERTEX.yz - nibble_muzzle))) *
   (1.0 - smoothstep(nibble_muzzle.x, nibble_muzzle.x + 0.064, VERTEX.y));
  float paw = lift_forepaws * smoothstep(0.50, 0.73, VERTEX.z) *
   smoothstep(-0.50, -0.36, VERTEX.y) * (1.0 - smoothstep(-0.20, -0.10, VERTEX.y));
  if (cone_feeder) {
   // Fit the shorter ears and narrower brush to the American red squirrel.
   float ear = smoothstep(0.12, 0.29, VERTEX.z);
   VERTEX.y -= max(VERTEX.y - 0.43, 0.0) * 0.62 * ear;
   float tail = 1.0 - smoothstep(-0.42, -0.13, VERTEX.z - 0.31 * max(0.0, VERTEX.y));
   VERTEX.x *= 1.0 - 0.24 * tail;
   float flick = 0.075 * sin(idle_time * 3.7) + 0.19 * alert_turn + 0.055 * call_lift;
   float sweep = tail * smoothstep(-0.63, 0.55, VERTEX.y) * flick;
   VERTEX.xy = rotated(VERTEX.xy - vec2(0.0, -0.52), sweep) + vec2(0.0, -0.52);
   NORMAL.xy = rotated(NORMAL.xy, sweep);
   TANGENT.xy = rotated(TANGENT.xy, sweep);
   BINORMAL.xy = rotated(BINORMAL.xy, sweep);
   paw = lift_forepaws * smoothstep(0.43, 0.74, source_position.z) *
    smoothstep(-0.44, -0.31, source_position.y) * (1.0 - smoothstep(-0.15, -0.078, source_position.y));
  }
  VERTEX.y += paw - 0.038 * second * jaw;
  VERTEX.yz = rotated(VERTEX.yz - nibble_joint, angle) + nibble_joint;
  NORMAL.yz = rotated(NORMAL.yz, angle);
  TANGENT.yz = rotated(TANGENT.yz, angle);
  BINORMAL.yz = rotated(BINORMAL.yz, angle);
  float glance = 0.43 * alert_turn *
   smoothstep(nibble_head.x - 0.07, nibble_head.y + 0.17, VERTEX.y) *
   smoothstep(nibble_head.z - 0.15, nibble_head.w + 0.14, VERTEX.z);
  if (cone_feeder) {
   glance = 0.54 * alert_turn * head;
  }
  VERTEX.xz = rotated(VERTEX.xz - vec2(0.0, nibble_joint.y), glance) + vec2(0.0, nibble_joint.y);
  NORMAL.xz = rotated(NORMAL.xz, glance);
  TANGENT.xz = rotated(TANGENT.xz, glance);
  BINORMAL.xz = rotated(BINORMAL.xz, glance);
  if (squirrel_fit) {
   // Stay in the seated source shape while holding food. The alternate
   // pose crouches over four fitted paws without translating the actor.
   float pose = squirrel_status.x;
   float brush = CUSTOM0.w;
   float limb = CUSTOM2.y;
   int foot = int(CUSTOM2.x);
   vec3 scurry = CUSTOM0.xyz;
   scurry.x += brush*squirrel_tail.y*0.59;
   scurry.y += brush*squirrel_tail.x*0.94 + limb*squirrel_lift[foot];
   scurry.y += (1.0-limb)*(1.0-CUSTOM1.w)*smoothstep(floor_y+0.051,floor_y+0.35,scurry.y)*squirrel_status.z;
   scurry.z += limb*squirrel_reach[foot];
   float yaw = squirrel_status.y*head;
   VERTEX.xz = rotated(VERTEX.xz-vec2(0.0,nibble_joint.y),yaw)+vec2(0.0,nibble_joint.y);
   VERTEX.xy = rotated(VERTEX.xy-squirrel_rump.xy,brush*squirrel_tail.y)+squirrel_rump.xy;
   VERTEX.yz = rotated(VERTEX.yz-squirrel_rump.yz,brush*squirrel_tail.x)+squirrel_rump.yz;
   VERTEX.y -= 0.038*jaw*squirrel_status.w;
   NORMAL.xy = rotated(NORMAL.xy,brush*squirrel_tail.y);
   NORMAL.yz = rotated(NORMAL.yz,brush*squirrel_tail.x);
   NORMAL.xz = rotated(NORMAL.xz,yaw);
   VERTEX = mix(VERTEX,scurry,pose);
   NORMAL = normalize(mix(NORMAL,CUSTOM1.xyz,pose));
   TANGENT = normalize(TANGENT-NORMAL*dot(TANGENT,NORMAL));
   BINORMAL = normalize(cross(NORMAL,TANGENT));
  }
 } else if (motion == 16) {
  vec3 rest = source_position;
  if (snake_travel) {
   float u = clamp((rest.z+2.3)/4.51,0.0,1.0);
   float wave = snake_state.x-10.3*u;
   float front = smoothstep(1.62,2.21,rest.z);
   float depth = 0.212*snake_state.z*(1.0-0.62*front);
   VERTEX.x += depth*sin(wave)+front*snake_action.x*0.21;
   VERTEX.z -= 0.10*snake_state.z*cos(2.0*wave);
   VERTEX.y += (0.11*snake_action.w-0.067*snake_action.y)*front;
   float tail = 1.0-smoothstep(-2.49,-2.21,rest.z);
   VERTEX.xy += tail*snake_shake*vec2(0.080,0.024);
   float bulge = 1.0-smoothstep(0.10,0.43,abs(rest.z-(2.05-0.67*snake_action.z)));
   VERTEX.x += rest.x*0.21*bulge*snake_action.z;
   VERTEX.y += (rest.y-floor_y)*0.17*bulge*snake_action.z;
   float turn = atan(depth*(-2.28)*cos(wave));
   NORMAL.xz = rotated(NORMAL.xz,-turn);
   TANGENT.xz = rotated(TANGENT.xz,-turn);
   BINORMAL.xz = rotated(BINORMAL.xz,-turn);
  } else {
   float neck = smoothstep(0.19,0.43,rest.y)*smoothstep(-0.34,-0.18,rest.x);
   float nod = neck*(0.59*snake_action.y-0.154*snake_action.w-0.17*snake_action.z);
   vec2 hinge = vec2(0.275,0.154);
   VERTEX.yz = rotated(VERTEX.yz-hinge,nod)+hinge;
   VERTEX.xz = rotated(VERTEX.xz-vec2(-0.024,0.152),-neck*snake_action.x)+vec2(-0.024,0.152);
   float throat = neck*(1.0-smoothstep(0.36,0.58,rest.y))*
    (1.0-smoothstep(0.12,0.29,abs(rest.z-0.22+0.24*snake_action.z)));
   VERTEX.x += rest.x*throat*snake_action.z*0.285;
   VERTEX.y -= 0.062*throat*snake_action.z;
   float rattle = smoothstep(0.11,0.49,rest.y)*(1.0-smoothstep(-0.435,-0.349,rest.x));
   VERTEX.x += rattle*0.080*snake_shake.x;
   VERTEX.y += rattle*(0.048*snake_action.w+0.024*snake_shake.y);
   NORMAL.yz = rotated(NORMAL.yz,nod);
   TANGENT.yz = rotated(TANGENT.yz,nod);
   BINORMAL.yz = rotated(BINORMAL.yz,nod);
   NORMAL.xz = rotated(NORMAL.xz,-neck*snake_action.x);
   TANGENT.xz = rotated(TANGENT.xz,-neck*snake_action.x);
   BINORMAL.xz = rotated(BINORMAL.xz,-neck*snake_action.x);
  }
 } else if (motion == 13) {
  vec3 rest = source_position;
  // Rear-to-front waves in the muscular foot, with the sole kept on its surface.
  float pedal = sin(snail_fitted.x-10.8*rest.z);
  float sole = (1.0-smoothstep(-0.49,-0.418,rest.y))*snail_fitted.y;
  VERTEX.x += sign(rest.x)*0.029*sole*pedal*smoothstep(0.10,0.28,abs(rest.x));
  VERTEX.y += 0.028*sole*(0.5+0.5*pedal)*smoothstep(floor_y+0.004,floor_y+0.087,rest.y);
  float side = sign(rest.x);
  float head = smoothstep(0.34,0.70,rest.z);
  float upper = smoothstep(0.073,0.176,rest.y)*smoothstep(0.59,0.71,rest.z);
  float lower = smoothstep(0.77,0.89,rest.z)*smoothstep(0.10,0.23,abs(rest.x))*
   (1.0-smoothstep(-0.134,-0.102,rest.y));
  float shortness = mix(snail_feelers.x,snail_feelers.y,step(0.0,rest.x));
  vec3 ocular = vec3(side*0.095,0.076,0.684);
  vec3 tactile = vec3(side*0.147,-0.159,0.763);
  vec3 eye = VERTEX-ocular;
  eye.xy = rotated(eye.xy,side*snail_fitted.z);
  VERTEX = mix(VERTEX,ocular+eye*(1.0-0.895*shortness),upper);
  VERTEX = mix(VERTEX,tactile+(VERTEX-tactile)*(1.0-0.66*snail_retract),lower);
  vec2 neck = vec2(-0.377,0.32);
  float neck_flesh = head*smoothstep(floor_y+0.045,-0.285,rest.y);
  float bend = 0.70*snail_graze*neck_flesh;
  VERTEX.yz = rotated(VERTEX.yz-neck,bend)+neck;
  VERTEX.y -= 0.026*snail_graze*head;
  float withdrawal = snail_fitted.w*head;
  VERTEX.z -= 0.91*snail_fitted.w*max(0.0,VERTEX.z-0.328);
  VERTEX.y = mix(VERTEX.y,-0.328,0.91*withdrawal);
  VERTEX.x *= 1.0-0.46*withdrawal;
  float tail = (1.0-smoothstep(-0.79,-0.51,rest.z))*(1.0-smoothstep(-0.46,-0.409,rest.y));
  VERTEX.z = mix(VERTEX.z,-0.53,snail_fitted.w*tail);
  VERTEX.y = max(floor_y,VERTEX.y);
  NORMAL.yz = rotated(NORMAL.yz,bend);
  TANGENT.yz = rotated(TANGENT.yz,bend);
  BINORMAL.yz = rotated(BINORMAL.yz,bend);
 } else if (motion == 14) {
  // A planted hoof moves backward at the travel rate. It lifts for the return stroke.
  float fore = step(-0.25, VERTEX.z);
  float right = step(0.0, VERTEX.x);
  float cycle = fract(amount + 0.5 * right + 0.23 * fore);
  float swing = clamp((cycle - 0.64) / 0.36, 0.0, 1.0);
  float travel = 0.46 * (0.5 - min(cycle / 0.64, 1.0) + smoothstep(0.0, 1.0, swing));
  float leg = (1.0 - smoothstep(-0.73, -0.34, VERTEX.y)) * smoothstep(0.055, 0.108, abs(VERTEX.x));
  VERTEX.z += leg * travel * second;
  VERTEX.y += leg * 0.16 * sin(3.14159 * swing) * second;
  float neck = max(smoothstep(0.24, 0.34, VERTEX.y),
   smoothstep(0.05, 0.36, VERTEX.z) * smoothstep(-0.34, 0.09, VERTEX.y));
  float stride_nod = 0.048 * sin(12.56637 * amount);
  float idle_nod = 0.029 * sin(idle_time * 1.31);
  float tilt = neck * mix(idle_nod, stride_nod, second);
  VERTEX.yz = rotated(VERTEX.yz - vec2(-0.11, 0.33), tilt) + vec2(-0.11, 0.33);
  NORMAL.yz = rotated(NORMAL.yz, tilt);
  TANGENT.yz = rotated(TANGENT.yz, tilt);
  BINORMAL.yz = rotated(BINORMAL.yz, tilt);
 } else if (motion == 15) {
  // Only the long rear legs extend for takeoff. The folded wings stay in place.
  float rear = smoothstep(0.18, 0.38, abs(VERTEX.x)) *
   (1.0 - smoothstep(-0.18, 0.03, VERTEX.z));
  float launch = sin(3.14159 * clamp(amount / 0.62, 0.0, 1.0));
  float fold = rear * (-0.46 * launch + 0.115 * stridulation);
  vec2 hip = vec2(-0.13, -0.025);
  VERTEX.yz = rotated(VERTEX.yz - hip, fold) + hip;
  NORMAL.yz = rotated(NORMAL.yz, fold);
  TANGENT.yz = rotated(TANGENT.yz, fold);
  BINORMAL.yz = rotated(BINORMAL.yz, fold);
  float antenna = smoothstep(0.49, 0.67, VERTEX.z) * smoothstep(0.29, 0.54, VERTEX.y);
  VERTEX.x += antenna * 0.065 * sin(second * 16.0 + step(0.0, VERTEX.x) * 1.89);
 }
}

float cecropia_crescent(vec2 point, vec2 center, vec2 radii, float angle) {
 vec2 uv = rotated(point-center,angle)/radii;
 float outer = 1.0-smoothstep(0.87,1.04,length(uv));
 float inner = smoothstep(0.83,0.98,length(uv-vec2(0.17,0.47)));
 return outer*inner;
}


float monarch_margin(vec2 pt, bool hind) {
 const vec2 fore[11] = vec2[11](vec2(0.085,0.130),vec2(0.270,0.330),
  vec2(0.415,0.464),vec2(0.595,0.551),vec2(0.732,0.579),vec2(0.876,0.575),
  vec2(0.954,0.516),vec2(0.890,0.322),vec2(0.878,0.098),vec2(0.821,0.020),vec2(0.120,-0.037));
 const vec2 rear[11] = vec2[11](vec2(0.087,0.004),vec2(0.376,0.043),
  vec2(0.538,0.040),vec2(0.648,-0.028),vec2(0.753,-0.093),vec2(0.783,-0.230),
  vec2(0.699,-0.447),vec2(0.565,-0.564),vec2(0.506,-0.564),vec2(0.412,-0.522),vec2(0.102,-0.161));
 float nearest = 1.0;
 for (int i=0; i<11; i++) {
  int j = (i+1)%11;
  vec2 a = hind ? rear[i] : fore[i];
  vec2 b = hind ? rear[j] : fore[j];
  vec2 edge = b-a;
  nearest = min(nearest,length(pt-a-edge*clamp(dot(pt-a,edge)/dot(edge,edge),0.0,1.0)));
 }
 return nearest;
}

float checkerspot_check(vec2 point, vec4 mark) {
 float edge_angle = atan(mark.y - 0.029, mark.x - 0.080) + PI * 0.5;
 vec2 cell = rotated(point - mark.xy,-edge_angle)/mark.zw;
 float rough_edge = length(cell) + 0.047*sin(6.0*atan(cell.y,cell.x)+mark.x*41.0);
 return 1.0-smoothstep(0.80,1.02,rough_edge);
}

vec2 checkerspot_pattern(vec2 point, bool hind) {
 // Markings use the projected outlines of the fitted donor's two wing pairs.
 const vec4 fore_copper[9] = vec4[9](
  vec4(.601,.490,.033,.023),vec4(.692,.516,.037,.023),vec4(.793,.527,.036,.023),
  vec4(.884,.477,.037,.028),vec4(.850,.381,.033,.030),vec4(.834,.285,.033,.028),
  vec4(.821,.185,.035,.028),vec4(.775,.095,.039,.027),vec4(.694,.041,.036,.021));
 const vec4 hind_copper[9] = vec4[9](
  vec4(.703,-.140,.034,.024),vec4(.715,-.235,.040,.025),vec4(.683,-.328,.037,.025),
  vec4(.627,-.405,.041,.026),vec4(.553,-.490,.037,.024),vec4(.463,-.475,.039,.026),
  vec4(.390,-.413,.036,.026),vec4(.329,-.344,.033,.023),vec4(.263,-.264,.030,.020));
 const vec4 fore_cream[12] = vec4[12](
  vec4(.526,.406,.031,.020),vec4(.626,.443,.033,.024),vec4(.740,.444,.035,.027),
  vec4(.773,.360,.033,.023),vec4(.746,.269,.037,.025),vec4(.728,.179,.038,.025),
  vec4(.681,.107,.033,.022),vec4(.567,.330,.031,.023),vec4(.627,.290,.029,.021),
  vec4(.632,.214,.032,.024),vec4(.589,.153,.031,.018),vec4(.458,.260,.031,.019));
 const vec4 hind_cream[12] = vec4[12](
  vec4(.607,-.125,.034,.020),vec4(.623,-.213,.035,.024),vec4(.580,-.304,.040,.023),
  vec4(.526,-.389,.038,.024),vec4(.441,-.394,.038,.023),vec4(.371,-.336,.032,.023),
  vec4(.303,-.268,.033,.020),vec4(.505,-.147,.027,.019),vec4(.513,-.216,.028,.021),
  vec4(.465,-.278,.031,.021),vec4(.385,-.256,.035,.019),vec4(.316,-.193,.031,.017));
 float copper = 0.0;
 float cream = 0.0;
 for (int i=0; i<9; i++) {
  copper = max(copper,checkerspot_check(point,hind ? hind_copper[i] : fore_copper[i]));
 }
 for (int i=0; i<12; i++) {
  cream = max(cream,checkerspot_check(point,hind ? hind_cream[i] : fore_cream[i]));
 }
 return vec2(copper,cream);
}

void fragment() {
 if (elk_bugle_pose.z>0.025 && source_position.z>0.622) {
  float seam = 0.175+0.057*(source_position.z-0.635);
  float gape = 0.0068*smoothstep(0.622,0.693,source_position.z)*
   smoothstep(0.025,0.29,elk_bugle_pose.z);
  if (abs(source_position.y-seam)<gape)discard;
 }
 if (goose_warning.z > 0.024 && source_position.z > 0.790) {
  // Open the fitted seam in the source bill only while the lower jaw moves.
  float opening = 0.0064*smoothstep(0.790,0.851,source_position.z) *
   smoothstep(0.024,0.27,goose_warning.z);
  if (abs(source_position.y-goose_bill_seam(source_position.z)) < opening) {
   discard;
  }
 }
 vec3 coat = texture(color_map, UV).rgb;
 if (elk_bugle_pose.z>0.025) {
  float inside = smoothstep(0.607,0.690,source_position.z)*
   (1.0-smoothstep(0.163,0.194,source_position.y));
  coat *= 1.0-0.49*inside*smoothstep(0.025,0.26,elk_bugle_pose.z);
 }
 if (motion == 16 && snake_travel) coat = mix(coat,COLOR.rgb,COLOR.a);
 if (cone_feeder) {
  // Preserve the light belly, eye ring and nose of the source texture.
  float russet = smoothstep(0.018, 0.10, coat.r - coat.g);
  vec3 chestnut = coat * vec3(0.96, 0.92, 0.95);
  float mantle = smoothstep(-0.38, 0.15, source_position.y) * smoothstep(-0.55, -0.20, source_position.z);
  chestnut = mix(chestnut, vec3(dot(coat, vec3(0.25, 0.62, 0.13))) * vec3(0.88, 0.79, 0.70), mantle * 0.34);
  float tail = 1.0 - smoothstep(-0.42, -0.13, source_position.z - 0.31 * max(0.0, source_position.y));
  float edge = smoothstep(0.55, 0.78, source_position.y) * tail;
  chestnut = mix(chestnut, chestnut * vec3(0.27, 0.32, 0.44), edge);
  coat = mix(coat, chestnut, russet);
 }
 if (red_headed_plumage) {
  float luminance = dot(coat, vec3(0.2126, 0.7152, 0.0722));
  float back = 1.0 - smoothstep(-0.16, -0.045, source_position.z);
  float wing_band = smoothstep(-0.32, -0.22, source_position.y) *
   (1.0 - smoothstep(0.05, 0.15, source_position.y));
  vec3 dark = coat * vec3(0.44, 0.45, 0.48);
  vec3 white = vec3(0.53 + 0.29 * luminance);
  coat = mix(coat, mix(dark, white, wing_band), back);
  // Bring the red crown down through the cheeks and throat while keeping the dark eye and bill.
  float collar = smoothstep(0.49, 0.57, source_position.y);
  float beak = 1.0 - smoothstep(0.055, 0.15, source_position.z);
  float facial_feathers = max(smoothstep(0.065, 0.24, luminance), smoothstep(0.14, 0.42, coat.r));
  vec3 crimson = vec3(0.43 + 0.23 * luminance, 0.020 + 0.029 * luminance, 0.033 + 0.022 * luminance);
  coat = mix(coat, crimson, collar * beak * facial_feathers);
 }
 if (crane_fit) {
  // Grey body and slate extremities, retaining the source's cheek and crown.
  float plumage = 1.0-smoothstep(0.677,0.787,source_position.y);
  float iron_stain = smoothstep(0.12,0.34,source_position.y)*
   (1.0-smoothstep(-0.23,0.24,source_position.z));
  vec3 feathers = mix(vec3(0.68,0.67,0.64),vec3(0.77,0.66,0.54),0.48*iron_stain);
  coat *= mix(vec3(1.0),feathers,plumage);
  float legs = (1.0-smoothstep(-0.330,-0.163,source_position.y))*smoothstep(-0.24,-0.12,source_position.z);
  float bill = smoothstep(0.392,0.506,source_position.z);
  coat *= mix(vec3(1.0),vec3(0.51,0.56,0.60),max(legs,bill));
 }
 ALBEDO = coat * albedo_gain;
 if (sturgeon_fit) {
  float draw = sturgeon_sift.y;
  float oval = length(vec2(source_position.x/(0.062+0.012*draw),
   (source_position.z-0.612)/(0.010+0.030*draw)));
  float underside = 1.0-smoothstep(-0.144,-0.112,source_position.y);
  float opening = (1.0-smoothstep(0.77,1.10,oval))*underside;
  float rim = smoothstep(0.84,1.09,oval)*(1.0-smoothstep(1.29,1.53,oval))*underside;
  ALBEDO *= mix(vec3(1.0),vec3(0.25,0.23,0.20),opening*mix(0.68,1.0,draw));
  ALBEDO *= mix(vec3(1.0),vec3(1.05,0.87,0.75),rim*0.58);
 }
 if (raccoon_fit) {
  float tail = smoothstep(0.445,0.55,-source_position.z);
  float ring_axis = -source_position.z+0.009*sin(60.0*source_position.x)+0.008*cos(36.0*source_position.y);
  float band = smoothstep(0.245,0.75,0.5+0.5*cos(TAU*8.3*(ring_axis-0.531)));
  band *= 1.0-smoothstep(0.916,0.95,ring_axis);
  vec3 rings = mix(vec3(0.60,0.57,0.54),vec3(1.63,1.54,1.39),band);
  ALBEDO *= mix(vec3(1.0),rings,tail*0.88);
 }
 if (red_fox) {
  float edge = 0.014*sin(73.0*source_position.x)+0.009*sin(86.0*source_position.y);
  float pale = smoothstep(0.765,0.875,-source_position.z+edge);
  float fur = dot(coat,vec3(0.213,0.715,0.072));
  ALBEDO = mix(ALBEDO,vec3(0.81,0.761,0.671)*(0.71+0.29*fur),pale*0.96);
 }
 NORMAL_MAP = texture(normal_map, UV).rgb;
 ROUGHNESS = 0.85;


 if (kingfisher > 0) {
  // Keep source feather variation and remap the Common Kingfisher colors to the Belted Kingfisher.
  vec3 pt = source_position;
  float detail = 0.66 + 0.89*dot(coat,vec3(0.213,0.715,0.072));
  float chest = smoothstep(-0.304,0.08,pt.z + 0.64*pt.y)
   * smoothstep(-0.20,0.11,pt.z+0.45*pt.y-0.36*abs(pt.x));
  float neck = smoothstep(0.18,0.33,pt.y)*(1.0-smoothstep(0.54,0.67,pt.y));
  float white = chest*(1.0-smoothstep(0.50,0.64,pt.y)) + 0.74*neck*smoothstep(0.018,0.105,pt.z);
  white = min(1.0,white) * smoothstep(-0.57,-0.43,pt.y);
  float breast_band = smoothstep(0.13,0.188,pt.y+0.26*abs(pt.x))
   * (1.0-smoothstep(0.27,0.323,pt.y+0.26*abs(pt.x)));
  float rusty_band = smoothstep(-0.238,-0.177,pt.y+0.36*abs(pt.x))
   * (1.0-smoothstep(-0.094,-0.045,pt.y+0.36*abs(pt.x)));
  float loral = smoothstep(0.25,0.34,pt.z)*smoothstep(0.57,0.614,pt.y)
   * (1.0-smoothstep(0.674,0.737,pt.y))*(1.0-smoothstep(0.134,0.172,abs(pt.x)));
  float beak = smoothstep(0.34,0.45,pt.z);
  float eye = smoothstep(0.59,0.71,pt.y)*(1.0-smoothstep(0.78,0.84,pt.y))
   * smoothstep(0.15,0.22,abs(pt.x))*(1.0-smoothstep(0.05,0.12,abs(pt.z-0.21)));
  float dark = (1.0-smoothstep(0.020,0.14,dot(coat,vec3(0.213,0.715,0.072))))*eye;
  vec3 blue = vec3(0.092,0.146,0.190);
  vec3 plumage = mix(blue,vec3(0.68,0.66,0.59),max(white,loral));
  plumage = mix(plumage,blue*0.72,white*breast_band);
  if (kingfisher==2) plumage = mix(plumage,vec3(0.43,0.116,0.063),white*rusty_band);
  plumage = mix(plumage,vec3(0.025,0.027,0.029),max(beak,dark));
  float feet = (1.0-smoothstep(-0.58,-0.48,pt.y))*smoothstep(-0.34,-0.20,pt.z);
  ALBEDO = mix(plumage*detail,vec3(0.107,0.087,0.070)*detail,feet);
  SPECULAR = mix(0.26,0.48,max(dark,beak));
 }
 if (ground_bird_kind == 7) {
  // Fit American robin feather tracts in bind space, retaining the source feather texture.
  vec3 pt = source_position;
  float luma = dot(coat, vec3(0.213,0.715,0.072));
  float feather_detail = 0.57 + 1.04*luma;
  float flank = 1.0 - smoothstep(0.28,0.40,abs(pt.x));
  float front = smoothstep(0.19,0.40,pt.z);
  float crown = smoothstep(0.41,0.64,pt.y + 0.12*pt.z);
  float bib_edge = pt.y + 0.35*abs(pt.x) - 0.31*(pt.z-0.54);
  float breast = front*flank*smoothstep(-0.39,-0.25,pt.y)*(1.0-smoothstep(0.40,0.49,bib_edge));
  float belly = flank*smoothstep(0.01,0.26,pt.z)*smoothstep(-0.48,-0.40,pt.y)
   * (1.0 - smoothstep(-0.35,-0.24,pt.y));
  float streak = smoothstep(0.10,0.76,sin(pt.x*116.0 + 1.73*sin(pt.y*14.0) + pt.z*19.0));
  float throat = front*smoothstep(0.59,0.69,pt.z)*(1.0-smoothstep(0.097,0.168,abs(pt.x)))*
   smoothstep(0.421,0.475,pt.y)*(1.0-smoothstep(0.575,0.672,pt.y));
  vec2 eye = vec2((pt.y - (pt.x>0.0 ? 0.729 : 0.719))/0.061,(pt.z - 0.603)/0.071);
  float orbit = length(eye);
  float arcs = smoothstep(0.63,0.83,orbit)*(1.0-smoothstep(1.06,1.22,orbit))
   * smoothstep(0.28,0.55,abs(eye.x))*smoothstep(0.106,0.139,abs(pt.x));
  float pupil = (1.0-smoothstep(0.57,0.83,orbit))*smoothstep(0.119,0.155,abs(pt.x));
  float beak = smoothstep(0.771,0.83,pt.z)*smoothstep(0.66,0.75,pt.y);
  vec3 plumage = mix(vec3(0.113,0.119,0.126),vec3(0.031,0.036,0.040),crown);
  plumage = mix(plumage,vec3(0.45,0.177,0.076),breast);
  plumage = mix(plumage,vec3(0.38,0.37,0.34),belly);
  plumage = mix(plumage,vec3(0.44,0.40,0.36),throat*(0.20+0.80*streak));
  plumage = mix(plumage,vec3(0.45,0.42,0.37),0.79*arcs);
  plumage = mix(plumage,vec3(0.008,0.006,0.004),pupil);
  plumage = mix(plumage,vec3(0.51,0.32,0.062),beak);
  float tail = 1.0-smoothstep(-0.50,-0.32,pt.z);
  plumage = mix(plumage,vec3(0.086,0.091,0.099),tail);
  float plumage_mask = max(tail,smoothstep(-0.47,-0.37,pt.y));
  ALBEDO = mix(ALBEDO*vec3(0.84,0.74,0.69),plumage*feather_detail,plumage_mask);
  ROUGHNESS = mix(0.85,0.45,max(beak,pupil));
  SPECULAR = 0.31;
 }
 if (motion == 16) {
  float pixel = fract(dot(floor(FRAGCOORD.xy),vec2(0.754878,0.569840)));
  if ((snake_travel && pixel>=snake_dissolve) || (!snake_travel && pixel<snake_dissolve)) discard;
  ALBEDO *= vec3(0.93,0.87,0.77);
  SPECULAR = 0.27;
  ROUGHNESS = 0.81;
  if (snake_travel && COLOR.a > 0.5) {
   float row = floor(UV.x*113.0);
   vec2 edges = abs(fract(vec2(UV.x*113.0,UV.y*26.0+0.5*mod(row,2.0)))-0.5);
   float scale_rim = smoothstep(0.73,0.96,edges.x+edges.y);
   ALBEDO *= 1.0-0.14*scale_rim;
   NORMAL_MAP = vec3(0.5,0.5,1.0);
  }
 }
 if (motion == 3) {
  ALBEDO *= vec3(0.89,0.74,0.72);
  ROUGHNESS = 0.71;
  SPECULAR = 0.31;
 }
 if (motion == 13) {
  float shell_front = -0.36+0.66*clamp(source_position.z+0.47,0.0,1.0);
  float shell = smoothstep(shell_front-0.05,shell_front+0.03,source_position.y)*
   (1.0-smoothstep(0.24,0.37,source_position.z));
  ALBEDO *= mix(vec3(0.77,0.76,0.71),vec3(0.78,0.74,0.69),shell);
  ROUGHNESS = mix(0.78,0.87,shell);
  SPECULAR = mix(0.34,0.27,shell);
  // Keep the eyes at the tips of the long tentacles as the original mesh shortens.
  vec3 eye_tip = vec3(sign(source_position.x)*0.271,0.601,0.902);
  float eye = 1.0-smoothstep(0.021,0.043,length((source_position-eye_tip)*vec3(1.0,1.06,0.87)));
  ALBEDO = mix(ALBEDO,vec3(0.036,0.027,0.018),0.89*eye);
  ROUGHNESS = mix(ROUGHNESS,0.57,eye);
 }
 if (mouse_fit) {
  // Matte fur and a narrower highlight on the salmon-colored paws.
  float skin = smoothstep(0.11,0.21,coat.r-coat.b);
  ROUGHNESS = mix(0.91,0.67,skin);
  SPECULAR = mix(0.24,0.32,skin);
 }
 if (caribou_fit) {
  // The source hoof texture contains bright highlights. Darken the keratin and keep the fur above it.
  float hoof = 1.0-smoothstep(floor_y+0.032,floor_y+0.088,source_position.y);
  float light_fur = smoothstep(0.32,0.8,dot(coat,vec3(0.213,0.715,0.072)));
  ALBEDO *= mix(mix(vec3(0.94,0.81,0.69),vec3(0.88,0.83,0.75),light_fur),
   vec3(0.46,0.40,0.34),hoof);
  SPECULAR = mix(0.26,0.33,hoof);
  ROUGHNESS = mix(0.94,0.79,hoof);
 }
 if (beaver_fit) {
  float scales = (1.0-smoothstep(-0.721,-0.541,source_position.z))*
   (1.0-smoothstep(-0.431,-0.337,source_position.y));
  vec2 grain = vec2(source_position.x*26.0, source_position.z*29.0);
  grain.x += 0.5*mod(floor(grain.y),2.0);
  vec2 edge = abs(fract(grain)-0.5);
  float lines = smoothstep(0.394,0.491,max(edge.x,edge.y));
  vec3 charcoal = vec3(0.111,0.086,0.064)*(1.0-0.27*lines+0.13*length(coat));
  ALBEDO = mix(ALBEDO,charcoal,scales);
  ROUGHNESS = mix(ROUGHNESS,mix(0.65,0.47,beaver_water),scales);
  NORMAL_MAP_DEPTH = mix(1.0,0.32,scales);
 }
 if (feline_kind > 0) {
  ROUGHNESS = mix(0.87,0.73,smoothstep(-0.07,0.42,source_position.y));
  SPECULAR = 0.43;
  RIM = 0.063;
  RIM_TINT = 0.40;
  if (feline_kind==1) {
   float back_coat = smoothstep(-0.32,0.25,source_position.y)*
    (1.0-0.48*smoothstep(0.49,0.83,source_position.z));
   ALBEDO *= mix(vec3(1.0),vec3(1.035,0.74,0.53),back_coat);
  } else if (lynx_face.z>0.0) {
   // The scan's lips are joined. Give the recessed opening its own shading.
   float shade = lynx_lip_opening(source_position)*smoothstep(0.02,0.20,lynx_face.z);
   ALBEDO = mix(ALBEDO,vec3(0.095,0.043,0.038),shade*0.86);
   SPECULAR = mix(SPECULAR,0.17,shade);
  }
 }
 if (mustelid_kind > 0) {
  ROUGHNESS = mix(0.82,0.48,mustelid_wet);
  ALBEDO *= 1.0-0.13*mustelid_wet;
  SPECULAR = mix(0.43,0.58,mustelid_wet);
 }
 if (rodent_form == 2) {
  float pale_quills = smoothstep(0.41,0.86,dot(coat,vec3(0.213,0.715,0.072)));
  ALBEDO *= mix(vec3(0.58,0.47,0.36),vec3(0.94,0.89,0.79),pale_quills);
  ROUGHNESS = 0.90;
  SPECULAR = 0.23;
 }
 if (webbed_feet) {
  float feather = smoothstep(web_mask.y,0.12,source_position.y);
  ROUGHNESS -= web_shine*feather;
  SPECULAR = mix(0.42,0.50,feather);
  if (web_dark) ALBEDO *= mix(1.0,.18,smoothstep(.43,.91,web_texture));
 }
 if (insect_profile > 0) {
  ALBEDO *= mix(vec3(1.0),insect_wing_tint,insect_membrane);
  float clear_membrane = insect_profile < 4 ? insect_membrane : 0.3*insect_membrane;
  ROUGHNESS = mix(0.86,0.42,clear_membrane);
  BACKLIGHT = ALBEDO * clear_membrane * 0.36;
  RIM = clear_membrane * 0.20;
  RIM_TINT = 0.38;
 }

 if (insect_profile == 6) {
  // Native cecropia markings in the bind-space XY plane of the local atlas scan.
  vec2 q = vec2(abs(source_position.x),source_position.y);
  float scaling = 0.75 + 0.91 * min(0.32,dot(coat,vec3(0.213,0.715,0.072)));
  float leading = smoothstep(-0.068,0.077,q.y + 0.17*(q.x - 0.36));
  float fore_dist = q.x - (0.505 + 0.61*q.y - 0.27*q.y*q.y);
  vec2 polar = (q - vec2(0.282,0.019))/vec2(0.333,0.458);
  float hind_dist = (length(polar)-0.73)*0.38;
  float border = mix(hind_dist,fore_dist,leading);
  float lace = 0.009*sin(q.x*91.0 + q.y*128.0) + 0.004*cos(q.y*141.0-q.x*97.0);
  float appear = smoothstep(-0.076,-0.047,border);
  float edge = smoothstep(0.071,0.126,border+lace - 0.043*leading);
  float outer_lace = smoothstep(0.53,0.90,0.5+0.5*sin((border+lace)*477.0));
  float warm_root = (1.0-smoothstep(0.104,0.34,q.x))*smoothstep(0.02,0.22,q.y);
  vec3 brown = mix(vec3(0.104,0.092,0.082),vec3(0.25,0.047,0.039),warm_root);
  vec3 wing_tone = mix(brown,vec3(0.32,0.093,0.052),appear*(1.0-smoothstep(0.013,0.044,border)));
  float pale_band = smoothstep(-0.021,-0.008,border+lace*0.21)*(1.0-smoothstep(0.006,0.023,border));
  wing_tone = mix(wing_tone,vec3(0.63,0.56,0.41),pale_band);
  wing_tone = mix(wing_tone,vec3(0.30,0.26,0.18),edge*(0.77+0.23*outer_lace));
  float margin = smoothstep(0.126,0.164,border+lace-0.029*leading);
  wing_tone = mix(wing_tone,vec3(0.40,0.37,0.29),margin);
  float fore_crescent = cecropia_crescent(q,vec2(0.432,0.229),vec2(0.084,0.039),0.50);
  float hind_crescent = cecropia_crescent(q,vec2(0.304,-0.144),vec2(0.082,0.067),-0.57);
  float crescent = max(fore_crescent*leading,hind_crescent*(1.0-leading));
  wing_tone = mix(wing_tone,vec3(0.64,0.54,0.38),crescent);
  float eyelid = length((q-vec2(0.862,0.262))/vec2(0.049,0.042));
  wing_tone = mix(wing_tone,vec3(0.24,0.123,0.080),1.0-smoothstep(0.65,1.19,eyelid));
  wing_tone = mix(wing_tone,vec3(0.047,0.038,0.033),1.0-smoothstep(0.41,0.76,eyelid));
  float abdomen = 1.0-smoothstep(0.09,0.21,q.y);
  float stripes = smoothstep(0.81,0.995,0.5+0.5*cos(78.0*q.y+0.2)) * abdomen;
  vec3 body_tone = mix(vec3(0.262,0.045,0.033),vec3(0.53,0.43,0.31),stripes);
  float feeler = smoothstep(0.296,0.361,q.y)*(1.0-smoothstep(-0.107,-0.036,source_position.z));
  body_tone = mix(body_tone,vec3(0.19,0.109,0.051),feeler);
  ALBEDO = mix(body_tone,wing_tone,insect_membrane)*scaling;
  ROUGHNESS = 0.91;
  SPECULAR = 0.16;
  BACKLIGHT = ALBEDO * 0.078 * insect_membrane;
  RIM = 0.032 * insect_membrane;
 }

 if (insect_profile == 7) {
  vec2 q = vec2(abs(source_position.x),source_position.y);
  bool hind = monarch_hind > 0.5;
  float margin = monarch_margin(q,hind);
  float radius = length(q-vec2(0.084,hind ? -0.08 : 0.02));
  float angle = atan(q.y - (hind ? -0.08 : 0.02),q.x-0.084);
  float border = mix(0.052,0.119,smoothstep(0.30,0.84,q.x));
  float dark = 1.0 - smoothstep(border-0.008,border+0.006,margin);
  float grain = fract(sin(dot(q,vec2(1561.3,773.39)))*21786.322);
  float spread = clamp(radius/0.91,0.0,1.0);
  float radial = angle + (hind ? -0.19 : 0.16)*spread*spread;
  float line = abs(sin(radial*(hind ? 13.3 : 15.7)+(hind ? 0.63 : 0.51)));
  float thick = mix(0.17,0.064,smoothstep(0.11,0.73,radius));
  float vein = 1.0-smoothstep(thick,thick+0.069,line);
  float cell = abs(sin(radial*24.7+2.67*spread));
  vein = max(vein,(1.0-smoothstep(0.041,0.103,cell))*smoothstep(0.54,0.81,spread)*float(!hind)*0.61);
  float angle_scaled = angle + (hind ? 0.79 : 0.32)*q.x;
  float spots_a = smoothstep(0.81,0.999,abs(sin(angle_scaled*41.0+1.12)))
   *(1.0-smoothstep(0.005,0.017,abs(margin-0.026)));
  float spots_b = smoothstep(0.87,0.999,abs(sin(angle_scaled*38.0+0.61)))
   *(1.0-smoothstep(0.007,0.022,abs(margin-0.072)));
  float tip_patch = (1.0-smoothstep(0.83,1.13,length((q-vec2(0.792,0.474))/vec2(0.074,0.035))))*float(!hind);
  float ivory = (spots_a + 0.88*spots_b + .82*tip_patch) * smoothstep(0.18,0.31,q.x);
  float dorsal = smoothstep(-0.10,0.50,monarch_top);
  float scale_grain = 0.88+0.11*grain+0.12*dot(coat,vec3(0.213,0.715,0.072));
  vec3 ink = vec3(0.027,0.021,0.019);
  vec3 amber = mix(vec3(0.49,0.103,0.022),vec3(0.74,0.208,0.042),spread);
  amber = mix(amber*vec3(0.88,1.18,1.48),amber,dorsal);
  vec3 pigment = mix(amber,ink,max(dark,vein));
  pigment = mix(pigment,vec3(0.81,0.77,0.66),min(1.0,ivory)*max(dark,tip_patch));
  float thorax_dot = smoothstep(0.86,0.99,sin(source_position.y*94.0+0.32*cos(source_position.x*146.0)))
   *smoothstep(0.035,0.072,abs(source_position.x));
  vec3 chitin = mix(ink*0.68,vec3(0.49,0.45,0.38),0.61*thorax_dot);
  if (checkerspot_fit) {
   vec2 checks = checkerspot_pattern(q,hind);
   float basal = checkerspot_check(q,vec4(.255,hind ? -.127 : .181,.029,.024));
   vec3 surface_ink = mix(vec3(.071,.041,.031),vec3(.034,.026,.025),dorsal);
   vec3 copper = mix(vec3(.53,.167,.066),vec3(.59,.164,.044),dorsal);
   vec3 cream = mix(vec3(.74,.60,.44),vec3(.83,.76,.58),dorsal);
   pigment = mix(surface_ink,copper,max(checks.x,.79*basal));
   pigment = mix(pigment,cream,checks.y);
   chitin = mix(surface_ink*0.64,vec3(0.33,0.23,0.17),.43*thorax_dot);
  }
  ALBEDO = mix(chitin,pigment,insect_membrane)*scale_grain;
  ROUGHNESS = 0.87;
  SPECULAR = 0.21;
  BACKLIGHT = ALBEDO*0.092*insect_membrane;
  RIM = 0.035*insect_membrane;
 }
 if (arthropod_kind == 2 || arthropod_kind == 3) {
  float shell = smoothstep(-0.17,0.045,source_position.y) *
   (1.0-smoothstep(0.29,0.55,source_position.z));
  ROUGHNESS = mix(0.82,arthropod_kind==2 ? 0.42 : 0.36,shell);
  SPECULAR = mix(0.45,0.60,shell);
  if (arthropod_kind == 3) {
   float angle = pow(1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0),2.0);
   ALBEDO *= mix(vec3(1.0),mix(vec3(0.94,1.1,0.96),vec3(0.79,1.03,1.23),angle),shell);
   METALLIC = 0.24*shell;
  }
 }
 if (arthropod_kind == 8) {
  ROUGHNESS = 0.87;
  SPECULAR = 0.27;
  ALBEDO *= vec3(0.88,0.80,0.71);
 }
 if (arthropod_kind == 9) {
  ROUGHNESS = 0.71;
  SPECULAR = 0.31;
  float soft_body = max(0.23,dot(coat,vec3(0.213,0.715,0.072)));
  ALBEDO = mix(ALBEDO*vec3(0.71,0.67,0.74),soft_body*vec3(0.64,0.68,0.46),0.42);
 }
 if (arthropod_kind == 12) {
  float roof = (1.0-smoothstep(-0.38,0.19,source_position.z))*
    smoothstep(-0.16,0.11,source_position.y+0.54*abs(source_position.x));
  float membrane = roof*smoothstep(0.27,0.68,dot(coat,vec3(0.213,0.715,0.072)));
  vec3 rest = ALBEDO*vec3(0.60,0.68,0.63);
  float ring = 0.88+0.12*cos(source_position.z*39.0);
  vec3 abdomen = ring*mix(vec3(0.074,0.086,0.046),vec3(0.133,0.148,0.078),clamp(coat.g,0.0,1.0));
  ALBEDO = mix(ALBEDO,mix(rest,abdomen,cicada_pose.w),membrane);
  ROUGHNESS = 0.79;
  SPECULAR = 0.22;
 }
 if (arthropod_kind == 11) {
  float abdomen = smoothstep(0.12,0.31,source_position.y)*(1.0-smoothstep(-0.13,-0.03,source_position.z));
  float yellow = smoothstep(0.028,0.24,coat.r-coat.b);
  ALBEDO *= mix(vec3(0.87),mix(vec3(0.48,0.52,0.54),vec3(1.08,0.93,0.49),yellow),abdomen);
  ROUGHNESS = 0.84;
  SPECULAR = 0.19;
 }
 if (arthropod_kind >= 5 && arthropod_kind <= 7) {
  float along = source_position.z*arthropod_forward;
  float leaf_wing = smoothstep(-0.14,0.12,source_position.y)*(1.0-smoothstep(-0.02,0.34,along));
  ROUGHNESS = mix(0.86,arthropod_kind==6 ? 0.63 : 0.73,leaf_wing);
  SPECULAR = mix(0.35,0.43,leaf_wing);
 }
 if (fish_swim) {
  ALBEDO *= fish_skin_gain;
  ROUGHNESS = 0.54;
  if (fish_roughness_channel >= 0) {
   vec4 material = texture(fish_roughness, UV);
   float map_value = fish_roughness_channel==4
    ? dot(material.rgb,vec3(0.213,0.715,0.072))
    : material[clamp(fish_roughness_channel, 0, 3)];
   ROUGHNESS = mix(0.36, 0.69, map_value);
  }
  SPECULAR = 0.44;
  RIM = 0.085;
  RIM_TINT = 0.42;
 }
 if (canid) {
  if (canid_roughness_channel >= 0) {
   // Keep the original roughness variation while clamping fur to a matte range.
   vec4 material = texture(canid_roughness_map, UV);
   float roughness = canid_roughness_channel == 4
    ? dot(material.rgb, vec3(0.213, 0.715, 0.072))
    : material[clamp(canid_roughness_channel, 0, 3)];
   ROUGHNESS = mix(0.66, 0.99, roughness);
  }
  float muzzle = smoothstep(0.71, 0.91, source_position.z);
  float dark = 1.0 - smoothstep(0.035, 0.142, dot(coat, vec3(0.213, 0.715, 0.072)));
  ROUGHNESS = mix(ROUGHNESS, 0.32, muzzle * dark);
 }
 if (cone_feeder && source_position.z > 0.45 && source_position.y > 0.07) {
  ROUGHNESS = mix(0.19, 0.85, smoothstep(0.009, 0.050, coat.r));
 }
}
