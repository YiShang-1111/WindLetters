extends Node3D
## Broad, slow weather fronts and a common moving light field.
## Local ray-marched cloud / eye volumes are owned by their own renderers.
const PERIOD := 72.
const ORDER := [1,0,1,2,1,0,3,2,0,1]
const KINDS := ["晴天","晴天积云","多云","阵雨"]
# coverage / drizzle / dry haze (local traversable cells use their own density).
const MODES := [Vector3(.235,0.,.02),Vector3(.58,0.,.08),Vector3(.78,0.,.24),Vector3(.94,.92,.39)]
const SHAFTS := preload("res://v16_shafts.gdshader")
const PRECIP := preload("res://v16_rain.gdshader")
const ORIGINS := [Vector3(312.,156.,-71.),Vector3(-310.,164.,-98.),Vector3(-422.,173.,-214.),Vector3(374.,188.,-226.)]
var climate:=MODES[1]
var weather_time:=0.
var manual:=-1
var current:=1
var _phase:=0.
var _update_in:=0.
var _light_dir:=Vector3(-.5,.7,.45)
var _sky:ShaderMaterial
var _materials:Array[ShaderMaterial]=[]
var _shade:Texture2D
var _rays:Array[MeshInstance3D]=[]
var _rain:MultiMeshInstance3D
var _rain_m:ShaderMaterial
var _last_rain_count:=0
var _beam_count:=0

func build(sky:ShaderMaterial,ground:Node3D,capital:Node3D) -> void:
	_sky=sky
	var field:=FastNoiseLite.new()
	field.seed=861108
	field.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	field.frequency=.019
	field.fractal_type=FastNoiseLite.FRACTAL_FBM
	field.fractal_octaves=5
	field.fractal_gain=.56
	var noise:=field.get_seamless_image(256,256,false,false,.18)
	noise.generate_mipmaps()
	_shade=ImageTexture.create_from_image(noise)
	_sky.set_shader_parameter("sky_field",_shade)
	var first:Node=ground.find_child("Landscape_*",false,false)
	if first is MeshInstance3D and first.material_override is ShaderMaterial:
		_materials.append(first.material_override)
	var far:=ground.get("_massif_dye") as ShaderMaterial
	if far and not _materials.has(far): _materials.append(far)
	var streets:=capital.get("_mat") as ShaderMaterial
	if streets: _materials.append(streets)
	for dye in _materials: dye.set_shader_parameter("v16_sky_field",_shade)
	for i in ORIGINS.size():
		var pane:=MeshInstance3D.new()
		pane.name="Cloud opening · light %d" % i
		pane.mesh=QuadMesh.new()
		pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm:=ShaderMaterial.new()
		sm.shader=SHAFTS
		sm.render_priority=2
		pane.material_override=sm
		pane.hide()
		add_child(pane)
		_rays.append(pane)
	_rain=MultiMeshInstance3D.new()
	_rain.name="Rain close to the traveller"
	_rain.multimesh=MultiMesh.new()
	_rain.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	_rain.multimesh.mesh=QuadMesh.new()
	_rain.multimesh.instance_count=174
	_rain.multimesh.visible_instance_count=0
	_rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain_m=ShaderMaterial.new()
	_rain_m.shader=PRECIP
	_rain_m.render_priority=1
	_rain.material_override=_rain_m
	_rain.hide()
	add_child(_rain)

func bump() -> String:
	manual = (manual+2)%5-1
	return "天气 · 自然轮换" if manual<0 else "天气 · "+KINDS[manual]

func mode_at(t:float) -> int:
	return int(ORDER[floori(fposmod(t,PERIOD*ORDER.size())/PERIOD)])

func snap(which:int) -> void:
	manual=clampi(which,0,3)
	current=manual
	climate=MODES[manual]
	_update_in=0.

func update(eye:Camera3D,solar:DirectionalLight3D,hour:int,lightweight:bool,dt:float,advance:bool) -> void:
	if not is_instance_valid(eye): return
	var small:=clampf(dt,0.,.12)
	if advance: weather_time+=small
	# Clouds keep drifting slowly while the title/atlas is open. Weather
	# transitions themselves only advance in play and do not reset saves.
	_phase=fposmod(_phase+small,8192.)
	current=mode_at(weather_time) if manual<0 else manual
	var target:Vector3=MODES[current]
	if manual<0:
		var slot:=fposmod(weather_time,PERIOD)
		target=target.lerp(Vector3(MODES[mode_at(weather_time+PERIOD)]),smoothstep(PERIOD-10.,PERIOD,slot))
	climate=climate.lerp(target,1.-exp(-small*(1.22 if manual>=0 else .76)))
	_light_dir=solar.global_transform.basis.z.normalized()
	var night:=1. if hour==2 else 0.
	_update_in-=small
	if _update_in<=0.:
		_update_in=.083 if not lightweight else .167
		var field:=Vector4(climate.x,climate.y,climate.z,night)
		_sky.set_shader_parameter("sky_weather",field)
		_sky.set_shader_parameter("sky_time",_phase)
		for dye in _materials:
			dye.set_shader_parameter("v16_weather",field)
			dye.set_shader_parameter("v16_to_sun",_light_dir)
			dye.set_shader_parameter("v16_clock",_phase)
	var view:=eye.global_position
	var rays_on:=smoothstep(.35,.62,climate.x)*(1.-.79*climate.y)*(1.-.82*night)
	_beam_count=0
	for i in _rays.size():
		var pane:=_rays[i]
		var cloud_at:Vector3=ORIGINS[i]+Vector3(9.*sin(_phase*.026+i),3.*sin(_phase*.017+i*2.),11.*cos(_phase*.023+i))
		var show_ray:=rays_on>.04 and i<(2 if lightweight else 4) and view.distance_squared_to(cloud_at)<820.*820.
		pane.visible=show_ray
		if not show_ray: continue
		_beam_count+=1
		var axis:Vector3=Vector3(-_light_dir.x,minf(-.34,-_light_dir.y),-_light_dir.z).normalized()
		var reach:=94.+i*16.
		var upright:Vector3=-axis
		var ray_centre:Vector3=cloud_at+axis*reach*.5
		var side:=upright.cross(view-ray_centre)
		if side.length_squared()<.002: side=Vector3.RIGHT
		side=side.normalized()
		var beam_side:=side*(15.+4.*i)
		pane.global_transform=Transform3D(Basis(beam_side,upright*reach,side.cross(upright).normalized()),ray_centre)
		var sm:=pane.material_override as ShaderMaterial
		sm.set_shader_parameter("hue",[Vector3(.87,.87,.72),Vector3(1.,.69,.40),Vector3(.48,.64,.91)][clampi(hour,0,2)])
		var breathing:=sin(_phase*.077+i*1.47)*.30+.70
		sm.set_shader_parameter("power",(.099-.007*i)*rays_on*breathing)
		sm.set_shader_parameter("time_phase",_phase*.32+i)
	var count:=0
	if climate.y>.024 and view.y<142.:
		count=roundi((68. if lightweight else 174.)*smoothstep(.03,.82,climate.y))
		_rain.custom_aabb=AABB(view-Vector3(27,23,27),Vector3(54,46,54))
		_rain_m.set_shader_parameter("traveller",view)
		_rain_m.set_shader_parameter("wet",climate.y)
		_rain_m.set_shader_parameter("clock_source",_phase)
		_rain_m.set_shader_parameter("glow",1.-night*.91)
	if _last_rain_count!=count:
		_rain.visible=count>0
		_rain.multimesh.visible_instance_count=count
		_last_rain_count=count

func facade_cloud() -> Vector4:
	var cycle:=fposmod(_phase,48.)/48.
	var pass_x:=lerpf(-208.,208.,cycle)
	var w:=smoothstep(.08,.23,cycle)*(1.-smoothstep(.74,.92,cycle))
	return Vector4(pass_x,-27.,35.,w*smoothstep(.44,.86,climate.x)*.89)

func light_scale() -> float:
	return 1.-climate.y*.42-climate.z*.17

func cloud_amount() -> float:
	return .48+climate.x*.52

func stats() -> Dictionary:
	return {"weather":current,"manual":manual,"mix":climate,"clock":weather_time,"shadow_materials":_materials.size(),"shafts":_beam_count,"rain":_last_rain_count}
