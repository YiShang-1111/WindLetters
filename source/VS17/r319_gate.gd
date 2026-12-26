extends Node3D
## The wayfarers’ gate. A local response to this traveller, not a quest trigger.
## Only reads the native player pose and light; no effect on walking or saves.
const DRESS:=preload("res://r319_arch.gd")
const INLAY:=preload("res://r319_inlay.gdshader")
const NAME:=preload("res://r312_names.gd")
var center:Vector3
var world:Node
var glaze:ShaderMaterial
var welcome:=0.
var night:=0.
var elapsed:=0.
var direction:=-1.
var crossed:=false
var face_yaw:=0.
var floor_y:=0.

func mount(city:Node3D,at:Vector3,normal:Vector2)->void:
	name="R319_SouthGate"
	position=at
	center=at
	face_yaw=atan2(normal.x,normal.y)
	rotation.y=face_yaw
	floor_y=8.2-at.y # the original G01 ramp is flat between z=399 and 415
	world=city.get_parent()
	glaze=ShaderMaterial.new()
	glaze.shader=INLAY
	var artisan:=DRESS.new()
	var stone:=MeshInstance3D.new()
	stone.name="LapisAndLimestone"
	stone.mesh=artisan.compose(face_yaw,floor_y)
	stone.material_override=glaze
	stone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stone.extra_cull_margin=.38
	add_child(stone)
	for k in [1.,-1.]:
		var plaque:=Label3D.new()
		plaque.name="Welcome" if k>0. else "Farewell"
		plaque.text=NAME.COUNTRY if k>0. else "愿有好风"
		plaque.font=load("res://assets/TypeSans.otf")
		plaque.font_size=102
		plaque.pixel_size=.0095
		plaque.outline_size=6
		plaque.outline_modulate=Color("293b54")
		plaque.modulate=Color("ffe1a4")
		plaque.position=Vector3(0.,14.263,k*4.083+(1.8 if k>0. else 0.))
		plaque.rotation.y=0. if k>0. else PI
		plaque.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plaque.visibility_range_end=145.
		add_child(plaque)
	city.add_child(self)
	city.stats["r319_gate"]={"center":center,"mesh_triangles":artisan.triangles,"plaques":2,"interior":2}

func _physics_process(dt:float)->void:
	if not is_instance_valid(world) or not world.is_node_ready() or not world.is_physics_processing():return
	if not bool(world.get("started")) or not world.call("_can_walk"):return
	glaze.set_shader_parameter("street_air",world.air_field.wave)
	var player:Vector3=world.get("pos")
	var local:=transform.basis.transposed()*(player-center)
	var across:=absf(local.x)
	var depth:=absf(local.z)
	# Reject the flanking towers, wall walk and overflight; admit low broom passes.
	var ceiling:=8.05+sqrt(maxf(0.,24.75-local.x*local.x))
	var weight:=(1.-smoothstep(4.34,5.25,across))*(1.-smoothstep(5.7,12.6,depth))
	weight*=smoothstep(-.45,.77,local.y)*(1.-smoothstep(ceiling-1.,ceiling+.10,local.y))
	if depth>13. or across>6. or local.y>ceiling+1.:crossed=false
	if not crossed and weight>.015:
		crossed=true
		direction=-1. if local.z>=0. else 1.
	# The wave travels through the hall, not along the camera heading.
	welcome=move_toward(welcome,weight,dt*(5.45 if weight>welcome else 1.24))
	elapsed=fposmod(elapsed+dt,192.)
	night=clampf(float(world.get("night_mix"))+.46*float(world.get("dusk_mix")),0.,1.)
	glaze.set_shader_parameter("tide",Vector4(elapsed,welcome,direction,night))
