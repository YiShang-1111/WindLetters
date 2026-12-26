extends Node3D
# Each bank has a real interior. Conservative world-space boxes bound the march
# so a rider at the village does not pay for the clouds behind the camera.
const LO := Vector3(-1080,60,-1070)
const HI := Vector3(-230,182,-265)
const HIGH_PASS := [Vector3(-398,90,405),Vector3(392,228,993)]
const EYE := [Vector3(-1113,176,-1025),Vector3(-477,658,-345)]
const NORMAL := [23,21,26]
const LITE := [11,10,12]
var mist: ShaderMaterial
var low_mode := false
var last_day := -1
var high_clouds: Array[ShaderMaterial] = []
var _banks: Array[ShaderMaterial] = []

func build(field: Texture3D) -> void:
	# One small tile shared across three volumes. Nearest-feature distance
	# makes gently rounded lobes; weather's existing fBm erodes their edges.
	var cells := FastNoiseLite.new()
	cells.seed = 9177
	cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells.frequency = .073
	cells.fractal_type = FastNoiseLite.FRACTAL_NONE
	cells.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	var billows := NoiseTexture3D.new()
	billows.width = 64
	billows.height = 64
	billows.depth = 64
	billows.seamless = true
	billows.seamless_blend_skirt = .16
	billows.normalize = true
	billows.noise = cells
	var banks := preload("res://v7_cloudsea.gdshader")
	mist = _bank("月雾断崖 · 云海",LO,HI,banks,field,billows,8)
	var pass_cloud := _bank("银松山谷 · 山积云",HIGH_PASS[0],HIGH_PASS[1],banks,field,billows,8)
	pass_cloud.set_shader_parameter("alpine",true)
	var cyclone := _bank("天穹古城 · 风眼",EYE[0],EYE[1],preload("res://v7_vortex.gdshader"),field,billows,6)
	high_clouds.append(cyclone)

func _bank(label:String, lo:Vector3, hi:Vector3, shader:Shader, field:Texture3D, billows:Texture3D, priority:int) -> ShaderMaterial:
	var dye := ShaderMaterial.new()
	dye.shader = shader
	dye.set_shader_parameter("field",field)
	dye.set_shader_parameter("billows",billows)
	dye.set_shader_parameter("low_corner",lo)
	dye.set_shader_parameter("high_corner",hi)
	dye.set_shader_parameter("steps",NORMAL[_banks.size()])
	dye.render_priority = priority
	_banks.append(dye)
	var box := BoxMesh.new()
	box.size = hi-lo
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = box
	node.position = (lo+hi)*.5
	node.material_override = dye
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return dye

func tick(t:float, hour:int, cheap:bool) -> void:
	# The volumes occupy distinct height ranges. Reverse the draw order
	# above them so the distant shelf cannot paint over the near eye wall.
	var camera := get_viewport().get_camera_3d()
	if camera and not high_clouds.is_empty():
		var top_order := 11 if camera.global_position.y>191. else 6
		if high_clouds[0].render_priority != top_order:
			high_clouds[0].render_priority = top_order
	for i in _banks.size():
		var dye := _banks[i]
		dye.set_shader_parameter("wind_time",t)
		if low_mode != cheap:
			dye.set_shader_parameter("steps",LITE[i] if cheap else NORMAL[i])
		if last_day != hour:
			dye.set_shader_parameter("high_light",[Color("fffdf4"),Color("ffe1b6"),Color("d8e6ff")][hour])
			dye.set_shader_parameter("deep_light",[Color("6487b4"),Color("735b86"),Color("334671")][hour])
			dye.set_shader_parameter("sunward",[Vector3(-.58,.69,.44),Vector3(-.87,.33,.39),Vector3(-.52,.36,-.76)][hour])
	low_mode = cheap
	last_day = hour
