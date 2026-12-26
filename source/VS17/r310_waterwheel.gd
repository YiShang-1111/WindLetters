extends Node3D
## The wheel, its draining buckets and their wake share one shaft angle.
## All geometry lives in the mill's old fixture. No per-frame mesh generation.
const MILL:=preload("res://r320_mill.gd")
const WATER:=preload("res://r320_streams.gd")
const JOINERY:=preload("res://r320_oak.gdshader")
const RUNOFF:=preload("res://r320_runoff.gdshader")
const SPEED:=.37
var level:=Vector3.ZERO
var blades:MeshInstance3D
var clock_angle:=0.
var timber:ShaderMaterial
var spray:ShaderMaterial
var host:Node

func _batch(label:String,source:ArrayMesh,at:Vector3,material:ShaderMaterial,reach:float,casts:bool)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=label
	part.mesh=source
	part.position=at
	part.material_override=material
	if not casts:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.visibility_range_end=reach
	add_child(part)
	return part

func mount(city:Node3D,p:Vector3)->void:
	name="R310_RunningWaterwheel"
	level=p
	host=city.get_parent()
	timber=ShaderMaterial.new()
	timber.shader=JOINERY
	spray=ShaderMaterial.new()
	spray.shader=RUNOFF
	spray.render_priority=-19
	var carpenter:=MILL.new()
	blades=_batch("Paddles",carpenter.wheel(),p,timber,0.,true)
	var station:=_batch("R320_Wisteria",carpenter.house(),Vector3(p.x,0.,p.z),timber,147.,false)
	var runoff:=_batch("R320_FallingWater",WATER.new().cook(),p,spray,90.,false)
	runoff.custom_aabb=AABB(Vector3(-2.31,-2.89,-3.99),Vector3(2.40,6.33,6.17))
	station.extra_cull_margin=.13
	city.add_child(self)
	city.stats["r320_mill"]={"axle":p,"wedges":14,"housing":station.mesh.get_faces().size()/3,"wheel":blades.mesh.get_faces().size()/3,"streams":runoff.mesh.get_faces().size()/3}

func _process(dt:float)->void:
	var cam:=get_viewport().get_camera_3d()
	if cam==null or cam.global_position.distance_squared_to(level)>62500.:return
	if not is_instance_valid(host) or not host.is_node_ready() or not host.is_physics_processing():return
	if not bool(host.get("started")) or not host.call("_can_walk"):return
	clock_angle=fposmod(clock_angle+dt*SPEED,TAU)
	blades.rotation.x=clock_angle
	var night:=clampf(float(host.get("night_mix"))+.44*float(host.get("dusk_mix")),0.,1.)
	timber.set_shader_parameter("night",night)
	timber.set_shader_parameter("turn",clock_angle)
	spray.set_shader_parameter("night",night)
	spray.set_shader_parameter("turn",clock_angle)
