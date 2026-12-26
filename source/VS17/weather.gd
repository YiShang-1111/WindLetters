extends Node3D

const CLOUD := preload("res://cloudsea.gdshader")
const LOW := Vector3(-462.0,27.0,-454.0)
const HIGH := Vector3(462.0,92.0,438.0)
var cloud: MeshInstance3D
var material: ShaderMaterial
var entry_amount := 0.0
var clock := 0.0
var simple := false
var volume_texture: NoiseTexture3D
var last_day := -1

func _ready() -> void:
	var field := FastNoiseLite.new()
	field.seed = 608223
	field.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	field.frequency = 0.044
	field.fractal_type = FastNoiseLite.FRACTAL_FBM
	field.fractal_octaves = 4
	field.fractal_lacunarity = 2.0
	field.fractal_gain = 0.53
	volume_texture = NoiseTexture3D.new()
	volume_texture.width = 56
	volume_texture.height = 56
	volume_texture.depth = 56
	volume_texture.seamless = true
	volume_texture.seamless_blend_skirt = 0.17
	volume_texture.normalize = true
	volume_texture.noise = field
	material = ShaderMaterial.new()
	material.shader = CLOUD
	material.set_shader_parameter("field",volume_texture)
	material.set_shader_parameter("low_corner",LOW)
	material.set_shader_parameter("high_corner",HIGH)
	material.render_priority = 10
	var box := BoxMesh.new()
	box.size = HIGH-LOW
	cloud = MeshInstance3D.new()
	cloud.name = "Cloud sea — western lee, snow shelf and tide bank"
	cloud.mesh = box
	cloud.material_override = material
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.position = (LOW+HIGH)*0.5
	cloud.extra_cull_margin = 24.0
	add_child(cloud)

func change_quality() -> bool:
	simple = not simple
	material.set_shader_parameter("steps",11 if simple else 24)
	return simple

func _zone(at: Vector3, center: Vector2, rad: Vector2) -> float:
	var q := (Vector2(at.x,at.z)-center)/rad
	return 1.0-smoothstep(0.66,1.10,q.length())

func update(dt: float, at: Vector3, hour: int) -> float:
	clock += dt
	var west := _zone(at,Vector2(-232,-43),Vector2(175,211))
	var north := _zone(at,Vector2(-31,-226),Vector2(225,120))
	var coast := _zone(at,Vector2(256,211),Vector2(160,152))
	var y := 39.0+12.0*north+7.0*coast
	var vertical := smoothstep(y-6.0,y+6.0,at.y)*(1.0-smoothstep(y+12.0,y+26.0,at.y))
	var veil := maxf(maxf(west,north),coast)*vertical
	entry_amount = lerpf(entry_amount,veil,1.0-exp(-dt*1.35))
	material.set_shader_parameter("wind_time",clock)
	if hour != last_day:
		last_day = hour
		material.set_shader_parameter("high_light",[Color("#f4f4ee"),Color("#ffe8ce"),Color("#a7bad9")][hour])
		material.set_shader_parameter("deep_light",[Color("#899fb9"),Color("#9b8da9"),Color("#526787")][hour])
	return entry_amount
