extends Node3D
## One movement, four faces. The host has three lighting presets but no civil
## clock; these local readings are art direction, not a save or OS clock.
const DIAL:=preload("res://r318_relief.gd")
const FINISH:=preload("res://r318_ormolu.gdshader")
const ANCHORS:=[36720.,63720.,76560.] # 10:12, 17:42, 21:16
const SETTLE:=2.4
var phase:=0
var seconds:=0.
var angles:=Vector3.ZERO
var night:=0.
var solar:=0.
var age:=SETTLE
var prior:=Vector3.ZERO
var prior_orbit:=0.
var enamel:ShaderMaterial
var world:Node

func _read(t:float)->Vector3:
	return Vector3(fposmod(t,43200.)/43200.,fposmod(t,3600.)/3600.,fposmod(t,60.)/60.)*TAU

func _show()->void:
	enamel.set_shader_parameter("hands",Vector4(angles.x,angles.y,angles.z,solar))
	enamel.set_shader_parameter("night",night)

func fit(city:Node3D,base:Vector3)->void:
	name="R318_Astrarium"
	position=base
	world=city.get_parent()
	phase=clampi(int(world.get("day")),0,2)
	seconds=ANCHORS[phase]
	angles=_read(seconds)
	solar=seconds*TAU/86400.-PI
	enamel=ShaderMaterial.new()
	enamel.shader=FINISH
	var kit:=DIAL.new()
	for j in 4:
		var node:=MeshInstance3D.new()
		node.name=["Face_E","Face_S","Face_W","Face_N"][j]
		node.rotation.y=PI*.5*(1.-j)
		node.mesh=kit.build_face(j%2==0) if j<2 else get_child(j-2).mesh
		node.material_override=enamel
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_show()
	city.add_child(self)
	city.stats["r318_clock"]={"faces":4,"base":base,"area_meshes":2,"triangles":kit.triangles*2,"phase_seconds":ANCHORS}

func _physics_process(dt:float)->void:
	if not world or not world.is_node_ready() or not world.is_physics_processing():return
	if not bool(world.get("started")) or not world.call("_can_walk"):return
	var next:=clampi(int(world.get("day")),0,2)
	if next!=phase:
		phase=next
		prior=angles
		prior_orbit=solar
		seconds=ANCHORS[next]
		age=0.
	age=minf(age+dt,SETTLE)
	seconds=fposmod(seconds+dt,86400.)
	var goal:=_read(seconds)
	var orbit:=seconds*TAU/86400.-PI
	night=clampf(float(world.get("night_mix"))+.53*float(world.get("dusk_mix")),0.,1.)
	if age<SETTLE:
		var t:=smoothstep(0.,SETTLE,age)
		angles=Vector3(lerp_angle(prior.x,goal.x,t),lerp_angle(prior.y,goal.y,t),lerp_angle(prior.z,goal.z,t))
		solar=lerp_angle(prior_orbit,orbit,t)
	else:
		angles=goal
		solar=orbit
	_show()
