extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const NAMES := [&"Granite",&"Slate",&"Sandstone"]
const TONES := [Color(.51,.48,.44),Color(.31,.36,.39),Color(.63,.45,.31)]

static func material(kind: int, moss: float) -> ShaderMaterial:
 var stone := ShaderMaterial.new()
 stone.shader = preload("res://shaders/woodland_stone.gdshader")
 stone.set_shader_parameter("stone_type",kind)
 stone.set_shader_parameter("base_tone",TONES[kind])
 stone.set_shader_parameter("moss_cover",moss)
 return stone

static func rock_mesh(kind: int, phase: float) -> ArrayMesh:
 var surface := Forms.start()
 var height := [.55,.37,.47]
 var width := [.52,.61,.57]
 Forms.cluster(surface,Vector3.ZERO,Vector3(width[kind],height[kind],.51),phase,Color.WHITE,9,5)
 return Forms.finish(surface)
