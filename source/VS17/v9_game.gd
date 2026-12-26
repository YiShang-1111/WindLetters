extends "res://v8_game.gd"

const GRADE_EFFECT := preload("res://v9_grade.gdshader")
const PAINT_SAVE := "user://wind_letters_visuals.cfg"
var painted_light := true
var grade_filter: ColorRect
var grade_fill: ShaderMaterial
var city_paint: ShaderMaterial
var water_paint: ShaderMaterial
var visual_mix := Vector3(1.,0.,0.)
var classic_sun_color := Color("ffe8c1")
var classic_sun_energy := .79
var classic_fog_color := Color("c0d8df")
var paint_lighting_initialized := false
var render_qa := false
var render_ticks := 0
var street_lamps: Array[OmniLight3D] = []
var fixed_profile := -1

func _ready() -> void:
	var f := ConfigFile.new()
	if f.load(PAINT_SAVE)==OK:
		painted_light=bool(f.get_value("image","painted_light",true))
	render_qa = "--render-smoke" in OS.get_cmdline_user_args()
	if render_qa: painted_light=true
	super._ready()
	city_paint=capital.get("_mat") as ShaderMaterial
	var water := land.find_child("Tide · wavelets",false,false) as MeshInstance3D
	if water: water_paint=water.material_override as ShaderMaterial
	var layer := CanvasLayer.new()
	layer.layer=-1
	add_child(layer)
	grade_filter=ColorRect.new()
	grade_filter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	grade_filter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grade_fill=ShaderMaterial.new()
	grade_fill.shader=GRADE_EFFECT
	grade_filter.material=grade_fill
	layer.add_child(grade_filter)
	grade_filter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_relight(1.0,true)
	if render_qa:
		_begin()

func _begin() -> void:
	super._begin()
	if render_qa or OS.get_cmdline_user_args().is_empty():
		_notify("L 切换绘卷光色 · M 大地图 · F 骑扫帚")

func _unhandled_input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode==KEY_L and not event.echo and not paused and not map_open and not journal_open and not talk_on:
		painted_light=not painted_light
		_relight(1.0,true)
		if not render_qa:
			var f:=ConfigFile.new()
			f.set_value("image","painted_light",painted_light)
			f.save(PAINT_SAVE)
		_notify("画面 · 绘卷光色" if painted_light else "画面 · 原色光照")
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)

func _update_light(dt:float)->void:
	# Parent interpolation keeps running on its own values. Without this
	# isolation, repeated overriding would cause the L toggle to drift.
	if paint_lighting_initialized:
		sun.light_color=classic_sun_color
		sun.light_energy=classic_sun_energy
		env.fog_light_color=classic_fog_color
	super._update_light(dt)
	classic_sun_color=sun.light_color
	classic_sun_energy=sun.light_energy
	classic_fog_color=env.fog_light_color
	paint_lighting_initialized=true
	_relight(dt)

func _relight(dt:float,snap:=false)->void:
	if not is_instance_valid(sun) or not is_instance_valid(env): return
	var by := [Vector3(1.,0.,0.),Vector3(0.,1.,0.),Vector3(0.,0.,1.)]
	var goal:Vector3 = by[clampi(int(day),0,2)]
	visual_mix=goal if snap else visual_mix.lerp(goal,1.-exp(-dt*1.08))
	var d:=visual_mix.x
	var g:=visual_mix.y
	var n:=visual_mix.z
	if grade_filter:
		grade_filter.visible=painted_light
		grade_fill.set_shader_parameter("hour_weights",visual_mix)
	if city_paint:
		city_paint.set_shader_parameter("paint_mix",1. if painted_light else 0.)
		city_paint.set_shader_parameter("paint_hour",visual_mix)
	if water_paint:
		water_paint.set_shader_parameter("ink_water",1. if painted_light else 0.)
		water_paint.set_shader_parameter("ink_hour",visual_mix)
	sky_mat.set_shader_parameter("v9_ink",1. if painted_light else 0.)
	var profile := int(painted_light)
	if fixed_profile!=profile:
		fixed_profile=profile
		sun.directional_shadow_max_distance=218. if painted_light else 230.
		sun.shadow_bias=.050 if painted_light else .064
		sun.shadow_normal_bias=.295 if painted_light else .42
		sun.directional_shadow_blend_splits=painted_light
	_update_lamp_pools(g*.23+n*.79 if painted_light else 0.)
	if not painted_light:
		sun.light_color=classic_sun_color
		sun.light_energy=classic_sun_energy
		env.ambient_light_color=Color("c4d8ee")
		env.ambient_light_energy=.50
		env.fog_light_color=classic_fog_color
		env.fog_depth_curve=1.2
		env.tonemap_exposure=1.
		return
	var tint:=Color("fff2d8")*d+Color("ffcc98")*g+Color("b2cef5")*n
	tint.a=1.
	sun.light_color=tint
	sun.light_energy=.71*d+.67*g+.365*n
	var warm:=Color("bfd4f3")*d+Color("c3b9e5")*g+Color("97aede")*n
	warm.a=1.
	env.ambient_light_color=warm
	env.ambient_light_energy=.43*d+.378*g+.314*n
	var atmospheric:=Color("c0d9e5")*d+Color("d6b2be")*g+Color("7f9bc5")*n
	atmospheric.a=1.
	env.fog_light_color=atmospheric
	# Retain V8's local cloud attenuation and clear lookout corridors.
	# Stage distant ridges with a cooler aerial perspective instead of opaque mist.
	env.fog_depth_curve=.98*d+1.08*g+1.12*n
	env.tonemap_exposure=.95*d+.98*g+1.00*n
	sun.rotation_degrees=Vector3(-40.,-58.,0.)*d+Vector3(-12.,-118.,0.)*g+Vector3(-36.,-139.,0.)*n

func _physics_process(dt:float)->void:
	if render_qa:
		render_ticks+=1
		match render_ticks:
			8: qa_key(KEY_L,true)
			10: qa_key(KEY_L,false)
			19: assert(not painted_light and not grade_filter.visible,"L must allow ungraded rendering")
			20: qa_key(KEY_L,true)
			22: qa_key(KEY_L,false)
			32:
				assert(painted_light and grade_filter.visible,"L must restore painted rendering")
				assert(float(city_paint.get_shader_parameter("paint_mix"))==1.,"City materials must follow the preset")
				assert(is_instance_valid(water_paint) and float(water_paint.get_shader_parameter("ink_water"))==1.,"Water materials must follow the preset")
				print("RENDER_V9_OK: both profiles, HUD independent, city follows preset")
				get_tree().quit()
	super._physics_process(dt)

func _make_lamp_pools()->void:
	# Small warm pools near actual street furniture. No extra shadow maps;
	# distant lights are disabled rather than taking a Compatibility slot.
	var lights := [
		Vector3(-4.8,3.12,-27.5),Vector3(5.92,3.05,-35.0),
		Vector3(-6.16,3.30,-52.6),Vector3(12.6,3.05,-61.8),
		Vector3(119.0,3.45,-68.2),Vector3(150.3,3.65,-76.1),
		Vector3(-24.0,2.94,627.1),Vector3(4.8,2.88,667.6),
	]
	for p:Vector3 in lights:
		var lamp:=OmniLight3D.new()
		lamp.name="Amber bounce"
		lamp.position=Vector3(p.x,float(land.height_at(p.x,p.z))+p.y,p.z)
		lamp.light_color=Color("ffc581")
		lamp.light_energy=0.
		lamp.light_specular=.02
		lamp.omni_range=8.8
		lamp.omni_attenuation=1.63
		lamp.shadow_enabled=false
		lamp.hide()
		add_child(lamp)
		street_lamps.append(lamp)

func _update_lamp_pools(w:float)->void:
	if not is_instance_valid(cam): return
	for lamp in street_lamps:
		var nearby:=lamp.position.distance_squared_to(cam.position)<2601.
		lamp.visible=w>.025 and nearby
		if lamp.visible: lamp.light_energy=w
