extends "res://v15_game.gd"

const CLIMATE := preload("res://v16_climate.gd")
const CUMULUS := preload("res://v16_volume.gd")
var v16_climate: Node3D
var v16_cloud: Node3D

func _ready() -> void:
	super._ready()
	v16_climate=CLIMATE.new()
	v16_climate.name="Pressure fronts and cloud light"
	add_child(v16_climate)
	v16_climate.build(sky_mat,land,capital)
	v16_cloud=CUMULUS.new()
	v16_cloud.name="Traversable cumulus clouds"
	add_child(v16_cloud)
	v16_cloud.build()

func _unhandled_input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_H and _can_walk() and is_instance_valid(v16_climate):
		_notify(str(v16_climate.bump()))
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)

func _update_light(dt:float) -> void:
	super._update_light(dt)
	if not is_instance_valid(v16_climate): return
	var cheap:=bool(weather.simple)
	v16_climate.update(cam,sun,int(day),cheap,dt,_can_walk())
	var curve:Vector3=v16_climate.climate
	sun.light_energy*=float(v16_climate.light_scale())
	if is_instance_valid(weather) and is_instance_valid(weather.material):
		weather.material.set_shader_parameter("wall_veil",v16_climate.facade_cloud())
	if curve.y>.005:
		env.fog_depth_end=lerpf(env.fog_depth_end,minf(env.fog_depth_end,690.),curve.y*.77)
		env.fog_depth_begin=lerpf(env.fog_depth_begin,30.,curve.y*.57)
		env.fog_light_color=env.fog_light_color.lerp(Color("9baebc") if day!=2 else Color("4a6083"),curve.y*.52)
	if is_instance_valid(v16_cloud):
		v16_cloud.update_view(cam,pos,int(day),float(v16_climate.cloud_amount()),cheap,dt)
